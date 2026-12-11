-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261204035713 · backup_snapshot_v2_include_preferences_and_identity
create function public.erp_backup_snapshot_v2(p_actor uuid) returns jsonb
language plpgsql stable security invoker set search_path = pg_catalog, public
as $fn$
declare snapshot jsonb; extra jsonb;
begin
  if auth.uid() is null or auth.uid() is distinct from p_actor or coalesce(auth.jwt()->>'aal','') <> 'aal2' then
    raise exception 'Sesión no autorizada o sin MFA' using errcode='42501';
  end if;
  snapshot := public.erp_backup_snapshot(p_actor);
  extra := jsonb_build_object(
    'dashboard_preferencias',(select coalesce(jsonb_agg(to_jsonb(r) order by user_id),'[]'::jsonb) from public.dashboard_preferencias r),
    'dashboard_contable_preferencias',(select coalesce(jsonb_agg(to_jsonb(r) order by user_id),'[]'::jsonb) from public.dashboard_contable_preferencias r),
    'identidad_empresa',(select coalesce(jsonb_agg(to_jsonb(r) order by empresa_id),'[]'::jsonb) from public.identidad_empresa r),
    'perfil_usuario',(select coalesce(jsonb_agg(to_jsonb(r) order by user_id),'[]'::jsonb) from public.perfil_usuario r)
  );
  return jsonb_build_object('format',2,'at',snapshot->'at','tables',(snapshot->'tables')||extra);
end $fn$;
revoke all on function public.erp_backup_snapshot_v2(uuid) from public, anon, authenticated;
grant execute on function public.erp_backup_snapshot_v2(uuid) to authenticated;
