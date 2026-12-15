-- Aplicada en producción el 15-dic-2026 (versión 20261215035609) con autorización del propietario.
-- SEC-011 · Fase 2 · PR 1: acceso del arquitecto por proyecto (rol «Proyectos y obra»).
-- Autorizado por el propietario el 14-dic-2026 (alcance V1 aprobado; sin gastos ni pagos).
--
-- Qué hace:
--  1. Habilita el rol existente `proyectos`. No le da acceso a ninguna tabla del ERP: las políticas RLS de
--     erp_multi siguen exigiendo `admin` y el ERP (index.html) sigue listando solo membresías `admin`.
--  2. Crea las asignaciones usuario ↔ proyecto y las invitaciones del equipo de obra.
--  3. Agrega funciones RPC: las del administrador (invitar, asignar, revocar, listar) y las del portal
--     (aceptar invitación, mis proyectos, resumen de un proyecto). Cada llamada del portal comprueba sesión MFA
--     vigente, membresía `proyectos` activa, plan con el módulo `proyectos` y asignación activa al proyecto.
--  4. El resumen separa COMPROMETIDO (OC aprobadas o recibidas aún no facturadas) de EJECUTADO (facturas y gastos
--     registrados; se informa además cuánto está pagado y cuánto por pagar). No cambia el cálculo del ERP.
--
-- Reversión: ver security/SEC-011-status.md («Reversión del PR 1»).

-- 1. Rol ------------------------------------------------------------------------------------------------
do $$
declare op uuid;
begin
 select usuario_id into op from erp_control.operadores where activo order by usuario_id limit 1;
 if op is null then raise exception 'Sin operador activo'; end if;
 update erp_saas.roles_catalogo set habilitado=true where clave='proyectos' and not habilitado;
 if found then
  insert into erp_control.auditoria(actor,accion,objetivo,antes,despues)
  values(op,'habilitar_rol','roles_catalogo/proyectos',jsonb_build_object('habilitado',false),
         jsonb_build_object('habilitado',true,'origen','autorizacion_propietario_2026-12-14','sec','SEC-011'));
 end if;
end $$;

-- 2. Datos ----------------------------------------------------------------------------------------------
-- Sin llave foránea a erp_multi.proyectos a propósito: el ERP reescribe proyectos por sincronización y una
-- llave con cascada borraría asignaciones. La existencia del proyecto se valida en cada RPC.
create table erp_multi.proyecto_asignaciones(
 id uuid primary key default gen_random_uuid(),
 empresa_id uuid not null references erp_saas.empresas(id) on delete restrict,
 proyecto_id text not null check (length(proyecto_id) between 1 and 120),
 usuario_id uuid not null references auth.users(id) on delete restrict,
 activa boolean not null default true,
 asignado_por uuid not null,
 asignado_en timestamptz not null default now(),
 revocado_por uuid,
 revocado_en timestamptz,
 constraint proyecto_asignaciones_revocacion check ((activa and revocado_en is null and revocado_por is null) or (not activa and revocado_en is not null and revocado_por is not null))
);
create unique index proyecto_asignaciones_unica_activa on erp_multi.proyecto_asignaciones(empresa_id,proyecto_id,usuario_id) where activa;
create index proyecto_asignaciones_usuario on erp_multi.proyecto_asignaciones(usuario_id) where activa;
alter table erp_multi.proyecto_asignaciones enable row level security;
revoke all on erp_multi.proyecto_asignaciones from public,anon,authenticated;

create table erp_control.invitaciones_equipo(
 id uuid primary key default gen_random_uuid(),
 empresa_id uuid not null references erp_saas.empresas(id) on delete restrict,
 email text not null check (email=lower(email) and length(email) between 3 and 254),
 rol text not null default 'proyectos' check (rol='proyectos'),
 proyectos text[] not null check (cardinality(proyectos) between 1 and 50),
 estado text not null default 'reservada' check (estado in ('reservada','enviada','aceptada','cancelada','fallida')),
 creado_por uuid not null,
 creado_en timestamptz not null default now(),
 expira_en timestamptz not null default now()+interval '7 days',
 aceptada_por uuid,
 aceptada_en timestamptz,
 actualizado_en timestamptz not null default now()
);
create index invitaciones_equipo_email on erp_control.invitaciones_equipo(email,estado);
create index invitaciones_equipo_empresa on erp_control.invitaciones_equipo(empresa_id,creado_en desc);
alter table erp_control.invitaciones_equipo enable row level security;
revoke all on erp_control.invitaciones_equipo from public,anon,authenticated;

-- 3. Funciones internas (no expuestas) ---------------------------------------------------------------------
create function erp_multi.plan_incluye_modulo(p_empresa uuid,p_modulo text) returns boolean
language sql stable security definer set search_path='' as $$
 select exists(
  select 1 from (
   select s.plan_codigo from erp_saas.suscripciones s
    where s.empresa_id=p_empresa and s.inicio_periodo<=now()
    order by (s.estado in ('activa','prueba') and s.fin_periodo>now()) desc,s.inicio_periodo desc,s.fin_periodo desc,s.id limit 1
  ) actual
  join erp_saas.plan_modulos pm on pm.plan_codigo=actual.plan_codigo and pm.modulo_codigo=p_modulo
  join erp_saas.modulos m on m.codigo=pm.modulo_codigo and m.habilitado)
$$;

create function erp_multi.es_miembro_proyectos(p_empresa uuid) returns boolean
language sql stable security definer set search_path='' as $$
 select erp_control.sesion_multiempresa_vigente() and exists(
  select 1 from erp_saas.membresias m
   join erp_saas.empresas e on e.id=m.empresa_id
   join erp_saas.roles_catalogo r on r.clave=m.rol
  where m.empresa_id=p_empresa and m.usuario_id=auth.uid() and m.activa and e.activa and r.clave='proyectos' and r.habilitado)
$$;

create function erp_multi.puede_ver_proyecto(p_empresa uuid,p_proyecto text) returns boolean
language sql stable security definer set search_path='' as $$
 select erp_multi.es_miembro_proyectos(p_empresa)
  and erp_multi.plan_incluye_modulo(p_empresa,'proyectos')
  and exists(select 1 from erp_multi.proyecto_asignaciones a
              where a.empresa_id=p_empresa and a.proyecto_id=p_proyecto and a.usuario_id=auth.uid() and a.activa)
  and exists(select 1 from erp_multi.proyectos p where p.empresa_id=p_empresa and p.id=p_proyecto)
$$;

-- Cálculos del proyecto, compartidos por el portal. Se marcan como internos.
create function erp_multi.proyecto_cifras(p_empresa uuid,p_proyecto text) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare pr record; presupuesto numeric:=0; comprometido numeric:=0; ejecutado numeric:=0; pagado numeric:=0;
 peso numeric:=0; suma numeric:=0; act jsonb; dias numeric;
begin
 select p.capitulos,p.actividades,p.presupuesto,p.monto_contratado into pr from erp_multi.proyectos p where p.empresa_id=p_empresa and p.id=p_proyecto;
 if not found then return null; end if;
 -- Presupuesto = suma de renglones de los capítulos (igual que calcPresupTotal del ERP).
 select coalesce(sum(case when jsonb_typeof(r->'total') in ('number','string') and (r->>'total')~'^-?[0-9]+(\.[0-9]+)?$' then (r->>'total')::numeric else 0 end),0)
   into presupuesto
   from jsonb_array_elements(case when jsonb_typeof(pr.capitulos)='array' then pr.capitulos else '[]'::jsonb end) c,
        jsonb_array_elements(case when jsonb_typeof(c->'renglones')='array' then c->'renglones' else '[]'::jsonb end) r;
 -- Ejecutado = gastos del proyecto no anulados (con o sin OC). Pagado = los que están en estado pagado.
 select coalesce(sum(g.monto),0), coalesce(sum(g.monto) filter (where g.estado='pagado'),0) into ejecutado,pagado
   from erp_multi.gastos g
  where g.empresa_id=p_empresa and g.proyecto_id=p_proyecto and coalesce(g.estado,'')<>'anulado'
    and coalesce((g.datos_app->>'anulado')::boolean,false)=false;
 -- Comprometido = saldo no facturado de las OC aprobadas o recibidas (borrador y anulada no cuentan).
 select coalesce(sum(greatest(coalesce(o.total,0)-coalesce((select sum(g.monto) from erp_multi.gastos g
            where g.empresa_id=o.empresa_id and g.oc_id=o.id and coalesce(g.estado,'')<>'anulado'
              and coalesce((g.datos_app->>'anulado')::boolean,false)=false),0),0)),0)
   into comprometido
   from erp_multi.ordenes_compra o
  where o.empresa_id=p_empresa and o.proyecto_id=p_proyecto and o.estado in ('aprobada','recibida_parcial','recibida');
 -- Avance físico ponderado por duración (igual que calcAvanceGantt del ERP).
 for act in select value from jsonb_array_elements(case when jsonb_typeof(pr.actividades)='array' then pr.actividades else '[]'::jsonb end) loop
  dias:=1;
  begin
   if coalesce(act->>'inicio','')<>'' and coalesce(act->>'fin','')<>'' then
    dias:=greatest(1,round(((act->>'fin')::date-(act->>'inicio')::date)::numeric));
   end if;
  exception when others then dias:=1; end;
  suma:=suma+dias*least(100,greatest(0,case when (act->>'avance')~'^-?[0-9]+(\.[0-9]+)?$' then (act->>'avance')::numeric else 0 end));
  peso:=peso+dias;
 end loop;
 return jsonb_build_object(
  'presupuesto',round(presupuesto,2),
  'comprometido',round(comprometido,2),
  'ejecutado',round(ejecutado,2),
  'pagado',round(pagado,2),
  'por_pagar',round(ejecutado-pagado,2),
  'saldo',round(presupuesto-comprometido-ejecutado,2),
  'avance_fisico',case when peso>0 then round(suma/peso) else 0 end,
  'avance_financiero',case when presupuesto>0 then round(ejecutado*100/presupuesto) else null end,
  'monto_contratado',pr.monto_contratado);
end $$;

revoke all on function erp_multi.plan_incluye_modulo(uuid,text) from public,anon,authenticated,service_role;
revoke all on function erp_multi.es_miembro_proyectos(uuid) from public,anon,authenticated,service_role;
revoke all on function erp_multi.puede_ver_proyecto(uuid,text) from public,anon,authenticated,service_role;
revoke all on function erp_multi.proyecto_cifras(uuid,text) from public,anon,authenticated,service_role;

-- 4. RPC del administrador ----------------------------------------------------------------------------------
create function public.erp_equipo_reservar_invitacion(p_empresa uuid,p_email text,p_proyectos text[]) returns jsonb
language plpgsql security definer set search_path='' as $$
declare a uuid:=auth.uid(); correo text:=lower(btrim(coalesce(p_email,''))); lista text[]; inv uuid; existente uuid; rol_actual text;
begin
 if a is null or not erp_multi.es_admin_empresa(p_empresa) then raise exception 'Requiere administrador de la empresa con doble factor' using errcode='42501'; end if;
 if not erp_multi.plan_incluye_modulo(p_empresa,'proyectos') then raise exception 'El plan de la empresa no incluye proyectos' using errcode='42501'; end if;
 if correo !~ '^[a-z0-9.!#$%&''*+/=?^_`{|}~-]+@[a-z0-9-]+(\.[a-z0-9-]+)+$' or length(correo)>254 then raise exception 'Correo inválido' using errcode='22023'; end if;
 if p_proyectos is null or exists(select 1 from unnest(p_proyectos) x where x is null or length(x) not between 1 and 120) then raise exception 'Proyectos inválidos' using errcode='22023'; end if;
 select array_agg(distinct x order by x) into lista from unnest(p_proyectos) x;
 if lista is null or cardinality(lista) not between 1 and 50 then raise exception 'Proyectos inválidos' using errcode='22023'; end if;
 if exists(select 1 from unnest(lista) x where not exists(select 1 from erp_multi.proyectos p where p.empresa_id=p_empresa and p.id=x)) then raise exception 'Proyecto no encontrado' using errcode='P0002'; end if;
 select u.id into existente from auth.users u where lower(u.email)=correo;
 if existente is not null then
  select m.rol into rol_actual from erp_saas.membresias m where m.empresa_id=p_empresa and m.usuario_id=existente and m.activa;
  if rol_actual is not null and rol_actual<>'proyectos' then raise exception 'Ese correo ya tiene otro rol en la empresa' using errcode='22023'; end if;
 end if;
 perform pg_advisory_xact_lock(hashtextextended('invitacion_equipo:'||p_empresa::text,0));
 if (select count(*) from erp_control.invitaciones_equipo i where i.empresa_id=p_empresa and i.creado_en>now()-interval '1 day')>=20 then raise exception 'Límite de 20 invitaciones por día alcanzado' using errcode='P0001'; end if;
 if exists(select 1 from erp_control.invitaciones_equipo i where i.empresa_id=p_empresa and i.email=correo and i.creado_en>now()-interval '2 minutes' and i.estado<>'fallida') then raise exception 'Ya se envió una invitación a ese correo; espere 2 minutos' using errcode='P0001'; end if;
 update erp_control.invitaciones_equipo set estado='cancelada',actualizado_en=now() where empresa_id=p_empresa and email=correo and estado in ('reservada','enviada');
 insert into erp_control.invitaciones_equipo(empresa_id,email,proyectos,creado_por) values(p_empresa,correo,lista,a) returning id into inv;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'equipo_invitar',p_empresa::text||'/'||inv::text,'{}',jsonb_build_object('email',correo,'rol','proyectos','proyectos',to_jsonb(lista)));
 return jsonb_build_object('invitacion_id',inv,'email',correo,'cuenta_existente',existente is not null);
end $$;

create function public.erp_equipo_cerrar_invitacion(p_invitacion uuid,p_estado text) returns boolean
language plpgsql security definer set search_path='' as $$
begin
 if p_estado not in ('enviada','fallida') then raise exception 'Estado inválido' using errcode='22023'; end if;
 update erp_control.invitaciones_equipo set estado=p_estado,actualizado_en=now() where id=p_invitacion and estado='reservada';
 return found;
end $$;

create function public.erp_equipo_cancelar_invitacion(p_invitacion uuid) returns boolean
language plpgsql security definer set search_path='' as $$
declare a uuid:=auth.uid(); emp uuid;
begin
 select empresa_id into emp from erp_control.invitaciones_equipo where id=p_invitacion;
 if a is null or emp is null or not erp_multi.es_admin_empresa(emp) then raise exception 'Requiere administrador de la empresa con doble factor' using errcode='42501'; end if;
 update erp_control.invitaciones_equipo set estado='cancelada',actualizado_en=now() where id=p_invitacion and estado in ('reservada','enviada');
 if found then insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'equipo_cancelar_invitacion',emp::text||'/'||p_invitacion::text,'{}','{"estado":"cancelada"}'); end if;
 return found;
end $$;

create function public.erp_equipo_asignar(p_empresa uuid,p_usuario uuid,p_proyecto text) returns uuid
language plpgsql security definer set search_path='' as $$
declare a uuid:=auth.uid(); id_asig uuid;
begin
 if a is null or not erp_multi.es_admin_empresa(p_empresa) then raise exception 'Requiere administrador de la empresa con doble factor' using errcode='42501'; end if;
 if not exists(select 1 from erp_saas.membresias m where m.empresa_id=p_empresa and m.usuario_id=p_usuario and m.activa and m.rol='proyectos') then raise exception 'El usuario no pertenece al equipo de obra' using errcode='22023'; end if;
 if not exists(select 1 from erp_multi.proyectos p where p.empresa_id=p_empresa and p.id=p_proyecto) then raise exception 'Proyecto no encontrado' using errcode='P0002'; end if;
 select id into id_asig from erp_multi.proyecto_asignaciones where empresa_id=p_empresa and proyecto_id=p_proyecto and usuario_id=p_usuario and activa;
 if found then return id_asig; end if;
 insert into erp_multi.proyecto_asignaciones(empresa_id,proyecto_id,usuario_id,asignado_por) values(p_empresa,p_proyecto,p_usuario,a) returning id into id_asig;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'equipo_asignar',p_empresa::text||'/'||p_proyecto||'/'||p_usuario::text,'{}',jsonb_build_object('asignacion',id_asig));
 return id_asig;
end $$;

create function public.erp_equipo_revocar(p_asignacion uuid) returns boolean
language plpgsql security definer set search_path='' as $$
declare a uuid:=auth.uid(); r record;
begin
 select * into r from erp_multi.proyecto_asignaciones where id=p_asignacion;
 if a is null or r.id is null or not erp_multi.es_admin_empresa(r.empresa_id) then raise exception 'Requiere administrador de la empresa con doble factor' using errcode='42501'; end if;
 update erp_multi.proyecto_asignaciones set activa=false,revocado_por=a,revocado_en=now() where id=p_asignacion and activa;
 if found then insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'equipo_revocar',r.empresa_id::text||'/'||r.proyecto_id||'/'||r.usuario_id::text,'{"activa":true}','{"activa":false}'); end if;
 return found;
end $$;

-- Desactiva al integrante del equipo de obra (solo rol proyectos) y revoca todas sus asignaciones.
create function public.erp_equipo_desactivar(p_empresa uuid,p_usuario uuid) returns boolean
language plpgsql security definer set search_path='' as $$
declare a uuid:=auth.uid();
begin
 if a is null or not erp_multi.es_admin_empresa(p_empresa) then raise exception 'Requiere administrador de la empresa con doble factor' using errcode='42501'; end if;
 update erp_saas.membresias set activa=false where empresa_id=p_empresa and usuario_id=p_usuario and rol='proyectos' and activa;
 if not found then return false; end if;
 update erp_multi.proyecto_asignaciones set activa=false,revocado_por=a,revocado_en=now() where empresa_id=p_empresa and usuario_id=p_usuario and activa;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'equipo_desactivar',p_empresa::text||'/'||p_usuario::text,'{"activa":true}','{"activa":false}');
 return true;
end $$;

create function public.erp_equipo_listar(p_empresa uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or not erp_multi.es_admin_empresa(p_empresa) then raise exception 'Requiere administrador de la empresa con doble factor' using errcode='42501'; end if;
 return jsonb_build_object(
  'miembros',coalesce((select jsonb_agg(jsonb_build_object('usuario_id',m.usuario_id,'email',u.email,'activa',m.activa,'desde',m.creada_en,
     'asignaciones',coalesce((select jsonb_agg(jsonb_build_object('id',a.id,'proyecto_id',a.proyecto_id,'proyecto',p.nombre,'desde',a.asignado_en) order by p.nombre)
        from erp_multi.proyecto_asignaciones a left join erp_multi.proyectos p on p.empresa_id=a.empresa_id and p.id=a.proyecto_id
        where a.empresa_id=m.empresa_id and a.usuario_id=m.usuario_id and a.activa),'[]'::jsonb)) order by u.email)
    from erp_saas.membresias m join auth.users u on u.id=m.usuario_id where m.empresa_id=p_empresa and m.rol='proyectos'),'[]'::jsonb),
  'invitaciones',coalesce((select jsonb_agg(jsonb_build_object('id',i.id,'email',i.email,'estado',case when i.estado in ('reservada','enviada') and i.expira_en<now() then 'vencida' else i.estado end,'proyectos',to_jsonb(i.proyectos),'creado_en',i.creado_en,'expira_en',i.expira_en) order by i.creado_en desc)
    from erp_control.invitaciones_equipo i where i.empresa_id=p_empresa and i.creado_en>now()-interval '60 days'),'[]'::jsonb));
end $$;

-- 5. RPC del portal ----------------------------------------------------------------------------------------
-- El invitado la ejecuta después de iniciar sesión con MFA. Solo acepta invitaciones dirigidas a su correo.
create function public.erp_portal_aceptar_invitaciones() returns jsonb
language plpgsql security definer set search_path='' as $$
declare a uuid:=auth.uid(); correo text; i record; rol_actual text; activa_actual boolean; aceptadas int:=0; x text;
begin
 if a is null or not erp_control.sesion_multiempresa_vigente() then raise exception 'Requiere sesión con doble factor' using errcode='42501'; end if;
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

create function public.erp_portal_mis_proyectos() returns jsonb
language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or not erp_control.sesion_multiempresa_vigente() then raise exception 'Requiere sesión con doble factor' using errcode='42501'; end if;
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

create function public.erp_portal_proyecto(p_empresa uuid,p_proyecto text) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare p record;
begin
 if auth.uid() is null or p_empresa is null or p_proyecto is null or not erp_multi.puede_ver_proyecto(p_empresa,p_proyecto) then
  raise exception 'Proyecto no disponible' using errcode='42501';
 end if;
 select * into p from erp_multi.proyectos x where x.empresa_id=p_empresa and x.id=p_proyecto;
 return jsonb_build_object(
  'proyecto',jsonb_build_object('empresa_id',p.empresa_id,'id',p.id,'codigo',p.codigo,'nombre',p.nombre,'estado',p.estado,'tipo',p.tipo,
     'cliente',p.cliente_nombre,'ubicacion',p.ubicacion,'descripcion',p.descripcion,'responsable',p.responsable,
     'fecha_inicio',p.fecha_inicio,'fecha_fin_estimada',p.fecha_fin_estimada,'fecha_fin_real',p.fecha_fin_real),
  'cifras',erp_multi.proyecto_cifras(p_empresa,p_proyecto),
  'capitulos',coalesce((select jsonb_agg(jsonb_build_object('nombre',c->>'nombre','codigo',c->>'codigo',
      'renglones',coalesce((select jsonb_agg(jsonb_build_object('id',r->>'id','codigo',r->>'codigo','descripcion',coalesce(r->>'descripcion',r->>'desc'),
         'unidad',r->>'unidad','cantidad',r->'cantidad','total',r->'total'))
        from jsonb_array_elements(case when jsonb_typeof(c->'renglones')='array' then c->'renglones' else '[]'::jsonb end) r),'[]'::jsonb)))
     from jsonb_array_elements(case when jsonb_typeof(p.capitulos)='array' then p.capitulos else '[]'::jsonb end) c),'[]'::jsonb),
  'actividades',coalesce((select jsonb_agg(jsonb_build_object('id',x->>'id','nombre',coalesce(x->>'nombre',x->>'descripcion'),'inicio',x->>'inicio','fin',x->>'fin','avance',x->'avance'))
     from jsonb_array_elements(case when jsonb_typeof(p.actividades)='array' then p.actividades else '[]'::jsonb end) x),'[]'::jsonb),
  'ordenes_compra',coalesce((select jsonb_agg(jsonb_build_object('id',o.id,'numero',o.numero,'fecha',o.fecha,'fecha_entrega',o.fecha_entrega,
      'proveedor',coalesce(pv.nombre,o.proveedor),'total',o.total,'estado',o.estado) order by o.fecha desc nulls last,o.numero desc)
     from erp_multi.ordenes_compra o left join erp_multi.proveedores pv on pv.empresa_id=o.empresa_id and pv.id=o.proveedor_id
     where o.empresa_id=p_empresa and o.proyecto_id=p_proyecto and o.estado<>'borrador'),'[]'::jsonb),
  'gastos',coalesce((select jsonb_agg(jsonb_build_object('id',g.id,'fecha',g.fecha,'documento',g.numero_documento,'concepto',g.concepto,
      'proveedor',pv.nombre,'total',g.monto,'estado',g.estado,'oc_id',g.oc_id,'renglon_id',g.renglon_id) order by g.fecha desc nulls last)
     from erp_multi.gastos g left join erp_multi.proveedores pv on pv.empresa_id=g.empresa_id and pv.id=g.proveedor_id
     where g.empresa_id=p_empresa and g.proyecto_id=p_proyecto and coalesce(g.estado,'')<>'anulado' and coalesce((g.datos_app->>'anulado')::boolean,false)=false),'[]'::jsonb),
  'bitacora',coalesce((select jsonb_agg(jsonb_build_object('id',b.id,'fecha',b.fecha,'tipo',b.tipo,'clima',b.clima,'residente',b.residente,
      'descripcion',b.descripcion,'incidencias',b.incidencias,'personal',b.personal,'avance',b.avance) order by b.fecha desc nulls last,b.created_at desc)
     from (select * from erp_multi.bitacora_obra b0 where b0.empresa_id=p_empresa and b0.proyecto_id=p_proyecto order by b0.fecha desc nulls last,b0.created_at desc limit 60) b),'[]'::jsonb));
end $$;

revoke all on function public.erp_equipo_reservar_invitacion(uuid,text,text[]) from public,anon,authenticated,service_role;
revoke all on function public.erp_equipo_cerrar_invitacion(uuid,text) from public,anon,authenticated,service_role;
revoke all on function public.erp_equipo_cancelar_invitacion(uuid) from public,anon,authenticated,service_role;
revoke all on function public.erp_equipo_asignar(uuid,uuid,text) from public,anon,authenticated,service_role;
revoke all on function public.erp_equipo_revocar(uuid) from public,anon,authenticated,service_role;
revoke all on function public.erp_equipo_desactivar(uuid,uuid) from public,anon,authenticated,service_role;
revoke all on function public.erp_equipo_listar(uuid) from public,anon,authenticated,service_role;
revoke all on function public.erp_portal_aceptar_invitaciones() from public,anon,authenticated,service_role;
revoke all on function public.erp_portal_mis_proyectos() from public,anon,authenticated,service_role;
revoke all on function public.erp_portal_proyecto(uuid,text) from public,anon,authenticated,service_role;

grant execute on function public.erp_equipo_reservar_invitacion(uuid,text,text[]) to authenticated;
grant execute on function public.erp_equipo_cancelar_invitacion(uuid) to authenticated;
grant execute on function public.erp_equipo_asignar(uuid,uuid,text) to authenticated;
grant execute on function public.erp_equipo_revocar(uuid) to authenticated;
grant execute on function public.erp_equipo_desactivar(uuid,uuid) to authenticated;
grant execute on function public.erp_equipo_listar(uuid) to authenticated;
grant execute on function public.erp_portal_aceptar_invitaciones() to authenticated;
grant execute on function public.erp_portal_mis_proyectos() to authenticated;
grant execute on function public.erp_portal_proyecto(uuid,text) to authenticated;
grant execute on function public.erp_equipo_cerrar_invitacion(uuid,text) to service_role;
