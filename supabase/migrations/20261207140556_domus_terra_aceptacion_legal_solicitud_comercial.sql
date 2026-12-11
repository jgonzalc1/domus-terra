-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261207140556 · domus_terra_aceptacion_legal_solicitud_comercial
create table erp_control.solicitud_aceptaciones (
 solicitud_id uuid not null references erp_control.solicitudes_comerciales(id),
 usuario_id uuid not null references auth.users(id),
 edicion_id uuid not null references erp_control.legal_ediciones(id),
 aceptada_en timestamptz not null default clock_timestamp(),
 declara_autorizacion boolean not null check(declara_autorizacion),
 primary key(solicitud_id,usuario_id,edicion_id)
);
alter table erp_control.solicitud_aceptaciones enable row level security;
revoke all on erp_control.solicitud_aceptaciones from public,anon,authenticated;
create function erp_control.solicitud_aceptacion_inmutable() returns trigger language plpgsql set search_path='' as $$begin raise exception 'Evidencia legal inmutable'; end$$;
create trigger solicitud_aceptacion_inmutable before update or delete on erp_control.solicitud_aceptaciones for each row execute function erp_control.solicitud_aceptacion_inmutable();
create function public.erp_solicitud_legal_aceptar(p_solicitud uuid,p_ediciones uuid[],p_autorizado boolean) returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.legal_actor(); ids uuid[]; s erp_control.solicitudes_comerciales%rowtype;
begin
 if p_autorizado is distinct from true then raise exception 'Debe declarar autorización'; end if;
 select * into s from erp_control.solicitudes_comerciales where id=p_solicitud and estado in ('recibida','revision','pendiente_pago') for update;
 if not found or not exists(select 1 from auth.users where id=a and lower(email)=lower(s.email)) then raise exception 'Solicitud no autorizada' using errcode='42501';end if;
 if not exists(select 1 from erp_control.legal_control where singleton and obligatorio for share) then raise exception 'Aceptación legal no habilitada';end if;
 lock table erp_control.legal_vigentes in share mode;
 select array_agg(edicion_id order by edicion_id) into ids from erp_control.legal_vigentes;
 if cardinality(ids) is distinct from 5 or p_ediciones is null or cardinality(p_ediciones)<>5 or (select array_agg(x order by x) from unnest(p_ediciones) x) is distinct from ids then raise exception 'Documentos vigentes incompletos o modificados';end if;
 insert into erp_control.solicitud_aceptaciones(solicitud_id,usuario_id,edicion_id,declara_autorizacion) select s.id,a,x,true from unnest(ids) x on conflict do nothing;
 return jsonb_build_object('solicitud_id',s.id,'aceptado',true);
end $$;
revoke all on function public.erp_solicitud_legal_aceptar(uuid,uuid[],boolean) from public,anon,authenticated;
grant execute on function public.erp_solicitud_legal_aceptar(uuid,uuid[],boolean) to authenticated;
create function public.erp_solicitud_legal_pendientes(p_solicitud uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare a uuid:=erp_control.legal_actor(); 
begin
 if not exists(select 1 from erp_control.solicitudes_comerciales s join auth.users u on lower(u.email)=lower(s.email) where s.id=p_solicitud and u.id=a and s.estado in ('recibida','revision','pendiente_pago')) then raise exception 'Solicitud no autorizada' using errcode='42501'; end if;
 return jsonb_build_object('listo', (select obligatorio from erp_control.legal_control where singleton) and (select count(*)=5 from erp_control.legal_vigentes),'documentos',coalesce((select jsonb_agg(jsonb_build_object('id',e.id,'codigo',e.codigo,'version',e.version,'titulo',e.titulo,'contenido',e.contenido) order by e.codigo) from erp_control.legal_vigentes v join erp_control.legal_ediciones e on e.id=v.edicion_id where (select obligatorio from erp_control.legal_control where singleton)),'[]'::jsonb));
end $$;
revoke all on function public.erp_solicitud_legal_pendientes(uuid) from public,anon,authenticated;
grant execute on function public.erp_solicitud_legal_pendientes(uuid) to authenticated;
