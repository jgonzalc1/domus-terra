-- EXCLUSIVAMENTE proyecto yiulhfouvwdlmtpfckhs. No aplicar a producción.
GRANT USAGE ON SCHEMA erp_saas,erp_multi TO authenticated;
GRANT SELECT ON erp_saas.empresas,erp_saas.membresias,erp_saas.roles_catalogo TO authenticated;
CREATE POLICY propia_membresia ON erp_saas.membresias FOR SELECT TO authenticated USING (usuario_id=(SELECT auth.uid()) AND activa AND (SELECT auth.jwt()->>'aal')='aal2');
CREATE POLICY empresa_autorizada ON erp_saas.empresas FOR SELECT TO authenticated USING (activa AND EXISTS(SELECT 1 FROM erp_saas.membresias m WHERE m.empresa_id=id AND m.usuario_id=(SELECT auth.uid()) AND m.activa));
CREATE POLICY catalogo_aal2 ON erp_saas.roles_catalogo FOR SELECT TO authenticated USING ((SELECT auth.uid()) IS NOT NULL AND (SELECT auth.jwt()->>'aal')='aal2');
GRANT SELECT,UPDATE ON public.identidad_empresa TO authenticated;
CREATE POLICY identidad_lectura ON public.identidad_empresa FOR SELECT TO authenticated USING (erp_multi.es_admin_empresa(empresa_id));
CREATE POLICY identidad_actualizacion ON public.identidad_empresa FOR UPDATE TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER identidad_no_traslado BEFORE UPDATE OF empresa_id ON public.identidad_empresa FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();
REVOKE UPDATE ON public.identidad_empresa FROM authenticated;
GRANT UPDATE(datos,logo,updated_at) ON public.identidad_empresa TO authenticated;
GRANT SELECT,INSERT,UPDATE ON public.perfil_usuario TO authenticated;
CREATE POLICY perfil_propio ON public.perfil_usuario FOR ALL TO authenticated USING (user_id=(SELECT auth.uid()) AND (SELECT auth.jwt()->>'aal')='aal2') WITH CHECK (user_id=(SELECT auth.uid()) AND (SELECT auth.jwt()->>'aal')='aal2');
CREATE FUNCTION public.erp_identidad_membresias() RETURNS jsonb LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT coalesce(jsonb_agg(jsonb_build_object('empresa_id',m.empresa_id,'rol',m.rol) ORDER BY m.empresa_id),'[]'::jsonb) FROM erp_saas.membresias m WHERE erp_multi.es_admin_empresa(m.empresa_id) AND m.usuario_id=auth.uid()
$$;
REVOKE ALL ON FUNCTION public.erp_identidad_membresias() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.erp_identidad_membresias() TO authenticated;
GRANT SELECT ON ALL TABLES IN SCHEMA erp_multi TO authenticated;
DO $grant$ DECLARE t record;BEGIN FOR t IN SELECT tablename FROM pg_tables WHERE schemaname='erp_multi' AND tablename NOT IN ('auditoria_operaciones','dashboard_preferencias','dashboard_contable_preferencias') LOOP EXECUTE format('GRANT INSERT,UPDATE ON erp_multi.%I TO authenticated',t.tablename); IF t.tablename NOT IN ('diario_contable','diario_partidas','cierres_contables') THEN EXECUTE format('GRANT DELETE ON erp_multi.%I TO authenticated',t.tablename); END IF; END LOOP; END $grant$;
GRANT INSERT,UPDATE ON erp_multi.dashboard_preferencias,erp_multi.dashboard_contable_preferencias TO authenticated;
GRANT EXECUTE ON FUNCTION erp_multi.es_admin_empresa(uuid),erp_multi.erp_mi_contexto_rol(uuid),erp_multi.erp_nomina_acceso(uuid),erp_multi.erp_sync_cas(text,uuid,uuid,jsonb),erp_multi.erp_sync_nomina_cas(uuid,uuid,jsonb),erp_multi.erp_backup_snapshot(uuid,uuid),erp_multi.erp_validar_nomina_vinculos(uuid,text) TO authenticated;
ALTER ROLE authenticator SET pgrst.db_schemas = 'public, storage, graphql_public, erp_multi';
NOTIFY pgrst,'reload config';
NOTIFY pgrst,'reload schema';