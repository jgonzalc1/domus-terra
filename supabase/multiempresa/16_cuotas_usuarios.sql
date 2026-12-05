begin;
alter table erp_saas.planes add column max_usuarios integer check(max_usuarios is null or max_usuarios between 1 and 100000);

-- A single transaction-level lock serializes rare commercial quota mutations.
-- Null means not configured/unlimited, so existing plans are not changed by default.
create function erp_control.cuota_membresia() returns trigger language plpgsql security definer set search_path='' as $$
declare lim integer; cantidad bigint;
begin
 if not new.activa then return new;end if;
 if tg_op='UPDATE' and old.activa and old.empresa_id=new.empresa_id and old.usuario_id=new.usuario_id then return new;end if;
 perform pg_advisory_xact_lock(985174321);
 select min(p.max_usuarios) into lim from erp_saas.suscripciones s join erp_saas.planes p on p.codigo=s.plan_codigo where s.empresa_id=new.empresa_id and s.estado in ('activa','prueba');
 if lim is null then return new;end if;
 select count(*) into cantidad from erp_saas.membresias m where m.empresa_id=new.empresa_id and m.activa and m.usuario_id<>new.usuario_id;
 if cantidad>=lim then raise exception 'Límite de usuarios del plan alcanzado' using errcode='23514';end if;
 return new;
end $$;
revoke all on function erp_control.cuota_membresia() from public,anon,authenticated;
create trigger dt_cuota_membresia before insert or update of activa,empresa_id,usuario_id on erp_saas.membresias for each row execute function erp_control.cuota_membresia();

create function erp_control.cuota_suscripcion() returns trigger language plpgsql security definer set search_path='' as $$
declare lim integer;
begin
 if new.estado not in ('activa','prueba') then return new;end if;
 perform pg_advisory_xact_lock(985174321);
 select max_usuarios into lim from erp_saas.planes where codigo=new.plan_codigo;
 if lim is not null and (select count(*) from erp_saas.membresias where empresa_id=new.empresa_id and activa)>lim then raise exception 'El plan no admite la cantidad de usuarios activos' using errcode='23514';end if;
 return new;
end $$;
revoke all on function erp_control.cuota_suscripcion() from public,anon,authenticated;
create trigger dt_cuota_suscripcion before insert or update of plan_codigo,estado,empresa_id on erp_saas.suscripciones for each row execute function erp_control.cuota_suscripcion();

create function erp_control.cuota_plan() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if new.max_usuarios is null or new.max_usuarios is not distinct from old.max_usuarios then return new;end if;
 perform pg_advisory_xact_lock(985174321);
 if exists(select 1 from erp_saas.suscripciones s where s.plan_codigo=new.codigo and s.estado in ('activa','prueba') and (select count(*) from erp_saas.membresias m where m.empresa_id=s.empresa_id and m.activa)>new.max_usuarios) then raise exception 'Hay empresas que exceden el límite propuesto' using errcode='23514';end if;
 return new;
end $$;
revoke all on function erp_control.cuota_plan() from public,anon,authenticated;
create trigger dt_cuota_plan before update of max_usuarios on erp_saas.planes for each row execute function erp_control.cuota_plan();

create function erp_control.limite_plan(p_plan text,p_esperado integer,p_limite integer) returns jsonb language plpgsql security definer set search_path='' as $$
declare actor uuid:=erp_control.assert_operador(); anterior integer; posterior integer;
begin
 if p_limite is not null and p_limite not between 1 and 100000 then raise exception 'Límite inválido';end if;
 perform pg_advisory_xact_lock(985174321);
 select max_usuarios into anterior from erp_saas.planes where codigo=p_plan for update;
 if not found or anterior is distinct from p_esperado then raise exception 'Registro cambió; actualice el panel' using errcode='40001';end if;
 update erp_saas.planes set max_usuarios=p_limite where codigo=p_plan returning max_usuarios into posterior;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(actor,'limite_plan',p_plan,jsonb_build_object('max_usuarios',anterior),jsonb_build_object('max_usuarios',posterior));
 return jsonb_build_object('max_usuarios',posterior);
end $$;
revoke all on function erp_control.limite_plan(text,integer,integer) from public,anon,authenticated;
grant execute on function erp_control.limite_plan(text,integer,integer) to authenticated;
create function erp_control.limites() returns jsonb language plpgsql security definer set search_path='' as $$
begin perform erp_control.assert_operador();return coalesce((select jsonb_agg(jsonb_build_object('codigo',codigo,'max_usuarios',max_usuarios)) from erp_saas.planes),'[]'::jsonb);end $$;
revoke all on function erp_control.limites() from public,anon,authenticated;
grant execute on function erp_control.limites() to authenticated;
create function public.erp_admin_limite_plan(p_plan text,p_esperado integer,p_limite integer) returns jsonb language sql security invoker set search_path='' as $$ select erp_control.limite_plan(p_plan,p_esperado,p_limite); $$;
create function public.erp_admin_limites() returns jsonb language sql security invoker set search_path='' as $$ select erp_control.limites(); $$;
revoke all on function public.erp_admin_limite_plan(text,integer,integer),public.erp_admin_limites() from public,anon,authenticated;
grant execute on function public.erp_admin_limite_plan(text,integer,integer),public.erp_admin_limites() to authenticated;
commit;