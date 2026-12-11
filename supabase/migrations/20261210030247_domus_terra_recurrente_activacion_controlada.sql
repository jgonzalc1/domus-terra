-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261210030247 · domus_terra_recurrente_activacion_controlada
create table erp_control.recurrente_activacion_control (
 singleton boolean primary key default true check(singleton),
 habilitada boolean not null default false
);
insert into erp_control.recurrente_activacion_control(singleton,habilitada) values(true,false);
alter table erp_control.recurrente_activacion_control enable row level security;
revoke all on erp_control.recurrente_activacion_control from public,anon,authenticated;
create table erp_control.recurrente_activaciones (
 referencia uuid primary key references erp_control.recurrente_checkout(id),
 empresa_id uuid unique references erp_saas.empresas(id),
 suscripcion_id uuid unique references erp_saas.suscripciones(id),
 estado text not null default 'pendiente' check(estado in ('pendiente','revision','activa')),
 motivo text,
 actualizado_en timestamptz not null default now()
);
alter table erp_control.recurrente_activaciones enable row level security;
revoke all on erp_control.recurrente_activaciones from public,anon,authenticated;
create function erp_control.recurrente_activar(p_ref uuid) returns text language plpgsql security definer set search_path='' as $$
declare c erp_control.recurrente_checkout%rowtype; s erp_control.solicitudes_comerciales%rowtype; p erp_control.recurrente_pagos_confirmados%rowtype; a erp_control.recurrente_activaciones%rowtype; emp uuid; sub uuid; nombre text; fin timestamptz; dias integer;
begin
 select * into a from erp_control.recurrente_activaciones where referencia=p_ref for update;
 if not found then raise exception 'Activación no registrada';end if;
 if a.estado='activa' then return 'activa';end if;
 if not exists(select 1 from erp_control.recurrente_activacion_control where singleton and habilitada for share) then return 'pendiente';end if;
 select * into c from erp_control.recurrente_checkout where id=p_ref and estado='confirmado' for update;
 if not found then raise exception 'Checkout no confirmado';end if;
 select * into p from erp_control.recurrente_pagos_confirmados where referencia=c.id and importe_centavos=c.importe_centavos and moneda=c.moneda;
 if not found then raise exception 'Pago no conciliado';end if;
 select * into s from erp_control.solicitudes_comerciales where id=c.solicitud_id and estado='pago_confirmado' and plan=c.plan and precio*100=c.importe_centavos and moneda=c.moneda for update;
 if not found or s.alta_id is not null then raise exception 'Solicitud no disponible';end if;
 if not exists(select 1 from auth.users u where u.id=c.usuario_id and lower(u.email)=lower(s.email) and u.email_confirmed_at is not null and (u.banned_until is null or u.banned_until<=now())) or not exists(select 1 from auth.mfa_factors f where f.user_id=c.usuario_id and f.factor_type='totp' and f.status='verified') then raise exception 'Identidad o MFA pendiente';end if;
 if not exists(select 1 from erp_control.legal_control where singleton and obligatorio for share) then raise exception 'Control legal no habilitado';end if;
 lock table erp_control.legal_vigentes in share mode;
 if (select count(*) from erp_control.legal_vigentes)<>5 or exists(select 1 from erp_control.legal_vigentes v where not exists(select 1 from erp_control.solicitud_aceptaciones e where e.solicitud_id=s.id and e.usuario_id=c.usuario_id and e.edicion_id=v.edicion_id and e.declara_autorizacion)) then raise exception 'Aceptación vigente pendiente';end if;
 if not exists(select 1 from erp_saas.planes where codigo=s.plan and publicado and precio_mensual=s.precio and moneda=s.moneda) or not exists(select 1 from erp_saas.roles_catalogo where clave='admin' and habilitado) then raise exception 'Plan o rol no disponible';end if;
 if c.suscripcion_externa is null then raise exception 'Suscripción externa pendiente de verificar';end if;
 nombre:=btrim(s.razon_social);
 if nombre~'[[:cntrl:]]' then raise exception 'Nombre inválido';end if;
 perform pg_advisory_xact_lock(hashtextextended(lower(nombre),94231));
 if exists(select 1 from erp_saas.empresas e where lower(btrim(e.nombre))=lower(nombre)) then raise exception 'Nombre de empresa existente';end if;
 if exists(select 1 from erp_saas.suscripciones x where x.proveedor_pago='recurrente' and x.referencia_externa=c.suscripcion_externa) then raise exception 'Suscripción externa ya asignada';end if;
 fin:=((p.confirmado_en at time zone 'America/Guatemala')+interval '1 month') at time zone 'America/Guatemala';
 if fin<=now() then raise exception 'Periodo inicial vencido';end if;
 dias:=extract(day from (fin-p.confirmado_en))::integer;
 emp:=gen_random_uuid();
 insert into erp_control.altas_pendientes(id,nombre,email,plan,precio,dias,estado_inicial,actor) values(emp,nombre,lower(s.email),s.plan,s.precio,dias,'activa',c.usuario_id);
 insert into erp_control.legal_aceptaciones(alta_id,usuario_id,edicion_id,aceptado_en,declara_autorizacion)
 select emp,c.usuario_id,e.edicion_id,e.aceptada_en,true from erp_control.solicitud_aceptaciones e join erp_control.legal_vigentes v on v.edicion_id=e.edicion_id where e.solicitud_id=s.id and e.usuario_id=c.usuario_id and e.declara_autorizacion;
 perform erp_control.legal_validar_alta(emp,nombre,c.usuario_id,s.plan,s.precio,dias,'activa');
 insert into erp_saas.empresas(id,nombre,activa) values(emp,nombre,true);
 insert into public.identidad_empresa(empresa_id,datos) values(emp,jsonb_build_object('nombreEmpresa',coalesce(nullif(btrim(s.nombre_comercial),''),nombre),'razonSocial',nombre,'nit',s.nit));
 insert into erp_saas.membresias(empresa_id,usuario_id,rol,activa) values(emp,c.usuario_id,'admin',true);
 insert into erp_saas.suscripciones(empresa_id,plan_codigo,estado,precio_mensual_acordado,moneda,inicio_periodo,fin_periodo,proveedor_pago,referencia_externa)
 values(emp,s.plan,'activa',s.precio,s.moneda,p.confirmado_en,fin,'recurrente',c.suscripcion_externa) returning id into sub;
 update erp_control.altas_pendientes set estado='completada' where id=emp;
 update erp_control.solicitudes_comerciales set estado='activa',alta_id=emp where id=s.id;
 update erp_control.recurrente_activaciones set estado='activa',empresa_id=emp,suscripcion_id=sub,motivo=null,actualizado_en=now() where referencia=p_ref;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(c.usuario_id,'alta_empresa_recurrente_automatica',emp::text,'{}',jsonb_build_object('origen','sistema','usuario_id',c.usuario_id,'suscripcion_id',sub,'plan',s.plan,'referencia',c.id,'intent_id',p.intent_id));
 return 'activa';
end $$;
revoke all on function erp_control.recurrente_activar(uuid) from public,anon,authenticated,service_role;
create function erp_control.recurrente_encolar_activacion() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if new.estado='pago_confirmado' and old.estado is distinct from new.estado then
 insert into erp_control.recurrente_activaciones(referencia) select id from erp_control.recurrente_checkout where solicitud_id=new.id and estado='confirmado' on conflict do nothing;
 end if;return new;
end $$;
revoke all on function erp_control.recurrente_encolar_activacion() from public,anon,authenticated,service_role;
create trigger recurrente_encolar_activacion after update of estado on erp_control.solicitudes_comerciales for each row execute function erp_control.recurrente_encolar_activacion();
create function public.erp_recurrente_procesar_activacion(p_ref uuid) returns text language plpgsql security definer set search_path='' as $$
declare resultado text;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'No autorizado' using errcode='42501';end if;
 begin resultado:=erp_control.recurrente_activar(p_ref);return resultado;
 exception when others then
 update erp_control.recurrente_activaciones set estado='revision',motivo=sqlstate,actualizado_en=now() where referencia=p_ref and estado<>'activa';
 return 'revision';
 end;
end $$;
revoke all on function public.erp_recurrente_procesar_activacion(uuid) from public,anon,authenticated;
grant execute on function public.erp_recurrente_procesar_activacion(uuid) to service_role;
