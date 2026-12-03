BEGIN;
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM auth.users LIMIT 1),true);
SET LOCAL ROLE authenticated;
DO $$ DECLARE j jsonb; BEGIN
 j:=public.erp_backup_snapshot(auth.uid());
 IF (SELECT count(*) FROM jsonb_object_keys(j->'tables'))<>41 THEN RAISE EXCEPTION 'Tablas faltantes'; END IF;
 IF NOT (j->'tables' ? 'auditoria_operaciones') THEN RAISE EXCEPTION 'Falta auditoría'; END IF;
END $$;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
DO $$ DECLARE j jsonb; BEGIN
 j:=public.erp_backup_snapshot(auth.uid())->'tables';
 IF EXISTS(SELECT 1 FROM jsonb_each(j) WHERE jsonb_array_length(value)>0) THEN RAISE EXCEPTION 'Usuario ajeno puede ver registros'; END IF;
END $$;
RESET ROLE;
ROLLBACK;
SELECT NOT has_function_privilege('anon','public.erp_backup_snapshot(uuid)','execute') AS anon_denegado, has_function_privilege('authenticated','public.erp_backup_snapshot(uuid)','execute') AS auth_permitido;
