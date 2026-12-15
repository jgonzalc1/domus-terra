-- Pruebas del PR 3 (avance y bitácora con fotos). Corre después de pruebas.sql en la misma base.
\set ON_ERROR_STOP on
\i :migracion2
select tst.igual((select public from storage.buckets where id='portal-obra'),false,'bucket privado');
-- Reactivar al arquitecto con P1 asignado (como lo haría el administrador).
update erp_saas.membresias set activa=true where usuario_id='00000000-0000-0000-0000-0000000000a1';
insert into erp_multi.proyecto_asignaciones(empresa_id,proyecto_id,usuario_id,asignado_por) values('aaaaaaaa-0000-0000-0000-000000000001','P1','00000000-0000-0000-0000-0000000000a1','00000000-0000-0000-0000-00000000000a');

-- 1. Clientes no acceden directo a tablas ni al storage.
select tst.como('00000000-0000-0000-0000-0000000000a1');
set role authenticated;
select tst.falla($$select * from erp_multi.portal_avances$$,'42501');
select tst.falla($$select * from erp_multi.portal_bitacora$$,'42501');
select tst.falla($$select * from erp_multi.portal_fotos$$,'42501');
select tst.igual((select count(*) from storage.objects),0::bigint,'storage sin políticas');
select tst.falla($$insert into storage.objects(bucket_id,name) values('portal-obra','x')$$,'42501');

-- 2. Reportar avance: solo en proyectos asignados, actividad existente, 0..100.
select tst.falla($$select public.erp_portal_reportar_avance('aaaaaaaa-0000-0000-0000-000000000001','P2','A1',50,null)$$,'42501');
select tst.falla($$select public.erp_portal_reportar_avance('aaaaaaaa-0000-0000-0000-000000000001','P1','NOEXISTE',50,null)$$,'P0002');
select tst.falla($$select public.erp_portal_reportar_avance('aaaaaaaa-0000-0000-0000-000000000001','P1','A1',101,null)$$,'22023');
select tst.falla($$select public.erp_portal_reportar_avance('aaaaaaaa-0000-0000-0000-000000000001','P1','A1',-1,null)$$,'22023');
select tst.igual(public.erp_portal_reportar_avance('aaaaaaaa-0000-0000-0000-000000000001','P1','A1',65,'Zapatas listas') is not null,true,'reporta avance');
select tst.igual((public.erp_portal_reportes('aaaaaaaa-0000-0000-0000-000000000001','P1'))->'avances'->0->>'avance','65.0','avance reportado');
select tst.igual((public.erp_portal_reportes('aaaaaaaa-0000-0000-0000-000000000001','P1'))->'avances'->0->>'avance_erp','50','avance del ERP');
-- El ERP no cambia: el proyecto sigue con 50 % en A1 (lo aplica el administrador desde el ERP).
reset role;
select tst.igual((select x->>'avance' from erp_multi.proyectos p,jsonb_array_elements(p.actividades) x where p.id='P1' and x->>'id'='A1'),'50','ERP sin cambios');

-- 3. Fotos: reserva solo en proyecto asignado y formato permitido; la ruta lleva empresa/proyecto/usuario.
select tst.como('00000000-0000-0000-0000-0000000000a1');
set role authenticated;
select tst.falla($$select public.erp_portal_reservar_foto('aaaaaaaa-0000-0000-0000-000000000001','P2','image/jpeg')$$,'42501');
select tst.falla($$select public.erp_portal_reservar_foto('aaaaaaaa-0000-0000-0000-000000000001','P1','application/pdf')$$,'22023');
select set_config('tst.f1',public.erp_portal_reservar_foto('aaaaaaaa-0000-0000-0000-000000000001','P1','image/jpeg'),false);
select set_config('tst.f2',public.erp_portal_reservar_foto('aaaaaaaa-0000-0000-0000-000000000001','P1','image/png'),false);
select tst.igual(current_setting('tst.f1') ~ '^aaaaaaaa-0000-0000-0000-000000000001/P1/00000000-0000-0000-0000-0000000000a1/[0-9a-f-]{36}\.jpg$',true,'ruta de foto');
-- Bitácora con una foto reservada pero no subida: se rechaza.
select tst.falla($$select public.erp_portal_registrar_bitacora('aaaaaaaa-0000-0000-0000-000000000001','P1',current_date,'Soleado',12,'Fundición',null,array[current_setting('tst.f1')])$$,'22023');
reset role;
-- La Edge Function sube el archivo con la URL firmada (simulado).
insert into storage.objects(bucket_id,name) values('portal-obra',current_setting('tst.f1')),('portal-obra',current_setting('tst.f2'));
select tst.como('00000000-0000-0000-0000-0000000000a1');
set role authenticated;
select tst.falla($$select public.erp_portal_registrar_bitacora('aaaaaaaa-0000-0000-0000-000000000001','P1',current_date-31,null,null,'Vieja',null,null)$$,'22023');
select tst.falla($$select public.erp_portal_registrar_bitacora('aaaaaaaa-0000-0000-0000-000000000001','P1',current_date,null,null,'   ',null,null)$$,'22023');
select tst.falla($$select public.erp_portal_registrar_bitacora('aaaaaaaa-0000-0000-0000-000000000001','P1',current_date,null,null,'Duplicada',null,array[current_setting('tst.f1'),current_setting('tst.f1')])$$,'22023');
select set_config('tst.b1',public.erp_portal_registrar_bitacora('aaaaaaaa-0000-0000-0000-000000000001','P1',current_date,'Soleado',12,'Fundición de zapatas','Lluvia en la tarde',array[current_setting('tst.f1'),current_setting('tst.f2')])::text,false);
-- Una foto ya usada no se reutiliza.
select tst.falla($$select public.erp_portal_registrar_bitacora('aaaaaaaa-0000-0000-0000-000000000001','P1',current_date,null,null,'Otra',null,array[current_setting('tst.f1')])$$,'22023');
select tst.igual(jsonb_array_length((public.erp_portal_reportes('aaaaaaaa-0000-0000-0000-000000000001','P1'))->'bitacora'->0->'fotos'),2,'bitácora con fotos');
select tst.igual(cardinality(public.erp_portal_autorizar_fotos(array[current_setting('tst.f1'),'aaaaaaaa-0000-0000-0000-000000000001/P2/x/y.jpg'])),1,'autoriza solo fotos propias del proyecto');
select tst.falla($$select public.erp_equipo_reportes('aaaaaaaa-0000-0000-0000-000000000001')$$,'42501');
select tst.falla(format($$select public.erp_equipo_revisar_reporte('bitacora',%L,'incorporado')$$,current_setting('tst.b1')),'42501');
reset role;

-- 4. Otra persona sin asignación no ve fotos ni reportes; otra empresa tampoco.
select tst.como('00000000-0000-0000-0000-0000000000a2');
set role authenticated;
select tst.igual(cardinality(public.erp_portal_autorizar_fotos(array[current_setting('tst.f1')])),0,'ajeno sin fotos');
select tst.falla($$select public.erp_portal_reportes('aaaaaaaa-0000-0000-0000-000000000001','P1')$$,'42501');
select tst.falla($$select public.erp_portal_reservar_foto('aaaaaaaa-0000-0000-0000-000000000001','P1','image/jpeg')$$,'42501');
reset role;
select tst.como('00000000-0000-0000-0000-00000000000b');
set role authenticated;
select tst.igual(cardinality(public.erp_portal_autorizar_fotos(array[current_setting('tst.f1')])),0,'admin de otra empresa sin fotos');
select tst.falla($$select public.erp_equipo_reportes('aaaaaaaa-0000-0000-0000-000000000001')$$,'42501');
select tst.falla(format($$select public.erp_equipo_revisar_reporte('bitacora',%L,'incorporado')$$,current_setting('tst.b1')),'42501');
reset role;

-- 5. El administrador de la empresa ve la bandeja, las fotos y revisa.
select tst.como('00000000-0000-0000-0000-00000000000a');
set role authenticated;
select tst.igual(jsonb_array_length((public.erp_equipo_reportes('aaaaaaaa-0000-0000-0000-000000000001'))->'avances'),1,'bandeja avances');
select tst.igual(jsonb_array_length((public.erp_equipo_reportes('aaaaaaaa-0000-0000-0000-000000000001'))->'bitacora'),1,'bandeja bitácora');
select tst.igual(cardinality(public.erp_portal_autorizar_fotos(array[current_setting('tst.f1'),current_setting('tst.f2')])),2,'admin ve fotos');
select tst.falla(format($$select public.erp_equipo_revisar_reporte('bitacora',%L,'aplicado')$$,current_setting('tst.b1')),'22023');
select tst.falla($$select public.erp_equipo_revisar_reporte('otro',gen_random_uuid(),'aplicado')$$,'22023');
select tst.igual(public.erp_equipo_revisar_reporte('bitacora',current_setting('tst.b1')::uuid,'incorporado'),true,'incorpora');
select tst.igual(public.erp_equipo_revisar_reporte('bitacora',current_setting('tst.b1')::uuid,'descartado'),false,'no se revisa dos veces');
select tst.igual(public.erp_equipo_revisar_reporte('avance',((public.erp_equipo_reportes('aaaaaaaa-0000-0000-0000-000000000001'))->'avances'->0->>'id')::uuid,'aplicado'),true,'aplica avance');
reset role;
select tst.igual((select count(*) from erp_control.auditoria where accion like 'portal_revisar_%'),2::bigint,'auditoría de revisión');

-- 6. Al revocar la asignación se pierde el acceso a reportes y fotos.
update erp_multi.proyecto_asignaciones set activa=false,revocado_en=now(),revocado_por='00000000-0000-0000-0000-00000000000a' where usuario_id='00000000-0000-0000-0000-0000000000a1' and activa;
select tst.como('00000000-0000-0000-0000-0000000000a1');
set role authenticated;
select tst.igual(cardinality(public.erp_portal_autorizar_fotos(array[current_setting('tst.f1')])),0,'revocado sin fotos');
select tst.falla($$select public.erp_portal_reportar_avance('aaaaaaaa-0000-0000-0000-000000000001','P1','A1',70,null)$$,'42501');
reset role;
\o
\echo 'PORTAL AVANCE Y BITÁCORA: TODAS LAS PRUEBAS PASARON'
