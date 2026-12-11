-- Invitación de cuenta para el representante de una solicitud comercial.
-- Aplicada en producción el 11-dic-2026 (versión 20261211122237) con autorización del propietario.
-- Reserva el envío con las mismas reglas que erp_control.reservar_invitacion (operador con MFA reciente,
-- bloqueo consultivo compartido, límite por destinatario y límite global) y no crea empresa, alta ni suscripción.
create function public.erp_admin_reservar_invitacion_solicitud(p_solicitud uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.assert_operador_reciente(); s erp_control.solicitudes_comerciales%rowtype;
begin
 perform pg_advisory_xact_lock(85642177);
 select * into s from erp_control.solicitudes_comerciales where id=p_solicitud and estado in ('recibida','revision','pendiente_pago') for update;
 if not found then raise exception 'Solicitud no disponible' using errcode='22023'; end if;
 if exists(select 1 from auth.users u where lower(u.email)=lower(s.email) and u.email_confirmed_at is not null) then return jsonb_build_object('estado','confirmada'); end if;
 if exists(select 1 from auth.users u where lower(u.email)=lower(s.email)) then return jsonb_build_object('estado','pendiente_correo'); end if;
 if exists(select 1 from erp_control.auditoria x where x.accion='intento_invitacion_solicitud' and x.objetivo=s.id::text and x.creado_en>now()-interval '10 minutes')
  or exists(select 1 from erp_control.altas_pendientes q where q.email=lower(s.email) and q.ultimo_intento>now()-interval '10 minutes')
  or (select count(*) from erp_control.auditoria x where x.accion in ('intento_invitacion','intento_invitacion_solicitud') and x.creado_en>now()-interval '1 hour')>=10
 then raise exception 'Límite de invitaciones; inténtalo más tarde' using errcode='22023'; end if;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'intento_invitacion_solicitud',s.id::text,'{}','{}');
 return jsonb_build_object('estado','enviar','email',lower(s.email));
end $$;
revoke all on function public.erp_admin_reservar_invitacion_solicitud(uuid) from public,anon,authenticated,service_role;
grant execute on function public.erp_admin_reservar_invitacion_solicitud(uuid) to authenticated;
