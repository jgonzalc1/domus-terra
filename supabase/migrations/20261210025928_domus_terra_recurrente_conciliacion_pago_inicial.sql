-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210025928 · domus_terra_recurrente_conciliacion_pago_inicial
create table erp_control.recurrente_pagos_confirmados (
 intent_id text primary key check(intent_id ~ '^in_[A-Za-z0-9_-]+$'),
 referencia uuid not null unique references erp_control.recurrente_checkout(id),
 mensaje_id text not null references erp_control.recurrente_eventos(mensaje_id),
 importe_centavos bigint not null check(importe_centavos>0),
 moneda text not null check(moneda='GTQ'),
 confirmado_en timestamptz not null default now()
);
alter table erp_control.recurrente_pagos_confirmados enable row level security;
revoke all on erp_control.recurrente_pagos_confirmados from public,anon,authenticated;
create function public.erp_recurrente_conciliar_inicial(p_mensaje text,p_intent text,p_referencia uuid,p_checkout text,p_precio text,p_importe bigint,p_moneda text) returns text language plpgsql security definer set search_path='' as $$
declare c erp_control.recurrente_checkout%rowtype; s erp_control.solicitudes_comerciales%rowtype; e erp_control.recurrente_eventos%rowtype;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'No autorizado' using errcode='42501';end if;
 select * into e from erp_control.recurrente_eventos where mensaje_id=p_mensaje and evento='intent.succeeded' and objeto_id=p_intent for update;
 if not found then raise exception 'Evento no registrado';end if;
 select * into c from erp_control.recurrente_checkout where id=p_referencia and checkout_externo=p_checkout and precio_externo=p_precio and importe_centavos=p_importe and moneda=p_moneda for update;
 if not found then return 'sin_correspondencia';end if;
 if exists(select 1 from erp_control.recurrente_pagos_confirmados where intent_id=p_intent and referencia=c.id) then update erp_control.recurrente_eventos set estado='conciliado' where mensaje_id=p_mensaje;return 'duplicado';end if;
 if c.estado<>'creado' then return 'revision';end if;
 select * into s from erp_control.solicitudes_comerciales where id=c.solicitud_id and estado in ('pendiente_pago','pago_reportado') and plan=c.plan and precio*100=p_importe and moneda=p_moneda for update;
 if not found then return 'revision';end if;
 if e.importe_centavos is distinct from p_importe or e.moneda is distinct from p_moneda then return 'revision';end if;
 insert into erp_control.recurrente_pagos_confirmados(intent_id,referencia,mensaje_id,importe_centavos,moneda) values(p_intent,c.id,p_mensaje,p_importe,p_moneda) on conflict do nothing;
 if not found then return 'revision';end if;
 update erp_control.recurrente_checkout set estado='confirmado' where id=c.id;
 update erp_control.solicitudes_comerciales set estado='pago_confirmado' where id=s.id;
 update erp_control.recurrente_eventos set estado='conciliado' where mensaje_id=p_mensaje;
 return 'confirmado';
end $$;
revoke all on function public.erp_recurrente_conciliar_inicial(text,text,uuid,text,text,bigint,text) from public,anon,authenticated;
grant execute on function public.erp_recurrente_conciliar_inicial(text,text,uuid,text,text,bigint,text) to service_role;
