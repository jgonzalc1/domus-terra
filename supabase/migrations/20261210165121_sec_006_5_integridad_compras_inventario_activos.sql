-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210165121 · sec_006_5_integridad_compras_inventario_activos
alter table erp_multi.gastos add constraint sec006_gasto_oc_empresa_fk foreign key (empresa_id,oc_id) references erp_multi.ordenes_compra(empresa_id,id);
alter table erp_multi.ingresos add constraint sec006_ingreso_activo_empresa_fk foreign key (empresa_id,activo_venta_id) references erp_multi.activos_fijos(empresa_id,id);
alter table erp_multi.movimientos_inventario add constraint sec006_inventario_oc_empresa_fk foreign key (empresa_id,oc_id) references erp_multi.ordenes_compra(empresa_id,id);
alter table erp_multi.movimientos_inventario add constraint sec006_inventario_proyecto_empresa_fk foreign key (empresa_id,proyecto_id) references erp_multi.proyectos(empresa_id,id);
