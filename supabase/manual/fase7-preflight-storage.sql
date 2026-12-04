-- Diagnóstico de solo lectura. No crea buckets, usuarios, registros ni políticas.
-- Ejecutar como administrador del proyecto, antes de los ensayos aislados.
BEGIN READ ONLY;
SELECT
 current_setting('server_version') AS postgres_version,
 (SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
  WHERE n.nspname='public' AND c.relkind='r') AS tablas_publicas,
 (SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
  WHERE n.nspname='public' AND c.relkind='r' AND c.relrowsecurity) AS tablas_rls,
 (SELECT count(*) FROM pg_policies WHERE schemaname='public' AND policyname='erp_require_aal2'
  AND permissive='RESTRICTIVE' AND cmd='ALL') AS tablas_aal2,
 (SELECT count(*) FROM auth.users) AS usuarios,
 (SELECT count(DISTINCT u.id) FROM auth.users u JOIN auth.mfa_factors f ON f.user_id=u.id
  WHERE f.factor_type='totp' AND f.status='verified') AS usuarios_totp_verificado,
 (SELECT count(*) FROM storage.buckets WHERE id='erp-proyecto-documentos') AS bucket_erp_existente,
 (SELECT count(*) FROM storage.objects WHERE bucket_id='erp-proyecto-documentos') AS archivos_erp,
 to_regprocedure('storage.foldername(text)') IS NOT NULL AS helper_foldername,
 to_regprocedure('storage.filename(text)') IS NOT NULL AS helper_filename;
-- Verificar los nombres y expresiones de las políticas, sin recuperar datos de usuarios.
SELECT schemaname,tablename,policyname,permissive,roles,cmd,qual,with_check
FROM pg_policies
WHERE (schemaname='public' AND tablename='proyectos')
   OR (schemaname='storage' AND tablename IN ('objects','buckets'))
ORDER BY schemaname,tablename,policyname;
SELECT n.nspname AS esquema,c.relname AS tabla,c.relrowsecurity AS rls,
 has_table_privilege('authenticated',c.oid,'SELECT') AS auth_select,
 has_table_privilege('authenticated',c.oid,'INSERT') AS auth_insert,
 has_table_privilege('authenticated',c.oid,'UPDATE') AS auth_update,
 has_table_privilege('authenticated',c.oid,'DELETE') AS auth_delete
FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE (n.nspname='storage' AND c.relname IN('objects','buckets'))
 OR (n.nspname='public' AND c.relname='proyectos')
ORDER BY n.nspname,c.relname;
-- Revisar identificadores de proyectos sin exponerlos; el frontend acepta ASCII seguro, longitud 1..100.
SELECT count(*) AS proyectos,
 count(*) FILTER(WHERE id::text !~ '^[A-Za-z0-9_-]{1,100}$') AS ids_fuera_del_contrato
FROM public.proyectos;
ROLLBACK;
