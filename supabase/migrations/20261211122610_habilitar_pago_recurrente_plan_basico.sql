-- Aplicada en producción el 11-dic-2026 (versión 20261211122610) con autorización del propietario.
-- Habilita el pago con tarjeta (Recurrente) solo para el plan Básico (Q5.00 GTQ). Profesional y Empresarial siguen deshabilitados.
do $$
declare op uuid;
begin
 select usuario_id into op from erp_control.operadores where activo order by usuario_id limit 1;
 if op is null then raise exception 'Sin operador activo'; end if;
 if not exists(select 1 from erp_saas.planes where codigo='basico' and publicado and precio_mensual=5.00 and moneda='GTQ') then raise exception 'Plan básico no coincide con Q5.00 GTQ publicado'; end if;
 update erp_control.recurrente_planes set habilitado=true where plan='basico' and not habilitado;
 if found then
  insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(op,'habilitar_pago_recurrente_plan','basico',jsonb_build_object('habilitado',false),jsonb_build_object('habilitado',true,'origen','autorizacion_propietario_2026-12-11'));
 end if;
end $$;
