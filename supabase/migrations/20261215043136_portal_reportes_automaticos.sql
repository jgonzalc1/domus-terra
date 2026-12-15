-- Aplicada en producción el 15-dic-2026 (versión 20261215043136) con autorización del propietario.
-- SEC-011 · Fase 2 · PR 5: los reportes del portal se incorporan automáticamente al proyecto y se pueden anular.
-- Pedido por el propietario el 14-dic-2026 («estando en el proyecto lo borro o lo anulo … si no todo lo termino haciendo manual»).
--
-- El ERP (sesión del administrador con doble factor) aplica cada reporte pendiente en sus datos locales y lo marca
-- con erp_equipo_revisar_reporte. Esta migración solo agrega el estado `anulado`, que el administrador usa desde el
-- proyecto cuando revierte un avance o borra una entrada que llegó del portal. Ninguna tabla del ERP cambia.
--
-- Reversión: volver a crear erp_equipo_revisar_reporte desde 20261215041454 y restaurar las dos restricciones
-- (antes, actualizar a 'descartado' las filas en estado 'anulado').

alter table erp_multi.portal_avances drop constraint portal_avances_estado_check;
alter table erp_multi.portal_avances add constraint portal_avances_estado_check check (estado in ('reportado','aplicado','descartado','anulado'));
alter table erp_multi.portal_bitacora drop constraint portal_bitacora_estado_check;
alter table erp_multi.portal_bitacora add constraint portal_bitacora_estado_check check (estado in ('nuevo','incorporado','descartado','anulado'));

-- Transiciones permitidas:
--   avance:   reportado → aplicado | descartado;  aplicado → anulado
--   bitácora: nuevo → incorporado | descartado;   incorporado → anulado
create or replace function public.erp_equipo_revisar_reporte(p_tipo text,p_id uuid,p_estado text) returns boolean
language plpgsql security definer set search_path='' as $$
declare a uuid:=auth.uid(); emp uuid;
begin
 if p_tipo='avance' then
  select empresa_id into emp from erp_multi.portal_avances where id=p_id;
  if a is null or emp is null or not erp_multi.es_admin_empresa(emp) then raise exception 'Requiere administrador de la empresa con doble factor' using errcode='42501'; end if;
  if p_estado not in ('aplicado','descartado','anulado') then raise exception 'Estado inválido' using errcode='22023'; end if;
  update erp_multi.portal_avances set estado=p_estado,revisado_por=a,revisado_en=now()
   where id=p_id and estado=case when p_estado='anulado' then 'aplicado' else 'reportado' end;
 elsif p_tipo='bitacora' then
  select empresa_id into emp from erp_multi.portal_bitacora where id=p_id;
  if a is null or emp is null or not erp_multi.es_admin_empresa(emp) then raise exception 'Requiere administrador de la empresa con doble factor' using errcode='42501'; end if;
  if p_estado not in ('incorporado','descartado','anulado') then raise exception 'Estado inválido' using errcode='22023'; end if;
  update erp_multi.portal_bitacora set estado=p_estado,revisado_por=a,revisado_en=now()
   where id=p_id and estado=case when p_estado='anulado' then 'incorporado' else 'nuevo' end;
 else
  raise exception 'Tipo inválido' using errcode='22023';
 end if;
 if found then insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'portal_revisar_'||p_tipo,emp::text||'/'||p_id::text,'{}',jsonb_build_object('estado',p_estado)); end if;
 return found;
end $$;
revoke all on function public.erp_equipo_revisar_reporte(text,uuid,text) from public,anon,authenticated,service_role;
grant execute on function public.erp_equipo_revisar_reporte(text,uuid,text) to authenticated;
