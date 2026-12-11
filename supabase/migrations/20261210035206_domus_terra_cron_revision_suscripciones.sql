-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210035206 · domus_terra_cron_revision_suscripciones
create extension if not exists pg_cron; select cron.schedule('domus-terra-recurrente-vencimientos','*/5 * * * *','select erp_control.recurrente_revisar_vencimientos();');
