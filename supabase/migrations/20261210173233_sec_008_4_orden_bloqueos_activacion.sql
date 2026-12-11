-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210173233 · sec_008_4_orden_bloqueos_activacion
do $m$ declare d text; a text; b text; begin
select pg_get_functiondef('erp_control.recurrente_activar(uuid)'::regprocedure) into d;
a:=' select * into a from erp_control.recurrente_activaciones where referencia=p_ref for update;';
b:=' perform 1 from erp_control.recurrente_checkout where id=p_ref for update;'||chr(10)||a;
if strpos(d,a)=0 then raise exception 'Contrato activación inesperado';end if;
execute replace(d,a,b);
select pg_get_functiondef('public.erp_recurrente_conciliar_inicial(text,text,uuid,text,text,bigint,text)'::regprocedure) into d;
a:=' select * into c from erp_control.recurrente_checkout where id=p_referencia and checkout_externo=p_checkout and precio_externo=p_precio and importe_centavos=p_importe and moneda=p_moneda for update;';
b:=' perform 1 from erp_control.solicitudes_comerciales s0 join erp_control.recurrente_checkout c0 on c0.solicitud_id=s0.id where c0.id=p_referencia for update of s0;'||chr(10)||a;
if strpos(d,a)=0 then raise exception 'Contrato conciliación inesperado';end if;
execute replace(d,a,b);
select pg_get_functiondef('erp_control.recurrente_activar(uuid)'::regprocedure) into d;
a:=' perform 1 from erp_control.recurrente_checkout where id=p_ref for update;';
b:=' perform 1 from erp_control.solicitudes_comerciales s0 join erp_control.recurrente_checkout c0 on c0.solicitud_id=s0.id where c0.id=p_ref for update of s0;'||chr(10)||a;
if strpos(d,a)=0 then raise exception 'Contrato activación inesperado';end if;
execute replace(d,a,b);
end $m$;
