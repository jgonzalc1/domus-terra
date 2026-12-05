CREATE OR REPLACE FUNCTION erp_control.snapshot()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 perform erp_control.assert_operador();
 return jsonb_build_object(
 'fecha',now(),
 'resumen',jsonb_build_object(
 'empresas',(select count(*) from erp_saas.empresas),
 'empresas_activas',(select count(*) from erp_saas.empresas where activa),
 'usuarios',(select count(distinct usuario_id) from erp_saas.membresias),
 'membresias_activas',(select count(*) from erp_saas.membresias where activa),
 'suscripciones_activas',(select count(*) from erp_saas.suscripciones where estado='activa' and inicio_periodo<=now() and fin_periodo>now()),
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
 (select count(*) from erp_saas.suscripciones s where s.plan_codigo=p.codigo and s.estado='activa' and s.inicio_periodo<=now() and s.fin_periodo>now()) as activas,
 coalesce((select jsonb_agg(pm.modulo_codigo order by pm.modulo_codigo) from erp_saas.plan_modulos pm where pm.plan_codigo=p.codigo),'[]'::jsonb) as modulos
 from erp_saas.planes p) x),'[]'::jsonb),
 'suscripciones',coalesce((select jsonb_agg(to_jsonb(x) order by x.empresa,x.inicio_periodo desc) from (
 select s.id,s.empresa_id,e.nombre as empresa,s.plan_codigo,s.estado,s.precio_mensual_acordado,s.moneda,s.inicio_periodo,s.fin_periodo
 from erp_saas.suscripciones s join erp_saas.empresas e on e.id=s.empresa_id order by s.inicio_periodo desc,s.id limit 1000) x),'[]'::jsonb),
 'ingresos_recurrentes_teoricos',coalesce((select jsonb_agg(to_jsonb(x)) from (
 select moneda,sum(precio_mensual_acordado) as importe from erp_saas.suscripciones where estado='activa' and inicio_periodo<=now() and fin_periodo>now() group by moneda) x),'[]'::jsonb),
 'auditoria',coalesce((select jsonb_agg(to_jsonb(x) order by x.id desc) from (select id,actor,accion,objetivo,creado_en from erp_control.auditoria order by id desc limit 50) x),'[]'::jsonb)
 );
end $function$
;
