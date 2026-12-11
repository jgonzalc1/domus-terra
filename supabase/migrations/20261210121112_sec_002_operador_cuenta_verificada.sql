-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210121112 · sec_002_operador_cuenta_verificada
create or replace function erp_control.assert_operador() returns uuid language plpgsql stable security definer set search_path='' as $$
declare actor uuid := auth.uid();
begin
 if actor is null or coalesce(auth.jwt()->>'aal','') <> 'aal2'
 or not exists(select 1 from erp_control.operadores o where o.usuario_id=actor and o.activo)
 or not exists(select 1 from auth.sessions s join auth.users u on u.id=s.user_id where s.user_id=actor and s.id::text=auth.jwt()->>'session_id' and (s.not_after is null or s.not_after>now()) and u.email_confirmed_at is not null and (u.banned_until is null or u.banned_until<=now()))
 then raise exception 'Acceso administrativo no autorizado' using errcode='42501'; end if;
 return actor;
end $$;
