-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261204154244 · clientes_separar_nombre_empresa_de_tipo
ALTER TABLE public.clientes ADD COLUMN IF NOT EXISTS empresa text;
COMMENT ON COLUMN public.clientes.empresa IS 'Nombre comercial o razón social del cliente; independiente de la clasificación tipo.';
