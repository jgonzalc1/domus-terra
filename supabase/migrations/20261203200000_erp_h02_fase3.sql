-- Fase 3 — pendiente autorización para nuevos permisos.
-- Crear tablas ausentes, sin modificar datos existentes.
BEGIN;
CREATE TABLE public.ordenes_compra (
 id text PRIMARY KEY, numero text NOT NULL, fecha date NOT NULL,
 fecha_entrega date, proveedor_id text NOT NULL REFERENCES public.proveedores(id),
 proveedor text, proyecto_id text REFERENCES public.proyectos(id), proyecto text,
 lineas jsonb NOT NULL CHECK (jsonb_typeof(lineas)='array' AND jsonb_array_length(lineas)>0),
 total numeric NOT NULL CHECK(total>=0), notas text, ref_doc_proveedor text,
 maquinaria jsonb, traslado jsonb, estado text NOT NULL,
 created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now(),
 datos_app jsonb NOT NULL DEFAULT '{}'::jsonb
);
CREATE TABLE public.pagos_cxp (
 id text PRIMARY KEY, gasto_ref text NOT NULL REFERENCES public.gastos(id),
 banco_id text NOT NULL REFERENCES public.cuentas_bancarias(id),
 monto numeric NOT NULL CHECK(monto>0), ret_iva numeric NOT NULL DEFAULT 0 CHECK(ret_iva>=0),
 ret_isr numeric NOT NULL DEFAULT 0 CHECK(ret_isr>=0),
 total_ret numeric NOT NULL DEFAULT 0 CHECK(total_ret>=0),
 fecha date NOT NULL, referencia text, estado text NOT NULL CHECK(estado IN ('aplicado','anulado')),
 fecha_anulacion timestamptz, created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now(),
 datos_app jsonb NOT NULL DEFAULT '{}'::jsonb,
 CHECK(abs(total_ret-ret_iva-ret_isr)<0.005 AND total_ret<monto)
);
CREATE TABLE public.mantenimientos (
 id text PRIMARY KEY, activo_id text NOT NULL REFERENCES public.activos_fijos(id),
 fecha date NOT NULL, tipo text, descripcion text NOT NULL,
 proveedor text, costo numeric NOT NULL DEFAULT 0 CHECK(costo>=0),
 created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now(),
 datos_app jsonb NOT NULL DEFAULT '{}'::jsonb
);
CREATE INDEX ON public.ordenes_compra(proveedor_id);
CREATE INDEX ON public.ordenes_compra(proyecto_id);
CREATE INDEX ON public.pagos_cxp(gasto_ref);
CREATE INDEX ON public.pagos_cxp(banco_id);
CREATE INDEX ON public.mantenimientos(activo_id);
DO $policy$
DECLARE owner_uuid uuid; t text;
BEGIN
  SELECT id INTO STRICT owner_uuid FROM auth.users WHERE lower(email) = 'info@domusterragt.com';
  FOREACH t IN ARRAY ARRAY['ordenes_compra','pagos_cxp','mantenimientos'] LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY',t);
    EXECUTE format('REVOKE ALL ON public.%I FROM PUBLIC, anon, authenticated',t);
    EXECUTE format('GRANT SELECT, INSERT, UPDATE ON public.%I TO authenticated',t);
    EXECUTE format('CREATE POLICY owner_select ON public.%I FOR SELECT TO authenticated USING ((select auth.uid()) = %L::uuid)',t,owner_uuid);
    EXECUTE format('CREATE POLICY owner_insert ON public.%I FOR INSERT TO authenticated WITH CHECK ((select auth.uid()) = %L::uuid)',t,owner_uuid);
    EXECUTE format('CREATE POLICY owner_update ON public.%I FOR UPDATE TO authenticated USING ((select auth.uid()) = %L::uuid) WITH CHECK ((select auth.uid()) = %L::uuid)',t,owner_uuid,owner_uuid);
  END LOOP;
END
$policy$;
COMMIT;
NOTIFY pgrst, 'reload schema';
