create table erp_control.altas_pendientes (
 id uuid primary key,
 nombre text not null check(length(nombre) between 1 and 150),
 email text not null check(length(email) between 3 and 254),
 plan text not null references erp_saas.planes(codigo),
 precio numeric not null check(precio between 0 and 1000000 and round(precio,2)=precio),
 dias integer not null check(dias between 1 and 366),
 estado_inicial text not null check(estado_inicial in ('activa','prueba')),
 estado text not null default 'pendiente' check(estado in ('pendiente','completada','cancelada')),
 actor uuid not null,
 creada_en timestamptz not null default now(),
 ultimo_intento timestamptz,
 intentos integer not null default 0
);
alter table erp_control.altas_pendientes enable row level security;
revoke all on erp_control.altas_pendientes from public,anon,authenticated;
create unique index altas_pendientes_nombre_uq on erp_control.altas_pendientes(lower(btrim(nombre))) where estado='pendiente';
create or replace function erp_control.solicitar_alta(p_id uuid,p_nombre text,p_email text,p_plan text,p_precio numeric,p_dias integer,p_estado text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.assert_operador(); n text:=btrim(p_nombre); e text:=lower(btrim(p_email));
begin
 if p_id is null or n is null or length(n) not between 1 and 150 or n~'[[:cntrl:]]' or e is null or length(e)>254 or e!~'^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$' or p_precio is null or p_precio<0 or p_precio>1000000 or round(p_precio,2)<>p_precio or p_dias is null or p_dias not between 1 and 366 or p_estado is null or p_estado not in ('activa','prueba') or not exists(select 1 from erp_saas.planes where codigo=p_plan and publicado) then raise exception 'Datos de alta inválidos' using errcode='22023';end if;
 perform pg_advisory_xact_lock(hashtextextended(lower(n),94231));
 if exists(select 1 from erp_saas.empresas where lower(btrim(nombre))=lower(n)) then raise exception 'Ya existe una empresa con ese nombre' using errcode='23505';end if;
 insert into erp_control.altas_pendientes(id,nombre,email,plan,precio,dias,estado_inicial,actor) values(p_id,n,e,p_plan,p_precio,p_dias,p_estado,a);
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'solicitud_alta',p_id::text,'{}',jsonb_build_object('plan',p_plan));
 return jsonb_build_object('id',p_id,'confirmada',exists(select 1 from auth.users where lower(email)=e and email_confirmed_at is not null));
end $$;
create or replace function erp_control.listar_altas()
returns jsonb language plpgsql security definer set search_path='' as $$
begin perform erp_control.assert_operador();
return coalesce((select jsonb_agg(to_jsonb(x) order by x.creada_en desc) from (
 select p.id,p.nombre,p.email,p.plan,p.precio,p.dias,p.estado_inicial,p.creada_en,p.ultimo_intento,p.intentos,
 case when exists(select 1 from auth.users u where lower(u.email)=p.email and u.email_confirmed_at is not null) then 'confirmada'
 when exists(select 1 from auth.users u where lower(u.email)=p.email) then 'pendiente_correo'
 else 'sin_cuenta' end estado_cuenta
 from erp_control.altas_pendientes p where p.estado='pendiente' order by p.creada_en desc limit 500) x),'[]'::jsonb);
end $$;
create or replace function erp_control.reservar_invitacion(p_id uuid)
returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.assert_operador(); p erp_control.altas_pendientes%rowtype;
begin
 perform pg_advisory_xact_lock(85642177);
 select * into p from erp_control.altas_pendientes where id=p_id and estado='pendiente' for update;
 if not found then raise exception 'Solicitud inexistente' using errcode='22023';end if;
 if exists(select 1 from auth.users u where lower(u.email)=p.email and u.email_confirmed_at is not null) then return jsonb_build_object('estado','confirmada');end if;
 if exists(select 1 from auth.users u where lower(u.email)=p.email) then return jsonb_build_object('estado','pendiente_correo');end if;
 if exists(select 1 from erp_control.altas_pendientes q where q.email=p.email and q.ultimo_intento>now()-interval '10 minutes') or (select count(*) from erp_control.auditoria where accion='intento_invitacion' and creado_en>now()-interval '1 hour')>=10 then raise exception 'Límite de invitaciones; inténtalo más tarde' using errcode='22023';end if;
 update erp_control.altas_pendientes set ultimo_intento=now(),intentos=intentos+1 where id=p_id;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'intento_invitacion',p_id::text,'{}','{}');
 return jsonb_build_object('estado','enviar','email',p.email);
end $$;
create or replace function erp_control.completar_alta(p_id uuid)
returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.assert_operador();p erp_control.altas_pendientes%rowtype;res jsonb;
begin select * into p from erp_control.altas_pendientes where id=p_id and estado='pendiente' for update;
 if not found then raise exception 'Solicitud inexistente o ya completada' using errcode='22023';end if;
 res:=erp_control.alta_empresa(p.id,p.nombre,p.email,p.plan,p.precio,p.dias,p.estado_inicial);
 update erp_control.altas_pendientes set estado='completada' where id=p_id;return res;
end $$;
create or replace function erp_control.cancelar_alta(p_id uuid)
returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.assert_operador();
begin update erp_control.altas_pendientes set estado='cancelada' where id=p_id and estado='pendiente';
 if not found then raise exception 'Solicitud inexistente' using errcode='22023';end if;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'cancelar_solicitud_alta',p_id::text,'{}','{}');
 return jsonb_build_object('estado','cancelada');
end $$;
create or replace function public.erp_admin_solicitar_alta(p_id uuid,p_nombre text,p_email text,p_plan text,p_precio numeric,p_dias integer,p_estado text) returns jsonb language sql security invoker set search_path='' as $$ select erp_control.solicitar_alta(p_id,p_nombre,p_email,p_plan,p_precio,p_dias,p_estado) $$;
create or replace function public.erp_admin_listar_altas() returns jsonb language sql security invoker set search_path='' as $$ select erp_control.listar_altas() $$;
create or replace function public.erp_admin_reservar_invitacion(p_id uuid) returns jsonb language sql security invoker set search_path='' as $$ select erp_control.reservar_invitacion(p_id) $$;
create or replace function public.erp_admin_completar_alta(p_id uuid) returns jsonb language sql security invoker set search_path='' as $$ select erp_control.completar_alta(p_id) $$;
create or replace function public.erp_admin_cancelar_alta(p_id uuid) returns jsonb language sql security invoker set search_path='' as $$ select erp_control.cancelar_alta(p_id) $$;
revoke all on function erp_control.solicitar_alta(uuid,text,text,text,numeric,integer,text) from public,anon,authenticated;
revoke all on function public.erp_admin_solicitar_alta(uuid,text,text,text,numeric,integer,text) from public,anon,authenticated;
grant execute on function erp_control.solicitar_alta(uuid,text,text,text,numeric,integer,text) to authenticated;
grant execute on function public.erp_admin_solicitar_alta(uuid,text,text,text,numeric,integer,text) to authenticated;
revoke all on function erp_control.listar_altas() from public,anon,authenticated;
revoke all on function public.erp_admin_listar_altas() from public,anon,authenticated;
grant execute on function erp_control.listar_altas() to authenticated;
grant execute on function public.erp_admin_listar_altas() to authenticated;
revoke all on function erp_control.reservar_invitacion(uuid) from public,anon,authenticated;
revoke all on function public.erp_admin_reservar_invitacion(uuid) from public,anon,authenticated;
grant execute on function erp_control.reservar_invitacion(uuid) to authenticated;
grant execute on function public.erp_admin_reservar_invitacion(uuid) to authenticated;
revoke all on function erp_control.completar_alta(uuid) from public,anon,authenticated;
revoke all on function public.erp_admin_completar_alta(uuid) from public,anon,authenticated;
grant execute on function erp_control.completar_alta(uuid) to authenticated;
grant execute on function public.erp_admin_completar_alta(uuid) to authenticated;
revoke all on function erp_control.cancelar_alta(uuid) from public,anon,authenticated;
revoke all on function public.erp_admin_cancelar_alta(uuid) from public,anon,authenticated;
grant execute on function erp_control.cancelar_alta(uuid) to authenticated;
grant execute on function public.erp_admin_cancelar_alta(uuid) to authenticated;