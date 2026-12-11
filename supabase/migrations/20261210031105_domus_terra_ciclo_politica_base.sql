-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210031105 · domus_terra_ciclo_politica_base
create table erp_control.recurrente_ciclo (
 referencia uuid primary key references erp_control.recurrente_checkout(id),
 suscripcion_id uuid not null unique references erp_saas.suscripciones(id),
 suspension_mora boolean not null default false,
 cancelacion_programada timestamptz,
 terminada_en timestamptz,
 exportacion_hasta timestamptz,
 revision_retencion_desde timestamptz,
 check(terminada_en is null or (exportacion_hasta is not null and revision_retencion_desde is not null))
);
alter table erp_control.recurrente_ciclo enable row level security;
revoke all on erp_control.recurrente_ciclo from public,anon,authenticated;
create table erp_control.recurrente_notificaciones (
 id uuid primary key default gen_random_uuid(),
 referencia uuid not null references erp_control.recurrente_checkout(id),
 tipo text not null,
 clave text not null,
 creada_en timestamptz not null default now(),
 estado text not null default 'pendiente' check(estado in ('pendiente','enviada','revision')),
 unique(referencia,tipo,clave)
);
alter table erp_control.recurrente_notificaciones enable row level security;
revoke all on erp_control.recurrente_notificaciones from public,anon,authenticated;
create table erp_control.recurrente_renovaciones (
 intent_id text primary key,
 referencia uuid not null references erp_control.recurrente_checkout(id),
 inicio timestamptz not null,
 fin timestamptz not null check(fin>inicio),
 importe_centavos bigint not null check(importe_centavos>0),
 moneda text not null check(moneda='GTQ'),
 registrada_en timestamptz not null default now(),
 unique(referencia,inicio)
);
alter table erp_control.recurrente_renovaciones enable row level security;
revoke all on erp_control.recurrente_renovaciones from public,anon,authenticated;
create function erp_control.recurrente_ciclo_alta() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if new.estado='activa' and new.suscripcion_id is not null then
 insert into erp_control.recurrente_ciclo(referencia,suscripcion_id) values(new.referencia,new.suscripcion_id) on conflict do nothing;
 insert into erp_control.recurrente_notificaciones(referencia,tipo,clave) values(new.referencia,'bienvenida','inicial') on conflict do nothing;
 end if;return new;
end $$;
revoke all on function erp_control.recurrente_ciclo_alta() from public,anon,authenticated;
create trigger recurrente_ciclo_alta after insert or update of estado on erp_control.recurrente_activaciones for each row execute function erp_control.recurrente_ciclo_alta();
create function public.erp_recurrente_vincular_suscripcion(p_ref uuid,p_checkout text,p_externa text) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'No autorizado' using errcode='42501';end if;
 if p_externa is null or p_externa !~ '^[A-Za-z0-9_-]{1,200}$' then raise exception 'Referencia inválida';end if;
 update erp_control.recurrente_checkout set suscripcion_externa=p_externa where id=p_ref and checkout_externo=p_checkout and estado='confirmado' and (suscripcion_externa is null or suscripcion_externa=p_externa);
 return found;
end $$;
revoke all on function public.erp_recurrente_vincular_suscripcion(uuid,text,text) from public,anon,authenticated;
grant execute on function public.erp_recurrente_vincular_suscripcion(uuid,text,text) to service_role;
