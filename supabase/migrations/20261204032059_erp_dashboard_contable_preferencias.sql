-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261204032059 · erp_dashboard_contable_preferencias
create table public.dashboard_contable_preferencias (
 user_id uuid primary key references auth.users(id) on delete cascade,
 layout jsonb not null check(jsonb_typeof(layout)='array' and jsonb_array_length(layout)<=12 and octet_length(layout::text)<=4096),
 updated_at timestamptz not null default now()
);
alter table public.dashboard_contable_preferencias enable row level security;
revoke all on public.dashboard_contable_preferencias from public,anon,authenticated;
grant select,insert,update on public.dashboard_contable_preferencias to authenticated;
create policy conta_dash_select on public.dashboard_contable_preferencias for select to authenticated using(user_id=(select auth.uid()) and ((select auth.jwt())->>'aal')='aal2');
create policy conta_dash_insert on public.dashboard_contable_preferencias for insert to authenticated with check(user_id=(select auth.uid()) and ((select auth.jwt())->>'aal')='aal2');
create policy conta_dash_update on public.dashboard_contable_preferencias for update to authenticated using(user_id=(select auth.uid()) and ((select auth.jwt())->>'aal')='aal2') with check(user_id=(select auth.uid()) and ((select auth.jwt())->>'aal')='aal2');
