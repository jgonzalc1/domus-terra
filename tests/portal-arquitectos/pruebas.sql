-- Pruebas de acceso del portal de arquitectos (SEC-011 PR 1). Se ejecutan con tests/portal-arquitectos/run.sh.
\set ON_ERROR_STOP on
create schema tst;
grant usage on schema tst to public;
create function tst.como(p_user uuid,p_aal text default 'aal2',p_sesion uuid default null) returns void language sql as $$
 select set_config('request.jwt.claims',jsonb_build_object('sub',p_user,'role','authenticated','aal',p_aal,
   'session_id',coalesce(p_sesion,(select s.id from auth.sessions s where s.user_id=p_user order by s.id limit 1)))::text,false) $$;
create function tst.falla(p_sql text,p_esperado text) returns void language plpgsql as $$
begin
 begin execute p_sql; exception when others then
  if p_esperado is not null and sqlstate<>p_esperado then raise exception 'Se esperaba % y llegó % (%): %',p_esperado,sqlstate,sqlerrm,p_sql; end if;
  return; end;
 raise exception 'Debió fallar: %',p_sql;
end $$;
create function tst.igual(p_valor anyelement,p_esperado anyelement,p_nombre text) returns void language plpgsql as $$
begin if p_valor is distinct from p_esperado then raise exception '% = % (esperado %)',p_nombre,p_valor,p_esperado; end if; end $$;
grant execute on all functions in schema tst to public;

-- Datos: empresa A (plan profesional, incluye proyectos) y empresa B (plan básico, sin proyectos).
insert into auth.users(id,email) values
 ('00000000-0000-0000-0000-00000000000a','admin@a.test'),
 ('00000000-0000-0000-0000-00000000000b','admin@b.test'),
 ('00000000-0000-0000-0000-0000000000a1','arq@obra.test'),
 ('00000000-0000-0000-0000-0000000000a2','otro@obra.test');
insert into auth.sessions(id,user_id) select gen_random_uuid(),id from auth.users;
insert into erp_control.operadores values('00000000-0000-0000-0000-00000000000a',true);
insert into erp_saas.empresas(id) values('aaaaaaaa-0000-0000-0000-000000000001'),('bbbbbbbb-0000-0000-0000-000000000002');
insert into erp_saas.membresias(empresa_id,usuario_id,rol,activa) values
 ('aaaaaaaa-0000-0000-0000-000000000001','00000000-0000-0000-0000-00000000000a','admin',true),
 ('bbbbbbbb-0000-0000-0000-000000000002','00000000-0000-0000-0000-00000000000b','admin',true);
insert into erp_saas.suscripciones(empresa_id,plan_codigo,estado,inicio_periodo,fin_periodo) values
 ('aaaaaaaa-0000-0000-0000-000000000001','profesional','activa',now()-interval '1 day',now()+interval '30 days'),
 ('bbbbbbbb-0000-0000-0000-000000000002','basico','activa',now()-interval '1 day',now()+interval '30 days');
insert into public.identidad_empresa values('aaaaaaaa-0000-0000-0000-000000000001','{"nombreEmpresa":"Empresa A"}');
insert into erp_multi.proyectos(id,empresa_id,nombre,codigo,capitulos,actividades) values
 ('P1','aaaaaaaa-0000-0000-0000-000000000001','Casa Las Lomas','PRY-014',
  '[{"nombre":"Obra gris","renglones":[{"id":"R1","descripcion":"Cimentación","total":300000},{"id":"R2","descripcion":"Muros","total":"200000"}]}]',
  '[{"id":"A1","nombre":"Cimentación","inicio":"2026-01-01","fin":"2026-01-11","avance":50},{"id":"A2","nombre":"Muros","inicio":"2026-01-11","fin":"2026-01-21","avance":10}]'),
 ('P2','aaaaaaaa-0000-0000-0000-000000000001','Proyecto no asignado','PRY-015','[]','[]'),
 ('Q1','bbbbbbbb-0000-0000-0000-000000000002','Proyecto empresa B','B-1','[]','[]');
insert into erp_multi.proveedores values('V1','aaaaaaaa-0000-0000-0000-000000000001','Ferretería Sur');
insert into erp_multi.ordenes_compra(id,empresa_id,numero,proyecto_id,proveedor_id,total,estado) values
 ('OC1','aaaaaaaa-0000-0000-0000-000000000001','OC-0042','P1','V1',100000,'aprobada'),
 ('OC2','aaaaaaaa-0000-0000-0000-000000000001','OC-0043','P1','V1',50000,'borrador'),
 ('OC3','aaaaaaaa-0000-0000-0000-000000000001','OC-0044','P1','V1',70000,'anulada'),
 ('OC9','aaaaaaaa-0000-0000-0000-000000000001','OC-0099','P2','V1',999,'aprobada');
insert into erp_multi.gastos(id,empresa_id,proyecto_id,concepto,monto,estado,oc_id,banco_id) values
 ('G1','aaaaaaaa-0000-0000-0000-000000000001','P1','Factura OC-0042',15000,'pagado','OC1','BANCO-SECRETO'),
 ('G2','aaaaaaaa-0000-0000-0000-000000000001','P1','Mano de obra',185000,'pendiente',null,null),
 ('G3','aaaaaaaa-0000-0000-0000-000000000001','P1','Anulado',999999,'anulado',null,null),
 ('G4','aaaaaaaa-0000-0000-0000-000000000001','P1','Anulado app',888888,'pendiente',null,null);
update erp_multi.gastos set datos_app='{"anulado":true}' where id='G4';
insert into erp_multi.bitacora_obra(id,empresa_id,proyecto_id,fecha,descripcion) values('B1','aaaaaaaa-0000-0000-0000-000000000001','P1','2026-12-10','Fundición de zapatas');

\i :migracion

-- 0. La migración habilitó el rol y lo auditó.
select tst.igual((select habilitado from erp_saas.roles_catalogo where clave='proyectos'),true,'rol habilitado');
select tst.igual((select count(*) from erp_control.auditoria where accion='habilitar_rol'),1::bigint,'auditoría del rol');

-- 1. Anónimo no ejecuta nada.
set role anon;
select tst.falla($$select public.erp_portal_mis_proyectos()$$,'42501');
select tst.falla($$select public.erp_equipo_listar('aaaaaaaa-0000-0000-0000-000000000001')$$,'42501');
reset role;

-- 2. El administrador de A invita; sin MFA no puede.
select tst.como('00000000-0000-0000-0000-00000000000a','aal1');
set role authenticated;
select tst.falla($$select public.erp_equipo_reservar_invitacion('aaaaaaaa-0000-0000-0000-000000000001','arq@obra.test',array['P1'])$$,'42501');
reset role;
select tst.como('00000000-0000-0000-0000-00000000000a');
set role authenticated;
select tst.falla($$select public.erp_equipo_reservar_invitacion('aaaaaaaa-0000-0000-0000-000000000001','no es correo',array['P1'])$$,'22023');
select tst.falla($$select public.erp_equipo_reservar_invitacion('aaaaaaaa-0000-0000-0000-000000000001','arq@obra.test',array['Q1'])$$,'P0002');
select tst.falla($$select public.erp_equipo_reservar_invitacion('aaaaaaaa-0000-0000-0000-000000000001','arq@obra.test',array[]::text[])$$,'22023');
select tst.falla($$select public.erp_equipo_reservar_invitacion('bbbbbbbb-0000-0000-0000-000000000002','arq@obra.test',array['Q1'])$$,'42501');
select tst.falla($$select public.erp_equipo_reservar_invitacion('aaaaaaaa-0000-0000-0000-000000000001','admin@a.test',array['P1'])$$,'22023');
select tst.igual((public.erp_equipo_reservar_invitacion('aaaaaaaa-0000-0000-0000-000000000001','  ARQ@obra.test ',array['P1','P1']))->>'email','arq@obra.test','correo normalizado');
select tst.falla($$select public.erp_equipo_reservar_invitacion('aaaaaaaa-0000-0000-0000-000000000001','arq@obra.test',array['P1'])$$,'P0001');
-- El administrador no puede cerrar invitaciones (solo el servidor) ni leer tablas nuevas.
select tst.falla($$select public.erp_equipo_cerrar_invitacion(gen_random_uuid(),'enviada')$$,'42501');
select tst.falla($$select * from erp_multi.proyecto_asignaciones$$,'42501');
select tst.falla($$select * from erp_control.invitaciones_equipo$$,'42501');
select tst.falla($$select erp_multi.proyecto_cifras('aaaaaaaa-0000-0000-0000-000000000001','P1')$$,'42501');
select tst.falla($$select erp_multi.puede_ver_proyecto('aaaaaaaa-0000-0000-0000-000000000001','P1')$$,'42501');
reset role;

-- 3. El servidor (service_role) marca la invitación como enviada.
select set_config('tst.inv',(select id::text from erp_control.invitaciones_equipo where email='arq@obra.test' and estado='reservada'),false);
set role service_role;
select tst.igual(public.erp_equipo_cerrar_invitacion(current_setting('tst.inv')::uuid,'enviada'),true,'cerrar invitación');
select tst.falla($$select public.erp_equipo_cerrar_invitacion(current_setting('tst.inv')::uuid,'aceptada')$$,'22023');
reset role;

-- 4. Otra persona no puede aceptar la invitación ajena; el arquitecto sin MFA tampoco.
select tst.como('00000000-0000-0000-0000-0000000000a2');
set role authenticated;
select tst.igual((public.erp_portal_aceptar_invitaciones())->>'aceptadas','0','ajeno acepta 0');
select tst.igual(public.erp_portal_mis_proyectos(),'[]'::jsonb,'ajeno sin proyectos');
reset role;
select tst.como('00000000-0000-0000-0000-0000000000a1','aal1');
set role authenticated;
select tst.falla($$select public.erp_portal_aceptar_invitaciones()$$,'42501');
select tst.falla($$select public.erp_portal_mis_proyectos()$$,'42501');
reset role;

-- 5. El arquitecto con MFA acepta y ve solo su proyecto.
select tst.como('00000000-0000-0000-0000-0000000000a1');
set role authenticated;
select tst.igual((public.erp_portal_aceptar_invitaciones())->>'aceptadas','1','acepta 1');
select tst.igual(jsonb_array_length(public.erp_portal_mis_proyectos()),1,'un proyecto');
select tst.igual(public.erp_portal_mis_proyectos()->0->>'proyecto_id','P1','proyecto asignado');
select tst.igual(public.erp_portal_mis_proyectos()->0->>'empresa','Empresa A','nombre empresa');
select tst.falla($$select public.erp_portal_proyecto('aaaaaaaa-0000-0000-0000-000000000001','P2')$$,'42501');
select tst.falla($$select public.erp_portal_proyecto('bbbbbbbb-0000-0000-0000-000000000002','Q1')$$,'42501');
select tst.falla($$select public.erp_portal_proyecto('aaaaaaaa-0000-0000-0000-000000000001','NOEXISTE')$$,'42501');
-- Cifras: presupuesto 500 000; comprometido 85 000 (OC1 100 000 − 15 000 facturado); ejecutado 200 000;
-- pagado 15 000; por pagar 185 000; saldo 215 000; avance físico 30 %; financiero 40 %.
create temp table r as select public.erp_portal_proyecto('aaaaaaaa-0000-0000-0000-000000000001','P1') d;
select tst.igual((select (d->'cifras'->>'presupuesto')::numeric from r),500000::numeric,'presupuesto');
select tst.igual((select (d->'cifras'->>'comprometido')::numeric from r),85000::numeric,'comprometido');
select tst.igual((select (d->'cifras'->>'ejecutado')::numeric from r),200000::numeric,'ejecutado');
select tst.igual((select (d->'cifras'->>'pagado')::numeric from r),15000::numeric,'pagado');
select tst.igual((select (d->'cifras'->>'por_pagar')::numeric from r),185000::numeric,'por pagar');
select tst.igual((select (d->'cifras'->>'saldo')::numeric from r),215000::numeric,'saldo');
select tst.igual((select (d->'cifras'->>'avance_fisico')::numeric from r),30::numeric,'avance físico');
select tst.igual((select (d->'cifras'->>'avance_financiero')::numeric from r),40::numeric,'avance financiero');
select tst.igual((select jsonb_array_length(d->'ordenes_compra') from r),2,'OC sin borrador');
select tst.igual((select jsonb_array_length(d->'gastos') from r),2,'gastos sin anulados');
select tst.igual((select jsonb_array_length(d->'bitacora') from r),1,'bitácora');
select tst.igual((select position('BANCO-SECRETO' in d::text) from r),0,'no expone bancos');
-- No puede leer tablas del ERP directamente ni usar funciones de administrador.
select tst.igual((select count(*) from erp_multi.proyectos),0::bigint,'RLS proyectos');
select tst.igual((select count(*) from erp_multi.gastos),0::bigint,'RLS gastos');
select tst.falla($$select public.erp_equipo_listar('aaaaaaaa-0000-0000-0000-000000000001')$$,'42501');
select tst.falla($$select public.erp_equipo_asignar('aaaaaaaa-0000-0000-0000-000000000001','00000000-0000-0000-0000-0000000000a1','P2')$$,'42501');
select tst.falla($$select public.erp_equipo_reservar_invitacion('aaaaaaaa-0000-0000-0000-000000000001','x@obra.test',array['P2'])$$,'42501');
select tst.falla($$insert into erp_multi.proyecto_asignaciones(empresa_id,proyecto_id,usuario_id,asignado_por) values('aaaaaaaa-0000-0000-0000-000000000001','P2','00000000-0000-0000-0000-0000000000a1','00000000-0000-0000-0000-0000000000a1')$$,'42501');
select tst.falla($$update erp_saas.membresias set rol='admin'$$,null);
reset role;
select tst.igual((select rol from erp_saas.membresias where usuario_id='00000000-0000-0000-0000-0000000000a1'),'proyectos','sigue proyectos');

-- 6. El administrador asigna P2, lista al equipo y luego revoca.
select tst.como('00000000-0000-0000-0000-00000000000a');
set role authenticated;
select public.erp_equipo_asignar('aaaaaaaa-0000-0000-0000-000000000001','00000000-0000-0000-0000-0000000000a1','P2');
select tst.igual(public.erp_equipo_asignar('aaaaaaaa-0000-0000-0000-000000000001','00000000-0000-0000-0000-0000000000a1','P2') is not null,true,'asignar idempotente');
select tst.falla($$select public.erp_equipo_asignar('aaaaaaaa-0000-0000-0000-000000000001','00000000-0000-0000-0000-0000000000a2','P2')$$,'22023');
select tst.igual(jsonb_array_length((public.erp_equipo_listar('aaaaaaaa-0000-0000-0000-000000000001'))->'miembros'->0->'asignaciones'),2,'dos asignaciones');
reset role;
select tst.como('00000000-0000-0000-0000-0000000000a1');
set role authenticated;
select tst.igual(jsonb_array_length(public.erp_portal_mis_proyectos()),2,'ve dos');
reset role;
-- El administrador de B no puede revocar asignaciones de A.
select set_config('tst.asig',(select id::text from erp_multi.proyecto_asignaciones where proyecto_id='P2' and activa limit 1),false);
select tst.como('00000000-0000-0000-0000-00000000000b');
set role authenticated;
select tst.falla($$select public.erp_equipo_revocar(current_setting('tst.asig')::uuid)$$,'42501');
reset role;
select tst.como('00000000-0000-0000-0000-00000000000a');
set role authenticated;
select tst.igual(public.erp_equipo_revocar(current_setting('tst.asig')::uuid),true,'revocar');
select tst.igual(public.erp_equipo_revocar(current_setting('tst.asig')::uuid),false,'revocar dos veces');
reset role;
select tst.como('00000000-0000-0000-0000-0000000000a1');
set role authenticated;
select tst.falla($$select public.erp_portal_proyecto('aaaaaaaa-0000-0000-0000-000000000001','P2')$$,'42501');
reset role;

-- 7. Plan sin el módulo de proyectos: no ve nada aunque tenga asignación.
update erp_saas.suscripciones set plan_codigo='basico' where empresa_id='aaaaaaaa-0000-0000-0000-000000000001';
set role authenticated;
select tst.igual(public.erp_portal_mis_proyectos(),'[]'::jsonb,'plan sin proyectos');
select tst.falla($$select public.erp_portal_proyecto('aaaaaaaa-0000-0000-0000-000000000001','P1')$$,'42501');
reset role;
update erp_saas.suscripciones set plan_codigo='profesional' where empresa_id='aaaaaaaa-0000-0000-0000-000000000001';

-- 8. Sesión vencida o rol deshabilitado: sin acceso.
update auth.sessions set not_after=now()-interval '1 minute' where user_id='00000000-0000-0000-0000-0000000000a1';
set role authenticated;
select tst.falla($$select public.erp_portal_proyecto('aaaaaaaa-0000-0000-0000-000000000001','P1')$$,'42501');
reset role;
update auth.sessions set not_after=null where user_id='00000000-0000-0000-0000-0000000000a1';
update erp_saas.roles_catalogo set habilitado=false where clave='proyectos';
set role authenticated;
select tst.falla($$select public.erp_portal_proyecto('aaaaaaaa-0000-0000-0000-000000000001','P1')$$,'42501');
reset role;
update erp_saas.roles_catalogo set habilitado=true where clave='proyectos';
set role authenticated;
select tst.igual((public.erp_portal_proyecto('aaaaaaaa-0000-0000-0000-000000000001','P1'))->'proyecto'->>'id','P1','vuelve a ver P1');
reset role;

-- 9. Desactivar al integrante revoca todo.
select tst.como('00000000-0000-0000-0000-00000000000a');
set role authenticated;
select tst.igual(public.erp_equipo_desactivar('aaaaaaaa-0000-0000-0000-000000000001','00000000-0000-0000-0000-0000000000a1'),true,'desactivar');
select tst.igual(public.erp_equipo_desactivar('aaaaaaaa-0000-0000-0000-000000000001','00000000-0000-0000-0000-00000000000a'),false,'no desactiva admins');
reset role;
select tst.como('00000000-0000-0000-0000-0000000000a1');
set role authenticated;
select tst.igual(public.erp_portal_mis_proyectos(),'[]'::jsonb,'desactivado sin proyectos');
reset role;
select tst.igual((select count(*) from erp_multi.proyecto_asignaciones where activa),0::bigint,'sin asignaciones activas');
select tst.igual((select activa from erp_saas.membresias where empresa_id='aaaaaaaa-0000-0000-0000-000000000001' and usuario_id='00000000-0000-0000-0000-00000000000a'),true,'admin intacto');

-- 10. Invitación vencida no se acepta.
insert into erp_control.invitaciones_equipo(empresa_id,email,proyectos,estado,creado_por,expira_en) values('aaaaaaaa-0000-0000-0000-000000000001','otro@obra.test','{P1}','enviada','00000000-0000-0000-0000-00000000000a',now()-interval '1 minute');
select tst.como('00000000-0000-0000-0000-0000000000a2');
set role authenticated;
select tst.igual((public.erp_portal_aceptar_invitaciones())->>'aceptadas','0','vencida no se acepta');
reset role;

\o
\echo 'PORTAL ARQUITECTOS: TODAS LAS PRUEBAS PASARON'
