-- LABORATORIO aislado de RLS. No altera las 41 tablas ni crea usuarios reales.
-- Ejecutar en un proyecto de pruebas Supabase como postgres con auth.uid()/auth.jwt().
-- El script entero debe terminar en ROLLBACK. No convertirlo en migración productiva.
BEGIN;
CREATE SCHEMA erp_tenant_lab;
REVOKE ALL ON SCHEMA erp_tenant_lab FROM PUBLIC, anon, authenticated;
GRANT USAGE ON SCHEMA erp_tenant_lab TO authenticated;
CREATE TABLE erp_tenant_lab.empresas(
 id uuid PRIMARY KEY,
 nombre text NOT NULL,
 activa boolean NOT NULL DEFAULT true
);
CREATE TABLE erp_tenant_lab.membresias(
 empresa_id uuid NOT NULL REFERENCES erp_tenant_lab.empresas(id),
 usuario_id uuid NOT NULL, -- UUID de Auth simulado sólo en este laboratorio
 rol text NOT NULL CHECK(rol IN('admin','operador','lector')),
 activa boolean NOT NULL DEFAULT true,
 PRIMARY KEY(empresa_id,usuario_id)
);
CREATE INDEX ON erp_tenant_lab.membresias(usuario_id,empresa_id) WHERE activa;
CREATE TABLE erp_tenant_lab.proyectos(
 empresa_id uuid NOT NULL REFERENCES erp_tenant_lab.empresas(id),
 id uuid NOT NULL,
 codigo text NOT NULL,
 nombre text NOT NULL,
 PRIMARY KEY(empresa_id,id), UNIQUE(empresa_id,codigo)
);
CREATE TABLE erp_tenant_lab.documentos(
 empresa_id uuid NOT NULL,
 id uuid NOT NULL,
 proyecto_id uuid NOT NULL,
 nombre text NOT NULL,
 PRIMARY KEY(empresa_id,id),
 FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_tenant_lab.proyectos(empresa_id,id)
);
ALTER TABLE erp_tenant_lab.empresas ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_tenant_lab.membresias ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_tenant_lab.proyectos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_tenant_lab.documentos ENABLE ROW LEVEL SECURITY;
-- Función no recursiva, evalúa sólo al actor autenticado, sin SQL dinámico ni privilegios de escritura.
CREATE FUNCTION erp_tenant_lab.rol_actual(e uuid) RETURNS text
LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT m.rol FROM erp_tenant_lab.membresias m
 JOIN erp_tenant_lab.empresas c ON c.id=m.empresa_id
 WHERE m.empresa_id=e AND m.usuario_id=(SELECT auth.uid())
 AND m.activa AND c.activa AND (SELECT auth.jwt()->>'aal')='aal2'
$$;
REVOKE ALL ON FUNCTION erp_tenant_lab.rol_actual(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION erp_tenant_lab.rol_actual(uuid) TO authenticated;
REVOKE ALL ON ALL TABLES IN SCHEMA erp_tenant_lab FROM PUBLIC,anon,authenticated;
GRANT SELECT ON erp_tenant_lab.empresas,erp_tenant_lab.membresias,erp_tenant_lab.proyectos,erp_tenant_lab.documentos TO authenticated;
GRANT INSERT ON erp_tenant_lab.proyectos,erp_tenant_lab.documentos TO authenticated;
GRANT UPDATE(codigo,nombre) ON erp_tenant_lab.proyectos TO authenticated;
GRANT UPDATE(nombre) ON erp_tenant_lab.documentos TO authenticated;
-- No se concede cambio de empresa, id, proyecto ni membresías; tampoco DELETE en el laboratorio.
CREATE POLICY empresa_member ON erp_tenant_lab.empresas FOR SELECT TO authenticated USING(erp_tenant_lab.rol_actual(id) IS NOT NULL);
CREATE POLICY membresia_self ON erp_tenant_lab.membresias FOR SELECT TO authenticated USING(
 (usuario_id=(SELECT auth.uid()) AND erp_tenant_lab.rol_actual(empresa_id) IS NOT NULL)
 OR erp_tenant_lab.rol_actual(empresa_id)='admin'
);
CREATE POLICY proyecto_read ON erp_tenant_lab.proyectos FOR SELECT TO authenticated USING(erp_tenant_lab.rol_actual(empresa_id) IS NOT NULL);
CREATE POLICY proyecto_insert ON erp_tenant_lab.proyectos FOR INSERT TO authenticated WITH CHECK(erp_tenant_lab.rol_actual(empresa_id) IN('admin','operador'));
CREATE POLICY proyecto_update ON erp_tenant_lab.proyectos FOR UPDATE TO authenticated USING(erp_tenant_lab.rol_actual(empresa_id) IN('admin','operador')) WITH CHECK(erp_tenant_lab.rol_actual(empresa_id) IN('admin','operador'));
CREATE POLICY documento_read ON erp_tenant_lab.documentos FOR SELECT TO authenticated USING(erp_tenant_lab.rol_actual(empresa_id) IS NOT NULL);
CREATE POLICY documento_insert ON erp_tenant_lab.documentos FOR INSERT TO authenticated WITH CHECK(erp_tenant_lab.rol_actual(empresa_id) IN('admin','operador'));
CREATE POLICY documento_update ON erp_tenant_lab.documentos FOR UPDATE TO authenticated USING(erp_tenant_lab.rol_actual(empresa_id) IN('admin','operador')) WITH CHECK(erp_tenant_lab.rol_actual(empresa_id) IN('admin','operador'));
INSERT INTO erp_tenant_lab.empresas(id,nombre) VALUES ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','Empresa A QA'),('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','Empresa B QA');
INSERT INTO erp_tenant_lab.membresias VALUES
 ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','11111111-1111-4111-8111-111111111111','admin',true),
 ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','22222222-2222-4222-8222-222222222222','operador',true),
 ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','33333333-3333-4333-8333-333333333333','lector',true),
 ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','44444444-4444-4444-8444-444444444444','admin',true),
 ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','22222222-2222-4222-8222-222222222222','lector',false);
INSERT INTO erp_tenant_lab.proyectos VALUES
 ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa','PROY-001','A QA'),
 ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','bbbbbbbb-2222-4222-8222-bbbbbbbbbbbb','PROY-001','B QA');
INSERT INTO erp_tenant_lab.documentos VALUES
 ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','aaaaaaaa-3333-4333-8333-aaaaaaaaaaaa','aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa','A QA'),
 ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','bbbbbbbb-4444-4444-8444-bbbbbbbbbbbb','bbbbbbbb-2222-4222-8222-bbbbbbbbbbbb','B QA');
-- AAL1, ni siquiera administrador puede leer.
SELECT set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',true);
SELECT set_config('request.jwt.claims','{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated","aal":"aal1"}',true);
SET LOCAL ROLE authenticated;
DO $$ BEGIN
 IF EXISTS(SELECT 1 FROM erp_tenant_lab.proyectos) OR EXISTS(SELECT 1 FROM erp_tenant_lab.empresas) OR EXISTS(SELECT 1 FROM erp_tenant_lab.documentos) THEN RAISE EXCEPTION 'AAL1 lee datos'; END IF;
END $$;
-- Administrador A sólo ve A.
SELECT set_config('request.jwt.claims','{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated","aal":"aal2"}',true);
DO $$ BEGIN
 IF (SELECT count(*) FROM erp_tenant_lab.proyectos)<>1 OR (SELECT count(*) FROM erp_tenant_lab.documentos)<>1 OR (SELECT count(*) FROM erp_tenant_lab.membresias)<>3 THEN RAISE EXCEPTION 'Admin A no está aislado'; END IF;
 BEGIN
  INSERT INTO erp_tenant_lab.documentos VALUES ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','aaaaaaaa-5555-4555-8555-aaaaaaaaaaaa','bbbbbbbb-2222-4222-8222-bbbbbbbbbbbb','FK cruzada');
  RAISE EXCEPTION 'FK cruzada permitida';
 EXCEPTION WHEN foreign_key_violation THEN NULL; END;
 BEGIN
  UPDATE erp_tenant_lab.proyectos SET empresa_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
  RAISE EXCEPTION 'Cambio de empresa permitido';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 BEGIN
  INSERT INTO erp_tenant_lab.membresias VALUES ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','11111111-1111-4111-8111-111111111111','admin',true);
  RAISE EXCEPTION 'Elevación de privilegios permitida';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
-- Operador A: puede editar A, no B; membresía B inactiva.
SELECT set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',true);
SELECT set_config('request.jwt.claims','{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated","aal":"aal2"}',true);
DO $$ DECLARE n int; BEGIN
 IF (SELECT count(*) FROM erp_tenant_lab.proyectos)<>1 THEN RAISE EXCEPTION 'Operador tiene acceso cruzado'; END IF;
 UPDATE erp_tenant_lab.proyectos SET nombre='A editado' WHERE empresa_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'; GET DIAGNOSTICS n=ROW_COUNT; IF n<>1 THEN RAISE EXCEPTION 'No puede editar A'; END IF;
 UPDATE erp_tenant_lab.proyectos SET nombre='B editado' WHERE empresa_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'; GET DIAGNOSTICS n=ROW_COUNT; IF n<>0 THEN RAISE EXCEPTION 'Editó B'; END IF;
 BEGIN
  INSERT INTO erp_tenant_lab.proyectos VALUES ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','aaaaaaaa-6666-4666-8666-aaaaaaaaaaaa','NO','Cruce');
  RAISE EXCEPTION 'Inserción cruzada permitida';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
-- Lector: consulta A, no modifica.
SELECT set_config('request.jwt.claim.sub','33333333-3333-4333-8333-333333333333',true);
SELECT set_config('request.jwt.claims','{"sub":"33333333-3333-4333-8333-333333333333","role":"authenticated","aal":"aal2"}',true);
DO $$ DECLARE n int; BEGIN
 IF (SELECT count(*) FROM erp_tenant_lab.proyectos)<>1 THEN RAISE EXCEPTION 'Lector no aislado'; END IF;
 UPDATE erp_tenant_lab.proyectos SET nombre='NO'; GET DIAGNOSTICS n=ROW_COUNT; IF n<>0 THEN RAISE EXCEPTION 'Lector pudo editar'; END IF;
 BEGIN
  INSERT INTO erp_tenant_lab.proyectos VALUES ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','aaaaaaaa-7777-4777-8777-aaaaaaaaaaaa','NO','Lector');
  RAISE EXCEPTION 'Lector pudo insertar';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
-- Administrador B no ve A.
SELECT set_config('request.jwt.claim.sub','44444444-4444-4444-8444-444444444444',true);
SELECT set_config('request.jwt.claims','{"sub":"44444444-4444-4444-8444-444444444444","role":"authenticated","aal":"aal2"}',true);
DO $$ BEGIN
 IF (SELECT count(*) FROM erp_tenant_lab.proyectos)<>1 OR EXISTS(SELECT 1 FROM erp_tenant_lab.proyectos WHERE empresa_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa') THEN RAISE EXCEPTION 'Admin B no aislado'; END IF;
END $$;
-- Usuario no miembro con MFA: ningún registro.
SELECT set_config('request.jwt.claim.sub','55555555-5555-4555-8555-555555555555',true);
SELECT set_config('request.jwt.claims','{"sub":"55555555-5555-4555-8555-555555555555","role":"authenticated","aal":"aal2"}',true);
DO $$ BEGIN
 IF EXISTS(SELECT 1 FROM erp_tenant_lab.empresas) OR EXISTS(SELECT 1 FROM erp_tenant_lab.proyectos) OR EXISTS(SELECT 1 FROM erp_tenant_lab.membresias) THEN RAISE EXCEPTION 'Usuario sin membresía autorizado'; END IF;
END $$;
RESET ROLE;
SELECT 'OK: RLS, MFA, empresas, roles y claves compuestas del laboratorio; rollback' AS resultado;
ROLLBACK;
