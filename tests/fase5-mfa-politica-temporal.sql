-- Validación de la política propuesta sin cambiar ninguna tabla de producción.
BEGIN;
CREATE TEMP TABLE erp_mfa_qa (id text PRIMARY KEY) ON COMMIT DROP;
INSERT INTO erp_mfa_qa VALUES ('qa');
ALTER TABLE erp_mfa_qa ENABLE ROW LEVEL SECURITY;
CREATE POLICY qa_owner ON erp_mfa_qa FOR ALL TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY erp_require_aal2 ON erp_mfa_qa AS RESTRICTIVE FOR ALL TO authenticated USING ((SELECT auth.jwt()->>'aal')='aal2') WITH CHECK ((SELECT auth.jwt()->>'aal')='aal2');
GRANT SELECT,INSERT,UPDATE ON erp_mfa_qa TO authenticated;
SELECT set_config('request.jwt.claims','{"role":"authenticated","aal":"aal1"}',true);
SET LOCAL ROLE authenticated;
DO $$ BEGIN
 IF EXISTS(SELECT 1 FROM pg_temp.erp_mfa_qa) THEN RAISE EXCEPTION 'AAL1 pudo leer'; END IF;
 BEGIN INSERT INTO pg_temp.erp_mfa_qa VALUES ('a1'); RAISE EXCEPTION 'AAL1 pudo insertar'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
SELECT set_config('request.jwt.claims','{"role":"authenticated","aal":"aal2"}',true);
DO $$ BEGIN
 IF NOT EXISTS(SELECT 1 FROM pg_temp.erp_mfa_qa WHERE id='qa') THEN RAISE EXCEPTION 'AAL2 no pudo leer'; END IF;
 INSERT INTO pg_temp.erp_mfa_qa VALUES ('a2');
END $$;
SELECT 'OK AAL1 denegado, AAL2 permitido' AS resultado, count(*) AS registros_temporales FROM pg_temp.erp_mfa_qa;
ROLLBACK;
