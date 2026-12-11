-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261205231043 · inventario_anulacion_atomica
-- Atomically persist inventory and its associated journal without bypassing CAS, RLS or plan checks.
create or replace function erp_multi.erp_sync_inventario_cas(p_actor uuid,p_empresa uuid,p_lotes jsonb)
returns jsonb language plpgsql security invoker set search_path to '' as $$
declare lote jsonb; otros jsonb; parte jsonb; filas jsonb:='[]'::jsonb; salida jsonb; n integer; i integer:=0;
begin
 if auth.uid() is null or auth.uid() is distinct from p_actor or p_empresa is null or not erp_multi.es_admin_empresa(p_empresa) then
  raise exception 'Sesión no autorizada' using errcode='42501';
 end if;
 if jsonb_typeof(p_lotes) is distinct from 'object' or not (p_lotes ? 'movimientos_inventario') then raise exception 'Lote de inventario inválido'; end if;
 lote:=p_lotes->'movimientos_inventario'; otros:=p_lotes-'movimientos_inventario';
 if jsonb_typeof(lote) is distinct from 'array' then raise exception 'Cambios de inventario inválidos'; end if;
 n:=jsonb_array_length(lote);
 if n>1000 or (select count(distinct value->'new'->>'id') from jsonb_array_elements(lote))<>n then raise exception 'Lote demasiado grande o IDs duplicados'; end if;
 if not ((select count(*) from jsonb_object_keys(otros))=3 and otros ?& array['diario_contable','movimientos_bancarios','planillas'])
    and not ((select count(*) from jsonb_object_keys(otros))=6 and otros ?& array['gastos','pagos_cxp','ingresos','cxc','movimientos_bancarios','diario_contable']) then
  raise exception 'Lote contable inválido';
 end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('domus-multi-conta:'||p_empresa::text,0));
 while i<n loop
  select jsonb_agg(x.value order by x.ord) into parte from jsonb_array_elements(lote) with ordinality x(value,ord) where x.ord>i and x.ord<=i+100;
  filas:=filas||erp_multi.erp_sync_cas('movimientos_inventario',p_actor,p_empresa,parte);
  i:=i+100;
 end loop;
 if otros ? 'planillas' then salida:=erp_multi.erp_sync_nomina_cas(p_actor,p_empresa,otros);
 else salida:=erp_multi.erp_sync_finanzas_cas(p_actor,p_empresa,otros); end if;
 return salida||jsonb_build_object('movimientos_inventario',filas);
end $$;
revoke all on function erp_multi.erp_sync_inventario_cas(uuid,uuid,jsonb) from public,anon;
grant execute on function erp_multi.erp_sync_inventario_cas(uuid,uuid,jsonb) to authenticated;
