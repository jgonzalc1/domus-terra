-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210165527 · sec_006_5_integridad_proyecto_cotizacion_activo_gasto
alter table erp_multi.proyectos add constraint sec006_proyecto_cotizacion_empresa_fk foreign key (empresa_id,cotizacion_id) references erp_multi.cotizaciones(empresa_id,id);
alter table erp_multi.activos_fijos add constraint sec006_activo_gasto_empresa_fk foreign key (empresa_id,gasto_id) references erp_multi.gastos(empresa_id,id);
