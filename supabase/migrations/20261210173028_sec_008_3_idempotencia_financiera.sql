-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210173028 · sec_008_3_idempotencia_financiera
create or replace function public.erp_recurrente_registrar_evento(p_mensaje text,p_evento text,p_objeto text,p_suscripcion text,p_importe bigint,p_moneda text) returns boolean language plpgsql security definer set search_path='' as $$
declare e erp_control.recurrente_eventos%rowtype;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'No autorizado' using errcode='42501';end if;
 insert into erp_control.recurrente_eventos(mensaje_id,evento,objeto_id,suscripcion_externa,importe_centavos,moneda) values(p_mensaje,p_evento,p_objeto,p_suscripcion,p_importe,p_moneda) on conflict(mensaje_id) do nothing;
 if found then return true;end if;
 select * into e from erp_control.recurrente_eventos where mensaje_id=p_mensaje for update;
 if not found or row(e.evento,e.objeto_id,e.suscripcion_externa,e.importe_centavos,e.moneda) is distinct from row(p_evento,p_objeto,p_suscripcion,p_importe,p_moneda) then raise exception 'Identificador de evento con datos incompatibles' using errcode='22023';end if;
 return false;
end $$;
create or replace function erp_control.recurrente_intent_exclusivo() returns trigger language plpgsql security definer set search_path='' as $$
begin
 perform pg_advisory_xact_lock(hashtextextended(new.intent_id,824003));
 if tg_table_name='recurrente_pagos_confirmados' then
 if exists(select 1 from erp_control.recurrente_renovaciones where intent_id=new.intent_id) then raise exception 'Intent ya utilizado en renovación' using errcode='23505';end if;
 else
 if exists(select 1 from erp_control.recurrente_pagos_confirmados where intent_id=new.intent_id) then raise exception 'Intent ya utilizado en pago inicial' using errcode='23505';end if;
 end if;
 return new;
end $$;
revoke all on function erp_control.recurrente_intent_exclusivo() from public,anon,authenticated,service_role;
create trigger sec008_intent_exclusivo before insert or update of intent_id on erp_control.recurrente_pagos_confirmados for each row execute function erp_control.recurrente_intent_exclusivo();
create trigger sec008_intent_exclusivo before insert or update of intent_id on erp_control.recurrente_renovaciones for each row execute function erp_control.recurrente_intent_exclusivo();
do $m$ declare d text; needle text; begin
select pg_get_functiondef('public.erp_recurrente_conciliar_inicial(text,text,uuid,text,text,bigint,text)'::regprocedure) into d;
needle:=' if exists(select 1 from erp_control.recurrente_pagos_confirmados where intent_id=p_intent and referencia=c.id)';
if strpos(d,needle)=0 then raise exception 'Contrato inesperado';end if;
execute replace(d,needle,' if e.importe_centavos is distinct from p_importe or e.moneda is distinct from p_moneda then return ''revision'';end if;'||chr(10)||' if exists(select 1 from erp_control.recurrente_renovaciones where intent_id=p_intent) then return ''revision'';end if;'||chr(10)||needle);
end $m$;
