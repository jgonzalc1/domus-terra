-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210171420 · sec_007_7_auditoria_solo_adicion
create or replace function erp_control.auditoria_inmutable() returns trigger language plpgsql set search_path='' as $$ begin raise exception 'El historial de auditoría es de solo adición' using errcode='42501'; end $$;
revoke all on function erp_control.auditoria_inmutable() from public,anon,authenticated,service_role;
create trigger sec007_auditoria_inmutable before update or delete on erp_control.auditoria for each row execute function erp_control.auditoria_inmutable();
create trigger sec007_auditoria_no_truncate before truncate on erp_control.auditoria for each statement execute function erp_control.auditoria_inmutable();
revoke all on erp_control.auditoria from public,anon,authenticated,service_role;
alter table erp_control.auditoria add column if not exists sesion_id uuid, add column if not exists origen text;
create or replace function erp_control.auditoria_contexto() returns trigger language plpgsql set search_path='' as $$
begin
 new.creado_en:=clock_timestamp();
 new.sesion_id:=null;
 new.origen:='sistema';
 if auth.uid() is not null and auth.uid()=new.actor and coalesce(auth.jwt()->>'session_id','')~'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$' then
 new.sesion_id:=(auth.jwt()->>'session_id')::uuid;
 new.origen:='sesion_autenticada';
 end if;
 return new;
end $$;
revoke all on function erp_control.auditoria_contexto() from public,anon,authenticated,service_role;
create trigger sec007_auditoria_contexto before insert on erp_control.auditoria for each row execute function erp_control.auditoria_contexto();
