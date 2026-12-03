-- Fase 5: metadatos de cuatro contratos y escritura optimista por tabla.
-- Sólo cambios aditivos; sin DELETE ni cambios en RLS.
BEGIN;
ALTER TABLE public.presupuestos ADD COLUMN IF NOT EXISTS datos_app jsonb NOT NULL DEFAULT '{}'::jsonb;
ALTER TABLE public.presupuesto_items ADD COLUMN IF NOT EXISTS datos_app jsonb NOT NULL DEFAULT '{}'::jsonb;
ALTER TABLE public.cxp ADD COLUMN IF NOT EXISTS datos_app jsonb NOT NULL DEFAULT '{}'::jsonb;
ALTER TABLE public.seguimiento ADD COLUMN IF NOT EXISTS datos_app jsonb NOT NULL DEFAULT '{}'::jsonb;

CREATE OR REPLACE FUNCTION public.erp_sync_cas(p_table text,p_actor uuid,p_changes jsonb)
RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path = pg_catalog, public
AS $$
DECLARE change jsonb; proposed jsonb; expected jsonb; actual jsonb; result jsonb := '[]'::jsonb;
        row_id text; cols text; rel regclass; invalid boolean;
BEGIN
 IF auth.uid() IS NULL OR auth.uid() IS DISTINCT FROM p_actor THEN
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
 rel := to_regclass(format('public.%I',p_table));
 FOR change IN SELECT value FROM jsonb_array_elements(p_changes) LOOP
   proposed := change->'new'; expected := NULLIF(change->'expected','null'::jsonb);
   row_id := proposed->>'id'; actual := NULL;
   IF jsonb_typeof(proposed) IS DISTINCT FROM 'object' OR coalesce(row_id,'')='' OR NOT change ? 'expected'
       OR (expected IS NOT NULL AND (jsonb_typeof(expected)<>'object' OR expected->>'id' IS DISTINCT FROM row_id)) THEN
      RAISE EXCEPTION 'Identidad o versión inválida';
   END IF;
   SELECT EXISTS(SELECT 1 FROM jsonb_object_keys(proposed) AS k(key)
     WHERE NOT EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid=rel AND a.attname=k.key
       AND a.attnum>0 AND NOT a.attisdropped AND a.attgenerated='' AND a.attidentity='')) INTO invalid;
   IF invalid THEN RAISE EXCEPTION 'Columna no escribible'; END IF;
   IF EXISTS(SELECT 1 FROM jsonb_array_elements(result) r WHERE r->>'id'=row_id) THEN RAISE EXCEPTION 'ID duplicado'; END IF;
   SELECT string_agg(format('%I',key),',' ORDER BY key) INTO cols FROM jsonb_object_keys(proposed) x(key);
   -- La comparación y la escritura suceden bajo el mismo bloqueo de fila.
   EXECUTE format('SELECT to_jsonb(t) FROM public.%I t WHERE id=$1 FOR UPDATE',p_table) INTO actual USING row_id;
   IF actual IS DISTINCT FROM expected THEN RAISE EXCEPTION 'Conflicto de versión: %',row_id USING ERRCODE='40001'; END IF;
   IF expected IS NULL THEN
     EXECUTE format('INSERT INTO public.%I AS t (%s) SELECT %s FROM jsonb_populate_record(NULL::public.%I,$1) ON CONFLICT (id) DO NOTHING RETURNING to_jsonb(t)',p_table,cols,cols,p_table) INTO actual USING proposed;
   ELSE
     EXECUTE format('UPDATE public.%I AS t SET (%s)=(SELECT %s FROM jsonb_populate_record(NULL::public.%I,$1)) WHERE id=$2 RETURNING to_jsonb(t)',p_table,cols,cols,p_table) INTO actual USING proposed,row_id;
   END IF;
   IF actual IS NULL THEN RAISE EXCEPTION 'Escritura no confirmada: %',row_id USING ERRCODE='40001'; END IF;
   result := result || jsonb_build_array(actual);
 END LOOP;
 RETURN result;
END $$;
REVOKE ALL ON FUNCTION public.erp_sync_cas(text,uuid,jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.erp_sync_cas(text,uuid,jsonb) TO authenticated;
COMMIT;
