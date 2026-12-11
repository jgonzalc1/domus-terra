-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210155753 · sec_005_retirar_cobro_bancario_directo
begin;
lock table erp_control.cuentas_cobro_privadas,erp_control.instrucciones_cobro in access exclusive mode;
do $$ begin if exists(select 1 from erp_control.cuentas_cobro_privadas) or exists(select 1 from erp_control.instrucciones_cobro) then raise exception 'SEC005: existen registros bancarios; revisar antes de retirar el canal'; end if; end $$;
revoke execute on function public.erp_admin_cuenta_cobro_configurar(text,text,text),public.erp_admin_autorizar_instrucciones_cobro(uuid),public.erp_cliente_instrucciones_cobro(uuid) from public,anon,authenticated,service_role;
create or replace function public.erp_admin_autorizar_checkout_recurrente(p_solicitud uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.assert_operador(); s erp_control.solicitudes_comerciales%rowtype; u uuid;
begin
 select * into s from erp_control.solicitudes_comerciales where id=p_solicitud and estado in ('recibida','revision','pendiente_pago') for update;
 if not found then raise exception 'Solicitud no disponible' using errcode='22023'; end if;
 if not exists(select 1 from erp_control.legal_control where singleton and obligatorio for share) then raise exception 'Control legal no habilitado';end if;
 lock table erp_control.legal_vigentes in share mode;
 select id into u from auth.users where lower(email)=lower(s.email) and email_confirmed_at is not null and (banned_until is null or banned_until<=now());
 if u is null or (select count(*) from erp_control.legal_vigentes)<>5 or exists(select 1 from erp_control.legal_vigentes v where not exists(select 1 from erp_control.solicitud_aceptaciones e where e.solicitud_id=s.id and e.usuario_id=u and e.edicion_id=v.edicion_id and e.declara_autorizacion)) then raise exception 'Falta aceptación legal vigente';end if;
 if not exists(select 1 from erp_control.recurrente_planes r join erp_saas.planes p on p.codigo=r.plan where r.plan=s.plan and r.habilitado and p.publicado and p.precio_mensual=s.precio and p.moneda=s.moneda for share of r,p) then raise exception 'Cobro Recurrente no habilitado o tarifa modificada';end if;
 if s.estado<>'pendiente_pago' then
 update erp_control.solicitudes_comerciales set estado='pendiente_pago' where id=s.id;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'autorizar_checkout_recurrente',s.id::text,jsonb_build_object('estado',s.estado),jsonb_build_object('estado','pendiente_pago','proveedor','recurrente'));
 end if;
 return jsonb_build_object('solicitud_id',s.id,'autorizada',true,'proveedor','recurrente');
end $$;
revoke all on function public.erp_admin_autorizar_checkout_recurrente(uuid) from public,anon,authenticated,service_role;
grant execute on function public.erp_admin_autorizar_checkout_recurrente(uuid) to authenticated;
commit;
