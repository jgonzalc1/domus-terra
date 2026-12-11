-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261204002947 · erp_fase8_optimizar_mfa_empresas
ALTER POLICY saas_empresa_mfa ON erp_saas.empresas USING (((SELECT auth.jwt())->>'aal')='aal2') WITH CHECK (((SELECT auth.jwt())->>'aal')='aal2');
ALTER POLICY saas_membresia_mfa ON erp_saas.membresias USING (((SELECT auth.jwt())->>'aal')='aal2') WITH CHECK (((SELECT auth.jwt())->>'aal')='aal2');
