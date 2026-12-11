-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210161504 · sec_006_4_vigencia_identidad_preferencias
create or replace function erp_control.exigir_vigencia_configuracion() returns trigger language plpgsql security definer set search_path='' as $$
declare emp uuid; ctx jsonb;
begin
 if auth.uid() is null then
  if tg_op='DELETE' then return old; else return new; end if;
 end if;
 emp:=case when tg_op='DELETE' then old.empresa_id else new.empresa_id end;
 if tg_op='UPDATE' and new.empresa_id is distinct from old.empresa_id then raise exception 'No se permite trasladar registros entre empresas' using errcode='42501'; end if;
 ctx:=erp_control.plan_contexto(emp);
 if (ctx->>'vigente')::boolean is distinct from true then raise exception 'Suscripción sin vigencia: configuración de solo lectura' using errcode='42501'; end if;
 if tg_op='DELETE' then return old; else return new; end if;
end $$;
revoke all on function erp_control.exigir_vigencia_configuracion() from public,anon,authenticated,service_role;
create trigger sec006_vigencia_configuracion before insert or update or delete on public.identidad_empresa for each row execute function erp_control.exigir_vigencia_configuracion();
create trigger sec006_vigencia_configuracion before insert or update or delete on erp_multi.dashboard_preferencias for each row execute function erp_control.exigir_vigencia_configuracion();
create trigger sec006_vigencia_configuracion before insert or update or delete on erp_multi.dashboard_contable_preferencias for each row execute function erp_control.exigir_vigencia_configuracion();
