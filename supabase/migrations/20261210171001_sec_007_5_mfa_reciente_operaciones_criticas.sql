-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210171001 · sec_007_5_mfa_reciente_operaciones_criticas
create or replace function erp_control.assert_operador_reciente() returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=erp_control.assert_operador(); t numeric:=extract(epoch from clock_timestamp()); methods jsonb:=auth.jwt()->'amr';
begin
 if jsonb_typeof(methods) is distinct from 'array' then raise exception 'Reautenticación MFA reciente requerida' using errcode='42501'; end if;
 if not exists(select 1 from jsonb_array_elements(methods) m where m->>'method'='totp' and case when jsonb_typeof(m->'timestamp')='number' then (m->>'timestamp')::numeric between t-300 and t else false end) or not exists(select 1 from auth.mfa_factors f where f.user_id=actor and f.factor_type='totp' and f.status='verified') then raise exception 'Reautenticación MFA reciente requerida' using errcode='42501'; end if;
 return actor;
end $$;
revoke all on function erp_control.assert_operador_reciente() from public,anon,authenticated,service_role;
do $m$ declare f regprocedure; d text; begin
foreach f in array array['erp_control.cambiar(text,uuid,uuid,jsonb,jsonb)'::regprocedure,'erp_control.renovar(uuid,uuid,text,timestamptz,integer)'::regprocedure,'erp_control.alta_empresa(uuid,text,text,text,numeric,integer,text)'::regprocedure,'erp_control.vincular_usuario(uuid,text)'::regprocedure,'erp_control.limite_plan(text,integer,integer)'::regprocedure,'erp_control.completar_alta(uuid)'::regprocedure,'erp_control.cancelar_alta(uuid)'::regprocedure,'erp_control.solicitar_alta(uuid,text,text,text,numeric,integer,text)'::regprocedure,'erp_control.reservar_invitacion(uuid)'::regprocedure,'public.erp_admin_autorizar_checkout_recurrente(uuid)'::regprocedure,'public.erp_admin_solicitud_comercial_crear(text,text,text,text,text,text,text)'::regprocedure] loop
 select pg_get_functiondef(f) into d;
 if strpos(d,'erp_control.assert_operador()')=0 then raise exception 'Contrato inesperado: %',f; end if;
 execute replace(d,'erp_control.assert_operador()','erp_control.assert_operador_reciente()');
end loop;
end $m$;
