create table public.dashboard_preferencias (
 user_id uuid primary key references auth.users(id) on delete cascade,
 layout jsonb not null check (jsonb_typeof(layout) = 'array' and jsonb_array_length(layout) <= 10 and octet_length(layout::text) <= 4096),
 updated_at timestamptz not null default now()
);
alter table public.dashboard_preferencias enable row level security;
revoke all on table public.dashboard_preferencias from anon, authenticated, public;
grant select, insert, update on table public.dashboard_preferencias to authenticated;
create policy dashboard_select_own on public.dashboard_preferencias for select to authenticated using (user_id = (select auth.uid()) and (select auth.jwt()->>'aal') = 'aal2');
create policy dashboard_insert_own on public.dashboard_preferencias for insert to authenticated with check (user_id = (select auth.uid()) and (select auth.jwt()->>'aal') = 'aal2');
create policy dashboard_update_own on public.dashboard_preferencias for update to authenticated using (user_id = (select auth.uid()) and (select auth.jwt()->>'aal') = 'aal2') with check (user_id = (select auth.uid()) and (select auth.jwt()->>'aal') = 'aal2');
