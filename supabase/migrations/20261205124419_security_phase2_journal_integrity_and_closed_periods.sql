-- Phase 2: journal integrity, least privilege, and closed periods.
-- No business records are inserted, deleted or updated by this migration.
REVOKE TRUNCATE ON ALL TABLES IN SCHEMA public FROM anon, authenticated;
REVOKE DELETE ON public.diario_contable, public.diario_partidas FROM anon, authenticated;

CREATE FUNCTION public.erp_guard_closed_period_journal()
RETURNS trigger LANGUAGE plpgsql SET search_path = '' AS $$
DECLARE old_date date; new_date date; month_key text; periods jsonb;
BEGIN
  PERFORM pg_catalog.pg_advisory_xact_lock(709553811236::bigint);
  IF TG_OP = 'UPDATE' AND (to_jsonb(OLD)-'updated_at'-'actualizado_en') = (to_jsonb(NEW)-'updated_at'-'actualizado_en') THEN RETURN NEW; END IF;
  IF TG_TABLE_NAME = 'diario_contable' THEN
    IF TG_OP <> 'INSERT' THEN old_date := OLD.fecha; END IF;
    IF TG_OP <> 'DELETE' THEN new_date := NEW.fecha; END IF;
  ELSE
    IF TG_OP <> 'INSERT' THEN SELECT fecha INTO old_date FROM public.diario_contable WHERE id=OLD.asiento_id; END IF;
    IF TG_OP <> 'DELETE' THEN SELECT fecha INTO new_date FROM public.diario_contable WHERE id=NEW.asiento_id; END IF;
  END IF;
  SELECT periodos INTO periods FROM public.cierres_contables WHERE id='principal';
  FOREACH month_key IN ARRAY ARRAY[to_char(old_date,'YYYY-MM'),to_char(new_date,'YYYY-MM')] LOOP
    IF month_key IS NOT NULL AND (periods->month_key->>'cerrado')='true' THEN
      RAISE EXCEPTION 'Período contable % cerrado. Reabra el período y confirme la sincronización antes de modificar el diario.',month_key USING ERRCODE='23514';
    END IF;
  END LOOP;
  IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW;
END; $$;

CREATE FUNCTION public.erp_guard_closure_history()
RETURNS trigger LANGUAGE plpgsql SET search_path = '' AS $$
DECLARE item record;
BEGIN
  PERFORM pg_catalog.pg_advisory_xact_lock(709553811236::bigint);
  IF jsonb_typeof(NEW.periodos) IS DISTINCT FROM 'object' THEN RAISE EXCEPTION 'Períodos inválidos' USING ERRCODE='23514'; END IF;
  FOR item IN SELECT key,value FROM jsonb_each(NEW.periodos) LOOP
    IF item.key !~ '^\d{4}-(0[1-9]|1[0-2])$' OR jsonb_typeof(item.value) IS DISTINCT FROM 'object' OR jsonb_typeof(item.value->'cerrado') IS DISTINCT FROM 'boolean' THEN
      RAISE EXCEPTION 'Estado de período inválido' USING ERRCODE='23514';
    END IF;
  END LOOP;
  IF TG_OP='UPDATE' AND EXISTS(SELECT 1 FROM jsonb_object_keys(OLD.periodos) k WHERE NOT (NEW.periodos ? k)) THEN
    RAISE EXCEPTION 'El historial de cierres debe conservarse; utilice reapertura' USING ERRCODE='23514';
  END IF;
  RETURN NEW;
END; $$;

CREATE FUNCTION public.erp_verify_journal_integrity()
RETURNS trigger LANGUAGE plpgsql SET search_path = '' AS $$
DECLARE old_id text; new_id text; jid text; canonical jsonb; n bigint; debits numeric; credits numeric;
BEGIN
  IF TG_TABLE_NAME='diario_contable' THEN
    IF TG_OP<>'INSERT' THEN old_id:=OLD.id; END IF;
    IF TG_OP<>'DELETE' THEN new_id:=NEW.id; END IF;
  ELSE
    IF TG_OP<>'INSERT' THEN old_id:=OLD.asiento_id; END IF;
    IF TG_OP<>'DELETE' THEN new_id:=NEW.asiento_id; END IF;
  END IF;
  FOR jid IN SELECT DISTINCT v FROM unnest(ARRAY[old_id,new_id]) v WHERE v IS NOT NULL LOOP
    SELECT partidas_sync INTO canonical FROM public.diario_contable WHERE id=jid;
    IF NOT FOUND THEN CONTINUE; END IF;
    IF canonical IS NULL OR jsonb_typeof(canonical) IS DISTINCT FROM 'array' THEN
      RAISE EXCEPTION 'Asiento sin partidas canónicas: %',jid USING ERRCODE='23514';
    END IF;
    SELECT count(*),coalesce(sum(monto) FILTER(WHERE tipo='D'),0),coalesce(sum(monto) FILTER(WHERE tipo='C'),0)
      INTO n,debits,credits FROM public.diario_partidas WHERE asiento_id=jid;
    IF n<2 OR debits<=0 OR abs(debits-credits)>0.005 OR n<>jsonb_array_length(canonical) THEN
      RAISE EXCEPTION 'Asiento incompleto o descuadrado: %',jid USING ERRCODE='23514';
    END IF;
    IF EXISTS(
      (SELECT p.tipo,p.cuenta_codigo,p.monto,p.descripcion FROM public.diario_partidas p WHERE p.asiento_id=jid
       EXCEPT ALL SELECT x->>'tipo',x->>'cuenta_codigo',(x->>'monto')::numeric,x->>'descripcion' FROM jsonb_array_elements(canonical) x)
      UNION ALL
      (SELECT x->>'tipo',x->>'cuenta_codigo',(x->>'monto')::numeric,x->>'descripcion' FROM jsonb_array_elements(canonical) x
       EXCEPT ALL SELECT p.tipo,p.cuenta_codigo,p.monto,p.descripcion FROM public.diario_partidas p WHERE p.asiento_id=jid)
    ) THEN RAISE EXCEPTION 'Partidas no coinciden con asiento: %',jid USING ERRCODE='23514'; END IF;
  END LOOP;
  RETURN NULL;
END; $$;

CREATE TRIGGER erp_guard_period_journal BEFORE INSERT OR UPDATE OR DELETE ON public.diario_contable FOR EACH ROW EXECUTE FUNCTION public.erp_guard_closed_period_journal();
CREATE TRIGGER erp_guard_period_lines BEFORE INSERT OR UPDATE OR DELETE ON public.diario_partidas FOR EACH ROW EXECUTE FUNCTION public.erp_guard_closed_period_journal();
CREATE TRIGGER erp_guard_closure BEFORE INSERT OR UPDATE ON public.cierres_contables FOR EACH ROW EXECUTE FUNCTION public.erp_guard_closure_history();
CREATE CONSTRAINT TRIGGER erp_journal_integrity_header AFTER INSERT OR UPDATE ON public.diario_contable DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION public.erp_verify_journal_integrity();
CREATE CONSTRAINT TRIGGER erp_journal_integrity_lines AFTER INSERT OR UPDATE OR DELETE ON public.diario_partidas DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION public.erp_verify_journal_integrity();

REVOKE ALL ON FUNCTION public.erp_guard_closed_period_journal() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.erp_guard_closure_history() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.erp_verify_journal_integrity() FROM PUBLIC, anon, authenticated;
