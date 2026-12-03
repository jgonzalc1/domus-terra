-- Prueba después de la activación manual. No crea registros ni modifica permisos.
BEGIN;
DO $$ BEGIN
 IF (SELECT count(*) FROM pg_policies WHERE schemaname='public' AND policyname='erp_require_aal2'
      AND permissive='RESTRICTIVE' AND cmd='ALL')<>41 THEN
   RAISE EXCEPTION 'AAL2 no impuesto en las 41 tablas'; END IF;
END $$;
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM auth.users LIMIT 1),true);
SELECT set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('request.jwt.claim.sub'),'role','authenticated','aal','aal1')::text,true);
SET LOCAL ROLE authenticated;
DO $$ BEGIN
 IF EXISTS(SELECT 1 FROM public.cuentas_contables) THEN RAISE EXCEPTION 'AAL1 pudo leer cuentas'; END IF;
 IF EXISTS(SELECT 1 FROM public.auditoria_operaciones) THEN RAISE EXCEPTION 'AAL1 pudo leer auditoría'; END IF;
 IF EXISTS(SELECT 1 FROM jsonb_each(public.erp_backup_snapshot(auth.uid())->'tables') WHERE jsonb_array_length(value)>0)
 THEN RAISE EXCEPTION 'AAL1 pudo exportar registros'; END IF;
END $$;
SELECT set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('request.jwt.claim.sub'),'role','authenticated','aal','aal2')::text,true);
DO $$ BEGIN
 IF NOT EXISTS(SELECT 1 FROM public.cuentas_contables) THEN RAISE EXCEPTION 'AAL2 no recupera catálogo'; END IF;
END $$;
SELECT 'OK: AAL1 sin acceso, AAL2 con acceso' AS resultado;
ROLLBACK;
