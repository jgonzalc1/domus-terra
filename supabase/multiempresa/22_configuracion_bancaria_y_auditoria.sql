begin;
-- El plan Básico puede configurar únicamente una cuenta de soporte bancaria sin saldo.
-- Conciliar, editar saldo, transferir y administrar bancos siguen siendo exclusivos de Bancos.
create function erp_control.proteger_banco_plan() returns trigger language plpgsql security definer set search_path='' as $$
declare emp uuid;ctx jsonb;c text;
begin
 if auth.uid() is null then if tg_op='DELETE' then return old;else return new;end if;end if;
 emp:=case when tg_op='DELETE' then old.empresa_id else new.empresa_id end;ctx:=erp_control.plan_contexto(emp);
 if (ctx->'modulos')?'bancos' then if tg_op='DELETE' then return old;else return new;end if;end if;
 if tg_op<>'INSERT' or not ((ctx->'modulos')?|array['gastos','ingresos']) then raise exception 'Administración bancaria no incluida en este plan' using errcode='42501';end if;
 c:=erp_control.codigo_cuenta(emp,new.cuenta_contable);
 if c not in ('1102','1103') or new.moneda is distinct from 'GTQ' or new.tipo not in ('corriente','ahorro') or new.tipo is null or coalesce(btrim(new.nombre),'')='' or coalesce(btrim(new.numero_cuenta),'')='' or coalesce(new.saldo_inicial,0)<>0 or coalesce(new.saldo_actual,0)<>0 or coalesce(new.saldo_banco,0)<>0 or new.alerta_saldo is not null or new.activa is false or coalesce(new.meses_cerrados,'[]'::jsonb) not in ('[]'::jsonb,'{}'::jsonb) then raise exception 'Cuenta de soporte requiere saldo cero y catálogo estándar' using errcode='42501';end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(emp::text||':banco-setup:'||btrim(new.numero_cuenta),0));
 if exists(select 1 from erp_multi.cuentas_bancarias b where b.empresa_id=emp and btrim(b.numero_cuenta)=btrim(new.numero_cuenta)) then raise exception 'Cuenta bancaria ya registrada' using errcode='42501';end if;
 return new;
end $$;
revoke all on function erp_control.proteger_banco_plan() from public,anon,authenticated;
create or replace trigger dt_plan_exclusivo before insert or update or delete on erp_multi.cuentas_bancarias for each row execute function erp_control.proteger_banco_plan();
-- La auditoría no expone metadatos de módulos a los que no se tiene acceso.
create policy dt_plan_lectura_auditoria on erp_multi.auditoria_operaciones as restrictive for select to authenticated using (
 case tabla
 when 'clientes' then erp_control.puede_leer_modulos(empresa_id,array['crm','cotizaciones','ingresos'])
 when 'contactos' then erp_control.puede_leer_modulos(empresa_id,array['crm'])
 when 'crm_leads' then erp_control.puede_leer_modulos(empresa_id,array['crm'])
 when 'seguimiento' then erp_control.puede_leer_modulos(empresa_id,array['crm'])
 when 'cotizaciones' then erp_control.puede_leer_modulos(empresa_id,array['cotizaciones'])
 when 'proveedores' then erp_control.puede_leer_modulos(empresa_id,array['compras','gastos'])
 when 'ordenes_compra' then erp_control.puede_leer_modulos(empresa_id,array['compras'])
 when 'proyectos' then erp_control.puede_leer_modulos(empresa_id,array['proyectos'])
 when 'bitacora_obra' then erp_control.puede_leer_modulos(empresa_id,array['proyectos'])
 when 'ordenes_cambio' then erp_control.puede_leer_modulos(empresa_id,array['proyectos'])
 when 'fianzas' then erp_control.puede_leer_modulos(empresa_id,array['proyectos'])
 when 'licencias_proyecto' then erp_control.puede_leer_modulos(empresa_id,array['proyectos'])
 when 'pendientes_entrega' then erp_control.puede_leer_modulos(empresa_id,array['proyectos'])
 when 'horas_maquina' then erp_control.puede_leer_modulos(empresa_id,array['proyectos'])
 when 'traslados' then erp_control.puede_leer_modulos(empresa_id,array['proyectos'])
 when 'centros_costo' then erp_control.puede_leer_modulos(empresa_id,array['proyectos','contabilidad','gastos','ingresos'])
 when 'presupuestos' then erp_control.puede_leer_modulos(empresa_id,array['presupuestos_construccion'])
 when 'presupuesto_items' then erp_control.puede_leer_modulos(empresa_id,array['presupuestos_construccion'])
 when 'materiales' then erp_control.puede_leer_modulos(empresa_id,array['proyectos','inventario'])
 when 'articulos_inv' then erp_control.puede_leer_modulos(empresa_id,array['inventario'])
 when 'movimientos_inventario' then erp_control.puede_leer_modulos(empresa_id,array['inventario'])
 when 'gastos' then erp_control.puede_leer_modulos(empresa_id,array['gastos'])
 when 'ingresos' then erp_control.puede_leer_modulos(empresa_id,array['ingresos'])
 when 'cxc' then erp_control.puede_leer_modulos(empresa_id,array['cxc','ingresos'])
 when 'cxp' then erp_control.puede_leer_modulos(empresa_id,array['cxp'])
 when 'pagos_cxp' then erp_control.puede_leer_modulos(empresa_id,array['cxp','gastos'])
 when 'cuentas_bancarias' then erp_control.puede_leer_modulos(empresa_id,array['bancos','gastos','ingresos','cxc','cxp','rrhh'])
 when 'movimientos_bancarios' then erp_control.puede_leer_modulos(empresa_id,array['bancos'])
 when 'cuentas_contables' then erp_control.puede_leer_modulos(empresa_id,array['contabilidad','gastos','ingresos','bancos','inventario','rrhh','activos_fijos','cxc','cxp'])
 when 'diario_contable' then erp_control.puede_leer_modulos(empresa_id,array['contabilidad'])
 when 'diario_partidas' then erp_control.puede_leer_modulos(empresa_id,array['contabilidad'])
 when 'retenciones' then erp_control.puede_leer_modulos(empresa_id,array['contabilidad'])
 when 'cierres_contables' then erp_control.puede_leer_modulos(empresa_id,array['contabilidad'])
 when 'presupuesto_contable' then erp_control.puede_leer_modulos(empresa_id,array['presupuesto_contable'])
 when 'activos_fijos' then erp_control.puede_leer_modulos(empresa_id,array['activos_fijos'])
 when 'mantenimientos' then erp_control.puede_leer_modulos(empresa_id,array['activos_fijos'])
 when 'empleados' then erp_control.puede_leer_modulos(empresa_id,array['rrhh'])
 when 'planillas' then erp_control.puede_leer_modulos(empresa_id,array['rrhh'])
 when 'planilla_empleados' then erp_control.puede_leer_modulos(empresa_id,array['rrhh'])
 when 'vacaciones' then erp_control.puede_leer_modulos(empresa_id,array['rrhh'])
 else false end);
commit;