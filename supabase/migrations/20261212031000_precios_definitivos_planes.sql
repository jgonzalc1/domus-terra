-- Precios mensuales definitivos autorizados por el propietario el 11-dic-2026 (hilo SEC-010):
-- Básico Q199.00, Profesional Q495.00, Empresarial Q895.00 (GTQ, IVA incluido).
-- Solo cambia erp_saas.planes.precio_mensual; no toca módulos, límites, suscripciones vigentes ni recurrente_planes.
-- Las solicitudes ya creadas conservan su precio y dejarán de pasar el checkout (precio <> plan): deben crearse de nuevo.
-- Requisito previo: en Recurrente cada producto domus-terra-erp-<plan> debe tener UN precio mensual activo con el nuevo importe.
do $$
declare op uuid; pl text; anterior numeric; nuevo numeric;
begin
 select usuario_id into op from erp_control.operadores where activo order by usuario_id limit 1;
 if op is null then raise exception 'Sin operador activo'; end if;
 foreach pl in array array['basico','profesional','empresarial'] loop
  nuevo:=case pl when 'basico' then 199.00 when 'profesional' then 495.00 else 895.00 end;
  select precio_mensual into anterior from erp_saas.planes where codigo=pl and publicado and moneda='GTQ' for update;
  if not found then raise exception 'Plan % no publicado en GTQ',pl; end if;
  if anterior is distinct from nuevo then
   update erp_saas.planes set precio_mensual=nuevo where codigo=pl;
   insert into erp_control.auditoria(actor,accion,objetivo,antes,despues)
   values(op,'precio_plan',pl,jsonb_build_object('precio_mensual',anterior),jsonb_build_object('precio_mensual',nuevo,'origen','autorizacion_propietario_2026-12-11'));
  end if;
 end loop;
end $$;
