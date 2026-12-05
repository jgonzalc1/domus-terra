begin;
-- Escritura atómica de documentos y auxiliares de los planes sin contabilidad manual.
create function erp_multi.erp_sync_finanzas_cas(p_actor uuid,p_empresa uuid,p_lotes jsonb) returns jsonb
language plpgsql security invoker set search_path='' as $$
declare t text; lote jsonb; parte jsonb; salida jsonb:='{}'::jsonb; filas jsonb; n integer; i integer;
begin
 if auth.uid() is null or auth.uid() is distinct from p_actor or p_empresa is null or not erp_multi.es_admin_empresa(p_empresa) then raise exception 'Sesión no autorizada' using errcode='42501';end if;
 if jsonb_typeof(p_lotes) is distinct from 'object' or (select count(*) from jsonb_object_keys(p_lotes))<>6 or not (p_lotes ?& array['gastos','pagos_cxp','ingresos','cxc','movimientos_bancarios','diario_contable']) then raise exception 'Lote financiero inválido';end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('domus-multi-conta:'||p_empresa::text,0));
 foreach t in array array['gastos','pagos_cxp','ingresos','cxc','movimientos_bancarios','diario_contable'] loop
  lote:=p_lotes->t;if jsonb_typeof(lote) is distinct from 'array' then raise exception 'Cambios inválidos';end if;
  n:=jsonb_array_length(lote);if n>1000 or (select count(distinct value->'new'->>'id') from jsonb_array_elements(lote))<>n then raise exception 'Lote demasiado grande o IDs duplicados';end if;
  i:=0;filas:='[]'::jsonb;
  while i<n loop select jsonb_agg(x.value order by x.ord) into parte from jsonb_array_elements(lote) with ordinality x(value,ord) where x.ord>i and x.ord<=i+100;
   filas:=filas||erp_multi.erp_sync_cas(t,p_actor,p_empresa,parte);i:=i+100;
  end loop;
  salida:=salida||jsonb_build_object(t,filas);
 end loop;
 return salida;
end $$;
revoke all on function erp_multi.erp_sync_finanzas_cas(uuid,uuid,jsonb) from public,anon,authenticated;
grant execute on function erp_multi.erp_sync_finanzas_cas(uuid,uuid,jsonb) to authenticated;

-- Incluso una llamada directa a una tabla deberá completar la contabilidad en la misma transacción.
-- Se verifica el estado final, no el orden temporal de las filas del lote.
create function erp_control.verificar_documento_contabilizado() returns trigger
language plpgsql security definer set search_path='' as $$
declare ctx jsonb; emp uuid; src text; link text; tipo text; iva numeric; retiva numeric; retisr numeric; anulado boolean; esperado text[]; presentes int; activos int; movimiento int; banco text; tipo_doc text;
begin
 if auth.uid() is null then return null;end if;
 emp:=case when tg_op='DELETE' then old.empresa_id else new.empresa_id end;ctx:=erp_control.plan_contexto(emp);
 if (ctx->'modulos')?'contabilidad' then return null;end if;
 if tg_table_name='gastos' then
  select id,estado='anulado',iva_monto,banco_id,estado into src,anulado,iva,banco,tipo from erp_multi.gastos where empresa_id=emp and id=new.id;
  if not found then return null;end if;
  link:='gastoId';esperado:=array['asi-gasto-'||src];if coalesce(iva,0)>0 then esperado:=esperado||('asi-gasto-iva-'||src);end if;
 elsif tg_table_name='ingresos' then
  select id,estado='anulado',iva_monto,banco_id,tipo_documento into src,anulado,iva,banco,tipo_doc from erp_multi.ingresos where empresa_id=emp and id=new.id;
  if not found then return null;end if;
  link:='ingresoId';esperado:=array['asi-ing-'||src];if tipo_doc='factura' and coalesce(iva,0)>0 then esperado:=esperado||('asi-ing-iva-'||src);end if;
  if tipo_doc='recibo' and exists(select 1 from erp_multi.diario_contable d where d.empresa_id=emp and d.id='asi-cobro-'||src) then esperado:=array['asi-cobro-'||src];end if;
 elsif tg_table_name='pagos_cxp' then
  select id,estado='anulado',ret_iva,ret_isr,banco_id into src,anulado,retiva,retisr,banco from erp_multi.pagos_cxp where empresa_id=emp and id=new.id;
  if not found then return null;end if;
  link:='pagoId';esperado:=array['asi-ppago-'||src];if coalesce(retiva,0)>0 then esperado:=esperado||('asi-ppago-retiva-'||src);end if;if coalesce(retisr,0)>0 then esperado:=esperado||('asi-ppago-retisr-'||src);end if;
 else return null;end if;
 select count(*),count(*) filter(where not coalesce(d.anulado,false)) into presentes,activos from erp_multi.diario_contable d where d.empresa_id=emp and d.datos_app->>link=src and d.id=any(esperado);
 if not coalesce(anulado,false) and (presentes<>cardinality(esperado) or activos<>cardinality(esperado)) then raise exception 'Documento y asientos automáticos deben guardarse juntos' using errcode='42501';end if;
 if coalesce(anulado,false) and activos<>0 then raise exception 'Anulación debe incluir todos los asientos' using errcode='42501';end if;
 if tg_table_name='ingresos' and tipo_doc='recibo' then
  select count(*) into movimiento from erp_multi.movimientos_bancarios m where m.empresa_id=emp and m.id='mov_cobro_'||src and m.datos_app->>'reciboId'=src and not coalesce(m.anulado,false);
  if movimiento<>(case when coalesce(anulado,false) then 0 else 1 end) then raise exception 'Recibo y movimiento bancario deben guardarse juntos' using errcode='42501';end if;
 elsif tg_table_name='pagos_cxp' then
  select count(*) into movimiento from erp_multi.movimientos_bancarios m where m.empresa_id=emp and m.id='mov_ppago_'||src and m.pago_id=src and not coalesce(m.anulado,false);
  if movimiento<>(case when coalesce(anulado,false) then 0 else 1 end) then raise exception 'Pago y movimiento bancario deben guardarse juntos' using errcode='42501';end if;
 elsif tg_table_name='gastos' then
  select count(*) into movimiento from erp_multi.movimientos_bancarios m where m.empresa_id=emp and m.datos_app->>'referenciaGastoId'=src and m.pago_id is null and not coalesce(m.anulado,false);
  if (coalesce(anulado,false) and movimiento<>0) or (tipo='pagado' and banco is not null and not exists(select 1 from erp_multi.pagos_cxp p where p.empresa_id=emp and p.gasto_ref=src and p.estado<>'anulado') and movimiento<>1) then raise exception 'Gasto y movimiento bancario deben guardarse juntos' using errcode='42501';end if;
 end if;
 return null;
end $$;
revoke all on function erp_control.verificar_documento_contabilizado() from public,anon,authenticated;
create constraint trigger dt_plan_documento_atomico after insert or update on erp_multi.gastos deferrable initially deferred for each row execute function erp_control.verificar_documento_contabilizado();
create constraint trigger dt_plan_documento_atomico after insert or update on erp_multi.ingresos deferrable initially deferred for each row execute function erp_control.verificar_documento_contabilizado();
create constraint trigger dt_plan_documento_atomico after insert or update on erp_multi.pagos_cxp deferrable initially deferred for each row execute function erp_control.verificar_documento_contabilizado();
commit;