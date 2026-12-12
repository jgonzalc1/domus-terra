-- Aplicada en producción el 2026-12-12 por autorización expresa del propietario.
-- Suspende (activa=false) las empresas de prueba "Domus Terra" (4 dic) y "Domus Terra — Prueba Básico".
-- No borra datos: se pueden reactivar desde Superadmin. Queda "Domus Terra — Operación" como empresa de trabajo.
do $$
declare op uuid; e uuid;
begin
 select usuario_id into op from erp_control.operadores where activo order by usuario_id limit 1;
 if op is null then raise exception 'Sin operador activo'; end if;
 foreach e in array array['d99d1aee-414f-495b-b925-8efa0c035558','e80f2f3c-cc46-4def-8ea1-f093b07f442d']::uuid[] loop
  update erp_saas.empresas set activa=false where id=e and activa;
  if found then
   insert into erp_control.auditoria(actor,accion,objetivo,antes,despues)
   values(op,'empresa_activa',e::text,jsonb_build_object('activa',true),jsonb_build_object('activa',false,'origen','autorizacion_propietario_2026-12-12_empresa_de_prueba'));
  end if;
 end loop;
end $$;
