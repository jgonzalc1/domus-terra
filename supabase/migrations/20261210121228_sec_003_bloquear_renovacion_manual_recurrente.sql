-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210121228 · sec_003_bloquear_renovacion_manual_recurrente
do $migration$
declare d text; old_fragment text := 'if s.estado not in (''activa'',''prueba'',''vencida'')'; old_projection text := 's.moneda,s.inicio_periodo,s.fin_periodo';
begin
 select pg_get_functiondef('erp_control.renovar(uuid,uuid,text,timestamptz,integer)'::regprocedure) into d;
 if strpos(d,old_fragment)=0 or strpos(d,'s.proveedor_pago')>0 then raise exception 'Definición inesperada de renovar';end if;
 execute replace(d,old_fragment,'if lower(btrim(coalesce(s.proveedor_pago,'''')))=''recurrente'' or exists(select 1 from erp_control.recurrente_ciclo v where v.suscripcion_id=s.id) then raise exception ''Suscripción administrada por Recurrente; renovación manual no permitida'' using errcode=''22023'';end if;'||chr(10)||' '||old_fragment);
 select pg_get_functiondef('erp_control.snapshot()'::regprocedure) into d;
 if strpos(d,old_projection)=0 or strpos(d,'s.proveedor_pago')>0 then raise exception 'Definición inesperada de snapshot';end if;
 execute replace(d,old_projection,old_projection||',s.proveedor_pago,(lower(btrim(coalesce(s.proveedor_pago,'''')))=''recurrente'' or exists(select 1 from erp_control.recurrente_ciclo v where v.suscripcion_id=s.id)) as gestion_recurrente');
end $migration$;
