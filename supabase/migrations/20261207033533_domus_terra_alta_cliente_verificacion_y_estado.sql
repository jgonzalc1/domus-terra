-- Mejoras al alta de clientes de producción, sin publicar planes ni crear cuentas.
CREATE OR REPLACE FUNCTION erp_control.alta_empresa(p_empresa uuid, p_nombre text, p_email text, p_plan text, p_precio numeric, p_dias integer, p_estado text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare actor uuid:=erp_control.assert_operador(); u uuid; moneda_plan text; sub uuid; v_nombre text:=btrim(p_nombre); alta timestamptz:=now();
begin
 if p_empresa is null or v_nombre is null or length(v_nombre) not between 1 and 150 or v_nombre~'[[:cntrl:]]' or p_dias is null or p_dias not between 1 and 366 or p_precio is null or p_precio<0 or p_precio>1000000 or round(p_precio,2)<>p_precio or p_estado is null or p_estado not in ('prueba','activa') then raise exception 'Datos de alta inválidos' using errcode='22023';end if;
 u:=erp_control.usuario_confirmado(p_email);
 if not exists(select 1 from auth.mfa_factors f where f.user_id=u and f.factor_type='totp' and f.status='verified') then raise exception 'El cliente debe configurar y verificar su autenticador antes de completar el alta' using errcode='22023'; end if;
 perform erp_control.legal_validar_alta(p_empresa,v_nombre,u,p_plan,p_precio,p_dias,p_estado);
 select moneda into moneda_plan from erp_saas.planes where codigo=p_plan and publicado;
 if moneda_plan is null then raise exception 'Plan no disponible' using errcode='22023';end if;
 if not exists(select 1 from erp_saas.roles_catalogo where clave='admin' and habilitado) then raise exception 'Rol administrador no disponible';end if;
 perform pg_advisory_xact_lock(hashtextextended(lower(v_nombre),94231));
 if exists(select 1 from erp_saas.empresas e where lower(btrim(e.nombre))=lower(v_nombre)) then raise exception 'Ya existe una empresa con ese nombre' using errcode='23505';end if;
 insert into erp_saas.empresas(id,nombre,activa) values(p_empresa,v_nombre,true);
 insert into public.identidad_empresa(empresa_id,datos) values(p_empresa,jsonb_build_object('nombreEmpresa',v_nombre,'razonSocial',v_nombre));
 insert into erp_saas.membresias(empresa_id,usuario_id,rol,activa) values(p_empresa,u,'admin',true);
 insert into erp_saas.suscripciones(empresa_id,plan_codigo,estado,precio_mensual_acordado,moneda,inicio_periodo,fin_periodo)
 values(p_empresa,p_plan,p_estado,p_precio,moneda_plan,alta,alta+make_interval(days=>p_dias)) returning id into sub;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(actor,'alta_empresa',p_empresa::text,'{}',jsonb_build_object('usuario_id',u,'suscripcion_id',sub,'plan',p_plan,'estado',p_estado));
 if (select obligatorio from erp_control.legal_control where singleton) then
  update erp_control.altas_pendientes set estado='completada' where id=p_empresa and estado='pendiente';
 end if;
 return jsonb_build_object('empresa_id',p_empresa,'usuario_id',u,'suscripcion_id',sub);
end $function$;
CREATE OR REPLACE FUNCTION erp_control.solicitar_alta(p_id uuid, p_nombre text, p_email text, p_plan text, p_precio numeric, p_dias integer, p_estado text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare a uuid:=erp_control.assert_operador(); n text:=btrim(p_nombre); e text:=lower(btrim(p_email));
begin
 if p_id is null or n is null or length(n) not between 1 and 150 or n~'[[:cntrl:]]' or e is null or length(e)>254 or e!~'^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$' or p_precio is null or p_precio<0 or p_precio>1000000 or round(p_precio,2)<>p_precio or p_dias is null or p_dias not between 1 and 366 or p_estado is null or p_estado not in ('activa','prueba') or not exists(select 1 from erp_saas.planes where codigo=p_plan and publicado) then raise exception 'Datos de alta inválidos' using errcode='22023';end if;
 perform pg_advisory_xact_lock(hashtextextended(lower(n),94231));
 if exists(select 1 from erp_saas.empresas where lower(btrim(nombre))=lower(n)) then raise exception 'Ya existe una empresa con ese nombre' using errcode='23505';end if;
 if exists(select 1 from erp_control.altas_pendientes where estado='pendiente' and lower(btrim(nombre))=lower(n)) then raise exception 'Ya existe una solicitud de alta pendiente para esa empresa' using errcode='23505'; end if;
 insert into erp_control.altas_pendientes(id,nombre,email,plan,precio,dias,estado_inicial,actor) values(p_id,n,e,p_plan,p_precio,p_dias,p_estado,a);
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'solicitud_alta',p_id::text,'{}',jsonb_build_object('plan',p_plan));
 return jsonb_build_object('id',p_id,'confirmada',exists(select 1 from auth.users where lower(email)=e and email_confirmed_at is not null));
end $function$;
CREATE OR REPLACE FUNCTION erp_control.listar_altas()
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
begin
 perform erp_control.assert_operador();
 return coalesce((select jsonb_agg(to_jsonb(x) order by x.creada_en desc) from (
  select p.id,p.nombre,p.email,p.plan,p.precio,p.dias,p.estado_inicial,p.creada_en,p.ultimo_intento,p.intentos,
   case when u.id is null then 'sin_cuenta' when u.email_confirmed_at is null then 'pendiente_correo' else 'confirmada' end estado_cuenta,
   case when u.id is null then 'sin_cuenta'
        when u.banned_until>now() then 'bloqueada'
        when u.email_confirmed_at is null then 'pendiente_correo'
        when not exists(select 1 from auth.mfa_factors f where f.user_id=u.id and f.factor_type='totp' and f.status='verified') then 'pendiente_mfa'
        when c.obligatorio and (select count(*) from erp_control.legal_vigentes)<>5 then 'pendiente_publicacion_legal'
        when c.obligatorio and exists(select 1 from erp_control.legal_vigentes v where not exists(select 1 from erp_control.legal_aceptaciones a where a.alta_id=p.id and a.usuario_id=u.id and a.edicion_id=v.edicion_id and a.declara_autorizacion)) then 'pendiente_legal'
        else 'lista' end estado_activacion
  from erp_control.altas_pendientes p left join auth.users u on lower(u.email)=p.email
  cross join erp_control.legal_control c
  where p.estado='pendiente' and c.singleton order by p.creada_en desc limit 500) x),'[]'::jsonb);
end $function$;
