begin;
create table erp_control.inicio_guiado (
 empresa_id uuid not null references erp_saas.empresas(id),
 usuario_id uuid not null references auth.users(id),
 paso text not null check(paso in ('empresa','contacto','seguridad','respaldo','fiscal','catalogo','bancos','banco-base','clientes','crm','ingresos','gastos','proveedores','compras','inventario','proyectos','activos','cxc','cxp','nomina')),
 revisado boolean not null,
 actualizado_en timestamptz not null default clock_timestamp(),
 primary key(empresa_id,usuario_id,paso)
);
alter table erp_control.inicio_guiado enable row level security;
revoke all on erp_control.inicio_guiado from public,anon,authenticated;
create function erp_control.inicio_guiado_progreso(p_empresa uuid,p_paso text default null,p_revisado boolean default null,p_reiniciar boolean default false) returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.legal_actor(); d jsonb;
begin
 d:=erp_control.plan_contexto(p_empresa);
 if d->>'vigente' is distinct from 'true' then raise exception 'Plan no vigente' using errcode='42501';end if;
 if p_reiniciar is true and p_paso is null and p_revisado is null then
 delete from erp_control.inicio_guiado where empresa_id=p_empresa and usuario_id=a;
 elsif p_paso is not null and p_revisado is not null and p_reiniciar is false then
 insert into erp_control.inicio_guiado(empresa_id,usuario_id,paso,revisado) values(p_empresa,a,p_paso,p_revisado)
 on conflict(empresa_id,usuario_id,paso) do update set revisado=excluded.revisado,actualizado_en=clock_timestamp();
 elsif p_paso is not null or p_revisado is not null or p_reiniciar is distinct from false then raise exception 'Solicitud inválida' using errcode='22023';end if;
 return jsonb_build_object('empresa_id',p_empresa,'revisados',coalesce((select jsonb_agg(paso order by paso) from erp_control.inicio_guiado where empresa_id=p_empresa and usuario_id=a and revisado),'[]'::jsonb));
end $$;
create function public.erp_inicio_guiado(p_empresa uuid,p_paso text default null,p_revisado boolean default null,p_reiniciar boolean default false) returns jsonb language sql security invoker set search_path='' as $$select erp_control.inicio_guiado_progreso(p_empresa,p_paso,p_revisado,p_reiniciar)$$;
revoke all on function erp_control.inicio_guiado_progreso(uuid,text,boolean,boolean),public.erp_inicio_guiado(uuid,text,boolean,boolean) from public,anon,authenticated;
grant execute on function erp_control.inicio_guiado_progreso(uuid,text,boolean,boolean),public.erp_inicio_guiado(uuid,text,boolean,boolean) to authenticated;
commit;