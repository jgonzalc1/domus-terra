-- H01: migración aditiva, no elimina datos ni modifica RLS.
BEGIN;
ALTER TABLE public.proyectos
  ADD COLUMN IF NOT EXISTS codigo text,
  ADD COLUMN IF NOT EXISTS cliente_nombre text,
  ADD COLUMN IF NOT EXISTS responsable text,
  ADD COLUMN IF NOT EXISTS contrato text,
  ADD COLUMN IF NOT EXISTS cotizacion_id text,
  ADD COLUMN IF NOT EXISTS cotizacion_numero text,
  ADD COLUMN IF NOT EXISTS sharepoint_folder_id text,
  ADD COLUMN IF NOT EXISTS capitulos jsonb,
  ADD COLUMN IF NOT EXISTS actividades jsonb,
  ADD COLUMN IF NOT EXISTS items jsonb,
  ADD COLUMN IF NOT EXISTS datos_app jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.ingresos
  ADD COLUMN IF NOT EXISTS tipo_documento text,
  ADD COLUMN IF NOT EXISTS fecha_vencimiento date,
  ADD COLUMN IF NOT EXISTS cliente_nombre text,
  ADD COLUMN IF NOT EXISTS aplica_iva boolean,
  ADD COLUMN IF NOT EXISTS cuenta_ingreso text,
  ADD COLUMN IF NOT EXISTS cuenta_cobro text,
  ADD COLUMN IF NOT EXISTS lineas jsonb,
  ADD COLUMN IF NOT EXISTS factura_ref text,
  ADD COLUMN IF NOT EXISTS boleta_deposito text,
  ADD COLUMN IF NOT EXISTS activo_venta_id text,
  ADD COLUMN IF NOT EXISTS datos_app jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.cotizaciones
  ADD COLUMN IF NOT EXISTS versiones jsonb,
  ADD COLUMN IF NOT EXISTS proyecto_ref text,
  ADD COLUMN IF NOT EXISTS datos_app jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.proyectos DROP CONSTRAINT proyectos_estado_check, ADD CONSTRAINT proyectos_estado_check CHECK (estado IN ('activo','pausado','completado','cancelado','planificacion'));
ALTER TABLE public.ingresos DROP CONSTRAINT ingresos_estado_check, ADD CONSTRAINT ingresos_estado_check CHECK (estado IN ('pendiente','cobrado','anulado','vencido'));
COMMIT;
NOTIFY pgrst, 'reload schema';
