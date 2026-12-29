-- Pruebas gratuitas de 30 días: creación, aislamiento, permisos, activación, vencimiento, prórroga y no conversión.
\set ON_ERROR_STOP 1
set client_min_messages=notice;
create schema t; grant usage on schema t to public;
create function t.entrar(u uuid,aal text default 'aal2',seg integer default 0) returns void language plpgsql as $$ begin
 perform set_config('request.jwt.claims',json_build_object('sub',u,'role','authenticated','aal',aal,'session_id',replace(u::text,'-8000-','-9000-'),
  'amr',json_build_array(json_build_object('method','totp','timestamp',floor(extract(epoch from clock_timestamp()))::bigint-seg)))::text,false); end $$;
create function t.ok(c boolean,m text) returns void language plpgsql as $$ begin if c is distinct from true then raise exception 'FALLÓ: %',m;end if;raise notice 'ok  %',m;end $$;
create function t.falla(q text,m text,patron text default '') returns void language plpgsql as $$ declare e text; begin
 begin execute q; exception when others then e:=sqlstate||' '||sqlerrm; end;
 if e is null then raise exception 'FALLÓ (se permitió): %',m;end if;
 if e!~*patron then raise exception 'FALLÓ (error inesperado): % → %',m,e;end if;raise notice 'ok  % → %',m,e;end $$;
create function t.n(q text) returns bigint language plpgsql as $$ declare r bigint; begin execute q into r; return r; end $$;
create function t.usuario(u uuid,correo text) returns void language sql as $$
 insert into auth.users(id,email,email_confirmed_at) values(u,correo,now());
 insert into auth.mfa_factors(user_id,factor_type,status) values(u,'totp','verified');
 insert into auth.sessions(id,user_id) values(replace(u::text,'-8000-','-9000-')::uuid,u) $$;
grant execute on all functions in schema t to public;

\set op '''00000000-0000-4000-8000-000000000001'''
\set demo '''00000000-0000-4000-8000-0000000000d1'''
\set cli '''00000000-0000-4000-8000-0000000000c1'''
\set intr '''00000000-0000-4000-8000-0000000000e1'''
\set P1 '''10000000-0000-4000-a000-000000000001'''
\set P2 '''10000000-0000-4000-a000-000000000002'''
\set OTRA '''30000000-0000-4000-a000-000000000001'''
\set REAL '''20000000-0000-4000-a000-000000000001'''

-- Preparación ficticia: documentos legales obligatorios, como en producción, y una empresa «real» con contabilidad.
insert into erp_control.legal_ediciones(codigo,version,titulo,contenido) select c,'prueba','Documento '||c,'Texto ficticio' from unnest(array['TC-001','PP-001','PS-001','PR-001','PSC-001']) c;
insert into erp_control.legal_vigentes(codigo,edicion_id) select codigo,id from erp_control.legal_ediciones where version='prueba';
update erp_control.legal_control set obligatorio=true where singleton;
select t.usuario(:cli,'cliente@ejemplo.test'),t.usuario(:intr,'intruso@ejemplo.test');
insert into erp_saas.empresas(id,nombre) values(:REAL,'Empresa real ficticia');
insert into erp_saas.membresias(empresa_id,usuario_id,rol,activa) values(:REAL,:cli,'admin',true);
insert into erp_saas.suscripciones(empresa_id,plan_codigo,estado,precio_mensual_acordado,inicio_periodo,fin_periodo) values(:REAL,'empresarial','activa',15,now()-interval '1 day',now()+interval '300 days');
insert into public.identidad_empresa(empresa_id,datos) values(:REAL,'{"nombreEmpresa":"Real"}');
insert into erp_multi.clientes(id,nombre,empresa_id) values('real_cli','Cliente confidencial',:REAL);
create temp table antes as select (select md5(coalesce(string_agg(x::text,'' order by x.id),'')) from erp_multi.clientes x where empresa_id=:REAL) c,(select md5(string_agg(x::text,'' order by x.id)) from erp_saas.suscripciones x where empresa_id=:REAL) s;
grant select on antes to public;

-- ===== 1. Creación: solo el operador con doble factor reciente =====
set role anon;
select t.falla(format('select public.erp_admin_crear_prueba(%L,%L,%L)',:P1,'Demo','x@ejemplo.test'),'anónimo no crea pruebas','permission denied');
select t.falla(format('select public.erp_prueba_activar(%L)',:P1),'anónimo no activa pruebas','permission denied');
select t.falla('select public.erp_admin_pruebas()','anónimo no lista pruebas','permission denied');
set role authenticated;
select t.entrar(:cli);
select t.falla(format('select public.erp_admin_crear_prueba(%L,%L,%L)',:P1,'Demo','x@ejemplo.test'),'un cliente no crea pruebas','42501');
select t.falla('select public.erp_admin_pruebas()','un cliente no lista pruebas','42501');
select t.falla('select * from erp_control.pruebas_gratuitas','la tabla de pruebas no es legible directamente','permission denied');
select t.entrar(:op,'aal1');
select t.falla(format('select public.erp_admin_crear_prueba(%L,%L,%L)',:P1,'Demo','x@ejemplo.test'),'operador sin doble factor no crea','42501');
select t.entrar(:op,'aal2',900);
select t.falla(format('select public.erp_admin_crear_prueba(%L,%L,%L)',:P1,'Demo','x@ejemplo.test'),'operador sin código reciente no crea','42501.*reciente');
select t.entrar(:op);
select t.falla(format('select public.erp_admin_crear_prueba(%L,%L,%L)',:P1,'Demo','INFO@domusterragt.com'),'el correo del operador no puede ser prueba','operador');
select t.ok((public.erp_admin_crear_prueba(:P1,'Oficina Demo','Demo@Ejemplo.test')->>'confirmada')::boolean=false,'operador crea la prueba');
select t.falla(format('select public.erp_admin_crear_prueba(%L,%L,%L)',:P2,'Otra demo','demo@ejemplo.test'),'no se duplican pruebas por correo','23505');
select t.falla(format('select public.erp_admin_crear_prueba(%L,%L,%L)',:P2,'oficina demo','otro@ejemplo.test'),'no se duplican nombres de empresa','23505');
select t.ok(public.erp_admin_pruebas()->0->>'estado'='sin_cuenta','aparece como invitación pendiente');
reset role;
select t.ok((select plan='empresarial' and precio=0 and dias=30 and estado_inicial='prueba' from erp_control.altas_pendientes where id=:P1),'plan Empresarial, cuota Q0, 30 días, estado prueba');
select t.ok(not exists(select 1 from erp_saas.empresas where id=:P1),'no se crea la empresa antes de activar');

-- ===== 2. Invitación =====
set role authenticated; select t.entrar(:op);
select t.ok(r->>'estado'='enviar' and r->>'tipo'='prueba' and r->>'email'='demo@ejemplo.test','reserva la invitación con correo de prueba') from (select public.erp_admin_reservar_invitacion(:P1) r) x;
select t.falla(format('select public.erp_admin_reservar_invitacion(%L)',:P1),'límite de un correo cada 10 minutos','Límite');
reset role;
update erp_control.altas_pendientes set ultimo_intento=now()-interval '11 minutes' where id=:P1;
insert into auth.users(id,email) values(:demo,'demo@ejemplo.test'); insert into auth.sessions(id,user_id) values('00000000-0000-4000-9000-0000000000d1',:demo);
set role authenticated;
select t.ok(r->>'estado'='enviar' and (r->>'cuenta_existente')::boolean,'un enlace vencido se puede reenviar') from (select public.erp_admin_reservar_invitacion(:P1) r) x;
reset role; update auth.users set email_confirmed_at=now() where id=:demo; update erp_control.altas_pendientes set ultimo_intento=null where id=:P1;
set role authenticated;
select t.ok(r->>'estado'='continuar','con el correo confirmado se envía «continuar»') from (select public.erp_admin_reservar_invitacion(:P1) r) x;

-- ===== 3. Activación por la propia persona =====
select t.entrar(:demo,'aal1');
select t.falla(format('select public.erp_prueba_activar(%L)',:P1),'no se activa sin doble factor en la sesión','42501');
select t.entrar(:demo);
select t.falla(format('select public.erp_prueba_activar(%L)',:P1),'no se activa sin autenticador verificado','autenticador');
reset role; insert into auth.mfa_factors(user_id,factor_type,status) values(:demo,'totp','verified'); set role authenticated;
select t.falla(format('select public.erp_prueba_activar(%L)',:P1),'no se activa sin aceptar los documentos legales','documentos legales');
select t.ok(jsonb_array_length(public.erp_pruebas_por_activar())=1 and (public.erp_pruebas_por_activar()->0->>'dias')::int=30,'la persona ve su prueba por activar');
select t.entrar(:intr);
select t.ok(public.erp_pruebas_por_activar()='[]'::jsonb,'otra persona no ve la prueba');
select t.falla(format('select public.erp_prueba_activar(%L)',:P1),'otra persona no puede activarla','42501');
select t.falla(format('select public.erp_prueba_activar(%L)',gen_random_uuid()),'un id inexistente no revela información','42501');
select t.entrar(:demo);
select public.erp_legal_aceptar(:P1,(select array_agg((d->>'id')::uuid) from jsonb_array_elements(public.erp_legal_pendientes()->'documentos') d),true);
select t.ok((r->>'dias_restantes')::int=30 and not (r->>'vencida')::boolean and r->>'empresa_id'=:P1,'activa su prueba: 30 días restantes') from (select public.erp_prueba_activar(:P1) r) x;
create temp table fin1 as select public.erp_prueba_activar(:P1)->>'fin' f;
select t.ok((select f from fin1)=(public.erp_plan_contexto(:P1)->'prueba'->>'fin'),'reintentar la activación no cambia las fechas');
reset role;
select t.ok((select count(*)=1 from erp_saas.membresias where usuario_id=:demo) and (select rol='admin' and activa from erp_saas.membresias where usuario_id=:demo and empresa_id=:P1),'única membresía: Administrador de su empresa');
select t.ok(not exists(select 1 from erp_control.operadores where usuario_id=:demo),'no es operador de la plataforma');
select t.ok((select estado='prueba' and precio_mensual_acordado=0 and proveedor_pago is null and referencia_externa is null and plan_codigo='empresarial' from erp_saas.suscripciones where empresa_id=:P1),'suscripción de prueba, Q0, sin proveedor de pago');
select t.ok((select (fin_periodo at time zone 'America/Guatemala')::date-(inicio_periodo at time zone 'America/Guatemala')::date=30 and to_char(fin_periodo at time zone 'America/Guatemala','HH24:MI:SS')='23:59:59' from erp_saas.suscripciones where empresa_id=:P1),'vence 30 días calendario después, al final del día en Guatemala');
select t.ok(not exists(select 1 from erp_control.recurrente_ciclo r join erp_saas.suscripciones s on s.id=r.suscripcion_id where s.empresa_id=:P1),'sin ciclo de cobro ni renovación en Recurrente');
select t.ok((select count(*)=1 from erp_control.auditoria where accion='activar_prueba' and objetivo=:P1),'activación registrada una sola vez en auditoría');

-- ===== 4. Todos los módulos del plan =====
set role authenticated; select t.entrar(:demo);
select t.ok((c->>'vigente')::boolean and c->>'plan'='empresarial' and jsonb_array_length(c->'modulos')=17,'los 17 módulos del plan Empresarial habilitados') from (select public.erp_plan_contexto(:P1) c) x;
\ir modulos.sql

-- ===== 5. Aislamiento entre empresas (todas las tablas) =====
reset role;
create function t.aislamiento(emp uuid) returns text language plpgsql as $$ declare r record; n bigint; v integer:=0; begin
 for r in select table_schema s,table_name x from information_schema.columns c where column_name='empresa_id' and table_schema in('erp_multi','public') and has_table_privilege('authenticated',format('%I.%I',table_schema,table_name),'select')
  and exists(select 1 from pg_class k join pg_namespace n on n.oid=k.relnamespace where n.nspname=c.table_schema and k.relname=c.table_name and k.relkind='r') loop
  execute format('select count(*) from %I.%I where empresa_id=$1',r.s,r.x) into n using emp; if n<>0 then raise exception 'FUGA en %.%: %',r.s,r.x,n;end if; v:=v+1; end loop; return v||' tablas'; end $$;
grant execute on function t.aislamiento(uuid) to public;
create function t.hay(emp uuid) returns bigint language plpgsql as $$ declare r record; n bigint; v bigint:=0; begin
 for r in select table_name x from information_schema.columns c where column_name='empresa_id' and table_schema='erp_multi' and exists(select 1 from pg_class k join pg_namespace s on s.oid=k.relnamespace where s.nspname='erp_multi' and k.relname=c.table_name and k.relkind='r') loop
  execute format('select count(*) from erp_multi.%I where empresa_id=$1',r.x) into n using emp; v:=v+n; end loop; return v; end $$;
-- Otra empresa con datos en las mismas tablas (copia de los registros ficticios).
insert into erp_saas.empresas(id,nombre) values(:OTRA,'Otra empresa ficticia');
select set_config('request.jwt.claims','',false);
insert into public.identidad_empresa(empresa_id,datos) values(:OTRA,'{}');
set session_replication_role=replica;
do $$ declare r record; begin for r in select c.table_name x,string_agg(quote_ident(c.column_name),',') cols,string_agg(case when c.column_name='empresa_id' then quote_literal('30000000-0000-4000-a000-000000000001')||'::uuid' else quote_ident(c.column_name) end,',') v
 from information_schema.columns c join pg_class k on k.relname=c.table_name and k.relnamespace='erp_multi'::regnamespace and k.relkind='r' where c.table_schema='erp_multi' and c.is_generated='NEVER' and c.is_identity='NO'
  and exists(select 1 from information_schema.columns e where e.table_schema='erp_multi' and e.table_name=c.table_name and e.column_name='empresa_id') group by 1 loop
 execute format('insert into erp_multi.%I(%s) select %s from erp_multi.%I where empresa_id=%L',r.x,r.cols,r.v,r.x,'10000000-0000-4000-a000-000000000001'); end loop; end $$;
set session_replication_role=default;
select t.ok(t.hay(:OTRA)>40,'la otra empresa tiene datos en las mismas tablas: '||t.hay(:OTRA));
set role authenticated; select t.entrar(:demo);
select t.ok(t.aislamiento(:OTRA) like '%tablas','la prueba no lee ningún dato de una empresa con todos los módulos cargados: '||t.aislamiento(:OTRA));
select t.ok(t.aislamiento(:REAL) like '%tablas','la prueba no lee ningún dato de otra empresa: '||t.aislamiento(:REAL));
select t.falla(format($q$insert into erp_multi.clientes(id,nombre,empresa_id) values('x1','Intruso',%L)$q$,:REAL),'no escribe en otra empresa','42501');
update erp_multi.clientes set nombre='alterado' where empresa_id=:REAL; delete from erp_multi.clientes where empresa_id=:REAL;
select t.falla(format($q$update erp_multi.clientes set empresa_id=%L where empresa_id=%L$q$,:REAL,:P1),'no traslada registros a otra empresa');
select t.falla(format('select public.erp_plan_contexto(%L)',:REAL),'no consulta el plan de otra empresa','42501');
select t.falla(format('select erp_multi.erp_backup_snapshot(%L,%L)',:demo,:REAL),'no exporta el respaldo de otra empresa');
select t.entrar(:cli);
select t.ok(t.aislamiento(:P1) like '%tablas','otro cliente no lee datos de la prueba');
-- Sin permisos de plataforma: cada función administrativa rechaza a la cuenta de prueba.
select t.entrar(:demo);
select t.falla('select public.erp_admin_snapshot()','no ve el panel de Superadministración','42501');
select t.falla('select public.erp_admin_listar_altas()','no lista altas','42501');
select t.falla('select public.erp_admin_metricas()','no ve métricas globales','42501');
select t.falla('select public.erp_admin_solicitudes_comerciales()','no ve solicitudes comerciales','42501');
select t.falla(format('select public.erp_admin_prorrogar_prueba(%L,now(),30)',:P1),'no puede prorrogarse a sí misma','42501');
select t.falla(format('select public.erp_admin_vincular(%L,%L)',:REAL,'demo@ejemplo.test'),'no puede vincularse a otra empresa','42501');
select t.falla(format($q$insert into erp_saas.membresias(empresa_id,usuario_id,rol,activa) values(%L,%L,'admin',true)$q$,:REAL,:demo),'no puede insertar membresías','42501|permission');
select t.falla(format($q$update erp_saas.suscripciones set fin_periodo=now()+interval '9 years' where empresa_id=%L$q$,:P1),'no puede modificar su suscripción','42501|permission');
select t.falla(format('insert into erp_control.operadores(usuario_id) values(%L)',:demo),'no puede hacerse operador','42501|permission');
select t.entrar(:demo,'aal1');
select t.ok(t.n('select count(*) from erp_multi.clientes')=0,'sin segundo factor no lee sus datos');

-- ===== 6. Superadministración: renovar rechazado, prórroga vigente =====
select t.entrar(:op);
select t.ok(x->>'estado'='activa' and (x->>'dias_restantes')::int=30,'Superadministración muestra activa y 30 días') from (select public.erp_admin_pruebas()->0 x) y;
select t.falla(format('select public.erp_admin_renovar(%L,%L,%L,%L,30)',:P1,x->>'suscripcion_id','prueba',x->>'fin'),'«Renovar» no convierte la prueba en suscripción','Prorrogar') from (select public.erp_admin_pruebas()->0 x) y;
select t.falla(format('select public.erp_admin_prorrogar_prueba(%L,%L,91)',:P1,x->>'fin'),'prórroga limitada a 90 días','90') from (select public.erp_admin_pruebas()->0 x) y;
select t.falla(format('select public.erp_admin_prorrogar_prueba(%L,now(),10)',:P1),'rechaza prórroga sobre datos desactualizados','40001');
select t.ok((public.erp_admin_prorrogar_prueba(:P1,(x->>'fin')::timestamptz,10)->>'dias_restantes')::int=40,'prórroga vigente suma al vencimiento (30+10)') from (select public.erp_admin_pruebas()->0 x) y;

-- ===== 7. Vencimiento =====
reset role;
create temp table total as select t.hay(:P1) n; grant select on total to public;
select t.ok((select n>40 from total),'la prueba tiene datos cargados en los módulos: '||(select n from total));
update erp_saas.suscripciones set inicio_periodo=now()-interval '31 days',fin_periodo=now()+interval '2 seconds' where empresa_id=:P1;
set role authenticated; select t.entrar(:demo);
select t.ok(t.n('select count(*) from erp_multi.clientes')>0,'un instante antes de vencer sigue operando');
select pg_sleep(2.2);
select t.ok(not (c->>'vigente')::boolean and (c->'prueba'->>'vencida')::boolean and (c->'prueba'->>'dias_restantes')::int=0 and c->'modulos'='[]','al vencer: sin módulos y marcada como vencida, sin tareas manuales') from (select public.erp_plan_contexto(:P1) c) x;
select t.falla($q$insert into erp_multi.clientes(id,nombre,empresa_id) values('v1','x','10000000-0000-4000-a000-000000000001')$q$,'vencida: no crea registros','42501');
select t.falla($q$update public.identidad_empresa set datos='{}' where empresa_id='10000000-0000-4000-a000-000000000001'$q$,'vencida: no cambia configuración','42501');
reset role;
create function t.lectura(emp uuid) returns bigint language plpgsql as $$ declare r record; n bigint; v bigint:=0; begin
 for r in select distinct tablename x from pg_policies where schemaname='erp_multi' and policyname='dt_plan_lectura' loop execute format('select count(*) from erp_multi.%I where empresa_id=$1',r.x) into n using emp; v:=v+n; end loop; return v; end $$;
grant execute on function t.lectura(uuid) to public;
set role authenticated;
select t.ok(t.lectura(:P1)=0,'vencida: no lee datos de ningún módulo');
select t.falla(format('select public.erp_documento_reservar_envio(%L,%L,%L)',:P1,'cotizacion','cot1'),'vencida: no envía documentos por correo','42501.*venció');
reset role;
select t.ok(t.hay(:P1)=(select n from total),'vencida: se conservan todos los registros');
select t.ok((select estado='prueba' and precio_mensual_acordado=0 and proveedor_pago is null from erp_saas.suscripciones where empresa_id=:P1) and (select count(*)=1 from erp_saas.suscripciones where empresa_id=:P1),'vencida: no se convierte en cliente de pago');
select erp_control.recurrente_revisar_vencimientos();
select t.ok((select estado='prueba' from erp_saas.suscripciones where empresa_id=:P1),'la tarea automática de cobros no toca la prueba');

-- ===== 8. Reactivación por prórroga, suspensión y cancelación =====
set role authenticated; select t.entrar(:op);
select t.ok(x->>'estado'='vencida','Superadministración la muestra vencida') from (select public.erp_admin_pruebas()->0 x) y;
select t.ok((r->>'dias_restantes')::int=15,'reactivar vencida: 15 días desde hoy') from (select public.erp_admin_prorrogar_prueba(:P1,(x->>'fin')::timestamptz,15) r from (select public.erp_admin_pruebas()->0 x) y) z;
select t.entrar(:demo);
select t.ok(t.lectura(:P1)>0,'tras prorrogar recupera sus datos');
insert into erp_multi.clientes(id,nombre,empresa_id) values('v2','Tras prórroga',:P1);
select t.entrar(:op);
select public.erp_admin_cambiar('empresa_activa',:P1,null,'{"activa":true}','{"activa":false}');
select t.ok(public.erp_admin_pruebas()->0->>'estado'='suspendida','se puede suspender');
select t.entrar(:demo); select t.ok(t.lectura(:P1)=0,'suspendida: sin acceso'); select t.entrar(:op);
select public.erp_admin_cambiar('empresa_activa',:P1,null,'{"activa":false}','{"activa":true}');
select public.erp_admin_crear_prueba(:P2,'Segunda demo','segunda@ejemplo.test');
select public.erp_admin_cancelar_alta(:P2);
select t.ok((select x->>'estado' from jsonb_array_elements(public.erp_admin_pruebas()) x where x->>'id'=:P2)='cancelada','una prueba sin activar se puede cancelar');
select t.ok(public.erp_admin_crear_prueba('10000000-0000-4000-a000-000000000003','Segunda demo','segunda@ejemplo.test') is not null,'y volver a crear con el mismo correo');

-- ===== 9. Lo existente no cambia =====
select t.entrar(:cli);
select t.ok((c->>'vigente')::boolean and jsonb_array_length(c->'modulos')=17 and c->'prueba'='null'::jsonb,'una empresa regular conserva su plan y no se marca como prueba') from (select public.erp_plan_contexto(:REAL) c) x;
insert into erp_multi.clientes(id,nombre,empresa_id) values('real2','Nuevo',:REAL); delete from erp_multi.clientes where id='real2';
reset role; select set_config('request.jwt.claims','',false);
select t.ok((select md5(coalesce(string_agg(x::text,'' order by x.id),'')) from erp_multi.clientes x where empresa_id=:REAL)=(select c from antes) and (select md5(string_agg(x::text,'' order by x.id)) from erp_saas.suscripciones x where empresa_id=:REAL)=(select s from antes),'los datos y la suscripción de la empresa real quedan intactos');
-- Vencida regular (no prueba): conserva el comportamiento actual de solo lectura; «Renovar» sigue funcionando.
update erp_saas.suscripciones set fin_periodo=now()-interval '1 minute' where empresa_id=:REAL;
set role authenticated; select t.entrar(:cli);
select t.ok(t.n('select count(*) from erp_multi.clientes')=1,'cliente regular vencido: sigue en solo lectura, como hoy');
select t.entrar(:op);
select t.ok(public.erp_admin_renovar(:REAL,(x->>'id')::uuid,'activa',(x->>'fin_periodo')::timestamptz,30)->>'estado'='activa','«Renovar» sigue igual para clientes regulares') from (select jsonb_array_elements(public.erp_admin_snapshot()->'suscripciones') x) y where x->>'empresa_id'=:REAL;
reset role;
select t.ok((select count(*)=5 from pg_proc p join pg_namespace n on n.oid=pronamespace where nspname='public' and proname in('erp_admin_crear_prueba','erp_admin_pruebas','erp_admin_prorrogar_prueba','erp_pruebas_por_activar','erp_prueba_activar') and not prosecdef and not has_function_privilege('anon',p.oid,'execute') and has_function_privilege('authenticated',p.oid,'execute')),'permisos de las funciones públicas nuevas');
select t.ok((select relrowsecurity from pg_class where oid='erp_control.pruebas_gratuitas'::regclass) and not has_table_privilege('authenticated','erp_control.pruebas_gratuitas','select'),'la tabla nueva tiene RLS y ningún permiso directo');
