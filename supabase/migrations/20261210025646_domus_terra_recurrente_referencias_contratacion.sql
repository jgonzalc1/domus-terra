-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210025646 · domus_terra_recurrente_referencias_contratacion
create table erp_control.recurrente_planes (
 plan text primary key references erp_saas.planes(codigo),
 enlace text not null unique check(enlace like 'https://app.recurrente.com/s/domus-terra/%'),
 habilitado boolean not null default false
);
alter table erp_control.recurrente_planes enable row level security;
revoke all on erp_control.recurrente_planes from public,anon,authenticated;
insert into erp_control.recurrente_planes(plan,enlace) values
('basico','https://app.recurrente.com/s/domus-terra/domus-terra-erp-basico'),
('profesional','https://app.recurrente.com/s/domus-terra/domus-terra-erp-profesional'),
('empresarial','https://app.recurrente.com/s/domus-terra/domus-terra-erp-empresarial');
create table erp_control.recurrente_checkout (
 id uuid primary key default gen_random_uuid(),
 solicitud_id uuid not null unique references erp_control.solicitudes_comerciales(id),
 usuario_id uuid not null references auth.users(id),
 plan text not null references erp_control.recurrente_planes(plan),
 importe_centavos bigint not null check(importe_centavos>0),
 moneda text not null check(moneda='GTQ'),
 checkout_externo text unique,
 suscripcion_externa text unique,
 creado_en timestamptz not null default now(),
 estado text not null default 'reservado' check(estado in ('reservado','creado','confirmado','cancelado'))
);
alter table erp_control.recurrente_checkout enable row level security;
revoke all on erp_control.recurrente_checkout from public,anon,authenticated;
create function public.erp_cliente_reservar_checkout(p_solicitud uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.legal_actor(); s erp_control.solicitudes_comerciales%rowtype; c erp_control.recurrente_checkout%rowtype;
begin
 select * into s from erp_control.solicitudes_comerciales where id=p_solicitud and estado='pendiente_pago' for update;
 if not found or not exists(select 1 from auth.users where id=a and lower(email)=lower(s.email)) then raise exception 'Solicitud no autorizada' using errcode='42501';end if;
 if not exists(select 1 from erp_control.legal_control where singleton and obligatorio for share) then raise exception 'Control legal no habilitado';end if;
 lock table erp_control.legal_vigentes in share mode;
 if (select count(*) from erp_control.legal_vigentes)<>5 or exists(select 1 from erp_control.legal_vigentes v where not exists(select 1 from erp_control.solicitud_aceptaciones e where e.solicitud_id=s.id and e.usuario_id=a and e.edicion_id=v.edicion_id)) then raise exception 'Falta aceptación legal vigente';end if;
 if not exists(select 1 from erp_control.recurrente_planes r join erp_saas.planes p on p.codigo=r.plan where r.plan=s.plan and r.habilitado and p.publicado and p.precio_mensual=s.precio and p.moneda=s.moneda) then raise exception 'Pago no habilitado o tarifa modificada';end if;
 insert into erp_control.recurrente_checkout(solicitud_id,usuario_id,plan,importe_centavos,moneda) values(s.id,a,s.plan,(s.precio*100)::bigint,s.moneda) on conflict(solicitud_id) do nothing;
 select * into c from erp_control.recurrente_checkout where solicitud_id=s.id and usuario_id=a;
 if not found then raise exception 'Reserva no autorizada' using errcode='42501';end if;
 return jsonb_build_object('referencia',c.id,'plan',c.plan,'importe_centavos',c.importe_centavos,'moneda',c.moneda,'estado',c.estado);
end $$;
revoke all on function public.erp_cliente_reservar_checkout(uuid) from public,anon,authenticated;
grant execute on function public.erp_cliente_reservar_checkout(uuid) to authenticated;
