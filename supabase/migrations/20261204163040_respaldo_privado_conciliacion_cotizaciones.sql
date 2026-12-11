-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261204163040 · respaldo_privado_conciliacion_cotizaciones
create table if not exists erp_saas.cotizacion_respaldo_conciliacion (
  duplicado_id text primary key,
  original_id text not null,
  respaldado_en timestamptz not null default now(),
  registro_original jsonb not null,
  registro_duplicado jsonb not null,
  motivo text not null,
  check (duplicado_id <> original_id),
  check (jsonb_typeof(registro_original)='object' and jsonb_typeof(registro_duplicado)='object')
);
alter table erp_saas.cotizacion_respaldo_conciliacion enable row level security;
revoke all on erp_saas.cotizacion_respaldo_conciliacion from public, anon, authenticated, service_role;
