-- Invitaciones de reunión (.ics) enviadas por el ERP (Edge Function erp-enviar-reunion).
-- Reutiliza el registro y los límites de erp_control.envios_documento: administrador con MFA,
-- la reunión y los destinatarios salen de la base de datos (proyecto.datos_app.reuniones, cliente,
-- correo de respuesta de la empresa); el navegador solo indica empresa, proyecto, reunión y acción.
alter table erp_control.envios_documento drop constraint envios_documento_tipo_check;
alter table erp_control.envios_documento add constraint envios_documento_tipo_check
 check (tipo in ('cotizacion','factura','reunion','reunion_cancelacion'));

create function public.erp_reunion_reservar_envio(p_empresa uuid,p_proyecto text,p_reunion text,p_accion text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare a uuid:=auth.uid(); p record; r jsonb; cli text; cli_id text; copia text; datos jsonb; envio uuid; doc text; v_tipo text; seq int; para text;
begin
 if a is null or not erp_multi.es_admin_empresa(p_empresa) then raise exception 'Requiere administrador de la empresa con doble factor' using errcode='42501'; end if;
 if p_accion not in ('enviar','cancelar') or p_proyecto !~ '^[A-Za-z0-9_.-]{1,60}$' or p_reunion !~ '^[A-Za-z0-9_.-]{1,58}$' then raise exception 'Solicitud inválida' using errcode='22023'; end if;
 v_tipo:=case p_accion when 'enviar' then 'reunion' else 'reunion_cancelacion' end;
 doc:=p_proyecto||'/'||p_reunion;
 perform pg_advisory_xact_lock(hashtextextended('envio_documento:'||p_empresa::text,0));
 select pr.id,pr.nombre,pr.cliente_id,pr.datos_app into p from erp_multi.proyectos pr where pr.empresa_id=p_empresa and pr.id=p_proyecto;
 if not found then raise exception 'Reunión no encontrada' using errcode='P0002'; end if;
 select x into r from jsonb_array_elements(case when jsonb_typeof(p.datos_app->'reuniones')='array' then p.datos_app->'reuniones' else '[]'::jsonb end) x where x->>'id'=p_reunion limit 1;
 if r is null then raise exception 'Reunión no encontrada' using errcode='P0002'; end if;
 if coalesce(r->>'fecha','') !~ '^\d{4}-\d{2}-\d{2}$' or coalesce(r->>'hora','') !~ '^\d{2}:\d{2}$' or length(coalesce(r->>'asunto',''))=0 then raise exception 'La reunión no tiene fecha, hora o asunto válidos' using errcode='22023'; end if;
 if p_accion='enviar' and coalesce(r->>'estado','programada')='cancelada' then raise exception 'La reunión está cancelada' using errcode='22023'; end if;
 cli_id:=coalesce(nullif(r->>'clienteId',''),p.cliente_id);
 if cli_id is not null then select lower(nullif(btrim(c.email),'')) into cli from erp_multi.clientes c where c.empresa_id=p_empresa and c.id=cli_id; end if;
 if cli is not null and (cli !~ '^[a-z0-9.!#$%&''*+/=?^_`{|}~-]+@[a-z0-9-]+(\.[a-z0-9-]+)+$' or length(cli)>254) then cli:=null; end if;
 select i.datos into datos from public.identidad_empresa i where i.empresa_id=p_empresa;
 copia:=lower(coalesce(nullif(btrim(datos->'correoNotificaciones'->>'replyTo'),''),nullif(btrim(datos->>'email'),'')));
 if copia is null or copia !~ '^[a-z0-9.!#$%&''*+/=?^_`{|}~-]+@[a-z0-9-]+(\.[a-z0-9-]+)+$' or length(copia)>254 then raise exception 'Configure el correo de respuesta en Configuración → Correo antes de enviar.' using errcode='22023'; end if;
 para:=coalesce(cli,copia);
 if exists(select 1 from erp_control.envios_documento e where e.empresa_id=p_empresa and e.tipo=v_tipo and e.documento_id=doc and e.estado<>'fallido' and e.creado_en>now()-interval '2 minutes') then raise exception 'Esta invitación se acaba de enviar; espere 2 minutos' using errcode='P0001'; end if;
 if (select count(*) from erp_control.envios_documento e where e.empresa_id=p_empresa and e.creado_en>now()-interval '1 hour')>=30 then raise exception 'Límite de 30 envíos por hora alcanzado' using errcode='P0001'; end if;
 if (select count(*) from erp_control.envios_documento e where e.empresa_id=p_empresa and e.creado_en>now()-interval '1 day')>=150 then raise exception 'Límite de 150 envíos por día alcanzado' using errcode='P0001'; end if;
 select count(*) into seq from erp_control.envios_documento e where e.empresa_id=p_empresa and e.documento_id=doc and e.tipo in ('reunion','reunion_cancelacion') and e.estado='enviado';
 insert into erp_control.envios_documento(empresa_id,actor,tipo,documento_id,destinatario) values(p_empresa,a,v_tipo,doc,para) returning id into envio;
 return jsonb_build_object('envio_id',envio,'cliente',cli,'copia',copia,'secuencia',seq,'proyecto',left(coalesce(p.nombre,''),200),
  'reunion',jsonb_build_object('id',p_reunion,'asunto',left(r->>'asunto',160),'fecha',r->>'fecha','hora',r->>'hora',
   'duracion',case when coalesce(r->>'duracion','') ~ '^\d{1,3}$' then least(greatest((r->>'duracion')::int,15),600) else 60 end,
   'lugar',left(coalesce(r->>'lugar',''),160),'notas',left(coalesce(r->>'notas',''),2000)));
end $$;
revoke all on function public.erp_reunion_reservar_envio(uuid,text,text,text) from public,anon,authenticated,service_role;
grant execute on function public.erp_reunion_reservar_envio(uuid,text,text,text) to authenticated;
