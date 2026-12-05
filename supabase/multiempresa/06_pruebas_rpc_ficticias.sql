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
-- Desarrollo solamente. Ejecutar después de 01_estructura_prototipo.sql.
-- Mantiene reglas existentes, limita todas las búsquedas a empresa_id y no activa acceso API.
ALTER TABLE erp_multi_test.diario_partidas ADD CONSTRAINT cuenta_contable_misma_empresa FOREIGN KEY(empresa_id,cuenta_codigo) REFERENCES erp_multi_test.cuentas_contables(empresa_id,codigo);
CREATE INDEX ON erp_multi_test.diario_partidas(empresa_id,cuenta_codigo);

CREATE OR REPLACE FUNCTION erp_multi_test.dt_normalizar_diario_fase2()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE p jsonb; i int:=0; d numeric:=0; h numeric:=0; n int;
BEGIN
 IF NEW.partidas_sync IS NULL THEN RETURN NEW; END IF;
 IF jsonb_typeof(NEW.partidas_sync)<>'array' OR jsonb_array_length(NEW.partidas_sync)<2 THEN RAISE EXCEPTION 'Partidas incompletas: %',NEW.id; END IF;
 SELECT count(*) INTO n FROM erp_multi_test.diario_partidas WHERE empresa_id=NEW.empresa_id AND asiento_id=NEW.id;
 IF n>0 AND n<>jsonb_array_length(NEW.partidas_sync) THEN RAISE EXCEPTION 'Conflicto de partidas de %; conciliación requerida',NEW.id; END IF;
 FOR p IN SELECT value FROM jsonb_array_elements(NEW.partidas_sync) LOOP
  i:=i+1;
  IF p->>'tipo' NOT IN ('D','C') OR coalesce((p->>'monto')::numeric,0)<=0 OR NOT EXISTS (SELECT 1 FROM erp_multi_test.cuentas_contables WHERE empresa_id=NEW.empresa_id AND codigo=p->>'cuenta_codigo') THEN RAISE EXCEPTION 'Partida o cuenta inválida: %',NEW.id; END IF;
  IF p->>'tipo'='D' THEN d:=d+(p->>'monto')::numeric; ELSE h:=h+(p->>'monto')::numeric; END IF;
  INSERT INTO erp_multi_test.diario_partidas(empresa_id,id,asiento_id,tipo,cuenta_codigo,descripcion,monto) VALUES (NEW.empresa_id,NEW.id||':P'||i,NEW.id,p->>'tipo',p->>'cuenta_codigo',p->>'descripcion',(p->>'monto')::numeric)
  ON CONFLICT(empresa_id,id) DO UPDATE SET tipo=EXCLUDED.tipo,cuenta_codigo=EXCLUDED.cuenta_codigo,descripcion=EXCLUDED.descripcion,monto=EXCLUDED.monto WHERE erp_multi_test.diario_partidas.empresa_id=NEW.empresa_id AND erp_multi_test.diario_partidas.asiento_id=NEW.id;
 END LOOP;
 IF abs(d-h)>0.005 OR d<=0 OR (SELECT count(*) FROM erp_multi_test.diario_partidas WHERE empresa_id=NEW.empresa_id AND asiento_id=NEW.id)<>i THEN RAISE EXCEPTION 'Asiento descuadrado o duplicado: %',NEW.id; END IF;
 RETURN NEW;
END $function$;

CREATE OR REPLACE FUNCTION erp_multi_test.dt_normalizar_planilla_fase2()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare p jsonb; n int; i int:=0;
begin
 if new.lineas_sync is null then return new; end if;
 if jsonb_typeof(new.lineas_sync)<>'array' or jsonb_array_length(new.lineas_sync)<1 then raise exception 'Planilla sin detalle: %',new.id; end if;
 select count(*) into n from erp_multi_test.planilla_empleados where empresa_id=new.empresa_id and planilla_id=new.id;
 if n>0 and n<>jsonb_array_length(new.lineas_sync) then raise exception 'Conflicto de empleados en planilla %',new.id; end if;
 for p in select value from jsonb_array_elements(new.lineas_sync) loop
  i:=i+1;
  if not exists(select 1 from erp_multi_test.empleados where empresa_id=new.empresa_id and id=p->>'empleado_id') then raise exception 'Empleado inexistente en planilla %',new.id; end if;
  insert into erp_multi_test.planilla_empleados(empresa_id,id,planilla_id,empleado_id,salario_base,bonificacion,otros_ingresos,salario_bruto,igss_laboral,isr,otros_descuentos,salario_neto,igss_patronal,irtra,intecap)
  values(new.empresa_id,new.id||':'||(p->>'empleado_id'),new.id,p->>'empleado_id',(p->>'salario_base')::numeric,(p->>'bonificacion')::numeric,(p->>'otros_ingresos')::numeric,(p->>'salario_bruto')::numeric,(p->>'igss_laboral')::numeric,(p->>'isr')::numeric,(p->>'otros_descuentos')::numeric,(p->>'salario_neto')::numeric,(p->>'igss_patronal')::numeric,coalesce((p->>'irtra')::numeric,0),coalesce((p->>'intecap')::numeric,0))
  on conflict(empresa_id,id) do update set salario_base=excluded.salario_base,bonificacion=excluded.bonificacion,otros_ingresos=excluded.otros_ingresos,salario_bruto=excluded.salario_bruto,igss_laboral=excluded.igss_laboral,isr=excluded.isr,otros_descuentos=excluded.otros_descuentos,salario_neto=excluded.salario_neto,igss_patronal=excluded.igss_patronal,irtra=excluded.irtra,intecap=excluded.intecap
  where erp_multi_test.planilla_empleados.empresa_id=new.empresa_id and erp_multi_test.planilla_empleados.planilla_id=new.id and erp_multi_test.planilla_empleados.empleado_id=excluded.empleado_id;
 end loop;
 if (select count(*) from erp_multi_test.planilla_empleados where empresa_id=new.empresa_id and planilla_id=new.id)<>i then raise exception 'Detalle duplicado o incompatible en planilla %',new.id; end if;
 if abs((select sum(irtra) from erp_multi_test.planilla_empleados where empresa_id=new.empresa_id and planilla_id=new.id)-new.total_irtra)>0.005 or abs((select sum(intecap) from erp_multi_test.planilla_empleados where empresa_id=new.empresa_id and planilla_id=new.id)-new.total_intecap)>0.005 then raise exception 'Aportes patronales descuadrados en planilla %',new.id; end if;
 return new;
end $function$;

CREATE OR REPLACE FUNCTION erp_multi_test.erp_guard_closed_period_journal()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE old_date date; new_date date; month_key text; periods jsonb; empresa uuid;
BEGIN
  empresa:=CASE WHEN TG_OP='DELETE' THEN OLD.empresa_id ELSE NEW.empresa_id END;
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('domus-multi-conta:'||empresa::text,0));
  IF TG_OP = 'UPDATE' AND (to_jsonb(OLD)-'updated_at'-'actualizado_en') = (to_jsonb(NEW)-'updated_at'-'actualizado_en') THEN RETURN NEW; END IF;
  IF TG_TABLE_NAME = 'diario_contable' THEN
    IF TG_OP <> 'INSERT' THEN old_date := OLD.fecha; END IF;
    IF TG_OP <> 'DELETE' THEN new_date := NEW.fecha; END IF;
  ELSE
    IF TG_OP <> 'INSERT' THEN SELECT fecha INTO old_date FROM erp_multi_test.diario_contable WHERE empresa_id=empresa AND id=OLD.asiento_id; END IF;
    IF TG_OP <> 'DELETE' THEN SELECT fecha INTO new_date FROM erp_multi_test.diario_contable WHERE empresa_id=empresa AND id=NEW.asiento_id; END IF;
  END IF;
  SELECT periodos INTO periods FROM erp_multi_test.cierres_contables WHERE empresa_id=empresa AND id='principal';
  FOREACH month_key IN ARRAY ARRAY[to_char(old_date,'YYYY-MM'),to_char(new_date,'YYYY-MM')] LOOP
    IF month_key IS NOT NULL AND (periods->month_key->>'cerrado')='true' THEN
      RAISE EXCEPTION 'Período contable % cerrado. Reabra el período y confirme la sincronización antes de modificar el diario.',month_key USING ERRCODE='23514';
    END IF;
  END LOOP;
  IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW;
END; $function$;

CREATE OR REPLACE FUNCTION erp_multi_test.erp_guard_closure_history()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE item record; empresa uuid;
BEGIN
  empresa:=CASE WHEN TG_OP='DELETE' THEN OLD.empresa_id ELSE NEW.empresa_id END;
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('domus-multi-conta:'||empresa::text,0));
  IF TG_OP='DELETE' THEN RAISE EXCEPTION 'No se permite eliminar historial de cierres' USING ERRCODE='23514'; END IF;
  IF NEW.id<>'principal' THEN RAISE EXCEPTION 'Identificador de cierre inválido' USING ERRCODE='23514'; END IF;
  IF jsonb_typeof(NEW.periodos) IS DISTINCT FROM 'object' THEN RAISE EXCEPTION 'Períodos inválidos' USING ERRCODE='23514'; END IF;
  FOR item IN SELECT key,value FROM jsonb_each(NEW.periodos) LOOP
    IF item.key !~ '^\d{4}-(0[1-9]|1[0-2])$' OR jsonb_typeof(item.value) IS DISTINCT FROM 'object' OR jsonb_typeof(item.value->'cerrado') IS DISTINCT FROM 'boolean' THEN
      RAISE EXCEPTION 'Estado de período inválido' USING ERRCODE='23514';
    END IF;
  END LOOP;
  IF TG_OP='UPDATE' AND EXISTS(SELECT 1 FROM jsonb_object_keys(OLD.periodos) k WHERE NOT (NEW.periodos ? k)) THEN
    RAISE EXCEPTION 'El historial de cierres debe conservarse; utilice reapertura' USING ERRCODE='23514';
  END IF;
  RETURN NEW;
END; $function$;

CREATE OR REPLACE FUNCTION erp_multi_test.erp_verify_journal_integrity()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE old_id text; new_id text; jid text; canonical jsonb; n bigint; debits numeric; credits numeric; empresa uuid;
BEGIN
  empresa:=CASE WHEN TG_OP='DELETE' THEN OLD.empresa_id ELSE NEW.empresa_id END;
  IF TG_TABLE_NAME='diario_contable' THEN
    IF TG_OP<>'INSERT' THEN old_id:=OLD.id; END IF;
    IF TG_OP<>'DELETE' THEN new_id:=NEW.id; END IF;
  ELSE
    IF TG_OP<>'INSERT' THEN old_id:=OLD.asiento_id; END IF;
    IF TG_OP<>'DELETE' THEN new_id:=NEW.asiento_id; END IF;
  END IF;
  FOR jid IN SELECT DISTINCT v FROM unnest(ARRAY[old_id,new_id]) v WHERE v IS NOT NULL LOOP
    SELECT partidas_sync INTO canonical FROM erp_multi_test.diario_contable WHERE empresa_id=empresa AND id=jid;
    IF NOT FOUND THEN CONTINUE; END IF;
    IF canonical IS NULL OR jsonb_typeof(canonical) IS DISTINCT FROM 'array' THEN
      RAISE EXCEPTION 'Asiento sin partidas canónicas: %',jid USING ERRCODE='23514';
    END IF;
    SELECT count(*),coalesce(sum(monto) FILTER(WHERE tipo='D'),0),coalesce(sum(monto) FILTER(WHERE tipo='C'),0)
      INTO n,debits,credits FROM erp_multi_test.diario_partidas WHERE empresa_id=empresa AND asiento_id=jid;
    IF n<2 OR debits<=0 OR abs(debits-credits)>0.005 OR n<>jsonb_array_length(canonical) THEN
      RAISE EXCEPTION 'Asiento incompleto o descuadrado: %',jid USING ERRCODE='23514';
    END IF;
    IF EXISTS(
      (SELECT p.tipo,p.cuenta_codigo,p.monto,p.descripcion FROM erp_multi_test.diario_partidas p WHERE p.empresa_id=empresa AND p.asiento_id=jid
       EXCEPT ALL SELECT x->>'tipo',x->>'cuenta_codigo',(x->>'monto')::numeric,x->>'descripcion' FROM jsonb_array_elements(canonical) x)
      UNION ALL
      (SELECT x->>'tipo',x->>'cuenta_codigo',(x->>'monto')::numeric,x->>'descripcion' FROM jsonb_array_elements(canonical) x
       EXCEPT ALL SELECT p.tipo,p.cuenta_codigo,p.monto,p.descripcion FROM erp_multi_test.diario_partidas p WHERE p.empresa_id=empresa AND p.asiento_id=jid)
    ) THEN RAISE EXCEPTION 'Partidas no coinciden con asiento: %',jid USING ERRCODE='23514'; END IF;
  END LOOP;
  RETURN NULL;
END; $function$;

CREATE OR REPLACE FUNCTION erp_multi_test.erp_no_solapar_planilla()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
 if new.estado in ('procesada','pagada') then
   if new.periodo !~ '^\d{4}-(0[1-9]|1[0-2])$' or new.tipo_planilla is null or new.tipo_planilla not in ('mensual','quincenal1','quincenal2') then raise exception 'Periodo/tipo de planilla inválido'; end if;
   perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('domus-multi-conta:'||new.empresa_id::text,0));
   if exists(select 1 from erp_multi_test.planillas p where p.empresa_id=new.empresa_id and p.id<>new.id and p.periodo=new.periodo and p.estado in ('procesada','pagada') and (p.tipo_planilla=new.tipo_planilla or new.tipo_planilla='mensual' or p.tipo_planilla='mensual')) then
     raise exception 'Ya existe una planilla activa para el período' using errcode='23505';
   end if;
 end if;
 return new;
end $function$;

CREATE OR REPLACE FUNCTION erp_multi_test.erp_validar_nomina_vinculos(p_empresa uuid,p_id text)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare p erp_multi_test.planillas%rowtype; n int; movs int; saldo numeric; pagado numeric; c record; balance numeric;
begin
 if p_empresa is null or coalesce(p_id,'')='' then return; end if;
 select * into p from erp_multi_test.planillas where empresa_id=p_empresa and id=p_id;
 select count(*) into n from erp_multi_test.diario_contable where empresa_id=p_empresa and datos_app->>'planillaId'=p_id and not coalesce(anulado,false);
 select count(*),coalesce(sum(monto),0) into movs,pagado from erp_multi_test.movimientos_bancarios where empresa_id=p_empresa and datos_app->>'planillaId'=p_id and not coalesce(anulado,false);
 if p.id is null then
   if n>0 or movs>0 then raise exception 'Nómina sin planilla vinculada' using errcode='23514'; end if;
   return;
 end if;
 if p.estado in ('anulada','borrador') then
   if n>0 or movs>0 then raise exception 'Planilla no vigente con asientos o pagos activos' using errcode='23514'; end if;
   return;
 end if;
 select coalesce(sum(case when d.tipo='C' then d.monto else -d.monto end),0) into saldo
 from erp_multi_test.diario_partidas d join erp_multi_test.diario_contable a on a.empresa_id=d.empresa_id and a.id=d.asiento_id
 where a.empresa_id=p_empresa and a.datos_app->>'planillaId'=p_id and not coalesce(a.anulado,false) and d.cuenta_codigo='2120';
 if p.asiento_id is distinct from p.id or n=0 or p.total_neto is null or p.total_neto<0 then
   raise exception 'Planilla sin devengo contable válido' using errcode='23514';
 end if;
 for c in select * from (values ('2111',coalesce(p.total_isr,0)),('2112',coalesce(p.total_igss_patronal,0)),('2113',coalesce(p.total_igss_laboral,0)),('2114',p.total_irtra),('2115',p.total_intecap)) as t(codigo,importe) loop
   select coalesce(sum(case when d.tipo='C' then d.monto else -d.monto end),0) into balance
   from erp_multi_test.diario_partidas d join erp_multi_test.diario_contable a on a.empresa_id=d.empresa_id and a.id=d.asiento_id
   where a.empresa_id=p_empresa and a.datos_app->>'planillaId'=p_id and not coalesce(a.anulado,false) and d.cuenta_codigo=c.codigo;
   if abs(balance-c.importe)>0.005 then raise exception 'Pasivo patronal/retención no conciliado: %',c.codigo using errcode='23514';end if;
 end loop;
 if p.estado='procesada' and (movs<>0 or abs(saldo-p.total_neto)>0.005) then
   raise exception 'Devengo de nómina no conciliado con sueldos por pagar' using errcode='23514';
 end if;
 if p.estado='pagada' and (movs<>1 or p.fecha_pago is null or abs(pagado-p.total_neto)>0.005 or abs(saldo)>0.005 or
   not exists(select 1 from erp_multi_test.movimientos_bancarios m join erp_multi_test.diario_contable a on a.empresa_id=m.empresa_id and a.id=m.asiento_id
     where m.empresa_id=p_empresa and m.datos_app->>'planillaId'=p_id and not coalesce(m.anulado,false) and m.tipo='egreso'
       and a.datos_app->>'planillaId'=p_id and not coalesce(a.anulado,false)
       and m.id=p.datos_app->'pagoNomina'->>'movimientoId' and a.id=p.datos_app->'pagoNomina'->>'asientoId')) then
   raise exception 'Pago de nómina no conciliado' using errcode='23514';
 end if;
end $function$;

CREATE OR REPLACE FUNCTION erp_multi_test.erp_verificar_nomina_diferida()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare anterior text; nuevo text;
begin
 if tg_table_name='planillas' then
   if tg_op<>'INSERT' then anterior:=old.id; end if;
   if tg_op<>'DELETE' then nuevo:=new.id; end if;
 else
   if tg_op<>'INSERT' then anterior:=old.datos_app->>'planillaId'; end if;
   if tg_op<>'DELETE' then nuevo:=new.datos_app->>'planillaId'; end if;
 end if;
 if anterior is not null then perform erp_multi_test.erp_validar_nomina_vinculos(old.empresa_id,anterior); end if;
 if nuevo is not null and nuevo is distinct from anterior then perform erp_multi_test.erp_validar_nomina_vinculos(new.empresa_id,nuevo); end if;
 return null;
end $function$;

CREATE FUNCTION erp_multi_test.erp_lock_contable_empresa() RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$ DECLARE empresa uuid; BEGIN empresa:=CASE WHEN TG_OP='DELETE' THEN OLD.empresa_id ELSE NEW.empresa_id END; PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('domus-multi-conta:'||empresa::text,0)); IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW; END $$;
CREATE TRIGGER erp_guard_closure BEFORE INSERT OR UPDATE OR DELETE ON erp_multi_test.cierres_contables FOR EACH ROW EXECUTE FUNCTION erp_multi_test.erp_guard_closure_history();
CREATE TRIGGER dt_diario_fase2 AFTER INSERT OR UPDATE OF partidas_sync ON erp_multi_test.diario_contable FOR EACH ROW EXECUTE FUNCTION erp_multi_test.dt_normalizar_diario_fase2();
CREATE TRIGGER erp_guard_period_journal BEFORE INSERT OR DELETE OR UPDATE ON erp_multi_test.diario_contable FOR EACH ROW EXECUTE FUNCTION erp_multi_test.erp_guard_closed_period_journal();
CREATE CONSTRAINT TRIGGER erp_journal_integrity_header AFTER INSERT OR UPDATE ON erp_multi_test.diario_contable DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION erp_multi_test.erp_verify_journal_integrity();
CREATE CONSTRAINT TRIGGER erp_nomina_diferida AFTER INSERT OR DELETE OR UPDATE ON erp_multi_test.diario_contable DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION erp_multi_test.erp_verificar_nomina_diferida();
CREATE TRIGGER erp_guard_period_lines BEFORE INSERT OR DELETE OR UPDATE ON erp_multi_test.diario_partidas FOR EACH ROW EXECUTE FUNCTION erp_multi_test.erp_guard_closed_period_journal();
CREATE CONSTRAINT TRIGGER erp_journal_integrity_lines AFTER INSERT OR DELETE OR UPDATE ON erp_multi_test.diario_partidas DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION erp_multi_test.erp_verify_journal_integrity();
CREATE CONSTRAINT TRIGGER erp_nomina_diferida AFTER INSERT OR DELETE OR UPDATE ON erp_multi_test.movimientos_bancarios DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION erp_multi_test.erp_verificar_nomina_diferida();
CREATE TRIGGER dt_planilla_fase2 AFTER INSERT OR UPDATE OF lineas_sync ON erp_multi_test.planillas FOR EACH ROW EXECUTE FUNCTION erp_multi_test.dt_normalizar_planilla_fase2();
CREATE TRIGGER erp_no_solapar_planilla BEFORE INSERT OR UPDATE OF estado, periodo, tipo_planilla ON erp_multi_test.planillas FOR EACH ROW EXECUTE FUNCTION erp_multi_test.erp_no_solapar_planilla();
CREATE CONSTRAINT TRIGGER erp_nomina_diferida AFTER INSERT OR DELETE OR UPDATE ON erp_multi_test.planillas DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION erp_multi_test.erp_verificar_nomina_diferida();
CREATE TRIGGER a_lock_contable_empresa BEFORE INSERT OR UPDATE OR DELETE ON erp_multi_test.planillas FOR EACH ROW EXECUTE FUNCTION erp_multi_test.erp_lock_contable_empresa();
CREATE TRIGGER a_lock_contable_empresa BEFORE INSERT OR UPDATE OR DELETE ON erp_multi_test.movimientos_bancarios FOR EACH ROW EXECUTE FUNCTION erp_multi_test.erp_lock_contable_empresa();
CREATE TRIGGER a_lock_contable_empresa BEFORE INSERT OR UPDATE OR DELETE ON erp_multi_test.planilla_empleados FOR EACH ROW EXECUTE FUNCTION erp_multi_test.erp_lock_contable_empresa();
REVOKE ALL ON FUNCTION erp_multi_test.dt_normalizar_diario_fase2() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi_test.dt_normalizar_planilla_fase2() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi_test.erp_guard_closed_period_journal() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi_test.erp_guard_closure_history() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi_test.erp_verify_journal_integrity() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi_test.erp_no_solapar_planilla() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi_test.erp_validar_nomina_vinculos(uuid,text) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi_test.erp_verificar_nomina_diferida() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi_test.erp_lock_contable_empresa() FROM PUBLIC,anon,authenticated;
-- El rol operativo futuro requerirá EXECUTE sobre erp_validar_nomina_vinculos(uuid,text) para las validaciones diferidas invocadoras, y no debe tener DELETE de diario, partidas, cierres ni auditoría.
-- Prototipo de RPC por empresa. No se activa API ni se conceden permisos en producción.
CREATE OR REPLACE FUNCTION erp_multi_test.erp_sync_cas(p_table text, p_actor uuid, p_empresa uuid, p_changes jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE change jsonb; proposed jsonb; expected jsonb; actual jsonb; result jsonb := '[]'::jsonb;
        row_id text; cols text; rel regclass; invalid boolean;
BEGIN
 IF auth.uid() IS NULL OR auth.uid() IS DISTINCT FROM p_actor OR p_empresa IS NULL OR NOT erp_multi_test.es_admin_empresa(p_empresa) THEN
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
 rel := to_regclass(format('erp_multi_test.%I',p_table));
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
   EXECUTE format('SELECT to_jsonb(t) FROM erp_multi_test.%I t WHERE empresa_id=$1 AND id=$2 FOR UPDATE',p_table) INTO actual USING p_empresa,row_id;
   IF actual IS DISTINCT FROM expected THEN RAISE EXCEPTION 'Conflicto de versión: %',row_id USING ERRCODE='40001'; END IF;
   IF expected IS NULL THEN
     EXECUTE format('INSERT INTO erp_multi_test.%I AS t (%s) SELECT %s FROM jsonb_populate_record(NULL::erp_multi_test.%I,$1) ON CONFLICT (empresa_id,id) DO NOTHING RETURNING to_jsonb(t)',p_table,cols,cols,p_table) INTO actual USING proposed;
   ELSE
     EXECUTE format('UPDATE erp_multi_test.%I AS t SET (%s)=(SELECT %s FROM jsonb_populate_record(NULL::erp_multi_test.%I,$1)) WHERE empresa_id=$2 AND id=$3 RETURNING to_jsonb(t)',p_table,cols,cols,p_table) INTO actual USING proposed,p_empresa,row_id;
   END IF;
   IF actual IS NULL THEN RAISE EXCEPTION 'Escritura no confirmada: %',row_id USING ERRCODE='40001'; END IF;
   result := result || jsonb_build_array(actual);
 END LOOP;
 RETURN result;
END $function$;

CREATE OR REPLACE FUNCTION erp_multi_test.erp_sync_nomina_cas(p_actor uuid, p_empresa uuid, p_lotes jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare t text; changes jsonb; part jsonb; resultado jsonb:='{}'::jsonb; rows_ jsonb; n int; i int;
begin
  if auth.uid() is null or auth.uid() is distinct from p_actor or p_empresa is null or not erp_multi_test.es_admin_empresa(p_empresa) then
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
        rows_:=rows_||erp_multi_test.erp_sync_cas(t,p_actor,p_empresa,part);
        i:=i+100;
      end loop;
    end if;
    resultado:=resultado||jsonb_build_object(t,rows_);
  end loop;
  return resultado;
end $function$;

CREATE FUNCTION erp_multi_test.erp_backup_snapshot(p_actor uuid,p_empresa uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path='' AS $function$
DECLARE t text; items jsonb; snapshot jsonb:='{}'::jsonb;
BEGIN
  IF auth.uid() IS NULL OR auth.uid() IS DISTINCT FROM p_actor OR p_empresa IS NULL OR NOT erp_multi_test.es_admin_empresa(p_empresa) THEN RAISE EXCEPTION 'Empresa o sesión no autorizada' USING ERRCODE='42501'; END IF;
  FOREACH t IN ARRAY ARRAY['activos_fijos','articulos_inv','bitacora_obra','centros_costo','cierres_contables','clientes','contactos','cotizaciones','crm_leads','cuentas_bancarias','cuentas_contables','cxc','cxp','diario_contable','diario_partidas','empleados','fianzas','gastos','horas_maquina','ingresos','licencias_proyecto','mantenimientos','materiales','movimientos_bancarios','movimientos_inventario','ordenes_cambio','ordenes_compra','pagos_cxp','pendientes_entrega','planilla_empleados','planillas','presupuesto_contable','presupuesto_items','presupuestos','proveedores','proyectos','retenciones','seguimiento','traslados','vacaciones','auditoria_operaciones'] LOOP
    EXECUTE format('SELECT coalesce(jsonb_agg(to_jsonb(r) ORDER BY id),''[]''::jsonb) FROM erp_multi_test.%I r WHERE empresa_id=$1',t) INTO items USING p_empresa;
    snapshot:=snapshot||jsonb_build_object(t,items);
  END LOOP;
  -- Preferencias personales no forman parte de una copia empresarial.
  SELECT coalesce(jsonb_agg(to_jsonb(r) ORDER BY empresa_id),'[]'::jsonb) INTO items FROM public.identidad_empresa r WHERE empresa_id=p_empresa;
  snapshot:=snapshot||jsonb_build_object('identidad_empresa',items);
  RETURN jsonb_build_object('format',3,'empresa_id',p_empresa,'at',now(),'tables',snapshot);
END; $function$;

REVOKE ALL ON FUNCTION erp_multi_test.erp_sync_cas(text,uuid,uuid,jsonb),erp_multi_test.erp_sync_nomina_cas(uuid,uuid,jsonb),erp_multi_test.erp_backup_snapshot(uuid,uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION erp_multi_test.erp_validar_nomina_vinculos(uuid,text),erp_multi_test.erp_sync_cas(text,uuid,uuid,jsonb),erp_multi_test.erp_sync_nomina_cas(uuid,uuid,jsonb),erp_multi_test.erp_backup_snapshot(uuid,uuid) TO authenticated;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims','{"sub":"20000000-0000-4000-8000-000000000003","role":"authenticated","aal":"aal2"}',true);SELECT erp_multi_test.erp_sync_cas('clientes','20000000-0000-4000-8000-000000000003','10000000-0000-4000-8000-000000000001','[{"expected":null,"new":{"id":"CLI-1","nombre":"Cliente A"}}]'::jsonb); SELECT erp_multi_test.erp_sync_cas('clientes','20000000-0000-4000-8000-000000000003','10000000-0000-4000-8000-000000000002','[{"expected":null,"new":{"id":"CLI-1","nombre":"Cliente B"}}]'::jsonb);
DO $test$ DECLARE old_a jsonb; old_b jsonb; snapshot jsonb; BEGIN IF NOT coalesce(((SELECT count(*)=2 FROM erp_multi_test.clientes WHERE id='CLI-1')),false) THEN RAISE EXCEPTION 'Prueba fallida: RPC permite mismo ID en empresas diferentes'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('RPC permite mismo ID en empresas diferentes');
SELECT to_jsonb(t) INTO old_a FROM erp_multi_test.clientes t WHERE empresa_id='10000000-0000-4000-8000-000000000001' AND id='CLI-1'; SELECT to_jsonb(t) INTO old_b FROM erp_multi_test.clientes t WHERE empresa_id='10000000-0000-4000-8000-000000000002' AND id='CLI-1';
PERFORM erp_multi_test.erp_sync_cas('clientes','20000000-0000-4000-8000-000000000003','10000000-0000-4000-8000-000000000001',jsonb_build_array(jsonb_build_object('expected',old_a,'new',jsonb_build_object('id','CLI-1','nombre','A actualizado'))));
IF NOT coalesce(((SELECT count(*)=2 AND count(*) FILTER(WHERE empresa_id='10000000-0000-4000-8000-000000000001' AND nombre='A actualizado')=1 AND count(*) FILTER(WHERE empresa_id='10000000-0000-4000-8000-000000000002' AND nombre='Cliente B')=1 FROM erp_multi_test.clientes WHERE id='CLI-1')),false) THEN RAISE EXCEPTION 'Prueba fallida: RPC actualiza solamente la empresa indicada'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('RPC actualiza solamente la empresa indicada');
BEGIN PERFORM erp_multi_test.erp_sync_cas('clientes','20000000-0000-4000-8000-000000000003','10000000-0000-4000-8000-000000000001',jsonb_build_array(jsonb_build_object('expected',old_b,'new',jsonb_build_object('id','CLI-1','nombre','No permitido')))); RAISE EXCEPTION 'Prueba fallida: RPC rechaza versión de otra empresa' USING ERRCODE='P9999'; EXCEPTION WHEN insufficient_privilege THEN INSERT INTO pg_temp.aislamiento_resultados VALUES('RPC rechaza versión de otra empresa'); END;
BEGIN PERFORM erp_multi_test.erp_sync_cas('clientes','20000000-0000-4000-8000-000000000003','10000000-0000-4000-8000-000000000001',jsonb_build_array(jsonb_build_object('expected',old_a,'new',jsonb_build_object('id','CLI-1','nombre','No permitido')))); RAISE EXCEPTION 'Prueba fallida: RPC rechaza versión antigua' USING ERRCODE='P9999'; EXCEPTION WHEN serialization_failure THEN INSERT INTO pg_temp.aislamiento_resultados VALUES('RPC rechaza versión antigua'); END;
BEGIN PERFORM erp_multi_test.erp_sync_cas('clientes','20000000-0000-4000-8000-000000000003','10000000-0000-4000-8000-000000000001','[{"expected":null,"new":{"id":"CLI-2","nombre":"No permitido","empresa_id":"10000000-0000-4000-8000-000000000002"}}]'::jsonb); RAISE EXCEPTION 'Prueba fallida: RPC rechaza empresa distinta en cuerpo' USING ERRCODE='P9999'; EXCEPTION WHEN insufficient_privilege THEN INSERT INTO pg_temp.aislamiento_resultados VALUES('RPC rechaza empresa distinta en cuerpo'); END;
BEGIN PERFORM erp_multi_test.erp_sync_cas('clientes','20000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','[{"expected":null,"new":{"id":"CLI-2","nombre":"No permitido"}}]'::jsonb); RAISE EXCEPTION 'Prueba fallida: RPC rechaza actor distinto' USING ERRCODE='P9999'; EXCEPTION WHEN insufficient_privilege THEN INSERT INTO pg_temp.aislamiento_resultados VALUES('RPC rechaza actor distinto'); END;
BEGIN PERFORM erp_multi_test.erp_sync_cas('clientes','20000000-0000-4000-8000-000000000003',null,'[{"expected":null,"new":{"id":"CLI-2","nombre":"No permitido"}}]'::jsonb); RAISE EXCEPTION 'Prueba fallida: RPC rechaza empresa ausente' USING ERRCODE='P9999'; EXCEPTION WHEN insufficient_privilege THEN INSERT INTO pg_temp.aislamiento_resultados VALUES('RPC rechaza empresa ausente'); END;
BEGIN PERFORM erp_multi_test.erp_sync_cas('auditoria_operaciones','20000000-0000-4000-8000-000000000003','10000000-0000-4000-8000-000000000001','[{"expected":null,"new":{"id":"CLI-2","nombre":"No permitido"}}]'::jsonb); RAISE EXCEPTION 'Prueba fallida: RPC rechaza tabla fuera de lista' USING ERRCODE='P9999'; EXCEPTION WHEN insufficient_privilege THEN INSERT INTO pg_temp.aislamiento_resultados VALUES('RPC rechaza tabla fuera de lista'); END;
BEGIN PERFORM erp_multi_test.erp_sync_cas('clientes','20000000-0000-4000-8000-000000000003','10000000-0000-4000-8000-000000000001','[{"expected":null,"new":{"id":"CLI-LOTE","nombre":"No persistir"}},{"expected":null,"new":{"id":"CLI-OTRO","nombre":"No permitido","empresa_id":"10000000-0000-4000-8000-000000000002"}}]'::jsonb); RAISE EXCEPTION 'Prueba fallida: RPC revierte lote completo si segundo registro no corresponde' USING ERRCODE='P9999'; EXCEPTION WHEN insufficient_privilege THEN INSERT INTO pg_temp.aislamiento_resultados VALUES('RPC revierte lote completo si segundo registro no corresponde'); END;
IF NOT coalesce(((SELECT count(*)=0 FROM erp_multi_test.clientes WHERE id='CLI-LOTE')),false) THEN RAISE EXCEPTION 'Prueba fallida: Lote fallido no deja registros parciales'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('Lote fallido no deja registros parciales');
snapshot:=erp_multi_test.erp_backup_snapshot('20000000-0000-4000-8000-000000000003','10000000-0000-4000-8000-000000000001');
IF NOT coalesce((snapshot->>'empresa_id'='10000000-0000-4000-8000-000000000001' AND snapshot->>'format'='3'),false) THEN RAISE EXCEPTION 'Prueba fallida: Respaldo identifica explícitamente empresa'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('Respaldo identifica explícitamente empresa');
IF NOT coalesce((NOT EXISTS(SELECT 1 FROM jsonb_each(snapshot->'tables') x CROSS JOIN LATERAL jsonb_array_elements(x.value) v WHERE v->>'empresa_id' IS DISTINCT FROM '10000000-0000-4000-8000-000000000001')),false) THEN RAISE EXCEPTION 'Prueba fallida: Respaldo no mezcla filas de otras empresas'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('Respaldo no mezcla filas de otras empresas');
IF NOT coalesce(((SELECT count(*)=42 FROM jsonb_object_keys(snapshot->'tables'))),false) THEN RAISE EXCEPTION 'Prueba fallida: Respaldo incluye todas las tablas de negocio'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('Respaldo incluye todas las tablas de negocio');
IF NOT coalesce((NOT (snapshot->'tables' ? 'perfil_usuario')),false) THEN RAISE EXCEPTION 'Prueba fallida: Respaldo no incluye preferencias personales'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('Respaldo no incluye preferencias personales');
IF NOT coalesce((jsonb_array_length(snapshot->'tables'->'clientes')=1 AND snapshot->'tables'->'clientes'->0->>'nombre'='A actualizado'),false) THEN RAISE EXCEPTION 'Prueba fallida: Respaldo muestra únicamente el cliente seleccionado'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('Respaldo muestra únicamente el cliente seleccionado'); END $test$;
INSERT INTO erp_multi_test.cuentas_contables(empresa_id,id,codigo,nombre,tipo,naturaleza) VALUES('10000000-0000-4000-8000-000000000001','CC1','1101','Caja','1','deudora'),('10000000-0000-4000-8000-000000000001','CC2','6100','Gasto','6','deudora');
SELECT erp_multi_test.erp_sync_nomina_cas('20000000-0000-4000-8000-000000000003','10000000-0000-4000-8000-000000000001','{"diario_contable":[{"expected":null,"new":{"id":"ASI-RPC","fecha":"2026-04-02","descripcion":"Prueba RPC","partidas_sync":[{"tipo":"D","cuenta_codigo":"6100","monto":50,"descripcion":"D"},{"tipo":"C","cuenta_codigo":"1101","monto":50,"descripcion":"C"}]}}],"movimientos_bancarios":[],"planillas":[]}'::jsonb); SET CONSTRAINTS ALL IMMEDIATE; SET CONSTRAINTS ALL DEFERRED;
DO $test$ DECLARE old_a jsonb; old_b jsonb; snapshot jsonb; BEGIN IF NOT coalesce(((SELECT count(*)=2 AND count(*) FILTER(WHERE empresa_id='10000000-0000-4000-8000-000000000001')=2 FROM erp_multi_test.diario_partidas WHERE asiento_id='ASI-RPC')),false) THEN RAISE EXCEPTION 'Prueba fallida: RPC contable confirma partidas de empresa seleccionada'; END IF; INSERT INTO pg_temp.aislamiento_resultados VALUES('RPC contable confirma partidas de empresa seleccionada');
BEGIN PERFORM erp_multi_test.erp_sync_nomina_cas('20000000-0000-4000-8000-000000000003','10000000-0000-4000-8000-000000000001','{"diario_contable":[{"expected":null,"new":{"id":"ASI-OTRO","fecha":"2026-04-02","descripcion":"Prueba RPC","partidas_sync":[{"tipo":"D","cuenta_codigo":"6100","monto":50,"descripcion":"D"},{"tipo":"C","cuenta_codigo":"1101","monto":50,"descripcion":"C"}],"empresa_id":"10000000-0000-4000-8000-000000000002"}}],"movimientos_bancarios":[],"planillas":[]}'::jsonb); RAISE EXCEPTION 'Prueba fallida: RPC contable rechaza lote con empresa ajena' USING ERRCODE='P9999'; EXCEPTION WHEN insufficient_privilege THEN INSERT INTO pg_temp.aislamiento_resultados VALUES('RPC contable rechaza lote con empresa ajena'); END; END $test$;
SELECT set_config('request.jwt.claims','{"sub":"20000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);DO $test$ DECLARE old_a jsonb; old_b jsonb; snapshot jsonb; BEGIN BEGIN PERFORM erp_multi_test.erp_sync_cas('clientes','20000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000002','[{"expected":null,"new":{"id":"CLI-AJENO","nombre":"No permitido"}}]'::jsonb); RAISE EXCEPTION 'Prueba fallida: Usuario A no sincroniza empresa B' USING ERRCODE='P9999'; EXCEPTION WHEN insufficient_privilege THEN INSERT INTO pg_temp.aislamiento_resultados VALUES('Usuario A no sincroniza empresa B'); END;
BEGIN PERFORM erp_multi_test.erp_backup_snapshot('20000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000002'); RAISE EXCEPTION 'Prueba fallida: Usuario A no solicita respaldo B' USING ERRCODE='P9999'; EXCEPTION WHEN insufficient_privilege THEN INSERT INTO pg_temp.aislamiento_resultados VALUES('Usuario A no solicita respaldo B'); END; END $test$;
SELECT set_config('request.jwt.claims','{"sub":"20000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal1"}',true);DO $test$ DECLARE old_a jsonb; old_b jsonb; snapshot jsonb; BEGIN BEGIN PERFORM erp_multi_test.erp_sync_cas('clientes','20000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','[{"expected":null,"new":{"id":"CLI-2","nombre":"No permitido"}}]'::jsonb); RAISE EXCEPTION 'Prueba fallida: Sin MFA no hay RPC de escritura' USING ERRCODE='P9999'; EXCEPTION WHEN insufficient_privilege THEN INSERT INTO pg_temp.aislamiento_resultados VALUES('Sin MFA no hay RPC de escritura'); END;
BEGIN PERFORM erp_multi_test.erp_backup_snapshot('20000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001'); RAISE EXCEPTION 'Prueba fallida: Sin MFA no hay respaldo' USING ERRCODE='P9999'; EXCEPTION WHEN insufficient_privilege THEN INSERT INTO pg_temp.aislamiento_resultados VALUES('Sin MFA no hay respaldo'); END; END $test$;
RESET ROLE; SELECT count(*) as casos,array_agg(prueba) as resultados FROM pg_temp.aislamiento_resultados; ROLLBACK;