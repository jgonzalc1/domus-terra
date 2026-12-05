begin;
-- Plan context is independent of tenant membership; the latter remains mandatory.
create function erp_control.plan_contexto(p_empresa uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare actor uuid:=auth.uid(); sub record; mods text[];
begin
 if actor is null or coalesce(auth.jwt()->>'aal','')<>'aal2' or not exists(select 1 from auth.sessions s where s.user_id=actor and s.id::text=auth.jwt()->>'session_id' and (s.not_after is null or s.not_after>now())) or not erp_multi.es_admin_empresa(p_empresa) then raise exception 'Empresa no autorizada' using errcode='42501';end if;
 select s.plan_codigo,s.estado,s.fin_periodo into sub from erp_saas.suscripciones s where s.empresa_id=p_empresa and s.estado in ('activa','prueba') and s.inicio_periodo<=now() and s.fin_periodo>now() order by s.fin_periodo desc,s.id limit 1;
 if not found then return jsonb_build_object('empresa_id',p_empresa,'vigente',false,'plan',null,'fin',null,'modulos','[]'::jsonb);end if;
 select coalesce(array_agg(pm.modulo_codigo order by pm.modulo_codigo),'{}'::text[]) into mods from erp_saas.plan_modulos pm join erp_saas.modulos m on m.codigo=pm.modulo_codigo and m.habilitado where pm.plan_codigo=sub.plan_codigo;
 return jsonb_build_object('empresa_id',p_empresa,'vigente',true,'plan',sub.plan_codigo,'fin',sub.fin_periodo,'modulos',to_jsonb(mods));
end $$;
revoke all on function erp_control.plan_contexto(uuid) from public,anon,authenticated;
grant execute on function erp_control.plan_contexto(uuid) to authenticated;
create function public.erp_plan_contexto(p_empresa uuid) returns jsonb
language sql stable security invoker set search_path='' as $$select erp_control.plan_contexto(p_empresa)$$;
revoke all on function public.erp_plan_contexto(uuid) from public,anon,authenticated;
grant execute on function public.erp_plan_contexto(uuid) to authenticated;

-- Only data mutations are gated. Existing tenant-scoped reads and recovery remain intact.
-- Shared accounting/payment primitives are intentionally allowed by their dependent modules.
create function erp_control.exigir_modulo() returns trigger
language plpgsql security definer set search_path='' as $$
declare empresa uuid; ctx jsonb; permitido boolean;
begin
 -- Trusted database maintenance has no Auth JWT. The existing RLS still denies anonymous users.
 if auth.uid() is null then if tg_op='DELETE' then return old;else return new;end if;end if;
 empresa:=case when tg_op='DELETE' then old.empresa_id else new.empresa_id end;
 ctx:=erp_control.plan_contexto(empresa);
 if not (ctx->>'vigente')::boolean then raise exception 'Suscripción sin vigencia: escritura no autorizada' using errcode='42501';end if;
 select exists(select 1 from jsonb_array_elements_text(ctx->'modulos') as m(codigo) where codigo=any(string_to_array(tg_argv[0],','))) into permitido;
 if not permitido then raise exception 'Módulo no incluido en el plan contratado' using errcode='42501';end if;
 if tg_op='DELETE' then return old;else return new;end if;
end $$;
revoke all on function erp_control.exigir_modulo() from public,anon,authenticated;
create trigger dt_plan_modulo before insert or update or delete on erp_multi.clientes for each row execute function erp_control.exigir_modulo('crm,cotizaciones,ingresos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.contactos for each row execute function erp_control.exigir_modulo('crm');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.crm_leads for each row execute function erp_control.exigir_modulo('crm');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.seguimiento for each row execute function erp_control.exigir_modulo('crm');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.cotizaciones for each row execute function erp_control.exigir_modulo('cotizaciones');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.proveedores for each row execute function erp_control.exigir_modulo('compras,gastos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.ordenes_compra for each row execute function erp_control.exigir_modulo('compras');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.proyectos for each row execute function erp_control.exigir_modulo('proyectos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.bitacora_obra for each row execute function erp_control.exigir_modulo('proyectos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.ordenes_cambio for each row execute function erp_control.exigir_modulo('proyectos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.fianzas for each row execute function erp_control.exigir_modulo('proyectos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.licencias_proyecto for each row execute function erp_control.exigir_modulo('proyectos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.pendientes_entrega for each row execute function erp_control.exigir_modulo('proyectos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.horas_maquina for each row execute function erp_control.exigir_modulo('proyectos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.traslados for each row execute function erp_control.exigir_modulo('proyectos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.centros_costo for each row execute function erp_control.exigir_modulo('proyectos,contabilidad,gastos,ingresos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.presupuestos for each row execute function erp_control.exigir_modulo('presupuestos_construccion');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.presupuesto_items for each row execute function erp_control.exigir_modulo('presupuestos_construccion');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.materiales for each row execute function erp_control.exigir_modulo('proyectos,inventario');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.articulos_inv for each row execute function erp_control.exigir_modulo('inventario');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.movimientos_inventario for each row execute function erp_control.exigir_modulo('inventario');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.gastos for each row execute function erp_control.exigir_modulo('gastos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.ingresos for each row execute function erp_control.exigir_modulo('ingresos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.cxc for each row execute function erp_control.exigir_modulo('cxc,ingresos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.cxp for each row execute function erp_control.exigir_modulo('cxp,gastos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.pagos_cxp for each row execute function erp_control.exigir_modulo('cxp,gastos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.cuentas_bancarias for each row execute function erp_control.exigir_modulo('bancos,gastos,ingresos,cxc,cxp,rrhh');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.movimientos_bancarios for each row execute function erp_control.exigir_modulo('bancos,gastos,ingresos,cxc,cxp,rrhh');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.cuentas_contables for each row execute function erp_control.exigir_modulo('contabilidad,gastos,ingresos,bancos,inventario,rrhh,activos_fijos,cxc,cxp');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.diario_contable for each row execute function erp_control.exigir_modulo('contabilidad,gastos,ingresos,bancos,inventario,rrhh,activos_fijos,cxc,cxp');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.diario_partidas for each row execute function erp_control.exigir_modulo('contabilidad,gastos,ingresos,bancos,inventario,rrhh,activos_fijos,cxc,cxp');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.retenciones for each row execute function erp_control.exigir_modulo('contabilidad,gastos,ingresos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.cierres_contables for each row execute function erp_control.exigir_modulo('contabilidad');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.presupuesto_contable for each row execute function erp_control.exigir_modulo('presupuesto_contable');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.activos_fijos for each row execute function erp_control.exigir_modulo('activos_fijos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.mantenimientos for each row execute function erp_control.exigir_modulo('activos_fijos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.empleados for each row execute function erp_control.exigir_modulo('rrhh');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.planillas for each row execute function erp_control.exigir_modulo('rrhh');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.planilla_empleados for each row execute function erp_control.exigir_modulo('rrhh');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.vacaciones for each row execute function erp_control.exigir_modulo('rrhh');
commit;
