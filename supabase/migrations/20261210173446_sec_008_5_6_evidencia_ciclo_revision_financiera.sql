-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210173446 · sec_008_5_6_evidencia_ciclo_revision_financiera
do $m$ declare d text; a text; begin
select pg_get_functiondef('public.erp_recurrente_renovar_verificado(text,text,timestamptz,timestamptz,bigint,text)'::regprocedure) into d;
a:=' if exists(select 1 from erp_control.recurrente_renovaciones where intent_id=p_intent and referencia=c.id) then return ''duplicado'';end if;';
if strpos(d,a)=0 then raise exception 'Contrato inesperado';end if;
execute replace(d,a,' if exists(select 1 from erp_control.recurrente_renovaciones where intent_id=p_intent and referencia=c.id) then if exists(select 1 from erp_control.recurrente_renovaciones where intent_id=p_intent and referencia=c.id and inicio=p_inicio and fin=p_fin and importe_centavos=p_importe and moneda=p_moneda) then return ''duplicado'';else return ''revision'';end if;end if;');
end $m$;
create table erp_control.recurrente_revision_financiera(
 mensaje_id text primary key references erp_control.recurrente_eventos(mensaje_id),
 estado_proveedor text,
 motivo_proveedor text,
 intent_id text,
 registrado_en timestamptz not null default clock_timestamp(),
 constraint sec008_revision_estado check (estado_proveedor is null or estado_proveedor ~ '^[a-zA-Z0-9_-]{1,80}$'),
 constraint sec008_revision_motivo check (motivo_proveedor is null or motivo_proveedor ~ '^[a-zA-Z0-9_-]{1,80}$'),
 constraint sec008_revision_intent check (intent_id is null or intent_id ~ '^in_[a-zA-Z0-9_-]{1,197}$')
);
alter table erp_control.recurrente_revision_financiera enable row level security;
revoke all on erp_control.recurrente_revision_financiera from public,anon,authenticated,service_role;
create function public.erp_recurrente_registrar_revision(p_mensaje text,p_estado text,p_motivo text,p_intent text) returns boolean language plpgsql security definer set search_path='' as $$
declare e erp_control.recurrente_eventos%rowtype; v erp_control.recurrente_revision_financiera%rowtype;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'No autorizado' using errcode='42501';end if;
 select * into e from erp_control.recurrente_eventos where mensaje_id=p_mensaje and evento in ('refund.create','dispute.create','dispute.update','subscription.cancel','subscription.update','subscription.pause','subscription.unpause','subscription.reactivate','subscription.past_due','intent.failed','intent.canceled','intent.succeeded') for update;
 if not found then return false;end if;
 insert into erp_control.recurrente_revision_financiera(mensaje_id,estado_proveedor,motivo_proveedor,intent_id) values(p_mensaje,p_estado,p_motivo,p_intent) on conflict do nothing;
 if found then return true;end if;
 select * into v from erp_control.recurrente_revision_financiera where mensaje_id=p_mensaje;
 if row(v.estado_proveedor,v.motivo_proveedor,v.intent_id) is distinct from row(p_estado,p_motivo,p_intent) then raise exception 'Evidencia incompatible' using errcode='22023';end if;
 return true;
end $$;
revoke all on function public.erp_recurrente_registrar_revision(text,text,text,text) from public,anon,authenticated,service_role;
grant execute on function public.erp_recurrente_registrar_revision(text,text,text,text) to service_role;
create function public.erp_recurrente_estado_cancelacion(p_mensaje text,p_externa text,p_estado text,p_cancel_at timestamptz,p_ended_at timestamptz,p_fin timestamptz) returns text language plpgsql security definer set search_path='' as $$
declare c erp_control.recurrente_checkout%rowtype; v erp_control.recurrente_ciclo%rowtype; s erp_saas.suscripciones%rowtype; fecha timestamptz;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'No autorizado' using errcode='42501';end if;
 perform 1 from erp_control.recurrente_eventos where mensaje_id=p_mensaje and evento in ('subscription.cancel','subscription.update','subscription.reactivate','subscription.unpause') and objeto_id=p_externa for update;
 if not found then return 'revision';end if;
 select * into c from erp_control.recurrente_checkout where suscripcion_externa=p_externa and estado='confirmado' for update;
 if not found then return 'revision';end if;
 select * into v from erp_control.recurrente_ciclo where referencia=c.id for update;
 if not found or v.terminada_en is not null then return 'revision';end if;
 select * into s from erp_saas.suscripciones where id=v.suscripcion_id and proveedor_pago='recurrente' and referencia_externa=p_externa for update;
 if not found or p_fin is distinct from s.fin_periodo then return 'revision';end if;
 if p_estado='cancelled' and p_ended_at is not null and p_ended_at<=now() then fecha:=greatest(s.fin_periodo,p_ended_at);
 elsif p_estado='active' and p_ended_at is null and p_cancel_at is not null and p_cancel_at>=s.fin_periodo then fecha:=p_cancel_at;
 elsif p_estado='active' and p_ended_at is null and p_cancel_at is null then fecha:=null;
 else return 'revision';end if;
 if v.cancelacion_programada is distinct from fecha then
 update erp_control.recurrente_ciclo set cancelacion_programada=fecha where referencia=c.id;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(c.usuario_id,'recurrente_programacion_cancelacion',s.id::text,jsonb_build_object('cancelacion_programada',v.cancelacion_programada),jsonb_build_object('cancelacion_programada',fecha,'mensaje',p_mensaje));
 end if;
 update erp_control.recurrente_eventos set estado='conciliado' where mensaje_id=p_mensaje;
 return 'conciliado';
end $$;
revoke all on function public.erp_recurrente_estado_cancelacion(text,text,text,timestamptz,timestamptz,timestamptz) from public,anon,authenticated,service_role;
grant execute on function public.erp_recurrente_estado_cancelacion(text,text,text,timestamptz,timestamptz,timestamptz) to service_role;
revoke execute on function public.erp_recurrente_cancelacion_verificada(text) from public,anon,authenticated,service_role;
