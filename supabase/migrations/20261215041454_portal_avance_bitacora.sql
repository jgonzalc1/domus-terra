-- Aplicada en producción el 15-dic-2026 (versión 20261215041454) con autorización del propietario.
-- SEC-011 · Fase 2 · PR 3: reportes de avance y bitácora con fotos desde el Portal del Arquitecto.
-- Autorizado por el propietario el 14-dic-2026 («procede con el punto 3 y demás»); sin gastos ni pagos.
--
-- Diseño: el portal NO escribe en las tablas que sincroniza el ERP (proyectos, bitacora_obra). Si lo hiciera,
-- la sincronización del ERP se pausaría por conflicto de versión. Los reportes quedan en tablas propias y el
-- administrador los aplica o descarta desde el ERP (Configuración → Equipo de obra → Reportes de obra).
--
-- Fotos: bucket privado `portal-obra` sin políticas para clientes. Las subidas y las vistas pasan por la Edge
-- Function erp-portal-fotos, que pide autorización a estas RPC con la sesión del usuario y luego emite URL
-- firmadas de corta duración. Ruta: <empresa>/<proyecto>/<usuario>/<uuid>.<ext>.
--
-- Reversión: ver security/SEC-011-status.md («Reversión del PR 3»).

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('portal-obra','portal-obra',false,5242880,array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;

create table erp_multi.portal_fotos(
 ruta text primary key check (length(ruta) between 10 and 400),
 empresa_id uuid not null references erp_saas.empresas(id) on delete restrict,
 proyecto_id text not null,
 autor uuid not null references auth.users(id) on delete restrict,
 tipo text not null check (tipo in ('image/jpeg','image/png','image/webp')),
 reservada_en timestamptz not null default now(),
 bitacora_id uuid
);
create index portal_fotos_autor on erp_multi.portal_fotos(autor,reservada_en desc);
create index portal_fotos_empresa on erp_multi.portal_fotos(empresa_id,reservada_en desc);

create table erp_multi.portal_avances(
 id uuid primary key default gen_random_uuid(),
 empresa_id uuid not null references erp_saas.empresas(id) on delete restrict,
 proyecto_id text not null,
 actividad_id text not null check (length(actividad_id) between 1 and 120),
 actividad text,
 avance_erp numeric,
 avance numeric not null check (avance between 0 and 100),
 nota text check (nota is null or length(nota)<=1000),
 autor uuid not null references auth.users(id) on delete restrict,
 creado_en timestamptz not null default now(),
 estado text not null default 'reportado' check (estado in ('reportado','aplicado','descartado')),
 revisado_por uuid,
 revisado_en timestamptz
);
create index portal_avances_proyecto on erp_multi.portal_avances(empresa_id,proyecto_id,creado_en desc);
create index portal_avances_pendientes on erp_multi.portal_avances(empresa_id,creado_en desc) where estado='reportado';

create table erp_multi.portal_bitacora(
 id uuid primary key default gen_random_uuid(),
 empresa_id uuid not null references erp_saas.empresas(id) on delete restrict,
 proyecto_id text not null,
 fecha date not null,
 clima text check (clima is null or length(clima)<=60),
 personal integer check (personal is null or personal between 0 and 2000),
 descripcion text not null check (length(descripcion) between 1 and 4000),
 incidencias text check (incidencias is null or length(incidencias)<=2000),
 fotos text[] not null default '{}' check (cardinality(fotos)<=10),
 autor uuid not null references auth.users(id) on delete restrict,
 creado_en timestamptz not null default now(),
 estado text not null default 'nuevo' check (estado in ('nuevo','incorporado','descartado')),
 revisado_por uuid,
 revisado_en timestamptz
);
create index portal_bitacora_proyecto on erp_multi.portal_bitacora(empresa_id,proyecto_id,fecha desc);
create index portal_bitacora_pendientes on erp_multi.portal_bitacora(empresa_id,creado_en desc) where estado='nuevo';

alter table erp_multi.portal_fotos enable row level security;
alter table erp_multi.portal_avances enable row level security;
alter table erp_multi.portal_bitacora enable row level security;
revoke all on erp_multi.portal_fotos,erp_multi.portal_avances,erp_multi.portal_bitacora from public,anon,authenticated;

-- Fotos -----------------------------------------------------------------------------------------------------
create function public.erp_portal_reservar_foto(p_empresa uuid,p_proyecto text,p_tipo text) returns text
language plpgsql security definer set search_path='' as $$
declare a uuid:=auth.uid(); ruta text;
begin
 if a is null or p_empresa is null or p_proyecto is null or not erp_multi.puede_ver_proyecto(p_empresa,p_proyecto) then raise exception 'Proyecto no disponible' using errcode='42501'; end if;
 if p_proyecto !~ '^[A-Za-z0-9_-]{1,120}$' then raise exception 'Proyecto inválido' using errcode='22023'; end if;
 if p_tipo not in ('image/jpeg','image/png','image/webp') then raise exception 'Formato de imagen no permitido' using errcode='22023'; end if;
 perform pg_advisory_xact_lock(hashtextextended('portal_foto:'||p_empresa::text,0));
 if (select count(*) from erp_multi.portal_fotos f where f.autor=a and f.reservada_en>now()-interval '1 day')>=60 then raise exception 'Límite de 60 fotos por día alcanzado' using errcode='P0001'; end if;
 if (select count(*) from erp_multi.portal_fotos f where f.empresa_id=p_empresa and f.reservada_en>now()-interval '1 day')>=300 then raise exception 'Límite diario de fotos de la empresa alcanzado' using errcode='P0001'; end if;
 ruta:=p_empresa::text||'/'||p_proyecto||'/'||a::text||'/'||gen_random_uuid()::text||case p_tipo when 'image/png' then '.png' when 'image/webp' then '.webp' else '.jpg' end;
 insert into erp_multi.portal_fotos(ruta,empresa_id,proyecto_id,autor,tipo) values(ruta,p_empresa,p_proyecto,a,p_tipo);
 return ruta;
end $$;

-- Devuelve solo las rutas que la persona puede ver: administrador de la empresa o integrante asignado al proyecto.
create function public.erp_portal_autorizar_fotos(p_rutas text[]) returns text[]
language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or p_rutas is null or cardinality(p_rutas)>50 then raise exception 'Solicitud inválida' using errcode='42501'; end if;
 return coalesce((select array_agg(f.ruta order by f.ruta) from erp_multi.portal_fotos f
   where f.ruta=any(p_rutas) and (erp_multi.es_admin_empresa(f.empresa_id) or erp_multi.puede_ver_proyecto(f.empresa_id,f.proyecto_id))),'{}'::text[]);
end $$;

-- Reportes del portal ---------------------------------------------------------------------------------------
create function public.erp_portal_reportar_avance(p_empresa uuid,p_proyecto text,p_actividad text,p_avance numeric,p_nota text) returns uuid
language plpgsql security definer set search_path='' as $$
declare a uuid:=auth.uid(); act jsonb; id_rep uuid; nota text:=nullif(btrim(coalesce(p_nota,'')),'');
begin
 if a is null or p_empresa is null or p_proyecto is null or not erp_multi.puede_ver_proyecto(p_empresa,p_proyecto) then raise exception 'Proyecto no disponible' using errcode='42501'; end if;
 if p_avance is null or p_avance<0 or p_avance>100 then raise exception 'El avance debe estar entre 0 y 100' using errcode='22023'; end if;
 if nota is not null and length(nota)>1000 then raise exception 'Nota demasiado larga' using errcode='22023'; end if;
 select x into act from erp_multi.proyectos p,
   jsonb_array_elements(case when jsonb_typeof(p.actividades)='array' then p.actividades else '[]'::jsonb end) x
  where p.empresa_id=p_empresa and p.id=p_proyecto and x->>'id'=p_actividad limit 1;
 if act is null then raise exception 'Actividad no encontrada' using errcode='P0002'; end if;
 if (select count(*) from erp_multi.portal_avances r where r.autor=a and r.creado_en>now()-interval '1 day')>=100 then raise exception 'Límite de 100 reportes por día alcanzado' using errcode='P0001'; end if;
 insert into erp_multi.portal_avances(empresa_id,proyecto_id,actividad_id,actividad,avance_erp,avance,nota,autor)
 values(p_empresa,p_proyecto,p_actividad,left(coalesce(act->>'nombre',act->>'descripcion'),200),
        case when (act->>'avance')~'^-?[0-9]+(\.[0-9]+)?$' then (act->>'avance')::numeric end,round(p_avance,1),nota,a)
 returning id into id_rep;
 return id_rep;
end $$;

create function public.erp_portal_registrar_bitacora(p_empresa uuid,p_proyecto text,p_fecha date,p_clima text,p_personal integer,p_descripcion text,p_incidencias text,p_fotos text[]) returns uuid
language plpgsql security definer set search_path='' as $$
declare a uuid:=auth.uid(); id_bit uuid; fotos text[]:=coalesce(p_fotos,'{}'::text[]); desc_ text:=btrim(coalesce(p_descripcion,''));
begin
 if a is null or p_empresa is null or p_proyecto is null or not erp_multi.puede_ver_proyecto(p_empresa,p_proyecto) then raise exception 'Proyecto no disponible' using errcode='42501'; end if;
 if p_fecha is null or p_fecha<current_date-30 or p_fecha>current_date+1 then raise exception 'La fecha debe estar dentro de los últimos 30 días' using errcode='22023'; end if;
 if length(desc_) not between 1 and 4000 or length(coalesce(p_incidencias,''))>2000 or length(coalesce(p_clima,''))>60 or (p_personal is not null and p_personal not between 0 and 2000) then raise exception 'Datos de bitácora inválidos' using errcode='22023'; end if;
 if cardinality(fotos)>10 or (select count(distinct x) from unnest(fotos) x)<>cardinality(fotos) then raise exception 'Fotos inválidas' using errcode='22023'; end if;
 if exists(select 1 from unnest(fotos) x where not exists(
     select 1 from erp_multi.portal_fotos f join storage.objects o on o.bucket_id='portal-obra' and o.name=f.ruta
      where f.ruta=x and f.autor=a and f.empresa_id=p_empresa and f.proyecto_id=p_proyecto and f.bitacora_id is null)) then
  raise exception 'Una de las fotos no se subió correctamente; vuelva a adjuntarla' using errcode='22023';
 end if;
 if (select count(*) from erp_multi.portal_bitacora b where b.autor=a and b.creado_en>now()-interval '1 day')>=30 then raise exception 'Límite de 30 registros de bitácora por día alcanzado' using errcode='P0001'; end if;
 insert into erp_multi.portal_bitacora(empresa_id,proyecto_id,fecha,clima,personal,descripcion,incidencias,fotos,autor)
 values(p_empresa,p_proyecto,p_fecha,nullif(btrim(coalesce(p_clima,'')),''),p_personal,desc_,nullif(btrim(coalesce(p_incidencias,'')),''),fotos,a)
 returning id into id_bit;
 update erp_multi.portal_fotos set bitacora_id=id_bit where ruta=any(fotos);
 return id_bit;
end $$;

create function public.erp_portal_reportes(p_empresa uuid,p_proyecto text) returns jsonb
language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or p_empresa is null or p_proyecto is null or not erp_multi.puede_ver_proyecto(p_empresa,p_proyecto) then raise exception 'Proyecto no disponible' using errcode='42501'; end if;
 return jsonb_build_object(
  'avances',coalesce((select jsonb_agg(jsonb_build_object('id',r.id,'actividad_id',r.actividad_id,'actividad',r.actividad,'avance',r.avance,'avance_erp',r.avance_erp,
     'nota',r.nota,'autor',u.email,'propio',r.autor=auth.uid(),'creado_en',r.creado_en,'estado',r.estado) order by r.creado_en desc)
    from (select * from erp_multi.portal_avances r0 where r0.empresa_id=p_empresa and r0.proyecto_id=p_proyecto order by r0.creado_en desc limit 50) r
    left join auth.users u on u.id=r.autor),'[]'::jsonb),
  'bitacora',coalesce((select jsonb_agg(jsonb_build_object('id',b.id,'fecha',b.fecha,'clima',b.clima,'personal',b.personal,'descripcion',b.descripcion,
     'incidencias',b.incidencias,'fotos',to_jsonb(b.fotos),'autor',u.email,'propio',b.autor=auth.uid(),'creado_en',b.creado_en,'estado',b.estado) order by b.fecha desc,b.creado_en desc)
    from (select * from erp_multi.portal_bitacora b0 where b0.empresa_id=p_empresa and b0.proyecto_id=p_proyecto order by b0.fecha desc,b0.creado_en desc limit 30) b
    left join auth.users u on u.id=b.autor),'[]'::jsonb));
end $$;

-- Bandeja del administrador ---------------------------------------------------------------------------------
create function public.erp_equipo_reportes(p_empresa uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or not erp_multi.es_admin_empresa(p_empresa) then raise exception 'Requiere administrador de la empresa con doble factor' using errcode='42501'; end if;
 return jsonb_build_object(
  'avances',coalesce((select jsonb_agg(jsonb_build_object('id',r.id,'proyecto_id',r.proyecto_id,'proyecto',p.nombre,'actividad_id',r.actividad_id,'actividad',r.actividad,
     'avance',r.avance,'avance_erp',r.avance_erp,'nota',r.nota,'autor',u.email,'creado_en',r.creado_en,'estado',r.estado) order by r.creado_en desc)
    from erp_multi.portal_avances r left join erp_multi.proyectos p on p.empresa_id=r.empresa_id and p.id=r.proyecto_id left join auth.users u on u.id=r.autor
    where r.empresa_id=p_empresa and (r.estado='reportado' or r.revisado_en>now()-interval '14 days')),'[]'::jsonb),
  'bitacora',coalesce((select jsonb_agg(jsonb_build_object('id',b.id,'proyecto_id',b.proyecto_id,'proyecto',p.nombre,'fecha',b.fecha,'clima',b.clima,'personal',b.personal,
     'descripcion',b.descripcion,'incidencias',b.incidencias,'fotos',to_jsonb(b.fotos),'autor',u.email,'creado_en',b.creado_en,'estado',b.estado) order by b.creado_en desc)
    from erp_multi.portal_bitacora b left join erp_multi.proyectos p on p.empresa_id=b.empresa_id and p.id=b.proyecto_id left join auth.users u on u.id=b.autor
    where b.empresa_id=p_empresa and (b.estado='nuevo' or b.revisado_en>now()-interval '14 days')),'[]'::jsonb));
end $$;

create function public.erp_equipo_revisar_reporte(p_tipo text,p_id uuid,p_estado text) returns boolean
language plpgsql security definer set search_path='' as $$
declare a uuid:=auth.uid(); emp uuid;
begin
 if p_tipo='avance' then
  select empresa_id into emp from erp_multi.portal_avances where id=p_id;
  if a is null or emp is null or not erp_multi.es_admin_empresa(emp) then raise exception 'Requiere administrador de la empresa con doble factor' using errcode='42501'; end if;
  if p_estado not in ('aplicado','descartado') then raise exception 'Estado inválido' using errcode='22023'; end if;
  update erp_multi.portal_avances set estado=p_estado,revisado_por=a,revisado_en=now() where id=p_id and estado='reportado';
 elsif p_tipo='bitacora' then
  select empresa_id into emp from erp_multi.portal_bitacora where id=p_id;
  if a is null or emp is null or not erp_multi.es_admin_empresa(emp) then raise exception 'Requiere administrador de la empresa con doble factor' using errcode='42501'; end if;
  if p_estado not in ('incorporado','descartado') then raise exception 'Estado inválido' using errcode='22023'; end if;
  update erp_multi.portal_bitacora set estado=p_estado,revisado_por=a,revisado_en=now() where id=p_id and estado='nuevo';
 else
  raise exception 'Tipo inválido' using errcode='22023';
 end if;
 if found then insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'portal_revisar_'||p_tipo,emp::text||'/'||p_id::text,'{}',jsonb_build_object('estado',p_estado)); end if;
 return found;
end $$;

revoke all on function public.erp_portal_reservar_foto(uuid,text,text) from public,anon,authenticated,service_role;
revoke all on function public.erp_portal_autorizar_fotos(text[]) from public,anon,authenticated,service_role;
revoke all on function public.erp_portal_reportar_avance(uuid,text,text,numeric,text) from public,anon,authenticated,service_role;
revoke all on function public.erp_portal_registrar_bitacora(uuid,text,date,text,integer,text,text,text[]) from public,anon,authenticated,service_role;
revoke all on function public.erp_portal_reportes(uuid,text) from public,anon,authenticated,service_role;
revoke all on function public.erp_equipo_reportes(uuid) from public,anon,authenticated,service_role;
revoke all on function public.erp_equipo_revisar_reporte(text,uuid,text) from public,anon,authenticated,service_role;
grant execute on function public.erp_portal_reservar_foto(uuid,text,text) to authenticated;
grant execute on function public.erp_portal_autorizar_fotos(text[]) to authenticated;
grant execute on function public.erp_portal_reportar_avance(uuid,text,text,numeric,text) to authenticated;
grant execute on function public.erp_portal_registrar_bitacora(uuid,text,date,text,integer,text,text,text[]) to authenticated;
grant execute on function public.erp_portal_reportes(uuid,text) to authenticated;
grant execute on function public.erp_equipo_reportes(uuid) to authenticated;
grant execute on function public.erp_equipo_revisar_reporte(text,uuid,text) to authenticated;
