insert into public.cuentas_contables(id,codigo,nombre,tipo,naturaleza,descripcion,activa,datos_app) values
('cta_nom_2114','2114','IRTRA por pagar','2','acreedora','Aporte patronal separado de IGSS',true,'{}'::jsonb),
('cta_nom_2115','2115','INTECAP por pagar','2','acreedora','Aporte patronal separado de IGSS',true,'{}'::jsonb),
('cta_nom_6151-ADM','6151-ADM','IRTRA patronal — Administración','6','deudora','Aporte patronal separado de IGSS',true,'{"centroCosto":"ADM"}'::jsonb),
('cta_nom_6151-DIS','6151-DIS','IRTRA patronal — Diseño','6','deudora','Aporte patronal separado de IGSS',true,'{"centroCosto":"DIS"}'::jsonb),
('cta_nom_6151-OBR','6151-OBR','IRTRA patronal — Obra/Proyectos','6','deudora','Aporte patronal separado de IGSS',true,'{"centroCosto":"OBR"}'::jsonb),
('cta_nom_6151-VTA','6151-VTA','IRTRA patronal — Ventas','6','deudora','Aporte patronal separado de IGSS',true,'{"centroCosto":"VTA"}'::jsonb),
('cta_nom_6152-ADM','6152-ADM','INTECAP patronal — Administración','6','deudora','Aporte patronal separado de IGSS',true,'{"centroCosto":"ADM"}'::jsonb),
('cta_nom_6152-DIS','6152-DIS','INTECAP patronal — Diseño','6','deudora','Aporte patronal separado de IGSS',true,'{"centroCosto":"DIS"}'::jsonb),
('cta_nom_6152-OBR','6152-OBR','INTECAP patronal — Obra/Proyectos','6','deudora','Aporte patronal separado de IGSS',true,'{"centroCosto":"OBR"}'::jsonb),
('cta_nom_6152-VTA','6152-VTA','INTECAP patronal — Ventas','6','deudora','Aporte patronal separado de IGSS',true,'{"centroCosto":"VTA"}'::jsonb);

-- All ledger, bank and payroll updates run in one transaction and keep invoker RLS.
create or replace function public.erp_sync_nomina_cas(p_actor uuid,p_lotes jsonb)
returns jsonb language plpgsql security invoker set search_path=pg_catalog,public as $$
declare t text; changes jsonb; part jsonb; resultado jsonb:='{}'::jsonb; rows_ jsonb; n int; i int;
begin
  if auth.uid() is null or auth.uid() is distinct from p_actor or coalesce(auth.jwt()->>'aal','')<>'aal2' then
    raise exception 'Sesión AAL2 no autorizada' using errcode='42501';
  end if;
  if jsonb_typeof(p_lotes) is distinct from 'object' or
    (select count(*) from jsonb_object_keys(p_lotes))<>3 or
    not (p_lotes ?& array['diario_contable','movimientos_bancarios','planillas']) then raise exception 'Lote contable inválido'; end if;
  perform pg_advisory_xact_lock(hashtextextended('domus-nomina:'||p_actor::text,0));
  foreach t in array array['diario_contable','movimientos_bancarios','planillas'] loop
    changes:=p_lotes->t;
    if jsonb_typeof(changes) is distinct from 'array' then raise exception 'Cambios inválidos'; end if;
    n:=jsonb_array_length(changes);
    if n>1000 then raise exception 'Lote contable demasiado grande'; end if;
    rows_:='[]'::jsonb;
    if n>0 then
      if (select count(distinct value->'new'->>'id') from jsonb_array_elements(changes))<>n then raise exception 'Identidades faltantes o repetidas'; end if;
      i:=0;
      while i<n loop
        select jsonb_agg(x.value order by x.ord) into part from jsonb_array_elements(changes) with ordinality as x(value,ord) where x.ord>i and x.ord<=i+100;
        rows_:=rows_||public.erp_sync_cas(t,p_actor,part);
        i:=i+100;
      end loop;
    end if;
    resultado:=resultado||jsonb_build_object(t,rows_);
  end loop;
  return resultado;
end $$;
revoke all on function public.erp_sync_nomina_cas(uuid,jsonb) from public,anon;
grant execute on function public.erp_sync_nomina_cas(uuid,jsonb) to authenticated;

-- Server-side duplicate and overlap protection across distinct browsers.
create or replace function public.erp_no_solapar_planilla()
returns trigger language plpgsql security invoker set search_path=pg_catalog,public as $$
begin
 if new.estado in ('procesada','pagada') then
   if new.periodo !~ '^\d{4}-(0[1-9]|1[0-2])$' or new.tipo_planilla is null or new.tipo_planilla not in ('mensual','quincenal1','quincenal2') then raise exception 'Periodo/tipo de planilla inválido'; end if;
   perform pg_advisory_xact_lock(hashtextextended('domus-planilla:'||new.periodo,0));
   if exists(select 1 from public.planillas p where p.id<>new.id and p.periodo=new.periodo and p.estado in ('procesada','pagada') and (p.tipo_planilla=new.tipo_planilla or new.tipo_planilla='mensual' or p.tipo_planilla='mensual')) then
     raise exception 'Ya existe una planilla activa para el período' using errcode='23505';
   end if;
 end if;
 return new;
end $$;
revoke all on function public.erp_no_solapar_planilla() from public,anon;
grant execute on function public.erp_no_solapar_planilla() to authenticated;
create trigger erp_no_solapar_planilla before insert or update of estado,periodo,tipo_planilla on public.planillas for each row execute function public.erp_no_solapar_planilla();

-- Current single-administrator deployment: never expand data access. Permission probe
-- uses existing invoker RLS (the 2120 account must be visible to the current AAL2 owner).
create or replace function public.erp_nomina_acceso()
returns boolean language sql stable security invoker set search_path=pg_catalog,public as $$
 select auth.uid() is not null and coalesce(auth.jwt()->>'aal','')='aal2' and exists(select 1 from public.cuentas_contables where codigo='2120' and activa=true and not coalesce(grupo,false))
$$;
revoke all on function public.erp_nomina_acceso() from public,anon;
grant execute on function public.erp_nomina_acceso() to authenticated;

-- Deferred validation: even older clients cannot commit a partially linked payroll.
create or replace function public.erp_validar_nomina_vinculos(p_id text)
returns void language plpgsql security invoker set search_path=pg_catalog,public as $$
declare p public.planillas%rowtype; n int; movs int; saldo numeric; pagado numeric;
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
revoke all on function public.erp_validar_nomina_vinculos(text) from public,anon;
grant execute on function public.erp_validar_nomina_vinculos(text) to authenticated;

create or replace function public.erp_verificar_nomina_diferida()
returns trigger language plpgsql security invoker set search_path=pg_catalog,public as $$
declare anterior text; nuevo text;
begin
 if tg_table_name='planillas' then
   if tg_op<>'INSERT' then anterior:=old.id; end if;
   if tg_op<>'DELETE' then nuevo:=new.id; end if;
 else
   if tg_op<>'INSERT' then anterior:=old.datos_app->>'planillaId'; end if;
   if tg_op<>'DELETE' then nuevo:=new.datos_app->>'planillaId'; end if;
 end if;
 if anterior is not null then perform public.erp_validar_nomina_vinculos(anterior); end if;
 if nuevo is not null and nuevo is distinct from anterior then perform public.erp_validar_nomina_vinculos(nuevo); end if;
 return null;
end $$;
revoke all on function public.erp_verificar_nomina_diferida() from public,anon;
grant execute on function public.erp_verificar_nomina_diferida() to authenticated;
create constraint trigger erp_nomina_diferida after insert or update or delete on public.planillas deferrable initially deferred for each row execute function public.erp_verificar_nomina_diferida();
create constraint trigger erp_nomina_diferida after insert or update or delete on public.diario_contable deferrable initially deferred for each row execute function public.erp_verificar_nomina_diferida();
create constraint trigger erp_nomina_diferida after insert or update or delete on public.movimientos_bancarios deferrable initially deferred for each row execute function public.erp_verificar_nomina_diferida();
