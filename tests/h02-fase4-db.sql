BEGIN;
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM auth.users WHERE lower(email)='info@domusterragt.com'),true);
INSERT INTO public.proyectos(id,nombre) VALUES ('f4qa-proy','QA Fase 4');
INSERT INTO public.proveedores(id,nombre) VALUES ('f4qa-prov','QA Fase 4');
SET LOCAL ROLE authenticated;
INSERT INTO public.ordenes_compra(id,numero,fecha,proveedor_id,proyecto_id,lineas,total,estado) VALUES ('f4qa-oc','QA-F4',CURRENT_DATE,'f4qa-prov','f4qa-proy','[{"cantidad":1,"precio":100}]',100,'borrador');
INSERT INTO public.centros_costo(id,codigo,nombre,activo) VALUES ('f4qa-cc','QA','QA',true);
INSERT INTO public.crm_leads(id,nombre,probabilidad,presupuesto) VALUES ('f4qa-lead','QA',50,100);
INSERT INTO public.bitacora_obra(id,proyecto_id,fecha,descripcion,avance) VALUES ('f4qa-bit','f4qa-proy',CURRENT_DATE,'QA',0);
INSERT INTO public.ordenes_cambio(id,proyecto_id,descripcion,monto,dias) VALUES ('f4qa-cambio','f4qa-proy','QA',100,2);
INSERT INTO public.fianzas(id,proyecto_id,fecha_vence,monto) VALUES ('f4qa-fianza','f4qa-proy',CURRENT_DATE+30,100);
INSERT INTO public.licencias_proyecto(id,proyecto_id,tipo) VALUES ('f4qa-lic','f4qa-proy','QA');
INSERT INTO public.pendientes_entrega(id,proyecto_id,descripcion,completado) VALUES ('f4qa-entrega','f4qa-proy','QA',false);
INSERT INTO public.horas_maquina(id,proyecto_id,oc_id,fecha,tipo_equipo,horas_trabajadas,costo_hora,total) VALUES ('f4qa-maq','f4qa-proy','f4qa-oc',CURRENT_DATE,'QA',5,15,75);
INSERT INTO public.traslados(id,proyecto_id,oc_id,fecha,material,viajes,costo_viaje,total) VALUES ('f4qa-tras','f4qa-proy','f4qa-oc',CURRENT_DATE,'QA',2,10,20);
INSERT INTO public.presupuesto_contable(id,presupuesto,bloqueado) VALUES ('principal','{"2026":{"f4qa-cta":{"anual":100,"mensual":{"01":100}}}}',false);
INSERT INTO public.cierres_contables(id,periodos) VALUES ('principal','{"2026-10":{"cerrado":true}}');
UPDATE public.cierres_contables SET periodos='{"2026-10":{"cerrado":false}}' WHERE id='principal';
UPDATE public.centros_costo SET updated_at=now() WHERE id='f4qa-cc';
DO $$
BEGIN
 IF (SELECT count(*) FROM public.auditoria_operaciones WHERE registro_id='f4qa-cc')<>1 THEN RAISE EXCEPTION 'Auditoría duplicó cambio sin contenido'; END IF;
 IF NOT EXISTS (SELECT 1 FROM public.auditoria_operaciones WHERE tabla='cierres_contables' AND operacion='UPDATE' AND actor_id=auth.uid()) THEN RAISE EXCEPTION 'Auditoría no registró autor y reapertura'; END IF;
 IF NOT EXISTS (SELECT 1 FROM public.horas_maquina WHERE id='f4qa-maq' AND oc_id='f4qa-oc' AND total=75) THEN RAISE EXCEPTION 'Relación maquinaria falló'; END IF;
 BEGIN INSERT INTO public.horas_maquina(id,proyecto_id,fecha,tipo_equipo,horas_trabajadas,costo_hora,total) VALUES ('f4qa-invalida','f4qa-proy',CURRENT_DATE,'QA',5,10,99); RAISE EXCEPTION 'Aceptó total incorrecto'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN INSERT INTO public.bitacora_obra(id,proyecto_id,fecha,descripcion) VALUES ('f4qa-huerfana','f4qa-noexiste',CURRENT_DATE,'QA'); RAISE EXCEPTION 'Aceptó relación huérfana'; EXCEPTION WHEN foreign_key_violation THEN NULL; END;
 BEGIN INSERT INTO public.auditoria_operaciones(tabla,operacion) VALUES ('fake','INSERT'); RAISE EXCEPTION 'Auditoría manipulable por cliente'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
DO $$
BEGIN
 IF EXISTS(SELECT 1 FROM public.crm_leads) OR EXISTS(SELECT 1 FROM public.presupuesto_contable) OR EXISTS(SELECT 1 FROM public.auditoria_operaciones) THEN RAISE EXCEPTION 'Usuario ajeno pudo leer'; END IF;
 BEGIN INSERT INTO public.centros_costo(id,codigo,nombre) VALUES ('f4qa-ajeno','QA','QA'); RAISE EXCEPTION 'Usuario ajeno pudo escribir'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET ROLE;
ROLLBACK;
SELECT 'OK: 11 tablas, controles, relaciones, auditoría y aislamiento' AS resultado,(SELECT count(*) FROM public.auditoria_operaciones WHERE registro_id LIKE 'f4qa-%')+(SELECT count(*) FROM public.centros_costo WHERE id LIKE 'f4qa-%')+(SELECT count(*) FROM public.proyectos WHERE id LIKE 'f4qa-%') AS qa_restantes;
