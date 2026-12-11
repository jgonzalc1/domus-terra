-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261204002846 · erp_fase8_base_empresas_membresias
-- Fundamento aditivo de empresas y membresías. No habilita usuarios externos.
DO $$
DECLARE actor uuid;
BEGIN
 IF (SELECT count(*) FROM auth.users)<>1 THEN RAISE EXCEPTION 'El alta inicial requiere exactamente un usuario existente'; END IF;
 SELECT id INTO actor FROM auth.users;
 IF NOT EXISTS (SELECT 1 FROM auth.mfa_factors WHERE user_id=actor AND factor_type='totp' AND status='verified') THEN
  RAISE EXCEPTION 'El administrador inicial debe tener TOTP verificado';
 END IF;
 IF EXISTS (SELECT 1 FROM pg_namespace WHERE nspname='erp_saas') THEN RAISE EXCEPTION 'El esquema de empresas ya existe; no duplicarlo'; END IF;
END $$;
CREATE SCHEMA erp_saas;
REVOKE ALL ON SCHEMA erp_saas FROM PUBLIC, anon, authenticated;
GRANT USAGE ON SCHEMA erp_saas TO authenticated;
CREATE TABLE erp_saas.empresas (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 nombre text NOT NULL CHECK (length(btrim(nombre)) BETWEEN 1 AND 150),
 activa boolean NOT NULL DEFAULT true,
 creada_en timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE erp_saas.membresias (
 empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT,
 usuario_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
 rol text NOT NULL CHECK (rol IN ('admin','operador','lector')),
 activa boolean NOT NULL DEFAULT true,
 creada_en timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY (empresa_id,usuario_id)
);
CREATE INDEX membresias_usuario_activas ON erp_saas.membresias(usuario_id,empresa_id) WHERE activa;
ALTER TABLE erp_saas.empresas ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_saas.membresias ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE erp_saas.empresas, erp_saas.membresias FROM PUBLIC, anon, authenticated;
GRANT SELECT ON TABLE erp_saas.empresas,erp_saas.membresias TO authenticated;
CREATE POLICY saas_empresa_mfa ON erp_saas.empresas AS RESTRICTIVE
 FOR ALL TO authenticated USING ((SELECT auth.jwt()->>'aal')='aal2') WITH CHECK ((SELECT auth.jwt()->>'aal')='aal2');
CREATE POLICY saas_membresia_mfa ON erp_saas.membresias AS RESTRICTIVE
 FOR ALL TO authenticated USING ((SELECT auth.jwt()->>'aal')='aal2') WITH CHECK ((SELECT auth.jwt()->>'aal')='aal2');
CREATE POLICY saas_membresia_propia ON erp_saas.membresias
 FOR SELECT TO authenticated USING (activa AND usuario_id=(SELECT auth.uid()));
CREATE POLICY saas_empresa_visible ON erp_saas.empresas
 FOR SELECT TO authenticated USING (activa AND EXISTS(SELECT 1 FROM erp_saas.membresias m WHERE m.empresa_id=empresas.id AND m.usuario_id=(SELECT auth.uid()) AND m.activa));
-- No policies de escritura ni grants de escritura a roles cliente: alta controlada por administrador de BD.
WITH inicial AS (INSERT INTO erp_saas.empresas(nombre) VALUES ('Domus Terra') RETURNING id)
INSERT INTO erp_saas.membresias(empresa_id,usuario_id,rol)
SELECT inicial.id,u.id,'admin' FROM inicial CROSS JOIN auth.users u;
