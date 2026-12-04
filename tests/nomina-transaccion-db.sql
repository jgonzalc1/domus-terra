-- QA: solo despliegue de propietario único, transacción revertida; no ejecutar en una base con períodos reales coincidentes.
begin;
select set_config('request.jwt.claims',jsonb_build_object('sub',(select id from auth.users limit 1),'role','authenticated','aal','aal2')::text,true);
set local role authenticated;
insert into public.empleados(id,nombre) values ('QA-NOM-AT-E','Empleado QA temporal');
insert into public.cuentas_bancarias(id,nombre,banco) values ('QA-NOM-AT-B','Cuenta QA temporal','Banco QA');
do $$
declare actor uuid:=auth.uid(); p jsonb; r jsonb;
begin
 if not public.erp_nomina_acceso() then raise exception 'Propietario AAL2 denegado'; end if;
 if (select count(*) from public.cuentas_contables where codigo in ('2114','2115','6151-ADM','6151-DIS','6151-OBR','6151-VTA','6152-ADM','6152-DIS','6152-OBR','6152-VTA'))<>10 then raise exception 'Catálogo incompleto'; end if;
 r:=public.erp_sync_nomina_cas(actor,
 '{"diario_contable":[{"expected":null,"new":{"id":"QA-NOM-AT-D","fecha":"2026-11-30","descripcion":"Devengo QA","origen":"nomina","datos_app":{"planillaId":"QA-NOM-AT-P"},"partidas_sync":[{"tipo":"D","cuenta_codigo":"6101-ADM","monto":1000},{"tipo":"C","cuenta_codigo":"2120","monto":1000}]}},{"expected":null,"new":{"id":"QA-NOM-AT-I","fecha":"2026-11-30","descripcion":"Aporte QA","origen":"nomina","datos_app":{"planillaId":"QA-NOM-AT-P"},"partidas_sync":[{"tipo":"D","cuenta_codigo":"6151-ADM","monto":10},{"tipo":"C","cuenta_codigo":"2114","monto":10}]}},{"expected":null,"new":{"id":"QA-NOM-AT-T","fecha":"2026-11-30","descripcion":"Aporte QA","origen":"nomina","datos_app":{"planillaId":"QA-NOM-AT-P"},"partidas_sync":[{"tipo":"D","cuenta_codigo":"6152-ADM","monto":10},{"tipo":"C","cuenta_codigo":"2115","monto":10}]}}],"movimientos_bancarios":[],"planillas":[{"expected":null,"new":{"id":"QA-NOM-AT-P","periodo":"2026-11","tipo_planilla":"mensual","estado":"procesada","asiento_id":"QA-NOM-AT-P","total_bruto":1000,"total_neto":1000,"total_irtra":10,"total_intecap":10,"lineas_sync":[{"empleado_id":"QA-NOM-AT-E","salario_base":1000,"bonificacion":0,"otros_ingresos":0,"salario_bruto":1000,"igss_laboral":0,"isr":0,"otros_descuentos":0,"salario_neto":1000,"igss_patronal":0,"irtra":10,"intecap":10}]}}]}'::jsonb);
 if jsonb_array_length(r->'diario_contable')<>3 or jsonb_array_length(r->'planillas')<>1 then raise exception 'Respuesta incompleta';end if;
 set constraints all immediate;
 if not exists(select 1 from public.planilla_empleados where planilla_id='QA-NOM-AT-P' and irtra=10 and intecap=10) then raise exception 'Detalle IRTRA/INTECAP no normalizado';end if;
 set constraints all deferred;
 select to_jsonb(x) into p from public.planillas x where id='QA-NOM-AT-P';
 r:=public.erp_sync_nomina_cas(actor,jsonb_build_object(
 'diario_contable','[{"expected":null,"new":{"id":"QA-NOM-AT-PAGO","fecha":"2026-11-30","descripcion":"Pago QA","origen":"nomina","datos_app":{"planillaId":"QA-NOM-AT-P"},"partidas_sync":[{"tipo":"D","cuenta_codigo":"2120","monto":1000},{"tipo":"C","cuenta_codigo":"1102","monto":1000}]}}]'::jsonb,
 'movimientos_bancarios','[{"expected":null,"new":{"id":"QA-NOM-AT-M","cuenta_id":"QA-NOM-AT-B","asiento_id":"QA-NOM-AT-PAGO","fecha":"2026-11-30","tipo":"egreso","concepto":"Pago QA","monto":1000,"datos_app":{"planillaId":"QA-NOM-AT-P"}}}]'::jsonb,
 'planillas',jsonb_build_array(jsonb_build_object('expected',p,'new','{"id":"QA-NOM-AT-P","estado":"pagada","fecha_pago":"2026-11-30","datos_app":{"pagoNomina":{"movimientoId":"QA-NOM-AT-M","asientoId":"QA-NOM-AT-PAGO"}}}'::jsonb))));
 set constraints all immediate;
 if (select estado from public.planillas where id='QA-NOM-AT-P')<>'pagada' then raise exception 'Pago no confirmado';end if;
 set constraints all deferred;
 begin
   perform public.erp_sync_nomina_cas(actor,'{"diario_contable":[{"expected":null,"new":{"id":"QA-NOM-AT-H","fecha":"2026-12-01","descripcion":"Huérfano QA","origen":"nomina","datos_app":{"planillaId":"QA-NOM-AT-NO"},"partidas_sync":[{"tipo":"D","cuenta_codigo":"6101-ADM","monto":1},{"tipo":"C","cuenta_codigo":"2120","monto":1}]}}],"movimientos_bancarios":[],"planillas":[]}'::jsonb);
   set constraints all immediate;raise exception 'Asiento huérfano permitido';
 exception when check_violation then null; end;
 if exists(select 1 from public.diario_contable where id='QA-NOM-AT-H') then raise exception 'Rollback incompleto';end if;
 begin
   insert into public.planillas(id,periodo,tipo_planilla,estado) values ('QA-NOM-AT-DUP','2026-11','quincenal1','procesada');raise exception 'Solapamiento permitido';
 exception when unique_violation then null;end;
 perform set_config('request.jwt.claims',jsonb_set(current_setting('request.jwt.claims')::jsonb,'{aal}','"aal1"')::text,true);
 if public.erp_nomina_acceso() then raise exception 'AAL1 permitido';end if;
 begin perform public.erp_sync_nomina_cas(actor,'{"diario_contable":[],"movimientos_bancarios":[],"planillas":[]}'::jsonb);raise exception 'AAL1 RPC permitido';exception when insufficient_privilege then null;end;
 perform set_config('request.jwt.claims','{"sub":"00000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
 if public.erp_nomina_acceso() then raise exception 'Usuario ajeno permitido';end if;
 if exists(select 1 from public.planillas where id='QA-NOM-AT-P') then raise exception 'Usuario ajeno ve planilla';end if;
end $$;
reset role;
select 'Devengo, pago, rollback, bloqueo solapamiento y acceso comprobados' resultado;
rollback;