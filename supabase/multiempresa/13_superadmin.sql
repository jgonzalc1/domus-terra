-- Domus Terra | fase inicial de superadministración.
-- Aplicar únicamente al proyecto de pruebas yiulhfouvwdlmtpfckhs primero.
begin;
create schema erp_control;
revoke all on schema erp_control from public, anon, authenticated;
grant usage on schema erp_control to authenticated;
create table erp_control.operadores (
 usuario_id uuid primary key references auth.users(id) on delete restrict,
 activo boolean not null default true,
 creado_en timestamptz not null default now()
);
create table erp_control.auditoria (
 id bigint generated always as identity primary key,
 actor uuid not null,
 accion text not null,
 objetivo text not null,
 antes jsonb not null,
 despues jsonb not null,
 creado_en timestamptz not null default now()
);
alter table erp_control.operadores enable row level security;
alter table erp_control.auditoria enable row level security;
revoke all on all tables in schema erp_control from public, anon, authenticated;
revoke all on all sequences in schema erp_control from public, anon, authenticated;

create function erp_control.assert_operador() returns uuid
language plpgsql stable security definer set search_path = '' as $$
declare actor uuid := auth.uid();
begin
 if actor is null or coalesce(auth.jwt()->>'aal','') <> 'aal2'
 or not exists(select 1 from erp_control.operadores o where o.usuario_id=actor and o.activo)
 or not exists(select 1 from auth.sessions s where s.user_id=actor and s.id::text=auth.jwt()->>'session_id' and (s.not_after is null or s.not_after>now()))
 then raise exception 'Acceso administrativo no autorizado' using errcode='42501'; end if;
 return actor;
end $$;
revoke all on function erp_control.assert_operador() from public, anon, authenticated;

create function erp_control.snapshot() returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
 perform erp_control.assert_operador();
 return jsonb_build_object(
 'fecha',now(),
 'resumen',jsonb_build_object(
 'empresas',(select count(*) from erp_saas.empresas),
 'empresas_activas',(select count(*) from erp_saas.empresas where activa),
 'usuarios',(select count(distinct usuario_id) from erp_saas.membresias),
 'membresias_activas',(select count(*) from erp_saas.membresias where activa),
 'suscripciones_activas',(select count(*) from erp_saas.suscripciones where estado='activa'),
 'usuarios_acceso_7d',(select count(*) from auth.users u where u.last_sign_in_at>=now()-interval '7 days' and exists(select 1 from erp_saas.membresias m where m.usuario_id=u.id))
 ),
 'empresas',coalesce((select jsonb_agg(to_jsonb(x) order by x.nombre) from (
 select e.id,e.nombre,e.activa,e.creada_en,
 (select count(*) from erp_saas.membresias m where m.empresa_id=e.id and m.activa) as miembros_activos,
 (select max(u.last_sign_in_at) from erp_saas.membresias m join auth.users u on u.id=m.usuario_id where m.empresa_id=e.id and m.activa) as ultimo_acceso_miembro,
 (select count(*) from erp_multi.cotizaciones q where q.empresa_id=e.id) as cotizaciones,
 (select count(*) from erp_multi.diario_contable d where d.empresa_id=e.id) as asientos
 from erp_saas.empresas e order by e.nombre,e.id limit 500) x),'[]'::jsonb),
 'usuarios',coalesce((select jsonb_agg(to_jsonb(x) order by x.email,x.empresa) from (
 select m.empresa_id,e.nombre as empresa,m.usuario_id,u.email,m.rol,m.activa,u.last_sign_in_at,
 exists(select 1 from auth.mfa_factors f where f.user_id=u.id and f.status::text='verified') as mfa
 from erp_saas.membresias m join erp_saas.empresas e on e.id=m.empresa_id join auth.users u on u.id=m.usuario_id
 order by u.email,e.nombre,m.empresa_id limit 1000) x),'[]'::jsonb),
 'planes',coalesce((select jsonb_agg(to_jsonb(x) order by x.nombre) from (
 select p.codigo,p.nombre,p.precio_mensual,p.moneda,p.publicado,
 (select count(*) from erp_saas.suscripciones s where s.plan_codigo=p.codigo and s.estado='activa') as activas,
 coalesce((select jsonb_agg(pm.modulo_codigo order by pm.modulo_codigo) from erp_saas.plan_modulos pm where pm.plan_codigo=p.codigo),'[]'::jsonb) as modulos
 from erp_saas.planes p) x),'[]'::jsonb),
 'suscripciones',coalesce((select jsonb_agg(to_jsonb(x) order by x.empresa,x.inicio_periodo desc) from (
 select s.id,s.empresa_id,e.nombre as empresa,s.plan_codigo,s.estado,s.precio_mensual_acordado,s.moneda,s.inicio_periodo,s.fin_periodo
 from erp_saas.suscripciones s join erp_saas.empresas e on e.id=s.empresa_id order by s.inicio_periodo desc,s.id limit 1000) x),'[]'::jsonb),
 'ingresos_recurrentes_teoricos',coalesce((select jsonb_agg(to_jsonb(x)) from (
 select moneda,sum(precio_mensual_acordado) as importe from erp_saas.suscripciones where estado='activa' group by moneda) x),'[]'::jsonb),
 'auditoria',coalesce((select jsonb_agg(to_jsonb(x) order by x.id desc) from (select id,actor,accion,objetivo,creado_en from erp_control.auditoria order by id desc limit 50) x),'[]'::jsonb)
 );
end $$;
revoke all on function erp_control.snapshot() from public, anon, authenticated;
grant execute on function erp_control.snapshot() to authenticated;

-- Operaciones limitadas, reversibles, con control optimista de la versión y auditoría.
-- No existe ningún RPC para autoasignarse operador ni para consultar documentos de clientes.
create function erp_control.cambiar(p_accion text,p_objetivo uuid,p_empresa uuid,p_esperado jsonb,p_nuevo jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare actor uuid := erp_control.assert_operador(); anterior jsonb; posterior jsonb;
begin
 if p_objetivo is null or jsonb_typeof(p_esperado) is distinct from 'object' or jsonb_typeof(p_nuevo) is distinct from 'object' then raise exception 'Solicitud inválida' using errcode='22023'; end if;
 case p_accion
 when 'empresa_activa' then
   if p_empresa is not null or jsonb_typeof(p_nuevo->'activa') is distinct from 'boolean' then raise exception 'Estado inválido'; end if;
   select jsonb_build_object('activa',e.activa) into anterior from erp_saas.empresas e where e.id=p_objetivo for update;
   if anterior is distinct from p_esperado then raise exception 'Registro cambió; actualice el panel' using errcode='40001'; end if;
   update erp_saas.empresas set activa=(p_nuevo->>'activa')::boolean where id=p_objetivo returning jsonb_build_object('activa',activa) into posterior;
 when 'membresia_activa' then
   if p_empresa is null or jsonb_typeof(p_nuevo->'activa') is distinct from 'boolean' then raise exception 'Estado inválido'; end if;
   select jsonb_build_object('activa',m.activa) into anterior from erp_saas.membresias m where m.empresa_id=p_empresa and m.usuario_id=p_objetivo for update;
   if anterior is distinct from p_esperado then raise exception 'Registro cambió; actualice el panel' using errcode='40001'; end if;
   update erp_saas.membresias set activa=(p_nuevo->>'activa')::boolean where empresa_id=p_empresa and usuario_id=p_objetivo returning jsonb_build_object('activa',activa) into posterior;
 when 'suscripcion_plan' then
   if p_empresa is null or jsonb_typeof(p_nuevo->'plan_codigo') is distinct from 'string' or jsonb_typeof(p_nuevo->'precio') is distinct from 'number'
      or (p_nuevo->>'precio')::numeric<0 or (p_nuevo->>'precio')::numeric>1000000 then raise exception 'Plan o precio inválido'; end if;
   select jsonb_build_object('plan_codigo',s.plan_codigo,'precio',s.precio_mensual_acordado,'moneda',s.moneda,'estado',s.estado) into anterior
    from erp_saas.suscripciones s where s.id=p_objetivo and s.empresa_id=p_empresa for update;
   if anterior is distinct from p_esperado then raise exception 'Registro cambió; actualice el panel' using errcode='40001'; end if;
   if anterior->>'estado'<>'activa' or not exists(select 1 from erp_saas.planes p where p.codigo=p_nuevo->>'plan_codigo' and p.publicado and p.moneda=anterior->>'moneda') then raise exception 'Plan no disponible o suscripción no activa'; end if;
   update erp_saas.suscripciones set plan_codigo=p_nuevo->>'plan_codigo',precio_mensual_acordado=(p_nuevo->>'precio')::numeric
   where id=p_objetivo and empresa_id=p_empresa returning jsonb_build_object('plan_codigo',plan_codigo,'precio',precio_mensual_acordado,'moneda',moneda,'estado',estado) into posterior;
 else raise exception 'Operación no autorizada' using errcode='42501';
 end case;
 if anterior is null or posterior is null then raise exception 'Registro inexistente'; end if;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues)
 values(actor,p_accion,case when p_empresa is null then p_objetivo::text else p_empresa::text||'/'||p_objetivo::text end,anterior,posterior);
 return posterior;
end $$;
revoke all on function erp_control.cambiar(text,uuid,uuid,jsonb,jsonb) from public, anon, authenticated;
grant execute on function erp_control.cambiar(text,uuid,uuid,jsonb,jsonb) to authenticated;

-- Solo wrappers SECURITY INVOKER expuestos al Data API. Los definer quedan en esquema privado.
create function public.erp_admin_snapshot() returns jsonb
language sql security invoker set search_path = '' as $$ select erp_control.snapshot(); $$;
create function public.erp_admin_cambiar(p_accion text,p_objetivo uuid,p_empresa uuid,p_esperado jsonb,p_nuevo jsonb) returns jsonb
language sql security invoker set search_path = '' as $$ select erp_control.cambiar(p_accion,p_objetivo,p_empresa,p_esperado,p_nuevo); $$;
revoke all on function public.erp_admin_snapshot() from public,anon,authenticated;
revoke all on function public.erp_admin_cambiar(text,uuid,uuid,jsonb,jsonb) from public,anon,authenticated;
grant execute on function public.erp_admin_snapshot() to authenticated;
grant execute on function public.erp_admin_cambiar(text,uuid,uuid,jsonb,jsonb) to authenticated;
commit;
