-- Envío de cotizaciones y facturas por correo (Edge Function erp-enviar-documento).
-- La reserva se ejecuta con la sesión del usuario: exige administrador de la empresa con MFA (aal2),
-- comprueba que el documento pertenezca a la empresa, toma el destinatario de la base de datos,
-- limita la frecuencia y deja registro. El servidor solo cierra la reserva con su resultado.
create table erp_control.envios_documento(
 id uuid primary key default gen_random_uuid(),
 empresa_id uuid not null references erp_saas.empresas(id) on delete restrict,
 actor uuid not null,
 tipo text not null check (tipo in ('cotizacion','factura')),
 documento_id text not null check (length(documento_id) between 1 and 120),
 destinatario text not null check (length(destinatario) between 3 and 254),
 estado text not null default 'reservado' check (estado in ('reservado','enviado','fallido')),
 proveedor_id text check (proveedor_id is null or length(proveedor_id)<=200),
 creado_en timestamptz not null default now(),
 actualizado_en timestamptz not null default now()
);
create index envios_documento_empresa_fecha on erp_control.envios_documento(empresa_id,creado_en desc);
create index envios_documento_doc on erp_control.envios_documento(empresa_id,tipo,documento_id,creado_en desc);
alter table erp_control.envios_documento enable row level security;
revoke all on erp_control.envios_documento from public,anon,authenticated;

create function public.erp_documento_reservar_envio(p_empresa uuid,p_tipo text,p_documento text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare a uuid:=auth.uid(); correo text; envio uuid;
begin
 if a is null or not erp_multi.es_admin_empresa(p_empresa) then raise exception 'Requiere administrador de la empresa con doble factor' using errcode='42501'; end if;
 if p_tipo not in ('cotizacion','factura') or p_documento is null or length(p_documento) not between 1 and 120 then raise exception 'Solicitud inválida' using errcode='22023'; end if;
 perform pg_advisory_xact_lock(hashtextextended('envio_documento:'||p_empresa::text,0));
 if p_tipo='cotizacion' then
  select nullif(btrim(coalesce(nullif(btrim(c.email),''),cl.email)),'') into correo
   from erp_multi.cotizaciones c left join erp_multi.clientes cl on cl.id=c.cliente_id and cl.empresa_id=c.empresa_id
   where c.id=p_documento and c.empresa_id=p_empresa;
  if not found then raise exception 'Documento no encontrado' using errcode='P0002'; end if;
 else
  select nullif(btrim(cl.email),'') into correo
   from erp_multi.ingresos i left join erp_multi.clientes cl on cl.id=i.cliente_id and cl.empresa_id=i.empresa_id
   where i.id=p_documento and i.empresa_id=p_empresa and i.tipo_documento='factura' and coalesce(i.estado,'')<>'anulado' and coalesce((i.datos_app->>'anulado')::boolean,false)=false;
  if not found then raise exception 'Documento no encontrado' using errcode='P0002'; end if;
 end if;
 correo:=lower(correo);
 if correo is null or correo !~ '^[a-z0-9.!#$%&''*+/=?^_`{|}~-]+@[a-z0-9-]+(\.[a-z0-9-]+)+$' or length(correo)>254 then raise exception 'El cliente no tiene un correo válido registrado' using errcode='22023'; end if;
 if exists(select 1 from erp_control.envios_documento e where e.empresa_id=p_empresa and e.tipo=p_tipo and e.documento_id=p_documento and e.estado<>'fallido' and e.creado_en>now()-interval '2 minutes') then raise exception 'Este documento se acaba de enviar; espere 2 minutos' using errcode='P0001'; end if;
 if (select count(*) from erp_control.envios_documento e where e.empresa_id=p_empresa and e.creado_en>now()-interval '1 hour')>=30 then raise exception 'Límite de 30 envíos por hora alcanzado' using errcode='P0001'; end if;
 if (select count(*) from erp_control.envios_documento e where e.empresa_id=p_empresa and e.creado_en>now()-interval '1 day')>=150 then raise exception 'Límite de 150 envíos por día alcanzado' using errcode='P0001'; end if;
 insert into erp_control.envios_documento(empresa_id,actor,tipo,documento_id,destinatario) values(p_empresa,a,p_tipo,p_documento,correo) returning id into envio;
 return jsonb_build_object('envio_id',envio,'destinatario',correo);
end $$;
revoke all on function public.erp_documento_reservar_envio(uuid,text,text) from public,anon,authenticated,service_role;
grant execute on function public.erp_documento_reservar_envio(uuid,text,text) to authenticated;

create function public.erp_documento_cerrar_envio(p_envio uuid,p_estado text,p_proveedor_id text) returns boolean
language plpgsql security definer set search_path='' as $$
begin
 if p_estado not in ('enviado','fallido') then raise exception 'Estado inválido' using errcode='22023'; end if;
 update erp_control.envios_documento set estado=p_estado,proveedor_id=left(p_proveedor_id,200),actualizado_en=now() where id=p_envio and estado='reservado';
 return found;
end $$;
revoke all on function public.erp_documento_cerrar_envio(uuid,text,text) from public,anon,authenticated,service_role;
grant execute on function public.erp_documento_cerrar_envio(uuid,text,text) to service_role;
