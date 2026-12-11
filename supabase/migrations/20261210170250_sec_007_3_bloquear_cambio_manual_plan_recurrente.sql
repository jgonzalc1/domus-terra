-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210170250 · sec_007_3_bloquear_cambio_manual_plan_recurrente
do $m$ declare d text; needle text := '   if anterior->>''estado''<>''activa'''; replacement text; begin
select pg_get_functiondef('erp_control.cambiar(text,uuid,uuid,jsonb,jsonb)'::regprocedure) into d;
if strpos(d,needle)=0 then raise exception 'Contrato inesperado'; end if;
replacement := '   if exists(select 1 from erp_saas.suscripciones s where s.id=p_objetivo and s.empresa_id=p_empresa and (lower(btrim(coalesce(s.proveedor_pago,'''')))=''recurrente'' or exists(select 1 from erp_control.recurrente_ciclo v where v.suscripcion_id=s.id))) then raise exception ''Suscripción administrada por Recurrente; cambio manual de plan o precio no permitido'' using errcode=''22023''; end if;' || chr(10) || needle;
execute replace(d,needle,replacement);
end $m$;
