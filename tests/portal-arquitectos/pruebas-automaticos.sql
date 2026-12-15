-- Pruebas del PR 5 (reportes automáticos y anulación). Corre después de pruebas-avance.sql en la misma base.
\set ON_ERROR_STOP on
\i :migracion3
-- Estado tras pruebas-avance.sql: bitácora b1 «incorporado» y el primer avance «aplicado».
select tst.como('00000000-0000-0000-0000-00000000000a');
set role authenticated;
select set_config('tst.a1',(select (public.erp_equipo_reportes('aaaaaaaa-0000-0000-0000-000000000001'))->'avances'->0->>'id'),false);
select set_config('tst.b1',(select (public.erp_equipo_reportes('aaaaaaaa-0000-0000-0000-000000000001'))->'bitacora'->0->>'id'),false);
select tst.falla(format($$select public.erp_equipo_revisar_reporte('avance',%L,'incorporado')$$,current_setting('tst.a1')),'22023');
select tst.igual(public.erp_equipo_revisar_reporte('avance',current_setting('tst.a1')::uuid,'anulado'),true,'anula avance aplicado');
select tst.igual(public.erp_equipo_revisar_reporte('avance',current_setting('tst.a1')::uuid,'anulado'),false,'no se anula dos veces');
select tst.igual(public.erp_equipo_revisar_reporte('avance',current_setting('tst.a1')::uuid,'aplicado'),false,'anulado no vuelve a aplicarse');
select tst.igual(public.erp_equipo_revisar_reporte('bitacora',current_setting('tst.b1')::uuid,'anulado'),true,'anula bitácora incorporada');
reset role;
-- Un reporte pendiente no se puede anular (primero debe aplicarse).
insert into erp_multi.portal_avances(id,empresa_id,proyecto_id,actividad_id,avance,autor)
 values('bbbbbbbb-0000-0000-0000-000000000009','aaaaaaaa-0000-0000-0000-000000000001','P1','A1',10,'00000000-0000-0000-0000-0000000000a1');
select tst.como('00000000-0000-0000-0000-00000000000a');
set role authenticated;
select tst.igual(public.erp_equipo_revisar_reporte('avance','bbbbbbbb-0000-0000-0000-000000000009','anulado'),false,'pendiente no se anula');
reset role;
-- El arquitecto no puede anular.
update erp_multi.portal_avances set estado='aplicado' where id='bbbbbbbb-0000-0000-0000-000000000009';
select tst.como('00000000-0000-0000-0000-0000000000a1');
set role authenticated;
select tst.falla($$select public.erp_equipo_revisar_reporte('avance','bbbbbbbb-0000-0000-0000-000000000009','anulado')$$,'42501');
reset role;
select tst.igual((select estado from erp_multi.portal_avances where id='bbbbbbbb-0000-0000-0000-000000000009'),'aplicado'::text,'sigue aplicado');
select tst.igual((select count(*) from erp_control.auditoria where accion like 'portal_revisar_%' and despues->>'estado'='anulado'),2::bigint,'auditoría de anulación');
\o
\echo 'PORTAL REPORTES AUTOMÁTICOS: TODAS LAS PRUEBAS PASARON'
