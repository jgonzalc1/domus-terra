-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210024011 · domus_terra_recurrente_eventos_recepcion
create table erp_control.recurrente_eventos (
 mensaje_id text primary key check(length(mensaje_id) between 1 and 200),
 evento text not null check(length(evento) between 1 and 100),
 recibido_en timestamptz not null default now(),
 objeto_id text check(length(objeto_id)<=200),
 suscripcion_externa text check(length(suscripcion_externa)<=200),
 importe_centavos bigint check(importe_centavos>=0),
 moneda text check(length(moneda)<=8),
 estado text not null default 'pendiente_conciliacion' check(estado in ('pendiente_conciliacion','conciliado','ignorado'))
);
alter table erp_control.recurrente_eventos enable row level security;
revoke all on erp_control.recurrente_eventos from public,anon,authenticated;
create function public.erp_recurrente_registrar_evento(p_mensaje text,p_evento text,p_objeto text,p_suscripcion text,p_importe bigint,p_moneda text) returns boolean language plpgsql security definer set search_path='' as $$
declare n integer;
begin
 if coalesce(auth.role(),'') <> 'service_role' then raise exception 'No autorizado' using errcode='42501';end if;
 insert into erp_control.recurrente_eventos(mensaje_id,evento,objeto_id,suscripcion_externa,importe_centavos,moneda) values(p_mensaje,p_evento,p_objeto,p_suscripcion,p_importe,p_moneda) on conflict(mensaje_id) do nothing;
 get diagnostics n=row_count;return n=1;
end $$;
revoke all on function public.erp_recurrente_registrar_evento(text,text,text,text,bigint,text) from public,anon,authenticated;
grant execute on function public.erp_recurrente_registrar_evento(text,text,text,text,bigint,text) to service_role;
create function public.erp_admin_recurrente_eventos() returns jsonb language plpgsql stable security definer set search_path='' as $$
begin perform erp_control.assert_operador();return coalesce((select jsonb_agg(to_jsonb(e) order by e.recibido_en desc) from (select * from erp_control.recurrente_eventos order by recibido_en desc limit 100) e),'[]'::jsonb);end $$;
revoke all on function public.erp_admin_recurrente_eventos() from public,anon,authenticated;
grant execute on function public.erp_admin_recurrente_eventos() to authenticated;
