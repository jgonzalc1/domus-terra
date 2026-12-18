-- Portal sin doble factor (18-dic-2026). Corre después de pruebas-automaticos.sql en la misma base.
\set ON_ERROR_STOP on
\i :migracion4
update erp_saas.membresias set activa=true where usuario_id='00000000-0000-0000-0000-0000000000a1';
insert into erp_multi.proyecto_asignaciones(empresa_id,proyecto_id,usuario_id,asignado_por)
 select 'aaaaaaaa-0000-0000-0000-000000000001','P1','00000000-0000-0000-0000-0000000000a1','00000000-0000-0000-0000-00000000000a'
 where not exists(select 1 from erp_multi.proyecto_asignaciones where usuario_id='00000000-0000-0000-0000-0000000000a1' and proyecto_id='P1' and activa);
-- El arquitecto con sesión aal1 (solo contraseña) ve su proyecto y puede aceptar invitaciones.
select tst.como('00000000-0000-0000-0000-0000000000a1','aal1');
set role authenticated;
select tst.igual(jsonb_array_length(public.erp_portal_mis_proyectos()),1,'aal1 ve su proyecto');
select tst.igual((public.erp_portal_aceptar_invitaciones())->>'aceptadas','0','aal1 acepta sin error');
reset role;
-- El administrador sin doble factor sigue sin permisos de administración.
select tst.como('00000000-0000-0000-0000-00000000000a','aal1');
set role authenticated;
select tst.igual(erp_multi.es_admin_empresa('aaaaaaaa-0000-0000-0000-000000000001'),false,'admin aal1 no es admin');
reset role;
-- Sin sesión registrada no hay acceso.
select tst.como('00000000-0000-0000-0000-0000000000a1','aal1','99999999-0000-0000-0000-000000000009');
set role authenticated;
select tst.falla($$select public.erp_portal_mis_proyectos()$$,'42501');
reset role;
\echo 'PORTAL SIN DOBLE FACTOR: TODAS LAS PRUEBAS PASARON'
