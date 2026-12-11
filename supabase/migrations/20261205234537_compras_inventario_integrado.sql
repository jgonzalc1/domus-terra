-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261205234537 · compras_inventario_integrado
-- Purchase, receipt, stock and journal are confirmed in one tenant-scoped CAS transaction.
create or replace function erp_multi.erp_sync_compras_inv_cas(p_actor uuid,p_empresa uuid,p_lotes jsonb)
returns jsonb language plpgsql security invoker set search_path to '' as $$
declare t text; lote jsonb; parte jsonb; filas jsonb; salida jsonb:='{}'::jsonb; n integer; i integer;
begin
 if auth.uid() is null or auth.uid() is distinct from p_actor or p_empresa is null or not erp_multi.es_admin_empresa(p_empresa) then
  raise exception 'Sesión no autorizada' using errcode='42501';
 end if;
 if jsonb_typeof(p_lotes) is distinct from 'object' or (select count(*) from jsonb_object_keys(p_lotes))<>9 or not(p_lotes ?& array['ordenes_compra','gastos','pagos_cxp','ingresos','cxc','movimientos_bancarios','movimientos_inventario','diario_contable','planillas']) then raise exception 'Lote de compras e inventario inválido';end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('domus-multi-conta:'||p_empresa::text,0));
 foreach t in array array['ordenes_compra','gastos','pagos_cxp','ingresos','cxc','movimientos_bancarios','movimientos_inventario','diario_contable','planillas'] loop
  lote:=p_lotes->t;
  if jsonb_typeof(lote) is distinct from 'array' then raise exception 'Cambios inválidos';end if;
  n:=jsonb_array_length(lote);
  if n>1000 or (select count(distinct value->'new'->>'id') from jsonb_array_elements(lote))<>n then raise exception 'Lote demasiado grande o IDs duplicados';end if;
  i:=0;filas:='[]'::jsonb;
  while i<n loop
   select jsonb_agg(x.value order by x.ord) into parte from jsonb_array_elements(lote) with ordinality x(value,ord) where x.ord>i and x.ord<=i+100;
   filas:=filas||erp_multi.erp_sync_cas(t,p_actor,p_empresa,parte);i:=i+100;
  end loop;
  salida:=salida||jsonb_build_object(t,filas);
 end loop;

 -- A receipt cannot exceed the quantity ordered, or refer to a missing order line.
 if exists(
  with recepciones as (
   select o.id, o.lineas, r.value as r
   from erp_multi.ordenes_compra o
   cross join lateral jsonb_array_elements(case when jsonb_typeof(o.datos_app->'recepcionesInv')='array' then o.datos_app->'recepcionesInv' else '[]'::jsonb end) r
   where o.empresa_id=p_empresa
  ), recibidos as (
   select r.id, l.value->>'lineaId' linea, sum((l.value->>'cantidad')::numeric) cantidad
   from recepciones r cross join lateral jsonb_array_elements(r.r->'lineas') l
   where not coalesce((r.r->>'anulado')::boolean,false)
   group by r.id,l.value->>'lineaId'
  )
  select 1 from recibidos q join erp_multi.ordenes_compra o on o.empresa_id=p_empresa and o.id=q.id
  where q.linea is null or q.cantidad<=0 or not exists(
   select 1 from jsonb_array_elements(o.lineas) x where x->>'lineaId'=q.linea and (x->>'cantidad')::numeric>=q.cantidad)
 ) then raise exception 'Recepción excede la cantidad ordenada o línea inexistente';end if;

 -- Every inventory receipt must have the exact physical movement and its accounting counterpart.
 if exists(
  select 1
  from erp_multi.ordenes_compra o
  cross join lateral jsonb_array_elements(case when jsonb_typeof(o.datos_app->'recepcionesInv')='array' then o.datos_app->'recepcionesInv' else '[]'::jsonb end) r
  cross join lateral jsonb_array_elements(r.value->'lineas') l
  left join erp_multi.movimientos_inventario m on m.empresa_id=p_empresa and m.id=l.value->>'movimientoId'
  left join erp_multi.diario_contable d on d.empresa_id=p_empresa and d.id='asiento_inv_'||m.id
  where o.empresa_id=p_empresa and coalesce(l.value->>'articuloId','')<>'' and (
   m.id is null or m.articulo_id is distinct from l.value->>'articuloId' or m.oc_id is distinct from o.id
   or m.datos_app->>'compraRecepcionId' is distinct from r.value->>'id' or m.tipo is distinct from 'entrada' or coalesce(m.es_reverso,false)
   or m.cantidad is distinct from (l.value->>'cantidad')::numeric or round(m.cantidad*m.costo_unit,2) is distinct from (l.value->>'importe')::numeric
   or coalesce(m.anulado,false) is distinct from coalesce((r.value->>'anulado')::boolean,false)
   or d.id is null or coalesce(d.anulado,false) is distinct from coalesce(m.anulado,false)
   or not exists(select 1 from erp_multi.diario_partidas p where p.empresa_id=p_empresa and p.asiento_id=d.id and p.tipo='D' and p.cuenta_codigo='1120' and p.monto=(l.value->>'importe')::numeric)
   or not exists(select 1 from erp_multi.diario_partidas p where p.empresa_id=p_empresa and p.asiento_id=d.id and p.tipo='C' and p.cuenta_codigo='2103' and p.monto=(l.value->>'importe')::numeric)
  )
 ) then raise exception 'Recepción, inventario y asiento no coinciden';end if;

 -- A physical receipt can belong to exactly one active supplier invoice.
 if exists(
  select g.oc_id,i.value from erp_multi.gastos g
  cross join lateral jsonb_array_elements_text(case when jsonb_typeof(g.datos_app->'compraInventario'->'recepcionIds')='array' then g.datos_app->'compraInventario'->'recepcionIds' else '[]'::jsonb end) i
  where g.empresa_id=p_empresa and g.estado<>'anulado' and g.datos_app->'compraInventario'->>'modo'='oc'
  group by g.oc_id,i.value having count(*)>1
 ) then raise exception 'La recepción ya fue facturada';end if;

 if exists(
  select 1 from erp_multi.gastos g
  left join erp_multi.ordenes_compra o on o.empresa_id=p_empresa and o.id=g.oc_id
  where g.empresa_id=p_empresa and g.estado<>'anulado' and g.datos_app->'compraInventario'->>'modo'='oc' and (
   o.id is null or o.proveedor_id is distinct from g.proveedor_id or o.estado not in ('recibida','recibida_parcial')
   or jsonb_array_length(g.datos_app->'compraInventario'->'recepcionIds')=0
   or (select count(*) from jsonb_array_elements(o.datos_app->'recepcionesInv') r where not coalesce((r->>'anulado')::boolean,false) and g.datos_app->'compraInventario'->'recepcionIds' ? (r->>'id')) is distinct from jsonb_array_length(g.datos_app->'compraInventario'->'recepcionIds')::bigint
   or (select coalesce(sum((l->>'importe')::numeric),0) from jsonb_array_elements(o.datos_app->'recepcionesInv') r cross join lateral jsonb_array_elements(r->'lineas') l where not coalesce((r->>'anulado')::boolean,false) and g.datos_app->'compraInventario'->'recepcionIds' ? (r->>'id')) is distinct from g.subtotal
  )
 ) then raise exception 'Factura no corresponde a recepciones pendientes vigentes';end if;

 -- Direct invoices are also linked to precisely the stock movements they created.
 if exists(
  select 1 from erp_multi.gastos g
  cross join lateral jsonb_array_elements(case when jsonb_typeof(g.datos_app->'compraInventario'->'lineas')='array' then g.datos_app->'compraInventario'->'lineas' else '[]'::jsonb end) l
  left join erp_multi.movimientos_inventario m on m.empresa_id=p_empresa and m.id=l->>'movimientoId'
  where g.empresa_id=p_empresa and g.datos_app->'compraInventario'->>'modo'='directa' and (
   m.id is null or m.articulo_id is distinct from l->>'articuloId' or m.datos_app->>'compraFacturaId' is distinct from g.id or m.tipo is distinct from 'entrada' or coalesce(m.es_reverso,false)
   or m.cantidad is distinct from (l->>'cantidad')::numeric or round(m.cantidad*m.costo_unit,2) is distinct from (l->>'importe')::numeric
   or coalesce(m.anulado,false) is distinct from (g.estado='anulado')
  )
 ) then raise exception 'Factura directa e inventario no coinciden';end if;

 -- Verify the debit for the inventory portion: receipt-clearing (2103) or inventory (1120).
 if exists(
  select 1 from erp_multi.gastos g where g.empresa_id=p_empresa and g.estado<>'anulado' and g.datos_app->'compraInventario'->>'modo' in ('oc','directa') and (
   coalesce((select sum(p.monto) from erp_multi.diario_contable d join erp_multi.diario_partidas p on p.empresa_id=d.empresa_id and p.asiento_id=d.id
     where d.empresa_id=p_empresa and d.id='asi-gasto-'||g.id and not coalesce(d.anulado,false) and p.tipo='D' and p.cuenta_codigo=case when g.datos_app->'compraInventario'->>'modo'='oc' then '2103' else '1120' end),0)
     is distinct from (g.datos_app->'compraInventario'->>'inventario')::numeric
  )
 ) then raise exception 'Asiento de factura no corresponde al costo de inventario';end if;
 return salida;
end $$;
revoke all on function erp_multi.erp_sync_compras_inv_cas(uuid,uuid,jsonb) from public,anon;
grant execute on function erp_multi.erp_sync_compras_inv_cas(uuid,uuid,jsonb) to authenticated;
