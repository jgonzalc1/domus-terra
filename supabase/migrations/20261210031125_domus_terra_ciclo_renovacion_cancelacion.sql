-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210031125 · domus_terra_ciclo_renovacion_cancelacion
create function public.erp_recurrente_renovar_verificado(p_externa text,p_intent text,p_inicio timestamptz,p_fin timestamptz,p_importe bigint,p_moneda text) returns text language plpgsql security definer set search_path='' as $$
declare c erp_control.recurrente_checkout%rowtype; v erp_control.recurrente_ciclo%rowtype; s erp_saas.suscripciones%rowtype;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'No autorizado' using errcode='42501';end if;
 select * into c from erp_control.recurrente_checkout where suscripcion_externa=p_externa and estado='confirmado' for update;
 if not found then return 'revision';end if;
 select * into v from erp_control.recurrente_ciclo where referencia=c.id for update;
 if not found or v.terminada_en is not null or v.cancelacion_programada is not null then return 'revision';end if;
 select * into s from erp_saas.suscripciones where id=v.suscripcion_id and proveedor_pago='recurrente' and referencia_externa=p_externa for update;
 if not found then return 'revision';end if;
 if exists(select 1 from erp_control.recurrente_renovaciones where intent_id=p_intent and referencia=c.id) then return 'duplicado';end if;
 if p_intent is null or p_intent !~ '^in_[A-Za-z0-9_-]+$' or exists(select 1 from erp_control.recurrente_pagos_confirmados where intent_id=p_intent) or p_importe is distinct from c.importe_centavos or p_moneda is distinct from c.moneda or p_inicio is distinct from s.fin_periodo or p_fin is null or p_fin<=now() or p_fin-p_inicio not between interval '28 days' and interval '31 days' or (s.estado<>'activa' and not (s.estado='suspendida' and v.suspension_mora)) then return 'revision';end if;
 insert into erp_control.recurrente_renovaciones(intent_id,referencia,inicio,fin,importe_centavos,moneda) values(p_intent,c.id,p_inicio,p_fin,p_importe,p_moneda) on conflict do nothing;
 if not found then return 'revision';end if;
 update erp_saas.suscripciones set inicio_periodo=p_inicio,fin_periodo=p_fin,estado='activa' where id=s.id;
 update erp_control.recurrente_ciclo set suspension_mora=false where referencia=c.id;
 insert into erp_control.recurrente_notificaciones(referencia,tipo,clave) values(c.id,'renovacion',p_intent) on conflict do nothing;
 if v.suspension_mora then insert into erp_control.recurrente_notificaciones(referencia,tipo,clave) values(c.id,'reactivacion',p_intent) on conflict do nothing;end if;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(c.usuario_id,'recurrente_renovacion',s.id::text,jsonb_build_object('fin',s.fin_periodo,'estado',s.estado),jsonb_build_object('fin',p_fin,'estado','activa','intent',p_intent));
 return 'renovada';
end $$;
revoke all on function public.erp_recurrente_renovar_verificado(text,text,timestamptz,timestamptz,bigint,text) from public,anon,authenticated;
grant execute on function public.erp_recurrente_renovar_verificado(text,text,timestamptz,timestamptz,bigint,text) to service_role;
create function public.erp_recurrente_cancelacion_verificada(p_externa text) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'No autorizado' using errcode='42501';end if;
 update erp_control.recurrente_ciclo v set cancelacion_programada=coalesce(v.cancelacion_programada,s.fin_periodo) from erp_saas.suscripciones s where s.id=v.suscripcion_id and s.proveedor_pago='recurrente' and s.referencia_externa=p_externa and v.terminada_en is null and s.fin_periodo is not null;
 return found;
end $$;
revoke all on function public.erp_recurrente_cancelacion_verificada(text) from public,anon,authenticated;
grant execute on function public.erp_recurrente_cancelacion_verificada(text) to service_role;
create function public.erp_recurrente_pago_fallido(p_externa text,p_intent text) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'No autorizado' using errcode='42501';end if;
 if p_intent is null or p_intent !~ '^in_[A-Za-z0-9_-]+$' then return false;end if;
 insert into erp_control.recurrente_notificaciones(referencia,tipo,clave) select c.id,'pago_rechazado',p_intent from erp_control.recurrente_checkout c join erp_control.recurrente_ciclo v on v.referencia=c.id where c.suscripcion_externa=p_externa and v.terminada_en is null on conflict do nothing;
 return found;
end $$;
revoke all on function public.erp_recurrente_pago_fallido(text,text) from public,anon,authenticated;
grant execute on function public.erp_recurrente_pago_fallido(text,text) to service_role;
