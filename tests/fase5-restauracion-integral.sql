-- Simulacro de recuperación lógica: tablas TEMPORALES aisladas de public.
-- Ejecutar como administrador en SQL Editor. Nunca escribe en tablas originales.
-- No es una restauración de Auth, Storage, ni un proyecto independiente.
BEGIN;
CREATE TEMP TABLE erp_restore_payload (payload jsonb NOT NULL) ON COMMIT DROP;
GRANT INSERT ON erp_restore_payload TO authenticated;
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM auth.users
  WHERE lower(email)='info@domusterragt.com'),true);
SET LOCAL ROLE authenticated;
INSERT INTO erp_restore_payload SELECT public.erp_backup_snapshot(auth.uid());
RESET ROLE;
CREATE TEMP TABLE erp_restore_report (
  tabla text PRIMARY KEY, origen bigint, recuperado bigint, coincidencia boolean
) ON COMMIT DROP;
CREATE TEMP TABLE erp_restore_fk_report (internas integer, externas integer) ON COMMIT DROP;
DO $$
DECLARE snap jsonb; t text; rows jsonb; actual jsonb; cols text;
        fk record; child_cols text; parent_cols text; internal_count int:=0; external_count int:=0;
        source_count int;
BEGIN
 SELECT payload->'tables' INTO STRICT snap FROM pg_temp.erp_restore_payload;
 SELECT count(*) INTO source_count FROM information_schema.tables WHERE table_schema='public' AND table_type='BASE TABLE';
 IF (SELECT count(*) FROM jsonb_object_keys(snap))<>source_count THEN RAISE EXCEPTION 'El respaldo no contiene todas las tablas públicas'; END IF;
 FOR t,rows IN SELECT key,value FROM jsonb_each(snap) ORDER BY key LOOP
   IF jsonb_typeof(rows)<>'array' THEN RAISE EXCEPTION 'Formato inválido: %',t; END IF;
   -- Se copian tipos, NOT NULL, CHECK, PK, UNIQUE, índices y columnas generadas.
   EXECUTE format('CREATE TEMP TABLE %I (LIKE public.%I INCLUDING ALL) ON COMMIT DROP',t,t);
   SELECT string_agg(format('%I',attname),',' ORDER BY attnum) INTO cols
   FROM pg_attribute WHERE attrelid=to_regclass(format('public.%I',t))
       AND attnum>0 AND NOT attisdropped AND attgenerated='';
   -- Todas las columnas no generadas se recuperan explícitamente; no se usan secuencias de producción.
   EXECUTE format('INSERT INTO pg_temp.%I (%s) OVERRIDING SYSTEM VALUE SELECT %s FROM jsonb_populate_recordset(NULL::public.%I,$1)',t,cols,cols,t) USING rows;
   EXECUTE format('SELECT coalesce(jsonb_agg(to_jsonb(r) ORDER BY id),''[]''::jsonb) FROM pg_temp.%I r',t) INTO actual;
   INSERT INTO pg_temp.erp_restore_report VALUES(t,jsonb_array_length(rows),jsonb_array_length(actual),actual=rows);
   IF actual IS DISTINCT FROM rows THEN RAISE EXCEPTION 'Restauración no idéntica: %',t; END IF;
 END LOOP;
 -- LIKE no copia FK. Se restablecen todas las FK entre tablas públicas clonadas.
 FOR fk IN SELECT c.conname,c.conrelid,c.confrelid,c.conkey,c.confkey,c.confmatchtype, 
                   n.nspname AS parent_schema,cl.relname AS child_table,pl.relname AS parent_table
             FROM pg_constraint c JOIN pg_class cl ON cl.oid=c.conrelid
               JOIN pg_namespace cn ON cn.oid=cl.relnamespace
               JOIN pg_class pl ON pl.oid=c.confrelid JOIN pg_namespace n ON n.oid=pl.relnamespace
             WHERE c.contype='f' AND cn.nspname='public'
             ORDER BY cl.relname,c.conname LOOP
   IF fk.parent_schema<>'public' THEN external_count:=external_count+1; CONTINUE; END IF;
   SELECT string_agg(format('%I',a.attname),',' ORDER BY u.ord) INTO child_cols
     FROM unnest(fk.conkey) WITH ORDINALITY u(num,ord) JOIN pg_attribute a ON a.attrelid=fk.conrelid AND a.attnum=u.num;
   SELECT string_agg(format('%I',a.attname),',' ORDER BY u.ord) INTO parent_cols
     FROM unnest(fk.confkey) WITH ORDINALITY u(num,ord) JOIN pg_attribute a ON a.attrelid=fk.confrelid AND a.attnum=u.num;
   EXECUTE format('ALTER TABLE pg_temp.%I ADD CONSTRAINT %I FOREIGN KEY (%s) REFERENCES pg_temp.%I (%s)%s',
     fk.child_table,fk.conname,child_cols,fk.parent_table,parent_cols,CASE WHEN fk.confmatchtype='f' THEN ' MATCH FULL' ELSE '' END);
   internal_count:=internal_count+1;
 END LOOP;
 INSERT INTO pg_temp.erp_restore_fk_report VALUES(internal_count,external_count);
END $$;
SELECT count(*) AS tablas_restauradas,sum(origen) AS registros_origen,sum(recuperado) AS registros_recuperados,
       count(*) FILTER (WHERE NOT coincidencia) AS tablas_distintas,
       (SELECT internas FROM pg_temp.erp_restore_fk_report) AS fk_validadas,
       (SELECT externas FROM pg_temp.erp_restore_fk_report) AS fk_fuera_de_alcance
FROM pg_temp.erp_restore_report;
ROLLBACK;
