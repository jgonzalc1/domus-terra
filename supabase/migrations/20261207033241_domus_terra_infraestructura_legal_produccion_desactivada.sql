-- Infraestructura legal de producción. Sin documentos ni aceptaciones de prueba.
CREATE TABLE erp_control.legal_control (
  singleton boolean DEFAULT true NOT NULL,
  obligatorio boolean DEFAULT false NOT NULL,
  CONSTRAINT legal_control_pkey PRIMARY KEY (singleton),
  CONSTRAINT legal_control_singleton_check CHECK (singleton)
);
ALTER TABLE erp_control.legal_control ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE erp_control.legal_control FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE erp_control.legal_ediciones (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  codigo text NOT NULL,
  version text NOT NULL,
  titulo text NOT NULL,
  contenido text NOT NULL,
  publicado_en timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
  CONSTRAINT legal_ediciones_codigo_check CHECK ((codigo = ANY (ARRAY['TC-001'::text, 'PP-001'::text, 'PS-001'::text, 'PR-001'::text, 'PSC-001'::text]))),
  CONSTRAINT legal_ediciones_codigo_version_key UNIQUE (codigo, version),
  CONSTRAINT legal_ediciones_contenido_check CHECK ((length(contenido) > 0)),
  CONSTRAINT legal_ediciones_id_codigo_key UNIQUE (id, codigo),
  CONSTRAINT legal_ediciones_pkey PRIMARY KEY (id),
  CONSTRAINT legal_ediciones_version_check CHECK (((length(version) >= 1) AND (length(version) <= 50)))
);
ALTER TABLE erp_control.legal_ediciones ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE erp_control.legal_ediciones FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE erp_control.legal_vigentes (
  codigo text NOT NULL,
  edicion_id uuid NOT NULL,
  CONSTRAINT legal_vigentes_edicion_id_codigo_fkey FOREIGN KEY (edicion_id, codigo) REFERENCES erp_control.legal_ediciones(id, codigo),
  CONSTRAINT legal_vigentes_pkey PRIMARY KEY (codigo)
);
ALTER TABLE erp_control.legal_vigentes ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE erp_control.legal_vigentes FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE erp_control.legal_aceptaciones (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  alta_id uuid NOT NULL,
  usuario_id uuid NOT NULL,
  edicion_id uuid NOT NULL,
  aceptado_en timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
  declara_autorizacion boolean NOT NULL,
  CONSTRAINT legal_aceptaciones_alta_id_fkey FOREIGN KEY (alta_id) REFERENCES erp_control.altas_pendientes(id),
  CONSTRAINT legal_aceptaciones_alta_id_usuario_id_edicion_id_key UNIQUE (alta_id, usuario_id, edicion_id),
  CONSTRAINT legal_aceptaciones_declara_autorizacion_check CHECK (declara_autorizacion),
  CONSTRAINT legal_aceptaciones_edicion_id_fkey FOREIGN KEY (edicion_id) REFERENCES erp_control.legal_ediciones(id),
  CONSTRAINT legal_aceptaciones_pkey PRIMARY KEY (id),
  CONSTRAINT legal_aceptaciones_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES auth.users(id)
);
ALTER TABLE erp_control.legal_aceptaciones ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE erp_control.legal_aceptaciones FROM PUBLIC, anon, authenticated, service_role;
INSERT INTO erp_control.legal_control(singleton, obligatorio) VALUES (true, false);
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
 lock table erp_control.legal_vigentes in share mode;
 select array_agg(edicion_id order by edicion_id) into ids from erp_control.legal_vigentes;
 if cardinality(ids) is distinct from 5 or p_ediciones is null or cardinality(p_ediciones)<>5 or (select array_agg(x order by x) from unnest(p_ediciones) x) is distinct from ids then raise exception 'Documentos no vigentes o incompletos; vuelva a consultar';end if;
 insert into erp_control.legal_aceptaciones(alta_id,usuario_id,edicion_id,declara_autorizacion)
 select p_alta,a,x,true from unnest(ids) x on conflict(alta_id,usuario_id,edicion_id) do nothing;
 return jsonb_build_object('alta_id',p_alta,'aceptado',true);
end $function$;
CREATE OR REPLACE FUNCTION erp_control.legal_actor()
 RETURNS uuid
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare a uuid:=auth.uid();
begin
 if a is null or coalesce(auth.jwt()->>'aal','')<>'aal2' or not exists(
 select 1 from auth.sessions s join auth.users u on u.id=s.user_id
 where s.user_id=a and s.id::text=auth.jwt()->>'session_id'
 and (s.not_after is null or s.not_after>now()) and u.email_confirmed_at is not null
 and (u.banned_until is null or u.banned_until<=now()))
 then raise exception 'Sesión no autorizada' using errcode='42501';end if;
 return a;
end $function$;
CREATE OR REPLACE FUNCTION erp_control.legal_admin_evidencias(p_alta uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 perform erp_control.assert_operador();
 return coalesce((select jsonb_agg(jsonb_build_object('id',a.id,'usuario_id',a.usuario_id,'alta_id',a.alta_id,'aceptado_en',a.aceptado_en,'declara_autorizacion',a.declara_autorizacion,'codigo',e.codigo,'version',e.version,'titulo',e.titulo,'contenido',e.contenido) order by a.aceptado_en,e.codigo) from erp_control.legal_aceptaciones a join erp_control.legal_ediciones e on e.id=a.edicion_id where a.alta_id=p_alta),'[]'::jsonb);
end $function$;
CREATE OR REPLACE FUNCTION erp_control.legal_inmutable()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin raise exception 'Registro legal inmutable';end $function$;
CREATE OR REPLACE FUNCTION erp_control.legal_pendientes()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare a uuid:=erp_control.legal_actor();
begin
 return jsonb_build_object('listo',(select count(*)=5 from erp_control.legal_vigentes),
 'altas',coalesce((select jsonb_agg(jsonb_build_object('id',p.id,'nombre',p.nombre) order by p.creada_en) from erp_control.altas_pendientes p join auth.users u on lower(u.email)=p.email where u.id=a and p.estado='pendiente'),'[]'::jsonb),
 'documentos',coalesce((select jsonb_agg(jsonb_build_object('id',e.id,'codigo',e.codigo,'version',e.version,'titulo',e.titulo,'contenido',e.contenido) order by e.codigo) from erp_control.legal_vigentes v join erp_control.legal_ediciones e on e.id=v.edicion_id),'[]'::jsonb));
end $function$;
CREATE OR REPLACE FUNCTION erp_control.legal_validar_alta(p_empresa uuid, p_nombre text, p_usuario uuid, p_plan text, p_precio numeric, p_dias integer, p_estado text)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare p erp_control.altas_pendientes%rowtype; requerido boolean;
begin
 -- Bloqueo consistente con completar_alta y legal_aceptar: primero solicitud, luego configuración/versiones.
 select * into p from erp_control.altas_pendientes where id=p_empresa for update;
 select obligatorio into requerido from erp_control.legal_control where singleton for share;
 if requerido is null then raise exception 'Configuración legal no disponible' using errcode='22023'; end if;
 if not requerido then return; end if;
 if p.id is null or p.estado<>'pendiente' or p.nombre is distinct from p_nombre
 or p.plan is distinct from p_plan or p.precio is distinct from p_precio
 or p.dias is distinct from p_dias or p.estado_inicial is distinct from p_estado
 or not exists(select 1 from auth.users u where u.id=p_usuario and lower(u.email)=p.email and u.email_confirmed_at is not null and (u.banned_until is null or u.banned_until<=now()))
 then raise exception 'Se requiere una solicitud de alta vigente con los mismos datos' using errcode='22023'; end if;
 if not exists(select 1 from auth.mfa_factors f where f.user_id=p_usuario and f.factor_type='totp' and f.status='verified')
 then raise exception 'El cliente debe configurar y verificar su autenticador' using errcode='22023'; end if;
 lock table erp_control.legal_vigentes in share mode;
 if (select count(*) from erp_control.legal_vigentes)<>5
 then raise exception 'Documentación legal no publicada completamente' using errcode='22023'; end if;
 if exists(select 1 from erp_control.legal_vigentes v where not exists(
 select 1 from erp_control.legal_aceptaciones a where a.alta_id=p_empresa and a.usuario_id=p_usuario and a.edicion_id=v.edicion_id and a.declara_autorizacion))
 then raise exception 'El cliente debe aceptar todos los documentos legales vigentes' using errcode='22023'; end if;
end $function$;
CREATE OR REPLACE FUNCTION public.erp_admin_legal_evidencias(p_alta uuid)
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO ''
AS $function$select erp_control.legal_admin_evidencias(p_alta)$function$;
CREATE OR REPLACE FUNCTION public.erp_legal_aceptar(p_alta uuid, p_ediciones uuid[], p_autorizado boolean)
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO ''
AS $function$select erp_control.legal_aceptar(p_alta,p_ediciones,p_autorizado)$function$;
CREATE OR REPLACE FUNCTION public.erp_legal_pendientes()
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO ''
AS $function$select erp_control.legal_pendientes()$function$;
REVOKE ALL ON FUNCTION erp_control.legal_aceptar(uuid,uuid[],boolean) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION erp_control.legal_aceptar(uuid,uuid[],boolean) TO authenticated;
REVOKE ALL ON FUNCTION erp_control.legal_actor() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION erp_control.legal_admin_evidencias(uuid) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION erp_control.legal_admin_evidencias(uuid) TO authenticated;
REVOKE ALL ON FUNCTION erp_control.legal_inmutable() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION erp_control.legal_pendientes() FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION erp_control.legal_pendientes() TO authenticated;
REVOKE ALL ON FUNCTION erp_control.legal_validar_alta(uuid,text,uuid,text,numeric,integer,text) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.erp_admin_legal_evidencias(uuid) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.erp_admin_legal_evidencias(uuid) TO authenticated;
REVOKE ALL ON FUNCTION public.erp_legal_aceptar(uuid,uuid[],boolean) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.erp_legal_aceptar(uuid,uuid[],boolean) TO authenticated;
REVOKE ALL ON FUNCTION public.erp_legal_pendientes() FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.erp_legal_pendientes() TO authenticated;
CREATE TRIGGER legal_aceptacion_inmutable BEFORE DELETE OR UPDATE ON erp_control.legal_aceptaciones FOR EACH ROW EXECUTE FUNCTION erp_control.legal_inmutable();
CREATE TRIGGER legal_edicion_inmutable BEFORE DELETE OR UPDATE ON erp_control.legal_ediciones FOR EACH ROW EXECUTE FUNCTION erp_control.legal_inmutable();
CREATE OR REPLACE FUNCTION erp_control.alta_empresa(p_empresa uuid, p_nombre text, p_email text, p_plan text, p_precio numeric, p_dias integer, p_estado text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare actor uuid:=erp_control.assert_operador(); u uuid; moneda_plan text; sub uuid; v_nombre text:=btrim(p_nombre); alta timestamptz:=now();
begin
 if p_empresa is null or v_nombre is null or length(v_nombre) not between 1 and 150 or v_nombre~'[[:cntrl:]]' or p_dias is null or p_dias not between 1 and 366 or p_precio is null or p_precio<0 or p_precio>1000000 or round(p_precio,2)<>p_precio or p_estado is null or p_estado not in ('prueba','activa') then raise exception 'Datos de alta inválidos' using errcode='22023';end if;
 u:=erp_control.usuario_confirmado(p_email);
 perform erp_control.legal_validar_alta(p_empresa,v_nombre,u,p_plan,p_precio,p_dias,p_estado);
 select moneda into moneda_plan from erp_saas.planes where codigo=p_plan and publicado;
 if moneda_plan is null then raise exception 'Plan no disponible' using errcode='22023';end if;
 if not exists(select 1 from erp_saas.roles_catalogo where clave='admin' and habilitado) then raise exception 'Rol administrador no disponible';end if;
 perform pg_advisory_xact_lock(hashtextextended(lower(v_nombre),94231));
 if exists(select 1 from erp_saas.empresas e where lower(btrim(e.nombre))=lower(v_nombre)) then raise exception 'Ya existe una empresa con ese nombre' using errcode='23505';end if;
 insert into erp_saas.empresas(id,nombre,activa) values(p_empresa,v_nombre,true);
 insert into public.identidad_empresa(empresa_id,datos) values(p_empresa,jsonb_build_object('nombreEmpresa',v_nombre,'razonSocial',v_nombre));
 insert into erp_saas.membresias(empresa_id,usuario_id,rol,activa) values(p_empresa,u,'admin',true);
 insert into erp_saas.suscripciones(empresa_id,plan_codigo,estado,precio_mensual_acordado,moneda,inicio_periodo,fin_periodo)
 values(p_empresa,p_plan,p_estado,p_precio,moneda_plan,alta,alta+make_interval(days=>p_dias)) returning id into sub;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(actor,'alta_empresa',p_empresa::text,'{}',jsonb_build_object('usuario_id',u,'suscripcion_id',sub,'plan',p_plan,'estado',p_estado));
 if (select obligatorio from erp_control.legal_control where singleton) then
  update erp_control.altas_pendientes set estado='completada' where id=p_empresa and estado='pendiente';
 end if;
 return jsonb_build_object('empresa_id',p_empresa,'usuario_id',u,'suscripcion_id',sub);
end $function$;
