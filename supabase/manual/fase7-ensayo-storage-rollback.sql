-- ENSAYO TRANSACCIONAL: no aplicar como migración ni retirar ROLLBACK.
-- Replica las políticas de Storage en tablas independientes sin manipular storage.objects.
-- Usar únicamente en proyecto de pruebas o ensayo supervisado; no contiene registros reales.
-- Borrador para revisar y ensayar en un proyecto aislado ANTES de aplicarlo.
-- No ejecutar sobre producción hasta disponer de respaldo externo de DB
-- y un procedimiento de copia/restauración de los objetos mediante Storage API.
-- Modelo actual: propietario individual; NO multiempresa.
BEGIN;
DO $$
BEGIN
 IF NOT EXISTS (SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
   WHERE n.nspname='storage' AND c.relname='objects' AND c.relrowsecurity) THEN
   RAISE EXCEPTION 'Storage objects sin RLS';
 END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='storage' AND c.relname='buckets' AND c.relrowsecurity) THEN
   RAISE EXCEPTION 'Storage buckets sin RLS';
 END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public'
   AND tablename='proyectos' AND policyname='erp_require_aal2' AND permissive='RESTRICTIVE') THEN
   RAISE EXCEPTION 'Requiere MFA de proyectos';
 END IF;
 IF EXISTS (SELECT 1 FROM storage.buckets WHERE id='erp-proyecto-documentos') THEN
   RAISE EXCEPTION 'El bucket ya existe; revisar manualmente y no sobrescribir';
 END IF;
 IF EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='storage' AND tablename='objects'
   AND policyname LIKE 'erp_proyecto_docs_%') THEN
   RAISE EXCEPTION 'Ya existen políticas ERP Storage';
 END IF;
END $$;
INSERT INTO storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
VALUES ('erp-proyecto-documentos','erp-proyecto-documentos',false,6291456,
 ARRAY['application/pdf','image/jpeg','image/png','image/webp',
 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet']);
-- La restricción se aplica aunque exista una política permisiva más amplia.
-- Anónimo nunca obtiene acceso; las otras carpetas/buckets no se alteran.
CREATE POLICY erp_proyecto_docs_anon ON storage.objects AS RESTRICTIVE
 FOR ALL TO anon USING (bucket_id <> 'erp-proyecto-documentos')
 WITH CHECK (bucket_id <> 'erp-proyecto-documentos');
CREATE POLICY erp_proyecto_docs_scope ON storage.objects AS RESTRICTIVE
 FOR ALL TO authenticated
 USING (bucket_id <> 'erp-proyecto-documentos' OR (
   (SELECT auth.jwt()->>'aal')='aal2'
   AND cardinality(storage.foldername(name))=2
   AND storage.filename(storage.objects.name) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}--[A-Za-z0-9_.-]{1,120}$' 
   AND (storage.foldername(name))[1]=(SELECT auth.uid()::text)
   AND EXISTS (SELECT 1 FROM public.proyectos p WHERE p.id::text=(storage.foldername(storage.objects.name))[2])
 ))
 WITH CHECK (bucket_id <> 'erp-proyecto-documentos' OR (
   (SELECT auth.jwt()->>'aal')='aal2'
   AND cardinality(storage.foldername(name))=2
   AND storage.filename(storage.objects.name) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}--[A-Za-z0-9_.-]{1,120}$' 
   AND (storage.foldername(name))[1]=(SELECT auth.uid()::text)
   AND EXISTS (SELECT 1 FROM public.proyectos p WHERE p.id::text=(storage.foldername(storage.objects.name))[2])
 ));
CREATE POLICY erp_proyecto_docs_select ON storage.objects FOR SELECT TO authenticated
 USING (bucket_id='erp-proyecto-documentos');
CREATE POLICY erp_proyecto_docs_insert ON storage.objects FOR INSERT TO authenticated
 WITH CHECK (bucket_id='erp-proyecto-documentos');
-- Primer despliegue sólo adjuntar/leer. No borrar/renombrar/sobrescribir.
CREATE POLICY erp_proyecto_docs_no_update ON storage.objects AS RESTRICTIVE
 FOR UPDATE TO authenticated USING (bucket_id <> 'erp-proyecto-documentos')
 WITH CHECK (bucket_id <> 'erp-proyecto-documentos');
CREATE POLICY erp_proyecto_docs_no_delete ON storage.objects AS RESTRICTIVE
 FOR DELETE TO authenticated USING (bucket_id <> 'erp-proyecto-documentos');
-- El cliente no puede alterar la privacidad ni borrar el bucket.
CREATE POLICY erp_proyecto_docs_bucket_no_update ON storage.buckets AS RESTRICTIVE
 FOR UPDATE TO anon, authenticated USING (id <> 'erp-proyecto-documentos')
 WITH CHECK (id <> 'erp-proyecto-documentos');
CREATE POLICY erp_proyecto_docs_bucket_no_delete ON storage.buckets AS RESTRICTIVE
 FOR DELETE TO anon, authenticated USING (id <> 'erp-proyecto-documentos');
-- Primera etapa: proyectos conservados/archivados; no permitir huérfanos por borrado remoto.
CREATE POLICY erp_proyecto_docs_project_no_delete ON public.proyectos AS RESTRICTIVE
 FOR DELETE TO authenticated USING (false);
CREATE FUNCTION public.erp_project_id_immutable_docs() RETURNS trigger
 LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
BEGIN
 IF NEW.id IS DISTINCT FROM OLD.id THEN
   RAISE EXCEPTION 'No se puede cambiar el identificador de proyecto con Storage habilitado';
 END IF;
 RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION public.erp_project_id_immutable_docs() FROM PUBLIC, anon, authenticated;
CREATE TRIGGER erp_project_id_immutable_docs BEFORE UPDATE OF id ON public.proyectos
 FOR EACH ROW EXECUTE FUNCTION public.erp_project_id_immutable_docs();

CREATE SCHEMA erp_storage_lab;
CREATE TABLE erp_storage_lab.proyectos(id text primary key);
CREATE TABLE erp_storage_lab.objects(bucket_id text not null,name text not null);
ALTER TABLE erp_storage_lab.proyectos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_storage_lab.objects ENABLE ROW LEVEL SECURITY;
GRANT USAGE ON SCHEMA erp_storage_lab TO authenticated, anon;
GRANT SELECT ON erp_storage_lab.proyectos TO authenticated, anon;
GRANT SELECT,INSERT,UPDATE,DELETE ON erp_storage_lab.objects TO authenticated,anon;
INSERT INTO erp_storage_lab.proyectos VALUES ('proy_qa');
SELECT set_config('erp.lab.owner',(SELECT id::text FROM auth.users LIMIT 1),true);
CREATE POLICY lab_project_owner ON erp_storage_lab.proyectos FOR SELECT TO authenticated USING (auth.uid()::text=current_setting('erp.lab.owner') AND auth.jwt()->>'aal'='aal2');
CREATE POLICY erp_proyecto_docs_anon ON erp_storage_lab.objects AS RESTRICTIVE
 FOR ALL TO anon USING (bucket_id <> 'erp-proyecto-documentos')
 WITH CHECK (bucket_id <> 'erp-proyecto-documentos');
CREATE POLICY erp_proyecto_docs_scope ON erp_storage_lab.objects AS RESTRICTIVE
 FOR ALL TO authenticated
 USING (bucket_id <> 'erp-proyecto-documentos' OR (
   (SELECT auth.jwt()->>'aal')='aal2'
   AND cardinality(storage.foldername(name))=2
   AND storage.filename(erp_storage_lab.objects.name) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}--[A-Za-z0-9_.-]{1,120}$' 
   AND (storage.foldername(name))[1]=(SELECT auth.uid()::text)
   AND EXISTS (SELECT 1 FROM erp_storage_lab.proyectos p WHERE p.id::text=(storage.foldername(erp_storage_lab.objects.name))[2])
 ))
 WITH CHECK (bucket_id <> 'erp-proyecto-documentos' OR (
   (SELECT auth.jwt()->>'aal')='aal2'
   AND cardinality(storage.foldername(name))=2
   AND storage.filename(erp_storage_lab.objects.name) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}--[A-Za-z0-9_.-]{1,120}$' 
   AND (storage.foldername(name))[1]=(SELECT auth.uid()::text)
   AND EXISTS (SELECT 1 FROM erp_storage_lab.proyectos p WHERE p.id::text=(storage.foldername(erp_storage_lab.objects.name))[2])
 ));
CREATE POLICY erp_proyecto_docs_select ON erp_storage_lab.objects FOR SELECT TO authenticated
 USING (bucket_id='erp-proyecto-documentos');
CREATE POLICY erp_proyecto_docs_insert ON erp_storage_lab.objects FOR INSERT TO authenticated
 WITH CHECK (bucket_id='erp-proyecto-documentos');
-- Primer despliegue sólo adjuntar/leer. No borrar/renombrar/sobrescribir.
CREATE POLICY erp_proyecto_docs_no_update ON erp_storage_lab.objects AS RESTRICTIVE
 FOR UPDATE TO authenticated USING (bucket_id <> 'erp-proyecto-documentos')
 WITH CHECK (bucket_id <> 'erp-proyecto-documentos');
CREATE POLICY erp_proyecto_docs_no_delete ON erp_storage_lab.objects AS RESTRICTIVE
 FOR DELETE TO authenticated USING (bucket_id <> 'erp-proyecto-documentos');

CREATE POLICY lab_permisiva ON erp_storage_lab.objects FOR ALL TO authenticated,anon USING(true) WITH CHECK(true);
INSERT INTO erp_storage_lab.objects VALUES
('erp-proyecto-documentos',current_setting('erp.lab.owner')||'/proy_qa/11111111-1111-4111-8111-111111111111--QA.pdf'),
('erp-proyecto-documentos',current_setting('erp.lab.owner')||'/proy_qa/invalido.pdf'),
('erp-proyecto-documentos',current_setting('erp.lab.owner')||'/inexistente/11111111-1111-4111-8111-111111111111--QA.pdf'),
('erp-proyecto-documentos','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/proy_qa/11111111-1111-4111-8111-111111111111--QA.pdf'),
('otro-bucket','otro.pdf');
DO $$ BEGIN
 IF NOT EXISTS(SELECT 1 FROM storage.buckets WHERE id='erp-proyecto-documentos' AND NOT public AND file_size_limit=6291456 AND cardinality(allowed_mime_types)=6) THEN RAISE EXCEPTION 'bucket incorrecto'; END IF;
 IF (SELECT count(*) FROM pg_policies WHERE schemaname IN ('public','storage') AND policyname LIKE 'erp_proyecto_docs_%')<>9 THEN RAISE EXCEPTION 'políticas incorrectas'; END IF;
END $$;
SET LOCAL ROLE authenticated;
DO $$ DECLARE n integer; own text:=current_setting('erp.lab.owner'); BEGIN
 PERFORM set_config('request.jwt.claim.sub',own,true);
 PERFORM set_config('request.jwt.claims',json_build_object('sub',own,'aal','aal2','role','authenticated')::text,true);
 IF (SELECT count(*) FROM erp_storage_lab.objects WHERE bucket_id='erp-proyecto-documentos')<>1 THEN RAISE EXCEPTION 'lectura dueño incorrecta'; END IF;
 IF (SELECT count(*) FROM erp_storage_lab.objects WHERE bucket_id='otro-bucket')<>1 THEN RAISE EXCEPTION 'otro bucket afectado'; END IF;
 INSERT INTO erp_storage_lab.objects VALUES ('erp-proyecto-documentos',own||'/proy_qa/22222222-2222-4222-8222-222222222222--QA.pdf');
 BEGIN INSERT INTO erp_storage_lab.objects VALUES ('erp-proyecto-documentos',own||'/inexistente/22222222-2222-4222-8222-222222222222--QA.pdf'); RAISE EXCEPTION 'inserción proyecto inexistente permitida'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 BEGIN INSERT INTO erp_storage_lab.objects VALUES ('erp-proyecto-documentos','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/proy_qa/22222222-2222-4222-8222-222222222222--QA.pdf'); RAISE EXCEPTION 'inserción cruzada permitida'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 UPDATE erp_storage_lab.objects SET name='cambio' WHERE bucket_id='erp-proyecto-documentos'; GET DIAGNOSTICS n=ROW_COUNT; IF n<>0 THEN RAISE EXCEPTION 'update permitido'; END IF;
 DELETE FROM erp_storage_lab.objects WHERE bucket_id='erp-proyecto-documentos'; GET DIAGNOSTICS n=ROW_COUNT; IF n<>0 THEN RAISE EXCEPTION 'delete permitido'; END IF;
 PERFORM set_config('request.jwt.claims',json_build_object('sub',own,'aal','aal1','role','authenticated')::text,true);
 IF EXISTS(SELECT 1 FROM erp_storage_lab.objects WHERE bucket_id='erp-proyecto-documentos') THEN RAISE EXCEPTION 'AAL1 leyó'; END IF;
 BEGIN INSERT INTO erp_storage_lab.objects VALUES ('erp-proyecto-documentos',own||'/proy_qa/33333333-3333-4333-8333-333333333333--QA.pdf'); RAISE EXCEPTION 'AAL1 escribió'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 PERFORM set_config('request.jwt.claim.sub','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',true);
 PERFORM set_config('request.jwt.claims','{"sub":"aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa","aal":"aal2","role":"authenticated"}',true);
 IF EXISTS(SELECT 1 FROM erp_storage_lab.objects WHERE bucket_id='erp-proyecto-documentos') THEN RAISE EXCEPTION 'tercero leyó'; END IF;
 BEGIN INSERT INTO erp_storage_lab.objects VALUES ('erp-proyecto-documentos','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/proy_qa/33333333-3333-4333-8333-333333333333--QA.pdf'); RAISE EXCEPTION 'tercero escribió'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET ROLE;
SET LOCAL ROLE anon;
DO $$ BEGIN 
 PERFORM set_config('request.jwt.claim.sub','',true);
 PERFORM set_config('request.jwt.claims','{"role":"anon"}',true);
 IF EXISTS(SELECT 1 FROM erp_storage_lab.objects WHERE bucket_id='erp-proyecto-documentos') THEN RAISE EXCEPTION 'anon leyó'; END IF;
 BEGIN INSERT INTO erp_storage_lab.objects VALUES ('erp-proyecto-documentos','anon'); RAISE EXCEPTION 'anon escribió'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET ROLE;
ROLLBACK;
SELECT NOT EXISTS(SELECT 1 FROM storage.buckets WHERE id='erp-proyecto-documentos') AS bucket_no_persistido, NOT EXISTS(SELECT 1 FROM pg_namespace WHERE nspname='erp_storage_lab') AS laboratorio_revertido, (SELECT count(*) FROM storage.objects) AS archivos_reales;
