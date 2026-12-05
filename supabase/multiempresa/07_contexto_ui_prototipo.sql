-- Prototipo de contratos del selector y preferencias empresariales. No conceder acceso público.
CREATE FUNCTION erp_multi.erp_mi_contexto_rol(p_empresa uuid) RETURNS jsonb LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT CASE WHEN erp_multi.es_admin_empresa(p_empresa) THEN (SELECT jsonb_build_object('rol',r.clave,'nombre',r.nombre,'descripcion',r.descripcion,'permisos',r.permisos,'habilitado',r.habilitado,'catalogo',(SELECT jsonb_agg(jsonb_build_object('rol',c.clave,'nombre',c.nombre,'descripcion',c.descripcion,'permisos',c.permisos,'habilitado',c.habilitado) ORDER BY c.clave) FROM erp_saas.roles_catalogo c)) FROM erp_saas.roles_catalogo r WHERE r.clave='admin') ELSE NULL END
$$;
CREATE FUNCTION erp_multi.erp_nomina_acceso(p_empresa uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT erp_multi.es_admin_empresa(p_empresa) AND EXISTS(SELECT 1 FROM erp_multi.cuentas_contables WHERE empresa_id=p_empresa AND codigo='2120' AND activa=true AND NOT coalesce(grupo,false))
$$;
CREATE TABLE erp_multi.dashboard_preferencias(LIKE public.dashboard_preferencias INCLUDING DEFAULTS INCLUDING CONSTRAINTS,empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT,PRIMARY KEY(empresa_id,user_id),FOREIGN KEY(user_id) REFERENCES auth.users(id) ON DELETE CASCADE);
ALTER TABLE erp_multi.dashboard_preferencias ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.dashboard_preferencias FORCE ROW LEVEL SECURITY;
CREATE POLICY preferencia_propia ON erp_multi.dashboard_preferencias FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id) AND user_id=auth.uid()) WITH CHECK (erp_multi.es_admin_empresa(empresa_id) AND user_id=auth.uid());
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.dashboard_preferencias FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();
REVOKE ALL ON erp_multi.dashboard_preferencias FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_multi.dashboard_contable_preferencias(LIKE public.dashboard_contable_preferencias INCLUDING DEFAULTS INCLUDING CONSTRAINTS,empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT,PRIMARY KEY(empresa_id,user_id),FOREIGN KEY(user_id) REFERENCES auth.users(id) ON DELETE CASCADE);
ALTER TABLE erp_multi.dashboard_contable_preferencias ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.dashboard_contable_preferencias FORCE ROW LEVEL SECURITY;
CREATE POLICY preferencia_propia ON erp_multi.dashboard_contable_preferencias FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id) AND user_id=auth.uid()) WITH CHECK (erp_multi.es_admin_empresa(empresa_id) AND user_id=auth.uid());
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.dashboard_contable_preferencias FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();
REVOKE ALL ON erp_multi.dashboard_contable_preferencias FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi.erp_mi_contexto_rol(uuid),erp_multi.erp_nomina_acceso(uuid) FROM PUBLIC,anon,authenticated;
