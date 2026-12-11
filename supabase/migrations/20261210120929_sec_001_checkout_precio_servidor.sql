-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210120929 · sec_001_checkout_precio_servidor
create or replace function public.erp_recurrente_checkout_preparar(p_referencia uuid,p_precio text,p_usuario uuid,p_sesion uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare c erp_control.recurrente_checkout%rowtype; s erp_control.solicitudes_comerciales%rowtype; solicitud uuid;
begin
 if coalesce(auth.jwt()->>'role','') <> 'service_role' then raise exception 'No autorizado' using errcode='42501';end if;
 if not exists(select 1 from auth.sessions ss join auth.users u on u.id=ss.user_id where ss.id=p_sesion and ss.user_id=p_usuario and (ss.not_after is null or ss.not_after>now()) and u.email_confirmed_at is not null and (u.banned_until is null or u.banned_until<=now())) then raise exception 'Sesión no autorizada' using errcode='42501';end if;
 select solicitud_id into solicitud from erp_control.recurrente_checkout where id=p_referencia and usuario_id=p_usuario;
 if not found then raise exception 'No autorizado' using errcode='42501';end if;
 select * into s from erp_control.solicitudes_comerciales where id=solicitud and estado='pendiente_pago' for update;
 if not found or not exists(select 1 from auth.users where id=p_usuario and lower(email)=lower(s.email)) then raise exception 'Solicitud no autorizada' using errcode='42501';end if;
 if not exists(select 1 from erp_control.legal_control where singleton and obligatorio for share) then raise exception 'Control legal no habilitado';end if;
 lock table erp_control.legal_vigentes in share mode;
 if (select count(*) from erp_control.legal_vigentes)<>5 or exists(select 1 from erp_control.legal_vigentes v where not exists(select 1 from erp_control.solicitud_aceptaciones e where e.solicitud_id=s.id and e.usuario_id=p_usuario and e.edicion_id=v.edicion_id)) then raise exception 'Falta aceptación legal vigente';end if;
 if not exists(select 1 from erp_control.recurrente_planes r join erp_saas.planes p on p.codigo=r.plan where r.plan=s.plan and r.habilitado and p.publicado and p.precio_mensual=s.precio and p.moneda=s.moneda) then raise exception 'Pago no habilitado o tarifa modificada';end if;
 select * into c from erp_control.recurrente_checkout where id=p_referencia and solicitud_id=s.id and usuario_id=p_usuario for update;
 if not found or c.plan<>s.plan or c.importe_centavos<>(s.precio*100)::bigint or c.moneda<>s.moneda or c.estado not in ('reservado','creado') then raise exception 'Reserva no disponible';end if;
 if p_precio is null or p_precio !~ '^price_[a-zA-Z0-9_-]+$' then raise exception 'Precio inválido';end if;
 if c.precio_externo is not null and c.precio_externo<>p_precio then raise exception 'Precio cambiado; requiere revisión';end if;
 if c.estado='reservado' and c.intento_en < now()-interval '23 hours' then raise exception 'Intento antiguo; requiere revisión';end if;
 update erp_control.recurrente_checkout set precio_externo=p_precio,intento_en=coalesce(intento_en,now()) where id=c.id returning * into c;
 return jsonb_build_object('referencia',c.id,'precio_externo',c.precio_externo,'intento_en',c.intento_en,'url',c.url_checkout,'estado',c.estado);
end $$;
revoke all on function public.erp_recurrente_checkout_preparar(uuid,text,uuid,uuid) from public,anon,authenticated;
grant execute on function public.erp_recurrente_checkout_preparar(uuid,text,uuid,uuid) to service_role;
revoke all on function public.erp_recurrente_checkout_preparar(uuid,text) from public,anon,authenticated,service_role;
