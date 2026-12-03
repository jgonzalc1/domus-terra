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
   AND (storage.foldername(name))[1]=(SELECT auth.uid()::text)
   AND EXISTS (SELECT 1 FROM public.proyectos p WHERE p.id::text=(storage.foldername(name))[2])
 ))
 WITH CHECK (bucket_id <> 'erp-proyecto-documentos' OR (
   (SELECT auth.jwt()->>'aal')='aal2'
   AND cardinality(storage.foldername(name))=2
   AND (storage.foldername(name))[1]=(SELECT auth.uid()::text)
   AND EXISTS (SELECT 1 FROM public.proyectos p WHERE p.id::text=(storage.foldername(name))[2])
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
COMMIT;
