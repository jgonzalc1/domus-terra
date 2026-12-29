-- Pruebas gratuitas de 30 días del plan Empresarial, gestionadas desde Superadministración.
-- Reutiliza altas_pendientes, suscripciones (estado 'prueba'), invitaciones, aceptación legal y auditoría existentes.
-- No crea empresas ni usuarios, no toca datos contables y no otorga permisos de plataforma.

-- 1. Marca de prueba. El id es el del alta y, al activarse, el de la empresa.
create table erp_control.pruebas_gratuitas(
 id uuid primary key references erp_control.altas_pendientes(id),
 dias integer not null default 30 check(dias between 1 and 90),
 creada_por uuid not null,
 creada_en timestamptz not null default now()
);
alter table erp_control.pruebas_gratuitas enable row level security;
revoke all on erp_control.pruebas_gratuitas from public,anon,authenticated,service_role;

-- 2. Fechas en calendario de Guatemala: el último día es completo (vence a las 23:59:59).
create function erp_control.prueba_fin(p_desde timestamptz,p_dias integer) returns timestamptz
language sql stable set search_path to '' as $$
 select ((((p_desde at time zone 'America/Guatemala')::date+p_dias+1)::timestamp) at time zone 'America/Guatemala')-interval '1 second'
$$;

create function erp_control.prueba_contexto(p_empresa uuid) returns jsonb
language sql stable security definer set search_path to '' as $$
 select jsonb_build_object('inicio',s.inicio_periodo,'fin',s.fin_periodo,'vencida',s.fin_periodo<=now(),
  'dias_restantes',greatest(0,(s.fin_periodo at time zone 'America/Guatemala')::date-(now() at time zone 'America/Guatemala')::date))
 from erp_control.pruebas_gratuitas g join erp_saas.suscripciones s on s.empresa_id=g.id and s.estado='prueba'
 where g.id=p_empresa
$$;

create function erp_control.prueba_vencida(p_empresa uuid) returns boolean
language sql stable security definer set search_path to '' as $$
 select coalesce((erp_control.prueba_contexto(p_empresa)->>'vencida')::boolean,false)
$$;

-- 3. Superadministración: crear, listar y prorrogar.
create function erp_control.crear_prueba(p_id uuid,p_nombre text,p_email text) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare a uuid:=erp_control.assert_operador_reciente(); e text:=lower(btrim(p_email)); res jsonb;
begin
 perform pg_advisory_xact_lock(hashtextextended('prueba:'||coalesce(e,''),94232));
 if exists(select 1 from erp_control.operadores o join auth.users u on u.id=o.usuario_id where lower(u.email)=e) then
  raise exception 'Ese correo pertenece a un operador de la plataforma; use otro para la prueba' using errcode='22023';end if;
 if exists(select 1 from erp_control.pruebas_gratuitas g join erp_control.altas_pendientes p on p.id=g.id where p.email=e and p.estado<>'cancelada') then
  raise exception 'Ese correo ya tiene una prueba gratuita; prorróguela o reactívela' using errcode='23505';end if;
 res:=erp_control.solicitar_alta(p_id,p_nombre,p_email,'empresarial',0,30,'prueba');
 insert into erp_control.pruebas_gratuitas(id,dias,creada_por) values(p_id,30,a);
 return res;
end $$;

create function erp_control.listar_pruebas() returns jsonb
language plpgsql security definer set search_path to '' as $$
begin
 perform erp_control.assert_operador();
 return coalesce((select jsonb_agg(to_jsonb(x) order by x.creada_en desc) from (
  select g.id,p.nombre,p.email,p.plan,g.dias,g.creada_en,p.ultimo_intento,p.intentos,
   e.activa,s.id as suscripcion_id,s.inicio_periodo as inicio,s.fin_periodo as fin,s.estado as estado_suscripcion,
   (erp_control.prueba_contexto(g.id)->>'dias_restantes')::integer as dias_restantes,
   u.last_sign_in_at as ultimo_acceso,
   case when p.estado='cancelada' then 'cancelada'
        when p.estado='pendiente' then case
         when u.id is null then 'sin_cuenta' when u.banned_until>now() then 'bloqueada' when u.email_confirmed_at is null then 'pendiente_correo'
         when not exists(select 1 from auth.mfa_factors f where f.user_id=u.id and f.factor_type='totp' and f.status='verified') then 'pendiente_mfa'
         else 'pendiente_legal' end
        when s.estado is distinct from 'prueba' then 'convertida'
        when not e.activa then 'suspendida'
        when s.fin_periodo<=now() then 'vencida' else 'activa' end as estado
  from erp_control.pruebas_gratuitas g join erp_control.altas_pendientes p on p.id=g.id
  left join auth.users u on lower(u.email)=p.email
  left join erp_saas.empresas e on e.id=g.id
  left join lateral (select t.* from erp_saas.suscripciones t where t.empresa_id=g.id order by (t.estado in ('prueba','activa')) desc,t.inicio_periodo desc,t.id limit 1) s on true
  order by g.creada_en desc limit 500) x),'[]'::jsonb);
end $$;

create function erp_control.prorrogar_prueba(p_id uuid,p_fin timestamptz,p_dias integer) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare a uuid:=erp_control.assert_operador_reciente(); s erp_saas.suscripciones%rowtype; nuevo timestamptz;
begin
 if p_dias is null or p_dias not between 1 and 90 then raise exception 'La prórroga debe ser de 1 a 90 días' using errcode='22023';end if;
 if not exists(select 1 from erp_control.pruebas_gratuitas where id=p_id) then raise exception 'Prueba inexistente' using errcode='22023';end if;
 select * into s from erp_saas.suscripciones where empresa_id=p_id and estado='prueba' for update;
 if not found then raise exception 'La prueba aún no se ha activado o ya no es una prueba' using errcode='22023';end if;
 if s.fin_periodo is distinct from p_fin then raise exception 'Registro cambió; actualice el panel' using errcode='40001';end if;
 -- Vigente: suma al vencimiento. Vencida: cuenta desde hoy. Sigue siendo prueba, con cuota cero.
 nuevo:=erp_control.prueba_fin(greatest(s.fin_periodo,now()),p_dias);
 update erp_saas.suscripciones set fin_periodo=nuevo where id=s.id;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'prorrogar_prueba',p_id::text,
  jsonb_build_object('estado',s.estado,'fin_periodo',s.fin_periodo),jsonb_build_object('estado',s.estado,'fin_periodo',nuevo,'dias',p_dias));
 return erp_control.prueba_contexto(p_id);
end $$;

-- 4. Cliente: consultar y activar su propia prueba. Los 30 días cuentan desde esta activación.
create function erp_control.pruebas_por_activar() returns jsonb
language plpgsql stable security definer set search_path to '' as $$
declare a uuid:=erp_control.legal_actor();
begin
 return coalesce((select jsonb_agg(jsonb_build_object('id',p.id,'nombre',p.nombre,'dias',g.dias) order by p.creada_en)
  from erp_control.pruebas_gratuitas g join erp_control.altas_pendientes p on p.id=g.id join auth.users u on lower(u.email)=p.email
  where u.id=a and p.estado='pendiente'),'[]'::jsonb);
end $$;

create function erp_control.activar_prueba(p_id uuid) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare a uuid:=erp_control.legal_actor(); p erp_control.altas_pendientes%rowtype; g erp_control.pruebas_gratuitas%rowtype; mon text; sub uuid; ini timestamptz:=now(); fin timestamptz;
begin
 select * into p from erp_control.altas_pendientes where id=p_id for update;
 if found then select * into g from erp_control.pruebas_gratuitas where id=p_id;end if;
 if p.id is null or g.id is null or not exists(select 1 from auth.users u where u.id=a and lower(u.email)=p.email) then raise exception 'Prueba no autorizada' using errcode='42501';end if;
 if p.estado='completada' and exists(select 1 from erp_saas.membresias m where m.empresa_id=p_id and m.usuario_id=a and m.activa) then
  return erp_control.prueba_contexto(p_id)||jsonb_build_object('empresa_id',p_id,'nombre',p.nombre);end if;
 if p.estado<>'pendiente' or p.estado_inicial<>'prueba' or p.precio<>0 then raise exception 'La prueba ya no está disponible' using errcode='22023';end if;
 if exists(select 1 from erp_control.operadores o where o.usuario_id=a) then raise exception 'Una cuenta de operador no puede activar pruebas' using errcode='42501';end if;
 if not exists(select 1 from auth.mfa_factors f where f.user_id=a and f.factor_type='totp' and f.status='verified') then raise exception 'Configure y verifique su autenticador' using errcode='22023';end if;
 perform erp_control.legal_validar_alta(p.id,p.nombre,a,p.plan,p.precio,p.dias,p.estado_inicial);
 select moneda into mon from erp_saas.planes where codigo=p.plan and publicado;
 if mon is null then raise exception 'Plan no disponible' using errcode='22023';end if;
 if not exists(select 1 from erp_saas.roles_catalogo where clave='admin' and habilitado) then raise exception 'Rol administrador no disponible';end if;
 perform pg_advisory_xact_lock(hashtextextended(lower(p.nombre),94231));
 if exists(select 1 from erp_saas.empresas e where lower(btrim(e.nombre))=lower(p.nombre)) then raise exception 'Ya existe una empresa con ese nombre' using errcode='23505';end if;
 fin:=erp_control.prueba_fin(ini,g.dias);
 insert into erp_saas.empresas(id,nombre,activa) values(p.id,p.nombre,true);
 insert into erp_saas.membresias(empresa_id,usuario_id,rol,activa) values(p.id,a,'admin',true);
 insert into erp_saas.suscripciones(empresa_id,plan_codigo,estado,precio_mensual_acordado,moneda,inicio_periodo,fin_periodo)
  values(p.id,p.plan,'prueba',0,mon,ini,fin) returning id into sub;
 insert into public.identidad_empresa(empresa_id,datos) values(p.id,jsonb_build_object('nombreEmpresa',p.nombre,'razonSocial',p.nombre));
 update erp_control.altas_pendientes set estado='completada' where id=p.id;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'activar_prueba',p.id::text,'{}',
  jsonb_build_object('usuario_id',a,'suscripcion_id',sub,'plan',p.plan,'estado','prueba','fin_periodo',fin));
 return erp_control.prueba_contexto(p.id)||jsonb_build_object('empresa_id',p.id,'nombre',p.nombre);
end $$;

-- 5. Funciones existentes: solo se añade el caso «prueba gratuita»; el resto queda igual.
-- 5a. El contexto del plan informa inicio, vencimiento y días restantes.
CREATE OR REPLACE FUNCTION erp_control.plan_contexto(p_empresa uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare actor uuid:=auth.uid(); sub record; mods text[]; prueba jsonb;
begin
 if actor is null or coalesce(auth.jwt()->>'aal','')<>'aal2' or not exists(select 1 from auth.sessions s where s.user_id=actor and s.id::text=auth.jwt()->>'session_id' and (s.not_after is null or s.not_after>now())) or not erp_multi.es_admin_empresa(p_empresa) then raise exception 'Empresa no autorizada' using errcode='42501';end if;
 prueba:=erp_control.prueba_contexto(p_empresa);
 select s.plan_codigo,s.estado,s.fin_periodo into sub from erp_saas.suscripciones s where s.empresa_id=p_empresa and s.estado in ('activa','prueba') and s.inicio_periodo<=now() and (s.fin_periodo>now() or (s.proveedor_pago='recurrente' and s.estado='activa' and s.fin_periodo+interval '5 days'>now() and exists(select 1 from erp_control.recurrente_ciclo v where v.suscripcion_id=s.id and v.terminada_en is null and v.cancelacion_programada is null))) order by s.fin_periodo desc,s.id limit 1;
 if not found then return jsonb_build_object('empresa_id',p_empresa,'vigente',false,'plan',null,'fin',null,'modulos','[]'::jsonb,'prueba',prueba);end if;
 select coalesce(array_agg(pm.modulo_codigo order by pm.modulo_codigo),'{}'::text[]) into mods from erp_saas.plan_modulos pm join erp_saas.modulos m on m.codigo=pm.modulo_codigo and m.habilitado where pm.plan_codigo=sub.plan_codigo;
 return jsonb_build_object('empresa_id',p_empresa,'vigente',true,'plan',sub.plan_codigo,'fin',sub.fin_periodo,'modulos',to_jsonb(mods),'prueba',prueba);
end $function$;

-- 5b. Una prueba vencida deja de leer módulos (las escrituras ya se rechazan por falta de vigencia).
CREATE OR REPLACE FUNCTION erp_control.puede_leer_modulos(p_empresa uuid, p_modulos text[])
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare actor uuid:=auth.uid(); plan text;
begin
 if actor is null or coalesce(auth.jwt()->>'aal','')<>'aal2' or not exists(select 1 from auth.sessions s where s.user_id=actor and s.id::text=auth.jwt()->>'session_id' and (s.not_after is null or s.not_after>now())) or not erp_multi.es_admin_empresa(p_empresa) then return false;end if;
 select s.plan_codigo into plan from erp_saas.suscripciones s where s.empresa_id=p_empresa and s.inicio_periodo<=now() order by (s.estado in ('activa','prueba') and s.fin_periodo>now()) desc,s.inicio_periodo desc,s.fin_periodo desc,s.id limit 1;
 if not found then return false;end if;
 if erp_control.prueba_vencida(p_empresa) then return false;end if;
 return exists(select 1 from erp_saas.plan_modulos pm join erp_saas.modulos m on m.codigo=pm.modulo_codigo and m.habilitado where pm.plan_codigo=plan and pm.modulo_codigo=any(p_modulos));
end $function$;

CREATE OR REPLACE FUNCTION erp_multi.plan_incluye_modulo(p_empresa uuid, p_modulo text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select not erp_control.prueba_vencida(p_empresa) and exists(
  select 1 from (
   select s.plan_codigo from erp_saas.suscripciones s
    where s.empresa_id=p_empresa and s.inicio_periodo<=now()
    order by (s.estado in ('activa','prueba') and s.fin_periodo>now()) desc,s.inicio_periodo desc,s.fin_periodo desc,s.id limit 1
  ) actual
  join erp_saas.plan_modulos pm on pm.plan_codigo=actual.plan_codigo and pm.modulo_codigo=p_modulo
  join erp_saas.modulos m on m.codigo=pm.modulo_codigo and m.habilitado)
$function$;

-- 5c. «Renovar» convertiría la prueba en suscripción regular: se rechaza y se indica «Prorrogar».
CREATE OR REPLACE FUNCTION erp_control.renovar(p_empresa uuid, p_suscripcion uuid, p_estado text, p_fin timestamp with time zone, p_dias integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare actor uuid:=erp_control.assert_operador_reciente(); s erp_saas.suscripciones%rowtype; anterior jsonb; posterior jsonb; nuevo_fin timestamptz;
begin
 if p_dias is null or p_dias not between 1 and 366 then raise exception 'Periodo inválido';end if;
 select * into s from erp_saas.suscripciones where id=p_suscripcion and empresa_id=p_empresa for update;
 if not found or s.estado is distinct from p_estado or s.fin_periodo is distinct from p_fin then raise exception 'Registro cambió; actualice el panel' using errcode='40001';end if;
 if lower(btrim(coalesce(s.proveedor_pago,'')))='recurrente' or exists(select 1 from erp_control.recurrente_ciclo v where v.suscripcion_id=s.id) then raise exception 'Suscripción administrada por Recurrente; renovación manual no permitida' using errcode='22023';end if;
 if s.estado='prueba' and exists(select 1 from erp_control.pruebas_gratuitas g where g.id=p_empresa) then raise exception 'Prueba gratuita: use «Prorrogar» en Pruebas gratuitas; renovar la convertiría en suscripción regular' using errcode='22023';end if;
 if s.estado not in ('activa','prueba','vencida') then raise exception 'Suscripción no renovable' using errcode='22023';end if;
 anterior:=jsonb_build_object('estado',s.estado,'fin_periodo',s.fin_periodo);
 nuevo_fin:=greatest(coalesce(s.fin_periodo,now()),now())+make_interval(days=>p_dias);
 update erp_saas.suscripciones set estado='activa',inicio_periodo=coalesce(inicio_periodo,now()),fin_periodo=nuevo_fin where id=s.id and empresa_id=p_empresa returning jsonb_build_object('estado',estado,'fin_periodo',fin_periodo) into posterior;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(actor,'renovar_suscripcion',p_empresa::text||'/'||s.id::text,anterior,posterior);
 return posterior;
end $function$;

-- 5d. Invitación de prueba: correo propio y reenvío permitido.
CREATE OR REPLACE FUNCTION erp_control.reservar_invitacion(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare a uuid:=erp_control.assert_operador_reciente(); p erp_control.altas_pendientes%rowtype; es_prueba boolean; dias_prueba integer; confirmada boolean;
begin
 perform pg_advisory_xact_lock(85642177);
 select * into p from erp_control.altas_pendientes where id=p_id and estado='pendiente' for update;
 if not found then raise exception 'Solicitud inexistente' using errcode='22023';end if;
 select g.dias into dias_prueba from erp_control.pruebas_gratuitas g where g.id=p.id;
 es_prueba:=found;
 confirmada:=exists(select 1 from auth.users u where lower(u.email)=p.email and u.email_confirmed_at is not null);
 if confirmada and not es_prueba then return jsonb_build_object('estado','confirmada');end if;
 if not es_prueba and exists(select 1 from auth.users u where lower(u.email)=p.email) then return jsonb_build_object('estado','pendiente_correo');end if;
 if exists(select 1 from erp_control.altas_pendientes q where q.email=p.email and q.ultimo_intento>now()-interval '10 minutes') or (select count(*) from erp_control.auditoria where accion='intento_invitacion' and creado_en>now()-interval '1 hour')>=10 then raise exception 'Límite de invitaciones; inténtalo más tarde' using errcode='22023';end if;
 update erp_control.altas_pendientes set ultimo_intento=now(),intentos=intentos+1 where id=p_id;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'intento_invitacion',p_id::text,'{}','{}');
 -- Prueba gratuita: correo propio, reenviable si el enlace venció o si la persona ya tenía cuenta.
 if es_prueba then return jsonb_build_object('estado',case when confirmada then 'continuar' else 'enviar' end,'tipo','prueba','email',p.email,'dias',dias_prueba,
  'cuenta_existente',exists(select 1 from auth.users u where lower(u.email)=p.email));end if;
 return jsonb_build_object('estado','enviar','email',p.email);
end $function$;


-- 5e. Una prueba vencida tampoco envía correos de documentos ni reuniones.
create function erp_control.exigir_prueba_vigente() returns trigger
language plpgsql security definer set search_path to '' as $$
begin
 if erp_control.prueba_vencida(new.empresa_id) then raise exception 'La prueba gratuita venció' using errcode='42501';end if;
 return new;
end $$;
create trigger dt_prueba_vigente before insert on erp_control.envios_documento for each row execute function erp_control.exigir_prueba_vigente();

-- 6. Envoltorios públicos (invoker), igual que las demás funciones administrativas.
create function public.erp_admin_crear_prueba(p_id uuid,p_nombre text,p_email text) returns jsonb language sql set search_path to '' as $$ select erp_control.crear_prueba(p_id,p_nombre,p_email) $$;
create function public.erp_admin_pruebas() returns jsonb language sql set search_path to '' as $$ select erp_control.listar_pruebas() $$;
create function public.erp_admin_prorrogar_prueba(p_id uuid,p_fin timestamptz,p_dias integer) returns jsonb language sql set search_path to '' as $$ select erp_control.prorrogar_prueba(p_id,p_fin,p_dias) $$;
create function public.erp_pruebas_por_activar() returns jsonb language sql stable set search_path to '' as $$ select erp_control.pruebas_por_activar() $$;
create function public.erp_prueba_activar(p_id uuid) returns jsonb language sql set search_path to '' as $$ select erp_control.activar_prueba(p_id) $$;

revoke all on function erp_control.prueba_fin(timestamptz,integer),erp_control.prueba_contexto(uuid),erp_control.prueba_vencida(uuid),erp_control.exigir_prueba_vigente(),
 erp_control.crear_prueba(uuid,text,text),erp_control.listar_pruebas(),erp_control.prorrogar_prueba(uuid,timestamptz,integer),erp_control.pruebas_por_activar(),erp_control.activar_prueba(uuid),
 public.erp_admin_crear_prueba(uuid,text,text),public.erp_admin_pruebas(),public.erp_admin_prorrogar_prueba(uuid,timestamptz,integer),public.erp_pruebas_por_activar(),public.erp_prueba_activar(uuid)
 from public,anon,authenticated,service_role;
grant execute on function
 erp_control.crear_prueba(uuid,text,text),erp_control.listar_pruebas(),erp_control.prorrogar_prueba(uuid,timestamptz,integer),erp_control.pruebas_por_activar(),erp_control.activar_prueba(uuid),
 public.erp_admin_crear_prueba(uuid,text,text),public.erp_admin_pruebas(),public.erp_admin_prorrogar_prueba(uuid,timestamptz,integer),public.erp_pruebas_por_activar(),public.erp_prueba_activar(uuid)
 to authenticated;
