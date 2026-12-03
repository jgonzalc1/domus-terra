-- H01/H02 fase 2: persistencia de módulos existentes; cambios aditivos, sin borrar datos.
BEGIN;
ALTER TABLE public.proveedores
  ADD COLUMN IF NOT EXISTS regimen text,
  ADD COLUMN IF NOT EXISTS web text,
  ADD COLUMN IF NOT EXISTS datos_app jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.gastos
  ADD COLUMN IF NOT EXISTS tipo_documento text,
  ADD COLUMN IF NOT EXISTS subtotal numeric,
  ADD COLUMN IF NOT EXISTS iva_pct numeric,
  ADD COLUMN IF NOT EXISTS cuenta_gasto text,
  ADD COLUMN IF NOT EXISTS cuenta_pago text,
  ADD COLUMN IF NOT EXISTS centro_costo text,
  ADD COLUMN IF NOT EXISTS oc_id text,
  ADD COLUMN IF NOT EXISTS renglon_id text,
  ADD COLUMN IF NOT EXISTS referencia text,
  ADD COLUMN IF NOT EXISTS fecha_pago date,
  ADD COLUMN IF NOT EXISTS datos_app jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.cuentas_bancarias
  ADD COLUMN IF NOT EXISTS saldo_banco numeric,
  ADD COLUMN IF NOT EXISTS alerta_saldo numeric,
  ADD COLUMN IF NOT EXISTS cuenta_contable text,
  ADD COLUMN IF NOT EXISTS meses_cerrados jsonb,
  ADD COLUMN IF NOT EXISTS datos_app jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.movimientos_bancarios
  ADD COLUMN IF NOT EXISTS banco_destino_id text,
  ADD COLUMN IF NOT EXISTS transferencia_id text,
  ADD COLUMN IF NOT EXISTS cuenta_contable text,
  ADD COLUMN IF NOT EXISTS anulado boolean,
  ADD COLUMN IF NOT EXISTS pago_id text,
  ADD COLUMN IF NOT EXISTS datos_app jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.activos_fijos
  ADD COLUMN IF NOT EXISTS marca text,
  ADD COLUMN IF NOT EXISTS modelo text,
  ADD COLUMN IF NOT EXISTS serie text,
  ADD COLUMN IF NOT EXISTS cuenta_contable text,
  ADD COLUMN IF NOT EXISTS gasto_id text,
  ADD COLUMN IF NOT EXISTS fecha_baja date,
  ADD COLUMN IF NOT EXISTS razon_baja text,
  ADD COLUMN IF NOT EXISTS datos_app jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.empleados
  ADD COLUMN IF NOT EXISTS codigo text,
  ADD COLUMN IF NOT EXISTS tipo_contrato text,
  ADD COLUMN IF NOT EXISTS regimen text,
  ADD COLUMN IF NOT EXISTS datos_app jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.vacaciones
  ADD COLUMN IF NOT EXISTS datos_app jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.planillas
  ADD COLUMN IF NOT EXISTS tipo_planilla text,
  ADD COLUMN IF NOT EXISTS lineas jsonb,
  ADD COLUMN IF NOT EXISTS totales jsonb,
  ADD COLUMN IF NOT EXISTS lineas_sync jsonb,
  ADD COLUMN IF NOT EXISTS datos_app jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.cuentas_contables
  ADD COLUMN IF NOT EXISTS grupo boolean,
  ADD COLUMN IF NOT EXISTS datos_app jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.diario_contable
  ADD COLUMN IF NOT EXISTS numero integer,
  ADD COLUMN IF NOT EXISTS anulado boolean,
  ADD COLUMN IF NOT EXISTS referencia text,
  ADD COLUMN IF NOT EXISTS partidas_sync jsonb,
  ADD COLUMN IF NOT EXISTS datos_app jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.articulos_inv
  ADD COLUMN IF NOT EXISTS datos_app jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.movimientos_inventario
  ADD COLUMN IF NOT EXISTS datos_app jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.cxc
  ADD COLUMN IF NOT EXISTS ingreso_id text,
  ADD COLUMN IF NOT EXISTS cliente_nombre text,
  ADD COLUMN IF NOT EXISTS datos_app jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.retenciones
  ADD COLUMN IF NOT EXISTS datos_app jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.activos_fijos DROP CONSTRAINT activos_fijos_categoria_check, ADD CONSTRAINT activos_fijos_categoria_check CHECK (categoria IN ('equipo','vehiculo','mobiliario','inmueble','tecnologia','herramienta','otro','maquinaria','oficina'));
ALTER TABLE public.cuentas_bancarias DROP CONSTRAINT cuentas_bancarias_tipo_check, ADD CONSTRAINT cuentas_bancarias_tipo_check CHECK (tipo IN ('monetaria','ahorro','plazo_fijo','otro','corriente'));
ALTER TABLE public.movimientos_bancarios DROP CONSTRAINT movimientos_bancarios_tipo_check, ADD CONSTRAINT movimientos_bancarios_tipo_check CHECK (tipo IN ('deposito','retiro','transferencia','cargo','abono','egreso'));
ALTER TABLE public.planillas ALTER COLUMN fecha_pago DROP NOT NULL;
CREATE OR REPLACE FUNCTION public.dt_normalizar_diario_fase2() RETURNS trigger
LANGUAGE plpgsql SECURITY INVOKER SET search_path = '' AS $$
DECLARE p jsonb; i int:=0; d numeric:=0; h numeric:=0; n int;
BEGIN
 IF NEW.partidas_sync IS NULL THEN RETURN NEW; END IF;
 IF jsonb_typeof(NEW.partidas_sync)<>'array' OR jsonb_array_length(NEW.partidas_sync)<2 THEN RAISE EXCEPTION 'Partidas incompletas: %',NEW.id; END IF;
 SELECT count(*) INTO n FROM public.diario_partidas WHERE asiento_id=NEW.id;
 IF n>0 AND n<>jsonb_array_length(NEW.partidas_sync) THEN RAISE EXCEPTION 'Conflicto de partidas de %; conciliación requerida',NEW.id; END IF;
 FOR p IN SELECT value FROM jsonb_array_elements(NEW.partidas_sync) LOOP
  i:=i+1;
  IF p->>'tipo' NOT IN ('D','C') OR coalesce((p->>'monto')::numeric,0)<=0 OR NOT EXISTS (SELECT 1 FROM public.cuentas_contables WHERE codigo=p->>'cuenta_codigo') THEN RAISE EXCEPTION 'Partida o cuenta inválida: %',NEW.id; END IF;
  IF p->>'tipo'='D' THEN d:=d+(p->>'monto')::numeric; ELSE h:=h+(p->>'monto')::numeric; END IF;
  INSERT INTO public.diario_partidas(id,asiento_id,tipo,cuenta_codigo,descripcion,monto) VALUES (NEW.id||':P'||i,NEW.id,p->>'tipo',p->>'cuenta_codigo',p->>'descripcion',(p->>'monto')::numeric)
  ON CONFLICT(id) DO UPDATE SET tipo=EXCLUDED.tipo,cuenta_codigo=EXCLUDED.cuenta_codigo,descripcion=EXCLUDED.descripcion,monto=EXCLUDED.monto WHERE public.diario_partidas.asiento_id=NEW.id;
 END LOOP;
 IF abs(d-h)>0.005 OR d<=0 OR (SELECT count(*) FROM public.diario_partidas WHERE asiento_id=NEW.id)<>i THEN RAISE EXCEPTION 'Asiento descuadrado o duplicado: %',NEW.id; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER dt_diario_fase2 AFTER INSERT OR UPDATE OF partidas_sync ON public.diario_contable FOR EACH ROW EXECUTE FUNCTION public.dt_normalizar_diario_fase2();
CREATE OR REPLACE FUNCTION public.dt_normalizar_planilla_fase2() RETURNS trigger
LANGUAGE plpgsql SECURITY INVOKER SET search_path = '' AS $$
DECLARE p jsonb; n int; i int:=0;
BEGIN
 IF NEW.lineas_sync IS NULL THEN RETURN NEW; END IF;
 IF jsonb_typeof(NEW.lineas_sync)<>'array' OR jsonb_array_length(NEW.lineas_sync)<1 THEN RAISE EXCEPTION 'Planilla sin detalle: %',NEW.id; END IF;
 SELECT count(*) INTO n FROM public.planilla_empleados WHERE planilla_id=NEW.id;
 IF n>0 AND n<>jsonb_array_length(NEW.lineas_sync) THEN RAISE EXCEPTION 'Conflicto de empleados en planilla %',NEW.id; END IF;
 FOR p IN SELECT value FROM jsonb_array_elements(NEW.lineas_sync) LOOP
  i:=i+1;
  IF NOT EXISTS (SELECT 1 FROM public.empleados WHERE id=p->>'empleado_id') THEN RAISE EXCEPTION 'Empleado inexistente en planilla %',NEW.id; END IF;
  INSERT INTO public.planilla_empleados(id,planilla_id,empleado_id,salario_base,bonificacion,otros_ingresos,salario_bruto,igss_laboral,isr,otros_descuentos,salario_neto,igss_patronal)
  VALUES(NEW.id||':'||(p->>'empleado_id'),NEW.id,p->>'empleado_id',(p->>'salario_base')::numeric,(p->>'bonificacion')::numeric,(p->>'otros_ingresos')::numeric,(p->>'salario_bruto')::numeric,(p->>'igss_laboral')::numeric,(p->>'isr')::numeric,(p->>'otros_descuentos')::numeric,(p->>'salario_neto')::numeric,(p->>'igss_patronal')::numeric)
  ON CONFLICT(id) DO UPDATE SET salario_base=EXCLUDED.salario_base,bonificacion=EXCLUDED.bonificacion,otros_ingresos=EXCLUDED.otros_ingresos,salario_bruto=EXCLUDED.salario_bruto,igss_laboral=EXCLUDED.igss_laboral,isr=EXCLUDED.isr,otros_descuentos=EXCLUDED.otros_descuentos,salario_neto=EXCLUDED.salario_neto,igss_patronal=EXCLUDED.igss_patronal WHERE public.planilla_empleados.planilla_id=NEW.id AND public.planilla_empleados.empleado_id=EXCLUDED.empleado_id;
 END LOOP;
 IF (SELECT count(*) FROM public.planilla_empleados WHERE planilla_id=NEW.id)<>i THEN RAISE EXCEPTION 'Detalle duplicado o incompatible en planilla %',NEW.id; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER dt_planilla_fase2 AFTER INSERT OR UPDATE OF lineas_sync ON public.planillas FOR EACH ROW EXECUTE FUNCTION public.dt_normalizar_planilla_fase2();
COMMIT;
NOTIFY pgrst, 'reload schema';
