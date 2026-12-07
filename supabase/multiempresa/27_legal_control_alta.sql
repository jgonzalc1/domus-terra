-- Domus Terra: control obligatorio para nuevas altas; requiere 26_legal_evidencias_borrador.sql.
-- Solo pruebas hasta aprobar documentos y coordinar el frontend. Desactivado por defecto.
begin;
create table erp_control.legal_control (
 singleton boolean primary key default true check(singleton),
 obligatorio boolean not null default false
);
insert into erp_control.legal_control(singleton,obligatorio) values(true,false);
alter table erp_control.legal_control enable row level security;
revoke all on erp_control.legal_control from public,anon,authenticated;

create function erp_control.legal_validar_alta(p_empresa uuid,p_nombre text,p_usuario uuid,p_plan text,p_precio numeric,p_dias integer,p_estado text)
returns void language plpgsql security invoker set search_path='' as $$
declare p erp_control.altas_pendientes%rowtype; requerido boolean;
begin
 -- Bloqueo consistente con completar_alta y legal_aceptar: primero solicitud, luego configuración/versiones.
 select * into p from erp_control.altas_pendientes where id=p_empresa for update;
 select obligatorio into requerido from erp_control.legal_control where singleton for share;
 if requerido is null then raise exception 'Configuración legal no disponible' using errcode='22023'; end if;
 if not requerido then return; end if;
 if p.id is null or p.estado<>'pendiente' or p.nombre is distinct from p_nombre
 or p.plan is distinct from p_plan or p.precio is distinct from p_precio
 or p.dias is distinct from p_dias or p.estado_inicial is distinct from p_estado
 or not exists(select 1 from auth.users u where u.id=p_usuario and lower(u.email)=p.email and u.email_confirmed_at is not null and (u.banned_until is null or u.banned_until<=now()))
 then raise exception 'Se requiere una solicitud de alta vigente con los mismos datos' using errcode='22023'; end if;
 if not exists(select 1 from auth.mfa_factors f where f.user_id=p_usuario and f.factor_type='totp' and f.status='verified')
 then raise exception 'El cliente debe configurar y verificar su autenticador' using errcode='22023'; end if;
 lock table erp_control.legal_vigentes in share mode;
 if (select count(*) from erp_control.legal_vigentes)<>5
 then raise exception 'Documentación legal no publicada completamente' using errcode='22023'; end if;
 if exists(select 1 from erp_control.legal_vigentes v where not exists(
 select 1 from erp_control.legal_aceptaciones a where a.alta_id=p_empresa and a.usuario_id=p_usuario and a.edicion_id=v.edicion_id and a.declara_autorizacion))
 then raise exception 'El cliente debe aceptar todos los documentos legales vigentes' using errcode='22023'; end if;
end $$;
revoke all on function erp_control.legal_validar_alta(uuid,text,uuid,text,numeric,integer,text) from public,anon,authenticated;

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

-- La función de alta directa también debe consumir la solicitud; completar_alta conserva su actualización idempotente.
-- No se modifican empresas/membresías existentes ni se exige reaceptación tras completar el alta.
commit;
