-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210025753 · domus_terra_checkout_recurrente_idempotente
alter table erp_control.recurrente_checkout add column precio_externo text, add column url_checkout text, add column intento_en timestamptz;
create function public.erp_recurrente_checkout_preparar(p_referencia uuid,p_precio text) returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.legal_actor(); c erp_control.recurrente_checkout%rowtype;
begin
 select * into c from erp_control.recurrente_checkout where id=p_referencia and usuario_id=a for update;
 if not found then raise exception 'No autorizado' using errcode='42501';end if;
 perform public.erp_cliente_reservar_checkout(c.solicitud_id);
 if c.estado not in ('reservado','creado') then raise exception 'Checkout no disponible';end if;
 if p_precio is null or p_precio !~ '^price_[a-zA-Z0-9_-]+$' then raise exception 'Precio inválido';end if;
 if c.precio_externo is not null and c.precio_externo<>p_precio then raise exception 'Precio cambiado; requiere revisión';end if;
 if c.estado='reservado' and c.intento_en < now()-interval '23 hours' then raise exception 'Intento antiguo; requiere revisión';end if;
 update erp_control.recurrente_checkout set precio_externo=p_precio,intento_en=coalesce(intento_en,now()) where id=c.id returning * into c;
 return jsonb_build_object('referencia',c.id,'precio_externo',c.precio_externo,'intento_en',c.intento_en,'url',c.url_checkout,'estado',c.estado);
end $$;
revoke all on function public.erp_recurrente_checkout_preparar(uuid,text) from public,anon,authenticated;
grant execute on function public.erp_recurrente_checkout_preparar(uuid,text) to authenticated;
create function public.erp_recurrente_checkout_guardar(p_referencia uuid,p_externo text,p_url text,p_precio text) returns boolean language plpgsql security definer set search_path='' as $$
declare c erp_control.recurrente_checkout%rowtype;
begin
 if coalesce(auth.role(),'')<>'service_role' then raise exception 'No autorizado' using errcode='42501';end if;
 if p_externo is null or p_externo !~ '^ch_[a-zA-Z0-9_-]+$' or p_url is distinct from ('https://app.recurrente.com/checkout-session/'||p_externo) then raise exception 'Checkout inválido';end if;
 select * into c from erp_control.recurrente_checkout where id=p_referencia and precio_externo=p_precio for update;
 if not found or c.estado not in ('reservado','creado') or (c.checkout_externo is not null and c.checkout_externo<>p_externo) then raise exception 'Referencia inválida';end if;
 update erp_control.recurrente_checkout set checkout_externo=p_externo,url_checkout=p_url,estado='creado' where id=c.id;
 return true;
end $$;
revoke all on function public.erp_recurrente_checkout_guardar(uuid,text,text,text) from public,anon,authenticated;
grant execute on function public.erp_recurrente_checkout_guardar(uuid,text,text,text) to service_role;
