-- Aplicada en producción el 11-dic-2026 (versión 20261211145524) con autorización del propietario.
-- Habilita la activación automática de la empresa tras un pago verificado de Recurrente (hoy solo el plan Básico tiene pago habilitado).
do $$
declare op uuid;
begin
 select usuario_id into op from erp_control.operadores where activo order by usuario_id limit 1;
 if op is null then raise exception 'Sin operador activo'; end if;
 update erp_control.recurrente_activacion_control set habilitada=true where singleton and not habilitada;
 if found then
  insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(op,'habilitar_activacion_recurrente','recurrente_activacion_control',jsonb_build_object('habilitada',false),jsonb_build_object('habilitada',true,'origen','autorizacion_propietario_2026-12-11'));
 end if;
end $$;
