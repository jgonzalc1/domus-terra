-- Control único de vigencia legal; no publica documentos ni habilita aceptaciones.
CREATE OR REPLACE FUNCTION erp_control.legal_aceptar(p_alta uuid, p_ediciones uuid[], p_autorizado boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare a uuid:=erp_control.legal_actor(); ids uuid[]; p erp_control.altas_pendientes%rowtype;
begin
 if p_autorizado is distinct from true then raise exception 'Debe declarar autorización';end if;
 select * into p from erp_control.altas_pendientes where id=p_alta and estado='pendiente' for update;
 if not found or not exists(select 1 from auth.users u where u.id=a and lower(u.email)=p.email) then raise exception 'Alta no autorizada' using errcode='42501';end if;
 if not exists(select 1 from erp_control.legal_control where singleton and obligatorio for share) then raise exception 'La aceptación legal aún no está habilitada' using errcode='22023'; end if;
 lock table erp_control.legal_vigentes in share mode;
 select array_agg(edicion_id order by edicion_id) into ids from erp_control.legal_vigentes;
 if cardinality(ids) is distinct from 5 or p_ediciones is null or cardinality(p_ediciones)<>5 or (select array_agg(x order by x) from unnest(p_ediciones) x) is distinct from ids then raise exception 'Documentos no vigentes o incompletos; vuelva a consultar';end if;
 insert into erp_control.legal_aceptaciones(alta_id,usuario_id,edicion_id,declara_autorizacion)
 select p_alta,a,x,true from unnest(ids) x on conflict(alta_id,usuario_id,edicion_id) do nothing;
 return jsonb_build_object('alta_id',p_alta,'aceptado',true);
end $function$;
CREATE OR REPLACE FUNCTION erp_control.legal_pendientes()
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
declare a uuid:=erp_control.legal_actor(); activo boolean;
begin
 select obligatorio into activo from erp_control.legal_control where singleton;
 if activo is null then raise exception 'Configuración legal no disponible' using errcode='22023'; end if;
 return jsonb_build_object('obligatorio',activo,
  'listo',activo and (select count(*)=5 from erp_control.legal_vigentes),
  'altas',coalesce((select jsonb_agg(jsonb_build_object('id',p.id,'nombre',p.nombre) order by p.creada_en) from erp_control.altas_pendientes p join auth.users u on lower(u.email)=p.email where u.id=a and p.estado='pendiente'),'[]'::jsonb),
  'documentos',case when activo then coalesce((select jsonb_agg(jsonb_build_object('id',e.id,'codigo',e.codigo,'version',e.version,'titulo',e.titulo,'contenido',e.contenido) order by e.codigo) from erp_control.legal_vigentes v join erp_control.legal_ediciones e on e.id=v.edicion_id),'[]'::jsonb) else '[]'::jsonb end);
end $function$;
CREATE FUNCTION public.erp_legal_documentos_vigentes()
RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
 select jsonb_build_object(
  'vigente',coalesce((select obligatorio from erp_control.legal_control where singleton),false) and (select count(*)=5 from erp_control.legal_vigentes),
  'documentos',case when coalesce((select obligatorio from erp_control.legal_control where singleton),false) and (select count(*)=5 from erp_control.legal_vigentes)
  then coalesce((select jsonb_agg(jsonb_build_object('codigo',e.codigo,'version',e.version,'titulo',e.titulo,'contenido',e.contenido,'publicado_en',e.publicado_en) order by e.codigo) from erp_control.legal_vigentes v join erp_control.legal_ediciones e on e.id=v.edicion_id),'[]'::jsonb)
  else '[]'::jsonb end
 );
$function$;
REVOKE ALL ON FUNCTION public.erp_legal_documentos_vigentes() FROM PUBLIC,anon,authenticated,service_role;
GRANT EXECUTE ON FUNCTION public.erp_legal_documentos_vigentes() TO anon, authenticated;
