-- Solicitud comercial pública desde contratar.html.
-- Aplicada en producción el 2026-12-11 (versión 20261211151223) con autorización del propietario.
-- Solo la invoca la Edge Function erp-solicitud-publica (service_role) tras verificar Turnstile en el servidor.
-- No crea cuentas, empresas, suscripciones ni cobros: deja la solicitud en estado 'recibida' para revisión en Superadmin.
create function public.erp_solicitud_publica_crear(p_razon text,p_nombre text,p_nit text,p_representante text,p_email text,p_telefono text,p_plan text) returns boolean
language plpgsql security definer set search_path='' as $$
declare publico constant uuid:='00000000-0000-0000-0000-000000000000'; s uuid; v_precio numeric; v_moneda text; e text:=lower(btrim(p_email));
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'No autorizado' using errcode='42501'; end if;
 perform pg_advisory_xact_lock(85642178);
 if (select count(*) from erp_control.solicitudes_comerciales where actor=publico and creada_en>now()-interval '1 hour')>=20 then raise exception 'Límite de solicitudes; inténtalo más tarde' using errcode='DT429'; end if;
 if p_razon is null or p_nit is null or p_representante is null or e is null or p_telefono is null
  or concat_ws(' ',p_razon,p_nombre,p_nit,p_representante,e,p_telefono)~'[[:cntrl:]]'
  or regexp_replace(p_nit,'[^a-zA-Z0-9]','','g')='' or length(coalesce(p_nombre,''))>150 then raise exception 'Datos inválidos' using errcode='22023'; end if;
 select p.precio_mensual,p.moneda into v_precio,v_moneda from erp_saas.planes p join erp_control.recurrente_planes r on r.plan=p.codigo
  where p.codigo=p_plan and p.publicado and r.habilitado and p.codigo in ('basico','profesional','empresarial');
 if not found then raise exception 'Plan no disponible para contratación en línea' using errcode='DT409'; end if;
 if exists(select 1 from erp_control.solicitudes_comerciales where lower(email)=e and estado not in ('rechazada','cancelada','activa')) then raise exception 'Ya existe una solicitud abierta' using errcode='23505'; end if;
 insert into erp_control.solicitudes_comerciales(razon_social,nombre_comercial,nit,representante,email,telefono,plan,precio,moneda,actor)
  values(btrim(p_razon),nullif(btrim(p_nombre),''),btrim(p_nit),btrim(p_representante),e,btrim(p_telefono),p_plan,v_precio,v_moneda,publico) returning id into s;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(publico,'solicitud_comercial_publica',s::text,'{}',jsonb_build_object('plan',p_plan,'estado','recibida'));
 return true;
end $$;
revoke all on function public.erp_solicitud_publica_crear(text,text,text,text,text,text,text) from public,anon,authenticated;
grant execute on function public.erp_solicitud_publica_crear(text,text,text,text,text,text,text) to service_role;
