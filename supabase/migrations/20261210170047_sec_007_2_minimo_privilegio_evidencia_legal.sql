-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210170047 · sec_007_2_minimo_privilegio_evidencia_legal
revoke all on function erp_control.solicitud_aceptacion_inmutable() from public,anon,authenticated,service_role;
