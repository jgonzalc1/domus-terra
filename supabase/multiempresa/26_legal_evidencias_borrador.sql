-- Review-only migration. Do not execute in production before legal approval and QA.
-- No legal document is seeded or published by this migration.
begin;
create table erp_control.legal_ediciones (
 id uuid primary key default gen_random_uuid(),
 codigo text not null check(codigo in ('TC-001','PP-001','PS-001','PR-001','PSC-001')),
 version text not null check(length(version) between 1 and 50),
 titulo text not null,
 contenido text not null check(length(contenido)>0),
 publicado_en timestamptz not null default clock_timestamp(),
 unique(codigo,version), unique(id,codigo)
);
create table erp_control.legal_vigentes (
 codigo text primary key,
 edicion_id uuid not null,
 foreign key(edicion_id,codigo) references erp_control.legal_ediciones(id,codigo)
);
create table erp_control.legal_aceptaciones (
 id uuid primary key default gen_random_uuid(),
 alta_id uuid not null references erp_control.altas_pendientes(id),
 usuario_id uuid not null references auth.users(id),
 edicion_id uuid not null references erp_control.legal_ediciones(id),
 aceptado_en timestamptz not null default clock_timestamp(),
 declara_autorizacion boolean not null check(declara_autorizacion),
 unique(alta_id,usuario_id,edicion_id)
);
alter table erp_control.legal_ediciones enable row level security;
alter table erp_control.legal_vigentes enable row level security;
alter table erp_control.legal_aceptaciones enable row level security;
revoke all on erp_control.legal_ediciones,erp_control.legal_vigentes,erp_control.legal_aceptaciones from public,anon,authenticated;
-- Prevent ordinary mutation of evidence and edition contents, even through privileged application code.
create function erp_control.legal_inmutable() returns trigger language plpgsql set search_path='' as $$
begin raise exception 'Registro legal inmutable';end $$;
create trigger legal_edicion_inmutable before update or delete on erp_control.legal_ediciones for each row execute function erp_control.legal_inmutable();
create trigger legal_aceptacion_inmutable before update or delete on erp_control.legal_aceptaciones for each row execute function erp_control.legal_inmutable();
revoke all on function erp_control.legal_inmutable() from public,anon,authenticated;
-- Scope the invitation to the verified email of a live MFA session.
create function erp_control.legal_actor() returns uuid language plpgsql stable security definer set search_path='' as $$
declare a uuid:=auth.uid();
begin
 if a is null or coalesce(auth.jwt()->>'aal','')<>'aal2' or not exists(
 select 1 from auth.sessions s join auth.users u on u.id=s.user_id
 where s.user_id=a and s.id::text=auth.jwt()->>'session_id'
 and (s.not_after is null or s.not_after>now()) and u.email_confirmed_at is not null
 and (u.banned_until is null or u.banned_until<=now()))
 then raise exception 'Sesión no autorizada' using errcode='42501';end if;
 return a;
end $$;
revoke all on function erp_control.legal_actor() from public,anon,authenticated;
create function erp_control.legal_pendientes() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare a uuid:=erp_control.legal_actor();
begin
 return jsonb_build_object('listo',(select count(*)=5 from erp_control.legal_vigentes),
 'altas',coalesce((select jsonb_agg(jsonb_build_object('id',p.id,'nombre',p.nombre) order by p.creada_en) from erp_control.altas_pendientes p join auth.users u on lower(u.email)=p.email where u.id=a and p.estado='pendiente'),'[]'::jsonb),
 'documentos',coalesce((select jsonb_agg(jsonb_build_object('id',e.id,'codigo',e.codigo,'version',e.version,'titulo',e.titulo,'contenido',e.contenido) order by e.codigo) from erp_control.legal_vigentes v join erp_control.legal_ediciones e on e.id=v.edicion_id),'[]'::jsonb));
end $$;
create function erp_control.legal_aceptar(p_alta uuid,p_ediciones uuid[],p_autorizado boolean) returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.legal_actor(); ids uuid[]; p erp_control.altas_pendientes%rowtype;
begin
 if p_autorizado is distinct from true then raise exception 'Debe declarar autorización';end if;
 select * into p from erp_control.altas_pendientes where id=p_alta and estado='pendiente' for update;
 if not found or not exists(select 1 from auth.users u where u.id=a and lower(u.email)=p.email) then raise exception 'Alta no autorizada' using errcode='42501';end if;
 lock table erp_control.legal_vigentes in share mode;
 select array_agg(edicion_id order by edicion_id) into ids from erp_control.legal_vigentes;
 if cardinality(ids) is distinct from 5 or p_ediciones is null or cardinality(p_ediciones)<>5 or (select array_agg(x order by x) from unnest(p_ediciones) x) is distinct from ids then raise exception 'Documentos no vigentes o incompletos; vuelva a consultar';end if;
 insert into erp_control.legal_aceptaciones(alta_id,usuario_id,edicion_id,declara_autorizacion)
 select p_alta,a,x,true from unnest(ids) x on conflict(alta_id,usuario_id,edicion_id) do nothing;
 return jsonb_build_object('alta_id',p_alta,'aceptado',true);
end $$;
create function erp_control.legal_admin_evidencias(p_alta uuid) returns jsonb language plpgsql security definer set search_path='' as $$
begin
 perform erp_control.assert_operador();
 return coalesce((select jsonb_agg(jsonb_build_object('id',a.id,'usuario_id',a.usuario_id,'alta_id',a.alta_id,'aceptado_en',a.aceptado_en,'declara_autorizacion',a.declara_autorizacion,'codigo',e.codigo,'version',e.version,'titulo',e.titulo,'contenido',e.contenido) order by a.aceptado_en,e.codigo) from erp_control.legal_aceptaciones a join erp_control.legal_ediciones e on e.id=a.edicion_id where a.alta_id=p_alta),'[]'::jsonb);
end $$;
create function public.erp_legal_pendientes() returns jsonb language sql security invoker set search_path='' as $$select erp_control.legal_pendientes()$$;
create function public.erp_legal_aceptar(p_alta uuid,p_ediciones uuid[],p_autorizado boolean) returns jsonb language sql security invoker set search_path='' as $$select erp_control.legal_aceptar(p_alta,p_ediciones,p_autorizado)$$;
create function public.erp_admin_legal_evidencias(p_alta uuid) returns jsonb language sql security invoker set search_path='' as $$select erp_control.legal_admin_evidencias(p_alta)$$;
revoke all on function erp_control.legal_pendientes(),erp_control.legal_aceptar(uuid,uuid[],boolean),erp_control.legal_admin_evidencias(uuid),public.erp_legal_pendientes(),public.erp_legal_aceptar(uuid,uuid[],boolean),public.erp_admin_legal_evidencias(uuid) from public,anon,authenticated;
grant execute on function erp_control.legal_pendientes(),erp_control.legal_aceptar(uuid,uuid[],boolean),erp_control.legal_admin_evidencias(uuid),public.erp_legal_pendientes(),public.erp_legal_aceptar(uuid,uuid[],boolean),public.erp_admin_legal_evidencias(uuid) to authenticated;
commit;
-- Intentionally no access gate, publication command or production deployment.
-- The final gate must also protect direct alta_empresa and vincular_usuario paths and existing company memberships.
