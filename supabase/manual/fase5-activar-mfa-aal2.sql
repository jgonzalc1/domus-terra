-- MANUAL. Sólo después de que el propietario registre y verifique su TOTP
-- y pruebe un inicio de sesión nuevo. No ejecutar antes.
-- Supabase SQL Editor como administrador. No modifica datos ni elimina RLS.
BEGIN;
DO $$
DECLARE t record; users_count int; verified_count int; tables_count int;
BEGIN
 SELECT count(*) INTO users_count FROM auth.users;
 SELECT count(DISTINCT u.id) INTO verified_count FROM auth.users u
 JOIN auth.mfa_factors f ON f.user_id=u.id AND f.status='verified' AND f.factor_type='totp';
 IF users_count<>1 OR verified_count<>users_count THEN
   RAISE EXCEPTION 'MFA no activado: el propietario debe tener TOTP verificado; este script es para el modelo de usuario único';
 END IF;
 SELECT count(*) INTO tables_count FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
 WHERE n.nspname='public' AND c.relkind='r';
 IF tables_count<>41 THEN RAISE EXCEPTION 'Revisar nuevo esquema antes de habilitar AAL2'; END IF;
 IF EXISTS(SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
   WHERE n.nspname='public' AND c.relkind='r' AND NOT c.relrowsecurity)
 THEN RAISE EXCEPTION 'RLS no está habilitado en todas las tablas'; END IF;
 IF EXISTS(SELECT 1 FROM pg_policies WHERE schemaname='public' AND policyname='erp_require_aal2')
 THEN RAISE EXCEPTION 'Ya existen políticas MFA; revisar su estado sin sobrescribirlas'; END IF;
 FOR t IN SELECT c.relname FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
           WHERE n.nspname='public' AND c.relkind='r' ORDER BY c.relname LOOP
   EXECUTE format('CREATE POLICY erp_require_aal2 ON public.%I AS RESTRICTIVE FOR ALL TO authenticated
                   USING ((SELECT auth.jwt()->>''aal'') = ''aal2'')
                   WITH CHECK ((SELECT auth.jwt()->>''aal'') = ''aal2'')',t.relname);
 END LOOP;
 IF (SELECT count(*) FROM pg_policies WHERE schemaname='public' AND policyname='erp_require_aal2'
                              AND permissive='RESTRICTIVE' AND cmd='ALL')<>tables_count
 THEN RAISE EXCEPTION 'No quedaron protegidas todas las tablas'; END IF;
END $$;
COMMIT;
SELECT count(*) AS tablas_con_mfa_obligatorio FROM pg_policies
 WHERE schemaname='public' AND policyname='erp_require_aal2' AND permissive='RESTRICTIVE';
