-- Snapshot lógico consistente de tablas públicas; no incluye credenciales ni archivos.
BEGIN;
CREATE OR REPLACE FUNCTION public.erp_backup_snapshot(p_actor uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path=pg_catalog,public
AS $$
DECLARE t text; rows jsonb; result jsonb := '{}'::jsonb;
BEGIN
 IF auth.uid() IS NULL OR auth.uid() IS DISTINCT FROM p_actor THEN
   RAISE EXCEPTION 'Sesión no autorizada' USING ERRCODE='42501';
 END IF;
 FOREACH t IN ARRAY ARRAY['activos_fijos','articulos_inv','auditoria_operaciones','bitacora_obra','centros_costo','cierres_contables','clientes','contactos','cotizaciones','crm_leads','cuentas_bancarias','cuentas_contables','cxc','cxp','diario_contable','diario_partidas','empleados','fianzas','gastos','horas_maquina','ingresos','licencias_proyecto','mantenimientos','materiales','movimientos_bancarios','movimientos_inventario','ordenes_cambio','ordenes_compra','pagos_cxp','pendientes_entrega','planilla_empleados','planillas','presupuesto_contable','presupuesto_items','presupuestos','proveedores','proyectos','retenciones','seguimiento','traslados','vacaciones'] LOOP
   EXECUTE format('SELECT COALESCE(jsonb_agg(to_jsonb(r) ORDER BY id),''[]''::jsonb) FROM public.%I r',t) INTO rows;
   result := result || jsonb_build_object(t,rows);
 END LOOP;
 RETURN jsonb_build_object('format',1,'at',transaction_timestamp(),'tables',result);
END $$;
REVOKE ALL ON FUNCTION public.erp_backup_snapshot(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.erp_backup_snapshot(uuid) TO authenticated;
COMMIT;
