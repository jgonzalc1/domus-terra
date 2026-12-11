-- Corrige el identificador de la tienda de Recurrente (autorizado por el propietario el 2026-12-11).
-- Pendiente de aplicar: requiere autorización expresa del propietario después del merge.
-- Los productos reales están en https://app.recurrente.com/s/domusterra1/domus-terra-erp-<plan>
-- (confirmado por el propietario); el sistema buscaba /s/domus-terra/. Sin cambios de precios ni de habilitación.
alter table erp_control.recurrente_planes drop constraint recurrente_planes_enlace_check;
update erp_control.recurrente_planes set enlace='https://app.recurrente.com/s/domusterra1/domus-terra-erp-'||plan;
alter table erp_control.recurrente_planes add constraint recurrente_planes_enlace_check check (enlace like 'https://app.recurrente.com/s/domusterra1/%');
