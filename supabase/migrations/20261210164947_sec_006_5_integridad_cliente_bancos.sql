-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210164947 · sec_006_5_integridad_cliente_bancos
alter table erp_multi.cotizaciones add constraint sec006_cotizacion_cliente_empresa_fk foreign key (empresa_id,cliente_id) references erp_multi.clientes(empresa_id,id);
alter table erp_multi.gastos add constraint sec006_gasto_banco_empresa_fk foreign key (empresa_id,banco_id) references erp_multi.cuentas_bancarias(empresa_id,id);
alter table erp_multi.ingresos add constraint sec006_ingreso_banco_empresa_fk foreign key (empresa_id,banco_id) references erp_multi.cuentas_bancarias(empresa_id,id);
alter table erp_multi.movimientos_bancarios add constraint sec006_movimiento_banco_destino_empresa_fk foreign key (empresa_id,banco_destino_id) references erp_multi.cuentas_bancarias(empresa_id,id);
