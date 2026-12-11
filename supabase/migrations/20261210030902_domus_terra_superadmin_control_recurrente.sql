-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210030902 · domus_terra_superadmin_control_recurrente
create function public.erp_admin_control_recurrente() returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
perform erp_control.assert_operador();
return jsonb_build_object(
'fecha',now(),
'activacion_habilitada',(select habilitada from erp_control.recurrente_activacion_control where singleton),
'planes_habilitados',(select count(*) from erp_control.recurrente_planes where habilitado),
'resumen',(select jsonb_build_object('activas',count(*) filter(where s.estado='activa' and s.inicio_periodo<=now() and s.fin_periodo>now() and e.activa),'gracia',count(*) filter(where s.estado='activa' and s.fin_periodo<=now() and s.fin_periodo+interval '5 days'>now() and e.activa),'suspendidas',count(*) filter(where s.estado='suspendida' or (not e.activa and s.estado<>'cancelada')),'canceladas',count(*) filter(where s.estado='cancelada')) from erp_saas.suscripciones s join erp_saas.empresas e on e.id=s.empresa_id where s.proveedor_pago='recurrente'),
'pagos',coalesce((select jsonb_agg(to_jsonb(x) order by x.confirmado_en desc) from (select sc.razon_social empresa,sc.plan,p.intent_id,p.importe_centavos,p.moneda,p.confirmado_en from erp_control.recurrente_pagos_confirmados p join erp_control.recurrente_checkout c on c.id=p.referencia join erp_control.solicitudes_comerciales sc on sc.id=c.solicitud_id order by p.confirmado_en desc limit 100)x),'[]'::jsonb),
'vencimientos',coalesce((select jsonb_agg(to_jsonb(x) order by x.fin_periodo) from (select e.nombre empresa,s.plan_codigo,s.estado,s.fin_periodo from erp_saas.suscripciones s join erp_saas.empresas e on e.id=s.empresa_id where s.proveedor_pago='recurrente' and s.estado in ('activa','vencida','suspendida') and s.fin_periodo<=now()+interval '30 days' order by s.fin_periodo limit 100)x),'[]'::jsonb),
'eventos',coalesce((select jsonb_agg(to_jsonb(x) order by x.recibido_en desc) from (select mensaje_id,evento,objeto_id,estado,recibido_en,importe_centavos,moneda from erp_control.recurrente_eventos order by recibido_en desc limit 100)x),'[]'::jsonb),
'pendientes',coalesce((select jsonb_agg(to_jsonb(x) order by x.recibido_en desc) from (select mensaje_id,evento,objeto_id,estado,recibido_en,importe_centavos,moneda from erp_control.recurrente_eventos where estado='pendiente_conciliacion' order by recibido_en desc limit 100)x),'[]'::jsonb),
'altas',coalesce((select jsonb_agg(to_jsonb(x) order by x.actualizado_en desc) from (select sc.razon_social empresa,sc.plan,a.estado,a.motivo,a.actualizado_en from erp_control.recurrente_activaciones a join erp_control.recurrente_checkout c on c.id=a.referencia join erp_control.solicitudes_comerciales sc on sc.id=c.solicitud_id order by a.actualizado_en desc limit 100)x),'[]'::jsonb),
'accesos',coalesce((select jsonb_agg(to_jsonb(x) order by x.empresa) from (select e.nombre empresa,e.id empresa_id,e.activa,s.estado,s.fin_periodo from erp_saas.empresas e join erp_saas.suscripciones s on s.empresa_id=e.id where s.proveedor_pago='recurrente' order by e.nombre limit 100)x),'[]'::jsonb),
'auditoria',coalesce((select jsonb_agg(to_jsonb(x) order by x.id desc) from (select id,actor,accion,objetivo,creado_en from erp_control.auditoria where accion ilike '%recurrente%' order by id desc limit 100)x),'[]'::jsonb));
end $$;
revoke all on function public.erp_admin_control_recurrente() from public,anon,authenticated;
grant execute on function public.erp_admin_control_recurrente() to authenticated;
