-- H03/H02: reponer permisos SQL sin ampliar las políticas RLS.
-- Aplicada y verificada manualmente en el proyecto actual el 2026-12-03.
-- Requiere esquema y políticas previamente configurados; no es migración inicial.
BEGIN;
DO $$
DECLARE v_qual text; v_count int;
BEGIN
 SELECT qual INTO STRICT v_qual FROM pg_policies
 WHERE schemaname='public' AND tablename='clientes' AND cmd='ALL'
 AND roles=ARRAY['authenticated']::name[] AND qual=with_check 
 AND qual LIKE '%auth.uid()%' AND qual NOT LIKE '% OR %';
 SELECT count(*) INTO v_count FROM pg_policies p
 JOIN pg_class c ON c.relname=p.tablename
 JOIN pg_namespace n ON n.oid=c.relnamespace AND n.nspname=p.schemaname
 WHERE p.schemaname='public' AND p.tablename IN ('articulos_inv','cotizaciones','movimientos_inventario')
 AND c.relrowsecurity AND p.roles=ARRAY['authenticated']::name[] AND p.cmd='ALL'
 AND p.qual=v_qual AND p.with_check=v_qual;
 IF v_count<>3 OR (SELECT count(*) FROM pg_policies WHERE schemaname='public' AND tablename IN ('articulos_inv','cotizaciones','movimientos_inventario'))<>3 THEN
   RAISE EXCEPTION 'No concuerdan las políticas RLS de propietario';
 END IF;
END $$;
GRANT SELECT, INSERT, UPDATE ON public.articulos_inv, public.cotizaciones, public.movimientos_inventario TO authenticated;
COMMIT;
