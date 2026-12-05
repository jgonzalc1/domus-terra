-- Prototipo de RPC por empresa. No se activa API ni se conceden permisos en producción.
CREATE OR REPLACE FUNCTION erp_multi.erp_sync_cas(p_table text, p_actor uuid, p_empresa uuid, p_changes jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE change jsonb; proposed jsonb; expected jsonb; actual jsonb; result jsonb := '[]'::jsonb;
        row_id text; cols text; rel regclass; invalid boolean;
BEGIN
 IF auth.uid() IS NULL OR auth.uid() IS DISTINCT FROM p_actor OR p_empresa IS NULL OR NOT erp_multi.es_admin_empresa(p_empresa) THEN
   RAISE EXCEPTION 'Sesión no autorizada' USING ERRCODE='42501';
 END IF;
 IF p_table IS NULL OR NOT p_table = ANY(ARRAY[
 'clientes','proveedores','proyectos','cotizaciones','cuentas_contables','cuentas_bancarias','activos_fijos','empleados',
 'articulos_inv','presupuestos','presupuesto_items','ordenes_compra','gastos','pagos_cxp','ingresos','cxc','cxp',
 'movimientos_bancarios','movimientos_inventario','retenciones','seguimiento','diario_contable','planillas','vacaciones',
 'mantenimientos','centros_costo','crm_leads','bitacora_obra','ordenes_cambio','fianzas','licencias_proyecto',
 'pendientes_entrega','horas_maquina','traslados','presupuesto_contable','cierres_contables']) THEN
   RAISE EXCEPTION 'Tabla no autorizada' USING ERRCODE='42501';
 END IF;
 IF jsonb_typeof(p_changes) IS DISTINCT FROM 'array' OR jsonb_array_length(p_changes) NOT BETWEEN 1 AND 100 THEN
   RAISE EXCEPTION 'Lote inválido';
 END IF;
 rel := to_regclass(format('erp_multi.%I',p_table));
 FOR change IN SELECT value FROM jsonb_array_elements(p_changes) LOOP
   proposed := change->'new'; expected := NULLIF(change->'expected','null'::jsonb);
   row_id := proposed->>'id'; actual := NULL;
   IF jsonb_typeof(proposed) IS DISTINCT FROM 'object' OR coalesce(row_id,'')='' OR NOT change ? 'expected'
       OR (expected IS NOT NULL AND (jsonb_typeof(expected)<>'object' OR expected->>'id' IS DISTINCT FROM row_id)) THEN
      RAISE EXCEPTION 'Identidad o versión inválida';
   END IF;
   IF (proposed ? 'empresa_id' AND proposed->>'empresa_id' IS DISTINCT FROM p_empresa::text) OR (expected IS NOT NULL AND expected->>'empresa_id' IS DISTINCT FROM p_empresa::text) THEN RAISE EXCEPTION 'Identidad empresarial inválida' USING ERRCODE='42501'; END IF;
   proposed:=proposed||jsonb_build_object('empresa_id',p_empresa);
   SELECT EXISTS(SELECT 1 FROM jsonb_object_keys(proposed) AS k(key)
     WHERE NOT EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid=rel AND a.attname=k.key
       AND a.attnum>0 AND NOT a.attisdropped AND a.attgenerated='' AND a.attidentity='')) INTO invalid;
   IF invalid THEN RAISE EXCEPTION 'Columna no escribible'; END IF;
   IF EXISTS(SELECT 1 FROM jsonb_array_elements(result) r WHERE r->>'id'=row_id) THEN RAISE EXCEPTION 'ID duplicado'; END IF;
   SELECT string_agg(format('%I',key),',' ORDER BY key) INTO cols FROM jsonb_object_keys(proposed) x(key);
   EXECUTE format('SELECT to_jsonb(t) FROM erp_multi.%I t WHERE empresa_id=$1 AND id=$2 FOR UPDATE',p_table) INTO actual USING p_empresa,row_id;
   IF actual IS DISTINCT FROM expected THEN RAISE EXCEPTION 'Conflicto de versión: %',row_id USING ERRCODE='40001'; END IF;
   IF expected IS NULL THEN
     EXECUTE format('INSERT INTO erp_multi.%I AS t (%s) SELECT %s FROM jsonb_populate_record(NULL::erp_multi.%I,$1) ON CONFLICT (empresa_id,id) DO NOTHING RETURNING to_jsonb(t)',p_table,cols,cols,p_table) INTO actual USING proposed;
   ELSE
     EXECUTE format('UPDATE erp_multi.%I AS t SET (%s)=(SELECT %s FROM jsonb_populate_record(NULL::erp_multi.%I,$1)) WHERE empresa_id=$2 AND id=$3 RETURNING to_jsonb(t)',p_table,cols,cols,p_table) INTO actual USING proposed,p_empresa,row_id;
   END IF;
   IF actual IS NULL THEN RAISE EXCEPTION 'Escritura no confirmada: %',row_id USING ERRCODE='40001'; END IF;
   result := result || jsonb_build_array(actual);
 END LOOP;
 RETURN result;
END $function$;

CREATE OR REPLACE FUNCTION erp_multi.erp_sync_nomina_cas(p_actor uuid, p_empresa uuid, p_lotes jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare t text; changes jsonb; part jsonb; resultado jsonb:='{}'::jsonb; rows_ jsonb; n int; i int;
begin
  if auth.uid() is null or auth.uid() is distinct from p_actor or p_empresa is null or not erp_multi.es_admin_empresa(p_empresa) then
    raise exception 'Sesión AAL2 no autorizada' using errcode='42501';
  end if;
  if jsonb_typeof(p_lotes) is distinct from 'object' or
    (select count(*) from jsonb_object_keys(p_lotes))<>3 or
    not (p_lotes ?& array['diario_contable','movimientos_bancarios','planillas']) then raise exception 'Lote contable inválido'; end if;
  perform pg_advisory_xact_lock(pg_catalog.hashtextextended('domus-multi-conta:'||p_empresa::text,0));
  foreach t in array array['diario_contable','movimientos_bancarios','planillas'] loop
    changes:=p_lotes->t;
    if jsonb_typeof(changes) is distinct from 'array' then raise exception 'Cambios inválidos'; end if;
    n:=jsonb_array_length(changes);
    if n>1000 then raise exception 'Lote contable demasiado grande'; end if;
    rows_:='[]'::jsonb;
    if n>0 then
      if (select count(distinct value->'new'->>'id') from jsonb_array_elements(changes))<>n then raise exception 'Identidades faltantes o repetidas'; end if;
      i:=0;
      while i<n loop
        select jsonb_agg(x.value order by x.ord) into part from jsonb_array_elements(changes) with ordinality as x(value,ord) where x.ord>i and x.ord<=i+100;
        rows_:=rows_||erp_multi.erp_sync_cas(t,p_actor,p_empresa,part);
        i:=i+100;
      end loop;
    end if;
    resultado:=resultado||jsonb_build_object(t,rows_);
  end loop;
  return resultado;
end $function$;

CREATE FUNCTION erp_multi.erp_backup_snapshot(p_actor uuid,p_empresa uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path='' AS $function$
DECLARE t text; items jsonb; snapshot jsonb:='{}'::jsonb;
BEGIN
  IF auth.uid() IS NULL OR auth.uid() IS DISTINCT FROM p_actor OR p_empresa IS NULL OR NOT erp_multi.es_admin_empresa(p_empresa) THEN RAISE EXCEPTION 'Empresa o sesión no autorizada' USING ERRCODE='42501'; END IF;
  FOREACH t IN ARRAY ARRAY['activos_fijos','articulos_inv','bitacora_obra','centros_costo','cierres_contables','clientes','contactos','cotizaciones','crm_leads','cuentas_bancarias','cuentas_contables','cxc','cxp','diario_contable','diario_partidas','empleados','fianzas','gastos','horas_maquina','ingresos','licencias_proyecto','mantenimientos','materiales','movimientos_bancarios','movimientos_inventario','ordenes_cambio','ordenes_compra','pagos_cxp','pendientes_entrega','planilla_empleados','planillas','presupuesto_contable','presupuesto_items','presupuestos','proveedores','proyectos','retenciones','seguimiento','traslados','vacaciones','auditoria_operaciones'] LOOP
    EXECUTE format('SELECT coalesce(jsonb_agg(to_jsonb(r) ORDER BY id),''[]''::jsonb) FROM erp_multi.%I r WHERE empresa_id=$1',t) INTO items USING p_empresa;
    snapshot:=snapshot||jsonb_build_object(t,items);
  END LOOP;
  -- Preferencias personales no forman parte de una copia empresarial.
  SELECT coalesce(jsonb_agg(to_jsonb(r) ORDER BY empresa_id),'[]'::jsonb) INTO items FROM public.identidad_empresa r WHERE empresa_id=p_empresa;
  snapshot:=snapshot||jsonb_build_object('identidad_empresa',items);
  RETURN jsonb_build_object('format',3,'empresa_id',p_empresa,'at',now(),'tables',snapshot);
END; $function$;

REVOKE ALL ON FUNCTION erp_multi.erp_sync_cas(text,uuid,uuid,jsonb),erp_multi.erp_sync_nomina_cas(uuid,uuid,jsonb),erp_multi.erp_backup_snapshot(uuid,uuid) FROM PUBLIC,anon,authenticated;
