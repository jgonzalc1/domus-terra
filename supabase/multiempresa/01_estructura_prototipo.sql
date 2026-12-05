-- Prototipo estructural: NO habilitar API ni copiar datos hasta aprobar pruebas funcionales.
CREATE SCHEMA erp_multi;
REVOKE ALL ON SCHEMA erp_multi FROM PUBLIC,anon,authenticated;
CREATE FUNCTION erp_multi.es_admin_empresa(p_empresa uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT auth.uid() IS NOT NULL AND coalesce(auth.jwt()->>'aal','')='aal2' AND EXISTS(SELECT 1 FROM erp_saas.membresias m JOIN erp_saas.empresas e ON e.id=m.empresa_id JOIN erp_saas.roles_catalogo r ON r.clave=m.rol WHERE m.empresa_id=p_empresa AND m.usuario_id=auth.uid() AND m.activa AND e.activa AND r.clave='admin' AND r.habilitado);
$$;
REVOKE ALL ON FUNCTION erp_multi.es_admin_empresa(uuid) FROM PUBLIC,anon,authenticated;
CREATE FUNCTION erp_multi.proteger_empresa() RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$ BEGIN IF NEW.empresa_id IS DISTINCT FROM OLD.empresa_id THEN RAISE EXCEPTION 'No se permite mover un registro entre empresas' USING ERRCODE='42501'; END IF; RETURN NEW; END $$;
REVOKE ALL ON FUNCTION erp_multi.proteger_empresa() FROM PUBLIC,anon,authenticated;


CREATE TABLE erp_multi.activos_fijos (LIKE public.activos_fijos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.activos_fijos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.activos_fijos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.activos_fijos FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.activos_fijos FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.articulos_inv (LIKE public.articulos_inv INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.articulos_inv ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.articulos_inv FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.articulos_inv FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.articulos_inv FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.bitacora_obra (LIKE public.bitacora_obra INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.bitacora_obra ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.bitacora_obra FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.bitacora_obra FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.bitacora_obra FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.centros_costo (LIKE public.centros_costo INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.centros_costo ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.centros_costo FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.centros_costo FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.centros_costo FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.cierres_contables (LIKE public.cierres_contables INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.cierres_contables ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.cierres_contables FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.cierres_contables FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.cierres_contables FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.clientes (LIKE public.clientes INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.clientes ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.clientes FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.clientes FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.clientes FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.contactos (LIKE public.contactos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.contactos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.contactos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.contactos FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.contactos FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.cotizaciones (LIKE public.cotizaciones INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.cotizaciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.cotizaciones FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.cotizaciones FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.cotizaciones FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.crm_leads (LIKE public.crm_leads INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.crm_leads ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.crm_leads FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.crm_leads FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.crm_leads FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.cuentas_bancarias (LIKE public.cuentas_bancarias INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.cuentas_bancarias ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.cuentas_bancarias FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.cuentas_bancarias FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.cuentas_bancarias FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.cuentas_contables (LIKE public.cuentas_contables INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.cuentas_contables ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.cuentas_contables FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.cuentas_contables FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.cuentas_contables FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.cxc (LIKE public.cxc INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.cxc ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.cxc FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.cxc FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.cxc FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.cxp (LIKE public.cxp INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.cxp ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.cxp FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.cxp FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.cxp FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.diario_contable (LIKE public.diario_contable INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.diario_contable ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.diario_contable FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.diario_contable FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.diario_contable FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.diario_partidas (LIKE public.diario_partidas INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.diario_partidas ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.diario_partidas FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.diario_partidas FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.diario_partidas FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.empleados (LIKE public.empleados INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.empleados ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.empleados FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.empleados FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.empleados FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.fianzas (LIKE public.fianzas INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.fianzas ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.fianzas FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.fianzas FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.fianzas FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.gastos (LIKE public.gastos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.gastos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.gastos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.gastos FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.gastos FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.horas_maquina (LIKE public.horas_maquina INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.horas_maquina ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.horas_maquina FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.horas_maquina FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.horas_maquina FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.ingresos (LIKE public.ingresos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.ingresos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.ingresos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.ingresos FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.ingresos FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.licencias_proyecto (LIKE public.licencias_proyecto INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.licencias_proyecto ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.licencias_proyecto FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.licencias_proyecto FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.licencias_proyecto FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.mantenimientos (LIKE public.mantenimientos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.mantenimientos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.mantenimientos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.mantenimientos FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.mantenimientos FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.materiales (LIKE public.materiales INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.materiales ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.materiales FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.materiales FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.materiales FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.movimientos_bancarios (LIKE public.movimientos_bancarios INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.movimientos_bancarios ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.movimientos_bancarios FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.movimientos_bancarios FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.movimientos_bancarios FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.movimientos_inventario (LIKE public.movimientos_inventario INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.movimientos_inventario ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.movimientos_inventario FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.movimientos_inventario FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.movimientos_inventario FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.ordenes_cambio (LIKE public.ordenes_cambio INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.ordenes_cambio ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.ordenes_cambio FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.ordenes_cambio FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.ordenes_cambio FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.ordenes_compra (LIKE public.ordenes_compra INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.ordenes_compra ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.ordenes_compra FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.ordenes_compra FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.ordenes_compra FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.pagos_cxp (LIKE public.pagos_cxp INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.pagos_cxp ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.pagos_cxp FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.pagos_cxp FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.pagos_cxp FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.pendientes_entrega (LIKE public.pendientes_entrega INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.pendientes_entrega ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.pendientes_entrega FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.pendientes_entrega FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.pendientes_entrega FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.planilla_empleados (LIKE public.planilla_empleados INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.planilla_empleados ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.planilla_empleados FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.planilla_empleados FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.planilla_empleados FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.planillas (LIKE public.planillas INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.planillas ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.planillas FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.planillas FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.planillas FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.presupuesto_contable (LIKE public.presupuesto_contable INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.presupuesto_contable ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.presupuesto_contable FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.presupuesto_contable FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.presupuesto_contable FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.presupuesto_items (LIKE public.presupuesto_items INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.presupuesto_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.presupuesto_items FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.presupuesto_items FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.presupuesto_items FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.presupuestos (LIKE public.presupuestos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.presupuestos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.presupuestos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.presupuestos FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.presupuestos FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.proveedores (LIKE public.proveedores INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.proveedores ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.proveedores FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.proveedores FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.proveedores FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.proyectos (LIKE public.proyectos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.proyectos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.proyectos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.proyectos FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.proyectos FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.retenciones (LIKE public.retenciones INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.retenciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.retenciones FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.retenciones FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.retenciones FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.seguimiento (LIKE public.seguimiento INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.seguimiento ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.seguimiento FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.seguimiento FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.seguimiento FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.traslados (LIKE public.traslados INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.traslados ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.traslados FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.traslados FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.traslados FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.vacaciones (LIKE public.vacaciones INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.vacaciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.vacaciones FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.vacaciones FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.vacaciones FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

ALTER TABLE erp_multi.cuentas_contables ADD UNIQUE(empresa_id,codigo);

ALTER TABLE erp_multi.activos_fijos ADD FOREIGN KEY(empresa_id,proveedor_id) REFERENCES erp_multi.proveedores(empresa_id,id) ON DELETE SET NULL (proveedor_id);
CREATE INDEX ON erp_multi.activos_fijos(empresa_id,proveedor_id);

ALTER TABLE erp_multi.bitacora_obra ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi.bitacora_obra(empresa_id,proyecto_id);

ALTER TABLE erp_multi.contactos ADD FOREIGN KEY(empresa_id,cliente_id) REFERENCES erp_multi.clientes(empresa_id,id) ON DELETE SET NULL (cliente_id);
CREATE INDEX ON erp_multi.contactos(empresa_id,cliente_id);

ALTER TABLE erp_multi.contactos ADD FOREIGN KEY(empresa_id,proveedor_id) REFERENCES erp_multi.proveedores(empresa_id,id) ON DELETE SET NULL (proveedor_id);
CREATE INDEX ON erp_multi.contactos(empresa_id,proveedor_id);

ALTER TABLE erp_multi.cxc ADD FOREIGN KEY(empresa_id,cliente_id) REFERENCES erp_multi.clientes(empresa_id,id) ON DELETE SET NULL (cliente_id);
CREATE INDEX ON erp_multi.cxc(empresa_id,cliente_id);

ALTER TABLE erp_multi.cxc ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ON DELETE SET NULL (proyecto_id);
CREATE INDEX ON erp_multi.cxc(empresa_id,proyecto_id);

ALTER TABLE erp_multi.cxp ADD FOREIGN KEY(empresa_id,proveedor_id) REFERENCES erp_multi.proveedores(empresa_id,id) ON DELETE SET NULL (proveedor_id);
CREATE INDEX ON erp_multi.cxp(empresa_id,proveedor_id);

ALTER TABLE erp_multi.cxp ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ON DELETE SET NULL (proyecto_id);
CREATE INDEX ON erp_multi.cxp(empresa_id,proyecto_id);

ALTER TABLE erp_multi.diario_partidas ADD FOREIGN KEY(empresa_id,asiento_id) REFERENCES erp_multi.diario_contable(empresa_id,id) ON DELETE CASCADE;
CREATE INDEX ON erp_multi.diario_partidas(empresa_id,asiento_id);

ALTER TABLE erp_multi.fianzas ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi.fianzas(empresa_id,proyecto_id);

ALTER TABLE erp_multi.gastos ADD FOREIGN KEY(empresa_id,proveedor_id) REFERENCES erp_multi.proveedores(empresa_id,id) ON DELETE SET NULL (proveedor_id);
CREATE INDEX ON erp_multi.gastos(empresa_id,proveedor_id);

ALTER TABLE erp_multi.gastos ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ON DELETE SET NULL (proyecto_id);
CREATE INDEX ON erp_multi.gastos(empresa_id,proyecto_id);

ALTER TABLE erp_multi.horas_maquina ADD FOREIGN KEY(empresa_id,activo_id) REFERENCES erp_multi.activos_fijos(empresa_id,id) ;
CREATE INDEX ON erp_multi.horas_maquina(empresa_id,activo_id);

ALTER TABLE erp_multi.horas_maquina ADD FOREIGN KEY(empresa_id,oc_id) REFERENCES erp_multi.ordenes_compra(empresa_id,id) ;
CREATE INDEX ON erp_multi.horas_maquina(empresa_id,oc_id);

ALTER TABLE erp_multi.horas_maquina ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi.horas_maquina(empresa_id,proyecto_id);

ALTER TABLE erp_multi.ingresos ADD FOREIGN KEY(empresa_id,cliente_id) REFERENCES erp_multi.clientes(empresa_id,id) ON DELETE SET NULL (cliente_id);
CREATE INDEX ON erp_multi.ingresos(empresa_id,cliente_id);

ALTER TABLE erp_multi.ingresos ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ON DELETE SET NULL (proyecto_id);
CREATE INDEX ON erp_multi.ingresos(empresa_id,proyecto_id);

ALTER TABLE erp_multi.licencias_proyecto ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi.licencias_proyecto(empresa_id,proyecto_id);

ALTER TABLE erp_multi.mantenimientos ADD FOREIGN KEY(empresa_id,activo_id) REFERENCES erp_multi.activos_fijos(empresa_id,id) ;
CREATE INDEX ON erp_multi.mantenimientos(empresa_id,activo_id);

ALTER TABLE erp_multi.materiales ADD FOREIGN KEY(empresa_id,proveedor_id) REFERENCES erp_multi.proveedores(empresa_id,id) ON DELETE SET NULL (proveedor_id);
CREATE INDEX ON erp_multi.materiales(empresa_id,proveedor_id);

ALTER TABLE erp_multi.movimientos_bancarios ADD FOREIGN KEY(empresa_id,cuenta_id) REFERENCES erp_multi.cuentas_bancarias(empresa_id,id) ON DELETE CASCADE;
CREATE INDEX ON erp_multi.movimientos_bancarios(empresa_id,cuenta_id);

ALTER TABLE erp_multi.movimientos_inventario ADD FOREIGN KEY(empresa_id,articulo_id) REFERENCES erp_multi.articulos_inv(empresa_id,id) ;
CREATE INDEX ON erp_multi.movimientos_inventario(empresa_id,articulo_id);

ALTER TABLE erp_multi.ordenes_cambio ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi.ordenes_cambio(empresa_id,proyecto_id);

ALTER TABLE erp_multi.ordenes_compra ADD FOREIGN KEY(empresa_id,proveedor_id) REFERENCES erp_multi.proveedores(empresa_id,id) ;
CREATE INDEX ON erp_multi.ordenes_compra(empresa_id,proveedor_id);

ALTER TABLE erp_multi.ordenes_compra ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi.ordenes_compra(empresa_id,proyecto_id);

ALTER TABLE erp_multi.pagos_cxp ADD FOREIGN KEY(empresa_id,banco_id) REFERENCES erp_multi.cuentas_bancarias(empresa_id,id) ;
CREATE INDEX ON erp_multi.pagos_cxp(empresa_id,banco_id);

ALTER TABLE erp_multi.pagos_cxp ADD FOREIGN KEY(empresa_id,gasto_ref) REFERENCES erp_multi.gastos(empresa_id,id) ;
CREATE INDEX ON erp_multi.pagos_cxp(empresa_id,gasto_ref);

ALTER TABLE erp_multi.pendientes_entrega ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi.pendientes_entrega(empresa_id,proyecto_id);

ALTER TABLE erp_multi.planilla_empleados ADD FOREIGN KEY(empresa_id,empleado_id) REFERENCES erp_multi.empleados(empresa_id,id) ON DELETE RESTRICT;
CREATE INDEX ON erp_multi.planilla_empleados(empresa_id,empleado_id);

ALTER TABLE erp_multi.planilla_empleados ADD FOREIGN KEY(empresa_id,planilla_id) REFERENCES erp_multi.planillas(empresa_id,id) ON DELETE CASCADE;
CREATE INDEX ON erp_multi.planilla_empleados(empresa_id,planilla_id);

ALTER TABLE erp_multi.presupuesto_items ADD FOREIGN KEY(empresa_id,presupuesto_id) REFERENCES erp_multi.presupuestos(empresa_id,id) ON DELETE CASCADE;
CREATE INDEX ON erp_multi.presupuesto_items(empresa_id,presupuesto_id);

ALTER TABLE erp_multi.presupuestos ADD FOREIGN KEY(empresa_id,cliente_id) REFERENCES erp_multi.clientes(empresa_id,id) ON DELETE SET NULL (cliente_id);
CREATE INDEX ON erp_multi.presupuestos(empresa_id,cliente_id);

ALTER TABLE erp_multi.presupuestos ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ON DELETE SET NULL (proyecto_id);
CREATE INDEX ON erp_multi.presupuestos(empresa_id,proyecto_id);

ALTER TABLE erp_multi.proyectos ADD FOREIGN KEY(empresa_id,cliente_id) REFERENCES erp_multi.clientes(empresa_id,id) ON DELETE SET NULL (cliente_id);
CREATE INDEX ON erp_multi.proyectos(empresa_id,cliente_id);

ALTER TABLE erp_multi.retenciones ADD FOREIGN KEY(empresa_id,cliente_id) REFERENCES erp_multi.clientes(empresa_id,id) ON DELETE SET NULL (cliente_id);
CREATE INDEX ON erp_multi.retenciones(empresa_id,cliente_id);

ALTER TABLE erp_multi.seguimiento ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ON DELETE CASCADE;
CREATE INDEX ON erp_multi.seguimiento(empresa_id,proyecto_id);

ALTER TABLE erp_multi.traslados ADD FOREIGN KEY(empresa_id,activo_id) REFERENCES erp_multi.activos_fijos(empresa_id,id) ;
CREATE INDEX ON erp_multi.traslados(empresa_id,activo_id);

ALTER TABLE erp_multi.traslados ADD FOREIGN KEY(empresa_id,oc_id) REFERENCES erp_multi.ordenes_compra(empresa_id,id) ;
CREATE INDEX ON erp_multi.traslados(empresa_id,oc_id);

ALTER TABLE erp_multi.traslados ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi.traslados(empresa_id,proyecto_id);

ALTER TABLE erp_multi.vacaciones ADD FOREIGN KEY(empresa_id,empleado_id) REFERENCES erp_multi.empleados(empresa_id,id) ON DELETE CASCADE;
CREATE INDEX ON erp_multi.vacaciones(empresa_id,empleado_id);

-- Auditoría separada: sin permisos de escritura para clientes.
CREATE TABLE erp_multi.auditoria_operaciones(id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT,tabla text NOT NULL,registro_id text NOT NULL,operacion text NOT NULL CHECK(operacion IN ('INSERT','UPDATE','DELETE')),actor_id uuid,fecha timestamptz NOT NULL DEFAULT now());
ALTER TABLE erp_multi.auditoria_operaciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.auditoria_operaciones FORCE ROW LEVEL SECURITY;
CREATE POLICY lectura_empresa ON erp_multi.auditoria_operaciones FOR SELECT TO authenticated USING (erp_multi.es_admin_empresa(empresa_id));
CREATE INDEX ON erp_multi.auditoria_operaciones(empresa_id,fecha);
CREATE FUNCTION erp_multi.auditar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$ BEGIN INSERT INTO erp_multi.auditoria_operaciones(empresa_id,tabla,registro_id,operacion,actor_id) VALUES(CASE WHEN TG_OP='DELETE' THEN OLD.empresa_id ELSE NEW.empresa_id END,TG_TABLE_NAME,CASE WHEN TG_OP='DELETE' THEN OLD.id ELSE NEW.id END,TG_OP,auth.uid()); IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW; END $$;
REVOKE ALL ON FUNCTION erp_multi.auditar() FROM PUBLIC,anon,authenticated;

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.activos_fijos FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.articulos_inv FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.bitacora_obra FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.centros_costo FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.cierres_contables FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.clientes FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.contactos FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.cotizaciones FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.crm_leads FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.cuentas_bancarias FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.cuentas_contables FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.cxc FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.cxp FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.diario_contable FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.diario_partidas FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.empleados FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.fianzas FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.gastos FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.horas_maquina FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.ingresos FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.licencias_proyecto FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.mantenimientos FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.materiales FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.movimientos_bancarios FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.movimientos_inventario FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.ordenes_cambio FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.ordenes_compra FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.pagos_cxp FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.pendientes_entrega FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.planilla_empleados FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.planillas FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.presupuesto_contable FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.presupuesto_items FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.presupuestos FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.proveedores FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.proyectos FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.retenciones FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.seguimiento FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.traslados FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.vacaciones FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

REVOKE ALL ON ALL TABLES IN SCHEMA erp_multi FROM PUBLIC,anon,authenticated;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA erp_multi FROM PUBLIC,anon,authenticated;
