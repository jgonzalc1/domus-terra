begin;
-- Los catálogos bancarios y retenciones manuales requieren su módulo propio.
create function erp_control.exigir_modulo_exclusivo() returns trigger language plpgsql security definer set search_path='' as $$
declare emp uuid; ctx jsonb;
begin
 if auth.uid() is not null then
 emp:=case when tg_op='DELETE' then old.empresa_id else new.empresa_id end;ctx:=erp_control.plan_contexto(emp);
 if not (ctx->'modulos')?tg_argv[0] then raise exception 'Operación manual no incluida en el plan' using errcode='42501';end if;
 end if;
 if tg_op='DELETE' then return old;else return new;end if;
end $$;
revoke all on function erp_control.exigir_modulo_exclusivo() from public,anon,authenticated;
create trigger dt_plan_exclusivo before insert or update or delete on erp_multi.cuentas_bancarias for each row execute function erp_control.exigir_modulo_exclusivo('bancos');
create trigger dt_plan_exclusivo before insert or update or delete on erp_multi.cxp for each row execute function erp_control.exigir_modulo_exclusivo('cxp');
create trigger dt_plan_exclusivo before insert or update or delete on erp_multi.retenciones for each row execute function erp_control.exigir_modulo_exclusivo('contabilidad');

create function erp_control.validar_movimiento_automatico() returns trigger language plpgsql security definer set search_path='' as $$
declare emp uuid; ctx jsonb; i erp_multi.ingresos%rowtype; g erp_multi.gastos%rowtype; p erp_multi.pagos_cxp%rowtype; b erp_multi.cuentas_bancarias%rowtype;
 src text; amount numeric; f date; bank text; clase text; cancelled boolean; ref text; j jsonb;
begin
 if auth.uid() is null then if tg_op='DELETE' then return old;else return new;end if;end if;
 emp:=case when tg_op='DELETE' then old.empresa_id else new.empresa_id end;ctx:=erp_control.plan_contexto(emp);
 if (ctx->'modulos')?'bancos' then if tg_op='DELETE' then return old;else return new;end if;end if;
 if tg_op='DELETE' then raise exception 'El plan no autoriza eliminar movimientos bancarios' using errcode='42501';end if;
 if coalesce(new.conciliado,false) or new.transferencia_id is not null or new.banco_destino_id is not null then raise exception 'Movimiento bancario manual no autorizado' using errcode='42501';end if;
 j:=coalesce(new.datos_app,'{}'::jsonb);
 if j?'reciboId' and (ctx->'modulos')?'ingresos' then
  src:=j->>'reciboId';select * into i from erp_multi.ingresos where empresa_id=emp and id=src for share;
  if not found or i.tipo_documento<>'recibo' or new.id is distinct from 'mov_cobro_'||src or new.pago_id is not null then raise exception 'Recibo no válido para movimiento bancario' using errcode='42501';end if;
  amount:=i.total;f:=i.fecha;bank:=i.banco_id;clase:='deposito';cancelled:=i.estado='anulado';ref:=coalesce(nullif(i.boleta_deposito,''),i.numero_factura);
 elsif new.pago_id is not null and (ctx->'modulos')?'gastos' then
  src:=new.pago_id;select * into p from erp_multi.pagos_cxp where empresa_id=emp and id=src for share;
  if not found or new.id is distinct from 'mov_ppago_'||src or j->>'referenciaGastoId' is distinct from p.gasto_ref then raise exception 'Pago no válido para movimiento bancario' using errcode='42501';end if;
  amount:=p.monto-coalesce(p.ret_iva,0)-coalesce(p.ret_isr,0);f:=p.fecha;bank:=p.banco_id;clase:='egreso';cancelled:=p.estado='anulado';ref:=p.referencia;
 elsif j?'referenciaGastoId' and (ctx->'modulos')?'gastos' then
  src:=j->>'referenciaGastoId';select * into g from erp_multi.gastos where empresa_id=emp and id=src for share;
  if not found or g.estado not in ('pagado','anulado') then raise exception 'Gasto no válido para movimiento bancario' using errcode='42501';end if;
  select * into b from erp_multi.cuentas_bancarias where empresa_id=emp and id=new.cuenta_id;
  if not found or (g.banco_id is not null and g.banco_id<>b.id) or erp_control.codigo_cuenta(emp,g.cuenta_pago)<>erp_control.codigo_cuenta(emp,b.cuenta_contable) then raise exception 'Banco no coincide con el gasto' using errcode='42501';end if;
  amount:=g.monto;f:=g.fecha;bank:=b.id;clase:='egreso';cancelled:=g.estado='anulado';ref:=g.referencia;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(emp::text||':gasto-mov:'||src,0));
  if exists(select 1 from erp_multi.movimientos_bancarios m where m.empresa_id=emp and m.id<>new.id and m.pago_id is null and m.datos_app->>'referenciaGastoId'=src) then raise exception 'Gasto ya registrado en bancos' using errcode='42501';end if;
 else raise exception 'Movimiento manual no incluido en el plan' using errcode='42501';end if;
 if src is null or amount is null or amount<=0 or new.monto is null or abs(new.monto-amount)>0.005 or new.fecha is distinct from f or new.cuenta_id is distinct from bank or new.tipo is distinct from clase or coalesce(new.anulado,false) is distinct from coalesce(cancelled,false) or coalesce(new.referencia,'') is distinct from coalesce(ref,'') then raise exception 'Movimiento no corresponde al origen' using errcode='42501';end if;
 if tg_op='UPDATE' and (old.id is distinct from new.id or old.pago_id is distinct from new.pago_id or old.datos_app->>'reciboId' is distinct from j->>'reciboId' or old.datos_app->>'referenciaGastoId' is distinct from j->>'referenciaGastoId' or old.conciliado or (coalesce(old.anulado,false) and not coalesce(new.anulado,false))) then raise exception 'Movimiento bancario protegido' using errcode='42501';end if;
 return new;
end $$;
revoke all on function erp_control.validar_movimiento_automatico() from public,anon,authenticated;
create trigger dt_plan_movimiento_automatico before insert or update or delete on erp_multi.movimientos_bancarios for each row execute function erp_control.validar_movimiento_automatico();

create function erp_control.validar_pago_gasto() returns trigger language plpgsql security definer set search_path='' as $$
declare emp uuid; ctx jsonb; g erp_multi.gastos%rowtype; acumulado numeric;
begin
 if auth.uid() is null then if tg_op='DELETE' then return old;else return new;end if;end if;
 emp:=case when tg_op='DELETE' then old.empresa_id else new.empresa_id end;ctx:=erp_control.plan_contexto(emp);
 if (ctx->'modulos')?'cxp' then if tg_op='DELETE' then return old;else return new;end if;end if;
 if tg_op='DELETE' then raise exception 'El plan no autoriza borrar pagos' using errcode='42501';end if;
 select * into g from erp_multi.gastos where empresa_id=emp and id=new.gasto_ref for update;
 if not found or g.estado='anulado' or new.monto is null or new.monto<=0 or coalesce(new.ret_iva,0)<0 or coalesce(new.ret_isr,0)<0 or coalesce(new.ret_iva,0)+coalesce(new.ret_isr,0)>=new.monto or abs(coalesce(new.total_ret,0)-coalesce(new.ret_iva,0)-coalesce(new.ret_isr,0))>0.005 or coalesce(new.ret_iva,0)>coalesce(g.iva_monto,0)*0.15+0.005 or coalesce(new.ret_isr,0)>coalesce(g.subtotal,0)*0.05+0.005 then raise exception 'Pago no respaldado por gasto válido' using errcode='42501';end if;
 if new.estado not in ('aplicado','anulado') or new.estado is null then raise exception 'Estado de pago no válido' using errcode='42501';end if;
 if not exists(select 1 from erp_multi.cuentas_bancarias b where b.empresa_id=emp and b.id=new.banco_id) then raise exception 'Banco no autorizado' using errcode='42501';end if;
 if tg_op='UPDATE' and (new.id is distinct from old.id or new.gasto_ref is distinct from old.gasto_ref or (old.estado='anulado' and new.estado<>'anulado')) then raise exception 'Pago protegido' using errcode='42501';end if;
 if new.estado<>'anulado' then
  select coalesce(sum(monto),0) into acumulado from erp_multi.pagos_cxp where empresa_id=emp and gasto_ref=new.gasto_ref and id<>new.id and estado<>'anulado';
  if acumulado+new.monto>g.monto+0.005 then raise exception 'Pago supera total del gasto' using errcode='42501';end if;
 end if;
 return new;
end $$;
revoke all on function erp_control.validar_pago_gasto() from public,anon,authenticated;
create trigger dt_plan_pago_gasto before insert or update or delete on erp_multi.pagos_cxp for each row execute function erp_control.validar_pago_gasto();

create function erp_control.validar_cxc_automatico() returns trigger language plpgsql security definer set search_path='' as $$
declare emp uuid; ctx jsonb; i erp_multi.ingresos%rowtype; applied numeric;
begin
 if auth.uid() is null then if tg_op='DELETE' then return old;else return new;end if;end if;
 emp:=case when tg_op='DELETE' then old.empresa_id else new.empresa_id end;ctx:=erp_control.plan_contexto(emp);
 if (ctx->'modulos')?'cxc' then if tg_op='DELETE' then return old;else return new;end if;end if;
 if tg_op='DELETE' then raise exception 'El plan no autoriza borrar cuentas por cobrar' using errcode='42501';end if;
 select * into i from erp_multi.ingresos where empresa_id=emp and id=new.ingreso_id for update;
 if not found or i.tipo_documento<>'factura' or new.numero is distinct from i.numero_factura or new.cliente_id is distinct from i.cliente_id or new.fecha_emision is distinct from i.fecha or new.fecha_vencimiento is distinct from i.fecha_vencimiento or new.monto_original is null or abs(new.monto_original-i.total)>0.005 then raise exception 'Cuenta por cobrar no respaldada por factura' using errcode='42501';end if;
 select coalesce(sum(total),0) into applied from erp_multi.ingresos where empresa_id=emp and factura_ref=i.id and tipo_documento in ('recibo','nota_credito') and estado<>'anulado';
 applied:=case when i.estado='anulado' then i.total else least(i.total,applied) end;
 if new.monto_pagado is null or abs(new.monto_pagado-applied)>0.005 or (i.estado='anulado' and new.estado<>'anulado') or (i.estado<>'anulado' and applied>=i.total-0.005 and new.estado<>'pagado') or (i.estado<>'anulado' and applied<i.total-0.005 and new.estado not in ('pendiente','vencido')) then raise exception 'Saldo o estado no corresponde a la factura' using errcode='42501';end if;
 if tg_op='UPDATE' and (new.ingreso_id is distinct from old.ingreso_id or new.id is distinct from old.id) then raise exception 'Cuenta por cobrar protegida' using errcode='42501';end if;
 if exists(select 1 from erp_multi.cxc c where c.empresa_id=emp and c.ingreso_id=i.id and c.id<>new.id) then raise exception 'Factura ya tiene cuenta por cobrar' using errcode='42501';end if;
 return new;
end $$;
revoke all on function erp_control.validar_cxc_automatico() from public,anon,authenticated;
create trigger dt_plan_cxc_automatico before insert or update or delete on erp_multi.cxc for each row execute function erp_control.validar_cxc_automatico();
alter policy dt_plan_lectura on erp_multi.retenciones using (erp_control.puede_leer_modulos(empresa_id,array['contabilidad']));
alter policy dt_plan_lectura on erp_multi.cxp using (erp_control.puede_leer_modulos(empresa_id,array['cxp']));
alter policy dt_plan_lectura on erp_multi.cxc using (erp_control.puede_leer_modulos(empresa_id,array['cxc']) or (erp_control.puede_leer_modulos(empresa_id,array['ingresos']) and exists(select 1 from erp_multi.ingresos i where i.empresa_id=cxc.empresa_id and i.id=cxc.ingreso_id and i.tipo_documento='factura')));
alter policy dt_plan_lectura on erp_multi.movimientos_bancarios using (erp_control.puede_leer_modulos(empresa_id,array['bancos']) or (erp_control.puede_leer_modulos(empresa_id,array['ingresos']) and exists(select 1 from erp_multi.ingresos i where i.empresa_id=movimientos_bancarios.empresa_id and i.id=movimientos_bancarios.datos_app->>'reciboId' and i.tipo_documento='recibo')) or (erp_control.puede_leer_modulos(empresa_id,array['gastos']) and (exists(select 1 from erp_multi.gastos g where g.empresa_id=movimientos_bancarios.empresa_id and g.id=movimientos_bancarios.datos_app->>'referenciaGastoId') or exists(select 1 from erp_multi.pagos_cxp p where p.empresa_id=movimientos_bancarios.empresa_id and p.id=movimientos_bancarios.pago_id))));
commit;