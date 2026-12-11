-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210031240 · domus_terra_activacion_periodo_verificado
alter table erp_control.recurrente_checkout add column periodo_inicio_verificado timestamptz, add column periodo_fin_verificado timestamptz;
create function public.erp_recurrente_vincular_periodo_inicial(p_ref uuid,p_checkout text,p_externa text,p_inicio timestamptz,p_fin timestamptz,p_precio text,p_email text) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'No autorizado' using errcode='42501';end if;
 if p_externa is null or p_externa !~ '^su_[A-Za-z0-9_-]+$' or p_inicio is null or p_fin is null or p_inicio>now() or p_fin<=now() or p_fin-p_inicio not between interval '27 days' and interval '32 days' then return false;end if;
 update erp_control.recurrente_checkout c set suscripcion_externa=p_externa,periodo_inicio_verificado=p_inicio,periodo_fin_verificado=p_fin
 from erp_control.solicitudes_comerciales s,erp_control.recurrente_pagos_confirmados p
 where c.id=p_ref and c.checkout_externo=p_checkout and c.estado='confirmado' and c.precio_externo=p_precio and s.id=c.solicitud_id and lower(s.email)=lower(p_email) and p.referencia=c.id and p.confirmado_en>=p_inicio-interval '1 day' and p.confirmado_en<p_fin and (c.suscripcion_externa is null or c.suscripcion_externa=p_externa) and (c.periodo_inicio_verificado is null or c.periodo_inicio_verificado=p_inicio) and (c.periodo_fin_verificado is null or c.periodo_fin_verificado=p_fin);
 return found;
end $$;
revoke all on function public.erp_recurrente_vincular_periodo_inicial(uuid,text,text,timestamptz,timestamptz,text,text) from public,anon,authenticated;
grant execute on function public.erp_recurrente_vincular_periodo_inicial(uuid,text,text,timestamptz,timestamptz,text,text) to service_role;
do $$ declare def text; nuevo text; begin
 select pg_get_functiondef('erp_control.recurrente_activar(uuid)'::regprocedure) into def;
 nuevo:=replace(def,'fin:=((p.confirmado_en at time zone ''America/Guatemala'')+interval ''1 month'') at time zone ''America/Guatemala'';','if c.periodo_inicio_verificado is null or c.periodo_fin_verificado is null then raise exception ''Periodo no verificado''; end if; fin:=c.periodo_fin_verificado;');
 nuevo:=replace(nuevo,'(fin-p.confirmado_en)','(fin-c.periodo_inicio_verificado)');
 nuevo:=replace(nuevo,'s.moneda,p.confirmado_en,fin,','s.moneda,c.periodo_inicio_verificado,fin,');
 if nuevo=def or position('s.moneda,c.periodo_inicio_verificado,fin,' in nuevo)=0 then raise exception 'No se pudo actualizar periodo';end if;
 execute nuevo;
end $$;
revoke all on function public.erp_recurrente_vincular_suscripcion(uuid,text,text) from service_role;
