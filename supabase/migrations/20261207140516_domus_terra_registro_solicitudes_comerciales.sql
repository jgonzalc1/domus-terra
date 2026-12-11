-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261207140516 · domus_terra_registro_solicitudes_comerciales
create table erp_control.solicitudes_comerciales (
 id uuid primary key default gen_random_uuid(),
 creada_en timestamptz not null default now(),
 razon_social text not null check(length(btrim(razon_social)) between 1 and 150),
 nombre_comercial text check(length(nombre_comercial)<=150),
 nit text not null check(length(btrim(nit)) between 1 and 30),
 representante text not null check(length(btrim(representante)) between 1 and 150),
 email text not null check(length(email)<=254 and email ~ '^[^[:space:]@]+@[^[:space:]@]+[.][^[:space:]@]+$'),
 telefono text not null check(length(btrim(telefono)) between 5 and 35),
 plan text not null references erp_saas.planes(codigo),
 precio numeric(12,2) not null check(precio>=0),
 moneda text not null,
 estado text not null default 'recibida' check(estado in ('recibida','revision','pendiente_pago','pago_reportado','pago_confirmado','invitacion_enviada','activa','rechazada','cancelada')),
 actor uuid not null,
 alta_id uuid unique references erp_control.altas_pendientes(id)
);
alter table erp_control.solicitudes_comerciales enable row level security;
revoke all on erp_control.solicitudes_comerciales from public,anon,authenticated;
create unique index solicitudes_comerciales_nit_abierta on erp_control.solicitudes_comerciales (lower(regexp_replace(nit,'[^a-zA-Z0-9]','','g'))) where estado not in ('rechazada','cancelada','activa');
create function public.erp_admin_solicitud_comercial_crear(p_razon text,p_nombre text,p_nit text,p_representante text,p_email text,p_telefono text,p_plan text) returns uuid language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.assert_operador(); s uuid; v_precio numeric; v_moneda text;
begin
 if p_nit is null or regexp_replace(p_nit,'[^a-zA-Z0-9]','','g')='' then raise exception 'NIT inválido'; end if;
 select precio_mensual,moneda into v_precio,v_moneda from erp_saas.planes where codigo=p_plan and publicado and codigo in ('basico','profesional','empresarial');
 if not found then raise exception 'Plan no disponible';end if;
 insert into erp_control.solicitudes_comerciales(razon_social,nombre_comercial,nit,representante,email,telefono,plan,precio,moneda,actor) values(btrim(p_razon),nullif(btrim(p_nombre),''),btrim(p_nit),btrim(p_representante),lower(btrim(p_email)),btrim(p_telefono),p_plan,v_precio,v_moneda,a) returning id into s;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'solicitud_comercial_creada',s::text,'{}',jsonb_build_object('plan',p_plan,'estado','recibida'));
 return s;
end $$;
create function public.erp_admin_solicitudes_comerciales() returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 perform erp_control.assert_operador();
 return coalesce((select jsonb_agg(to_jsonb(s) order by s.creada_en desc) from (select id,creada_en,razon_social,nombre_comercial,nit,representante,email,telefono,plan,precio,moneda,estado,alta_id from erp_control.solicitudes_comerciales order by creada_en desc limit 200) s),'[]'::jsonb);
end $$;
revoke all on function public.erp_admin_solicitud_comercial_crear(text,text,text,text,text,text,text),public.erp_admin_solicitudes_comerciales() from public,anon,authenticated;
grant execute on function public.erp_admin_solicitud_comercial_crear(text,text,text,text,text,text,text),public.erp_admin_solicitudes_comerciales() to authenticated;
