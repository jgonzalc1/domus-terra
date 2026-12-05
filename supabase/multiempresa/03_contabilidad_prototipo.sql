-- Desarrollo solamente. Ejecutar después de 01_estructura_prototipo.sql.
-- Mantiene reglas existentes, limita todas las búsquedas a empresa_id y no activa acceso API.
ALTER TABLE erp_multi.diario_partidas ADD CONSTRAINT cuenta_contable_misma_empresa FOREIGN KEY(empresa_id,cuenta_codigo) REFERENCES erp_multi.cuentas_contables(empresa_id,codigo);
CREATE INDEX ON erp_multi.diario_partidas(empresa_id,cuenta_codigo);

CREATE OR REPLACE FUNCTION erp_multi.dt_normalizar_diario_fase2()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE p jsonb; i int:=0; d numeric:=0; h numeric:=0; n int;
BEGIN
 IF NEW.partidas_sync IS NULL THEN RETURN NEW; END IF;
 IF jsonb_typeof(NEW.partidas_sync)<>'array' OR jsonb_array_length(NEW.partidas_sync)<2 THEN RAISE EXCEPTION 'Partidas incompletas: %',NEW.id; END IF;
 SELECT count(*) INTO n FROM erp_multi.diario_partidas WHERE empresa_id=NEW.empresa_id AND asiento_id=NEW.id;
 IF n>0 AND n<>jsonb_array_length(NEW.partidas_sync) THEN RAISE EXCEPTION 'Conflicto de partidas de %; conciliación requerida',NEW.id; END IF;
 FOR p IN SELECT value FROM jsonb_array_elements(NEW.partidas_sync) LOOP
  i:=i+1;
  IF p->>'tipo' NOT IN ('D','C') OR coalesce((p->>'monto')::numeric,0)<=0 OR NOT EXISTS (SELECT 1 FROM erp_multi.cuentas_contables WHERE empresa_id=NEW.empresa_id AND codigo=p->>'cuenta_codigo') THEN RAISE EXCEPTION 'Partida o cuenta inválida: %',NEW.id; END IF;
  IF p->>'tipo'='D' THEN d:=d+(p->>'monto')::numeric; ELSE h:=h+(p->>'monto')::numeric; END IF;
  INSERT INTO erp_multi.diario_partidas(empresa_id,id,asiento_id,tipo,cuenta_codigo,descripcion,monto) VALUES (NEW.empresa_id,NEW.id||':P'||i,NEW.id,p->>'tipo',p->>'cuenta_codigo',p->>'descripcion',(p->>'monto')::numeric)
  ON CONFLICT(empresa_id,id) DO UPDATE SET tipo=EXCLUDED.tipo,cuenta_codigo=EXCLUDED.cuenta_codigo,descripcion=EXCLUDED.descripcion,monto=EXCLUDED.monto WHERE erp_multi.diario_partidas.empresa_id=NEW.empresa_id AND erp_multi.diario_partidas.asiento_id=NEW.id;
 END LOOP;
 IF abs(d-h)>0.005 OR d<=0 OR (SELECT count(*) FROM erp_multi.diario_partidas WHERE empresa_id=NEW.empresa_id AND asiento_id=NEW.id)<>i THEN RAISE EXCEPTION 'Asiento descuadrado o duplicado: %',NEW.id; END IF;
 RETURN NEW;
END $function$;

CREATE OR REPLACE FUNCTION erp_multi.dt_normalizar_planilla_fase2()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare p jsonb; n int; i int:=0;
begin
 if new.lineas_sync is null then return new; end if;
 if jsonb_typeof(new.lineas_sync)<>'array' or jsonb_array_length(new.lineas_sync)<1 then raise exception 'Planilla sin detalle: %',new.id; end if;
 select count(*) into n from erp_multi.planilla_empleados where empresa_id=new.empresa_id and planilla_id=new.id;
 if n>0 and n<>jsonb_array_length(new.lineas_sync) then raise exception 'Conflicto de empleados en planilla %',new.id; end if;
 for p in select value from jsonb_array_elements(new.lineas_sync) loop
  i:=i+1;
  if not exists(select 1 from erp_multi.empleados where empresa_id=new.empresa_id and id=p->>'empleado_id') then raise exception 'Empleado inexistente en planilla %',new.id; end if;
  insert into erp_multi.planilla_empleados(empresa_id,id,planilla_id,empleado_id,salario_base,bonificacion,otros_ingresos,salario_bruto,igss_laboral,isr,otros_descuentos,salario_neto,igss_patronal,irtra,intecap)
  values(new.empresa_id,new.id||':'||(p->>'empleado_id'),new.id,p->>'empleado_id',(p->>'salario_base')::numeric,(p->>'bonificacion')::numeric,(p->>'otros_ingresos')::numeric,(p->>'salario_bruto')::numeric,(p->>'igss_laboral')::numeric,(p->>'isr')::numeric,(p->>'otros_descuentos')::numeric,(p->>'salario_neto')::numeric,(p->>'igss_patronal')::numeric,coalesce((p->>'irtra')::numeric,0),coalesce((p->>'intecap')::numeric,0))
  on conflict(empresa_id,id) do update set salario_base=excluded.salario_base,bonificacion=excluded.bonificacion,otros_ingresos=excluded.otros_ingresos,salario_bruto=excluded.salario_bruto,igss_laboral=excluded.igss_laboral,isr=excluded.isr,otros_descuentos=excluded.otros_descuentos,salario_neto=excluded.salario_neto,igss_patronal=excluded.igss_patronal,irtra=excluded.irtra,intecap=excluded.intecap
  where erp_multi.planilla_empleados.empresa_id=new.empresa_id and erp_multi.planilla_empleados.planilla_id=new.id and erp_multi.planilla_empleados.empleado_id=excluded.empleado_id;
 end loop;
 if (select count(*) from erp_multi.planilla_empleados where empresa_id=new.empresa_id and planilla_id=new.id)<>i then raise exception 'Detalle duplicado o incompatible en planilla %',new.id; end if;
 if abs((select sum(irtra) from erp_multi.planilla_empleados where empresa_id=new.empresa_id and planilla_id=new.id)-new.total_irtra)>0.005 or abs((select sum(intecap) from erp_multi.planilla_empleados where empresa_id=new.empresa_id and planilla_id=new.id)-new.total_intecap)>0.005 then raise exception 'Aportes patronales descuadrados en planilla %',new.id; end if;
 return new;
end $function$;

CREATE OR REPLACE FUNCTION erp_multi.erp_guard_closed_period_journal()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE old_date date; new_date date; month_key text; periods jsonb; empresa uuid;
BEGIN
  empresa:=CASE WHEN TG_OP='DELETE' THEN OLD.empresa_id ELSE NEW.empresa_id END;
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('domus-multi-conta:'||empresa::text,0));
  IF TG_OP = 'UPDATE' AND (to_jsonb(OLD)-'updated_at'-'actualizado_en') = (to_jsonb(NEW)-'updated_at'-'actualizado_en') THEN RETURN NEW; END IF;
  IF TG_TABLE_NAME = 'diario_contable' THEN
    IF TG_OP <> 'INSERT' THEN old_date := OLD.fecha; END IF;
    IF TG_OP <> 'DELETE' THEN new_date := NEW.fecha; END IF;
  ELSE
    IF TG_OP <> 'INSERT' THEN SELECT fecha INTO old_date FROM erp_multi.diario_contable WHERE empresa_id=empresa AND id=OLD.asiento_id; END IF;
    IF TG_OP <> 'DELETE' THEN SELECT fecha INTO new_date FROM erp_multi.diario_contable WHERE empresa_id=empresa AND id=NEW.asiento_id; END IF;
  END IF;
  SELECT periodos INTO periods FROM erp_multi.cierres_contables WHERE empresa_id=empresa AND id='principal';
  FOREACH month_key IN ARRAY ARRAY[to_char(old_date,'YYYY-MM'),to_char(new_date,'YYYY-MM')] LOOP
    IF month_key IS NOT NULL AND (periods->month_key->>'cerrado')='true' THEN
      RAISE EXCEPTION 'Período contable % cerrado. Reabra el período y confirme la sincronización antes de modificar el diario.',month_key USING ERRCODE='23514';
    END IF;
  END LOOP;
  IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW;
END; $function$;

CREATE OR REPLACE FUNCTION erp_multi.erp_guard_closure_history()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE item record; empresa uuid;
BEGIN
  empresa:=CASE WHEN TG_OP='DELETE' THEN OLD.empresa_id ELSE NEW.empresa_id END;
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('domus-multi-conta:'||empresa::text,0));
  IF TG_OP='DELETE' THEN RAISE EXCEPTION 'No se permite eliminar historial de cierres' USING ERRCODE='23514'; END IF;
  IF NEW.id<>'principal' THEN RAISE EXCEPTION 'Identificador de cierre inválido' USING ERRCODE='23514'; END IF;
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
END; $function$;

CREATE OR REPLACE FUNCTION erp_multi.erp_verify_journal_integrity()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE old_id text; new_id text; jid text; canonical jsonb; n bigint; debits numeric; credits numeric; empresa uuid;
BEGIN
  empresa:=CASE WHEN TG_OP='DELETE' THEN OLD.empresa_id ELSE NEW.empresa_id END;
  IF TG_TABLE_NAME='diario_contable' THEN
    IF TG_OP<>'INSERT' THEN old_id:=OLD.id; END IF;
    IF TG_OP<>'DELETE' THEN new_id:=NEW.id; END IF;
  ELSE
    IF TG_OP<>'INSERT' THEN old_id:=OLD.asiento_id; END IF;
    IF TG_OP<>'DELETE' THEN new_id:=NEW.asiento_id; END IF;
  END IF;
  FOR jid IN SELECT DISTINCT v FROM unnest(ARRAY[old_id,new_id]) v WHERE v IS NOT NULL LOOP
    SELECT partidas_sync INTO canonical FROM erp_multi.diario_contable WHERE empresa_id=empresa AND id=jid;
    IF NOT FOUND THEN CONTINUE; END IF;
    IF canonical IS NULL OR jsonb_typeof(canonical) IS DISTINCT FROM 'array' THEN
      RAISE EXCEPTION 'Asiento sin partidas canónicas: %',jid USING ERRCODE='23514';
    END IF;
    SELECT count(*),coalesce(sum(monto) FILTER(WHERE tipo='D'),0),coalesce(sum(monto) FILTER(WHERE tipo='C'),0)
      INTO n,debits,credits FROM erp_multi.diario_partidas WHERE empresa_id=empresa AND asiento_id=jid;
    IF n<2 OR debits<=0 OR abs(debits-credits)>0.005 OR n<>jsonb_array_length(canonical) THEN
      RAISE EXCEPTION 'Asiento incompleto o descuadrado: %',jid USING ERRCODE='23514';
    END IF;
    IF EXISTS(
      (SELECT p.tipo,p.cuenta_codigo,p.monto,p.descripcion FROM erp_multi.diario_partidas p WHERE p.empresa_id=empresa AND p.asiento_id=jid
       EXCEPT ALL SELECT x->>'tipo',x->>'cuenta_codigo',(x->>'monto')::numeric,x->>'descripcion' FROM jsonb_array_elements(canonical) x)
      UNION ALL
      (SELECT x->>'tipo',x->>'cuenta_codigo',(x->>'monto')::numeric,x->>'descripcion' FROM jsonb_array_elements(canonical) x
       EXCEPT ALL SELECT p.tipo,p.cuenta_codigo,p.monto,p.descripcion FROM erp_multi.diario_partidas p WHERE p.empresa_id=empresa AND p.asiento_id=jid)
    ) THEN RAISE EXCEPTION 'Partidas no coinciden con asiento: %',jid USING ERRCODE='23514'; END IF;
  END LOOP;
  RETURN NULL;
END; $function$;

CREATE OR REPLACE FUNCTION erp_multi.erp_no_solapar_planilla()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
 if new.estado in ('procesada','pagada') then
   if new.periodo !~ '^\d{4}-(0[1-9]|1[0-2])$' or new.tipo_planilla is null or new.tipo_planilla not in ('mensual','quincenal1','quincenal2') then raise exception 'Periodo/tipo de planilla inválido'; end if;
   perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('domus-multi-conta:'||new.empresa_id::text,0));
   if exists(select 1 from erp_multi.planillas p where p.empresa_id=new.empresa_id and p.id<>new.id and p.periodo=new.periodo and p.estado in ('procesada','pagada') and (p.tipo_planilla=new.tipo_planilla or new.tipo_planilla='mensual' or p.tipo_planilla='mensual')) then
     raise exception 'Ya existe una planilla activa para el período' using errcode='23505';
   end if;
 end if;
 return new;
end $function$;

CREATE OR REPLACE FUNCTION erp_multi.erp_validar_nomina_vinculos(p_empresa uuid,p_id text)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare p erp_multi.planillas%rowtype; n int; movs int; saldo numeric; pagado numeric; c record; balance numeric;
begin
 if p_empresa is null or coalesce(p_id,'')='' then return; end if;
 select * into p from erp_multi.planillas where empresa_id=p_empresa and id=p_id;
 select count(*) into n from erp_multi.diario_contable where empresa_id=p_empresa and datos_app->>'planillaId'=p_id and not coalesce(anulado,false);
 select count(*),coalesce(sum(monto),0) into movs,pagado from erp_multi.movimientos_bancarios where empresa_id=p_empresa and datos_app->>'planillaId'=p_id and not coalesce(anulado,false);
 if p.id is null then
   if n>0 or movs>0 then raise exception 'Nómina sin planilla vinculada' using errcode='23514'; end if;
   return;
 end if;
 if p.estado in ('anulada','borrador') then
   if n>0 or movs>0 then raise exception 'Planilla no vigente con asientos o pagos activos' using errcode='23514'; end if;
   return;
 end if;
 select coalesce(sum(case when d.tipo='C' then d.monto else -d.monto end),0) into saldo
 from erp_multi.diario_partidas d join erp_multi.diario_contable a on a.empresa_id=d.empresa_id and a.id=d.asiento_id
 where a.empresa_id=p_empresa and a.datos_app->>'planillaId'=p_id and not coalesce(a.anulado,false) and d.cuenta_codigo='2120';
 if p.asiento_id is distinct from p.id or n=0 or p.total_neto is null or p.total_neto<0 then
   raise exception 'Planilla sin devengo contable válido' using errcode='23514';
 end if;
 for c in select * from (values ('2111',coalesce(p.total_isr,0)),('2112',coalesce(p.total_igss_patronal,0)),('2113',coalesce(p.total_igss_laboral,0)),('2114',p.total_irtra),('2115',p.total_intecap)) as t(codigo,importe) loop
   select coalesce(sum(case when d.tipo='C' then d.monto else -d.monto end),0) into balance
   from erp_multi.diario_partidas d join erp_multi.diario_contable a on a.empresa_id=d.empresa_id and a.id=d.asiento_id
   where a.empresa_id=p_empresa and a.datos_app->>'planillaId'=p_id and not coalesce(a.anulado,false) and d.cuenta_codigo=c.codigo;
   if abs(balance-c.importe)>0.005 then raise exception 'Pasivo patronal/retención no conciliado: %',c.codigo using errcode='23514';end if;
 end loop;
 if p.estado='procesada' and (movs<>0 or abs(saldo-p.total_neto)>0.005) then
   raise exception 'Devengo de nómina no conciliado con sueldos por pagar' using errcode='23514';
 end if;
 if p.estado='pagada' and (movs<>1 or p.fecha_pago is null or abs(pagado-p.total_neto)>0.005 or abs(saldo)>0.005 or
   not exists(select 1 from erp_multi.movimientos_bancarios m join erp_multi.diario_contable a on a.empresa_id=m.empresa_id and a.id=m.asiento_id
     where m.empresa_id=p_empresa and m.datos_app->>'planillaId'=p_id and not coalesce(m.anulado,false) and m.tipo='egreso'
       and a.datos_app->>'planillaId'=p_id and not coalesce(a.anulado,false)
       and m.id=p.datos_app->'pagoNomina'->>'movimientoId' and a.id=p.datos_app->'pagoNomina'->>'asientoId')) then
   raise exception 'Pago de nómina no conciliado' using errcode='23514';
 end if;
end $function$;

CREATE OR REPLACE FUNCTION erp_multi.erp_verificar_nomina_diferida()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare anterior text; nuevo text;
begin
 if tg_table_name='planillas' then
   if tg_op<>'INSERT' then anterior:=old.id; end if;
   if tg_op<>'DELETE' then nuevo:=new.id; end if;
 else
   if tg_op<>'INSERT' then anterior:=old.datos_app->>'planillaId'; end if;
   if tg_op<>'DELETE' then nuevo:=new.datos_app->>'planillaId'; end if;
 end if;
 if anterior is not null then perform erp_multi.erp_validar_nomina_vinculos(old.empresa_id,anterior); end if;
 if nuevo is not null and nuevo is distinct from anterior then perform erp_multi.erp_validar_nomina_vinculos(new.empresa_id,nuevo); end if;
 return null;
end $function$;

CREATE FUNCTION erp_multi.erp_lock_contable_empresa() RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$ DECLARE empresa uuid; BEGIN empresa:=CASE WHEN TG_OP='DELETE' THEN OLD.empresa_id ELSE NEW.empresa_id END; PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('domus-multi-conta:'||empresa::text,0)); IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW; END $$;
CREATE TRIGGER erp_guard_closure BEFORE INSERT OR UPDATE OR DELETE ON erp_multi.cierres_contables FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_guard_closure_history();
CREATE TRIGGER dt_diario_fase2 AFTER INSERT OR UPDATE OF partidas_sync ON erp_multi.diario_contable FOR EACH ROW EXECUTE FUNCTION erp_multi.dt_normalizar_diario_fase2();
CREATE TRIGGER erp_guard_period_journal BEFORE INSERT OR DELETE OR UPDATE ON erp_multi.diario_contable FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_guard_closed_period_journal();
CREATE CONSTRAINT TRIGGER erp_journal_integrity_header AFTER INSERT OR UPDATE ON erp_multi.diario_contable DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_verify_journal_integrity();
CREATE CONSTRAINT TRIGGER erp_nomina_diferida AFTER INSERT OR DELETE OR UPDATE ON erp_multi.diario_contable DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_verificar_nomina_diferida();
CREATE TRIGGER erp_guard_period_lines BEFORE INSERT OR DELETE OR UPDATE ON erp_multi.diario_partidas FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_guard_closed_period_journal();
CREATE CONSTRAINT TRIGGER erp_journal_integrity_lines AFTER INSERT OR DELETE OR UPDATE ON erp_multi.diario_partidas DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_verify_journal_integrity();
CREATE CONSTRAINT TRIGGER erp_nomina_diferida AFTER INSERT OR DELETE OR UPDATE ON erp_multi.movimientos_bancarios DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_verificar_nomina_diferida();
CREATE TRIGGER dt_planilla_fase2 AFTER INSERT OR UPDATE OF lineas_sync ON erp_multi.planillas FOR EACH ROW EXECUTE FUNCTION erp_multi.dt_normalizar_planilla_fase2();
CREATE TRIGGER erp_no_solapar_planilla BEFORE INSERT OR UPDATE OF estado, periodo, tipo_planilla ON erp_multi.planillas FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_no_solapar_planilla();
CREATE CONSTRAINT TRIGGER erp_nomina_diferida AFTER INSERT OR DELETE OR UPDATE ON erp_multi.planillas DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_verificar_nomina_diferida();
CREATE TRIGGER a_lock_contable_empresa BEFORE INSERT OR UPDATE OR DELETE ON erp_multi.planillas FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_lock_contable_empresa();
CREATE TRIGGER a_lock_contable_empresa BEFORE INSERT OR UPDATE OR DELETE ON erp_multi.movimientos_bancarios FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_lock_contable_empresa();
CREATE TRIGGER a_lock_contable_empresa BEFORE INSERT OR UPDATE OR DELETE ON erp_multi.planilla_empleados FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_lock_contable_empresa();
REVOKE ALL ON FUNCTION erp_multi.dt_normalizar_diario_fase2() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi.dt_normalizar_planilla_fase2() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi.erp_guard_closed_period_journal() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi.erp_guard_closure_history() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi.erp_verify_journal_integrity() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi.erp_no_solapar_planilla() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi.erp_validar_nomina_vinculos(uuid,text) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi.erp_verificar_nomina_diferida() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi.erp_lock_contable_empresa() FROM PUBLIC,anon,authenticated;
-- El rol operativo futuro requerirá EXECUTE sobre erp_validar_nomina_vinculos(uuid,text) para las validaciones diferidas invocadoras, y no debe tener DELETE de diario, partidas, cierres ni auditoría.
