-- Rechazar solicitud y reenvío de "Continúa tu contratación" (autorizado por el propietario el 2026-12-11).
-- Aplicada en producción el 2026-12-11 (versión 20261211211241) con autorización del propietario; funciones desplegadas: erp-invitar-cliente v7, erp-rechazar-solicitud v1.
-- 1) erp_admin_rechazar_solicitud: el operador cierra la solicitud (estado 'rechazada', auditado), lo que libera
--    correo y NIT para una solicitud nueva. Indica si la cuenta del cliente puede eliminarse: solo si no tiene
--    empresa, membresías, rol de operador, aceptaciones legales, pagos, actividad ni otra solicitud abierta.
--    La eliminación la hace la Edge Function erp-rechazar-solicitud; las llaves foráneas RESTRICT la impiden
--    igualmente si existiera cualquiera de esos datos. Las aceptaciones legales nunca se borran.
-- 2) erp_admin_reservar_invitacion_solicitud: si la cuenta ya está confirmada, reserva (con límite de 10 minutos)
--    el envío del correo "Continúa tu contratación" en lugar de no hacer nada.

create function public.erp_admin_rechazar_solicitud(p_solicitud uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.assert_operador_reciente(); s erp_control.solicitudes_comerciales%rowtype; u uuid; borrar boolean:=false;
begin
 perform pg_advisory_xact_lock(85642177);
 select * into s from erp_control.solicitudes_comerciales where id=p_solicitud and estado in ('recibida','revision','pendiente_pago') for update;
 if not found then raise exception 'Solicitud no disponible' using errcode='22023'; end if;
 if exists(select 1 from erp_control.recurrente_checkout c where c.solicitud_id=s.id and c.estado in ('creado','confirmado')) then
  raise exception 'El cliente ya inició el pago; revise el cobro en Recurrente antes de rechazar' using errcode='22023'; end if;
 update erp_control.solicitudes_comerciales set estado='rechazada' where id=s.id;
 select id into u from auth.users where lower(email)=lower(s.email);
 if u is not null then
  borrar := not exists(select 1 from erp_control.operadores where usuario_id=u)
   and not exists(select 1 from domus_saas.operadores_plataforma where usuario_id=u)
   and not exists(select 1 from erp_saas.membresias where usuario_id=u)
   and not exists(select 1 from domus_saas.membresias where usuario_id=u)
   and not exists(select 1 from erp_control.legal_aceptaciones where usuario_id=u)
   and not exists(select 1 from erp_control.solicitud_aceptaciones where usuario_id=u)
   and not exists(select 1 from erp_control.recurrente_checkout where usuario_id=u)
   and not exists(select 1 from erp_control.actividad_diaria where usuario_id=u)
   and not exists(select 1 from erp_control.solicitudes_comerciales x where lower(x.email)=lower(s.email) and x.id<>s.id and x.estado not in ('rechazada','cancelada'));
 end if;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'rechazar_solicitud_comercial',s.id::text,jsonb_build_object('estado',s.estado),jsonb_build_object('estado','rechazada','cuenta_eliminable',borrar));
 return jsonb_build_object('rechazada',true,'usuario_id',case when borrar then u end);
end $$;
revoke all on function public.erp_admin_rechazar_solicitud(uuid) from public,anon,service_role;
grant execute on function public.erp_admin_rechazar_solicitud(uuid) to authenticated;

create or replace function public.erp_admin_reservar_invitacion_solicitud(p_solicitud uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.assert_operador_reciente(); s erp_control.solicitudes_comerciales%rowtype;
begin
 perform pg_advisory_xact_lock(85642177);
 select * into s from erp_control.solicitudes_comerciales where id=p_solicitud and estado in ('recibida','revision','pendiente_pago') for update;
 if not found then raise exception 'Solicitud no disponible' using errcode='22023'; end if;
 -- Aprobación del operador: queda registrada aunque la cuenta ya exista.
 if s.estado='recibida' then
  update erp_control.solicitudes_comerciales set estado='revision' where id=s.id;
  insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'aprobar_solicitud_comercial',s.id::text,jsonb_build_object('estado','recibida'),jsonb_build_object('estado','revision'));
  perform erp_control.solicitud_habilitar_pago(s.id,a);
 end if;
 if exists(select 1 from auth.users u where lower(u.email)=lower(s.email) and u.email_confirmed_at is not null) then
  -- Cuenta ya creada: correo "Continúa tu contratación", como máximo uno cada 10 minutos por solicitud.
  if exists(select 1 from erp_control.auditoria x where x.accion='intento_continuar_solicitud' and x.objetivo=s.id::text and x.creado_en>now()-interval '10 minutes') then
   return jsonb_build_object('estado','confirmada'); end if;
  insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'intento_continuar_solicitud',s.id::text,'{}','{}');
  return jsonb_build_object('estado','continuar','email',lower(s.email));
 end if;
 if exists(select 1 from auth.users u where lower(u.email)=lower(s.email)) then return jsonb_build_object('estado','pendiente_correo'); end if;
 if exists(select 1 from erp_control.auditoria x where x.accion='intento_invitacion_solicitud' and x.objetivo=s.id::text and x.creado_en>now()-interval '10 minutes')
  or exists(select 1 from erp_control.altas_pendientes q where q.email=lower(s.email) and q.ultimo_intento>now()-interval '10 minutes')
  or (select count(*) from erp_control.auditoria x where x.accion in ('intento_invitacion','intento_invitacion_solicitud') and x.creado_en>now()-interval '1 hour')>=10
 then raise exception 'Límite de invitaciones; inténtalo más tarde' using errcode='22023'; end if;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'intento_invitacion_solicitud',s.id::text,'{}','{}');
 return jsonb_build_object('estado','enviar','email',lower(s.email));
end $$;
