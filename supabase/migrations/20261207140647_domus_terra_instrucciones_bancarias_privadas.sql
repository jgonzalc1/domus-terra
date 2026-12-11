-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261207140647 · domus_terra_instrucciones_bancarias_privadas
create table erp_control.cuentas_cobro_privadas (
 id uuid primary key default gen_random_uuid(),
 banco text not null check(banco='Banco Industrial'),
 titular text not null check(length(btrim(titular)) between 1 and 150),
 numero_cuenta text not null check(length(btrim(numero_cuenta)) between 4 and 50),
 tipo_cuenta text not null check(tipo_cuenta in ('monetaria','ahorro')),
 moneda text not null check(moneda='GTQ'),
 activa boolean not null default true,
 creada_en timestamptz not null default now(),
 actor uuid not null
);
alter table erp_control.cuentas_cobro_privadas enable row level security;
revoke all on erp_control.cuentas_cobro_privadas from public,anon,authenticated;
create unique index cuenta_cobro_activa_unica on erp_control.cuentas_cobro_privadas(moneda) where activa;
create table erp_control.instrucciones_cobro (
 solicitud_id uuid primary key references erp_control.solicitudes_comerciales(id),
 cuenta_id uuid not null references erp_control.cuentas_cobro_privadas(id),
 autorizada_en timestamptz not null default now(),
 actor uuid not null
);
alter table erp_control.instrucciones_cobro enable row level security;
revoke all on erp_control.instrucciones_cobro from public,anon,authenticated;
create function public.erp_admin_cuenta_cobro_configurar(p_titular text,p_numero text,p_tipo text) returns uuid language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.assert_operador(); c uuid;
begin
 perform pg_advisory_xact_lock(946271);
 update erp_control.cuentas_cobro_privadas set activa=false where activa and moneda='GTQ';
 insert into erp_control.cuentas_cobro_privadas(banco,titular,numero_cuenta,tipo_cuenta,moneda,actor) values('Banco Industrial',btrim(p_titular),btrim(p_numero),p_tipo,'GTQ',a) returning id into c;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'configurar_cuenta_cobro',c::text,'{}',jsonb_build_object('banco','Banco Industrial','moneda','GTQ'));
 return c;
end $$;
create function public.erp_admin_cuenta_cobro_estado() returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 perform erp_control.assert_operador();
 return coalesce((select jsonb_build_object('configurada',true,'banco',banco,'titular',titular,'tipo',tipo_cuenta,'ultimos_digitos',right(numero_cuenta,4),'moneda',moneda) from erp_control.cuentas_cobro_privadas where activa and moneda='GTQ'),jsonb_build_object('configurada',false));
end $$;
create function public.erp_admin_autorizar_instrucciones_cobro(p_solicitud uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.assert_operador(); s erp_control.solicitudes_comerciales%rowtype; c uuid; u uuid;
begin
 select * into s from erp_control.solicitudes_comerciales where id=p_solicitud and estado in ('recibida','revision','pendiente_pago') for update;
 if not found then raise exception 'Solicitud no disponible';end if;
 if not exists(select 1 from erp_control.legal_control where singleton and obligatorio for share) then raise exception 'Control legal no habilitado';end if;
 lock table erp_control.legal_vigentes in share mode;
 select id into u from auth.users where lower(email)=lower(s.email) and email_confirmed_at is not null and (banned_until is null or banned_until<=now());
 if u is null or (select count(*) from erp_control.legal_vigentes)<>5 or exists(select 1 from erp_control.legal_vigentes v where not exists(select 1 from erp_control.solicitud_aceptaciones e where e.solicitud_id=s.id and e.usuario_id=u and e.edicion_id=v.edicion_id)) then raise exception 'Falta aceptación legal vigente';end if;
 select id into c from erp_control.cuentas_cobro_privadas where activa and moneda=s.moneda for share;
 if c is null then raise exception 'Cuenta de cobro no configurada';end if;
 insert into erp_control.instrucciones_cobro(solicitud_id,cuenta_id,actor) values(s.id,c,a) on conflict(solicitud_id) do update set cuenta_id=excluded.cuenta_id,actor=excluded.actor,autorizada_en=now();
 update erp_control.solicitudes_comerciales set estado='pendiente_pago' where id=s.id;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'autorizar_instrucciones_cobro',s.id::text,jsonb_build_object('estado',s.estado),jsonb_build_object('estado','pendiente_pago','cuenta_id',c));
 return jsonb_build_object('solicitud_id',s.id,'autorizada',true);
end $$;
create function public.erp_cliente_instrucciones_cobro(p_solicitud uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.legal_actor(); r jsonb;
begin
 if not exists(select 1 from erp_control.legal_control where singleton and obligatorio for share) then raise exception 'Instrucciones no disponibles' using errcode='42501';end if;
 lock table erp_control.legal_vigentes in share mode;
 select jsonb_build_object('solicitud_id',s.id,'banco',c.banco,'titular',c.titular,'numero_cuenta',c.numero_cuenta,'tipo_cuenta',c.tipo_cuenta,'moneda',s.moneda,'importe',s.precio) into r
 from erp_control.solicitudes_comerciales s join erp_control.instrucciones_cobro i on i.solicitud_id=s.id join erp_control.cuentas_cobro_privadas c on c.id=i.cuenta_id and c.activa join auth.users u on lower(u.email)=lower(s.email)
 where s.id=p_solicitud and u.id=a and s.estado in ('pendiente_pago','pago_reportado') and (select count(*) from erp_control.legal_vigentes)=5 and not exists(select 1 from erp_control.legal_vigentes v where not exists(select 1 from erp_control.solicitud_aceptaciones e where e.solicitud_id=s.id and e.usuario_id=a and e.edicion_id=v.edicion_id));
 if r is null then raise exception 'Instrucciones no disponibles' using errcode='42501';end if;
 return r;
end $$;
revoke all on function public.erp_admin_cuenta_cobro_configurar(text,text,text),public.erp_admin_cuenta_cobro_estado(),public.erp_admin_autorizar_instrucciones_cobro(uuid),public.erp_cliente_instrucciones_cobro(uuid) from public,anon,authenticated;
grant execute on function public.erp_admin_cuenta_cobro_configurar(text,text,text),public.erp_admin_cuenta_cobro_estado(),public.erp_admin_autorizar_instrucciones_cobro(uuid),public.erp_cliente_instrucciones_cobro(uuid) to authenticated;
