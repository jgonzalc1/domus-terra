BEGIN;
CREATE SCHEMA erp_multi_test_auth;
CREATE TABLE erp_multi_test_auth.empresas(id uuid PRIMARY KEY,activa boolean NOT NULL);
CREATE TABLE erp_multi_test_auth.roles_catalogo(clave text PRIMARY KEY,habilitado boolean NOT NULL);
CREATE TABLE erp_multi_test_auth.membresias(empresa_id uuid,usuario_id uuid,rol text,activa boolean);
INSERT INTO erp_multi_test_auth.empresas VALUES('10000000-0000-4000-8000-000000000001',true),('10000000-0000-4000-8000-000000000002',true),('10000000-0000-4000-8000-000000000003',false);
INSERT INTO erp_multi_test_auth.roles_catalogo VALUES('admin',true),('lector',false);
INSERT INTO erp_multi_test_auth.membresias VALUES('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','admin',true),('10000000-0000-4000-8000-000000000002','20000000-0000-4000-8000-000000000002','admin',true),('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000003','admin',true),('10000000-0000-4000-8000-000000000002','20000000-0000-4000-8000-000000000003','admin',true),('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000004','lector',true),('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000005','admin',false),('10000000-0000-4000-8000-000000000003','20000000-0000-4000-8000-000000000007','admin',true);
CREATE TEMP TABLE aislamiento_resultados(prueba text);
GRANT SELECT, INSERT ON pg_temp.aislamiento_resultados TO authenticated;
GRANT USAGE ON SCHEMA erp_multi_test_auth TO authenticated;
GRANT SELECT ON ALL TABLES IN SCHEMA erp_multi_test_auth TO authenticated;
-- Prototipo estructural: NO habilitar API ni copiar datos hasta aprobar pruebas funcionales.
CREATE SCHEMA erp_multi_test;
REVOKE ALL ON SCHEMA erp_multi_test FROM PUBLIC,anon,authenticated;
CREATE FUNCTION erp_multi_test.es_admin_empresa(p_empresa uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT auth.uid() IS NOT NULL AND coalesce(auth.jwt()->>'aal','')='aal2' AND EXISTS(SELECT 1 FROM erp_multi_test_auth.membresias m JOIN erp_multi_test_auth.empresas e ON e.id=m.empresa_id JOIN erp_multi_test_auth.roles_catalogo r ON r.clave=m.rol WHERE m.empresa_id=p_empresa AND m.usuario_id=auth.uid() AND m.activa AND e.activa AND r.clave='admin' AND r.habilitado);
$$;
REVOKE ALL ON FUNCTION erp_multi_test.es_admin_empresa(uuid) FROM PUBLIC,anon,authenticated;
CREATE FUNCTION erp_multi_test.proteger_empresa() RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$ BEGIN IF NEW.empresa_id IS DISTINCT FROM OLD.empresa_id THEN RAISE EXCEPTION 'No se permite mover un registro entre empresas' USING ERRCODE='42501'; END IF; RETURN NEW; END $$;
REVOKE ALL ON FUNCTION erp_multi_test.proteger_empresa() FROM PUBLIC,anon,authenticated;


CREATE TABLE erp_multi_test.activos_fijos (LIKE public.activos_fijos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.activos_fijos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.activos_fijos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.activos_fijos FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.activos_fijos FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.articulos_inv (LIKE public.articulos_inv INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.articulos_inv ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.articulos_inv FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.articulos_inv FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.articulos_inv FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.bitacora_obra (LIKE public.bitacora_obra INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.bitacora_obra ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.bitacora_obra FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.bitacora_obra FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.bitacora_obra FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.centros_costo (LIKE public.centros_costo INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.centros_costo ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.centros_costo FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.centros_costo FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.centros_costo FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.cierres_contables (LIKE public.cierres_contables INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.cierres_contables ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.cierres_contables FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.cierres_contables FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.cierres_contables FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.clientes (LIKE public.clientes INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.clientes ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.clientes FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.clientes FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.clientes FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.contactos (LIKE public.contactos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.contactos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.contactos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.contactos FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.contactos FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.cotizaciones (LIKE public.cotizaciones INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.cotizaciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.cotizaciones FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.cotizaciones FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.cotizaciones FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.crm_leads (LIKE public.crm_leads INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.crm_leads ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.crm_leads FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.crm_leads FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.crm_leads FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.cuentas_bancarias (LIKE public.cuentas_bancarias INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.cuentas_bancarias ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.cuentas_bancarias FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.cuentas_bancarias FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.cuentas_bancarias FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.cuentas_contables (LIKE public.cuentas_contables INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.cuentas_contables ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.cuentas_contables FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.cuentas_contables FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.cuentas_contables FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.cxc (LIKE public.cxc INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.cxc ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.cxc FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.cxc FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.cxc FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.cxp (LIKE public.cxp INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.cxp ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.cxp FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.cxp FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.cxp FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.diario_contable (LIKE public.diario_contable INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.diario_contable ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.diario_contable FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.diario_contable FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.diario_contable FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.diario_partidas (LIKE public.diario_partidas INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.diario_partidas ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.diario_partidas FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.diario_partidas FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.diario_partidas FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.empleados (LIKE public.empleados INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.empleados ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.empleados FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.empleados FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.empleados FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.fianzas (LIKE public.fianzas INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.fianzas ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.fianzas FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.fianzas FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.fianzas FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.gastos (LIKE public.gastos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.gastos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.gastos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.gastos FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.gastos FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.horas_maquina (LIKE public.horas_maquina INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.horas_maquina ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.horas_maquina FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.horas_maquina FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.horas_maquina FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.ingresos (LIKE public.ingresos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.ingresos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.ingresos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.ingresos FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.ingresos FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.licencias_proyecto (LIKE public.licencias_proyecto INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.licencias_proyecto ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.licencias_proyecto FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.licencias_proyecto FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.licencias_proyecto FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.mantenimientos (LIKE public.mantenimientos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.mantenimientos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.mantenimientos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.mantenimientos FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.mantenimientos FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.materiales (LIKE public.materiales INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.materiales ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.materiales FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.materiales FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.materiales FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.movimientos_bancarios (LIKE public.movimientos_bancarios INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.movimientos_bancarios ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.movimientos_bancarios FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.movimientos_bancarios FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.movimientos_bancarios FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.movimientos_inventario (LIKE public.movimientos_inventario INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.movimientos_inventario ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.movimientos_inventario FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.movimientos_inventario FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.movimientos_inventario FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.ordenes_cambio (LIKE public.ordenes_cambio INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.ordenes_cambio ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.ordenes_cambio FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.ordenes_cambio FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.ordenes_cambio FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.ordenes_compra (LIKE public.ordenes_compra INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.ordenes_compra ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.ordenes_compra FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.ordenes_compra FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.ordenes_compra FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.pagos_cxp (LIKE public.pagos_cxp INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.pagos_cxp ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.pagos_cxp FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.pagos_cxp FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.pagos_cxp FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.pendientes_entrega (LIKE public.pendientes_entrega INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.pendientes_entrega ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.pendientes_entrega FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.pendientes_entrega FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.pendientes_entrega FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.planilla_empleados (LIKE public.planilla_empleados INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.planilla_empleados ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.planilla_empleados FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.planilla_empleados FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.planilla_empleados FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.planillas (LIKE public.planillas INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.planillas ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.planillas FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.planillas FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.planillas FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.presupuesto_contable (LIKE public.presupuesto_contable INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.presupuesto_contable ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.presupuesto_contable FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.presupuesto_contable FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.presupuesto_contable FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.presupuesto_items (LIKE public.presupuesto_items INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.presupuesto_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.presupuesto_items FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.presupuesto_items FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.presupuesto_items FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.presupuestos (LIKE public.presupuestos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.presupuestos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.presupuestos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.presupuestos FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.presupuestos FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.proveedores (LIKE public.proveedores INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.proveedores ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.proveedores FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.proveedores FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.proveedores FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.proyectos (LIKE public.proyectos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.proyectos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.proyectos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.proyectos FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.proyectos FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.retenciones (LIKE public.retenciones INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.retenciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.retenciones FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.retenciones FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.retenciones FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.seguimiento (LIKE public.seguimiento INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.seguimiento ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.seguimiento FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.seguimiento FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.seguimiento FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.traslados (LIKE public.traslados INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.traslados ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.traslados FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.traslados FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.traslados FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

CREATE TABLE erp_multi_test.vacaciones (LIKE public.vacaciones INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi_test.vacaciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.vacaciones FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi_test.vacaciones FOR ALL TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi_test.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi_test.vacaciones FOR EACH ROW EXECUTE FUNCTION erp_multi_test.proteger_empresa();

ALTER TABLE erp_multi_test.cuentas_contables ADD UNIQUE(empresa_id,codigo);

ALTER TABLE erp_multi_test.activos_fijos ADD FOREIGN KEY(empresa_id,proveedor_id) REFERENCES erp_multi_test.proveedores(empresa_id,id) ON DELETE SET NULL (proveedor_id);
CREATE INDEX ON erp_multi_test.activos_fijos(empresa_id,proveedor_id);

ALTER TABLE erp_multi_test.bitacora_obra ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi_test.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi_test.bitacora_obra(empresa_id,proyecto_id);

ALTER TABLE erp_multi_test.contactos ADD FOREIGN KEY(empresa_id,cliente_id) REFERENCES erp_multi_test.clientes(empresa_id,id) ON DELETE SET NULL (cliente_id);
CREATE INDEX ON erp_multi_test.contactos(empresa_id,cliente_id);

ALTER TABLE erp_multi_test.contactos ADD FOREIGN KEY(empresa_id,proveedor_id) REFERENCES erp_multi_test.proveedores(empresa_id,id) ON DELETE SET NULL (proveedor_id);
CREATE INDEX ON erp_multi_test.contactos(empresa_id,proveedor_id);

ALTER TABLE erp_multi_test.cxc ADD FOREIGN KEY(empresa_id,cliente_id) REFERENCES erp_multi_test.clientes(empresa_id,id) ON DELETE SET NULL (cliente_id);
CREATE INDEX ON erp_multi_test.cxc(empresa_id,cliente_id);

ALTER TABLE erp_multi_test.cxc ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi_test.proyectos(empresa_id,id) ON DELETE SET NULL (proyecto_id);
CREATE INDEX ON erp_multi_test.cxc(empresa_id,proyecto_id);

ALTER TABLE erp_multi_test.cxp ADD FOREIGN KEY(empresa_id,proveedor_id) REFERENCES erp_multi_test.proveedores(empresa_id,id) ON DELETE SET NULL (proveedor_id);
CREATE INDEX ON erp_multi_test.cxp(empresa_id,proveedor_id);

ALTER TABLE erp_multi_test.cxp ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi_test.proyectos(empresa_id,id) ON DELETE SET NULL (proyecto_id);
CREATE INDEX ON erp_multi_test.cxp(empresa_id,proyecto_id);

ALTER TABLE erp_multi_test.diario_partidas ADD FOREIGN KEY(empresa_id,asiento_id) REFERENCES erp_multi_test.diario_contable(empresa_id,id) ON DELETE CASCADE;
CREATE INDEX ON erp_multi_test.diario_partidas(empresa_id,asiento_id);

ALTER TABLE erp_multi_test.fianzas ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi_test.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi_test.fianzas(empresa_id,proyecto_id);

ALTER TABLE erp_multi_test.gastos ADD FOREIGN KEY(empresa_id,proveedor_id) REFERENCES erp_multi_test.proveedores(empresa_id,id) ON DELETE SET NULL (proveedor_id);
CREATE INDEX ON erp_multi_test.gastos(empresa_id,proveedor_id);

ALTER TABLE erp_multi_test.gastos ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi_test.proyectos(empresa_id,id) ON DELETE SET NULL (proyecto_id);
CREATE INDEX ON erp_multi_test.gastos(empresa_id,proyecto_id);

ALTER TABLE erp_multi_test.horas_maquina ADD FOREIGN KEY(empresa_id,activo_id) REFERENCES erp_multi_test.activos_fijos(empresa_id,id) ;
CREATE INDEX ON erp_multi_test.horas_maquina(empresa_id,activo_id);

ALTER TABLE erp_multi_test.horas_maquina ADD FOREIGN KEY(empresa_id,oc_id) REFERENCES erp_multi_test.ordenes_compra(empresa_id,id) ;
CREATE INDEX ON erp_multi_test.horas_maquina(empresa_id,oc_id);

ALTER TABLE erp_multi_test.horas_maquina ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi_test.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi_test.horas_maquina(empresa_id,proyecto_id);

ALTER TABLE erp_multi_test.ingresos ADD FOREIGN KEY(empresa_id,cliente_id) REFERENCES erp_multi_test.clientes(empresa_id,id) ON DELETE SET NULL (cliente_id);
CREATE INDEX ON erp_multi_test.ingresos(empresa_id,cliente_id);

ALTER TABLE erp_multi_test.ingresos ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi_test.proyectos(empresa_id,id) ON DELETE SET NULL (proyecto_id);
CREATE INDEX ON erp_multi_test.ingresos(empresa_id,proyecto_id);

ALTER TABLE erp_multi_test.licencias_proyecto ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi_test.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi_test.licencias_proyecto(empresa_id,proyecto_id);

ALTER TABLE erp_multi_test.mantenimientos ADD FOREIGN KEY(empresa_id,activo_id) REFERENCES erp_multi_test.activos_fijos(empresa_id,id) ;
CREATE INDEX ON erp_multi_test.mantenimientos(empresa_id,activo_id);

ALTER TABLE erp_multi_test.materiales ADD FOREIGN KEY(empresa_id,proveedor_id) REFERENCES erp_multi_test.proveedores(empresa_id,id) ON DELETE SET NULL (proveedor_id);
CREATE INDEX ON erp_multi_test.materiales(empresa_id,proveedor_id);

ALTER TABLE erp_multi_test.movimientos_bancarios ADD FOREIGN KEY(empresa_id,cuenta_id) REFERENCES erp_multi_test.cuentas_bancarias(empresa_id,id) ON DELETE CASCADE;
CREATE INDEX ON erp_multi_test.movimientos_bancarios(empresa_id,cuenta_id);

ALTER TABLE erp_multi_test.movimientos_inventario ADD FOREIGN KEY(empresa_id,articulo_id) REFERENCES erp_multi_test.articulos_inv(empresa_id,id) ;
CREATE INDEX ON erp_multi_test.movimientos_inventario(empresa_id,articulo_id);

ALTER TABLE erp_multi_test.ordenes_cambio ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi_test.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi_test.ordenes_cambio(empresa_id,proyecto_id);

ALTER TABLE erp_multi_test.ordenes_compra ADD FOREIGN KEY(empresa_id,proveedor_id) REFERENCES erp_multi_test.proveedores(empresa_id,id) ;
CREATE INDEX ON erp_multi_test.ordenes_compra(empresa_id,proveedor_id);

ALTER TABLE erp_multi_test.ordenes_compra ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi_test.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi_test.ordenes_compra(empresa_id,proyecto_id);

ALTER TABLE erp_multi_test.pagos_cxp ADD FOREIGN KEY(empresa_id,banco_id) REFERENCES erp_multi_test.cuentas_bancarias(empresa_id,id) ;
CREATE INDEX ON erp_multi_test.pagos_cxp(empresa_id,banco_id);

ALTER TABLE erp_multi_test.pagos_cxp ADD FOREIGN KEY(empresa_id,gasto_ref) REFERENCES erp_multi_test.gastos(empresa_id,id) ;
CREATE INDEX ON erp_multi_test.pagos_cxp(empresa_id,gasto_ref);

ALTER TABLE erp_multi_test.pendientes_entrega ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi_test.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi_test.pendientes_entrega(empresa_id,proyecto_id);

ALTER TABLE erp_multi_test.planilla_empleados ADD FOREIGN KEY(empresa_id,empleado_id) REFERENCES erp_multi_test.empleados(empresa_id,id) ON DELETE RESTRICT;
CREATE INDEX ON erp_multi_test.planilla_empleados(empresa_id,empleado_id);

ALTER TABLE erp_multi_test.planilla_empleados ADD FOREIGN KEY(empresa_id,planilla_id) REFERENCES erp_multi_test.planillas(empresa_id,id) ON DELETE CASCADE;
CREATE INDEX ON erp_multi_test.planilla_empleados(empresa_id,planilla_id);

ALTER TABLE erp_multi_test.presupuesto_items ADD FOREIGN KEY(empresa_id,presupuesto_id) REFERENCES erp_multi_test.presupuestos(empresa_id,id) ON DELETE CASCADE;
CREATE INDEX ON erp_multi_test.presupuesto_items(empresa_id,presupuesto_id);

ALTER TABLE erp_multi_test.presupuestos ADD FOREIGN KEY(empresa_id,cliente_id) REFERENCES erp_multi_test.clientes(empresa_id,id) ON DELETE SET NULL (cliente_id);
CREATE INDEX ON erp_multi_test.presupuestos(empresa_id,cliente_id);

ALTER TABLE erp_multi_test.presupuestos ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi_test.proyectos(empresa_id,id) ON DELETE SET NULL (proyecto_id);
CREATE INDEX ON erp_multi_test.presupuestos(empresa_id,proyecto_id);

ALTER TABLE erp_multi_test.proyectos ADD FOREIGN KEY(empresa_id,cliente_id) REFERENCES erp_multi_test.clientes(empresa_id,id) ON DELETE SET NULL (cliente_id);
CREATE INDEX ON erp_multi_test.proyectos(empresa_id,cliente_id);

ALTER TABLE erp_multi_test.retenciones ADD FOREIGN KEY(empresa_id,cliente_id) REFERENCES erp_multi_test.clientes(empresa_id,id) ON DELETE SET NULL (cliente_id);
CREATE INDEX ON erp_multi_test.retenciones(empresa_id,cliente_id);

ALTER TABLE erp_multi_test.seguimiento ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi_test.proyectos(empresa_id,id) ON DELETE CASCADE;
CREATE INDEX ON erp_multi_test.seguimiento(empresa_id,proyecto_id);

ALTER TABLE erp_multi_test.traslados ADD FOREIGN KEY(empresa_id,activo_id) REFERENCES erp_multi_test.activos_fijos(empresa_id,id) ;
CREATE INDEX ON erp_multi_test.traslados(empresa_id,activo_id);

ALTER TABLE erp_multi_test.traslados ADD FOREIGN KEY(empresa_id,oc_id) REFERENCES erp_multi_test.ordenes_compra(empresa_id,id) ;
CREATE INDEX ON erp_multi_test.traslados(empresa_id,oc_id);

ALTER TABLE erp_multi_test.traslados ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi_test.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi_test.traslados(empresa_id,proyecto_id);

ALTER TABLE erp_multi_test.vacaciones ADD FOREIGN KEY(empresa_id,empleado_id) REFERENCES erp_multi_test.empleados(empresa_id,id) ON DELETE CASCADE;
CREATE INDEX ON erp_multi_test.vacaciones(empresa_id,empleado_id);

-- Auditoría separada: sin permisos de escritura para clientes.
CREATE TABLE erp_multi_test.auditoria_operaciones(id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,empresa_id uuid NOT NULL REFERENCES erp_multi_test_auth.empresas(id) ON DELETE RESTRICT,tabla text NOT NULL,registro_id text NOT NULL,operacion text NOT NULL CHECK(operacion IN ('INSERT','UPDATE','DELETE')),actor_id uuid,fecha timestamptz NOT NULL DEFAULT now());
ALTER TABLE erp_multi_test.auditoria_operaciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi_test.auditoria_operaciones FORCE ROW LEVEL SECURITY;
CREATE POLICY lectura_empresa ON erp_multi_test.auditoria_operaciones FOR SELECT TO authenticated USING (erp_multi_test.es_admin_empresa(empresa_id));
CREATE INDEX ON erp_multi_test.auditoria_operaciones(empresa_id,fecha);
CREATE FUNCTION erp_multi_test.auditar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$ BEGIN INSERT INTO erp_multi_test.auditoria_operaciones(empresa_id,tabla,registro_id,operacion,actor_id) VALUES(CASE WHEN TG_OP='DELETE' THEN OLD.empresa_id ELSE NEW.empresa_id END,TG_TABLE_NAME,CASE WHEN TG_OP='DELETE' THEN OLD.id ELSE NEW.id END,TG_OP,auth.uid()); IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW; END $$;
REVOKE ALL ON FUNCTION erp_multi_test.auditar() FROM PUBLIC,anon,authenticated;

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.activos_fijos FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.articulos_inv FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.bitacora_obra FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.centros_costo FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.cierres_contables FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.clientes FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.contactos FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.cotizaciones FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.crm_leads FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.cuentas_bancarias FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.cuentas_contables FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.cxc FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.cxp FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.diario_contable FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.diario_partidas FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.empleados FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.fianzas FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.gastos FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.horas_maquina FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.ingresos FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.licencias_proyecto FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.mantenimientos FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.materiales FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.movimientos_bancarios FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.movimientos_inventario FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.ordenes_cambio FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.ordenes_compra FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.pagos_cxp FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.pendientes_entrega FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.planilla_empleados FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.planillas FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.presupuesto_contable FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.presupuesto_items FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.presupuestos FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.proveedores FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.proyectos FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.retenciones FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.seguimiento FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.traslados FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi_test.vacaciones FOR EACH ROW EXECUTE FUNCTION erp_multi_test.auditar();

REVOKE ALL ON ALL TABLES IN SCHEMA erp_multi_test FROM PUBLIC,anon,authenticated;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA erp_multi_test FROM PUBLIC,anon,authenticated;

GRANT USAGE ON SCHEMA erp_multi_test TO authenticated; GRANT EXECUTE ON FUNCTION erp_multi_test.es_admin_empresa(uuid) TO authenticated;
GRANT SELECT,INSERT,UPDATE,DELETE ON ALL TABLES IN SCHEMA erp_multi_test TO authenticated; REVOKE INSERT,UPDATE,DELETE ON erp_multi_test.auditoria_operaciones FROM authenticated;
INSERT INTO erp_multi_test.clientes(empresa_id,id,nombre) VALUES('10000000-0000-4000-8000-000000000001','CLI-1','Cliente ficticio A'),('10000000-0000-4000-8000-000000000002','CLI-1','Cliente ficticio B'),('10000000-0000-4000-8000-000000000002','CLI-SOLO-B','Cliente adicional B');
INSERT INTO erp_multi_test.proyectos(empresa_id,id,nombre,cliente_id) VALUES('10000000-0000-4000-8000-000000000001','P-1','Obra A','CLI-1'),('10000000-0000-4000-8000-000000000002','P-1','Obra B','CLI-1');
INSERT INTO erp_multi_test.cuentas_contables(empresa_id,id,codigo,nombre,tipo,naturaleza) VALUES('10000000-0000-4000-8000-000000000001','CC-1','1101','Caja A','1','deudora'),('10000000-0000-4000-8000-000000000002','CC-1','1101','Caja B','1','deudora');
INSERT INTO erp_multi_test.diario_contable(empresa_id,id,descripcion) VALUES('10000000-0000-4000-8000-000000000001','ASI-1','Asiento ficticio A'),('10000000-0000-4000-8000-000000000002','ASI-1','Asiento ficticio B');
INSERT INTO erp_multi_test.cuentas_bancarias(empresa_id,id,nombre,banco) VALUES('10000000-0000-4000-8000-000000000001','BAN-1','Cuenta A','Banco prueba'),('10000000-0000-4000-8000-000000000002','BAN-1','Cuenta B','Banco prueba');
INSERT INTO erp_multi_test.empleados(empresa_id,id,nombre) VALUES('10000000-0000-4000-8000-000000000001','EMP-1','Empleado A'),('10000000-0000-4000-8000-000000000002','EMP-1','Empleado B');
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims','{"sub":"20000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);DO $test$ BEGIN IF NOT coalesce(((SELECT count(*)=1 AND min(nombre)='Cliente ficticio A' FROM erp_multi_test.clientes)),false) THEN RAISE EXCEPTION 'Prueba fallida: A lee solo sus clientes'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('A lee solo sus clientes');
IF NOT coalesce(((SELECT count(*)=0 FROM erp_multi_test.clientes WHERE empresa_id='10000000-0000-4000-8000-000000000002')),false) THEN RAISE EXCEPTION 'Prueba fallida: A no lee registros B por ID'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('A no lee registros B por ID');
IF NOT coalesce(((SELECT count(*)=1 FROM erp_multi_test.proyectos)),false) THEN RAISE EXCEPTION 'Prueba fallida: A ve solo sus proyectos'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('A ve solo sus proyectos');
IF NOT coalesce(((SELECT count(*)=1 FROM erp_multi_test.diario_contable)),false) THEN RAISE EXCEPTION 'Prueba fallida: A ve solo su diario'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('A ve solo su diario');
IF NOT coalesce(((SELECT count(*)=1 FROM erp_multi_test.cuentas_bancarias)),false) THEN RAISE EXCEPTION 'Prueba fallida: A ve solo su banco'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('A ve solo su banco');
IF NOT coalesce(((SELECT count(*)=1 FROM erp_multi_test.empleados)),false) THEN RAISE EXCEPTION 'Prueba fallida: A ve solo su empleado'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('A ve solo su empleado');
IF NOT coalesce(((SELECT count(*)=1 AND min(nombre)='Caja A' FROM erp_multi_test.cuentas_contables)),false) THEN RAISE EXCEPTION 'Prueba fallida: Plan de cuentas permite código igual por empresa'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('Plan de cuentas permite código igual por empresa');
BEGIN INSERT INTO erp_multi_test.clientes(empresa_id,id,nombre) VALUES('10000000-0000-4000-8000-000000000002','intruso','Prueba'); RAISE EXCEPTION 'Prueba fallida: Creación en empresa ajena bloqueada'; EXCEPTION WHEN insufficient_privilege THEN INSERT INTO pg_temp.aislamiento_resultados VALUES('Creación en empresa ajena bloqueada'); END;
BEGIN INSERT INTO erp_multi_test.proyectos(empresa_id,id,nombre,cliente_id) VALUES('10000000-0000-4000-8000-000000000001','P-2','Prueba','CLI-SOLO-B'); RAISE EXCEPTION 'Prueba fallida: Relación hacia cliente ajeno bloqueada'; EXCEPTION WHEN foreign_key_violation THEN INSERT INTO pg_temp.aislamiento_resultados VALUES('Relación hacia cliente ajeno bloqueada'); END;
UPDATE erp_multi_test.clientes SET nombre='CAMBIO NO PERMITIDO' WHERE empresa_id='10000000-0000-4000-8000-000000000002';
IF NOT coalesce((NOT FOUND),false) THEN RAISE EXCEPTION 'Prueba fallida: Actualización ajena afecta cero filas'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('Actualización ajena afecta cero filas');
DELETE FROM erp_multi_test.clientes WHERE empresa_id='10000000-0000-4000-8000-000000000002';
IF NOT coalesce((NOT FOUND),false) THEN RAISE EXCEPTION 'Prueba fallida: Eliminación ajena afecta cero filas'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('Eliminación ajena afecta cero filas');
INSERT INTO erp_multi_test.clientes(empresa_id,id,nombre) VALUES('10000000-0000-4000-8000-000000000001','CLI-NUEVO','Nuevo A');
IF NOT coalesce(((SELECT count(*)=1 FROM erp_multi_test.clientes WHERE id='CLI-NUEVO')),false) THEN RAISE EXCEPTION 'Prueba fallida: Alta legítima'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('Alta legítima');
UPDATE erp_multi_test.clientes SET nombre='Actualizado A' WHERE id='CLI-NUEVO';
IF NOT coalesce(((SELECT count(*)=1 FROM erp_multi_test.clientes WHERE nombre='Actualizado A')),false) THEN RAISE EXCEPTION 'Prueba fallida: Edición legítima'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('Edición legítima');
DELETE FROM erp_multi_test.clientes WHERE id='CLI-NUEVO';
IF NOT coalesce(((SELECT count(*)=0 FROM erp_multi_test.clientes WHERE id='CLI-NUEVO')),false) THEN RAISE EXCEPTION 'Prueba fallida: Baja legítima en prototipo'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('Baja legítima en prototipo');
IF NOT coalesce(((SELECT count(*)>0 AND count(*) FILTER(WHERE empresa_id<>'10000000-0000-4000-8000-000000000001')=0 FROM erp_multi_test.auditoria_operaciones)),false) THEN RAISE EXCEPTION 'Prueba fallida: Auditoría solo de empresa A'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('Auditoría solo de empresa A');
BEGIN DELETE FROM erp_multi_test.auditoria_operaciones; RAISE EXCEPTION 'Prueba fallida: Auditoría no modificable por usuario'; EXCEPTION WHEN insufficient_privilege THEN INSERT INTO pg_temp.aislamiento_resultados VALUES('Auditoría no modificable por usuario'); END; END $test$;SELECT set_config('request.jwt.claims','{"sub":"20000000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);DO $test$ BEGIN IF NOT coalesce(((SELECT count(*)=2 AND count(*) FILTER(WHERE nombre='CAMBIO NO PERMITIDO')=0 FROM erp_multi_test.clientes)),false) THEN RAISE EXCEPTION 'Prueba fallida: B conserva sus dos clientes sin cambios'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('B conserva sus dos clientes sin cambios');
IF NOT coalesce(((SELECT count(*)=1 AND min(descripcion)='Asiento ficticio B' FROM erp_multi_test.diario_contable)),false) THEN RAISE EXCEPTION 'Prueba fallida: B ve solo su propia contabilidad'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('B ve solo su propia contabilidad'); END $test$;SELECT set_config('request.jwt.claims','{"sub":"20000000-0000-4000-8000-000000000003","role":"authenticated","aal":"aal2"}',true);DO $test$ BEGIN IF NOT coalesce(((SELECT count(*)=3 FROM erp_multi_test.clientes)),false) THEN RAISE EXCEPTION 'Prueba fallida: Doble membresía legítima'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('Doble membresía legítima');
BEGIN UPDATE erp_multi_test.clientes SET empresa_id='10000000-0000-4000-8000-000000000001' WHERE empresa_id='10000000-0000-4000-8000-000000000002' AND id='CLI-SOLO-B'; RAISE EXCEPTION 'Prueba fallida: Ni administrador de dos empresas puede trasladar datos'; EXCEPTION WHEN insufficient_privilege THEN INSERT INTO pg_temp.aislamiento_resultados VALUES('Ni administrador de dos empresas puede trasladar datos'); END; END $test$;SELECT set_config('request.jwt.claims','{"sub":"20000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal1"}',true);DO $test$ BEGIN IF NOT coalesce(((SELECT count(*)=0 FROM erp_multi_test.clientes)),false) THEN RAISE EXCEPTION 'Prueba fallida: Sin MFA no hay acceso'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('Sin MFA no hay acceso'); END $test$;SELECT set_config('request.jwt.claims','{"sub":"20000000-0000-4000-8000-000000000006","role":"authenticated","aal":"aal2"}',true);DO $test$ BEGIN IF NOT coalesce(((SELECT count(*)=0 FROM erp_multi_test.clientes)),false) THEN RAISE EXCEPTION 'Prueba fallida: Usuario externo sin membresía'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('Usuario externo sin membresía'); END $test$;SELECT set_config('request.jwt.claims','{"sub":"20000000-0000-4000-8000-000000000004","role":"authenticated","aal":"aal2"}',true);DO $test$ BEGIN IF NOT coalesce(((SELECT count(*)=0 FROM erp_multi_test.clientes)),false) THEN RAISE EXCEPTION 'Prueba fallida: Rol deshabilitado bloqueado'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('Rol deshabilitado bloqueado'); END $test$;SELECT set_config('request.jwt.claims','{"sub":"20000000-0000-4000-8000-000000000005","role":"authenticated","aal":"aal2"}',true);DO $test$ BEGIN IF NOT coalesce(((SELECT count(*)=0 FROM erp_multi_test.clientes)),false) THEN RAISE EXCEPTION 'Prueba fallida: Membresía desactivada bloqueada'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('Membresía desactivada bloqueada'); END $test$;SELECT set_config('request.jwt.claims','{"sub":"20000000-0000-4000-8000-000000000007","role":"authenticated","aal":"aal2"}',true);DO $test$ BEGIN IF NOT coalesce((NOT erp_multi_test.es_admin_empresa('10000000-0000-4000-8000-000000000003')),false) THEN RAISE EXCEPTION 'Prueba fallida: Empresa inactiva bloqueada'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('Empresa inactiva bloqueada'); END $test$;
RESET ROLE;
SELECT count(*) AS casos, array_agg(prueba) AS resultados FROM pg_temp.aislamiento_resultados;
ROLLBACK;