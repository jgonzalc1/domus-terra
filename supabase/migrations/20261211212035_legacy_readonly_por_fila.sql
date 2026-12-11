-- Corrige el bloqueo del borrado de cuentas de Auth (autorizado por el propietario el 2026-12-11).
-- Aplicada en producción el 2026-12-11 (versión 20261211212035) con autorización del propietario.
-- Las tablas históricas public.dashboard_preferencias y public.dashboard_contable_preferencias tenían el
-- disparador dt_legacy_readonly a nivel de sentencia. Como su llave foránea a auth.users es ON DELETE CASCADE,
-- cualquier borrado de usuario disparaba la sentencia en cascada y fallaba aunque no hubiera filas.
-- Ahora: INSERT/UPDATE/DELETE se bloquean fila por fila (siguen siendo de solo lectura) y TRUNCATE a nivel de sentencia.
do $$
declare t text;
begin
 foreach t in array array['public.dashboard_preferencias','public.dashboard_contable_preferencias'] loop
  execute format('drop trigger dt_legacy_readonly on %s',t);
  execute format('create trigger dt_legacy_readonly before insert or update or delete on %s for each row execute function erp_control.legacy_readonly()',t);
  execute format('create trigger dt_legacy_readonly_truncate before truncate on %s for each statement execute function erp_control.legacy_readonly()',t);
 end loop;
end $$;
