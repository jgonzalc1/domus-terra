begin;
-- All role grants, status mutations and audit events in this test roll back.
insert into erp_control.operadores(usuario_id) select id from auth.users where email='qa-alfa@domus-terra.invalid' on conflict(usuario_id) do update set activo=true;
do $$ begin if (select count(*) from erp_control.operadores where activo)<>1 then raise exception 'Fixture de operador no encontrado';end if;end $$;
select set_config('request.jwt.claims',(select jsonb_build_object('sub',u.id,'role','authenticated','aal','aal2','session_id',s.id)::text from auth.users u join auth.sessions s on s.user_id=u.id where u.email='qa-beta@domus-terra.invalid' order by s.created_at desc limit 1),true);
set local role authenticated;
do $$ begin
 begin perform public.erp_admin_snapshot();raise exception 'Usuario ERP accedió';exception when insufficient_privilege then null;end;
 begin perform erp_control.snapshot();raise exception 'Invocación privada no autorizada';exception when insufficient_privilege then null;end;
 begin perform public.erp_admin_cambiar('empresa_activa','10000000-0000-4000-8000-000000000001',null,'{"activa":true}','{"activa":false}');raise exception 'Mutación no autorizada';exception when insufficient_privilege then null;end;
end $$;
reset role;
select set_config('request.jwt.claims',(select jsonb_build_object('sub',u.id,'role','authenticated','aal','aal1','session_id',s.id)::text from auth.users u join auth.sessions s on s.user_id=u.id where u.email='qa-alfa@domus-terra.invalid' order by s.created_at desc limit 1),true);
set local role authenticated;
do $$ begin
 begin perform public.erp_admin_snapshot();raise exception 'Operador sin MFA accedió';exception when insufficient_privilege then null;end;
end $$;
reset role;
select set_config('request.jwt.claims',(select jsonb_build_object('sub',u.id,'role','authenticated','aal','aal2','session_id','00000000-0000-4000-8000-000000000000')::text from auth.users u where u.email='qa-alfa@domus-terra.invalid'),true);
set local role authenticated;
do $$ begin
 begin perform public.erp_admin_snapshot();raise exception 'Sesión inválida accedió';exception when insufficient_privilege then null;end;
end $$;
reset role;
select set_config('request.jwt.claims',(select jsonb_build_object('sub',u.id,'role','authenticated','aal','aal2','session_id',s.id)::text from auth.users u join auth.sessions s on s.user_id=u.id where u.email='qa-alfa@domus-terra.invalid' order by s.created_at desc limit 1),true);
set local role authenticated;
do $$
declare s jsonb; c uuid:='10000000-0000-4000-8000-000000000002'; member jsonb; sub jsonb; newplan text; expected jsonb;
begin
 s:=public.erp_admin_snapshot();
 if (s->'resumen'->>'empresas')::int<>2 or (s->'resumen'->>'usuarios')::int<>3 or jsonb_array_length(s->'empresas')<>2 then raise exception 'Resumen inesperado';end if;
 if (select count(*) from erp_multi.cotizaciones where empresa_id=c)<>0 then raise exception 'Operador obtuvo datos de otra empresa';end if;
 if public.erp_admin_cambiar('empresa_activa',c,null,'{"activa":true}','{"activa":false}') <> '{"activa":false}' then raise exception 'Suspensión falló';end if;
 begin perform public.erp_admin_cambiar('empresa_activa',c,null,'{"activa":true}','{"activa":false}');raise exception 'Versión obsoleta aceptada';exception when serialization_failure then null;end;
 if public.erp_admin_cambiar('empresa_activa',c,null,'{"activa":false}','{"activa":true}') <> '{"activa":true}' then raise exception 'Reactivar falló';end if;
 select value into member from jsonb_array_elements(s->'usuarios') where value->>'empresa_id'=c::text and value->>'email'='qa-beta@domus-terra.invalid';
 if public.erp_admin_cambiar('membresia_activa',(member->>'usuario_id')::uuid,c,'{"activa":true}','{"activa":false}') <> '{"activa":false}' then raise exception 'Suspensión membresía falló';end if;
 if public.erp_admin_cambiar('membresia_activa',(member->>'usuario_id')::uuid,c,'{"activa":false}','{"activa":true}') <> '{"activa":true}' then raise exception 'Reactivar membresía falló';end if;
 select value into sub from jsonb_array_elements(s->'suscripciones') where value->>'empresa_id'=c::text and value->>'estado'='activa';
 select value->>'codigo' into newplan from jsonb_array_elements(s->'planes') where (value->>'publicado')::boolean and value->>'codigo'<>sub->>'plan_codigo' and value->>'moneda'=sub->>'moneda' limit 1;
 expected:=jsonb_build_object('plan_codigo',sub->>'plan_codigo','precio',(sub->>'precio_mensual_acordado')::numeric,'moneda',sub->>'moneda','estado',sub->>'estado');
 if newplan is null or (public.erp_admin_cambiar('suscripcion_plan',(sub->>'id')::uuid,c,expected,jsonb_build_object('plan_codigo',newplan,'precio',12))->>'plan_codigo')<>newplan then raise exception 'Cambiar plan falló';end if;
 begin perform public.erp_admin_cambiar('suscripcion_plan',(sub->>'id')::uuid,'10000000-0000-4000-8000-000000000001',expected,jsonb_build_object('plan_codigo',newplan,'precio',12));raise exception 'Empresa incorrecta aceptada';exception when serialization_failure then null;end;
 begin perform public.erp_admin_cambiar('arbitraria',c,null,'{}','{}');raise exception 'Acción arbitraria aceptada';exception when insufficient_privilege then null;end;
 s:=public.erp_admin_snapshot();
 if jsonb_array_length(s->'auditoria')<>5 then raise exception 'Auditoría incompleta';end if;
 begin perform 1 from erp_control.operadores;raise exception 'Tabla operadores expuesta';exception when insufficient_privilege then null;end;
 begin perform 1 from erp_control.auditoria;raise exception 'Auditoría base expuesta';exception when insufficient_privilege then null;end;
end $$;
reset role;
rollback;