-- Prueba aislada sin registros persistentes. Ejecutar tras la migración.
BEGIN;
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM auth.users LIMIT 1),true);
SET LOCAL ROLE authenticated;
DO $$
DECLARE a uuid := auth.uid(); oldrow jsonb; r jsonb;
BEGIN
 r:=public.erp_sync_cas('presupuestos',a,'[{"expected":null,"new":{"id":"f5qa-p","numero":"QA","datos_app":{"nota":"QA"}}}]');
 IF r->0->>'id'<>'f5qa-p' THEN RAISE EXCEPTION 'Inserción no confirmada'; END IF;
 r:=public.erp_sync_cas('presupuesto_items',a,'[{"expected":null,"new":{"id":"f5qa-i","presupuesto_id":"f5qa-p","descripcion":"QA","cantidad":2,"precio_unitario":30,"subtotal":60}}]');
 r:=public.erp_sync_cas('cxp',a,'[{"expected":null,"new":{"id":"f5qa-c","concepto":"QA","monto_original":100,"monto_pagado":20}}]');
 IF (r->0->>'saldo')::numeric<>80 THEN RAISE EXCEPTION 'Saldo inválido'; END IF;
 r:=public.erp_sync_cas('seguimiento',a,'[{"expected":null,"new":{"id":"f5qa-s","titulo":"QA","avance_pct":30}}]');
 oldrow:=r->0;
 r:=public.erp_sync_cas('seguimiento',a,jsonb_build_array(jsonb_build_object('expected',oldrow,'new',jsonb_build_object('id','f5qa-s','avance_pct',40))));
 IF (r->0->>'avance_pct')::integer<>40 THEN RAISE EXCEPTION 'Actualización inválida'; END IF;
 BEGIN PERFORM public.erp_sync_cas('seguimiento',a,jsonb_build_array(jsonb_build_object('expected',oldrow,'new',jsonb_build_object('id','f5qa-s','avance_pct',50)))); RAISE EXCEPTION 'Aceptó versión obsoleta'; EXCEPTION WHEN serialization_failure THEN NULL; END;
 BEGIN PERFORM public.erp_sync_cas('seguimiento',a,'[{"expected":null,"new":{"id":"f5qa-s","titulo":"duplicado"}}]'); RAISE EXCEPTION 'Sobrescribió existente'; EXCEPTION WHEN serialization_failure THEN NULL; END;
 BEGIN PERFORM public.erp_sync_cas('auditoria_operaciones',a,'[{"expected":null,"new":{"id":"f5qa-evil"}}]'); RAISE EXCEPTION 'Aceptó auditoría'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 BEGIN PERFORM public.erp_sync_cas('presupuesto_items',a,'[{"expected":null,"new":{"id":"f5qa-h","presupuesto_id":"f5qa-noexiste","descripcion":"QA"}}]'); RAISE EXCEPTION 'Aceptó huérfano'; EXCEPTION WHEN foreign_key_violation THEN NULL; END;
 BEGIN PERFORM public.erp_sync_cas('cxp',a,'[{"expected":null,"new":{"id":"f5qa-g","concepto":"QA","saldo":999}}]'); RAISE EXCEPTION 'Aceptó columna generada'; EXCEPTION WHEN raise_exception THEN IF SQLERRM<>'Columna no escribible' THEN RAISE; END IF; END;
 BEGIN PERFORM public.erp_sync_cas('seguimiento',a,'[{"expected":null,"new":{"id":"f5qa-b","titulo":"QA"}},{"expected":null,"new":{"id":"f5qa-s","titulo":"conflicto"}}]'); RAISE EXCEPTION 'Aceptó lote inválido'; EXCEPTION WHEN serialization_failure THEN NULL; END;
 IF EXISTS(SELECT 1 FROM public.seguimiento WHERE id='f5qa-b') THEN RAISE EXCEPTION 'Lote parcial'; END IF;
END $$;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
DO $$ BEGIN
 BEGIN PERFORM public.erp_sync_cas('seguimiento',auth.uid(),'[{"expected":null,"new":{"id":"f5qa-ajeno","titulo":"QA"}}]'); RAISE EXCEPTION 'Usuario ajeno pudo escribir'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET ROLE;
ROLLBACK;
SELECT 'OK contratos, CAS, lote atómico y RLS' AS resultado,
 (SELECT count(*) FROM public.auditoria_operaciones WHERE registro_id LIKE 'f5qa-%') AS auditoria_qa,
 (SELECT count(*) FROM public.presupuestos WHERE id LIKE 'f5qa-%')+(SELECT count(*) FROM public.presupuesto_items WHERE id LIKE 'f5qa-%')+(SELECT count(*) FROM public.cxp WHERE id LIKE 'f5qa-%')+(SELECT count(*) FROM public.seguimiento WHERE id LIKE 'f5qa-%') AS qa_restantes;
