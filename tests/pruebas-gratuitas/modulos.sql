-- Recorrido por los módulos con la sesión de la cuenta de prueba (RLS y disparadores activos). Datos ficticios.
\set E '''10000000-0000-4000-a000-000000000001'''
insert into erp_multi.clientes(id,nombre,email,empresa_id) values('cli1','Cliente demo','cli@ejemplo.test',:E);
insert into erp_multi.crm_leads(id,nombre,empresa_id) values('lead1','Prospecto demo',:E);
insert into erp_multi.seguimiento(id,titulo,empresa_id) values('seg1','Llamar',:E);
insert into erp_multi.cotizaciones(id,numero,cliente_id,total_total,empresa_id) values('cot1','COT-1','cli1',1120,:E);
select t.ok(t.n('select count(*) from erp_multi.cotizaciones')=1,'módulo CRM y cotizaciones');
insert into erp_multi.cuentas_contables(id,codigo,nombre,tipo,naturaleza,empresa_id) values
 ('c1101','1101','Caja','1','deudora',:E),('c1102','1102','Bancos','1','deudora',:E),('c1110','1110','Clientes','1','deudora',:E),('c1130','1130','IVA crédito','1','deudora',:E),
 ('c2101','2101','Proveedores','2','acreedora',:E),('c2110','2110','IVA débito','2','acreedora',:E),('c3101','3101','Capital','3','acreedora',:E),('c4101','4101','Ventas','4','acreedora',:E),('c5101','5101','Costos','5','deudora',:E),('c6101','6101','Sueldos','6','deudora',:E);
insert into erp_multi.centros_costo(id,codigo,nombre,empresa_id) values('cc1','ADM','Administración',:E);
insert into erp_multi.cuentas_bancarias(id,nombre,banco,cuenta_contable,saldo_inicial,empresa_id) values('ban1','Monetaria demo','Banco demo','1102',5000,:E);
-- Partida inicial de apertura, a través de la función de sincronización que usa el ERP.
create function pg_temp.asiento(i text,f date,o text,cta_d text,cta_c text,m numeric,extra jsonb default '{}') returns void language plpgsql as $$ declare p jsonb; begin
 p:=jsonb_build_array(jsonb_build_object('tipo','D','cuenta_codigo',cta_d,'descripcion','x','monto',m),jsonb_build_object('tipo','C','cuenta_codigo',cta_c,'descripcion','x','monto',m));
 insert into erp_multi.diario_contable(id,fecha,descripcion,origen,partidas_sync,datos_app,empresa_id) values(i,f,i,o,p,extra,'10000000-0000-4000-a000-000000000001');
end $$;
select pg_temp.asiento('asi_apertura',current_date,'manual','1102','3101',5000);
select t.ok((select sum(monto) filter(where tipo='D')=5000 and sum(monto) filter(where tipo='C')=5000 from erp_multi.diario_partidas where asiento_id='asi_apertura'),'contabilidad: partida inicial cuadrada con su detalle');
select t.falla($q$insert into erp_multi.diario_contable(id,fecha,descripcion,origen,partidas_sync,empresa_id) values('asi_mala',current_date,'x','manual','[{"tipo":"D","cuenta_codigo":"1101","descripcion":"x","monto":10},{"tipo":"C","cuenta_codigo":"3101","descripcion":"x","monto":9}]','10000000-0000-4000-a000-000000000001'); set constraints all immediate$q$,'contabilidad: rechaza partidas descuadradas');
insert into erp_multi.ingresos(id,numero_factura,fecha,cliente_id,concepto,base,iva_monto,total,tipo_documento,empresa_id) values('ing1','F-1',current_date,'cli1','Venta',1000,120,1120,'factura',:E);
insert into erp_multi.cxc(id,numero,cliente_id,concepto,monto_original,ingreso_id,empresa_id) values('cxc1','F-1','cli1','Venta',1120,'ing1',:E);
select pg_temp.asiento('asi-ing-ing1',current_date,'ingreso','1110','4101',1000,'{"ingresoId":"ing1"}');
select t.ok(t.n('select count(*) from erp_multi.cxc')=1,'módulos ventas y cuentas por cobrar');
insert into erp_multi.proveedores(id,nombre,empresa_id) values('prov1','Proveedor demo',:E);
insert into erp_multi.ordenes_compra(id,numero,fecha,proveedor_id,lineas,total,estado,empresa_id) values('oc1','OC-1',current_date,'prov1','[{"descripcion":"Cemento","cantidad":10}]',500,'aprobada',:E);
insert into erp_multi.gastos(id,concepto,fecha,proveedor_id,monto,subtotal,estado,empresa_id) values('gas1','Cemento',current_date,'prov1',500,500,'pendiente',:E);
insert into erp_multi.cxp(id,concepto,proveedor_id,monto_original,empresa_id) values('cxp1','Cemento','prov1',500,:E);
insert into erp_multi.pagos_cxp(id,gasto_ref,banco_id,monto,fecha,estado,empresa_id) values('pag1','gas1','ban1',200,current_date,'aplicado',:E);
insert into erp_multi.retenciones(id,numero,tipo,empresa_id) values('ret1','R-1','iva',:E);
select t.ok(t.n('select count(*) from erp_multi.pagos_cxp')=1,'módulos compras, gastos y cuentas por pagar');
insert into erp_multi.movimientos_bancarios(id,cuenta_id,fecha,tipo,concepto,monto,empresa_id) values('mov1','ban1',current_date,'deposito','Depósito',300,:E);
update erp_multi.movimientos_bancarios set conciliado=true where id='mov1';
select t.ok((select conciliado from erp_multi.movimientos_bancarios where id='mov1'),'módulo bancos y conciliación');
insert into erp_multi.articulos_inv(id,nombre,unidad,empresa_id) values('art1','Cemento','saco',:E);
insert into erp_multi.movimientos_inventario(id,articulo_id,unidad,tipo,fecha,cantidad,costo_unit,empresa_id) values('mi1','art1','saco','entrada',current_date,10,50,:E);
select t.ok(t.n('select count(*) from erp_multi.movimientos_inventario')=1,'módulo inventario');
insert into erp_multi.proyectos(id,nombre,empresa_id) values('pro1','Casa demo',:E);
insert into erp_multi.bitacora_obra(id,proyecto_id,fecha,descripcion,empresa_id) values('bit1','pro1',current_date,'Inicio',:E);
insert into erp_multi.materiales(id,nombre,empresa_id) values('mat1','Block',:E);
insert into erp_multi.ordenes_cambio(id,proyecto_id,descripcion,empresa_id) values('oca1','pro1','Ampliación',:E);
insert into erp_multi.presupuestos(id,numero,empresa_id) values('pre1','P-1',:E);
insert into erp_multi.presupuesto_items(id,presupuesto_id,descripcion,empresa_id) values('pi1','pre1','Zapatas',:E);
select t.ok(t.n('select count(*) from erp_multi.presupuesto_items')=1,'módulos proyectos y presupuestos de construcción');
insert into erp_multi.activos_fijos(id,nombre,categoria,costo,empresa_id) values('act1','Mezcladora','equipo',8000,:E);
insert into erp_multi.mantenimientos(id,activo_id,fecha,descripcion,empresa_id) values('man1','act1',current_date,'Servicio',:E);
select t.ok(t.n('select count(*) from erp_multi.mantenimientos')=1,'módulo activos fijos');
insert into erp_multi.empleados(id,nombre,salario_base,empresa_id) values('emp1','Empleado demo',4000,:E);
insert into erp_multi.vacaciones(id,empleado_id,fecha_inicio,fecha_fin,empresa_id) values('vac1','emp1',current_date,current_date+5,:E);
insert into erp_multi.planillas(id,periodo,empresa_id) values('pla1',to_char(current_date,'YYYY-MM'),:E);
select t.ok(t.n('select count(*) from erp_multi.planillas')=1,'módulo nómina');
insert into erp_multi.presupuesto_contable(id,presupuesto,bloqueado,empresa_id) values('principal','{}',false,:E);
select t.ok(true,'módulo presupuesto contable');
-- Cierre mensual: el período cerrado rechaza cambios en el diario.
insert into erp_multi.cierres_contables(id,periodos,empresa_id) values('principal',jsonb_build_object('2026-01',jsonb_build_object('cerrado',true)),:E);
select t.falla($q$select pg_temp.asiento('asi_cerrado','2026-01-15','manual','1101','3101',10)$q$,'cierre contable: un mes cerrado no admite partidas','cerrado');
-- Configuración propia y contenido del plan (reportes usa estos mismos datos).
update public.identidad_empresa set datos=datos||'{"nit":"CF"}' where empresa_id=:E;
select t.ok((select datos->>'nit'='CF' from public.identidad_empresa where empresa_id=:E),'configuración de su propia empresa');
insert into erp_multi.dashboard_preferencias(user_id,layout,empresa_id) values(auth.uid(),'[]',:E);
select t.ok((public.erp_documento_reservar_envio(:E,'factura','ing1')->>'destinatario')='cli@ejemplo.test','vigente: puede enviar documentos por correo');
