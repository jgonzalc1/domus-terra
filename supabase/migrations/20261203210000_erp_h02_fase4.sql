-- H01/H02 Fase 4. Migración aditiva; no se eliminan datos.
BEGIN;
CREATE TABLE public.centros_costo (id text PRIMARY KEY, codigo text NOT NULL, nombre text NOT NULL, descripcion text, activo boolean NOT NULL DEFAULT true, created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now(), datos_app jsonb NOT NULL DEFAULT '{}'::jsonb);
CREATE TABLE public.crm_leads (id text PRIMARY KEY, nombre text NOT NULL, empresa text, telefono text, email text, proyecto text, presupuesto numeric, fuente text, etapa text, fecha_seguimiento date, probabilidad integer CHECK(probabilidad BETWEEN 0 AND 100), notas text, created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now(), datos_app jsonb NOT NULL DEFAULT '{}'::jsonb);
CREATE TABLE public.bitacora_obra (id text PRIMARY KEY, proyecto_id text NOT NULL REFERENCES public.proyectos(id), fecha date NOT NULL, tipo text, clima text, residente text, descripcion text NOT NULL, incidencias text, link_fotos text, personal text, avance numeric CHECK(avance BETWEEN 0 AND 100), created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now(), datos_app jsonb NOT NULL DEFAULT '{}'::jsonb);
CREATE INDEX ON public.bitacora_obra(proyecto_id);
CREATE TABLE public.ordenes_cambio (id text PRIMARY KEY, proyecto_id text NOT NULL REFERENCES public.proyectos(id), numero text, fecha date, descripcion text NOT NULL, monto numeric, dias integer, solicitante text, estado text, notas text, created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now(), datos_app jsonb NOT NULL DEFAULT '{}'::jsonb);
CREATE INDEX ON public.ordenes_cambio(proyecto_id);
CREATE TABLE public.fianzas (id text PRIMARY KEY, proyecto_id text NOT NULL REFERENCES public.proyectos(id), tipo text, descripcion text, fecha_inicio date, fecha_vence date NOT NULL, monto numeric, estado text, created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now(), datos_app jsonb NOT NULL DEFAULT '{}'::jsonb);
CREATE INDEX ON public.fianzas(proyecto_id);
CREATE TABLE public.licencias_proyecto (id text PRIMARY KEY, proyecto_id text NOT NULL REFERENCES public.proyectos(id), tipo text NOT NULL, numero text, descripcion text, entidad text, responsable text, fecha_emision date, fecha_vence date, costo numeric, estado text, link_doc text, created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now(), datos_app jsonb NOT NULL DEFAULT '{}'::jsonb);
CREATE INDEX ON public.licencias_proyecto(proyecto_id);
CREATE TABLE public.pendientes_entrega (id text PRIMARY KEY, proyecto_id text NOT NULL REFERENCES public.proyectos(id), descripcion text NOT NULL, completado boolean NOT NULL DEFAULT false, created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now(), datos_app jsonb NOT NULL DEFAULT '{}'::jsonb);
CREATE INDEX ON public.pendientes_entrega(proyecto_id);
CREATE TABLE public.horas_maquina (id text PRIMARY KEY, proyecto_id text NOT NULL REFERENCES public.proyectos(id), oc_id text REFERENCES public.ordenes_compra(id), oc_numero text, activo_id text REFERENCES public.activos_fijos(id), fecha date NOT NULL, tipo_equipo text NOT NULL, turno text, equipo text, propiedad text, horas_trabajadas numeric NOT NULL CHECK(horas_trabajadas>0), horas_espera numeric CHECK(horas_espera>=0), costo_hora numeric NOT NULL CHECK(costo_hora>0), total numeric NOT NULL CHECK(abs(total-horas_trabajadas*costo_hora)<0.01), operador text, observaciones text, facturado boolean, created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now(), datos_app jsonb NOT NULL DEFAULT '{}'::jsonb);
CREATE INDEX ON public.horas_maquina(proyecto_id);
CREATE INDEX ON public.horas_maquina(oc_id);
CREATE INDEX ON public.horas_maquina(activo_id);
CREATE TABLE public.traslados (id text PRIMARY KEY, proyecto_id text NOT NULL REFERENCES public.proyectos(id), oc_id text REFERENCES public.ordenes_compra(id), oc_numero text, activo_id text REFERENCES public.activos_fijos(id), fecha date NOT NULL, material text NOT NULL, proveedor text, viajes integer NOT NULL CHECK(viajes>0), capacidad numeric CHECK(capacidad>=0), volumen_total numeric, costo_viaje numeric NOT NULL CHECK(costo_viaje>0), total numeric NOT NULL CHECK(abs(total-viajes*costo_viaje)<0.01), placa text, piloto text, destino text, propiedad text, observaciones text, facturado boolean, created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now(), datos_app jsonb NOT NULL DEFAULT '{}'::jsonb);
CREATE INDEX ON public.traslados(proyecto_id);
CREATE INDEX ON public.traslados(oc_id);
CREATE INDEX ON public.traslados(activo_id);
CREATE TABLE public.presupuesto_contable (id text PRIMARY KEY, presupuesto jsonb NOT NULL CHECK(jsonb_typeof(presupuesto)='object'), bloqueado boolean NOT NULL, CHECK(id='principal'), created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now(), datos_app jsonb NOT NULL DEFAULT '{}'::jsonb);
CREATE TABLE public.cierres_contables (id text PRIMARY KEY, periodos jsonb NOT NULL CHECK(jsonb_typeof(periodos)='object'), CHECK(id='principal'), created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now(), datos_app jsonb NOT NULL DEFAULT '{}'::jsonb);
DO $policy$
DECLARE owner_uuid uuid; t text;
BEGIN
  SELECT id INTO STRICT owner_uuid FROM auth.users WHERE lower(email)='info@domusterragt.com';
  FOREACH t IN ARRAY ARRAY['centros_costo','crm_leads','bitacora_obra','ordenes_cambio','fianzas','licencias_proyecto','pendientes_entrega','horas_maquina','traslados','presupuesto_contable','cierres_contables'] LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY',t);
    EXECUTE format('REVOKE ALL ON public.%I FROM PUBLIC, anon, authenticated',t);
    EXECUTE format('GRANT SELECT, INSERT, UPDATE ON public.%I TO authenticated',t);
    EXECUTE format('CREATE POLICY owner_select ON public.%I FOR SELECT TO authenticated USING ((select auth.uid()) = %L::uuid)',t,owner_uuid);
    EXECUTE format('CREATE POLICY owner_insert ON public.%I FOR INSERT TO authenticated WITH CHECK ((select auth.uid()) = %L::uuid)',t,owner_uuid);
    EXECUTE format('CREATE POLICY owner_update ON public.%I FOR UPDATE TO authenticated USING ((select auth.uid()) = %L::uuid) WITH CHECK ((select auth.uid()) = %L::uuid)',t,owner_uuid,owner_uuid);
  END LOOP;
END
$policy$;
-- Bitácora técnica: solo lectura para el propietario; eventos de DML atómicos.
CREATE TABLE public.auditoria_operaciones (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 tabla text NOT NULL, registro_id text, operacion text NOT NULL CHECK(operacion IN ('INSERT','UPDATE','DELETE')),
 actor_id uuid, fecha timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ON public.auditoria_operaciones(fecha DESC);
CREATE INDEX ON public.auditoria_operaciones(tabla,registro_id);
ALTER TABLE public.auditoria_operaciones ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.auditoria_operaciones FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.auditoria_operaciones TO authenticated;
DO $auditpolicy$
DECLARE owner_uuid uuid;
BEGIN
 SELECT id INTO STRICT owner_uuid FROM auth.users WHERE lower(email)='info@domusterragt.com';
 EXECUTE format('CREATE POLICY owner_select ON public.auditoria_operaciones FOR SELECT TO authenticated USING ((select auth.uid()) = %L::uuid)',owner_uuid);
END
$auditpolicy$;
CREATE FUNCTION public.erp_registrar_auditoria()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = pg_catalog
AS $audit$
BEGIN
 IF TG_OP='UPDATE' AND (to_jsonb(NEW)-'updated_at'-'actualizado_en')=(to_jsonb(OLD)-'updated_at'-'actualizado_en') THEN
   RETURN NEW;
 END IF;
 INSERT INTO public.auditoria_operaciones(tabla,registro_id,operacion,actor_id)
 VALUES(TG_TABLE_NAME,CASE WHEN TG_OP='DELETE' THEN to_jsonb(OLD)->>'id' ELSE to_jsonb(NEW)->>'id' END,TG_OP,auth.uid());
 IF TG_OP='DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF;
END
$audit$;
REVOKE ALL ON FUNCTION public.erp_registrar_auditoria() FROM PUBLIC, anon, authenticated;
DO $triggers$
DECLARE t text;
BEGIN
 FOREACH t IN ARRAY ARRAY['clientes','proveedores','proyectos','cotizaciones','presupuestos','presupuesto_items','ingresos','gastos','cxc','cxp','cuentas_bancarias','movimientos_bancarios','cuentas_contables','diario_contable','diario_partidas','activos_fijos','empleados','planillas','planilla_empleados','vacaciones','articulos_inv','movimientos_inventario','retenciones','seguimiento','ordenes_compra','pagos_cxp','mantenimientos','centros_costo','crm_leads','bitacora_obra','ordenes_cambio','fianzas','licencias_proyecto','pendientes_entrega','horas_maquina','traslados','presupuesto_contable','cierres_contables'] LOOP
 EXECUTE format('CREATE TRIGGER erp_audit_dml AFTER INSERT OR UPDATE OR DELETE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.erp_registrar_auditoria()',t);
 END LOOP;
END
$triggers$;
COMMIT;
NOTIFY pgrst, 'reload schema';
