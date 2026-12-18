-- Aplicada en producción el 18-dic-2026 (versión 20261218214934) con autorización del propietario.
-- SEC-011: el Portal del Arquitecto entra con correo, contraseña y captcha, sin doble factor.
-- Decisión del propietario (tarjetas del 18-dic-2026). El ERP de administración conserva el doble factor:
-- es_admin_empresa sigue usando erp_control.sesion_multiempresa_vigente() (aal2) y no se toca.

-- Sesión válida para el portal: igual que sesion_multiempresa_vigente() pero sin exigir aal2.
create or replace function erp_control.sesion_portal_vigente() returns boolean
language sql stable security definer set search_path='' as $$
 select auth.uid() is not null and exists(select 1 from auth.sessions s join auth.users u on u.id=s.user_id
  where s.user_id=auth.uid() and s.id::text=auth.jwt()->>'session_id' and (s.not_after is null or s.not_after>now())
    and u.email_confirmed_at is not null and (u.banned_until is null or u.banned_until<=now()));
$$;
revoke all on function erp_control.sesion_portal_vigente() from public,anon,authenticated;

-- Solo el rol «Proyectos y obra»; lo usa erp_multi.puede_ver_proyecto (y por él todas las RPC del portal).
create or replace function erp_multi.es_miembro_proyectos(p_empresa uuid) returns boolean
language sql stable security definer set search_path='' as $$
 select erp_control.sesion_portal_vigente() and exists(
  select 1 from erp_saas.membresias m
   join erp_saas.empresas e on e.id=m.empresa_id
   join erp_saas.roles_catalogo r on r.clave=m.rol
  where m.empresa_id=p_empresa and m.usuario_id=auth.uid() and m.activa and e.activa and r.clave='proyectos' and r.habilitado)
$$;

create or replace function public.erp_portal_mis_proyectos() returns jsonb
language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or not erp_control.sesion_portal_vigente() then raise exception 'Requiere sesión válida' using errcode='42501'; end if;
 return coalesce((
  select jsonb_agg(jsonb_build_object('empresa_id',p.empresa_id,
    'empresa',coalesce(nullif(ie.datos->>'nombreEmpresa',''),nullif(ie.datos->>'razonSocial',''),'Empresa'),
    'proyecto_id',p.id,'codigo',p.codigo,'nombre',p.nombre,'estado',p.estado,'cliente',p.cliente_nombre,'ubicacion',p.ubicacion,
    'fecha_inicio',p.fecha_inicio,'fecha_fin_estimada',p.fecha_fin_estimada) order by p.nombre)
  from erp_multi.proyecto_asignaciones a
  join erp_multi.proyectos p on p.empresa_id=a.empresa_id and p.id=a.proyecto_id
  left join public.identidad_empresa ie on ie.empresa_id=a.empresa_id
  where a.usuario_id=auth.uid() and a.activa and erp_multi.puede_ver_proyecto(a.empresa_id,a.proyecto_id)),'[]'::jsonb);
end $$;

create or replace function public.erp_portal_aceptar_invitaciones() returns jsonb
language plpgsql security definer set search_path='' as $$
declare a uuid:=auth.uid(); correo text; i record; rol_actual text; activa_actual boolean; aceptadas int:=0; x text;
begin
 if a is null or not erp_control.sesion_portal_vigente() then raise exception 'Requiere sesión válida' using errcode='42501'; end if;
 select lower(u.email) into correo from auth.users u where u.id=a;
 if correo is null then raise exception 'Cuenta sin correo confirmado' using errcode='42501'; end if;
 for i in select * from erp_control.invitaciones_equipo v where v.email=correo and v.estado='enviada' and v.expira_en>now() order by v.creado_en for update loop
  if not exists(select 1 from erp_saas.empresas e where e.id=i.empresa_id and e.activa) then continue; end if;
  select m.rol,m.activa into rol_actual,activa_actual from erp_saas.membresias m where m.empresa_id=i.empresa_id and m.usuario_id=a;
  if found and rol_actual<>'proyectos' then
   update erp_control.invitaciones_equipo set estado='cancelada',actualizado_en=now() where id=i.id; continue;
  end if;
  if not found then
   insert into erp_saas.membresias(empresa_id,usuario_id,rol,activa) values(i.empresa_id,a,'proyectos',true);
  elsif not activa_actual then
   update erp_saas.membresias set activa=true where empresa_id=i.empresa_id and usuario_id=a;
  end if;
  foreach x in array i.proyectos loop
   if exists(select 1 from erp_multi.proyectos p where p.empresa_id=i.empresa_id and p.id=x)
      and not exists(select 1 from erp_multi.proyecto_asignaciones s where s.empresa_id=i.empresa_id and s.proyecto_id=x and s.usuario_id=a and s.activa) then
    insert into erp_multi.proyecto_asignaciones(empresa_id,proyecto_id,usuario_id,asignado_por) values(i.empresa_id,x,a,i.creado_por);
   end if;
  end loop;
  update erp_control.invitaciones_equipo set estado='aceptada',aceptada_por=a,aceptada_en=now(),actualizado_en=now() where id=i.id;
  insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'equipo_aceptar_invitacion',i.empresa_id::text||'/'||i.id::text,'{}',jsonb_build_object('rol','proyectos','proyectos',to_jsonb(i.proyectos)));
  aceptadas:=aceptadas+1;
 end loop;
 return jsonb_build_object('aceptadas',aceptadas);
end $$;
