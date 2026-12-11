-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210170639 · sec_007_4_proteger_altas_vinculos_cancelaciones
do $m$ declare d text; needle text; begin
select pg_get_functiondef('erp_control.vincular_usuario(uuid,text)'::regprocedure) into d;
needle:=' u:=erp_control.usuario_confirmado(p_email);';
if strpos(d,needle)=0 then raise exception 'Contrato vincular inesperado'; end if;
execute replace(d,needle,needle||chr(10)||' if not exists(select 1 from auth.mfa_factors f where f.user_id=u and f.factor_type=''totp'' and f.status=''verified'') then raise exception ''El usuario debe verificar su autenticador antes de vincularse'' using errcode=''22023''; end if;');
select pg_get_functiondef('erp_control.alta_empresa(uuid,text,text,text,numeric,integer,text)'::regprocedure) into d;
needle:=' insert into erp_saas.empresas(id,nombre,activa) values(p_empresa,v_nombre,true);';
if strpos(d,needle)=0 then raise exception 'Contrato alta inesperado'; end if;
execute replace(d,needle,' if exists(select 1 from erp_control.solicitudes_comerciales s where (s.alta_id=p_empresa or lower(btrim(s.razon_social))=lower(v_nombre)) and s.estado not in (''rechazada'',''cancelada'')) then raise exception ''Contratación comercial existente; utilice el flujo de conciliación'' using errcode=''22023''; end if;'||chr(10)||needle);
end $m$;
create or replace function erp_control.cancelar_alta(p_id uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.assert_operador(); p erp_control.altas_pendientes%rowtype;
begin
 select * into p from erp_control.altas_pendientes where id=p_id and estado='pendiente' for update;
 if not found then raise exception 'Solicitud inexistente' using errcode='22023';end if;
 if exists(select 1 from erp_control.solicitudes_comerciales s where (s.alta_id=p.id or lower(btrim(s.razon_social))=lower(btrim(p.nombre))) and s.estado in ('pendiente_pago','pago_reportado','pago_confirmado','invitacion_enviada','activa')) then raise exception 'Contratación comercial vinculada; requiere conciliación' using errcode='22023';end if;
 update erp_control.altas_pendientes set estado='cancelada' where id=p_id;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'cancelar_solicitud_alta',p_id::text,jsonb_build_object('estado',p.estado,'plan',p.plan,'intentos',p.intentos),jsonb_build_object('estado','cancelada'));
 return jsonb_build_object('estado','cancelada');
end $$;
create or replace function erp_control.exigir_vigencia_configuracion() returns trigger language plpgsql security definer set search_path='' as $$
declare emp uuid; ctx jsonb; p erp_control.altas_pendientes%rowtype; u uuid;
begin
 if auth.uid() is null then
  if tg_op='DELETE' then return old; else return new; end if;
 end if;
 emp:=case when tg_op='DELETE' then old.empresa_id else new.empresa_id end;
 if tg_op='UPDATE' and new.empresa_id is distinct from old.empresa_id then raise exception 'No se permite trasladar registros entre empresas' using errcode='42501'; end if;
 if tg_op='INSERT' and tg_table_schema='public' and tg_table_name='identidad_empresa' and exists(select 1 from erp_control.operadores o where o.usuario_id=auth.uid() and o.activo) then
  perform erp_control.assert_operador();
  select * into p from erp_control.altas_pendientes where id=emp and estado='pendiente' for update;
  if found and exists(select 1 from erp_saas.empresas e where e.id=emp and e.nombre=p.nombre and e.activa) and new.datos=jsonb_build_object('nombreEmpresa',p.nombre,'razonSocial',p.nombre) and not exists(select 1 from erp_saas.membresias m where m.empresa_id=emp) and not exists(select 1 from erp_saas.suscripciones s where s.empresa_id=emp) then
   u:=erp_control.usuario_confirmado(p.email);
   perform erp_control.legal_validar_alta(emp,p.nombre,u,p.plan,p.precio,p.dias,p.estado_inicial);
   return new;
  end if;
 end if;
 ctx:=erp_control.plan_contexto(emp);
 if (ctx->>'vigente')::boolean is distinct from true then raise exception 'Suscripción sin vigencia: configuración de solo lectura' using errcode='42501'; end if;
 if tg_op='DELETE' then return old; else return new; end if;
end $$;
revoke all on function erp_control.exigir_vigencia_configuracion() from public,anon,authenticated,service_role;
