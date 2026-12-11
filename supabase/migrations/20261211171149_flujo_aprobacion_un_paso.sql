-- Flujo simplificado de contratación (autorizado por el propietario el 2026-12-11).
-- Aplicada en producción el 2026-12-11 (versión 20261211171149) con autorización del propietario.
-- 1) "Aprobar y enviar invitación" en Superadmin marca la solicitud como aprobada (estado 'revision') y la audita.
-- 2) Cuando el cliente acepta los 5 documentos vigentes de una solicitud aprobada, el pago con tarjeta queda
--    habilitado (estado 'pendiente_pago') sin un segundo paso del operador, siempre que el plan siga habilitado
--    en Recurrente y el precio coincida. Una solicitud no aprobada sigue esperando al operador.
-- No cambia precios, documentos legales, RLS ni la activación posterior al pago.

create function erp_control.solicitud_habilitar_pago(p_solicitud uuid, p_actor uuid) returns boolean
language plpgsql security definer set search_path='' as $$
declare s erp_control.solicitudes_comerciales%rowtype; u uuid;
begin
 select * into s from erp_control.solicitudes_comerciales where id=p_solicitud for update;
 if not found then return false; end if;
 if s.estado='pendiente_pago' then return true; end if;
 if s.estado<>'revision' then return false; end if;
 if not exists(select 1 from erp_control.legal_control where singleton and obligatorio for share) then return false; end if;
 lock table erp_control.legal_vigentes in share mode;
 select id into u from auth.users where lower(email)=lower(s.email) and email_confirmed_at is not null and (banned_until is null or banned_until<=now());
 if u is null or (select count(*) from erp_control.legal_vigentes)<>5 or exists(select 1 from erp_control.legal_vigentes v where not exists(select 1 from erp_control.solicitud_aceptaciones e where e.solicitud_id=s.id and e.usuario_id=u and e.edicion_id=v.edicion_id and e.declara_autorizacion)) then return false; end if;
 if not exists(select 1 from erp_control.recurrente_planes r join erp_saas.planes p on p.codigo=r.plan where r.plan=s.plan and r.habilitado and p.publicado and p.precio_mensual=s.precio and p.moneda=s.moneda for share of r,p) then return false; end if;
 update erp_control.solicitudes_comerciales set estado='pendiente_pago' where id=s.id;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(p_actor,'autorizar_checkout_recurrente',s.id::text,jsonb_build_object('estado',s.estado),jsonb_build_object('estado','pendiente_pago','proveedor','recurrente','origen','aprobacion_previa'));
 return true;
end $$;
revoke all on function erp_control.solicitud_habilitar_pago(uuid,uuid) from public,anon,authenticated,service_role;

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
 if exists(select 1 from auth.users u where lower(u.email)=lower(s.email) and u.email_confirmed_at is not null) then return jsonb_build_object('estado','confirmada'); end if;
 if exists(select 1 from auth.users u where lower(u.email)=lower(s.email)) then return jsonb_build_object('estado','pendiente_correo'); end if;
 if exists(select 1 from erp_control.auditoria x where x.accion='intento_invitacion_solicitud' and x.objetivo=s.id::text and x.creado_en>now()-interval '10 minutes')
  or exists(select 1 from erp_control.altas_pendientes q where q.email=lower(s.email) and q.ultimo_intento>now()-interval '10 minutes')
  or (select count(*) from erp_control.auditoria x where x.accion in ('intento_invitacion','intento_invitacion_solicitud') and x.creado_en>now()-interval '1 hour')>=10
 then raise exception 'Límite de invitaciones; inténtalo más tarde' using errcode='22023'; end if;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'intento_invitacion_solicitud',s.id::text,'{}','{}');
 return jsonb_build_object('estado','enviar','email',lower(s.email));
end $$;

create or replace function public.erp_solicitud_legal_aceptar(p_solicitud uuid, p_ediciones uuid[], p_autorizado boolean) returns jsonb
language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.legal_actor(); ids uuid[]; s erp_control.solicitudes_comerciales%rowtype;
begin
 if p_autorizado is distinct from true then raise exception 'Debe declarar autorización'; end if;
 select * into s from erp_control.solicitudes_comerciales where id=p_solicitud and estado in ('recibida','revision','pendiente_pago') for update;
 if not found or not exists(select 1 from auth.users where id=a and lower(email)=lower(s.email)) then raise exception 'Solicitud no autorizada' using errcode='42501';end if;
 if not exists(select 1 from erp_control.legal_control where singleton and obligatorio for share) then raise exception 'Aceptación legal no habilitada';end if;
 lock table erp_control.legal_vigentes in share mode;
 select array_agg(edicion_id order by edicion_id) into ids from erp_control.legal_vigentes;
 if cardinality(ids) is distinct from 5 or p_ediciones is null or cardinality(p_ediciones)<>5 or (select array_agg(x order by x) from unnest(p_ediciones) x) is distinct from ids then raise exception 'Documentos vigentes incompletos o modificados';end if;
 insert into erp_control.solicitud_aceptaciones(solicitud_id,usuario_id,edicion_id,declara_autorizacion) select s.id,a,x,true from unnest(ids) x on conflict do nothing;
 -- Solo una solicitud ya aprobada por el operador queda lista para pagar.
 return jsonb_build_object('solicitud_id',s.id,'aceptado',true,'pago_habilitado',erp_control.solicitud_habilitar_pago(s.id,a));
end $$;
