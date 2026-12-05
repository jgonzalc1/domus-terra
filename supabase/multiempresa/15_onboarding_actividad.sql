begin;
-- Separate control-plane commands. Never create Auth users or handle passwords in SQL.
create function erp_control.usuario_confirmado(p_email text) returns uuid language plpgsql stable security definer set search_path='' as $$
declare u uuid;
begin
 perform erp_control.assert_operador();
 if p_email is null or length(btrim(p_email))>254 or length(btrim(p_email))<3 then raise exception 'Correo inválido';end if;
 select id into strict u from auth.users where lower(email)=lower(btrim(p_email)) and email_confirmed_at is not null and (banned_until is null or banned_until<=now());
 return u;
exception when no_data_found or too_many_rows then raise exception 'No hay una cuenta confirmada y habilitada con ese correo' using errcode='22023';
end $$;
revoke all on function erp_control.usuario_confirmado(text) from public,anon,authenticated;

create function erp_control.alta_empresa(p_empresa uuid,p_nombre text,p_email text,p_plan text,p_precio numeric,p_dias integer,p_estado text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare actor uuid:=erp_control.assert_operador(); u uuid; moneda_plan text; sub uuid; v_nombre text:=btrim(p_nombre); alta timestamptz:=now();
begin
 if p_empresa is null or v_nombre is null or length(v_nombre) not between 1 and 150 or v_nombre~'[[:cntrl:]]' or p_dias is null or p_dias not between 1 and 366 or p_precio is null or p_precio<0 or p_precio>1000000 or round(p_precio,2)<>p_precio or p_estado is null or p_estado not in ('prueba','activa') then raise exception 'Datos de alta inválidos' using errcode='22023';end if;
 u:=erp_control.usuario_confirmado(p_email);
 select moneda into moneda_plan from erp_saas.planes where codigo=p_plan and publicado;
 if moneda_plan is null then raise exception 'Plan no disponible' using errcode='22023';end if;
 if not exists(select 1 from erp_saas.roles_catalogo where clave='admin' and habilitado) then raise exception 'Rol administrador no disponible';end if;
 perform pg_advisory_xact_lock(hashtextextended(lower(v_nombre),94231));
 if exists(select 1 from erp_saas.empresas e where lower(btrim(e.nombre))=lower(v_nombre)) then raise exception 'Ya existe una empresa con ese nombre' using errcode='23505';end if;
 insert into erp_saas.empresas(id,nombre,activa) values(p_empresa,v_nombre,true);
 insert into public.identidad_empresa(empresa_id,datos) values(p_empresa,jsonb_build_object('nombreEmpresa',v_nombre,'razonSocial',v_nombre));
 insert into erp_saas.membresias(empresa_id,usuario_id,rol,activa) values(p_empresa,u,'admin',true);
 insert into erp_saas.suscripciones(empresa_id,plan_codigo,estado,precio_mensual_acordado,moneda,inicio_periodo,fin_periodo)
 values(p_empresa,p_plan,p_estado,p_precio,moneda_plan,alta,alta+make_interval(days=>p_dias)) returning id into sub;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(actor,'alta_empresa',p_empresa::text,'{}',jsonb_build_object('usuario_id',u,'suscripcion_id',sub,'plan',p_plan,'estado',p_estado));
 return jsonb_build_object('empresa_id',p_empresa,'usuario_id',u,'suscripcion_id',sub);
end $$;
revoke all on function erp_control.alta_empresa(uuid,text,text,text,numeric,integer,text) from public,anon,authenticated;
grant execute on function erp_control.alta_empresa(uuid,text,text,text,numeric,integer,text) to authenticated;

create function erp_control.vincular_usuario(p_empresa uuid,p_email text) returns jsonb language plpgsql security definer set search_path='' as $$
declare actor uuid:=erp_control.assert_operador();u uuid; e boolean;
begin
 u:=erp_control.usuario_confirmado(p_email);
 select activa into e from erp_saas.empresas where id=p_empresa for update;
 if e is distinct from true then raise exception 'Empresa inexistente o suspendida' using errcode='22023';end if;
 if not exists(select 1 from erp_saas.roles_catalogo where clave='admin' and habilitado) then raise exception 'Rol administrador no disponible';end if;
 insert into erp_saas.membresias(empresa_id,usuario_id,rol,activa) values(p_empresa,u,'admin',true);
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(actor,'vincular_usuario',p_empresa::text||'/'||u::text,'{}','{"rol":"admin","activa":true}');
 return jsonb_build_object('empresa_id',p_empresa,'usuario_id',u,'rol','admin');
end $$;
revoke all on function erp_control.vincular_usuario(uuid,text) from public,anon,authenticated;
grant execute on function erp_control.vincular_usuario(uuid,text) to authenticated;

create function erp_control.renovar(p_empresa uuid,p_suscripcion uuid,p_estado text,p_fin timestamptz,p_dias integer) returns jsonb
language plpgsql security definer set search_path='' as $$
declare actor uuid:=erp_control.assert_operador(); s erp_saas.suscripciones%rowtype; anterior jsonb; posterior jsonb; nuevo_fin timestamptz;
begin
 if p_dias is null or p_dias not between 1 and 366 then raise exception 'Periodo inválido';end if;
 select * into s from erp_saas.suscripciones where id=p_suscripcion and empresa_id=p_empresa for update;
 if not found or s.estado is distinct from p_estado or s.fin_periodo is distinct from p_fin then raise exception 'Registro cambió; actualice el panel' using errcode='40001';end if;
 if s.estado not in ('activa','prueba','vencida') then raise exception 'Suscripción no renovable' using errcode='22023';end if;
 anterior:=jsonb_build_object('estado',s.estado,'fin_periodo',s.fin_periodo);
 nuevo_fin:=greatest(coalesce(s.fin_periodo,now()),now())+make_interval(days=>p_dias);
 update erp_saas.suscripciones set estado='activa',inicio_periodo=coalesce(inicio_periodo,now()),fin_periodo=nuevo_fin where id=s.id and empresa_id=p_empresa returning jsonb_build_object('estado',estado,'fin_periodo',fin_periodo) into posterior;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(actor,'renovar_suscripcion',p_empresa::text||'/'||s.id::text,anterior,posterior);
 return posterior;
end $$;
revoke all on function erp_control.renovar(uuid,uuid,text,timestamptz,integer) from public,anon,authenticated;
grant execute on function erp_control.renovar(uuid,uuid,text,timestamptz,integer) to authenticated;

-- Telemetry: one row per company/member/day, without IP, document content or passwords.
create table erp_control.actividad_diaria(
 empresa_id uuid not null references erp_saas.empresas(id),
 usuario_id uuid not null references auth.users(id),
 dia date not null,
 ultimo_en timestamptz not null,
 primary key (empresa_id,usuario_id,dia)
);
create index actividad_diaria_dia on erp_control.actividad_diaria(dia);
create index actividad_diaria_ultimo on erp_control.actividad_diaria(ultimo_en);
alter table erp_control.actividad_diaria enable row level security;
revoke all on erp_control.actividad_diaria from public,anon,authenticated;

create function erp_control.ping(p_empresa uuid) returns boolean language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid(); t timestamptz:=now();
begin
 if actor is null or coalesce(auth.jwt()->>'aal','')<>'aal2'
 or not exists(select 1 from auth.sessions s where s.user_id=actor and s.id::text=auth.jwt()->>'session_id' and(s.not_after is null or s.not_after>t))
 or not exists(select 1 from erp_saas.membresias m join erp_saas.empresas e on e.id=m.empresa_id join erp_saas.roles_catalogo r on r.clave=m.rol where m.empresa_id=p_empresa and m.usuario_id=actor and m.activa and e.activa and m.rol='admin' and r.habilitado)
 then raise exception 'Actividad no autorizada' using errcode='42501';end if;
 insert into erp_control.actividad_diaria(empresa_id,usuario_id,dia,ultimo_en)
 values(p_empresa,actor,(t at time zone 'America/Guatemala')::date,t)
 on conflict(empresa_id,usuario_id,dia) do update set ultimo_en=excluded.ultimo_en
 where erp_control.actividad_diaria.ultimo_en<excluded.ultimo_en-interval '1 minute';
 return true;
end $$;
revoke all on function erp_control.ping(uuid) from public,anon,authenticated;
grant execute on function erp_control.ping(uuid) to authenticated;

create function erp_control.metricas() returns jsonb language plpgsql security definer set search_path='' as $$
begin
 perform erp_control.assert_operador();
 return jsonb_build_object(
 'usuarios_recientes',(select count(distinct a.usuario_id) from erp_control.actividad_diaria a join erp_saas.membresias m on m.usuario_id=a.usuario_id and m.empresa_id=a.empresa_id join erp_saas.empresas e on e.id=a.empresa_id where a.ultimo_en>=now()-interval '10 minutes' and e.activa and m.activa),
 'empresas_recientes',(select count(distinct a.empresa_id) from erp_control.actividad_diaria a join erp_saas.membresias m on m.usuario_id=a.usuario_id and m.empresa_id=a.empresa_id join erp_saas.empresas e on e.id=a.empresa_id where a.ultimo_en>=now()-interval '10 minutes' and e.activa and m.activa),
 'historico',coalesce((select jsonb_agg(to_jsonb(x) order by x.dia) from (select dia,count(distinct usuario_id) as usuarios,count(distinct empresa_id) as empresas from erp_control.actividad_diaria where dia>=(now() at time zone 'America/Guatemala')::date-29 group by dia) x),'[]'::jsonb),
 'db_bytes',pg_database_size(current_database()),
 'vencidas',(select count(*) from erp_saas.suscripciones where estado in ('activa','prueba','vencida') and fin_periodo<=now()),
 'por_vencer_7d',(select count(*) from erp_saas.suscripciones where estado in ('activa','prueba') and fin_periodo>now() and fin_periodo<=now()+interval '7 days'));
end $$;
revoke all on function erp_control.metricas() from public,anon,authenticated;
grant execute on function erp_control.metricas() to authenticated;

create function public.erp_admin_alta_empresa(p_empresa uuid,p_nombre text,p_email text,p_plan text,p_precio numeric,p_dias integer,p_estado text) returns jsonb language sql security invoker set search_path='' as $$ select erp_control.alta_empresa(p_empresa,p_nombre,p_email,p_plan,p_precio,p_dias,p_estado); $$;
create function public.erp_admin_vincular(p_empresa uuid,p_email text) returns jsonb language sql security invoker set search_path='' as $$ select erp_control.vincular_usuario(p_empresa,p_email); $$;
create function public.erp_admin_renovar(p_empresa uuid,p_suscripcion uuid,p_estado text,p_fin timestamptz,p_dias integer) returns jsonb language sql security invoker set search_path='' as $$ select erp_control.renovar(p_empresa,p_suscripcion,p_estado,p_fin,p_dias); $$;
create function public.erp_admin_metricas() returns jsonb language sql security invoker set search_path='' as $$ select erp_control.metricas(); $$;
create function public.erp_actividad_ping(p_empresa uuid) returns boolean language sql security invoker set search_path='' as $$ select erp_control.ping(p_empresa); $$;
revoke all on function public.erp_admin_alta_empresa(uuid,text,text,text,numeric,integer,text),public.erp_admin_vincular(uuid,text),public.erp_admin_renovar(uuid,uuid,text,timestamptz,integer),public.erp_admin_metricas(),public.erp_actividad_ping(uuid) from public,anon,authenticated;
grant execute on function public.erp_admin_alta_empresa(uuid,text,text,text,numeric,integer,text),public.erp_admin_vincular(uuid,text),public.erp_admin_renovar(uuid,uuid,text,timestamptz,integer),public.erp_admin_metricas(),public.erp_actividad_ping(uuid) to authenticated;
commit;