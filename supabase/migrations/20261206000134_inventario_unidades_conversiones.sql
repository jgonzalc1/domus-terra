-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261206000134 · inventario_unidades_conversiones
-- Units are stored in the article base unit; source units and factors are immutable transaction snapshots.
create or replace function erp_multi.erp_inv_guard_unidad_articulo()
returns trigger language plpgsql security invoker set search_path to '' as $$
declare conv jsonb; x jsonb; f numeric;
begin
 if tg_op='UPDATE' and new.unidad is distinct from old.unidad then
  if exists(select 1 from erp_multi.movimientos_inventario m where m.empresa_id=old.empresa_id and m.articulo_id=old.id)
     or exists(select 1 from erp_multi.ordenes_compra o cross join lateral jsonb_array_elements(case when jsonb_typeof(o.lineas)='array' then o.lineas else '[]'::jsonb end) l where o.empresa_id=old.empresa_id and l->>'articuloId'=old.id)
     or exists(select 1 from erp_multi.gastos g cross join lateral jsonb_array_elements(case when jsonb_typeof(g.datos_app->'compraInventario'->'lineas')='array' then g.datos_app->'compraInventario'->'lineas' else '[]'::jsonb end) l where g.empresa_id=old.empresa_id and l->>'articuloId'=old.id)
  then raise exception 'Unidad base bloqueada: el artículo tiene historial'; end if;
 end if;
 if new.datos_app ? 'conversionesUnidad' then
  conv:=new.datos_app->'conversionesUnidad';
  if jsonb_typeof(conv) is distinct from 'array' then raise exception 'Equivalencias inválidas'; end if;
  if (select count(distinct v->>'unidad') from jsonb_array_elements(conv) v)<>jsonb_array_length(conv) then raise exception 'Equivalencia repetida';end if;
  for x in select value from jsonb_array_elements(conv) loop
   f:=(x->>'factor')::numeric;
   if coalesce(x->>'unidad','')='' or x->>'unidad'=new.unidad or f is null or f<=0 or f>1000000000 then raise exception 'Equivalencia inválida';end if;
  end loop;
 end if;
 return new;
end $$;
create or replace function erp_multi.erp_inv_guard_unidad_movimiento()
returns trigger language plpgsql security invoker set search_path to '' as $$
declare base text; q numeric; f numeric; u text;
begin
 if tg_op='UPDATE' then
  if new.articulo_id is not distinct from old.articulo_id and new.unidad is not distinct from old.unidad and new.cantidad is not distinct from old.cantidad
    and new.datos_app->'unidadOperacion' is not distinct from old.datos_app->'unidadOperacion'
    and new.datos_app->'cantidadOperacion' is not distinct from old.datos_app->'cantidadOperacion'
    and new.datos_app->'factorUnidad' is not distinct from old.datos_app->'factorUnidad' then return new;end if;
  if old.datos_app ? 'unidadOperacion' then raise exception 'La equivalencia del movimiento histórico no se puede modificar';end if;
 end if;
 -- Legacy audit-only reversals may use an already historical unit.
 if coalesce(new.es_reverso,false) and not coalesce(new.datos_app ? 'unidadOperacion',false) then return new;end if;
 select a.unidad into base from erp_multi.articulos_inv a where a.empresa_id=new.empresa_id and a.id=new.articulo_id for share;
 if base is null or new.unidad is distinct from base then raise exception 'El movimiento debe registrarse en la unidad base del artículo';end if;
 if new.datos_app ? 'unidadOperacion' then
  u:=new.datos_app->>'unidadOperacion';q:=(new.datos_app->>'cantidadOperacion')::numeric;f:=(new.datos_app->>'factorUnidad')::numeric;
  if coalesce(u,'')='' or q is null or q<=0 or f is null or f<=0 or f>1000000000 or (u=base and f<>1) or new.cantidad<=0 or round(q*f,4) is distinct from new.cantidad then raise exception 'Conversión del movimiento inválida';end if;
 end if;
 return new;
end $$;
create trigger erp_inv_guard_unidad_articulo before insert or update on erp_multi.articulos_inv for each row execute function erp_multi.erp_inv_guard_unidad_articulo();
create trigger erp_inv_guard_unidad_movimiento before insert or update on erp_multi.movimientos_inventario for each row execute function erp_multi.erp_inv_guard_unidad_movimiento();
revoke all on function erp_multi.erp_inv_guard_unidad_articulo() from public,anon;
revoke all on function erp_multi.erp_inv_guard_unidad_movimiento() from public,anon;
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
   or m.cantidad is distinct from coalesce((l.value->>'cantidadBase')::numeric,(l.value->>'cantidad')::numeric)
   or (l.value ? 'cantidadBase' and (
     l.value->>'unidadBase' is distinct from m.unidad or m.datos_app->>'unidadOperacion' is distinct from l.value->>'unidad'
     or (m.datos_app->>'cantidadOperacion')::numeric is distinct from (l.value->>'cantidad')::numeric or (m.datos_app->>'factorUnidad')::numeric is distinct from (l.value->>'factorUnidad')::numeric
     or round((l.value->>'cantidad')::numeric*(l.value->>'factorUnidad')::numeric,4) is distinct from (l.value->>'cantidadBase')::numeric
     or not exists(select 1 from jsonb_array_elements(o.lineas) x where x->>'lineaId'=l.value->>'lineaId' and x->>'articuloId'=l.value->>'articuloId' and x->>'unidad'=l.value->>'unidad' and coalesce(x->>'unidadBase',x->>'unidad')=l.value->>'unidadBase' and coalesce((x->>'factorUnidad')::numeric,1)=(l.value->>'factorUnidad')::numeric)
   )) or round(m.cantidad*m.costo_unit,2) is distinct from (l.value->>'importe')::numeric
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
   or m.cantidad is distinct from coalesce((l->>'cantidadBase')::numeric,(l->>'cantidad')::numeric)
   or (l ? 'cantidadBase' and (
     l->>'unidadBase' is distinct from m.unidad or m.datos_app->>'unidadOperacion' is distinct from l->>'unidad'
     or (m.datos_app->>'cantidadOperacion')::numeric is distinct from (l->>'cantidad')::numeric or (m.datos_app->>'factorUnidad')::numeric is distinct from (l->>'factorUnidad')::numeric
     or round((l->>'cantidad')::numeric*(l->>'factorUnidad')::numeric,4) is distinct from (l->>'cantidadBase')::numeric
   )) or round(m.cantidad*m.costo_unit,2) is distinct from (l->>'importe')::numeric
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
