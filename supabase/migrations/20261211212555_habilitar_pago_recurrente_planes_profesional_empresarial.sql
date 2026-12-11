-- Aplicada en producción el 11-dic-2026 (versión 20261211212555) con autorización del propietario.
-- Habilita el pago con tarjeta (Recurrente) para Profesional (Q10.00 GTQ) y Empresarial (Q15.00 GTQ).
do $$
declare op uuid; pl text; pr numeric;
begin
 select usuario_id into op from erp_control.operadores where activo order by usuario_id limit 1;
 if op is null then raise exception 'Sin operador activo'; end if;
 foreach pl in array array['profesional','empresarial'] loop
  pr:=case pl when 'profesional' then 10.00 else 15.00 end;
  if not exists(select 1 from erp_saas.planes where codigo=pl and publicado and precio_mensual=pr and moneda='GTQ') then raise exception 'Plan % no coincide con Q% GTQ publicado',pl,pr; end if;
  update erp_control.recurrente_planes set habilitado=true where plan=pl and not habilitado;
  if found then
   insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(op,'habilitar_pago_recurrente_plan',pl,jsonb_build_object('habilitado',false),jsonb_build_object('habilitado',true,'origen','autorizacion_propietario_2026-12-11'));
  end if;
 end loop;
end $$;
