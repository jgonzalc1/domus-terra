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
COMMIT;
