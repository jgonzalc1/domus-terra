alter table public.planillas add column total_irtra numeric not null default 0 check(total_irtra>=0), add column total_intecap numeric not null default 0 check(total_intecap>=0);
alter table public.planilla_empleados add column irtra numeric not null default 0 check(irtra>=0), add column intecap numeric not null default 0 check(intecap>=0);
create or replace function public.dt_normalizar_planilla_fase2()
returns trigger language plpgsql security invoker set search_path to '' as $$
declare p jsonb; n int; i int:=0;
begin
 if new.lineas_sync is null then return new; end if;
 if jsonb_typeof(new.lineas_sync)<>'array' or jsonb_array_length(new.lineas_sync)<1 then raise exception 'Planilla sin detalle: %',new.id; end if;
 select count(*) into n from public.planilla_empleados where planilla_id=new.id;
 if n>0 and n<>jsonb_array_length(new.lineas_sync) then raise exception 'Conflicto de empleados en planilla %',new.id; end if;
 for p in select value from jsonb_array_elements(new.lineas_sync) loop
  i:=i+1;
  if not exists(select 1 from public.empleados where id=p->>'empleado_id') then raise exception 'Empleado inexistente en planilla %',new.id; end if;
  insert into public.planilla_empleados(id,planilla_id,empleado_id,salario_base,bonificacion,otros_ingresos,salario_bruto,igss_laboral,isr,otros_descuentos,salario_neto,igss_patronal,irtra,intecap)
  values(new.id||':'||(p->>'empleado_id'),new.id,p->>'empleado_id',(p->>'salario_base')::numeric,(p->>'bonificacion')::numeric,(p->>'otros_ingresos')::numeric,(p->>'salario_bruto')::numeric,(p->>'igss_laboral')::numeric,(p->>'isr')::numeric,(p->>'otros_descuentos')::numeric,(p->>'salario_neto')::numeric,(p->>'igss_patronal')::numeric,coalesce((p->>'irtra')::numeric,0),coalesce((p->>'intecap')::numeric,0))
  on conflict(id) do update set salario_base=excluded.salario_base,bonificacion=excluded.bonificacion,otros_ingresos=excluded.otros_ingresos,salario_bruto=excluded.salario_bruto,igss_laboral=excluded.igss_laboral,isr=excluded.isr,otros_descuentos=excluded.otros_descuentos,salario_neto=excluded.salario_neto,igss_patronal=excluded.igss_patronal,irtra=excluded.irtra,intecap=excluded.intecap
  where public.planilla_empleados.planilla_id=new.id and public.planilla_empleados.empleado_id=excluded.empleado_id;
 end loop;
 if (select count(*) from public.planilla_empleados where planilla_id=new.id)<>i then raise exception 'Detalle duplicado o incompatible en planilla %',new.id; end if;
 if abs((select sum(irtra) from public.planilla_empleados where planilla_id=new.id)-new.total_irtra)>0.005 or abs((select sum(intecap) from public.planilla_empleados where planilla_id=new.id)-new.total_intecap)>0.005 then raise exception 'Aportes patronales descuadrados en planilla %',new.id; end if;
 return new;
end $$;

create or replace function public.erp_validar_nomina_vinculos(p_id text)
returns void language plpgsql security invoker set search_path=pg_catalog,public as $$
declare p public.planillas%rowtype; n int; movs int; saldo numeric; pagado numeric; c record; balance numeric;
begin
 if coalesce(p_id,'')='' then return; end if;
 select * into p from public.planillas where id=p_id;
 select count(*) into n from public.diario_contable where datos_app->>'planillaId'=p_id and not coalesce(anulado,false);
 select count(*),coalesce(sum(monto),0) into movs,pagado from public.movimientos_bancarios where datos_app->>'planillaId'=p_id and not coalesce(anulado,false);
 if p.id is null then
   if n>0 or movs>0 then raise exception 'Nómina sin planilla vinculada' using errcode='23514'; end if;
   return;
 end if;
 if p.estado in ('anulada','borrador') then
   if n>0 or movs>0 then raise exception 'Planilla no vigente con asientos o pagos activos' using errcode='23514'; end if;
   return;
 end if;
 select coalesce(sum(case when d.tipo='C' then d.monto else -d.monto end),0) into saldo
 from public.diario_partidas d join public.diario_contable a on a.id=d.asiento_id
 where a.datos_app->>'planillaId'=p_id and not coalesce(a.anulado,false) and d.cuenta_codigo='2120';
 if p.asiento_id is distinct from p.id or n=0 or p.total_neto is null or p.total_neto<0 then
   raise exception 'Planilla sin devengo contable válido' using errcode='23514';
 end if;
 for c in select * from (values ('2111',coalesce(p.total_isr,0)),('2112',coalesce(p.total_igss_patronal,0)),('2113',coalesce(p.total_igss_laboral,0)),('2114',p.total_irtra),('2115',p.total_intecap)) as t(codigo,importe) loop
   select coalesce(sum(case when d.tipo='C' then d.monto else -d.monto end),0) into balance
   from public.diario_partidas d join public.diario_contable a on a.id=d.asiento_id
   where a.datos_app->>'planillaId'=p_id and not coalesce(a.anulado,false) and d.cuenta_codigo=c.codigo;
   if abs(balance-c.importe)>0.005 then raise exception 'Pasivo patronal/retención no conciliado: %',c.codigo using errcode='23514';end if;
 end loop;
 if p.estado='procesada' and (movs<>0 or abs(saldo-p.total_neto)>0.005) then
   raise exception 'Devengo de nómina no conciliado con sueldos por pagar' using errcode='23514';
 end if;
 if p.estado='pagada' and (movs<>1 or p.fecha_pago is null or abs(pagado-p.total_neto)>0.005 or abs(saldo)>0.005 or
   not exists(select 1 from public.movimientos_bancarios m join public.diario_contable a on a.id=m.asiento_id
     where m.datos_app->>'planillaId'=p_id and not coalesce(m.anulado,false) and m.tipo='egreso'
       and a.datos_app->>'planillaId'=p_id and not coalesce(a.anulado,false)
       and m.id=p.datos_app->'pagoNomina'->>'movimientoId' and a.id=p.datos_app->'pagoNomina'->>'asientoId')) then
   raise exception 'Pago de nómina no conciliado' using errcode='23514';
 end if;
end $$;
