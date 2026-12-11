-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210035101 · domus_terra_revision_vencimientos_recurrente
create function erp_control.recurrente_revisar_vencimientos() returns jsonb language plpgsql security definer set search_path='' as $$
declare r record; susp integer:=0; canc integer:=0;
begin
for r in select v.referencia,v.suscripcion_id,v.cancelacion_programada,v.terminada_en,s.fin_periodo,s.estado,c.usuario_id from erp_control.recurrente_ciclo v join erp_saas.suscripciones s on s.id=v.suscripcion_id join erp_control.recurrente_checkout c on c.id=v.referencia where s.proveedor_pago='recurrente' and s.referencia_externa=c.suscripcion_externa and v.terminada_en is null for update of v,s skip locked loop
 if r.cancelacion_programada<=now() then
 update erp_saas.suscripciones set estado='cancelada' where id=r.suscripcion_id;
 update erp_control.recurrente_ciclo set terminada_en=r.cancelacion_programada,exportacion_hasta=r.cancelacion_programada+interval '30 days',revision_retencion_desde=r.cancelacion_programada+interval '90 days',suspension_mora=false where referencia=r.referencia;
 insert into erp_control.recurrente_notificaciones(referencia,tipo,clave) values(r.referencia,'cancelacion',r.cancelacion_programada::text) on conflict do nothing;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(r.usuario_id,'recurrente_cancelacion',r.suscripcion_id::text,jsonb_build_object('estado',r.estado),jsonb_build_object('estado','cancelada','origen','sistema'));
 canc:=canc+1;
 elsif r.estado='activa' and r.fin_periodo+interval '5 days'<=now() then
 update erp_saas.suscripciones set estado='suspendida' where id=r.suscripcion_id;
 update erp_control.recurrente_ciclo set suspension_mora=true where referencia=r.referencia;
 insert into erp_control.recurrente_notificaciones(referencia,tipo,clave) values(r.referencia,'suspension',r.fin_periodo::text) on conflict do nothing;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(r.usuario_id,'recurrente_suspension_mora',r.suscripcion_id::text,jsonb_build_object('estado',r.estado),jsonb_build_object('estado','suspendida','origen','sistema'));
 susp:=susp+1;
 elsif r.estado='activa' and r.cancelacion_programada is null then
 if r.fin_periodo>now() and r.fin_periodo<=now()+interval '3 days' then insert into erp_control.recurrente_notificaciones(referencia,tipo,clave) values(r.referencia,'aviso_vencimiento',r.fin_periodo::text) on conflict do nothing;end if;
 if r.fin_periodo+interval '5 days'>now() and r.fin_periodo+interval '4 days'<=now() then insert into erp_control.recurrente_notificaciones(referencia,tipo,clave) values(r.referencia,'aviso_suspension',r.fin_periodo::text) on conflict do nothing;end if;
 end if;
end loop;
insert into erp_control.recurrente_notificaciones(referencia,tipo,clave) select referencia,'revision_retencion',terminada_en::text from erp_control.recurrente_ciclo where revision_retencion_desde<=now() on conflict do nothing;
return jsonb_build_object('suspendidas',susp,'canceladas',canc);
end $$;
revoke all on function erp_control.recurrente_revisar_vencimientos() from public,anon,authenticated,service_role;
do $$ declare d text; n text;begin
select pg_get_functiondef('erp_control.plan_contexto(uuid)'::regprocedure) into d;
n:=replace(d,'s.fin_periodo>now()','(s.fin_periodo>now() or (s.proveedor_pago=''recurrente'' and s.estado=''activa'' and s.fin_periodo+interval ''5 days''>now() and exists(select 1 from erp_control.recurrente_ciclo v where v.suscripcion_id=s.id and v.terminada_en is null and v.cancelacion_programada is null)))');
if n=d then raise exception 'No se pudo adaptar contexto';end if;execute n;
end $$;
