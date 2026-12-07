-- Run ONLY in isolated QA: never commits fixture data.
begin;
do $qa$
declare op uuid; os uuid; a uuid; sa uuid; em text; b uuid; sb uuid; plan text; bid uuid:=gen_random_uuid(); alias text; ids uuid[]; newer uuid; res jsonb; denied boolean;
begin
 if exists(select 1 from erp_control.legal_vigentes) then raise exception 'QA requiere catálogo vacío'; end if;
 select u.id,s.id into op,os from auth.users u join erp_control.operadores o on o.usuario_id=u.id and o.activo join auth.sessions s on s.user_id=u.id where s.not_after is null or s.not_after>now() limit 1;
 select u.id,s.id,lower(u.email) into a,sa,em from auth.users u join auth.sessions s on s.user_id=u.id where u.id<>op and u.email_confirmed_at is not null and (u.banned_until is null or u.banned_until<=now()) and (s.not_after is null or s.not_after>now()) and exists(select 1 from auth.mfa_factors f where f.user_id=u.id and f.status='verified' and f.factor_type='totp') limit 1;
 select u.id,s.id into b,sb from auth.users u join auth.sessions s on s.user_id=u.id where u.id not in (a,op) and u.email_confirmed_at is not null and (u.banned_until is null or u.banned_until<=now()) and (s.not_after is null or s.not_after>now()) limit 1;
 select codigo into plan from erp_saas.planes where publicado limit 1;
 if op is null or a is null or b is null or plan is null then raise exception 'Faltan cuentas QA';end if;
 alias:='QA alta legal '||bid;
 insert into erp_control.altas_pendientes(id,nombre,email,plan,precio,dias,estado_inicial,actor) values(bid,alias,em,plan,0,30,'prueba',op);
 update erp_control.legal_control set obligatorio=true where singleton;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',op,'aal','aal2','session_id',os)::text,true);
 denied:=false;begin perform public.erp_admin_completar_alta(bid);exception when invalid_parameter_value then if sqlerrm<>'Documentación legal no publicada completamente' then raise;end if;denied:=true;end;if not denied then raise exception 'Alta sin catálogo admitida';end if;
 insert into erp_control.legal_ediciones(codigo,version,titulo,contenido) select c,'QA-'||bid,c,'Documento ficticio solo QA' from unnest(array['TC-001','PP-001','PS-001','PR-001','PSC-001']) c;
 insert into erp_control.legal_vigentes select codigo,id from erp_control.legal_ediciones where version='QA-'||bid;
 select array_agg(edicion_id) into ids from erp_control.legal_vigentes;
 denied:=false;begin perform public.erp_admin_completar_alta(bid);exception when invalid_parameter_value then if sqlerrm<>'El cliente debe aceptar todos los documentos legales vigentes' then raise;end if;denied:=true;end;if not denied then raise exception 'Alta sin aceptación admitida';end if;
 denied:=false;begin perform erp_control.alta_empresa(bid,alias,em,plan,0,30,'prueba');exception when invalid_parameter_value then if sqlerrm<>'El cliente debe aceptar todos los documentos legales vigentes' then raise;end if;denied:=true;end;if not denied then raise exception 'Alta directa sin aceptación admitida';end if;
 denied:=false;begin perform erp_control.alta_empresa(gen_random_uuid(),alias,em,plan,0,30,'prueba');exception when invalid_parameter_value then if sqlerrm<>'Se requiere una solicitud de alta vigente con los mismos datos' then raise;end if;denied:=true;end;if not denied then raise exception 'Alta directa sin solicitud admitida';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',b,'aal','aal2','session_id',sb)::text,true);
 if public.erp_legal_pendientes()->'altas' @> jsonb_build_array(jsonb_build_object('id',bid)) then raise exception 'Alta ajena visible';end if;
 denied:=false;begin perform public.erp_legal_aceptar(bid,ids,true);exception when insufficient_privilege then denied:=true;end;if not denied then raise exception 'Aceptación ajena admitida';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',a,'aal','aal2','session_id',sa)::text,true);
 perform public.erp_legal_aceptar(bid,ids,true);
 insert into erp_control.legal_ediciones(codigo,version,titulo,contenido) values('TC-001','QA2-'||bid,'TC QA v2','Versión ficticia actualizada') returning id into newer;
 update erp_control.legal_vigentes set edicion_id=newer where codigo='TC-001';
 denied:=false;begin perform public.erp_legal_aceptar(bid,ids,true);exception when raise_exception then if sqlerrm<>'Documentos no vigentes o incompletos; vuelva a consultar' then raise;end if;denied:=true;end;if not denied then raise exception 'Versión obsoleta admitida';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',op,'aal','aal2','session_id',os)::text,true);
 denied:=false;begin perform public.erp_admin_completar_alta(bid);exception when invalid_parameter_value then if sqlerrm<>'El cliente debe aceptar todos los documentos legales vigentes' then raise;end if;denied:=true;end;if not denied then raise exception 'Alta con versión obsoleta admitida';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',a,'aal','aal2','session_id',sa)::text,true);
 select array_agg(edicion_id) into ids from erp_control.legal_vigentes;
 perform public.erp_legal_aceptar(bid,ids,true);
 perform set_config('request.jwt.claims',jsonb_build_object('sub',op,'aal','aal2','session_id',os)::text,true);
 denied:=false;begin perform erp_control.alta_empresa(bid,alias,em,plan,1,30,'prueba');exception when invalid_parameter_value then if sqlerrm<>'Se requiere una solicitud de alta vigente con los mismos datos' then raise;end if;denied:=true;end;if not denied then raise exception 'Cambio comercial no autorizado admitido';end if;
 res:=public.erp_admin_completar_alta(bid);
 if res->>'empresa_id'<>bid::text or not exists(select 1 from erp_saas.empresas e where e.id=bid and e.activa) or not exists(select 1 from erp_saas.membresias m where m.empresa_id=bid and m.usuario_id=a and m.rol='admin' and m.activa) or not exists(select 1 from erp_saas.suscripciones s where s.empresa_id=bid and s.estado='prueba') or not exists(select 1 from erp_control.altas_pendientes p where p.id=bid and p.estado='completada') then raise exception 'Alta válida no completada';end if;
 if jsonb_array_length(public.erp_admin_legal_evidencias(bid))<>6 then raise exception 'Historial incompleto';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',b,'aal','aal2','session_id',sb)::text,true);
 denied:=false;begin perform public.erp_admin_legal_evidencias(bid);exception when insufficient_privilege then denied:=true;end;if not denied then raise exception 'Consulta admin ajena admitida';end if;
end $qa$;
select 'OK: catálogo incompleto, falta aceptación, alta directa, solicitud inexistente, aislamiento de dos sesiones, versiones obsoletas, reaceptación, cambio comercial, alta válida, historial y permisos de consulta' as resultado;
rollback;

-- Additional regression: fictitious account, no external mail, rollback only.
begin;
do $qa$
declare op uuid; os uuid; demo uuid:=gen_random_uuid(); bid uuid:=gen_random_uuid(); em text; nm text; plan text; denied boolean; res jsonb;
begin
 select o.usuario_id,s.id into op,os from erp_control.operadores o join auth.sessions s on s.user_id=o.usuario_id where o.activo and (s.not_after is null or s.not_after>now()) limit 1;
 select codigo into plan from erp_saas.planes where publicado limit 1;
 if op is null or plan is null then raise exception 'Faltan fixtures';end if;
 em:='qa-'||demo||'@example.invalid';nm:='QA autenticación '||bid;
 insert into auth.users(id,email) values(demo,em);
 insert into erp_control.altas_pendientes(id,nombre,email,plan,precio,dias,estado_inicial,actor) values(bid,nm,em,plan,0,30,'prueba',op);
 update erp_control.legal_control set obligatorio=true where singleton;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',op,'aal','aal2','session_id',os)::text,true);
 denied:=false;begin perform public.erp_admin_completar_alta(bid);exception when invalid_parameter_value then if sqlerrm<>'No hay una cuenta confirmada y habilitada con ese correo' then raise;end if;denied:=true;end;if not denied then raise exception 'Correo no confirmado admitido';end if;
 update auth.users set email_confirmed_at=now() where id=demo;
 denied:=false;begin perform public.erp_admin_completar_alta(bid);exception when invalid_parameter_value then if sqlerrm<>'El cliente debe configurar y verificar su autenticador' then raise;end if;denied:=true;end;if not denied then raise exception 'Alta sin MFA admitida';end if;
 update erp_control.legal_control set obligatorio=false where singleton;
 res:=public.erp_admin_completar_alta(bid);
 if res->>'empresa_id'<>bid::text then raise exception 'Regresión al desactivar control';end if;
end $qa$;
select 'OK: correo no confirmado, MFA no configurado y compatibilidad con control desactivado' as resultado;
rollback;
