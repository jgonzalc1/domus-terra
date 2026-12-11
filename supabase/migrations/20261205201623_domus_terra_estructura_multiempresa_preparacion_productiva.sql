-- Exportada desde producción (supabase_migrations.schema_migrations) sin cambios.
-- Versión 20261205201623 · domus_terra_estructura_multiempresa_preparacion_productiva
set lock_timeout='3s';
-- Entorno de pruebas exclusivo. Solo definiciones, no filas de producción.
CREATE SCHEMA erp_template;
REVOKE ALL ON SCHEMA erp_template FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."activos_fijos" (id text DEFAULT ('ACT-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, codigo text, nombre text NOT NULL, categoria text, descripcion text, fecha_adquisicion date, costo numeric(14,2) DEFAULT 0, vida_util_anios integer, metodo_depreciacion text DEFAULT 'lineal'::text, valor_residual numeric(14,2) DEFAULT 0, depreciacion_acumulada numeric(14,2) DEFAULT 0, valor_en_libros numeric(14,2) GENERATED ALWAYS AS ((costo - depreciacion_acumulada)) STORED, estado text DEFAULT 'activo'::text, ubicacion text, proveedor_id text, notas text, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), marca text, modelo text, serie text, cuenta_contable text, gasto_id text, fecha_baja date, razon_baja text, datos_app jsonb DEFAULT '{}'::jsonb, CONSTRAINT "activos_fijos_categoria_check" CHECK ((categoria = ANY (ARRAY['equipo'::text, 'vehiculo'::text, 'mobiliario'::text, 'inmueble'::text, 'tecnologia'::text, 'herramienta'::text, 'otro'::text, 'maquinaria'::text, 'oficina'::text]))), CONSTRAINT "activos_fijos_estado_check" CHECK ((estado = ANY (ARRAY['activo'::text, 'en_mantenimiento'::text, 'dado_de_baja'::text]))), CONSTRAINT "activos_fijos_metodo_depreciacion_check" CHECK ((metodo_depreciacion = ANY (ARRAY['lineal'::text, 'acelerado'::text]))), CONSTRAINT "activos_fijos_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."activos_fijos" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."activos_fijos" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."activos_fijos" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."articulos_inv" (id text NOT NULL, codigo text, nombre text NOT NULL, categoria text DEFAULT 'Otros'::text, unidad text DEFAULT 'UND'::text, stock_min numeric DEFAULT 0, ubicacion text, notas text, permitir_neg boolean DEFAULT false, creado_en timestamp with time zone DEFAULT now(), actualizado_en timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb, CONSTRAINT "articulos_inv_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."articulos_inv" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."articulos_inv" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."articulos_inv" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."bitacora_obra" (id text NOT NULL, proyecto_id text NOT NULL, fecha date NOT NULL, tipo text, clima text, residente text, descripcion text NOT NULL, incidencias text, link_fotos text, personal text, avance numeric, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb NOT NULL, CONSTRAINT "bitacora_obra_avance_check" CHECK (((avance >= (0)::numeric) AND (avance <= (100)::numeric))), CONSTRAINT "bitacora_obra_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."bitacora_obra" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."bitacora_obra" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."bitacora_obra" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."centros_costo" (id text NOT NULL, codigo text NOT NULL, nombre text NOT NULL, descripcion text, activo boolean DEFAULT true NOT NULL, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb NOT NULL, CONSTRAINT "centros_costo_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."centros_costo" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."centros_costo" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."centros_costo" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."cierres_contables" (id text NOT NULL, periodos jsonb NOT NULL, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb NOT NULL, CONSTRAINT "cierres_contables_id_check" CHECK ((id = 'principal'::text)), CONSTRAINT "cierres_contables_periodos_check" CHECK ((jsonb_typeof(periodos) = 'object'::text)), CONSTRAINT "cierres_contables_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."cierres_contables" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."cierres_contables" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."cierres_contables" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."clientes" (id text DEFAULT ('CLI-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, nombre text NOT NULL, nit text, tipo text DEFAULT 'empresa'::text, email text, telefono text, direccion text, departamento text, municipio text, contacto text, cargo_contacto text, notas text, activo boolean DEFAULT true, sharepoint_folder_id text, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), email_alt text, presupuesto numeric(12,2), estado text DEFAULT 'activo'::text, sp_folder_url text, empresa text, CONSTRAINT "clientes_pkey" PRIMARY KEY (id), CONSTRAINT "clientes_tipo_check" CHECK ((tipo = ANY (ARRAY['empresa'::text, 'persona'::text, 'gobierno'::text, 'otro'::text]))));
ALTER TABLE erp_template."clientes" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."clientes" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."clientes" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."contactos" (id text DEFAULT ('CONT-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, nombre text NOT NULL, empresa text, cargo text, email text, telefono text, tipo text, cliente_id text, proveedor_id text, notas text, activo boolean DEFAULT true, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), CONSTRAINT "contactos_pkey" PRIMARY KEY (id), CONSTRAINT "contactos_tipo_check" CHECK ((tipo = ANY (ARRAY['cliente'::text, 'proveedor'::text, 'colaborador'::text, 'referido'::text, 'otro'::text]))));
ALTER TABLE erp_template."contactos" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."contactos" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."contactos" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."cotizaciones" (id text NOT NULL, numero text, fecha text, fecha_display text, cliente_id text, cliente_nombre text, proyecto text, email text, tel text, notas text, items jsonb DEFAULT '[]'::jsonb, total_sub numeric(12,2) DEFAULT 0, total_iva numeric(12,2) DEFAULT 0, total_total numeric(12,2) DEFAULT 0, aprobada boolean DEFAULT false, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), versiones jsonb, proyecto_ref text, datos_app jsonb DEFAULT '{}'::jsonb, CONSTRAINT "cotizaciones_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."cotizaciones" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."cotizaciones" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."cotizaciones" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."crm_leads" (id text NOT NULL, nombre text NOT NULL, empresa text, telefono text, email text, proyecto text, presupuesto numeric, fuente text, etapa text, fecha_seguimiento date, probabilidad integer, notas text, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb NOT NULL, CONSTRAINT "crm_leads_pkey" PRIMARY KEY (id), CONSTRAINT "crm_leads_probabilidad_check" CHECK (((probabilidad >= 0) AND (probabilidad <= 100))));
ALTER TABLE erp_template."crm_leads" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."crm_leads" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."crm_leads" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."cuentas_bancarias" (id text DEFAULT ('BAN-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, nombre text NOT NULL, banco text NOT NULL, numero_cuenta text, tipo text, moneda text DEFAULT 'GTQ'::text, saldo_inicial numeric(14,2) DEFAULT 0, saldo_actual numeric(14,2) DEFAULT 0, activa boolean DEFAULT true, notas text, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), saldo_banco numeric, alerta_saldo numeric, cuenta_contable text, meses_cerrados jsonb, datos_app jsonb DEFAULT '{}'::jsonb, CONSTRAINT "cuentas_bancarias_pkey" PRIMARY KEY (id), CONSTRAINT "cuentas_bancarias_tipo_check" CHECK ((tipo = ANY (ARRAY['monetaria'::text, 'ahorro'::text, 'plazo_fijo'::text, 'otro'::text, 'corriente'::text]))));
ALTER TABLE erp_template."cuentas_bancarias" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."cuentas_bancarias" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."cuentas_bancarias" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."cuentas_contables" (id text DEFAULT ('CC-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, codigo text NOT NULL, nombre text NOT NULL, tipo text NOT NULL, naturaleza text NOT NULL, descripcion text, activa boolean DEFAULT true, created_at timestamp with time zone DEFAULT now(), grupo boolean, datos_app jsonb DEFAULT '{}'::jsonb, CONSTRAINT "cuentas_contables_codigo_key" UNIQUE (codigo), CONSTRAINT "cuentas_contables_naturaleza_check" CHECK ((naturaleza = ANY (ARRAY['deudora'::text, 'acreedora'::text]))), CONSTRAINT "cuentas_contables_pkey" PRIMARY KEY (id), CONSTRAINT "cuentas_contables_tipo_check" CHECK ((tipo = ANY (ARRAY['1'::text, '2'::text, '3'::text, '4'::text, '5'::text, '6'::text]))));
ALTER TABLE erp_template."cuentas_contables" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."cuentas_contables" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."cuentas_contables" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."cxc" (id text DEFAULT ('CXC-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, numero text, fecha_emision date DEFAULT CURRENT_DATE NOT NULL, fecha_vencimiento date, cliente_id text, proyecto_id text, concepto text NOT NULL, monto_original numeric(14,2) DEFAULT 0, monto_pagado numeric(14,2) DEFAULT 0, saldo numeric(14,2) GENERATED ALWAYS AS ((monto_original - monto_pagado)) STORED, estado text DEFAULT 'pendiente'::text, notas text, asiento_id text, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), ingreso_id text, cliente_nombre text, datos_app jsonb DEFAULT '{}'::jsonb, CONSTRAINT "cxc_estado_check" CHECK ((estado = ANY (ARRAY['pendiente'::text, 'parcial'::text, 'pagado'::text, 'vencido'::text, 'anulado'::text]))), CONSTRAINT "cxc_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."cxc" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."cxc" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."cxc" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."cxp" (id text DEFAULT ('CXP-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, numero text, fecha_emision date DEFAULT CURRENT_DATE NOT NULL, fecha_vencimiento date, proveedor_id text, proyecto_id text, concepto text NOT NULL, monto_original numeric(14,2) DEFAULT 0, monto_pagado numeric(14,2) DEFAULT 0, saldo numeric(14,2) GENERATED ALWAYS AS ((monto_original - monto_pagado)) STORED, estado text DEFAULT 'pendiente'::text, notas text, asiento_id text, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb NOT NULL, CONSTRAINT "cxp_estado_check" CHECK ((estado = ANY (ARRAY['pendiente'::text, 'parcial'::text, 'pagado'::text, 'vencido'::text, 'anulado'::text]))), CONSTRAINT "cxp_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."cxp" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."cxp" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."cxp" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."dashboard_contable_preferencias" (user_id uuid NOT NULL, layout jsonb NOT NULL, updated_at timestamp with time zone DEFAULT now() NOT NULL, CONSTRAINT "dashboard_contable_preferencias_layout_check" CHECK (((jsonb_typeof(layout) = 'array'::text) AND (jsonb_array_length(layout) <= 12) AND (octet_length((layout)::text) <= 4096))), CONSTRAINT "dashboard_contable_preferencias_pkey" PRIMARY KEY (user_id));
ALTER TABLE erp_template."dashboard_contable_preferencias" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."dashboard_contable_preferencias" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."dashboard_contable_preferencias" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."dashboard_preferencias" (user_id uuid NOT NULL, layout jsonb NOT NULL, updated_at timestamp with time zone DEFAULT now() NOT NULL, CONSTRAINT "dashboard_preferencias_layout_check" CHECK (((jsonb_typeof(layout) = 'array'::text) AND (jsonb_array_length(layout) <= 10) AND (octet_length((layout)::text) <= 4096))), CONSTRAINT "dashboard_preferencias_pkey" PRIMARY KEY (user_id));
ALTER TABLE erp_template."dashboard_preferencias" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."dashboard_preferencias" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."dashboard_preferencias" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."diario_contable" (id text DEFAULT ('ASI-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, fecha date DEFAULT CURRENT_DATE NOT NULL, descripcion text NOT NULL, origen text, cerrado boolean DEFAULT false, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), numero integer, anulado boolean, referencia text, partidas_sync jsonb, datos_app jsonb DEFAULT '{}'::jsonb, CONSTRAINT "diario_contable_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."diario_contable" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."diario_contable" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."diario_contable" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."diario_partidas" (id text DEFAULT ((('PAR-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) || '-'::text) || (floor((random() * (9999)::double precision)))::text) NOT NULL, asiento_id text NOT NULL, tipo text NOT NULL, cuenta_codigo text NOT NULL, descripcion text, monto numeric(14,2) NOT NULL, CONSTRAINT "diario_partidas_monto_check" CHECK ((monto > (0)::numeric)), CONSTRAINT "diario_partidas_pkey" PRIMARY KEY (id), CONSTRAINT "diario_partidas_tipo_check" CHECK ((tipo = ANY (ARRAY['D'::text, 'C'::text]))));
ALTER TABLE erp_template."diario_partidas" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."diario_partidas" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."diario_partidas" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."empleados" (id text DEFAULT ('EMP-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, nombre text NOT NULL, dpi text, nit text, cargo text, departamento text, salario_base numeric(14,2) DEFAULT 0, bonificacion numeric(14,2) DEFAULT 250, igss_afiliado boolean DEFAULT true, fecha_ingreso date, fecha_baja date, estado text DEFAULT 'activo'::text, email text, telefono text, banco text, numero_cuenta_banco text, notas text, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), codigo text, tipo_contrato text, regimen text, datos_app jsonb DEFAULT '{}'::jsonb, CONSTRAINT "empleados_departamento_check" CHECK ((departamento = ANY (ARRAY['ADM'::text, 'OBR'::text, 'DIS'::text, 'VTA'::text, 'otro'::text]))), CONSTRAINT "empleados_estado_check" CHECK ((estado = ANY (ARRAY['activo'::text, 'inactivo'::text, 'baja'::text]))), CONSTRAINT "empleados_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."empleados" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."empleados" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."empleados" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."fianzas" (id text NOT NULL, proyecto_id text NOT NULL, tipo text, descripcion text, fecha_inicio date, fecha_vence date NOT NULL, monto numeric, estado text, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb NOT NULL, CONSTRAINT "fianzas_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."fianzas" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."fianzas" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."fianzas" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."gastos" (id text DEFAULT ('GAS-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, numero_documento text, fecha date DEFAULT CURRENT_DATE NOT NULL, proveedor_id text, proyecto_id text, concepto text NOT NULL, categoria text, departamento text, monto numeric(14,2) DEFAULT 0, iva_incluido boolean DEFAULT false, iva_monto numeric(14,2) DEFAULT 0, metodo_pago text, banco_id text, estado text DEFAULT 'pagado'::text, notas text, asiento_id text, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), tipo_documento text, subtotal numeric, iva_pct numeric, cuenta_gasto text, cuenta_pago text, centro_costo text, oc_id text, renglon_id text, referencia text, fecha_pago date, datos_app jsonb DEFAULT '{}'::jsonb, CONSTRAINT "gastos_estado_check" CHECK ((estado = ANY (ARRAY['pendiente'::text, 'pagado'::text, 'anulado'::text]))), CONSTRAINT "gastos_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."gastos" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."gastos" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."gastos" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."horas_maquina" (id text NOT NULL, proyecto_id text NOT NULL, oc_id text, oc_numero text, activo_id text, fecha date NOT NULL, tipo_equipo text NOT NULL, turno text, equipo text, propiedad text, horas_trabajadas numeric NOT NULL, horas_espera numeric, costo_hora numeric NOT NULL, total numeric NOT NULL, operador text, observaciones text, facturado boolean, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb NOT NULL, CONSTRAINT "horas_maquina_check" CHECK ((abs((total - (horas_trabajadas * costo_hora))) < 0.01)), CONSTRAINT "horas_maquina_costo_hora_check" CHECK ((costo_hora > (0)::numeric)), CONSTRAINT "horas_maquina_horas_espera_check" CHECK ((horas_espera >= (0)::numeric)), CONSTRAINT "horas_maquina_horas_trabajadas_check" CHECK ((horas_trabajadas > (0)::numeric)), CONSTRAINT "horas_maquina_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."horas_maquina" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."horas_maquina" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."horas_maquina" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."ingresos" (id text DEFAULT ('ING-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, numero_factura text, fecha date DEFAULT CURRENT_DATE NOT NULL, cliente_id text, proyecto_id text, concepto text NOT NULL, categoria text, base numeric(14,2) DEFAULT 0, iva_pct numeric(5,2) DEFAULT 12, iva_monto numeric(14,2) DEFAULT 0, total numeric(14,2) DEFAULT 0, retencion_iva numeric(14,2) DEFAULT 0, retencion_isr numeric(14,2) DEFAULT 0, metodo_pago text, banco_id text, estado text DEFAULT 'cobrado'::text, notas text, asiento_id text, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), tipo_documento text, fecha_vencimiento date, cliente_nombre text, aplica_iva boolean, cuenta_ingreso text, cuenta_cobro text, lineas jsonb, factura_ref text, boleta_deposito text, activo_venta_id text, datos_app jsonb DEFAULT '{}'::jsonb, CONSTRAINT "ingresos_estado_check" CHECK ((estado = ANY (ARRAY['pendiente'::text, 'cobrado'::text, 'anulado'::text, 'vencido'::text]))), CONSTRAINT "ingresos_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."ingresos" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."ingresos" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."ingresos" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."licencias_proyecto" (id text NOT NULL, proyecto_id text NOT NULL, tipo text NOT NULL, numero text, descripcion text, entidad text, responsable text, fecha_emision date, fecha_vence date, costo numeric, estado text, link_doc text, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb NOT NULL, CONSTRAINT "licencias_proyecto_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."licencias_proyecto" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."licencias_proyecto" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."licencias_proyecto" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."mantenimientos" (id text NOT NULL, activo_id text NOT NULL, fecha date NOT NULL, tipo text, descripcion text NOT NULL, proveedor text, costo numeric DEFAULT 0 NOT NULL, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb NOT NULL, CONSTRAINT "mantenimientos_costo_check" CHECK ((costo >= (0)::numeric)), CONSTRAINT "mantenimientos_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."mantenimientos" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."mantenimientos" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."mantenimientos" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."materiales" (id text DEFAULT ('MAT-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, codigo text, nombre text NOT NULL, descripcion text, categoria text, unidad text, precio_unitario numeric(14,2) DEFAULT 0, proveedor_id text, stock_actual numeric(12,4) DEFAULT 0, stock_minimo numeric(12,4) DEFAULT 0, ubicacion text, activo boolean DEFAULT true, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), CONSTRAINT "materiales_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."materiales" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."materiales" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."materiales" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."movimientos_bancarios" (id text DEFAULT ('MOV-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, cuenta_id text NOT NULL, fecha date DEFAULT CURRENT_DATE NOT NULL, tipo text NOT NULL, concepto text NOT NULL, monto numeric(14,2) NOT NULL, saldo_despues numeric(14,2), referencia text, origen text, conciliado boolean DEFAULT false, asiento_id text, notas text, created_at timestamp with time zone DEFAULT now(), banco_destino_id text, transferencia_id text, cuenta_contable text, anulado boolean, pago_id text, datos_app jsonb DEFAULT '{}'::jsonb, CONSTRAINT "movimientos_bancarios_pkey" PRIMARY KEY (id), CONSTRAINT "movimientos_bancarios_tipo_check" CHECK ((tipo = ANY (ARRAY['deposito'::text, 'retiro'::text, 'transferencia'::text, 'cargo'::text, 'abono'::text, 'egreso'::text]))));
ALTER TABLE erp_template."movimientos_bancarios" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."movimientos_bancarios" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."movimientos_bancarios" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."movimientos_inventario" (id text NOT NULL, articulo_id text, articulo_nombre text, unidad text, tipo text NOT NULL, fecha date NOT NULL, cantidad numeric NOT NULL, costo_unit numeric DEFAULT 0, oc_id text, oc_numero text, proyecto_id text, proyecto_nombre text, referencia text, destino text, notas text, anulado boolean DEFAULT false, anulado_en timestamp with time zone, motivo_anulacion text, es_reverso boolean DEFAULT false, ref_mov_id text, creado_en timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb, CONSTRAINT "movimientos_inventario_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."movimientos_inventario" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."movimientos_inventario" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."movimientos_inventario" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."ordenes_cambio" (id text NOT NULL, proyecto_id text NOT NULL, numero text, fecha date, descripcion text NOT NULL, monto numeric, dias integer, solicitante text, estado text, notas text, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb NOT NULL, CONSTRAINT "ordenes_cambio_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."ordenes_cambio" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."ordenes_cambio" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."ordenes_cambio" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."ordenes_compra" (id text NOT NULL, numero text NOT NULL, fecha date NOT NULL, fecha_entrega date, proveedor_id text NOT NULL, proveedor text, proyecto_id text, proyecto text, lineas jsonb NOT NULL, total numeric NOT NULL, notas text, ref_doc_proveedor text, maquinaria jsonb, traslado jsonb, estado text NOT NULL, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb NOT NULL, CONSTRAINT "ordenes_compra_lineas_check" CHECK (((jsonb_typeof(lineas) = 'array'::text) AND (jsonb_array_length(lineas) > 0))), CONSTRAINT "ordenes_compra_pkey" PRIMARY KEY (id), CONSTRAINT "ordenes_compra_total_check" CHECK ((total >= (0)::numeric)));
ALTER TABLE erp_template."ordenes_compra" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."ordenes_compra" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."ordenes_compra" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."pagos_cxp" (id text NOT NULL, gasto_ref text NOT NULL, banco_id text NOT NULL, monto numeric NOT NULL, ret_iva numeric DEFAULT 0 NOT NULL, ret_isr numeric DEFAULT 0 NOT NULL, total_ret numeric DEFAULT 0 NOT NULL, fecha date NOT NULL, referencia text, estado text NOT NULL, fecha_anulacion timestamp with time zone, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb NOT NULL, CONSTRAINT "pagos_cxp_check" CHECK (((abs(((total_ret - ret_iva) - ret_isr)) < 0.005) AND (total_ret < monto))), CONSTRAINT "pagos_cxp_estado_check" CHECK ((estado = ANY (ARRAY['aplicado'::text, 'anulado'::text]))), CONSTRAINT "pagos_cxp_monto_check" CHECK ((monto > (0)::numeric)), CONSTRAINT "pagos_cxp_pkey" PRIMARY KEY (id), CONSTRAINT "pagos_cxp_ret_isr_check" CHECK ((ret_isr >= (0)::numeric)), CONSTRAINT "pagos_cxp_ret_iva_check" CHECK ((ret_iva >= (0)::numeric)), CONSTRAINT "pagos_cxp_total_ret_check" CHECK ((total_ret >= (0)::numeric)));
ALTER TABLE erp_template."pagos_cxp" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."pagos_cxp" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."pagos_cxp" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."pendientes_entrega" (id text NOT NULL, proyecto_id text NOT NULL, descripcion text NOT NULL, completado boolean DEFAULT false NOT NULL, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb NOT NULL, CONSTRAINT "pendientes_entrega_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."pendientes_entrega" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."pendientes_entrega" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."pendientes_entrega" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."planilla_empleados" (id text DEFAULT ((('PE-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) || '-'::text) || (floor((random() * (9999)::double precision)))::text) NOT NULL, planilla_id text NOT NULL, empleado_id text NOT NULL, salario_base numeric(14,2) DEFAULT 0, bonificacion numeric(14,2) DEFAULT 0, otros_ingresos numeric(14,2) DEFAULT 0, salario_bruto numeric(14,2) DEFAULT 0, igss_laboral numeric(14,2) DEFAULT 0, isr numeric(14,2) DEFAULT 0, otros_descuentos numeric(14,2) DEFAULT 0, salario_neto numeric(14,2) DEFAULT 0, igss_patronal numeric(14,2) DEFAULT 0, irtra numeric DEFAULT 0 NOT NULL, intecap numeric DEFAULT 0 NOT NULL, CONSTRAINT "planilla_empleados_intecap_check" CHECK ((intecap >= (0)::numeric)), CONSTRAINT "planilla_empleados_irtra_check" CHECK ((irtra >= (0)::numeric)), CONSTRAINT "planilla_empleados_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."planilla_empleados" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."planilla_empleados" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."planilla_empleados" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."planillas" (id text DEFAULT ('PLAN-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, periodo text NOT NULL, fecha_pago date, estado text DEFAULT 'borrador'::text, total_bruto numeric(14,2) DEFAULT 0, total_igss_laboral numeric(14,2) DEFAULT 0, total_isr numeric(14,2) DEFAULT 0, total_descuentos numeric(14,2) DEFAULT 0, total_neto numeric(14,2) DEFAULT 0, total_igss_patronal numeric(14,2) DEFAULT 0, asiento_id text, notas text, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), tipo_planilla text, lineas jsonb, totales jsonb, lineas_sync jsonb, datos_app jsonb DEFAULT '{}'::jsonb, total_irtra numeric DEFAULT 0 NOT NULL, total_intecap numeric DEFAULT 0 NOT NULL, CONSTRAINT "planillas_estado_check" CHECK ((estado = ANY (ARRAY['borrador'::text, 'procesada'::text, 'pagada'::text, 'anulada'::text]))), CONSTRAINT "planillas_pkey" PRIMARY KEY (id), CONSTRAINT "planillas_total_intecap_check" CHECK ((total_intecap >= (0)::numeric)), CONSTRAINT "planillas_total_irtra_check" CHECK ((total_irtra >= (0)::numeric)));
ALTER TABLE erp_template."planillas" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."planillas" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."planillas" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."presupuesto_contable" (id text NOT NULL, presupuesto jsonb NOT NULL, bloqueado boolean NOT NULL, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb NOT NULL, CONSTRAINT "presupuesto_contable_id_check" CHECK ((id = 'principal'::text)), CONSTRAINT "presupuesto_contable_pkey" PRIMARY KEY (id), CONSTRAINT "presupuesto_contable_presupuesto_check" CHECK ((jsonb_typeof(presupuesto) = 'object'::text)));
ALTER TABLE erp_template."presupuesto_contable" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."presupuesto_contable" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."presupuesto_contable" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."presupuesto_items" (id text DEFAULT ((('PI-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) || '-'::text) || (floor((random() * (9999)::double precision)))::text) NOT NULL, presupuesto_id text NOT NULL, orden integer DEFAULT 0, descripcion text NOT NULL, unidad text, cantidad numeric(12,4) DEFAULT 1, precio_unitario numeric(14,2) DEFAULT 0, descuento_pct numeric(5,2) DEFAULT 0, subtotal numeric(14,2) DEFAULT 0, datos_app jsonb DEFAULT '{}'::jsonb NOT NULL, CONSTRAINT "presupuesto_items_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."presupuesto_items" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."presupuesto_items" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."presupuesto_items" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."presupuestos" (id text DEFAULT ('PRES-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, numero text NOT NULL, cliente_id text, proyecto_id text, fecha date DEFAULT CURRENT_DATE NOT NULL, fecha_validez date, estado text DEFAULT 'borrador'::text, subtotal numeric(14,2) DEFAULT 0, descuento_pct numeric(5,2) DEFAULT 0, descuento_monto numeric(14,2) DEFAULT 0, iva_pct numeric(5,2) DEFAULT 12, iva_monto numeric(14,2) DEFAULT 0, total numeric(14,2) DEFAULT 0, notas text, condiciones text, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb NOT NULL, CONSTRAINT "presupuestos_estado_check" CHECK ((estado = ANY (ARRAY['borrador'::text, 'enviado'::text, 'aprobado'::text, 'rechazado'::text, 'vencido'::text]))), CONSTRAINT "presupuestos_pkey" PRIMARY KEY (id));
ALTER TABLE erp_template."presupuestos" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."presupuestos" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."presupuestos" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."proveedores" (id text DEFAULT ('PROV-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, nombre text NOT NULL, nit text, tipo text DEFAULT 'empresa'::text, email text, telefono text, direccion text, departamento text, municipio text, contacto text, categoria text, condiciones_pago text, notas text, activo boolean DEFAULT true, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), regimen text, web text, datos_app jsonb DEFAULT '{}'::jsonb, CONSTRAINT "proveedores_pkey" PRIMARY KEY (id), CONSTRAINT "proveedores_tipo_check" CHECK ((tipo = ANY (ARRAY['empresa'::text, 'persona'::text, 'otro'::text]))));
ALTER TABLE erp_template."proveedores" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."proveedores" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."proveedores" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."proyectos" (id text DEFAULT ('PROJ-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, nombre text NOT NULL, cliente_id text, tipo text, estado text DEFAULT 'activo'::text, fecha_inicio date, fecha_fin_estimada date, fecha_fin_real date, presupuesto numeric(14,2) DEFAULT 0, monto_contratado numeric(14,2) DEFAULT 0, ubicacion text, descripcion text, notas text, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), codigo text, cliente_nombre text, responsable text, contrato text, cotizacion_id text, cotizacion_numero text, sharepoint_folder_id text, capitulos jsonb, actividades jsonb, items jsonb, datos_app jsonb DEFAULT '{}'::jsonb, CONSTRAINT "proyectos_estado_check" CHECK ((estado = ANY (ARRAY['activo'::text, 'pausado'::text, 'completado'::text, 'cancelado'::text, 'planificacion'::text]))), CONSTRAINT "proyectos_pkey" PRIMARY KEY (id), CONSTRAINT "proyectos_tipo_check" CHECK ((tipo = ANY (ARRAY['diseno'::text, 'arquitectura'::text, 'construccion'::text, 'mixto'::text, 'otro'::text]))));
ALTER TABLE erp_template."proyectos" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."proyectos" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."proyectos" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."retenciones" (id text DEFAULT ('RET-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, numero text NOT NULL, fecha date DEFAULT CURRENT_DATE NOT NULL, tipo text NOT NULL, tasa_isr numeric(5,2), cliente_id text, cliente_nombre text, cliente_manual text, nit_agente text, factura_ref text, monto_factura numeric(14,2) DEFAULT 0, monto_retenido numeric(14,2) DEFAULT 0, desglose jsonb, estado text DEFAULT 'recibida'::text, obs text, asiento_id text, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb, CONSTRAINT "retenciones_estado_check" CHECK ((estado = ANY (ARRAY['pendiente'::text, 'recibida'::text, 'aplicada'::text]))), CONSTRAINT "retenciones_pkey" PRIMARY KEY (id), CONSTRAINT "retenciones_tipo_check" CHECK ((tipo = ANY (ARRAY['iva'::text, 'isr'::text]))));
ALTER TABLE erp_template."retenciones" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."retenciones" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."retenciones" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."seguimiento" (id text DEFAULT ('SEG-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, proyecto_id text, titulo text NOT NULL, descripcion text, tipo text, estado text DEFAULT 'pendiente'::text, prioridad text DEFAULT 'media'::text, fecha_inicio date, fecha_vencimiento date, fecha_completado date, responsable text, avance_pct integer DEFAULT 0, notas text, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb NOT NULL, CONSTRAINT "seguimiento_avance_pct_check" CHECK (((avance_pct >= 0) AND (avance_pct <= 100))), CONSTRAINT "seguimiento_estado_check" CHECK ((estado = ANY (ARRAY['pendiente'::text, 'en_progreso'::text, 'completado'::text, 'cancelado'::text]))), CONSTRAINT "seguimiento_pkey" PRIMARY KEY (id), CONSTRAINT "seguimiento_prioridad_check" CHECK ((prioridad = ANY (ARRAY['baja'::text, 'media'::text, 'alta'::text, 'critica'::text]))), CONSTRAINT "seguimiento_tipo_check" CHECK ((tipo = ANY (ARRAY['tarea'::text, 'hito'::text, 'reunion'::text, 'entrega'::text, 'otro'::text]))));
ALTER TABLE erp_template."seguimiento" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."seguimiento" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."seguimiento" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."traslados" (id text NOT NULL, proyecto_id text NOT NULL, oc_id text, oc_numero text, activo_id text, fecha date NOT NULL, material text NOT NULL, proveedor text, viajes integer NOT NULL, capacidad numeric, volumen_total numeric, costo_viaje numeric NOT NULL, total numeric NOT NULL, placa text, piloto text, destino text, propiedad text, observaciones text, facturado boolean, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb NOT NULL, CONSTRAINT "traslados_capacidad_check" CHECK ((capacidad >= (0)::numeric)), CONSTRAINT "traslados_check" CHECK ((abs((total - ((viajes)::numeric * costo_viaje))) < 0.01)), CONSTRAINT "traslados_costo_viaje_check" CHECK ((costo_viaje > (0)::numeric)), CONSTRAINT "traslados_pkey" PRIMARY KEY (id), CONSTRAINT "traslados_viajes_check" CHECK ((viajes > 0)));
ALTER TABLE erp_template."traslados" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."traslados" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."traslados" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_template."vacaciones" (id text DEFAULT ('VAC-'::text || ((EXTRACT(epoch FROM now()))::bigint)::text) NOT NULL, empleado_id text NOT NULL, fecha_inicio date NOT NULL, fecha_fin date NOT NULL, dias_habiles integer, tipo text DEFAULT 'vacacion'::text, estado text DEFAULT 'aprobado'::text, notas text, created_at timestamp with time zone DEFAULT now(), datos_app jsonb DEFAULT '{}'::jsonb, CONSTRAINT "vacaciones_estado_check" CHECK ((estado = ANY (ARRAY['solicitado'::text, 'aprobado'::text, 'rechazado'::text]))), CONSTRAINT "vacaciones_pkey" PRIMARY KEY (id), CONSTRAINT "vacaciones_tipo_check" CHECK ((tipo = ANY (ARRAY['vacacion'::text, 'permiso'::text, 'incapacidad'::text, 'otro'::text]))));
ALTER TABLE erp_template."vacaciones" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_template."vacaciones" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_template."vacaciones" FROM PUBLIC,anon,authenticated;
-- Prototipo estructural: NO habilitar API ni copiar datos hasta aprobar pruebas funcionales.
CREATE SCHEMA erp_multi;
REVOKE ALL ON SCHEMA erp_multi FROM PUBLIC,anon,authenticated;
CREATE FUNCTION erp_multi.es_admin_empresa(p_empresa uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT auth.uid() IS NOT NULL AND coalesce(auth.jwt()->>'aal','')='aal2' AND EXISTS(SELECT 1 FROM erp_saas.membresias m JOIN erp_saas.empresas e ON e.id=m.empresa_id JOIN erp_saas.roles_catalogo r ON r.clave=m.rol WHERE m.empresa_id=p_empresa AND m.usuario_id=auth.uid() AND m.activa AND e.activa AND r.clave='admin' AND r.habilitado);
$$;
REVOKE ALL ON FUNCTION erp_multi.es_admin_empresa(uuid) FROM PUBLIC,anon,authenticated;
CREATE FUNCTION erp_multi.proteger_empresa() RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$ BEGIN IF NEW.empresa_id IS DISTINCT FROM OLD.empresa_id THEN RAISE EXCEPTION 'No se permite mover un registro entre empresas' USING ERRCODE='42501'; END IF; RETURN NEW; END $$;
REVOKE ALL ON FUNCTION erp_multi.proteger_empresa() FROM PUBLIC,anon,authenticated;


CREATE TABLE erp_multi.activos_fijos (LIKE erp_template.activos_fijos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.activos_fijos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.activos_fijos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.activos_fijos FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.activos_fijos FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.articulos_inv (LIKE erp_template.articulos_inv INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.articulos_inv ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.articulos_inv FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.articulos_inv FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.articulos_inv FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.bitacora_obra (LIKE erp_template.bitacora_obra INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.bitacora_obra ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.bitacora_obra FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.bitacora_obra FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.bitacora_obra FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.centros_costo (LIKE erp_template.centros_costo INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.centros_costo ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.centros_costo FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.centros_costo FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.centros_costo FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.cierres_contables (LIKE erp_template.cierres_contables INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.cierres_contables ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.cierres_contables FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.cierres_contables FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.cierres_contables FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.clientes (LIKE erp_template.clientes INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.clientes ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.clientes FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.clientes FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.clientes FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.contactos (LIKE erp_template.contactos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.contactos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.contactos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.contactos FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.contactos FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.cotizaciones (LIKE erp_template.cotizaciones INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.cotizaciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.cotizaciones FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.cotizaciones FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.cotizaciones FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.crm_leads (LIKE erp_template.crm_leads INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.crm_leads ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.crm_leads FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.crm_leads FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.crm_leads FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.cuentas_bancarias (LIKE erp_template.cuentas_bancarias INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.cuentas_bancarias ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.cuentas_bancarias FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.cuentas_bancarias FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.cuentas_bancarias FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.cuentas_contables (LIKE erp_template.cuentas_contables INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.cuentas_contables ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.cuentas_contables FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.cuentas_contables FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.cuentas_contables FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.cxc (LIKE erp_template.cxc INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.cxc ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.cxc FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.cxc FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.cxc FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.cxp (LIKE erp_template.cxp INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.cxp ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.cxp FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.cxp FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.cxp FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.diario_contable (LIKE erp_template.diario_contable INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.diario_contable ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.diario_contable FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.diario_contable FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.diario_contable FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.diario_partidas (LIKE erp_template.diario_partidas INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.diario_partidas ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.diario_partidas FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.diario_partidas FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.diario_partidas FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.empleados (LIKE erp_template.empleados INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.empleados ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.empleados FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.empleados FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.empleados FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.fianzas (LIKE erp_template.fianzas INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.fianzas ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.fianzas FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.fianzas FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.fianzas FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.gastos (LIKE erp_template.gastos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.gastos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.gastos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.gastos FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.gastos FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.horas_maquina (LIKE erp_template.horas_maquina INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.horas_maquina ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.horas_maquina FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.horas_maquina FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.horas_maquina FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.ingresos (LIKE erp_template.ingresos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.ingresos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.ingresos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.ingresos FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.ingresos FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.licencias_proyecto (LIKE erp_template.licencias_proyecto INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.licencias_proyecto ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.licencias_proyecto FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.licencias_proyecto FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.licencias_proyecto FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.mantenimientos (LIKE erp_template.mantenimientos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.mantenimientos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.mantenimientos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.mantenimientos FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.mantenimientos FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.materiales (LIKE erp_template.materiales INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.materiales ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.materiales FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.materiales FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.materiales FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.movimientos_bancarios (LIKE erp_template.movimientos_bancarios INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.movimientos_bancarios ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.movimientos_bancarios FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.movimientos_bancarios FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.movimientos_bancarios FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.movimientos_inventario (LIKE erp_template.movimientos_inventario INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.movimientos_inventario ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.movimientos_inventario FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.movimientos_inventario FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.movimientos_inventario FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.ordenes_cambio (LIKE erp_template.ordenes_cambio INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.ordenes_cambio ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.ordenes_cambio FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.ordenes_cambio FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.ordenes_cambio FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.ordenes_compra (LIKE erp_template.ordenes_compra INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.ordenes_compra ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.ordenes_compra FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.ordenes_compra FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.ordenes_compra FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.pagos_cxp (LIKE erp_template.pagos_cxp INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.pagos_cxp ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.pagos_cxp FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.pagos_cxp FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.pagos_cxp FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.pendientes_entrega (LIKE erp_template.pendientes_entrega INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.pendientes_entrega ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.pendientes_entrega FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.pendientes_entrega FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.pendientes_entrega FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.planilla_empleados (LIKE erp_template.planilla_empleados INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.planilla_empleados ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.planilla_empleados FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.planilla_empleados FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.planilla_empleados FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.planillas (LIKE erp_template.planillas INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.planillas ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.planillas FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.planillas FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.planillas FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.presupuesto_contable (LIKE erp_template.presupuesto_contable INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.presupuesto_contable ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.presupuesto_contable FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.presupuesto_contable FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.presupuesto_contable FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.presupuesto_items (LIKE erp_template.presupuesto_items INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.presupuesto_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.presupuesto_items FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.presupuesto_items FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.presupuesto_items FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.presupuestos (LIKE erp_template.presupuestos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.presupuestos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.presupuestos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.presupuestos FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.presupuestos FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.proveedores (LIKE erp_template.proveedores INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.proveedores ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.proveedores FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.proveedores FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.proveedores FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.proyectos (LIKE erp_template.proyectos INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.proyectos ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.proyectos FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.proyectos FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.proyectos FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.retenciones (LIKE erp_template.retenciones INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.retenciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.retenciones FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.retenciones FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.retenciones FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.seguimiento (LIKE erp_template.seguimiento INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.seguimiento ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.seguimiento FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.seguimiento FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.seguimiento FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.traslados (LIKE erp_template.traslados INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.traslados ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.traslados FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.traslados FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.traslados FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

CREATE TABLE erp_multi.vacaciones (LIKE erp_template.vacaciones INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING CONSTRAINTS, empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT, PRIMARY KEY(empresa_id,id));
ALTER TABLE erp_multi.vacaciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.vacaciones FORCE ROW LEVEL SECURITY;
CREATE POLICY acceso_empresa ON erp_multi.vacaciones FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id)) WITH CHECK (erp_multi.es_admin_empresa(empresa_id));
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.vacaciones FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();

ALTER TABLE erp_multi.cuentas_contables ADD UNIQUE(empresa_id,codigo);

ALTER TABLE erp_multi.activos_fijos ADD FOREIGN KEY(empresa_id,proveedor_id) REFERENCES erp_multi.proveedores(empresa_id,id) ON DELETE SET NULL (proveedor_id);
CREATE INDEX ON erp_multi.activos_fijos(empresa_id,proveedor_id);

ALTER TABLE erp_multi.bitacora_obra ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi.bitacora_obra(empresa_id,proyecto_id);

ALTER TABLE erp_multi.contactos ADD FOREIGN KEY(empresa_id,cliente_id) REFERENCES erp_multi.clientes(empresa_id,id) ON DELETE SET NULL (cliente_id);
CREATE INDEX ON erp_multi.contactos(empresa_id,cliente_id);

ALTER TABLE erp_multi.contactos ADD FOREIGN KEY(empresa_id,proveedor_id) REFERENCES erp_multi.proveedores(empresa_id,id) ON DELETE SET NULL (proveedor_id);
CREATE INDEX ON erp_multi.contactos(empresa_id,proveedor_id);

ALTER TABLE erp_multi.cxc ADD FOREIGN KEY(empresa_id,cliente_id) REFERENCES erp_multi.clientes(empresa_id,id) ON DELETE SET NULL (cliente_id);
CREATE INDEX ON erp_multi.cxc(empresa_id,cliente_id);

ALTER TABLE erp_multi.cxc ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ON DELETE SET NULL (proyecto_id);
CREATE INDEX ON erp_multi.cxc(empresa_id,proyecto_id);

ALTER TABLE erp_multi.cxp ADD FOREIGN KEY(empresa_id,proveedor_id) REFERENCES erp_multi.proveedores(empresa_id,id) ON DELETE SET NULL (proveedor_id);
CREATE INDEX ON erp_multi.cxp(empresa_id,proveedor_id);

ALTER TABLE erp_multi.cxp ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ON DELETE SET NULL (proyecto_id);
CREATE INDEX ON erp_multi.cxp(empresa_id,proyecto_id);

ALTER TABLE erp_multi.diario_partidas ADD FOREIGN KEY(empresa_id,asiento_id) REFERENCES erp_multi.diario_contable(empresa_id,id) ON DELETE CASCADE;
CREATE INDEX ON erp_multi.diario_partidas(empresa_id,asiento_id);

ALTER TABLE erp_multi.fianzas ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi.fianzas(empresa_id,proyecto_id);

ALTER TABLE erp_multi.gastos ADD FOREIGN KEY(empresa_id,proveedor_id) REFERENCES erp_multi.proveedores(empresa_id,id) ON DELETE SET NULL (proveedor_id);
CREATE INDEX ON erp_multi.gastos(empresa_id,proveedor_id);

ALTER TABLE erp_multi.gastos ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ON DELETE SET NULL (proyecto_id);
CREATE INDEX ON erp_multi.gastos(empresa_id,proyecto_id);

ALTER TABLE erp_multi.horas_maquina ADD FOREIGN KEY(empresa_id,activo_id) REFERENCES erp_multi.activos_fijos(empresa_id,id) ;
CREATE INDEX ON erp_multi.horas_maquina(empresa_id,activo_id);

ALTER TABLE erp_multi.horas_maquina ADD FOREIGN KEY(empresa_id,oc_id) REFERENCES erp_multi.ordenes_compra(empresa_id,id) ;
CREATE INDEX ON erp_multi.horas_maquina(empresa_id,oc_id);

ALTER TABLE erp_multi.horas_maquina ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi.horas_maquina(empresa_id,proyecto_id);

ALTER TABLE erp_multi.ingresos ADD FOREIGN KEY(empresa_id,cliente_id) REFERENCES erp_multi.clientes(empresa_id,id) ON DELETE SET NULL (cliente_id);
CREATE INDEX ON erp_multi.ingresos(empresa_id,cliente_id);

ALTER TABLE erp_multi.ingresos ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ON DELETE SET NULL (proyecto_id);
CREATE INDEX ON erp_multi.ingresos(empresa_id,proyecto_id);

ALTER TABLE erp_multi.licencias_proyecto ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi.licencias_proyecto(empresa_id,proyecto_id);

ALTER TABLE erp_multi.mantenimientos ADD FOREIGN KEY(empresa_id,activo_id) REFERENCES erp_multi.activos_fijos(empresa_id,id) ;
CREATE INDEX ON erp_multi.mantenimientos(empresa_id,activo_id);

ALTER TABLE erp_multi.materiales ADD FOREIGN KEY(empresa_id,proveedor_id) REFERENCES erp_multi.proveedores(empresa_id,id) ON DELETE SET NULL (proveedor_id);
CREATE INDEX ON erp_multi.materiales(empresa_id,proveedor_id);

ALTER TABLE erp_multi.movimientos_bancarios ADD FOREIGN KEY(empresa_id,cuenta_id) REFERENCES erp_multi.cuentas_bancarias(empresa_id,id) ON DELETE CASCADE;
CREATE INDEX ON erp_multi.movimientos_bancarios(empresa_id,cuenta_id);

ALTER TABLE erp_multi.movimientos_inventario ADD FOREIGN KEY(empresa_id,articulo_id) REFERENCES erp_multi.articulos_inv(empresa_id,id) ;
CREATE INDEX ON erp_multi.movimientos_inventario(empresa_id,articulo_id);

ALTER TABLE erp_multi.ordenes_cambio ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi.ordenes_cambio(empresa_id,proyecto_id);

ALTER TABLE erp_multi.ordenes_compra ADD FOREIGN KEY(empresa_id,proveedor_id) REFERENCES erp_multi.proveedores(empresa_id,id) ;
CREATE INDEX ON erp_multi.ordenes_compra(empresa_id,proveedor_id);

ALTER TABLE erp_multi.ordenes_compra ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi.ordenes_compra(empresa_id,proyecto_id);

ALTER TABLE erp_multi.pagos_cxp ADD FOREIGN KEY(empresa_id,banco_id) REFERENCES erp_multi.cuentas_bancarias(empresa_id,id) ;
CREATE INDEX ON erp_multi.pagos_cxp(empresa_id,banco_id);

ALTER TABLE erp_multi.pagos_cxp ADD FOREIGN KEY(empresa_id,gasto_ref) REFERENCES erp_multi.gastos(empresa_id,id) ;
CREATE INDEX ON erp_multi.pagos_cxp(empresa_id,gasto_ref);

ALTER TABLE erp_multi.pendientes_entrega ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi.pendientes_entrega(empresa_id,proyecto_id);

ALTER TABLE erp_multi.planilla_empleados ADD FOREIGN KEY(empresa_id,empleado_id) REFERENCES erp_multi.empleados(empresa_id,id) ON DELETE RESTRICT;
CREATE INDEX ON erp_multi.planilla_empleados(empresa_id,empleado_id);

ALTER TABLE erp_multi.planilla_empleados ADD FOREIGN KEY(empresa_id,planilla_id) REFERENCES erp_multi.planillas(empresa_id,id) ON DELETE CASCADE;
CREATE INDEX ON erp_multi.planilla_empleados(empresa_id,planilla_id);

ALTER TABLE erp_multi.presupuesto_items ADD FOREIGN KEY(empresa_id,presupuesto_id) REFERENCES erp_multi.presupuestos(empresa_id,id) ON DELETE CASCADE;
CREATE INDEX ON erp_multi.presupuesto_items(empresa_id,presupuesto_id);

ALTER TABLE erp_multi.presupuestos ADD FOREIGN KEY(empresa_id,cliente_id) REFERENCES erp_multi.clientes(empresa_id,id) ON DELETE SET NULL (cliente_id);
CREATE INDEX ON erp_multi.presupuestos(empresa_id,cliente_id);

ALTER TABLE erp_multi.presupuestos ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ON DELETE SET NULL (proyecto_id);
CREATE INDEX ON erp_multi.presupuestos(empresa_id,proyecto_id);

ALTER TABLE erp_multi.proyectos ADD FOREIGN KEY(empresa_id,cliente_id) REFERENCES erp_multi.clientes(empresa_id,id) ON DELETE SET NULL (cliente_id);
CREATE INDEX ON erp_multi.proyectos(empresa_id,cliente_id);

ALTER TABLE erp_multi.retenciones ADD FOREIGN KEY(empresa_id,cliente_id) REFERENCES erp_multi.clientes(empresa_id,id) ON DELETE SET NULL (cliente_id);
CREATE INDEX ON erp_multi.retenciones(empresa_id,cliente_id);

ALTER TABLE erp_multi.seguimiento ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ON DELETE CASCADE;
CREATE INDEX ON erp_multi.seguimiento(empresa_id,proyecto_id);

ALTER TABLE erp_multi.traslados ADD FOREIGN KEY(empresa_id,activo_id) REFERENCES erp_multi.activos_fijos(empresa_id,id) ;
CREATE INDEX ON erp_multi.traslados(empresa_id,activo_id);

ALTER TABLE erp_multi.traslados ADD FOREIGN KEY(empresa_id,oc_id) REFERENCES erp_multi.ordenes_compra(empresa_id,id) ;
CREATE INDEX ON erp_multi.traslados(empresa_id,oc_id);

ALTER TABLE erp_multi.traslados ADD FOREIGN KEY(empresa_id,proyecto_id) REFERENCES erp_multi.proyectos(empresa_id,id) ;
CREATE INDEX ON erp_multi.traslados(empresa_id,proyecto_id);

ALTER TABLE erp_multi.vacaciones ADD FOREIGN KEY(empresa_id,empleado_id) REFERENCES erp_multi.empleados(empresa_id,id) ON DELETE CASCADE;
CREATE INDEX ON erp_multi.vacaciones(empresa_id,empleado_id);

-- Auditoría separada: sin permisos de escritura para clientes.
CREATE TABLE erp_multi.auditoria_operaciones(id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT,tabla text NOT NULL,registro_id text NOT NULL,operacion text NOT NULL CHECK(operacion IN ('INSERT','UPDATE','DELETE')),actor_id uuid,fecha timestamptz NOT NULL DEFAULT now());
ALTER TABLE erp_multi.auditoria_operaciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.auditoria_operaciones FORCE ROW LEVEL SECURITY;
CREATE POLICY lectura_empresa ON erp_multi.auditoria_operaciones FOR SELECT TO authenticated USING (erp_multi.es_admin_empresa(empresa_id));
CREATE INDEX ON erp_multi.auditoria_operaciones(empresa_id,fecha);
CREATE FUNCTION erp_multi.auditar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$ BEGIN INSERT INTO erp_multi.auditoria_operaciones(empresa_id,tabla,registro_id,operacion,actor_id) VALUES(CASE WHEN TG_OP='DELETE' THEN OLD.empresa_id ELSE NEW.empresa_id END,TG_TABLE_NAME,CASE WHEN TG_OP='DELETE' THEN OLD.id ELSE NEW.id END,TG_OP,auth.uid()); IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW; END $$;
REVOKE ALL ON FUNCTION erp_multi.auditar() FROM PUBLIC,anon,authenticated;

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.activos_fijos FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.articulos_inv FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.bitacora_obra FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.centros_costo FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.cierres_contables FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.clientes FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.contactos FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.cotizaciones FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.crm_leads FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.cuentas_bancarias FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.cuentas_contables FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.cxc FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.cxp FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.diario_contable FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.diario_partidas FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.empleados FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.fianzas FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.gastos FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.horas_maquina FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.ingresos FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.licencias_proyecto FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.mantenimientos FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.materiales FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.movimientos_bancarios FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.movimientos_inventario FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.ordenes_cambio FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.ordenes_compra FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.pagos_cxp FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.pendientes_entrega FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.planilla_empleados FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.planillas FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.presupuesto_contable FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.presupuesto_items FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.presupuestos FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.proveedores FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.proyectos FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.retenciones FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.seguimiento FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.traslados FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

CREATE TRIGGER auditar_empresa AFTER INSERT OR UPDATE OR DELETE ON erp_multi.vacaciones FOR EACH ROW EXECUTE FUNCTION erp_multi.auditar();

REVOKE ALL ON ALL TABLES IN SCHEMA erp_multi FROM PUBLIC,anon,authenticated;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA erp_multi FROM PUBLIC,anon,authenticated;

-- Desarrollo solamente. Ejecutar después de 01_estructura_prototipo.sql.
-- Mantiene reglas existentes, limita todas las búsquedas a empresa_id y no activa acceso API.
ALTER TABLE erp_multi.diario_partidas ADD CONSTRAINT cuenta_contable_misma_empresa FOREIGN KEY(empresa_id,cuenta_codigo) REFERENCES erp_multi.cuentas_contables(empresa_id,codigo);
CREATE INDEX ON erp_multi.diario_partidas(empresa_id,cuenta_codigo);

CREATE OR REPLACE FUNCTION erp_multi.dt_normalizar_diario_fase2()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE p jsonb; i int:=0; d numeric:=0; h numeric:=0; n int;
BEGIN
 IF NEW.partidas_sync IS NULL THEN RETURN NEW; END IF;
 IF jsonb_typeof(NEW.partidas_sync)<>'array' OR jsonb_array_length(NEW.partidas_sync)<2 THEN RAISE EXCEPTION 'Partidas incompletas: %',NEW.id; END IF;
 SELECT count(*) INTO n FROM erp_multi.diario_partidas WHERE empresa_id=NEW.empresa_id AND asiento_id=NEW.id;
 IF n>0 AND n<>jsonb_array_length(NEW.partidas_sync) THEN RAISE EXCEPTION 'Conflicto de partidas de %; conciliación requerida',NEW.id; END IF;
 FOR p IN SELECT value FROM jsonb_array_elements(NEW.partidas_sync) LOOP
  i:=i+1;
  IF p->>'tipo' NOT IN ('D','C') OR coalesce((p->>'monto')::numeric,0)<=0 OR NOT EXISTS (SELECT 1 FROM erp_multi.cuentas_contables WHERE empresa_id=NEW.empresa_id AND codigo=p->>'cuenta_codigo') THEN RAISE EXCEPTION 'Partida o cuenta inválida: %',NEW.id; END IF;
  IF p->>'tipo'='D' THEN d:=d+(p->>'monto')::numeric; ELSE h:=h+(p->>'monto')::numeric; END IF;
  INSERT INTO erp_multi.diario_partidas(empresa_id,id,asiento_id,tipo,cuenta_codigo,descripcion,monto) VALUES (NEW.empresa_id,NEW.id||':P'||i,NEW.id,p->>'tipo',p->>'cuenta_codigo',p->>'descripcion',(p->>'monto')::numeric)
  ON CONFLICT(empresa_id,id) DO UPDATE SET tipo=EXCLUDED.tipo,cuenta_codigo=EXCLUDED.cuenta_codigo,descripcion=EXCLUDED.descripcion,monto=EXCLUDED.monto WHERE erp_multi.diario_partidas.empresa_id=NEW.empresa_id AND erp_multi.diario_partidas.asiento_id=NEW.id;
 END LOOP;
 IF abs(d-h)>0.005 OR d<=0 OR (SELECT count(*) FROM erp_multi.diario_partidas WHERE empresa_id=NEW.empresa_id AND asiento_id=NEW.id)<>i THEN RAISE EXCEPTION 'Asiento descuadrado o duplicado: %',NEW.id; END IF;
 RETURN NEW;
END $function$;

CREATE OR REPLACE FUNCTION erp_multi.dt_normalizar_planilla_fase2()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare p jsonb; n int; i int:=0;
begin
 if new.lineas_sync is null then return new; end if;
 if jsonb_typeof(new.lineas_sync)<>'array' or jsonb_array_length(new.lineas_sync)<1 then raise exception 'Planilla sin detalle: %',new.id; end if;
 select count(*) into n from erp_multi.planilla_empleados where empresa_id=new.empresa_id and planilla_id=new.id;
 if n>0 and n<>jsonb_array_length(new.lineas_sync) then raise exception 'Conflicto de empleados en planilla %',new.id; end if;
 for p in select value from jsonb_array_elements(new.lineas_sync) loop
  i:=i+1;
  if not exists(select 1 from erp_multi.empleados where empresa_id=new.empresa_id and id=p->>'empleado_id') then raise exception 'Empleado inexistente en planilla %',new.id; end if;
  insert into erp_multi.planilla_empleados(empresa_id,id,planilla_id,empleado_id,salario_base,bonificacion,otros_ingresos,salario_bruto,igss_laboral,isr,otros_descuentos,salario_neto,igss_patronal,irtra,intecap)
  values(new.empresa_id,new.id||':'||(p->>'empleado_id'),new.id,p->>'empleado_id',(p->>'salario_base')::numeric,(p->>'bonificacion')::numeric,(p->>'otros_ingresos')::numeric,(p->>'salario_bruto')::numeric,(p->>'igss_laboral')::numeric,(p->>'isr')::numeric,(p->>'otros_descuentos')::numeric,(p->>'salario_neto')::numeric,(p->>'igss_patronal')::numeric,coalesce((p->>'irtra')::numeric,0),coalesce((p->>'intecap')::numeric,0))
  on conflict(empresa_id,id) do update set salario_base=excluded.salario_base,bonificacion=excluded.bonificacion,otros_ingresos=excluded.otros_ingresos,salario_bruto=excluded.salario_bruto,igss_laboral=excluded.igss_laboral,isr=excluded.isr,otros_descuentos=excluded.otros_descuentos,salario_neto=excluded.salario_neto,igss_patronal=excluded.igss_patronal,irtra=excluded.irtra,intecap=excluded.intecap
  where erp_multi.planilla_empleados.empresa_id=new.empresa_id and erp_multi.planilla_empleados.planilla_id=new.id and erp_multi.planilla_empleados.empleado_id=excluded.empleado_id;
 end loop;
 if (select count(*) from erp_multi.planilla_empleados where empresa_id=new.empresa_id and planilla_id=new.id)<>i then raise exception 'Detalle duplicado o incompatible en planilla %',new.id; end if;
 if abs((select sum(irtra) from erp_multi.planilla_empleados where empresa_id=new.empresa_id and planilla_id=new.id)-new.total_irtra)>0.005 or abs((select sum(intecap) from erp_multi.planilla_empleados where empresa_id=new.empresa_id and planilla_id=new.id)-new.total_intecap)>0.005 then raise exception 'Aportes patronales descuadrados en planilla %',new.id; end if;
 return new;
end $function$;

CREATE OR REPLACE FUNCTION erp_multi.erp_guard_closed_period_journal()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE old_date date; new_date date; month_key text; periods jsonb; empresa uuid;
BEGIN
  empresa:=CASE WHEN TG_OP='DELETE' THEN OLD.empresa_id ELSE NEW.empresa_id END;
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('domus-multi-conta:'||empresa::text,0));
  IF TG_OP = 'UPDATE' AND (to_jsonb(OLD)-'updated_at'-'actualizado_en') = (to_jsonb(NEW)-'updated_at'-'actualizado_en') THEN RETURN NEW; END IF;
  IF TG_TABLE_NAME = 'diario_contable' THEN
    IF TG_OP <> 'INSERT' THEN old_date := OLD.fecha; END IF;
    IF TG_OP <> 'DELETE' THEN new_date := NEW.fecha; END IF;
  ELSE
    IF TG_OP <> 'INSERT' THEN SELECT fecha INTO old_date FROM erp_multi.diario_contable WHERE empresa_id=empresa AND id=OLD.asiento_id; END IF;
    IF TG_OP <> 'DELETE' THEN SELECT fecha INTO new_date FROM erp_multi.diario_contable WHERE empresa_id=empresa AND id=NEW.asiento_id; END IF;
  END IF;
  SELECT periodos INTO periods FROM erp_multi.cierres_contables WHERE empresa_id=empresa AND id='principal';
  FOREACH month_key IN ARRAY ARRAY[to_char(old_date,'YYYY-MM'),to_char(new_date,'YYYY-MM')] LOOP
    IF month_key IS NOT NULL AND (periods->month_key->>'cerrado')='true' THEN
      RAISE EXCEPTION 'Período contable % cerrado. Reabra el período y confirme la sincronización antes de modificar el diario.',month_key USING ERRCODE='23514';
    END IF;
  END LOOP;
  IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW;
END; $function$;

CREATE OR REPLACE FUNCTION erp_multi.erp_guard_closure_history()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE item record; empresa uuid;
BEGIN
  empresa:=CASE WHEN TG_OP='DELETE' THEN OLD.empresa_id ELSE NEW.empresa_id END;
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('domus-multi-conta:'||empresa::text,0));
  IF TG_OP='DELETE' THEN RAISE EXCEPTION 'No se permite eliminar historial de cierres' USING ERRCODE='23514'; END IF;
  IF NEW.id<>'principal' THEN RAISE EXCEPTION 'Identificador de cierre inválido' USING ERRCODE='23514'; END IF;
  IF jsonb_typeof(NEW.periodos) IS DISTINCT FROM 'object' THEN RAISE EXCEPTION 'Períodos inválidos' USING ERRCODE='23514'; END IF;
  FOR item IN SELECT key,value FROM jsonb_each(NEW.periodos) LOOP
    IF item.key !~ '^\d{4}-(0[1-9]|1[0-2])$' OR jsonb_typeof(item.value) IS DISTINCT FROM 'object' OR jsonb_typeof(item.value->'cerrado') IS DISTINCT FROM 'boolean' THEN
      RAISE EXCEPTION 'Estado de período inválido' USING ERRCODE='23514';
    END IF;
  END LOOP;
  IF TG_OP='UPDATE' AND EXISTS(SELECT 1 FROM jsonb_object_keys(OLD.periodos) k WHERE NOT (NEW.periodos ? k)) THEN
    RAISE EXCEPTION 'El historial de cierres debe conservarse; utilice reapertura' USING ERRCODE='23514';
  END IF;
  RETURN NEW;
END; $function$;

CREATE OR REPLACE FUNCTION erp_multi.erp_verify_journal_integrity()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE old_id text; new_id text; jid text; canonical jsonb; n bigint; debits numeric; credits numeric; empresa uuid;
BEGIN
  empresa:=CASE WHEN TG_OP='DELETE' THEN OLD.empresa_id ELSE NEW.empresa_id END;
  IF TG_TABLE_NAME='diario_contable' THEN
    IF TG_OP<>'INSERT' THEN old_id:=OLD.id; END IF;
    IF TG_OP<>'DELETE' THEN new_id:=NEW.id; END IF;
  ELSE
    IF TG_OP<>'INSERT' THEN old_id:=OLD.asiento_id; END IF;
    IF TG_OP<>'DELETE' THEN new_id:=NEW.asiento_id; END IF;
  END IF;
  FOR jid IN SELECT DISTINCT v FROM unnest(ARRAY[old_id,new_id]) v WHERE v IS NOT NULL LOOP
    SELECT partidas_sync INTO canonical FROM erp_multi.diario_contable WHERE empresa_id=empresa AND id=jid;
    IF NOT FOUND THEN CONTINUE; END IF;
    IF canonical IS NULL OR jsonb_typeof(canonical) IS DISTINCT FROM 'array' THEN
      RAISE EXCEPTION 'Asiento sin partidas canónicas: %',jid USING ERRCODE='23514';
    END IF;
    SELECT count(*),coalesce(sum(monto) FILTER(WHERE tipo='D'),0),coalesce(sum(monto) FILTER(WHERE tipo='C'),0)
      INTO n,debits,credits FROM erp_multi.diario_partidas WHERE empresa_id=empresa AND asiento_id=jid;
    IF n<2 OR debits<=0 OR abs(debits-credits)>0.005 OR n<>jsonb_array_length(canonical) THEN
      RAISE EXCEPTION 'Asiento incompleto o descuadrado: %',jid USING ERRCODE='23514';
    END IF;
    IF EXISTS(
      (SELECT p.tipo,p.cuenta_codigo,p.monto,p.descripcion FROM erp_multi.diario_partidas p WHERE p.empresa_id=empresa AND p.asiento_id=jid
       EXCEPT ALL SELECT x->>'tipo',x->>'cuenta_codigo',(x->>'monto')::numeric,x->>'descripcion' FROM jsonb_array_elements(canonical) x)
      UNION ALL
      (SELECT x->>'tipo',x->>'cuenta_codigo',(x->>'monto')::numeric,x->>'descripcion' FROM jsonb_array_elements(canonical) x
       EXCEPT ALL SELECT p.tipo,p.cuenta_codigo,p.monto,p.descripcion FROM erp_multi.diario_partidas p WHERE p.empresa_id=empresa AND p.asiento_id=jid)
    ) THEN RAISE EXCEPTION 'Partidas no coinciden con asiento: %',jid USING ERRCODE='23514'; END IF;
  END LOOP;
  RETURN NULL;
END; $function$;

CREATE OR REPLACE FUNCTION erp_multi.erp_no_solapar_planilla()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
 if new.estado in ('procesada','pagada') then
   if new.periodo !~ '^\d{4}-(0[1-9]|1[0-2])$' or new.tipo_planilla is null or new.tipo_planilla not in ('mensual','quincenal1','quincenal2') then raise exception 'Periodo/tipo de planilla inválido'; end if;
   perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('domus-multi-conta:'||new.empresa_id::text,0));
   if exists(select 1 from erp_multi.planillas p where p.empresa_id=new.empresa_id and p.id<>new.id and p.periodo=new.periodo and p.estado in ('procesada','pagada') and (p.tipo_planilla=new.tipo_planilla or new.tipo_planilla='mensual' or p.tipo_planilla='mensual')) then
     raise exception 'Ya existe una planilla activa para el período' using errcode='23505';
   end if;
 end if;
 return new;
end $function$;

CREATE OR REPLACE FUNCTION erp_multi.erp_validar_nomina_vinculos(p_empresa uuid,p_id text)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare p erp_multi.planillas%rowtype; n int; movs int; saldo numeric; pagado numeric; c record; balance numeric;
begin
 if p_empresa is null or coalesce(p_id,'')='' then return; end if;
 select * into p from erp_multi.planillas where empresa_id=p_empresa and id=p_id;
 select count(*) into n from erp_multi.diario_contable where empresa_id=p_empresa and datos_app->>'planillaId'=p_id and not coalesce(anulado,false);
 select count(*),coalesce(sum(monto),0) into movs,pagado from erp_multi.movimientos_bancarios where empresa_id=p_empresa and datos_app->>'planillaId'=p_id and not coalesce(anulado,false);
 if p.id is null then
   if n>0 or movs>0 then raise exception 'Nómina sin planilla vinculada' using errcode='23514'; end if;
   return;
 end if;
 if p.estado in ('anulada','borrador') then
   if n>0 or movs>0 then raise exception 'Planilla no vigente con asientos o pagos activos' using errcode='23514'; end if;
   return;
 end if;
 select coalesce(sum(case when d.tipo='C' then d.monto else -d.monto end),0) into saldo
 from erp_multi.diario_partidas d join erp_multi.diario_contable a on a.empresa_id=d.empresa_id and a.id=d.asiento_id
 where a.empresa_id=p_empresa and a.datos_app->>'planillaId'=p_id and not coalesce(a.anulado,false) and d.cuenta_codigo='2120';
 if p.asiento_id is distinct from p.id or n=0 or p.total_neto is null or p.total_neto<0 then
   raise exception 'Planilla sin devengo contable válido' using errcode='23514';
 end if;
 for c in select * from (values ('2111',coalesce(p.total_isr,0)),('2112',coalesce(p.total_igss_patronal,0)),('2113',coalesce(p.total_igss_laboral,0)),('2114',p.total_irtra),('2115',p.total_intecap)) as t(codigo,importe) loop
   select coalesce(sum(case when d.tipo='C' then d.monto else -d.monto end),0) into balance
   from erp_multi.diario_partidas d join erp_multi.diario_contable a on a.empresa_id=d.empresa_id and a.id=d.asiento_id
   where a.empresa_id=p_empresa and a.datos_app->>'planillaId'=p_id and not coalesce(a.anulado,false) and d.cuenta_codigo=c.codigo;
   if abs(balance-c.importe)>0.005 then raise exception 'Pasivo patronal/retención no conciliado: %',c.codigo using errcode='23514';end if;
 end loop;
 if p.estado='procesada' and (movs<>0 or abs(saldo-p.total_neto)>0.005) then
   raise exception 'Devengo de nómina no conciliado con sueldos por pagar' using errcode='23514';
 end if;
 if p.estado='pagada' and (movs<>1 or p.fecha_pago is null or abs(pagado-p.total_neto)>0.005 or abs(saldo)>0.005 or
   not exists(select 1 from erp_multi.movimientos_bancarios m join erp_multi.diario_contable a on a.empresa_id=m.empresa_id and a.id=m.asiento_id
     where m.empresa_id=p_empresa and m.datos_app->>'planillaId'=p_id and not coalesce(m.anulado,false) and m.tipo='egreso'
       and a.datos_app->>'planillaId'=p_id and not coalesce(a.anulado,false)
       and m.id=p.datos_app->'pagoNomina'->>'movimientoId' and a.id=p.datos_app->'pagoNomina'->>'asientoId')) then
   raise exception 'Pago de nómina no conciliado' using errcode='23514';
 end if;
end $function$;

CREATE OR REPLACE FUNCTION erp_multi.erp_verificar_nomina_diferida()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare anterior text; nuevo text;
begin
 if tg_table_name='planillas' then
   if tg_op<>'INSERT' then anterior:=old.id; end if;
   if tg_op<>'DELETE' then nuevo:=new.id; end if;
 else
   if tg_op<>'INSERT' then anterior:=old.datos_app->>'planillaId'; end if;
   if tg_op<>'DELETE' then nuevo:=new.datos_app->>'planillaId'; end if;
 end if;
 if anterior is not null then perform erp_multi.erp_validar_nomina_vinculos(old.empresa_id,anterior); end if;
 if nuevo is not null and nuevo is distinct from anterior then perform erp_multi.erp_validar_nomina_vinculos(new.empresa_id,nuevo); end if;
 return null;
end $function$;

CREATE FUNCTION erp_multi.erp_lock_contable_empresa() RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$ DECLARE empresa uuid; BEGIN empresa:=CASE WHEN TG_OP='DELETE' THEN OLD.empresa_id ELSE NEW.empresa_id END; PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('domus-multi-conta:'||empresa::text,0)); IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW; END $$;
CREATE TRIGGER erp_guard_closure BEFORE INSERT OR UPDATE OR DELETE ON erp_multi.cierres_contables FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_guard_closure_history();
CREATE TRIGGER dt_diario_fase2 AFTER INSERT OR UPDATE OF partidas_sync ON erp_multi.diario_contable FOR EACH ROW EXECUTE FUNCTION erp_multi.dt_normalizar_diario_fase2();
CREATE TRIGGER erp_guard_period_journal BEFORE INSERT OR DELETE OR UPDATE ON erp_multi.diario_contable FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_guard_closed_period_journal();
CREATE CONSTRAINT TRIGGER erp_journal_integrity_header AFTER INSERT OR UPDATE ON erp_multi.diario_contable DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_verify_journal_integrity();
CREATE CONSTRAINT TRIGGER erp_nomina_diferida AFTER INSERT OR DELETE OR UPDATE ON erp_multi.diario_contable DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_verificar_nomina_diferida();
CREATE TRIGGER erp_guard_period_lines BEFORE INSERT OR DELETE OR UPDATE ON erp_multi.diario_partidas FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_guard_closed_period_journal();
CREATE CONSTRAINT TRIGGER erp_journal_integrity_lines AFTER INSERT OR DELETE OR UPDATE ON erp_multi.diario_partidas DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_verify_journal_integrity();
CREATE CONSTRAINT TRIGGER erp_nomina_diferida AFTER INSERT OR DELETE OR UPDATE ON erp_multi.movimientos_bancarios DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_verificar_nomina_diferida();
CREATE TRIGGER dt_planilla_fase2 AFTER INSERT OR UPDATE OF lineas_sync ON erp_multi.planillas FOR EACH ROW EXECUTE FUNCTION erp_multi.dt_normalizar_planilla_fase2();
CREATE TRIGGER erp_no_solapar_planilla BEFORE INSERT OR UPDATE OF estado, periodo, tipo_planilla ON erp_multi.planillas FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_no_solapar_planilla();
CREATE CONSTRAINT TRIGGER erp_nomina_diferida AFTER INSERT OR DELETE OR UPDATE ON erp_multi.planillas DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_verificar_nomina_diferida();
CREATE TRIGGER a_lock_contable_empresa BEFORE INSERT OR UPDATE OR DELETE ON erp_multi.planillas FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_lock_contable_empresa();
CREATE TRIGGER a_lock_contable_empresa BEFORE INSERT OR UPDATE OR DELETE ON erp_multi.movimientos_bancarios FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_lock_contable_empresa();
CREATE TRIGGER a_lock_contable_empresa BEFORE INSERT OR UPDATE OR DELETE ON erp_multi.planilla_empleados FOR EACH ROW EXECUTE FUNCTION erp_multi.erp_lock_contable_empresa();
REVOKE ALL ON FUNCTION erp_multi.dt_normalizar_diario_fase2() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi.dt_normalizar_planilla_fase2() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi.erp_guard_closed_period_journal() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi.erp_guard_closure_history() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi.erp_verify_journal_integrity() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi.erp_no_solapar_planilla() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi.erp_validar_nomina_vinculos(uuid,text) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi.erp_verificar_nomina_diferida() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi.erp_lock_contable_empresa() FROM PUBLIC,anon,authenticated;
-- El rol operativo futuro requerirá EXECUTE sobre erp_validar_nomina_vinculos(uuid,text) para las validaciones diferidas invocadoras, y no debe tener DELETE de diario, partidas, cierres ni auditoría.

-- Prototipo de RPC por empresa. No se activa API ni se conceden permisos en producción.
CREATE OR REPLACE FUNCTION erp_multi.erp_sync_cas(p_table text, p_actor uuid, p_empresa uuid, p_changes jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE change jsonb; proposed jsonb; expected jsonb; actual jsonb; result jsonb := '[]'::jsonb;
        row_id text; cols text; rel regclass; invalid boolean;
BEGIN
 IF auth.uid() IS NULL OR auth.uid() IS DISTINCT FROM p_actor OR p_empresa IS NULL OR NOT erp_multi.es_admin_empresa(p_empresa) THEN
   RAISE EXCEPTION 'Sesión no autorizada' USING ERRCODE='42501';
 END IF;
 IF p_table IS NULL OR NOT p_table = ANY(ARRAY[
 'clientes','proveedores','proyectos','cotizaciones','cuentas_contables','cuentas_bancarias','activos_fijos','empleados',
 'articulos_inv','presupuestos','presupuesto_items','ordenes_compra','gastos','pagos_cxp','ingresos','cxc','cxp',
 'movimientos_bancarios','movimientos_inventario','retenciones','seguimiento','diario_contable','planillas','vacaciones',
 'mantenimientos','centros_costo','crm_leads','bitacora_obra','ordenes_cambio','fianzas','licencias_proyecto',
 'pendientes_entrega','horas_maquina','traslados','presupuesto_contable','cierres_contables']) THEN
   RAISE EXCEPTION 'Tabla no autorizada' USING ERRCODE='42501';
 END IF;
 IF jsonb_typeof(p_changes) IS DISTINCT FROM 'array' OR jsonb_array_length(p_changes) NOT BETWEEN 1 AND 100 THEN
   RAISE EXCEPTION 'Lote inválido';
 END IF;
 rel := to_regclass(format('erp_multi.%I',p_table));
 FOR change IN SELECT value FROM jsonb_array_elements(p_changes) LOOP
   proposed := change->'new'; expected := NULLIF(change->'expected','null'::jsonb);
   row_id := proposed->>'id'; actual := NULL;
   IF jsonb_typeof(proposed) IS DISTINCT FROM 'object' OR coalesce(row_id,'')='' OR NOT change ? 'expected'
       OR (expected IS NOT NULL AND (jsonb_typeof(expected)<>'object' OR expected->>'id' IS DISTINCT FROM row_id)) THEN
      RAISE EXCEPTION 'Identidad o versión inválida';
   END IF;
   IF (proposed ? 'empresa_id' AND proposed->>'empresa_id' IS DISTINCT FROM p_empresa::text) OR (expected IS NOT NULL AND expected->>'empresa_id' IS DISTINCT FROM p_empresa::text) THEN RAISE EXCEPTION 'Identidad empresarial inválida' USING ERRCODE='42501'; END IF;
   proposed:=proposed||jsonb_build_object('empresa_id',p_empresa);
   SELECT EXISTS(SELECT 1 FROM jsonb_object_keys(proposed) AS k(key)
     WHERE NOT EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid=rel AND a.attname=k.key
       AND a.attnum>0 AND NOT a.attisdropped AND a.attgenerated='' AND a.attidentity='')) INTO invalid;
   IF invalid THEN RAISE EXCEPTION 'Columna no escribible'; END IF;
   IF EXISTS(SELECT 1 FROM jsonb_array_elements(result) r WHERE r->>'id'=row_id) THEN RAISE EXCEPTION 'ID duplicado'; END IF;
   SELECT string_agg(format('%I',key),',' ORDER BY key) INTO cols FROM jsonb_object_keys(proposed) x(key);
   EXECUTE format('SELECT to_jsonb(t) FROM erp_multi.%I t WHERE empresa_id=$1 AND id=$2 FOR UPDATE',p_table) INTO actual USING p_empresa,row_id;
   IF actual IS DISTINCT FROM expected THEN RAISE EXCEPTION 'Conflicto de versión: %',row_id USING ERRCODE='40001'; END IF;
   IF expected IS NULL THEN
     EXECUTE format('INSERT INTO erp_multi.%I AS t (%s) SELECT %s FROM jsonb_populate_record(NULL::erp_multi.%I,$1) ON CONFLICT (empresa_id,id) DO NOTHING RETURNING to_jsonb(t)',p_table,cols,cols,p_table) INTO actual USING proposed;
   ELSE
     EXECUTE format('UPDATE erp_multi.%I AS t SET (%s)=(SELECT %s FROM jsonb_populate_record(NULL::erp_multi.%I,$1)) WHERE empresa_id=$2 AND id=$3 RETURNING to_jsonb(t)',p_table,cols,cols,p_table) INTO actual USING proposed,p_empresa,row_id;
   END IF;
   IF actual IS NULL THEN RAISE EXCEPTION 'Escritura no confirmada: %',row_id USING ERRCODE='40001'; END IF;
   result := result || jsonb_build_array(actual);
 END LOOP;
 RETURN result;
END $function$;

CREATE OR REPLACE FUNCTION erp_multi.erp_sync_nomina_cas(p_actor uuid, p_empresa uuid, p_lotes jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare t text; changes jsonb; part jsonb; resultado jsonb:='{}'::jsonb; rows_ jsonb; n int; i int;
begin
  if auth.uid() is null or auth.uid() is distinct from p_actor or p_empresa is null or not erp_multi.es_admin_empresa(p_empresa) then
    raise exception 'Sesión AAL2 no autorizada' using errcode='42501';
  end if;
  if jsonb_typeof(p_lotes) is distinct from 'object' or
    (select count(*) from jsonb_object_keys(p_lotes))<>3 or
    not (p_lotes ?& array['diario_contable','movimientos_bancarios','planillas']) then raise exception 'Lote contable inválido'; end if;
  perform pg_advisory_xact_lock(pg_catalog.hashtextextended('domus-multi-conta:'||p_empresa::text,0));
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
        rows_:=rows_||erp_multi.erp_sync_cas(t,p_actor,p_empresa,part);
        i:=i+100;
      end loop;
    end if;
    resultado:=resultado||jsonb_build_object(t,rows_);
  end loop;
  return resultado;
end $function$;

CREATE FUNCTION erp_multi.erp_backup_snapshot(p_actor uuid,p_empresa uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path='' AS $function$
DECLARE t text; items jsonb; snapshot jsonb:='{}'::jsonb;
BEGIN
  IF auth.uid() IS NULL OR auth.uid() IS DISTINCT FROM p_actor OR p_empresa IS NULL OR NOT erp_multi.es_admin_empresa(p_empresa) THEN RAISE EXCEPTION 'Empresa o sesión no autorizada' USING ERRCODE='42501'; END IF;
  FOREACH t IN ARRAY ARRAY['activos_fijos','articulos_inv','bitacora_obra','centros_costo','cierres_contables','clientes','contactos','cotizaciones','crm_leads','cuentas_bancarias','cuentas_contables','cxc','cxp','diario_contable','diario_partidas','empleados','fianzas','gastos','horas_maquina','ingresos','licencias_proyecto','mantenimientos','materiales','movimientos_bancarios','movimientos_inventario','ordenes_cambio','ordenes_compra','pagos_cxp','pendientes_entrega','planilla_empleados','planillas','presupuesto_contable','presupuesto_items','presupuestos','proveedores','proyectos','retenciones','seguimiento','traslados','vacaciones','auditoria_operaciones'] LOOP
    EXECUTE format('SELECT coalesce(jsonb_agg(to_jsonb(r) ORDER BY id),''[]''::jsonb) FROM erp_multi.%I r WHERE empresa_id=$1',t) INTO items USING p_empresa;
    snapshot:=snapshot||jsonb_build_object(t,items);
  END LOOP;
  -- Preferencias personales no forman parte de una copia empresarial.
  SELECT coalesce(jsonb_agg(to_jsonb(r) ORDER BY empresa_id),'[]'::jsonb) INTO items FROM public.identidad_empresa r WHERE empresa_id=p_empresa;
  snapshot:=snapshot||jsonb_build_object('identidad_empresa',items);
  RETURN jsonb_build_object('format',3,'empresa_id',p_empresa,'at',now(),'tables',snapshot);
END; $function$;

REVOKE ALL ON FUNCTION erp_multi.erp_sync_cas(text,uuid,uuid,jsonb),erp_multi.erp_sync_nomina_cas(uuid,uuid,jsonb),erp_multi.erp_backup_snapshot(uuid,uuid) FROM PUBLIC,anon,authenticated;

-- Prototipo de contratos del selector y preferencias empresariales. No conceder acceso público.
CREATE FUNCTION erp_multi.erp_mi_contexto_rol(p_empresa uuid) RETURNS jsonb LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT CASE WHEN erp_multi.es_admin_empresa(p_empresa) THEN (SELECT jsonb_build_object('rol',r.clave,'nombre',r.nombre,'descripcion',r.descripcion,'permisos',r.permisos,'habilitado',r.habilitado,'catalogo',(SELECT jsonb_agg(jsonb_build_object('rol',c.clave,'nombre',c.nombre,'descripcion',c.descripcion,'permisos',c.permisos,'habilitado',c.habilitado) ORDER BY c.clave) FROM erp_saas.roles_catalogo c)) FROM erp_saas.roles_catalogo r WHERE r.clave='admin') ELSE NULL END
$$;
CREATE FUNCTION erp_multi.erp_nomina_acceso(p_empresa uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT erp_multi.es_admin_empresa(p_empresa) AND EXISTS(SELECT 1 FROM erp_multi.cuentas_contables WHERE empresa_id=p_empresa AND codigo='2120' AND activa=true AND NOT coalesce(grupo,false))
$$;
CREATE TABLE erp_multi.dashboard_preferencias(LIKE erp_template.dashboard_preferencias INCLUDING DEFAULTS INCLUDING CONSTRAINTS,empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT,PRIMARY KEY(empresa_id,user_id),FOREIGN KEY(user_id) REFERENCES auth.users(id) ON DELETE CASCADE);
ALTER TABLE erp_multi.dashboard_preferencias ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.dashboard_preferencias FORCE ROW LEVEL SECURITY;
CREATE POLICY preferencia_propia ON erp_multi.dashboard_preferencias FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id) AND user_id=auth.uid()) WITH CHECK (erp_multi.es_admin_empresa(empresa_id) AND user_id=auth.uid());
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.dashboard_preferencias FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();
REVOKE ALL ON erp_multi.dashboard_preferencias FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_multi.dashboard_contable_preferencias(LIKE erp_template.dashboard_contable_preferencias INCLUDING DEFAULTS INCLUDING CONSTRAINTS,empresa_id uuid NOT NULL REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT,PRIMARY KEY(empresa_id,user_id),FOREIGN KEY(user_id) REFERENCES auth.users(id) ON DELETE CASCADE);
ALTER TABLE erp_multi.dashboard_contable_preferencias ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_multi.dashboard_contable_preferencias FORCE ROW LEVEL SECURITY;
CREATE POLICY preferencia_propia ON erp_multi.dashboard_contable_preferencias FOR ALL TO authenticated USING (erp_multi.es_admin_empresa(empresa_id) AND user_id=auth.uid()) WITH CHECK (erp_multi.es_admin_empresa(empresa_id) AND user_id=auth.uid());
CREATE TRIGGER impedir_traslado_empresa BEFORE UPDATE OF empresa_id ON erp_multi.dashboard_contable_preferencias FOR EACH ROW EXECUTE FUNCTION erp_multi.proteger_empresa();
REVOKE ALL ON erp_multi.dashboard_contable_preferencias FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION erp_multi.erp_mi_contexto_rol(uuid),erp_multi.erp_nomina_acceso(uuid) FROM PUBLIC,anon,authenticated;



create table erp_saas.planes (
codigo text primary key, nombre text not null, precio_mensual numeric(12,2) not null check(precio_mensual>=0), moneda char(3) not null default 'GTQ', publicado boolean not null default false, creado_en timestamptz not null default now());
create table erp_saas.modulos (codigo text primary key, nombre text not null, habilitado boolean not null default false);
create table erp_saas.plan_modulos (plan_codigo text not null references erp_saas.planes(codigo), modulo_codigo text not null references erp_saas.modulos(codigo), primary key(plan_codigo,modulo_codigo));
create table erp_saas.suscripciones (
id uuid primary key default gen_random_uuid(), empresa_id uuid not null references erp_saas.empresas(id), plan_codigo text not null references erp_saas.planes(codigo),
estado text not null default 'borrador' check(estado in ('borrador','prueba','activa','vencida','suspendida','cancelada')),
precio_mensual_acordado numeric(12,2) not null check(precio_mensual_acordado>=0), moneda char(3) not null default 'GTQ',
inicio_periodo timestamptz, fin_periodo timestamptz, proveedor_pago text, referencia_externa text, creado_en timestamptz not null default now(),
check(fin_periodo is null or inicio_periodo is null or fin_periodo > inicio_periodo));
create unique index suscripciones_una_vigente_empresa on erp_saas.suscripciones(empresa_id) where estado in ('prueba','activa');
alter table erp_saas.planes enable row level security;
alter table erp_saas.modulos enable row level security;
alter table erp_saas.plan_modulos enable row level security;
alter table erp_saas.suscripciones enable row level security;
revoke all on erp_saas.planes,erp_saas.modulos,erp_saas.plan_modulos,erp_saas.suscripciones from public,anon,authenticated;
insert into erp_saas.planes(codigo,nombre,precio_mensual,moneda,publicado) select codigo,nombre,precio_mensual,moneda,false from domus_saas.planes where codigo in ('empresarial_interno','basico','profesional','empresarial');
insert into erp_saas.modulos(codigo,nombre,habilitado) values ('activos_fijos','Activos fijos y mantenimiento',true),
('bancos','Bancos y conciliacion',true),
('compras','Compras y proveedores',true),
('configuracion','Configuracion',true),
('contabilidad','Contabilidad',true),
('cotizaciones','Cotizador y presupuestador',true),
('crm','Clientes y seguimiento',true),
('cxc','Cuentas por cobrar',true),
('cxp','Cuentas por pagar',true),
('gastos','Gastos',true),
('ingresos','Ingresos y facturacion',true),
('inventario','Inventario y materiales',true),
('presupuesto_contable','Presupuesto contable',true),
('proyectos','Proyectos y obras',true),
('reportes','Reportes',true),
('rrhh','Recursos humanos y planilla',true);
insert into erp_saas.plan_modulos(plan_codigo,modulo_codigo) values ('basico','configuracion'),
('basico','cotizaciones'),
('basico','crm'),
('basico','gastos'),
('basico','ingresos'),
('basico','proyectos'),
('basico','reportes'),
('empresarial','activos_fijos'),
('empresarial','bancos'),
('empresarial','compras'),
('empresarial','configuracion'),
('empresarial','contabilidad'),
('empresarial','cotizaciones'),
('empresarial','crm'),
('empresarial','cxc'),
('empresarial','cxp'),
('empresarial','gastos'),
('empresarial','ingresos'),
('empresarial','inventario'),
('empresarial','presupuesto_contable'),
('empresarial','proyectos'),
('empresarial','reportes'),
('empresarial','rrhh'),
('empresarial_interno','activos_fijos'),
('empresarial_interno','bancos'),
('empresarial_interno','compras'),
('empresarial_interno','configuracion'),
('empresarial_interno','contabilidad'),
('empresarial_interno','cotizaciones'),
('empresarial_interno','crm'),
('empresarial_interno','cxc'),
('empresarial_interno','cxp'),
('empresarial_interno','gastos'),
('empresarial_interno','ingresos'),
('empresarial_interno','inventario'),
('empresarial_interno','presupuesto_contable'),
('empresarial_interno','proyectos'),
('empresarial_interno','reportes'),
('empresarial_interno','rrhh'),
('profesional','bancos'),
('profesional','compras'),
('profesional','configuracion'),
('profesional','contabilidad'),
('profesional','cotizaciones'),
('profesional','crm'),
('profesional','cxc'),
('profesional','cxp'),
('profesional','gastos'),
('profesional','ingresos'),
('profesional','inventario'),
('profesional','presupuesto_contable'),
('profesional','proyectos'),
('profesional','reportes');
create view erp_saas.modulos_vigentes with (security_invoker=true) as
select e.id as empresa_id,s.id as suscripcion_id,s.plan_codigo,pm.modulo_codigo
from erp_saas.empresas e join erp_saas.suscripciones s on s.empresa_id=e.id join erp_saas.plan_modulos pm on pm.plan_codigo=s.plan_codigo join erp_saas.modulos m on m.codigo=pm.modulo_codigo
where e.activa and s.estado in ('activa','prueba') and s.inicio_periodo <= now() and s.fin_periodo > now() and m.habilitado;
revoke all on erp_saas.modulos_vigentes from public,anon,authenticated;
comment on view erp_saas.modulos_vigentes is 'Catalogo de elegibilidad de suscripcion para pruebas; no expuesto al cliente ni conectado a las politicas operativas.';


update erp_saas.modulos set nombre='Cotizaciones generales' where codigo='cotizaciones';
insert into erp_saas.modulos(codigo,nombre,habilitado) values ('presupuestos_construccion','Presupuestos de construccion',true) on conflict(codigo) do nothing;
delete from erp_saas.plan_modulos where plan_codigo='basico' and modulo_codigo='proyectos';
insert into erp_saas.plan_modulos(plan_codigo,modulo_codigo) values ('profesional','presupuestos_construccion'),('empresarial','presupuestos_construccion'),('empresarial_interno','presupuestos_construccion') on conflict do nothing;
do $$ begin
if exists(select 1 from erp_saas.plan_modulos where plan_codigo='basico' and modulo_codigo in ('proyectos','presupuestos_construccion','rrhh')) then raise exception 'Restriccion de plan basico no satisfecha'; end if;
if exists(select 1 from erp_saas.plan_modulos where plan_codigo='profesional' and modulo_codigo='rrhh') then raise exception 'Planilla no debe estar en profesional'; end if;
if (select count(*) from erp_saas.plan_modulos where plan_codigo='empresarial' and modulo_codigo in ('proyectos','presupuestos_construccion','rrhh'))<>3 then raise exception 'Asignacion avanzada incompleta'; end if;
end $$;

GRANT USAGE ON SCHEMA erp_saas,erp_multi TO authenticated;
GRANT SELECT ON erp_saas.empresas,erp_saas.membresias,erp_saas.roles_catalogo TO authenticated;
GRANT SELECT ON ALL TABLES IN SCHEMA erp_multi TO authenticated;
DO $grant$ DECLARE t record;BEGIN FOR t IN SELECT tablename FROM pg_tables WHERE schemaname='erp_multi' AND tablename NOT IN ('auditoria_operaciones','dashboard_preferencias','dashboard_contable_preferencias') LOOP EXECUTE format('GRANT INSERT,UPDATE ON erp_multi.%I TO authenticated',t.tablename); IF t.tablename NOT IN ('diario_contable','diario_partidas','cierres_contables') THEN EXECUTE format('GRANT DELETE ON erp_multi.%I TO authenticated',t.tablename); END IF; END LOOP; END $grant$;
GRANT INSERT,UPDATE ON erp_multi.dashboard_preferencias,erp_multi.dashboard_contable_preferencias TO authenticated;
GRANT EXECUTE ON FUNCTION erp_multi.es_admin_empresa(uuid),erp_multi.erp_mi_contexto_rol(uuid),erp_multi.erp_nomina_acceso(uuid),erp_multi.erp_sync_cas(text,uuid,uuid,jsonb),erp_multi.erp_sync_nomina_cas(uuid,uuid,jsonb),erp_multi.erp_backup_snapshot(uuid,uuid),erp_multi.erp_validar_nomina_vinculos(uuid,text) TO authenticated;

-- Domus Terra | fase inicial de superadministración.


create schema erp_control;
revoke all on schema erp_control from public, anon, authenticated;
grant usage on schema erp_control to authenticated;
create table erp_control.operadores (
 usuario_id uuid primary key references auth.users(id) on delete restrict,
 activo boolean not null default true,
 creado_en timestamptz not null default now()
);
create table erp_control.auditoria (
 id bigint generated always as identity primary key,
 actor uuid not null,
 accion text not null,
 objetivo text not null,
 antes jsonb not null,
 despues jsonb not null,
 creado_en timestamptz not null default now()
);
alter table erp_control.operadores enable row level security;
alter table erp_control.auditoria enable row level security;
revoke all on all tables in schema erp_control from public, anon, authenticated;
revoke all on all sequences in schema erp_control from public, anon, authenticated;

create function erp_control.assert_operador() returns uuid
language plpgsql stable security definer set search_path = '' as $$
declare actor uuid := auth.uid();
begin
 if actor is null or coalesce(auth.jwt()->>'aal','') <> 'aal2'
 or not exists(select 1 from erp_control.operadores o where o.usuario_id=actor and o.activo)
 or not exists(select 1 from auth.sessions s where s.user_id=actor and s.id::text=auth.jwt()->>'session_id' and (s.not_after is null or s.not_after>now()))
 then raise exception 'Acceso administrativo no autorizado' using errcode='42501'; end if;
 return actor;
end $$;
revoke all on function erp_control.assert_operador() from public, anon, authenticated;

create function erp_control.snapshot() returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
 perform erp_control.assert_operador();
 return jsonb_build_object(
 'fecha',now(),
 'resumen',jsonb_build_object(
 'empresas',(select count(*) from erp_saas.empresas),
 'empresas_activas',(select count(*) from erp_saas.empresas where activa),
 'usuarios',(select count(distinct usuario_id) from erp_saas.membresias),
 'membresias_activas',(select count(*) from erp_saas.membresias where activa),
 'suscripciones_activas',(select count(*) from erp_saas.suscripciones where estado='activa'),
 'usuarios_acceso_7d',(select count(*) from auth.users u where u.last_sign_in_at>=now()-interval '7 days' and exists(select 1 from erp_saas.membresias m where m.usuario_id=u.id))
 ),
 'empresas',coalesce((select jsonb_agg(to_jsonb(x) order by x.nombre) from (
 select e.id,e.nombre,e.activa,e.creada_en,
 (select count(*) from erp_saas.membresias m where m.empresa_id=e.id and m.activa) as miembros_activos,
 (select max(u.last_sign_in_at) from erp_saas.membresias m join auth.users u on u.id=m.usuario_id where m.empresa_id=e.id and m.activa) as ultimo_acceso_miembro,
 (select count(*) from erp_multi.cotizaciones q where q.empresa_id=e.id) as cotizaciones,
 (select count(*) from erp_multi.diario_contable d where d.empresa_id=e.id) as asientos
 from erp_saas.empresas e order by e.nombre,e.id limit 500) x),'[]'::jsonb),
 'usuarios',coalesce((select jsonb_agg(to_jsonb(x) order by x.email,x.empresa) from (
 select m.empresa_id,e.nombre as empresa,m.usuario_id,u.email,m.rol,m.activa,u.last_sign_in_at,
 exists(select 1 from auth.mfa_factors f where f.user_id=u.id and f.status::text='verified') as mfa
 from erp_saas.membresias m join erp_saas.empresas e on e.id=m.empresa_id join auth.users u on u.id=m.usuario_id
 order by u.email,e.nombre,m.empresa_id limit 1000) x),'[]'::jsonb),
 'planes',coalesce((select jsonb_agg(to_jsonb(x) order by x.nombre) from (
 select p.codigo,p.nombre,p.precio_mensual,p.moneda,p.publicado,
 (select count(*) from erp_saas.suscripciones s where s.plan_codigo=p.codigo and s.estado='activa') as activas,
 coalesce((select jsonb_agg(pm.modulo_codigo order by pm.modulo_codigo) from erp_saas.plan_modulos pm where pm.plan_codigo=p.codigo),'[]'::jsonb) as modulos
 from erp_saas.planes p) x),'[]'::jsonb),
 'suscripciones',coalesce((select jsonb_agg(to_jsonb(x) order by x.empresa,x.inicio_periodo desc) from (
 select s.id,s.empresa_id,e.nombre as empresa,s.plan_codigo,s.estado,s.precio_mensual_acordado,s.moneda,s.inicio_periodo,s.fin_periodo
 from erp_saas.suscripciones s join erp_saas.empresas e on e.id=s.empresa_id order by s.inicio_periodo desc,s.id limit 1000) x),'[]'::jsonb),
 'ingresos_recurrentes_teoricos',coalesce((select jsonb_agg(to_jsonb(x)) from (
 select moneda,sum(precio_mensual_acordado) as importe from erp_saas.suscripciones where estado='activa' group by moneda) x),'[]'::jsonb),
 'auditoria',coalesce((select jsonb_agg(to_jsonb(x) order by x.id desc) from (select id,actor,accion,objetivo,creado_en from erp_control.auditoria order by id desc limit 50) x),'[]'::jsonb)
 );
end $$;
revoke all on function erp_control.snapshot() from public, anon, authenticated;
grant execute on function erp_control.snapshot() to authenticated;

-- Operaciones limitadas, reversibles, con control optimista de la versión y auditoría.
-- No existe ningún RPC para autoasignarse operador ni para consultar documentos de clientes.
create function erp_control.cambiar(p_accion text,p_objetivo uuid,p_empresa uuid,p_esperado jsonb,p_nuevo jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare actor uuid := erp_control.assert_operador(); anterior jsonb; posterior jsonb;
begin
 if p_objetivo is null or jsonb_typeof(p_esperado) is distinct from 'object' or jsonb_typeof(p_nuevo) is distinct from 'object' then raise exception 'Solicitud inválida' using errcode='22023'; end if;
 case p_accion
 when 'empresa_activa' then
   if p_empresa is not null or jsonb_typeof(p_nuevo->'activa') is distinct from 'boolean' then raise exception 'Estado inválido'; end if;
   select jsonb_build_object('activa',e.activa) into anterior from erp_saas.empresas e where e.id=p_objetivo for update;
   if anterior is distinct from p_esperado then raise exception 'Registro cambió; actualice el panel' using errcode='40001'; end if;
   update erp_saas.empresas set activa=(p_nuevo->>'activa')::boolean where id=p_objetivo returning jsonb_build_object('activa',activa) into posterior;
 when 'membresia_activa' then
   if p_empresa is null or jsonb_typeof(p_nuevo->'activa') is distinct from 'boolean' then raise exception 'Estado inválido'; end if;
   select jsonb_build_object('activa',m.activa) into anterior from erp_saas.membresias m where m.empresa_id=p_empresa and m.usuario_id=p_objetivo for update;
   if anterior is distinct from p_esperado then raise exception 'Registro cambió; actualice el panel' using errcode='40001'; end if;
   update erp_saas.membresias set activa=(p_nuevo->>'activa')::boolean where empresa_id=p_empresa and usuario_id=p_objetivo returning jsonb_build_object('activa',activa) into posterior;
 when 'suscripcion_plan' then
   if p_empresa is null or jsonb_typeof(p_nuevo->'plan_codigo') is distinct from 'string' or jsonb_typeof(p_nuevo->'precio') is distinct from 'number'
      or (p_nuevo->>'precio')::numeric<0 or (p_nuevo->>'precio')::numeric>1000000 then raise exception 'Plan o precio inválido'; end if;
   select jsonb_build_object('plan_codigo',s.plan_codigo,'precio',s.precio_mensual_acordado,'moneda',s.moneda,'estado',s.estado) into anterior
    from erp_saas.suscripciones s where s.id=p_objetivo and s.empresa_id=p_empresa for update;
   if anterior is distinct from p_esperado then raise exception 'Registro cambió; actualice el panel' using errcode='40001'; end if;
   if anterior->>'estado'<>'activa' or not exists(select 1 from erp_saas.planes p where p.codigo=p_nuevo->>'plan_codigo' and p.publicado and p.moneda=anterior->>'moneda') then raise exception 'Plan no disponible o suscripción no activa'; end if;
   update erp_saas.suscripciones set plan_codigo=p_nuevo->>'plan_codigo',precio_mensual_acordado=(p_nuevo->>'precio')::numeric
   where id=p_objetivo and empresa_id=p_empresa returning jsonb_build_object('plan_codigo',plan_codigo,'precio',precio_mensual_acordado,'moneda',moneda,'estado',estado) into posterior;
 else raise exception 'Operación no autorizada' using errcode='42501';
 end case;
 if anterior is null or posterior is null then raise exception 'Registro inexistente'; end if;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues)
 values(actor,p_accion,case when p_empresa is null then p_objetivo::text else p_empresa::text||'/'||p_objetivo::text end,anterior,posterior);
 return posterior;
end $$;
revoke all on function erp_control.cambiar(text,uuid,uuid,jsonb,jsonb) from public, anon, authenticated;
grant execute on function erp_control.cambiar(text,uuid,uuid,jsonb,jsonb) to authenticated;

-- Solo wrappers SECURITY INVOKER expuestos al Data API. Los definer quedan en esquema privado.
create function public.erp_admin_snapshot() returns jsonb
language sql security invoker set search_path = '' as $$ select erp_control.snapshot(); $$;
create function public.erp_admin_cambiar(p_accion text,p_objetivo uuid,p_empresa uuid,p_esperado jsonb,p_nuevo jsonb) returns jsonb
language sql security invoker set search_path = '' as $$ select erp_control.cambiar(p_accion,p_objetivo,p_empresa,p_esperado,p_nuevo); $$;
revoke all on function public.erp_admin_snapshot() from public,anon,authenticated;
revoke all on function public.erp_admin_cambiar(text,uuid,uuid,jsonb,jsonb) from public,anon,authenticated;
grant execute on function public.erp_admin_snapshot() to authenticated;
grant execute on function public.erp_admin_cambiar(text,uuid,uuid,jsonb,jsonb) to authenticated;




-- Separate control-plane commands. Never create Auth users or handle passwords in SQL.
create function erp_control.usuario_confirmado(p_email text) returns uuid language plpgsql stable security definer set search_path='' as $$
declare u uuid;
begin
 perform erp_control.assert_operador();
 if p_email is null or length(btrim(p_email))>254 or length(btrim(p_email))<3 then raise exception 'Correo inválido';end if;
 select id into strict u from auth.users where lower(email)=lower(btrim(p_email)) and email_confirmed_at is not null and (banned_until is null or banned_until<=now());
 return u;
exception when no_data_found or too_many_rows then raise exception 'No hay una cuenta confirmada y habilitada con ese correo' using errcode='22023';
end $$;
revoke all on function erp_control.usuario_confirmado(text) from public,anon,authenticated;

create function erp_control.alta_empresa(p_empresa uuid,p_nombre text,p_email text,p_plan text,p_precio numeric,p_dias integer,p_estado text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare actor uuid:=erp_control.assert_operador(); u uuid; moneda_plan text; sub uuid; nombre text:=btrim(p_nombre); alta timestamptz:=now();
begin
 if p_empresa is null or nombre is null or length(nombre) not between 1 and 150 or nombre~'[[:cntrl:]]' or p_dias is null or p_dias not between 1 and 366 or p_precio is null or p_precio<0 or p_precio>1000000 or round(p_precio,2)<>p_precio or p_estado is null or p_estado not in ('prueba','activa') then raise exception 'Datos de alta inválidos' using errcode='22023';end if;
 u:=erp_control.usuario_confirmado(p_email);
 select moneda into moneda_plan from erp_saas.planes where codigo=p_plan and publicado;
 if moneda_plan is null then raise exception 'Plan no disponible' using errcode='22023';end if;
 if not exists(select 1 from erp_saas.roles_catalogo where clave='admin' and habilitado) then raise exception 'Rol administrador no disponible';end if;
 perform pg_advisory_xact_lock(hashtextextended(lower(nombre),94231));
 if exists(select 1 from erp_saas.empresas e where lower(btrim(e.nombre))=lower(nombre)) then raise exception 'Ya existe una empresa con ese nombre' using errcode='23505';end if;
 insert into erp_saas.empresas(id,nombre,activa) values(p_empresa,nombre,true);
 insert into public.identidad_empresa(empresa_id,datos) values(p_empresa,jsonb_build_object('nombreEmpresa',nombre,'razonSocial',nombre));
 insert into erp_saas.membresias(empresa_id,usuario_id,rol,activa) values(p_empresa,u,'admin',true);
 insert into erp_saas.suscripciones(empresa_id,plan_codigo,estado,precio_mensual_acordado,moneda,inicio_periodo,fin_periodo)
 values(p_empresa,p_plan,p_estado,p_precio,moneda_plan,alta,alta+make_interval(days=>p_dias)) returning id into sub;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(actor,'alta_empresa',p_empresa::text,'{}',jsonb_build_object('usuario_id',u,'suscripcion_id',sub,'plan',p_plan,'estado',p_estado));
 return jsonb_build_object('empresa_id',p_empresa,'usuario_id',u,'suscripcion_id',sub);
end $$;
revoke all on function erp_control.alta_empresa(uuid,text,text,text,numeric,integer,text) from public,anon,authenticated;
grant execute on function erp_control.alta_empresa(uuid,text,text,text,numeric,integer,text) to authenticated;

create function erp_control.vincular_usuario(p_empresa uuid,p_email text) returns jsonb language plpgsql security definer set search_path='' as $$
declare actor uuid:=erp_control.assert_operador();u uuid; e boolean;
begin
 u:=erp_control.usuario_confirmado(p_email);
 select activa into e from erp_saas.empresas where id=p_empresa for update;
 if e is distinct from true then raise exception 'Empresa inexistente o suspendida' using errcode='22023';end if;
 if not exists(select 1 from erp_saas.roles_catalogo where clave='admin' and habilitado) then raise exception 'Rol administrador no disponible';end if;
 insert into erp_saas.membresias(empresa_id,usuario_id,rol,activa) values(p_empresa,u,'admin',true);
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(actor,'vincular_usuario',p_empresa::text||'/'||u::text,'{}','{"rol":"admin","activa":true}');
 return jsonb_build_object('empresa_id',p_empresa,'usuario_id',u,'rol','admin');
end $$;
revoke all on function erp_control.vincular_usuario(uuid,text) from public,anon,authenticated;
grant execute on function erp_control.vincular_usuario(uuid,text) to authenticated;

create function erp_control.renovar(p_empresa uuid,p_suscripcion uuid,p_estado text,p_fin timestamptz,p_dias integer) returns jsonb
language plpgsql security definer set search_path='' as $$
declare actor uuid:=erp_control.assert_operador(); s erp_saas.suscripciones%rowtype; anterior jsonb; posterior jsonb; nuevo_fin timestamptz;
begin
 if p_dias is null or p_dias not between 1 and 366 then raise exception 'Periodo inválido';end if;
 select * into s from erp_saas.suscripciones where id=p_suscripcion and empresa_id=p_empresa for update;
 if not found or s.estado is distinct from p_estado or s.fin_periodo is distinct from p_fin then raise exception 'Registro cambió; actualice el panel' using errcode='40001';end if;
 if s.estado not in ('activa','prueba','vencida') then raise exception 'Suscripción no renovable' using errcode='22023';end if;
 anterior:=jsonb_build_object('estado',s.estado,'fin_periodo',s.fin_periodo);
 nuevo_fin:=greatest(coalesce(s.fin_periodo,now()),now())+make_interval(days=>p_dias);
 update erp_saas.suscripciones set estado='activa',inicio_periodo=coalesce(inicio_periodo,now()),fin_periodo=nuevo_fin where id=s.id and empresa_id=p_empresa returning jsonb_build_object('estado',estado,'fin_periodo',fin_periodo) into posterior;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(actor,'renovar_suscripcion',p_empresa::text||'/'||s.id::text,anterior,posterior);
 return posterior;
end $$;
revoke all on function erp_control.renovar(uuid,uuid,text,timestamptz,integer) from public,anon,authenticated;
grant execute on function erp_control.renovar(uuid,uuid,text,timestamptz,integer) to authenticated;

-- Telemetry: one row per company/member/day, without IP, document content or passwords.
create table erp_control.actividad_diaria(
 empresa_id uuid not null references erp_saas.empresas(id),
 usuario_id uuid not null references auth.users(id),
 dia date not null,
 ultimo_en timestamptz not null,
 primary key (empresa_id,usuario_id,dia)
);
create index actividad_diaria_dia on erp_control.actividad_diaria(dia);
create index actividad_diaria_ultimo on erp_control.actividad_diaria(ultimo_en);
alter table erp_control.actividad_diaria enable row level security;
revoke all on erp_control.actividad_diaria from public,anon,authenticated;

create function erp_control.ping(p_empresa uuid) returns boolean language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid(); t timestamptz:=now();
begin
 if actor is null or coalesce(auth.jwt()->>'aal','')<>'aal2'
 or not exists(select 1 from auth.sessions s where s.user_id=actor and s.id::text=auth.jwt()->>'session_id' and(s.not_after is null or s.not_after>t))
 or not exists(select 1 from erp_saas.membresias m join erp_saas.empresas e on e.id=m.empresa_id join erp_saas.roles_catalogo r on r.clave=m.rol where m.empresa_id=p_empresa and m.usuario_id=actor and m.activa and e.activa and m.rol='admin' and r.habilitado)
 then raise exception 'Actividad no autorizada' using errcode='42501';end if;
 insert into erp_control.actividad_diaria(empresa_id,usuario_id,dia,ultimo_en)
 values(p_empresa,actor,(t at time zone 'America/Guatemala')::date,t)
 on conflict(empresa_id,usuario_id,dia) do update set ultimo_en=excluded.ultimo_en
 where erp_control.actividad_diaria.ultimo_en<excluded.ultimo_en-interval '1 minute';
 return true;
end $$;
revoke all on function erp_control.ping(uuid) from public,anon,authenticated;
grant execute on function erp_control.ping(uuid) to authenticated;

create function erp_control.metricas() returns jsonb language plpgsql security definer set search_path='' as $$
begin
 perform erp_control.assert_operador();
 return jsonb_build_object(
 'usuarios_recientes',(select count(distinct a.usuario_id) from erp_control.actividad_diaria a join erp_saas.membresias m on m.usuario_id=a.usuario_id and m.empresa_id=a.empresa_id join erp_saas.empresas e on e.id=a.empresa_id where a.ultimo_en>=now()-interval '10 minutes' and e.activa and m.activa),
 'empresas_recientes',(select count(distinct a.empresa_id) from erp_control.actividad_diaria a join erp_saas.membresias m on m.usuario_id=a.usuario_id and m.empresa_id=a.empresa_id join erp_saas.empresas e on e.id=a.empresa_id where a.ultimo_en>=now()-interval '10 minutes' and e.activa and m.activa),
 'historico',coalesce((select jsonb_agg(to_jsonb(x) order by x.dia) from (select dia,count(distinct usuario_id) as usuarios,count(distinct empresa_id) as empresas from erp_control.actividad_diaria where dia>=(now() at time zone 'America/Guatemala')::date-29 group by dia) x),'[]'::jsonb),
 'db_bytes',pg_database_size(current_database()),
 'vencidas',(select count(*) from erp_saas.suscripciones where estado in ('activa','prueba','vencida') and fin_periodo<=now()),
 'por_vencer_7d',(select count(*) from erp_saas.suscripciones where estado in ('activa','prueba') and fin_periodo>now() and fin_periodo<=now()+interval '7 days'));
end $$;
revoke all on function erp_control.metricas() from public,anon,authenticated;
grant execute on function erp_control.metricas() to authenticated;

create function public.erp_admin_alta_empresa(p_empresa uuid,p_nombre text,p_email text,p_plan text,p_precio numeric,p_dias integer,p_estado text) returns jsonb language sql security invoker set search_path='' as $$ select erp_control.alta_empresa(p_empresa,p_nombre,p_email,p_plan,p_precio,p_dias,p_estado); $$;
create function public.erp_admin_vincular(p_empresa uuid,p_email text) returns jsonb language sql security invoker set search_path='' as $$ select erp_control.vincular_usuario(p_empresa,p_email); $$;
create function public.erp_admin_renovar(p_empresa uuid,p_suscripcion uuid,p_estado text,p_fin timestamptz,p_dias integer) returns jsonb language sql security invoker set search_path='' as $$ select erp_control.renovar(p_empresa,p_suscripcion,p_estado,p_fin,p_dias); $$;
create function public.erp_admin_metricas() returns jsonb language sql security invoker set search_path='' as $$ select erp_control.metricas(); $$;
create function public.erp_actividad_ping(p_empresa uuid) returns boolean language sql security invoker set search_path='' as $$ select erp_control.ping(p_empresa); $$;
revoke all on function public.erp_admin_alta_empresa(uuid,text,text,text,numeric,integer,text),public.erp_admin_vincular(uuid,text),public.erp_admin_renovar(uuid,uuid,text,timestamptz,integer),public.erp_admin_metricas(),public.erp_actividad_ping(uuid) from public,anon,authenticated;
grant execute on function public.erp_admin_alta_empresa(uuid,text,text,text,numeric,integer,text),public.erp_admin_vincular(uuid,text),public.erp_admin_renovar(uuid,uuid,text,timestamptz,integer),public.erp_admin_metricas(),public.erp_actividad_ping(uuid) to authenticated;


create or replace function erp_control.alta_empresa(p_empresa uuid,p_nombre text,p_email text,p_plan text,p_precio numeric,p_dias integer,p_estado text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare actor uuid:=erp_control.assert_operador(); u uuid; moneda_plan text; sub uuid; v_nombre text:=btrim(p_nombre); alta timestamptz:=now();
begin
 if p_empresa is null or v_nombre is null or length(v_nombre) not between 1 and 150 or v_nombre~'[[:cntrl:]]' or p_dias is null or p_dias not between 1 and 366 or p_precio is null or p_precio<0 or p_precio>1000000 or round(p_precio,2)<>p_precio or p_estado is null or p_estado not in ('prueba','activa') then raise exception 'Datos de alta inválidos' using errcode='22023';end if;
 u:=erp_control.usuario_confirmado(p_email);
 select moneda into moneda_plan from erp_saas.planes where codigo=p_plan and publicado;
 if moneda_plan is null then raise exception 'Plan no disponible' using errcode='22023';end if;
 if not exists(select 1 from erp_saas.roles_catalogo where clave='admin' and habilitado) then raise exception 'Rol administrador no disponible';end if;
 perform pg_advisory_xact_lock(hashtextextended(lower(v_nombre),94231));
 if exists(select 1 from erp_saas.empresas e where lower(btrim(e.nombre))=lower(v_nombre)) then raise exception 'Ya existe una empresa con ese nombre' using errcode='23505';end if;
 insert into erp_saas.empresas(id,nombre,activa) values(p_empresa,v_nombre,true);
 insert into public.identidad_empresa(empresa_id,datos) values(p_empresa,jsonb_build_object('nombreEmpresa',v_nombre,'razonSocial',v_nombre));
 insert into erp_saas.membresias(empresa_id,usuario_id,rol,activa) values(p_empresa,u,'admin',true);
 insert into erp_saas.suscripciones(empresa_id,plan_codigo,estado,precio_mensual_acordado,moneda,inicio_periodo,fin_periodo)
 values(p_empresa,p_plan,p_estado,p_precio,moneda_plan,alta,alta+make_interval(days=>p_dias)) returning id into sub;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(actor,'alta_empresa',p_empresa::text,'{}',jsonb_build_object('usuario_id',u,'suscripcion_id',sub,'plan',p_plan,'estado',p_estado));
 return jsonb_build_object('empresa_id',p_empresa,'usuario_id',u,'suscripcion_id',sub);
end $$;



alter table erp_saas.planes add column max_usuarios integer check(max_usuarios is null or max_usuarios between 1 and 100000);

-- A single transaction-level lock serializes rare commercial quota mutations.
-- Null means not configured/unlimited, so existing plans are not changed by default.
create function erp_control.cuota_membresia() returns trigger language plpgsql security definer set search_path='' as $$
declare lim integer; cantidad bigint;
begin
 if not new.activa then return new;end if;
 if tg_op='UPDATE' and old.activa and old.empresa_id=new.empresa_id and old.usuario_id=new.usuario_id then return new;end if;
 perform pg_advisory_xact_lock(985174321);
 select min(p.max_usuarios) into lim from erp_saas.suscripciones s join erp_saas.planes p on p.codigo=s.plan_codigo where s.empresa_id=new.empresa_id and s.estado in ('activa','prueba');
 if lim is null then return new;end if;
 select count(*) into cantidad from erp_saas.membresias m where m.empresa_id=new.empresa_id and m.activa and m.usuario_id<>new.usuario_id;
 if cantidad>=lim then raise exception 'Límite de usuarios del plan alcanzado' using errcode='23514';end if;
 return new;
end $$;
revoke all on function erp_control.cuota_membresia() from public,anon,authenticated;
create trigger dt_cuota_membresia before insert or update of activa,empresa_id,usuario_id on erp_saas.membresias for each row execute function erp_control.cuota_membresia();

create function erp_control.cuota_suscripcion() returns trigger language plpgsql security definer set search_path='' as $$
declare lim integer;
begin
 if new.estado not in ('activa','prueba') then return new;end if;
 perform pg_advisory_xact_lock(985174321);
 select max_usuarios into lim from erp_saas.planes where codigo=new.plan_codigo;
 if lim is not null and (select count(*) from erp_saas.membresias where empresa_id=new.empresa_id and activa)>lim then raise exception 'El plan no admite la cantidad de usuarios activos' using errcode='23514';end if;
 return new;
end $$;
revoke all on function erp_control.cuota_suscripcion() from public,anon,authenticated;
create trigger dt_cuota_suscripcion before insert or update of plan_codigo,estado,empresa_id on erp_saas.suscripciones for each row execute function erp_control.cuota_suscripcion();

create function erp_control.cuota_plan() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if new.max_usuarios is null or new.max_usuarios is not distinct from old.max_usuarios then return new;end if;
 perform pg_advisory_xact_lock(985174321);
 if exists(select 1 from erp_saas.suscripciones s where s.plan_codigo=new.codigo and s.estado in ('activa','prueba') and (select count(*) from erp_saas.membresias m where m.empresa_id=s.empresa_id and m.activa)>new.max_usuarios) then raise exception 'Hay empresas que exceden el límite propuesto' using errcode='23514';end if;
 return new;
end $$;
revoke all on function erp_control.cuota_plan() from public,anon,authenticated;
create trigger dt_cuota_plan before update of max_usuarios on erp_saas.planes for each row execute function erp_control.cuota_plan();

create function erp_control.limite_plan(p_plan text,p_esperado integer,p_limite integer) returns jsonb language plpgsql security definer set search_path='' as $$
declare actor uuid:=erp_control.assert_operador(); anterior integer; posterior integer;
begin
 if p_limite is not null and p_limite not between 1 and 100000 then raise exception 'Límite inválido';end if;
 perform pg_advisory_xact_lock(985174321);
 select max_usuarios into anterior from erp_saas.planes where codigo=p_plan for update;
 if not found or anterior is distinct from p_esperado then raise exception 'Registro cambió; actualice el panel' using errcode='40001';end if;
 update erp_saas.planes set max_usuarios=p_limite where codigo=p_plan returning max_usuarios into posterior;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(actor,'limite_plan',p_plan,jsonb_build_object('max_usuarios',anterior),jsonb_build_object('max_usuarios',posterior));
 return jsonb_build_object('max_usuarios',posterior);
end $$;
revoke all on function erp_control.limite_plan(text,integer,integer) from public,anon,authenticated;
grant execute on function erp_control.limite_plan(text,integer,integer) to authenticated;
create function erp_control.limites() returns jsonb language plpgsql security definer set search_path='' as $$
begin perform erp_control.assert_operador();return coalesce((select jsonb_agg(jsonb_build_object('codigo',codigo,'max_usuarios',max_usuarios)) from erp_saas.planes),'[]'::jsonb);end $$;
revoke all on function erp_control.limites() from public,anon,authenticated;
grant execute on function erp_control.limites() to authenticated;
create function public.erp_admin_limite_plan(p_plan text,p_esperado integer,p_limite integer) returns jsonb language sql security invoker set search_path='' as $$ select erp_control.limite_plan(p_plan,p_esperado,p_limite); $$;
create function public.erp_admin_limites() returns jsonb language sql security invoker set search_path='' as $$ select erp_control.limites(); $$;
revoke all on function public.erp_admin_limite_plan(text,integer,integer),public.erp_admin_limites() from public,anon,authenticated;
grant execute on function public.erp_admin_limite_plan(text,integer,integer),public.erp_admin_limites() to authenticated;



-- Plan context is independent of tenant membership; the latter remains mandatory.
create function erp_control.plan_contexto(p_empresa uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare actor uuid:=auth.uid(); sub record; mods text[];
begin
 if actor is null or coalesce(auth.jwt()->>'aal','')<>'aal2' or not exists(select 1 from auth.sessions s where s.user_id=actor and s.id::text=auth.jwt()->>'session_id' and (s.not_after is null or s.not_after>now())) or not erp_multi.es_admin_empresa(p_empresa) then raise exception 'Empresa no autorizada' using errcode='42501';end if;
 select s.plan_codigo,s.estado,s.fin_periodo into sub from erp_saas.suscripciones s where s.empresa_id=p_empresa and s.estado in ('activa','prueba') and s.inicio_periodo<=now() and s.fin_periodo>now() order by s.fin_periodo desc,s.id limit 1;
 if not found then return jsonb_build_object('empresa_id',p_empresa,'vigente',false,'plan',null,'fin',null,'modulos','[]'::jsonb);end if;
 select coalesce(array_agg(pm.modulo_codigo order by pm.modulo_codigo),'{}'::text[]) into mods from erp_saas.plan_modulos pm join erp_saas.modulos m on m.codigo=pm.modulo_codigo and m.habilitado where pm.plan_codigo=sub.plan_codigo;
 return jsonb_build_object('empresa_id',p_empresa,'vigente',true,'plan',sub.plan_codigo,'fin',sub.fin_periodo,'modulos',to_jsonb(mods));
end $$;
revoke all on function erp_control.plan_contexto(uuid) from public,anon,authenticated;
grant execute on function erp_control.plan_contexto(uuid) to authenticated;
create function public.erp_plan_contexto(p_empresa uuid) returns jsonb
language sql stable security invoker set search_path='' as $$select erp_control.plan_contexto(p_empresa)$$;
revoke all on function public.erp_plan_contexto(uuid) from public,anon,authenticated;
grant execute on function public.erp_plan_contexto(uuid) to authenticated;

-- Only data mutations are gated. Existing tenant-scoped reads and recovery remain intact.
-- Shared accounting/payment primitives are intentionally allowed by their dependent modules.
create function erp_control.exigir_modulo() returns trigger
language plpgsql security definer set search_path='' as $$
declare empresa uuid; ctx jsonb; permitido boolean;
begin
 -- Trusted database maintenance has no Auth JWT. The existing RLS still denies anonymous users.
 if auth.uid() is null then if tg_op='DELETE' then return old;else return new;end if;end if;
 empresa:=case when tg_op='DELETE' then old.empresa_id else new.empresa_id end;
 ctx:=erp_control.plan_contexto(empresa);
 if not (ctx->>'vigente')::boolean then raise exception 'Suscripción sin vigencia: escritura no autorizada' using errcode='42501';end if;
 select exists(select 1 from jsonb_array_elements_text(ctx->'modulos') as m(codigo) where codigo=any(string_to_array(tg_argv[0],','))) into permitido;
 if not permitido then raise exception 'Módulo no incluido en el plan contratado' using errcode='42501';end if;
 if tg_op='DELETE' then return old;else return new;end if;
end $$;
revoke all on function erp_control.exigir_modulo() from public,anon,authenticated;
create trigger dt_plan_modulo before insert or update or delete on erp_multi.clientes for each row execute function erp_control.exigir_modulo('crm,cotizaciones,ingresos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.contactos for each row execute function erp_control.exigir_modulo('crm');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.crm_leads for each row execute function erp_control.exigir_modulo('crm');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.seguimiento for each row execute function erp_control.exigir_modulo('crm');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.cotizaciones for each row execute function erp_control.exigir_modulo('cotizaciones');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.proveedores for each row execute function erp_control.exigir_modulo('compras,gastos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.ordenes_compra for each row execute function erp_control.exigir_modulo('compras');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.proyectos for each row execute function erp_control.exigir_modulo('proyectos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.bitacora_obra for each row execute function erp_control.exigir_modulo('proyectos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.ordenes_cambio for each row execute function erp_control.exigir_modulo('proyectos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.fianzas for each row execute function erp_control.exigir_modulo('proyectos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.licencias_proyecto for each row execute function erp_control.exigir_modulo('proyectos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.pendientes_entrega for each row execute function erp_control.exigir_modulo('proyectos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.horas_maquina for each row execute function erp_control.exigir_modulo('proyectos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.traslados for each row execute function erp_control.exigir_modulo('proyectos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.centros_costo for each row execute function erp_control.exigir_modulo('proyectos,contabilidad,gastos,ingresos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.presupuestos for each row execute function erp_control.exigir_modulo('presupuestos_construccion');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.presupuesto_items for each row execute function erp_control.exigir_modulo('presupuestos_construccion');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.materiales for each row execute function erp_control.exigir_modulo('proyectos,inventario');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.articulos_inv for each row execute function erp_control.exigir_modulo('inventario');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.movimientos_inventario for each row execute function erp_control.exigir_modulo('inventario');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.gastos for each row execute function erp_control.exigir_modulo('gastos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.ingresos for each row execute function erp_control.exigir_modulo('ingresos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.cxc for each row execute function erp_control.exigir_modulo('cxc,ingresos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.cxp for each row execute function erp_control.exigir_modulo('cxp,gastos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.pagos_cxp for each row execute function erp_control.exigir_modulo('cxp,gastos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.cuentas_bancarias for each row execute function erp_control.exigir_modulo('bancos,gastos,ingresos,cxc,cxp,rrhh');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.movimientos_bancarios for each row execute function erp_control.exigir_modulo('bancos,gastos,ingresos,cxc,cxp,rrhh');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.cuentas_contables for each row execute function erp_control.exigir_modulo('contabilidad,gastos,ingresos,bancos,inventario,rrhh,activos_fijos,cxc,cxp');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.diario_contable for each row execute function erp_control.exigir_modulo('contabilidad,gastos,ingresos,bancos,inventario,rrhh,activos_fijos,cxc,cxp');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.diario_partidas for each row execute function erp_control.exigir_modulo('contabilidad,gastos,ingresos,bancos,inventario,rrhh,activos_fijos,cxc,cxp');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.retenciones for each row execute function erp_control.exigir_modulo('contabilidad,gastos,ingresos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.cierres_contables for each row execute function erp_control.exigir_modulo('contabilidad');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.presupuesto_contable for each row execute function erp_control.exigir_modulo('presupuesto_contable');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.activos_fijos for each row execute function erp_control.exigir_modulo('activos_fijos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.mantenimientos for each row execute function erp_control.exigir_modulo('activos_fijos');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.empleados for each row execute function erp_control.exigir_modulo('rrhh');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.planillas for each row execute function erp_control.exigir_modulo('rrhh');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.planilla_empleados for each row execute function erp_control.exigir_modulo('rrhh');
create trigger dt_plan_modulo before insert or update or delete on erp_multi.vacaciones for each row execute function erp_control.exigir_modulo('rrhh');




-- La lectura usa el plan vigente o, al vencer, el último plan de la propia empresa.
create function erp_control.puede_leer_modulos(p_empresa uuid,p_modulos text[])
returns boolean language plpgsql stable security definer set search_path='' as $$
declare actor uuid:=auth.uid(); plan text;
begin
 if actor is null or coalesce(auth.jwt()->>'aal','')<>'aal2' or not exists(select 1 from auth.sessions s where s.user_id=actor and s.id::text=auth.jwt()->>'session_id' and (s.not_after is null or s.not_after>now())) or not erp_multi.es_admin_empresa(p_empresa) then return false;end if;
 select s.plan_codigo into plan from erp_saas.suscripciones s where s.empresa_id=p_empresa and s.inicio_periodo<=now() order by (s.estado in ('activa','prueba') and s.fin_periodo>now()) desc,s.inicio_periodo desc,s.fin_periodo desc,s.id limit 1;
 if not found then return false;end if;
 return exists(select 1 from erp_saas.plan_modulos pm join erp_saas.modulos m on m.codigo=pm.modulo_codigo and m.habilitado where pm.plan_codigo=plan and pm.modulo_codigo=any(p_modulos));
end $$;
revoke all on function erp_control.puede_leer_modulos(uuid,text[]) from public,anon,authenticated;
grant execute on function erp_control.puede_leer_modulos(uuid,text[]) to authenticated;
create policy dt_plan_lectura on erp_multi.clientes as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['crm','cotizaciones','ingresos']));
create policy dt_plan_lectura on erp_multi.contactos as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['crm']));
create policy dt_plan_lectura on erp_multi.crm_leads as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['crm']));
create policy dt_plan_lectura on erp_multi.seguimiento as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['crm']));
create policy dt_plan_lectura on erp_multi.cotizaciones as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['cotizaciones']));
create policy dt_plan_lectura on erp_multi.proveedores as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['compras','gastos']));
create policy dt_plan_lectura on erp_multi.ordenes_compra as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['compras']));
create policy dt_plan_lectura on erp_multi.proyectos as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['proyectos']));
create policy dt_plan_lectura on erp_multi.bitacora_obra as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['proyectos']));
create policy dt_plan_lectura on erp_multi.ordenes_cambio as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['proyectos']));
create policy dt_plan_lectura on erp_multi.fianzas as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['proyectos']));
create policy dt_plan_lectura on erp_multi.licencias_proyecto as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['proyectos']));
create policy dt_plan_lectura on erp_multi.pendientes_entrega as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['proyectos']));
create policy dt_plan_lectura on erp_multi.horas_maquina as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['proyectos']));
create policy dt_plan_lectura on erp_multi.traslados as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['proyectos']));
create policy dt_plan_lectura on erp_multi.centros_costo as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['proyectos','contabilidad','gastos','ingresos']));
create policy dt_plan_lectura on erp_multi.presupuestos as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['presupuestos_construccion']));
create policy dt_plan_lectura on erp_multi.presupuesto_items as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['presupuestos_construccion']));
create policy dt_plan_lectura on erp_multi.materiales as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['proyectos','inventario']));
create policy dt_plan_lectura on erp_multi.articulos_inv as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['inventario']));
create policy dt_plan_lectura on erp_multi.movimientos_inventario as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['inventario']));
create policy dt_plan_lectura on erp_multi.gastos as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['gastos']));
create policy dt_plan_lectura on erp_multi.ingresos as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['ingresos']));
create policy dt_plan_lectura on erp_multi.cxc as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['cxc','ingresos']));
create policy dt_plan_lectura on erp_multi.cxp as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['cxp','gastos']));
create policy dt_plan_lectura on erp_multi.pagos_cxp as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['cxp','gastos']));
create policy dt_plan_lectura on erp_multi.cuentas_bancarias as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['bancos','gastos','ingresos','cxc','cxp','rrhh']));
create policy dt_plan_lectura on erp_multi.movimientos_bancarios as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['bancos','gastos','ingresos','cxc','cxp','rrhh']));
create policy dt_plan_lectura on erp_multi.cuentas_contables as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['contabilidad','gastos','ingresos','bancos','inventario','rrhh','activos_fijos','cxc','cxp']));
create policy dt_plan_lectura on erp_multi.diario_contable as restrictive for select to authenticated using ((erp_control.puede_leer_modulos(empresa_id,array['contabilidad','gastos','ingresos','bancos','inventario','rrhh','activos_fijos','cxc','cxp']) and (erp_control.puede_leer_modulos(empresa_id,array['contabilidad']) or (origen in ('gastos','pago-parcial-cxp') and erp_control.puede_leer_modulos(empresa_id,array['gastos'])) or (origen in ('ingreso','cobro') and erp_control.puede_leer_modulos(empresa_id,array['ingresos'])))));
create policy dt_plan_lectura on erp_multi.diario_partidas as restrictive for select to authenticated using ((erp_control.puede_leer_modulos(empresa_id,array['contabilidad','gastos','ingresos','bancos','inventario','rrhh','activos_fijos','cxc','cxp']) and exists(select 1 from erp_multi.diario_contable d where d.empresa_id=diario_partidas.empresa_id and d.id=diario_partidas.asiento_id)));
create policy dt_plan_lectura on erp_multi.retenciones as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['contabilidad','gastos','ingresos']));
create policy dt_plan_lectura on erp_multi.cierres_contables as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['contabilidad','gastos','ingresos','bancos','inventario','rrhh','activos_fijos','cxc','cxp']));
create policy dt_plan_lectura on erp_multi.presupuesto_contable as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['presupuesto_contable']));
create policy dt_plan_lectura on erp_multi.activos_fijos as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['activos_fijos']));
create policy dt_plan_lectura on erp_multi.mantenimientos as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['activos_fijos']));
create policy dt_plan_lectura on erp_multi.empleados as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['rrhh']));
create policy dt_plan_lectura on erp_multi.planillas as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['rrhh']));
create policy dt_plan_lectura on erp_multi.planilla_empleados as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['rrhh']));
create policy dt_plan_lectura on erp_multi.vacaciones as restrictive for select to authenticated using (erp_control.puede_leer_modulos(empresa_id,array['rrhh']));



-- Resolución inequívoca de una cuenta operativa de la misma empresa.
create function erp_control.codigo_cuenta(p_empresa uuid,p_ref text) returns text
language plpgsql stable security definer set search_path='' as $$
declare c text; n integer;
begin
 select count(*),min(codigo) into n,c from erp_multi.cuentas_contables where empresa_id=p_empresa and (id=p_ref or codigo=p_ref) and activa is distinct from false and grupo is distinct from true;
 if n<>1 then raise exception 'Cuenta contable no operativa' using errcode='42501';end if;return c;
end $$;
revoke all on function erp_control.codigo_cuenta(uuid,text) from public,anon,authenticated;
-- No se confía en origen o monto del cliente: se reconstruye la partida admisible a partir
-- de los documentos persistidos. Los IDs deterministas evitan duplicar una contabilización.
create function erp_control.validar_diario_automatico() returns trigger
language plpgsql security definer set search_path='' as $$
declare ctx jsonb; emp uuid; g erp_multi.gastos%rowtype; i erp_multi.ingresos%rowtype; p erp_multi.pagos_cxp%rowtype;
 src text; d text; c text; importe numeric; f date; cancelado boolean; ref text; j jsonb; cuenta_banco text; idbase text; otro text;
begin
 if auth.uid() is null then if tg_op='DELETE' then return old;else return new;end if;end if;
 emp:=case when tg_op='DELETE' then old.empresa_id else new.empresa_id end;
 ctx:=erp_control.plan_contexto(emp);
 if (ctx->'modulos')?'contabilidad' then if tg_op='DELETE' then return old;else return new;end if;end if;
 if tg_op='DELETE' then raise exception 'El plan no autoriza eliminar asientos' using errcode='42501';end if;
 if tg_op='UPDATE' and (new.id is distinct from old.id or new.origen is distinct from old.origen or new.cerrado is distinct from old.cerrado or (coalesce(old.anulado,false) and not coalesce(new.anulado,false))) then raise exception 'Asiento protegido' using errcode='42501';end if;
 if tg_op='INSERT' and coalesce(new.cerrado,false) then raise exception 'Asiento protegido' using errcode='42501';end if;
 j:=coalesce(new.datos_app,'{}'::jsonb);
 if new.origen='gastos' and (ctx->'modulos')?'gastos' then
  src:=j->>'gastoId';
  select * into g from erp_multi.gastos where empresa_id=emp and id=src for share;
  if not found or g.monto<=0 or coalesce(g.iva_monto,0)<0 or (coalesce(g.iva_monto,0)>0 and abs(coalesce(g.subtotal,0)+g.iva_monto-g.monto)>0.005) then raise exception 'Gasto de origen inválido' using errcode='42501';end if;
  f:=g.fecha;cancelado:=g.estado='anulado';ref:=g.numero_documento;
  c:=erp_control.codigo_cuenta(emp,g.cuenta_pago);
  if c not in ('2101','1101','1102','1103') and not exists(select 1 from erp_multi.cuentas_bancarias b where b.empresa_id=emp and b.id=g.banco_id and erp_control.codigo_cuenta(emp,b.cuenta_contable)=c) then raise exception 'Cuenta de pago no autorizada' using errcode='42501';end if;
  if new.id='asi-gasto-'||src then d:=erp_control.codigo_cuenta(emp,g.cuenta_gasto);if d!~'^[56]' then raise exception 'Cuenta de gasto no autorizada' using errcode='42501';end if;importe:=case when coalesce(g.iva_monto,0)>0 then g.subtotal else g.monto end;
  elsif new.id='asi-gasto-iva-'||src then d:='1130';importe:=g.iva_monto;
  else raise exception 'Identificador de gasto no autorizado' using errcode='42501';end if;
 elsif new.origen in ('ingreso','cobro') and (ctx->'modulos')?'ingresos' then
  src:=j->>'ingresoId';
  select * into i from erp_multi.ingresos where empresa_id=emp and id=src for share;
  if not found or i.activo_venta_id is not null or i.total<=0 or coalesce(i.iva_monto,0)<0 or abs(coalesce(i.base,0)+coalesce(i.iva_monto,0)-i.total)>0.005 then raise exception 'Ingreso de origen inválido' using errcode='42501';end if;
  f:=i.fecha;cancelado:=i.estado='anulado';ref:=case when new.origen='cobro' then coalesce(nullif(i.boleta_deposito,''),i.numero_factura) else i.numero_factura end;
  if i.tipo_documento='factura' and new.origen='ingreso' then
   d:='1110';if new.id='asi-ing-'||src then c:='4101';importe:=case when coalesce(i.iva_monto,0)>0 then i.base else i.total end;elsif new.id='asi-ing-iva-'||src then c:='2110';importe:=i.iva_monto;else raise exception 'Identificador de factura no autorizado' using errcode='42501';end if;
  elsif i.tipo_documento='nota_credito' and new.origen='ingreso' and new.id='asi-ing-'||src and coalesce(i.iva_monto,0)=0 then d:='4101';c:='1110';importe:=i.total;
  elsif i.tipo_documento='recibo' and coalesce(i.iva_monto,0)=0 and ((new.origen='ingreso' and new.id='asi-ing-'||src) or (new.origen='cobro' and new.id='asi-cobro-'||src)) then
   select b.cuenta_contable into cuenta_banco from erp_multi.cuentas_bancarias b where b.empresa_id=emp and b.id=i.banco_id;
   if not found then raise exception 'Banco de recibo inexistente' using errcode='42501';end if;
   d:=erp_control.codigo_cuenta(emp,cuenta_banco);c:='1110';importe:=i.total;
   -- El recibo sólo admite una de las dos variantes históricas.
   perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(emp::text||':recibo:'||src,0));
   otro:=case when new.origen='cobro' then 'asi-ing-'||src else 'asi-cobro-'||src end;
   if exists(select 1 from erp_multi.diario_contable a where a.empresa_id=emp and a.id=otro) then raise exception 'Recibo ya contabilizado' using errcode='42501';end if;
  else raise exception 'Tipo de ingreso no autorizado' using errcode='42501';end if;
 elsif new.origen='pago-parcial-cxp' and (ctx->'modulos')?'gastos' then
  src:=j->>'pagoId';
  select * into p from erp_multi.pagos_cxp where empresa_id=emp and id=src for share;
  if not found or p.gasto_ref is distinct from j->>'gastoId' or p.monto<=0 or coalesce(p.ret_iva,0)<0 or coalesce(p.ret_isr,0)<0 or coalesce(p.ret_iva,0)+coalesce(p.ret_isr,0)>=p.monto then raise exception 'Pago de origen inválido' using errcode='42501';end if;
  f:=p.fecha;cancelado:=p.estado='anulado';ref:=p.referencia;d:='2101';
  if new.id='asi-ppago-'||src then select b.cuenta_contable into cuenta_banco from erp_multi.cuentas_bancarias b where b.empresa_id=emp and b.id=p.banco_id;if not found then raise exception 'Banco de pago inexistente' using errcode='42501';end if;c:=erp_control.codigo_cuenta(emp,cuenta_banco);importe:=p.monto-coalesce(p.ret_iva,0)-coalesce(p.ret_isr,0);
  elsif new.id='asi-ppago-retiva-'||src then c:='1131';importe:=p.ret_iva;
  elsif new.id='asi-ppago-retisr-'||src then c:='1132';importe:=p.ret_isr;
  else raise exception 'Identificador de pago no autorizado' using errcode='42501';end if;
 else raise exception 'El plan no autoriza asientos manuales' using errcode='42501';end if;
 if src is null or importe is null or importe<=0 or new.fecha is distinct from f or coalesce(new.anulado,false) is distinct from coalesce(cancelado,false) or coalesce(new.referencia,'') is distinct from coalesce(ref,'') or d=c then raise exception 'Asiento no corresponde al documento de origen' using errcode='42501';end if;
 -- Se acepta únicamente una pareja canónica de líneas, con cuentas e importe calculados arriba.
 if jsonb_typeof(new.partidas_sync) is distinct from 'array' or jsonb_array_length(new.partidas_sync)<>2 then raise exception 'Partidas automáticas inválidas' using errcode='42501';end if;
 if not exists(select 1 from jsonb_array_elements(new.partidas_sync) x where x->>'tipo'='D' and x->>'cuenta_codigo'=d and abs((x->>'monto')::numeric-importe)<=0.005)
 or not exists(select 1 from jsonb_array_elements(new.partidas_sync) x where x->>'tipo'='C' and x->>'cuenta_codigo'=c and abs((x->>'monto')::numeric-importe)<=0.005) then raise exception 'Importe o cuenta distinto del documento' using errcode='42501';end if;
 if j?'monto' and (j->>'monto' is null or abs((j->>'monto')::numeric-importe)>0.005) then raise exception 'Importe auxiliar incorrecto' using errcode='42501';end if;
 if j?'debitoId' and erp_control.codigo_cuenta(emp,j->>'debitoId')<>d then raise exception 'Débito auxiliar incorrecto' using errcode='42501';end if;
 if j?'creditoId' and erp_control.codigo_cuenta(emp,j->>'creditoId')<>c then raise exception 'Crédito auxiliar incorrecto' using errcode='42501';end if;
 if j?'partidas' then raise exception 'Partidas alternativas no autorizadas' using errcode='42501';end if;
 if tg_op='UPDATE' and (old.datos_app->>'gastoId' is distinct from j->>'gastoId' or old.datos_app->>'ingresoId' is distinct from j->>'ingresoId' or old.datos_app->>'pagoId' is distinct from j->>'pagoId') then raise exception 'No se permite cambiar documento de origen' using errcode='42501';end if;
 return new;
end $$;
revoke all on function erp_control.validar_diario_automatico() from public,anon,authenticated;
create trigger dt_plan_diario_automatico before insert or update or delete on erp_multi.diario_contable for each row execute function erp_control.validar_diario_automatico();
-- Las partidas se escriben exclusivamente por el normalizador del encabezado.
create function erp_control.proteger_partidas_directas() returns trigger language plpgsql security definer set search_path='' as $$
declare emp uuid; ctx jsonb;
begin
 if auth.uid() is not null and pg_trigger_depth()<=1 then
  emp:=case when tg_op='DELETE' then old.empresa_id else new.empresa_id end;ctx:=erp_control.plan_contexto(emp);
  if not (ctx->'modulos')?'contabilidad' then raise exception 'Edición directa de partidas no autorizada' using errcode='42501';end if;
 end if;
 if tg_op='DELETE' then return old;else return new;end if;
end $$;
revoke all on function erp_control.proteger_partidas_directas() from public,anon,authenticated;
create trigger dt_plan_partidas_directas before insert or update or delete on erp_multi.diario_partidas for each row execute function erp_control.proteger_partidas_directas();
-- Los documentos ya contabilizados no pueden alterarse para fabricar una segunda versión.
create function erp_control.proteger_fuente_contable() returns trigger language plpgsql security definer set search_path='' as $$
declare emp uuid; ctx jsonb; k text; antes jsonb; despues jsonb; link text; cols text[];
begin
 if auth.uid() is null or tg_op='INSERT' then if tg_op='DELETE' then return old;else return new;end if;end if;
 emp:=old.empresa_id;ctx:=erp_control.plan_contexto(emp);
 if (ctx->'modulos')?'contabilidad' then if tg_op='DELETE' then return old;else return new;end if;end if;
 if tg_table_name='gastos' then link:='gastoId';cols:=array['id','fecha','numero_documento','monto','subtotal','iva_monto','cuenta_gasto','cuenta_pago','banco_id','tipo_documento','proveedor_id'];
 elsif tg_table_name='ingresos' then link:='ingresoId';cols:=array['id','fecha','numero_factura','total','base','iva_monto','cuenta_ingreso','cuenta_cobro','banco_id','tipo_documento','cliente_id','factura_ref','boleta_deposito','activo_venta_id'];
 else link:='pagoId';cols:=array['id','fecha','gasto_ref','banco_id','monto','ret_iva','ret_isr','total_ret','referencia'];end if;
 if exists(select 1 from erp_multi.diario_contable d where d.empresa_id=emp and d.datos_app->>link=old.id) then
  if tg_op='DELETE' then raise exception 'Documento contabilizado no eliminable' using errcode='42501';end if;
  antes:=to_jsonb(old);despues:=to_jsonb(new);
  foreach k in array cols loop if antes->k is distinct from despues->k then raise exception 'Campo financiero de documento contabilizado protegido' using errcode='42501';end if;end loop;
  if antes->>'estado'='anulado' and despues->>'estado' is distinct from 'anulado' then raise exception 'Documento anulado no reactivable' using errcode='42501';end if;
 end if;
 if tg_op='DELETE' then return old;else return new;end if;
end $$;
revoke all on function erp_control.proteger_fuente_contable() from public,anon,authenticated;
create trigger dt_plan_fuente_contable before update or delete on erp_multi.gastos for each row execute function erp_control.proteger_fuente_contable();
create trigger dt_plan_fuente_contable before update or delete on erp_multi.ingresos for each row execute function erp_control.proteger_fuente_contable();
create trigger dt_plan_fuente_contable before update or delete on erp_multi.pagos_cxp for each row execute function erp_control.proteger_fuente_contable();

-- Las cuentas estándar requeridas por gastos/ingresos pueden inicializarse, no modificarse.
create function erp_control.proteger_catalogo_plan() returns trigger language plpgsql security definer set search_path='' as $$
declare emp uuid; ctx jsonb; base jsonb;
begin
 if auth.uid() is null then if tg_op='DELETE' then return old;else return new;end if;end if;
 emp:=case when tg_op='DELETE' then old.empresa_id else new.empresa_id end;ctx:=erp_control.plan_contexto(emp);
 if (ctx->'modulos')?'contabilidad' then if tg_op='DELETE' then return old;else return new;end if;end if;
 if tg_op='UPDATE' and to_jsonb(new)=to_jsonb(old) then return new;end if;
 if tg_op<>'INSERT' then raise exception 'El plan no autoriza modificar el catálogo contable' using errcode='42501';end if;
 select value into base from jsonb_array_elements($dt_catalog$[{"codigo":"1000","nombre":"ACTIVOS","tipo":"1","naturaleza":"deudora","descripcion":"Grupo: Activos","activa":true,"grupo":true},{"codigo":"1100","nombre":"Activo Corriente","tipo":"1","naturaleza":"deudora","descripcion":"Subgrupo: Activo Corriente","activa":true,"grupo":true},{"codigo":"1101","nombre":"Caja","tipo":"1","naturaleza":"deudora","descripcion":"Dinero en efectivo en caja chica","activa":true},{"codigo":"1102","nombre":"Bancos — Cuenta Corriente","tipo":"1","naturaleza":"deudora","descripcion":"Depósitos en cuenta bancaria corriente","activa":true},{"codigo":"1103","nombre":"Bancos — Cuenta de Ahorro","tipo":"1","naturaleza":"deudora","descripcion":"Depósitos en cuenta de ahorro","activa":true},{"codigo":"1110","nombre":"Cuentas por Cobrar Clientes","tipo":"1","naturaleza":"deudora","descripcion":"Saldos pendientes de cobro a clientes","activa":true},{"codigo":"1111","nombre":"Anticipo de Clientes","tipo":"1","naturaleza":"deudora","descripcion":"Anticipos recibidos de clientes","activa":true},{"codigo":"1120","nombre":"Inventario de Materiales","tipo":"1","naturaleza":"deudora","descripcion":"Materiales y suministros en bodega","activa":true},{"codigo":"1130","nombre":"IVA por Cobrar (Crédito Fiscal)","tipo":"1","naturaleza":"deudora","descripcion":"IVA pagado en compras acreditable","activa":true},{"codigo":"1131","nombre":"Retención IVA por Cobrar","tipo":"1","naturaleza":"deudora","descripcion":"Retenciones IVA recibidas de agentes retenedores","activa":true},{"codigo":"1132","nombre":"Retención ISR por Cobrar","tipo":"1","naturaleza":"deudora","descripcion":"Retenciones ISR recibidas de clientes","activa":true},{"codigo":"1140","nombre":"Gastos Pagados por Anticipado","tipo":"1","naturaleza":"deudora","descripcion":"Seguros, arrendamientos anticipados","activa":true},{"codigo":"1200","nombre":"Activo No Corriente","tipo":"1","naturaleza":"deudora","descripcion":"Subgrupo: Activo No Corriente","activa":true,"grupo":true},{"codigo":"1201","nombre":"Equipo de Oficina","tipo":"1","naturaleza":"deudora","descripcion":"Computadoras, impresoras, mobiliario","activa":true},{"codigo":"1202","nombre":"Equipo de Construcción","tipo":"1","naturaleza":"deudora","descripcion":"Herramientas y maquinaria de obra","activa":true},{"codigo":"1203","nombre":"Vehículos","tipo":"1","naturaleza":"deudora","descripcion":"Vehículos de la empresa","activa":true},{"codigo":"1210","nombre":"Depreciación Acumulada","tipo":"1","naturaleza":"acreedora","descripcion":"Depreciación acumulada de activos fijos","activa":true},{"codigo":"2000","nombre":"PASIVOS","tipo":"2","naturaleza":"acreedora","descripcion":"Grupo: Pasivos","activa":true,"grupo":true},{"codigo":"2100","nombre":"Pasivo Corriente","tipo":"2","naturaleza":"acreedora","descripcion":"Subgrupo: Pasivo Corriente","activa":true,"grupo":true},{"codigo":"2101","nombre":"Cuentas por Pagar Proveedores","tipo":"2","naturaleza":"acreedora","descripcion":"Saldos pendientes de pago a proveedores","activa":true},{"codigo":"2102","nombre":"Préstamos Bancarios C/P","tipo":"2","naturaleza":"acreedora","descripcion":"Préstamos bancarios a corto plazo","activa":true},{"codigo":"2110","nombre":"IVA por Pagar (Débito Fiscal)","tipo":"2","naturaleza":"acreedora","descripcion":"IVA cobrado en ventas a remitir a SAT","activa":true},{"codigo":"2111","nombre":"ISR por Pagar","tipo":"2","naturaleza":"acreedora","descripcion":"Impuesto sobre la renta por pagar","activa":true},{"codigo":"2112","nombre":"IGSS Patronal por Pagar","tipo":"2","naturaleza":"acreedora","descripcion":"Cuota patronal IGSS pendiente de enterar; no incluye IRTRA/INTECAP","activa":true},{"codigo":"2113","nombre":"IGSS Laboral por Pagar","tipo":"2","naturaleza":"acreedora","descripcion":"Cuota laboral IGSS pendiente de enterar (4.83%)","activa":true},{"codigo":"2120","nombre":"Sueldos y Salarios por Pagar","tipo":"2","naturaleza":"acreedora","descripcion":"Planilla pendiente de pago","activa":true},{"codigo":"2130","nombre":"Anticipo de Clientes (Pasivo)","tipo":"2","naturaleza":"acreedora","descripcion":"Anticipos recibidos aún no devengados","activa":true},{"codigo":"2200","nombre":"Pasivo No Corriente","tipo":"2","naturaleza":"acreedora","descripcion":"Subgrupo: Pasivo No Corriente","activa":true,"grupo":true},{"codigo":"2201","nombre":"Préstamos Bancarios L/P","tipo":"2","naturaleza":"acreedora","descripcion":"Préstamos bancarios a largo plazo","activa":true},{"codigo":"3000","nombre":"CAPITAL","tipo":"3","naturaleza":"acreedora","descripcion":"Grupo: Patrimonio","activa":true,"grupo":true},{"codigo":"3101","nombre":"Capital Social","tipo":"3","naturaleza":"acreedora","descripcion":"Aportaciones de los socios","activa":true},{"codigo":"3102","nombre":"Utilidades Retenidas","tipo":"3","naturaleza":"acreedora","descripcion":"Utilidades acumuladas de períodos anteriores","activa":true},{"codigo":"3103","nombre":"Utilidad / Pérdida del Período","tipo":"3","naturaleza":"acreedora","descripcion":"Resultado del ejercicio actual","activa":true},{"codigo":"4000","nombre":"INGRESOS","tipo":"4","naturaleza":"acreedora","descripcion":"Grupo: Ingresos","activa":true,"grupo":true},{"codigo":"4101","nombre":"Ingresos por Diseño Arquitectónico","tipo":"4","naturaleza":"acreedora","descripcion":"Honorarios por diseño y planos","activa":true},{"codigo":"4102","nombre":"Ingresos por Construcción","tipo":"4","naturaleza":"acreedora","descripcion":"Ingresos por ejecución de obra","activa":true},{"codigo":"4103","nombre":"Ingresos por Remodelación","tipo":"4","naturaleza":"acreedora","descripcion":"Ingresos por remodelaciones y acabados","activa":true},{"codigo":"4104","nombre":"Ingresos por Consultoría","tipo":"4","naturaleza":"acreedora","descripcion":"Asesorías técnicas y de gestión","activa":true},{"codigo":"4105","nombre":"Ingresos por Supervisión de Obra","tipo":"4","naturaleza":"acreedora","descripcion":"Honorarios por supervisión","activa":true},{"codigo":"4190","nombre":"Otros Ingresos","tipo":"4","naturaleza":"acreedora","descripcion":"Ingresos no clasificados en rubros anteriores","activa":true},{"codigo":"4201","nombre":"Ganancia en Venta de Activo","tipo":"4","naturaleza":"acreedora","descripcion":"Ganancia por venta de activo fijo sobre valor en libros","activa":true},{"codigo":"5000","nombre":"COSTOS DE PRODUCCIÓN / OBRA","tipo":"5","naturaleza":"deudora","descripcion":"Grupo: Costos directos de obra","activa":true,"grupo":true},{"codigo":"5101","nombre":"Materiales de Construcción","tipo":"5","naturaleza":"deudora","descripcion":"Cemento, hierro, block, acabados, etc.","activa":true},{"codigo":"5102","nombre":"Mano de Obra Directa","tipo":"5","naturaleza":"deudora","descripcion":"Pago a albañiles, operarios de obra","activa":true},{"codigo":"5103","nombre":"Subcontratos de Obra","tipo":"5","naturaleza":"deudora","descripcion":"Pagos a subcontratistas especializados","activa":true},{"codigo":"5104","nombre":"Alquiler de Equipo / Maquinaria","tipo":"5","naturaleza":"deudora","descripcion":"Alquiler de andamios, mezcladora, equipo","activa":true},{"codigo":"5105","nombre":"Costos Indirectos de Obra","tipo":"5","naturaleza":"deudora","descripcion":"Costos de obra no directamente imputables","activa":true},{"codigo":"5190","nombre":"Otros Costos de Producción","tipo":"5","naturaleza":"deudora","descripcion":"Costos no clasificados en rubros anteriores","activa":true},{"codigo":"6000","nombre":"GASTOS DE OPERACIÓN","tipo":"6","naturaleza":"deudora","descripcion":"Grupo: Gastos de operación y administración","activa":true,"grupo":true},{"codigo":"6100","nombre":"SUELDOS Y SALARIOS","tipo":"6","naturaleza":"deudora","descripcion":"Grupo: Remuneraciones al personal","activa":true,"grupo":true},{"codigo":"6101-ADM","nombre":"Sueldos y Salarios — Administración","tipo":"6","naturaleza":"deudora","descripcion":"Sueldos personal administrativo","activa":true,"centroCosto":"ADM"},{"codigo":"6101-OBR","nombre":"Sueldos y Salarios — Obra/Proyectos","tipo":"6","naturaleza":"deudora","descripcion":"Sueldos personal de obra y proyectos","activa":true,"centroCosto":"OBR"},{"codigo":"6101-VTA","nombre":"Sueldos y Salarios — Ventas","tipo":"6","naturaleza":"deudora","descripcion":"Sueldos personal de ventas y comercial","activa":true,"centroCosto":"VTA"},{"codigo":"6101-DIS","nombre":"Sueldos y Salarios — Diseño","tipo":"6","naturaleza":"deudora","descripcion":"Sueldos personal de diseño y arquitectura","activa":true,"centroCosto":"DIS"},{"codigo":"6200","nombre":"HONORARIOS PROFESIONALES","tipo":"6","naturaleza":"deudora","descripcion":"Grupo: Pagos a consultores y profesionales","activa":true,"grupo":true},{"codigo":"6102-ADM","nombre":"Honorarios Profesionales — Administración","tipo":"6","naturaleza":"deudora","descripcion":"Honorarios área administrativa","activa":true,"centroCosto":"ADM"},{"codigo":"6102-OBR","nombre":"Honorarios Profesionales — Obra/Proyectos","tipo":"6","naturaleza":"deudora","descripcion":"Honorarios especialistas de obra","activa":true,"centroCosto":"OBR"},{"codigo":"6102-VTA","nombre":"Honorarios Profesionales — Ventas","tipo":"6","naturaleza":"deudora","descripcion":"Honorarios área comercial","activa":true,"centroCosto":"VTA"},{"codigo":"6102-DIS","nombre":"Honorarios Profesionales — Diseño","tipo":"6","naturaleza":"deudora","descripcion":"Honorarios diseñadores y arquitectos externos","activa":true,"centroCosto":"DIS"},{"codigo":"6300","nombre":"ALQUILER Y ARRENDAMIENTO","tipo":"6","naturaleza":"deudora","descripcion":"Grupo: Arrendamiento de instalaciones","activa":true,"grupo":true},{"codigo":"6103-ADM","nombre":"Alquiler de Oficina — Administración","tipo":"6","naturaleza":"deudora","descripcion":"Renta de oficinas administrativas","activa":true,"centroCosto":"ADM"},{"codigo":"6103-OBR","nombre":"Alquiler de Bodega / Obra","tipo":"6","naturaleza":"deudora","descripcion":"Renta de bodega o instalaciones de obra","activa":true,"centroCosto":"OBR"},{"codigo":"6103-VTA","nombre":"Alquiler — Ventas","tipo":"6","naturaleza":"deudora","descripcion":"Renta sala de ventas o showroom","activa":true,"centroCosto":"VTA"},{"codigo":"6103-DIS","nombre":"Alquiler — Diseño y Arquitectura","tipo":"6","naturaleza":"deudora","descripcion":"Renta estudio de diseño","activa":true,"centroCosto":"DIS"},{"codigo":"6400","nombre":"SERVICIOS BÁSICOS","tipo":"6","naturaleza":"deudora","descripcion":"Grupo: Agua, luz, teléfono","activa":true,"grupo":true},{"codigo":"6104-ADM","nombre":"Servicios Básicos — Administración","tipo":"6","naturaleza":"deudora","descripcion":"Agua, luz, tel. de oficina administrativa","activa":true,"centroCosto":"ADM"},{"codigo":"6104-OBR","nombre":"Servicios Básicos — Obra/Proyectos","tipo":"6","naturaleza":"deudora","descripcion":"Agua, luz, tel. de obra","activa":true,"centroCosto":"OBR"},{"codigo":"6104-VTA","nombre":"Servicios Básicos — Ventas","tipo":"6","naturaleza":"deudora","descripcion":"Agua, luz, tel. área comercial","activa":true,"centroCosto":"VTA"},{"codigo":"6104-DIS","nombre":"Servicios Básicos — Diseño","tipo":"6","naturaleza":"deudora","descripcion":"Agua, luz, tel. área de diseño","activa":true,"centroCosto":"DIS"},{"codigo":"6500","nombre":"INTERNET Y COMUNICACIONES","tipo":"6","naturaleza":"deudora","descripcion":"Grupo: Internet, paquetería digital","activa":true,"grupo":true},{"codigo":"6105-ADM","nombre":"Internet y Comunicaciones — Adm.","tipo":"6","naturaleza":"deudora","descripcion":"Internet y telefonía administrativa","activa":true,"centroCosto":"ADM"},{"codigo":"6105-OBR","nombre":"Internet y Comunicaciones — Obra","tipo":"6","naturaleza":"deudora","descripcion":"Internet y radios de obra","activa":true,"centroCosto":"OBR"},{"codigo":"6105-VTA","nombre":"Internet y Comunicaciones — Ventas","tipo":"6","naturaleza":"deudora","descripcion":"Internet y CRM comercial","activa":true,"centroCosto":"VTA"},{"codigo":"6105-DIS","nombre":"Internet y Comunicaciones — Diseño","tipo":"6","naturaleza":"deudora","descripcion":"Internet y software de diseño","activa":true,"centroCosto":"DIS"},{"codigo":"6150","nombre":"CUOTA PATRONAL IGSS","tipo":"6","naturaleza":"deudora","descripcion":"Grupo: Cuota patronal IGSS por departamento","activa":true,"grupo":true},{"codigo":"6150-ADM","nombre":"IGSS Patronal — Administración","tipo":"6","naturaleza":"deudora","descripcion":"Cuota patronal IGSS personal administrativo","activa":true,"centroCosto":"ADM"},{"codigo":"6150-OBR","nombre":"IGSS Patronal — Obra/Proyectos","tipo":"6","naturaleza":"deudora","descripcion":"Cuota patronal IGSS personal de obra y proyectos","activa":true,"centroCosto":"OBR"},{"codigo":"6150-VTA","nombre":"IGSS Patronal — Ventas","tipo":"6","naturaleza":"deudora","descripcion":"Cuota patronal IGSS personal de ventas","activa":true,"centroCosto":"VTA"},{"codigo":"6150-DIS","nombre":"IGSS Patronal — Diseño","tipo":"6","naturaleza":"deudora","descripcion":"Cuota patronal IGSS personal de diseño","activa":true,"centroCosto":"DIS"},{"codigo":"6600","nombre":"COMBUSTIBLE Y TRANSPORTE","tipo":"6","naturaleza":"deudora","descripcion":"Grupo: Gasolina, peajes, transporte","activa":true,"grupo":true},{"codigo":"6106-ADM","nombre":"Combustible y Transporte — Adm.","tipo":"6","naturaleza":"deudora","descripcion":"Combustible vehículos administrativos","activa":true,"centroCosto":"ADM"},{"codigo":"6106-OBR","nombre":"Combustible y Transporte — Obra","tipo":"6","naturaleza":"deudora","descripcion":"Combustible y flete de materiales de obra","activa":true,"centroCosto":"OBR"},{"codigo":"6106-VTA","nombre":"Combustible y Transporte — Ventas","tipo":"6","naturaleza":"deudora","descripcion":"Combustible visitas a clientes","activa":true,"centroCosto":"VTA"},{"codigo":"6106-DIS","nombre":"Combustible y Transporte — Diseño","tipo":"6","naturaleza":"deudora","descripcion":"Combustible visitas de levantamiento","activa":true,"centroCosto":"DIS"},{"codigo":"6700","nombre":"PUBLICIDAD Y MARKETING","tipo":"6","naturaleza":"deudora","descripcion":"Grupo: Redes sociales, impresos, publicidad","activa":true,"grupo":true},{"codigo":"6107-ADM","nombre":"Publicidad y Marketing — Adm.","tipo":"6","naturaleza":"deudora","descripcion":"Materiales corporativos","activa":true,"centroCosto":"ADM"},{"codigo":"6107-VTA","nombre":"Publicidad y Marketing — Ventas","tipo":"6","naturaleza":"deudora","descripcion":"Redes sociales, publicidad, promociones","activa":true,"centroCosto":"VTA"},{"codigo":"6107-DIS","nombre":"Publicidad y Marketing — Diseño","tipo":"6","naturaleza":"deudora","descripcion":"Portfolio, renders, presentaciones de diseño","activa":true,"centroCosto":"DIS"},{"codigo":"6800","nombre":"PAPELERÍA Y ÚTILES","tipo":"6","naturaleza":"deudora","descripcion":"Grupo: Material de oficina y consumibles","activa":true,"grupo":true},{"codigo":"6108-ADM","nombre":"Papelería y Útiles — Administración","tipo":"6","naturaleza":"deudora","descripcion":"Papelería y útiles área administrativa","activa":true,"centroCosto":"ADM"},{"codigo":"6108-OBR","nombre":"Papelería y Útiles — Obra","tipo":"6","naturaleza":"deudora","descripcion":"Papelería y útiles de obra","activa":true,"centroCosto":"OBR"},{"codigo":"6108-VTA","nombre":"Papelería y Útiles — Ventas","tipo":"6","naturaleza":"deudora","descripcion":"Papelería y útiles área comercial","activa":true,"centroCosto":"VTA"},{"codigo":"6108-DIS","nombre":"Papelería y Útiles — Diseño","tipo":"6","naturaleza":"deudora","descripcion":"Papel bond, impresiones, útiles de diseño","activa":true,"centroCosto":"DIS"},{"codigo":"6900","nombre":"SOFTWARE Y SUSCRIPCIONES","tipo":"6","naturaleza":"deudora","descripcion":"Grupo: Licencias, software, herramientas digitales","activa":true,"grupo":true},{"codigo":"6109-ADM","nombre":"Software y Suscripciones — Adm.","tipo":"6","naturaleza":"deudora","descripcion":"Microsoft 365, ERP, contabilidad","activa":true,"centroCosto":"ADM"},{"codigo":"6109-OBR","nombre":"Software y Suscripciones — Obra","tipo":"6","naturaleza":"deudora","descripcion":"Software de gestión de obra y proyectos","activa":true,"centroCosto":"OBR"},{"codigo":"6109-VTA","nombre":"Software y Suscripciones — Ventas","tipo":"6","naturaleza":"deudora","descripcion":"CRM y herramientas comerciales","activa":true,"centroCosto":"VTA"},{"codigo":"6109-DIS","nombre":"Software y Suscripciones — Diseño","tipo":"6","naturaleza":"deudora","descripcion":"AutoCAD, Revit, Adobe, Lumion","activa":true,"centroCosto":"DIS"},{"codigo":"6110","nombre":"Seguros","tipo":"6","naturaleza":"deudora","descripcion":"Pólizas de seguro empresarial","activa":true},{"codigo":"6111","nombre":"Depreciación del Período","tipo":"6","naturaleza":"deudora","descripcion":"Depreciación de activos fijos","activa":true},{"codigo":"6210","nombre":"Pérdida en Baja de Activo","tipo":"6","naturaleza":"deudora","descripcion":"Pérdida por baja o siniestro de activo fijo","activa":true},{"codigo":"6112","nombre":"Gastos Bancarios","tipo":"6","naturaleza":"deudora","descripcion":"Comisiones y cargos bancarios","activa":true},{"codigo":"6190","nombre":"Otros Gastos de Operación","tipo":"6","naturaleza":"deudora","descripcion":"Gastos no clasificados en rubros anteriores","activa":true},{"codigo":"2114","nombre":"IRTRA por pagar","tipo":"2","naturaleza":"acreedora","descripcion":"Aporte patronal separado de IGSS","activa":true},{"codigo":"2115","nombre":"INTECAP por pagar","tipo":"2","naturaleza":"acreedora","descripcion":"Aporte patronal separado de IGSS","activa":true},{"codigo":"6151-ADM","nombre":"IRTRA patronal — Administración","tipo":"6","naturaleza":"deudora","descripcion":"Aporte patronal separado de IGSS","activa":true,"centroCosto":"ADM"},{"codigo":"6151-DIS","nombre":"IRTRA patronal — Diseño","tipo":"6","naturaleza":"deudora","descripcion":"Aporte patronal separado de IGSS","activa":true,"centroCosto":"DIS"},{"codigo":"6151-OBR","nombre":"IRTRA patronal — Obra/Proyectos","tipo":"6","naturaleza":"deudora","descripcion":"Aporte patronal separado de IGSS","activa":true,"centroCosto":"OBR"},{"codigo":"6151-VTA","nombre":"IRTRA patronal — Ventas","tipo":"6","naturaleza":"deudora","descripcion":"Aporte patronal separado de IGSS","activa":true,"centroCosto":"VTA"},{"codigo":"6152-ADM","nombre":"INTECAP patronal — Administración","tipo":"6","naturaleza":"deudora","descripcion":"Aporte patronal separado de IGSS","activa":true,"centroCosto":"ADM"},{"codigo":"6152-DIS","nombre":"INTECAP patronal — Diseño","tipo":"6","naturaleza":"deudora","descripcion":"Aporte patronal separado de IGSS","activa":true,"centroCosto":"DIS"},{"codigo":"6152-OBR","nombre":"INTECAP patronal — Obra/Proyectos","tipo":"6","naturaleza":"deudora","descripcion":"Aporte patronal separado de IGSS","activa":true,"centroCosto":"OBR"},{"codigo":"6152-VTA","nombre":"INTECAP patronal — Ventas","tipo":"6","naturaleza":"deudora","descripcion":"Aporte patronal separado de IGSS","activa":true,"centroCosto":"VTA"}]$dt_catalog$::jsonb) where value->>'codigo'=new.codigo;
 if base is null or new.nombre is distinct from base->>'nombre' or new.tipo is distinct from base->>'tipo' or new.naturaleza is distinct from base->>'naturaleza' or new.descripcion is distinct from base->>'descripcion' or coalesce(new.activa,false) is distinct from (base->>'activa')::boolean or coalesce(new.grupo,false) is distinct from coalesce((base->>'grupo')::boolean,false) or coalesce(new.datos_app,'{}'::jsonb)<>(base-array['codigo','nombre','tipo','naturaleza','descripcion','activa','grupo']) then raise exception 'Sólo catálogo estándar en este plan' using errcode='42501';end if;
 return new;
end $$;
revoke all on function erp_control.proteger_catalogo_plan() from public,anon,authenticated;
create trigger dt_plan_catalogo before insert or update or delete on erp_multi.cuentas_contables for each row execute function erp_control.proteger_catalogo_plan();



-- Los catálogos bancarios y retenciones manuales requieren su módulo propio.
create function erp_control.exigir_modulo_exclusivo() returns trigger language plpgsql security definer set search_path='' as $$
declare emp uuid; ctx jsonb;
begin
 if auth.uid() is not null then
 emp:=case when tg_op='DELETE' then old.empresa_id else new.empresa_id end;ctx:=erp_control.plan_contexto(emp);
 if not (ctx->'modulos')?tg_argv[0] then raise exception 'Operación manual no incluida en el plan' using errcode='42501';end if;
 end if;
 if tg_op='DELETE' then return old;else return new;end if;
end $$;
revoke all on function erp_control.exigir_modulo_exclusivo() from public,anon,authenticated;
create trigger dt_plan_exclusivo before insert or update or delete on erp_multi.cuentas_bancarias for each row execute function erp_control.exigir_modulo_exclusivo('bancos');
create trigger dt_plan_exclusivo before insert or update or delete on erp_multi.cxp for each row execute function erp_control.exigir_modulo_exclusivo('cxp');
create trigger dt_plan_exclusivo before insert or update or delete on erp_multi.retenciones for each row execute function erp_control.exigir_modulo_exclusivo('contabilidad');

create function erp_control.validar_movimiento_automatico() returns trigger language plpgsql security definer set search_path='' as $$
declare emp uuid; ctx jsonb; i erp_multi.ingresos%rowtype; g erp_multi.gastos%rowtype; p erp_multi.pagos_cxp%rowtype; b erp_multi.cuentas_bancarias%rowtype;
 src text; amount numeric; f date; bank text; clase text; cancelled boolean; ref text; j jsonb;
begin
 if auth.uid() is null then if tg_op='DELETE' then return old;else return new;end if;end if;
 emp:=case when tg_op='DELETE' then old.empresa_id else new.empresa_id end;ctx:=erp_control.plan_contexto(emp);
 if (ctx->'modulos')?'bancos' then if tg_op='DELETE' then return old;else return new;end if;end if;
 if tg_op='DELETE' then raise exception 'El plan no autoriza eliminar movimientos bancarios' using errcode='42501';end if;
 if coalesce(new.conciliado,false) or new.transferencia_id is not null or new.banco_destino_id is not null then raise exception 'Movimiento bancario manual no autorizado' using errcode='42501';end if;
 j:=coalesce(new.datos_app,'{}'::jsonb);
 if j?'reciboId' and (ctx->'modulos')?'ingresos' then
  src:=j->>'reciboId';select * into i from erp_multi.ingresos where empresa_id=emp and id=src for share;
  if not found or i.tipo_documento<>'recibo' or new.id is distinct from 'mov_cobro_'||src or new.pago_id is not null then raise exception 'Recibo no válido para movimiento bancario' using errcode='42501';end if;
  amount:=i.total;f:=i.fecha;bank:=i.banco_id;clase:='deposito';cancelled:=i.estado='anulado';ref:=coalesce(nullif(i.boleta_deposito,''),i.numero_factura);
 elsif new.pago_id is not null and (ctx->'modulos')?'gastos' then
  src:=new.pago_id;select * into p from erp_multi.pagos_cxp where empresa_id=emp and id=src for share;
  if not found or new.id is distinct from 'mov_ppago_'||src or j->>'referenciaGastoId' is distinct from p.gasto_ref then raise exception 'Pago no válido para movimiento bancario' using errcode='42501';end if;
  amount:=p.monto-coalesce(p.ret_iva,0)-coalesce(p.ret_isr,0);f:=p.fecha;bank:=p.banco_id;clase:='egreso';cancelled:=p.estado='anulado';ref:=p.referencia;
 elsif j?'referenciaGastoId' and (ctx->'modulos')?'gastos' then
  src:=j->>'referenciaGastoId';select * into g from erp_multi.gastos where empresa_id=emp and id=src for share;
  if not found or g.estado not in ('pagado','anulado') then raise exception 'Gasto no válido para movimiento bancario' using errcode='42501';end if;
  select * into b from erp_multi.cuentas_bancarias where empresa_id=emp and id=new.cuenta_id;
  if not found or (g.banco_id is not null and g.banco_id<>b.id) or erp_control.codigo_cuenta(emp,g.cuenta_pago)<>erp_control.codigo_cuenta(emp,b.cuenta_contable) then raise exception 'Banco no coincide con el gasto' using errcode='42501';end if;
  amount:=g.monto;f:=g.fecha;bank:=b.id;clase:='egreso';cancelled:=g.estado='anulado';ref:=g.referencia;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(emp::text||':gasto-mov:'||src,0));
  if exists(select 1 from erp_multi.movimientos_bancarios m where m.empresa_id=emp and m.id<>new.id and m.pago_id is null and m.datos_app->>'referenciaGastoId'=src) then raise exception 'Gasto ya registrado en bancos' using errcode='42501';end if;
 else raise exception 'Movimiento manual no incluido en el plan' using errcode='42501';end if;
 if src is null or amount is null or amount<=0 or new.monto is null or abs(new.monto-amount)>0.005 or new.fecha is distinct from f or new.cuenta_id is distinct from bank or new.tipo is distinct from clase or coalesce(new.anulado,false) is distinct from coalesce(cancelled,false) or coalesce(new.referencia,'') is distinct from coalesce(ref,'') then raise exception 'Movimiento no corresponde al origen' using errcode='42501';end if;
 if tg_op='UPDATE' and (old.id is distinct from new.id or old.pago_id is distinct from new.pago_id or old.datos_app->>'reciboId' is distinct from j->>'reciboId' or old.datos_app->>'referenciaGastoId' is distinct from j->>'referenciaGastoId' or old.conciliado or (coalesce(old.anulado,false) and not coalesce(new.anulado,false))) then raise exception 'Movimiento bancario protegido' using errcode='42501';end if;
 return new;
end $$;
revoke all on function erp_control.validar_movimiento_automatico() from public,anon,authenticated;
create trigger dt_plan_movimiento_automatico before insert or update or delete on erp_multi.movimientos_bancarios for each row execute function erp_control.validar_movimiento_automatico();

create function erp_control.validar_pago_gasto() returns trigger language plpgsql security definer set search_path='' as $$
declare emp uuid; ctx jsonb; g erp_multi.gastos%rowtype; acumulado numeric;
begin
 if auth.uid() is null then if tg_op='DELETE' then return old;else return new;end if;end if;
 emp:=case when tg_op='DELETE' then old.empresa_id else new.empresa_id end;ctx:=erp_control.plan_contexto(emp);
 if (ctx->'modulos')?'cxp' then if tg_op='DELETE' then return old;else return new;end if;end if;
 if tg_op='DELETE' then raise exception 'El plan no autoriza borrar pagos' using errcode='42501';end if;
 select * into g from erp_multi.gastos where empresa_id=emp and id=new.gasto_ref for update;
 if not found or g.estado='anulado' or new.monto is null or new.monto<=0 or coalesce(new.ret_iva,0)<0 or coalesce(new.ret_isr,0)<0 or coalesce(new.ret_iva,0)+coalesce(new.ret_isr,0)>=new.monto or abs(coalesce(new.total_ret,0)-coalesce(new.ret_iva,0)-coalesce(new.ret_isr,0))>0.005 or coalesce(new.ret_iva,0)>coalesce(g.iva_monto,0)*0.15+0.005 or coalesce(new.ret_isr,0)>coalesce(g.subtotal,0)*0.05+0.005 then raise exception 'Pago no respaldado por gasto válido' using errcode='42501';end if;
 if new.estado not in ('aplicado','anulado') or new.estado is null then raise exception 'Estado de pago no válido' using errcode='42501';end if;
 if not exists(select 1 from erp_multi.cuentas_bancarias b where b.empresa_id=emp and b.id=new.banco_id) then raise exception 'Banco no autorizado' using errcode='42501';end if;
 if tg_op='UPDATE' and (new.id is distinct from old.id or new.gasto_ref is distinct from old.gasto_ref or (old.estado='anulado' and new.estado<>'anulado')) then raise exception 'Pago protegido' using errcode='42501';end if;
 if new.estado<>'anulado' then
  select coalesce(sum(monto),0) into acumulado from erp_multi.pagos_cxp where empresa_id=emp and gasto_ref=new.gasto_ref and id<>new.id and estado<>'anulado';
  if acumulado+new.monto>g.monto+0.005 then raise exception 'Pago supera total del gasto' using errcode='42501';end if;
 end if;
 return new;
end $$;
revoke all on function erp_control.validar_pago_gasto() from public,anon,authenticated;
create trigger dt_plan_pago_gasto before insert or update or delete on erp_multi.pagos_cxp for each row execute function erp_control.validar_pago_gasto();

create function erp_control.validar_cxc_automatico() returns trigger language plpgsql security definer set search_path='' as $$
declare emp uuid; ctx jsonb; i erp_multi.ingresos%rowtype; applied numeric;
begin
 if auth.uid() is null then if tg_op='DELETE' then return old;else return new;end if;end if;
 emp:=case when tg_op='DELETE' then old.empresa_id else new.empresa_id end;ctx:=erp_control.plan_contexto(emp);
 if (ctx->'modulos')?'cxc' then if tg_op='DELETE' then return old;else return new;end if;end if;
 if tg_op='DELETE' then raise exception 'El plan no autoriza borrar cuentas por cobrar' using errcode='42501';end if;
 select * into i from erp_multi.ingresos where empresa_id=emp and id=new.ingreso_id for update;
 if not found or i.tipo_documento<>'factura' or new.numero is distinct from i.numero_factura or new.cliente_id is distinct from i.cliente_id or new.fecha_emision is distinct from i.fecha or new.fecha_vencimiento is distinct from i.fecha_vencimiento or new.monto_original is null or abs(new.monto_original-i.total)>0.005 then raise exception 'Cuenta por cobrar no respaldada por factura' using errcode='42501';end if;
 select coalesce(sum(total),0) into applied from erp_multi.ingresos where empresa_id=emp and factura_ref=i.id and tipo_documento in ('recibo','nota_credito') and estado<>'anulado';
 applied:=case when i.estado='anulado' then i.total else least(i.total,applied) end;
 if new.monto_pagado is null or abs(new.monto_pagado-applied)>0.005 or (i.estado='anulado' and new.estado<>'anulado') or (i.estado<>'anulado' and applied>=i.total-0.005 and new.estado<>'pagado') or (i.estado<>'anulado' and applied<i.total-0.005 and new.estado not in ('pendiente','vencido')) then raise exception 'Saldo o estado no corresponde a la factura' using errcode='42501';end if;
 if tg_op='UPDATE' and (new.ingreso_id is distinct from old.ingreso_id or new.id is distinct from old.id) then raise exception 'Cuenta por cobrar protegida' using errcode='42501';end if;
 if exists(select 1 from erp_multi.cxc c where c.empresa_id=emp and c.ingreso_id=i.id and c.id<>new.id) then raise exception 'Factura ya tiene cuenta por cobrar' using errcode='42501';end if;
 return new;
end $$;
revoke all on function erp_control.validar_cxc_automatico() from public,anon,authenticated;
create trigger dt_plan_cxc_automatico before insert or update or delete on erp_multi.cxc for each row execute function erp_control.validar_cxc_automatico();
alter policy dt_plan_lectura on erp_multi.retenciones using (erp_control.puede_leer_modulos(empresa_id,array['contabilidad']));
alter policy dt_plan_lectura on erp_multi.cxp using (erp_control.puede_leer_modulos(empresa_id,array['cxp']));
alter policy dt_plan_lectura on erp_multi.cxc using (erp_control.puede_leer_modulos(empresa_id,array['cxc']) or (erp_control.puede_leer_modulos(empresa_id,array['ingresos']) and exists(select 1 from erp_multi.ingresos i where i.empresa_id=cxc.empresa_id and i.id=cxc.ingreso_id and i.tipo_documento='factura')));
alter policy dt_plan_lectura on erp_multi.movimientos_bancarios using (erp_control.puede_leer_modulos(empresa_id,array['bancos']) or (erp_control.puede_leer_modulos(empresa_id,array['ingresos']) and exists(select 1 from erp_multi.ingresos i where i.empresa_id=movimientos_bancarios.empresa_id and i.id=movimientos_bancarios.datos_app->>'reciboId' and i.tipo_documento='recibo')) or (erp_control.puede_leer_modulos(empresa_id,array['gastos']) and (exists(select 1 from erp_multi.gastos g where g.empresa_id=movimientos_bancarios.empresa_id and g.id=movimientos_bancarios.datos_app->>'referenciaGastoId') or exists(select 1 from erp_multi.pagos_cxp p where p.empresa_id=movimientos_bancarios.empresa_id and p.id=movimientos_bancarios.pago_id))));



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



-- El plan Básico puede configurar únicamente una cuenta de soporte bancaria sin saldo.
-- Conciliar, editar saldo, transferir y administrar bancos siguen siendo exclusivos de Bancos.
create function erp_control.proteger_banco_plan() returns trigger language plpgsql security definer set search_path='' as $$
declare emp uuid;ctx jsonb;c text;
begin
 if auth.uid() is null then if tg_op='DELETE' then return old;else return new;end if;end if;
 emp:=case when tg_op='DELETE' then old.empresa_id else new.empresa_id end;ctx:=erp_control.plan_contexto(emp);
 if (ctx->'modulos')?'bancos' then if tg_op='DELETE' then return old;else return new;end if;end if;
 if tg_op<>'INSERT' or not ((ctx->'modulos')?|array['gastos','ingresos']) then raise exception 'Administración bancaria no incluida en este plan' using errcode='42501';end if;
 c:=erp_control.codigo_cuenta(emp,new.cuenta_contable);
 if c not in ('1102','1103') or new.moneda is distinct from 'GTQ' or new.tipo not in ('corriente','ahorro') or new.tipo is null or coalesce(btrim(new.nombre),'')='' or coalesce(btrim(new.numero_cuenta),'')='' or coalesce(new.saldo_inicial,0)<>0 or coalesce(new.saldo_actual,0)<>0 or coalesce(new.saldo_banco,0)<>0 or new.alerta_saldo is not null or new.activa is false or coalesce(new.meses_cerrados,'[]'::jsonb) not in ('[]'::jsonb,'{}'::jsonb) then raise exception 'Cuenta de soporte requiere saldo cero y catálogo estándar' using errcode='42501';end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(emp::text||':banco-setup:'||btrim(new.numero_cuenta),0));
 if exists(select 1 from erp_multi.cuentas_bancarias b where b.empresa_id=emp and btrim(b.numero_cuenta)=btrim(new.numero_cuenta)) then raise exception 'Cuenta bancaria ya registrada' using errcode='42501';end if;
 return new;
end $$;
revoke all on function erp_control.proteger_banco_plan() from public,anon,authenticated;
create or replace trigger dt_plan_exclusivo before insert or update or delete on erp_multi.cuentas_bancarias for each row execute function erp_control.proteger_banco_plan();
-- La auditoría no expone metadatos de módulos a los que no se tiene acceso.
create policy dt_plan_lectura_auditoria on erp_multi.auditoria_operaciones as restrictive for select to authenticated using (
 case tabla
 when 'clientes' then erp_control.puede_leer_modulos(empresa_id,array['crm','cotizaciones','ingresos'])
 when 'contactos' then erp_control.puede_leer_modulos(empresa_id,array['crm'])
 when 'crm_leads' then erp_control.puede_leer_modulos(empresa_id,array['crm'])
 when 'seguimiento' then erp_control.puede_leer_modulos(empresa_id,array['crm'])
 when 'cotizaciones' then erp_control.puede_leer_modulos(empresa_id,array['cotizaciones'])
 when 'proveedores' then erp_control.puede_leer_modulos(empresa_id,array['compras','gastos'])
 when 'ordenes_compra' then erp_control.puede_leer_modulos(empresa_id,array['compras'])
 when 'proyectos' then erp_control.puede_leer_modulos(empresa_id,array['proyectos'])
 when 'bitacora_obra' then erp_control.puede_leer_modulos(empresa_id,array['proyectos'])
 when 'ordenes_cambio' then erp_control.puede_leer_modulos(empresa_id,array['proyectos'])
 when 'fianzas' then erp_control.puede_leer_modulos(empresa_id,array['proyectos'])
 when 'licencias_proyecto' then erp_control.puede_leer_modulos(empresa_id,array['proyectos'])
 when 'pendientes_entrega' then erp_control.puede_leer_modulos(empresa_id,array['proyectos'])
 when 'horas_maquina' then erp_control.puede_leer_modulos(empresa_id,array['proyectos'])
 when 'traslados' then erp_control.puede_leer_modulos(empresa_id,array['proyectos'])
 when 'centros_costo' then erp_control.puede_leer_modulos(empresa_id,array['proyectos','contabilidad','gastos','ingresos'])
 when 'presupuestos' then erp_control.puede_leer_modulos(empresa_id,array['presupuestos_construccion'])
 when 'presupuesto_items' then erp_control.puede_leer_modulos(empresa_id,array['presupuestos_construccion'])
 when 'materiales' then erp_control.puede_leer_modulos(empresa_id,array['proyectos','inventario'])
 when 'articulos_inv' then erp_control.puede_leer_modulos(empresa_id,array['inventario'])
 when 'movimientos_inventario' then erp_control.puede_leer_modulos(empresa_id,array['inventario'])
 when 'gastos' then erp_control.puede_leer_modulos(empresa_id,array['gastos'])
 when 'ingresos' then erp_control.puede_leer_modulos(empresa_id,array['ingresos'])
 when 'cxc' then erp_control.puede_leer_modulos(empresa_id,array['cxc','ingresos'])
 when 'cxp' then erp_control.puede_leer_modulos(empresa_id,array['cxp'])
 when 'pagos_cxp' then erp_control.puede_leer_modulos(empresa_id,array['cxp','gastos'])
 when 'cuentas_bancarias' then erp_control.puede_leer_modulos(empresa_id,array['bancos','gastos','ingresos','cxc','cxp','rrhh'])
 when 'movimientos_bancarios' then erp_control.puede_leer_modulos(empresa_id,array['bancos'])
 when 'cuentas_contables' then erp_control.puede_leer_modulos(empresa_id,array['contabilidad','gastos','ingresos','bancos','inventario','rrhh','activos_fijos','cxc','cxp'])
 when 'diario_contable' then erp_control.puede_leer_modulos(empresa_id,array['contabilidad'])
 when 'diario_partidas' then erp_control.puede_leer_modulos(empresa_id,array['contabilidad'])
 when 'retenciones' then erp_control.puede_leer_modulos(empresa_id,array['contabilidad'])
 when 'cierres_contables' then erp_control.puede_leer_modulos(empresa_id,array['contabilidad'])
 when 'presupuesto_contable' then erp_control.puede_leer_modulos(empresa_id,array['presupuesto_contable'])
 when 'activos_fijos' then erp_control.puede_leer_modulos(empresa_id,array['activos_fijos'])
 when 'mantenimientos' then erp_control.puede_leer_modulos(empresa_id,array['activos_fijos'])
 when 'empleados' then erp_control.puede_leer_modulos(empresa_id,array['rrhh'])
 when 'planillas' then erp_control.puede_leer_modulos(empresa_id,array['rrhh'])
 when 'planilla_empleados' then erp_control.puede_leer_modulos(empresa_id,array['rrhh'])
 when 'vacaciones' then erp_control.puede_leer_modulos(empresa_id,array['rrhh'])
 else false end);


CREATE OR REPLACE FUNCTION erp_control.snapshot()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 perform erp_control.assert_operador();
 return jsonb_build_object(
 'fecha',now(),
 'resumen',jsonb_build_object(
 'empresas',(select count(*) from erp_saas.empresas),
 'empresas_activas',(select count(*) from erp_saas.empresas where activa),
 'usuarios',(select count(distinct usuario_id) from erp_saas.membresias),
 'membresias_activas',(select count(*) from erp_saas.membresias where activa),
 'suscripciones_activas',(select count(*) from erp_saas.suscripciones where estado='activa' and inicio_periodo<=now() and fin_periodo>now()),
 'usuarios_acceso_7d',(select count(*) from auth.users u where u.last_sign_in_at>=now()-interval '7 days' and exists(select 1 from erp_saas.membresias m where m.usuario_id=u.id))
 ),
 'empresas',coalesce((select jsonb_agg(to_jsonb(x) order by x.nombre) from (
 select e.id,e.nombre,e.activa,e.creada_en,
 (select count(*) from erp_saas.membresias m where m.empresa_id=e.id and m.activa) as miembros_activos,
 (select max(u.last_sign_in_at) from erp_saas.membresias m join auth.users u on u.id=m.usuario_id where m.empresa_id=e.id and m.activa) as ultimo_acceso_miembro,
 (select count(*) from erp_multi.cotizaciones q where q.empresa_id=e.id) as cotizaciones,
 (select count(*) from erp_multi.diario_contable d where d.empresa_id=e.id) as asientos
 from erp_saas.empresas e order by e.nombre,e.id limit 500) x),'[]'::jsonb),
 'usuarios',coalesce((select jsonb_agg(to_jsonb(x) order by x.email,x.empresa) from (
 select m.empresa_id,e.nombre as empresa,m.usuario_id,u.email,m.rol,m.activa,u.last_sign_in_at,
 exists(select 1 from auth.mfa_factors f where f.user_id=u.id and f.status::text='verified') as mfa
 from erp_saas.membresias m join erp_saas.empresas e on e.id=m.empresa_id join auth.users u on u.id=m.usuario_id
 order by u.email,e.nombre,m.empresa_id limit 1000) x),'[]'::jsonb),
 'planes',coalesce((select jsonb_agg(to_jsonb(x) order by x.nombre) from (
 select p.codigo,p.nombre,p.precio_mensual,p.moneda,p.publicado,
 (select count(*) from erp_saas.suscripciones s where s.plan_codigo=p.codigo and s.estado='activa' and s.inicio_periodo<=now() and s.fin_periodo>now()) as activas,
 coalesce((select jsonb_agg(pm.modulo_codigo order by pm.modulo_codigo) from erp_saas.plan_modulos pm where pm.plan_codigo=p.codigo),'[]'::jsonb) as modulos
 from erp_saas.planes p) x),'[]'::jsonb),
 'suscripciones',coalesce((select jsonb_agg(to_jsonb(x) order by x.empresa,x.inicio_periodo desc) from (
 select s.id,s.empresa_id,e.nombre as empresa,s.plan_codigo,s.estado,s.precio_mensual_acordado,s.moneda,s.inicio_periodo,s.fin_periodo
 from erp_saas.suscripciones s join erp_saas.empresas e on e.id=s.empresa_id order by s.inicio_periodo desc,s.id limit 1000) x),'[]'::jsonb),
 'ingresos_recurrentes_teoricos',coalesce((select jsonb_agg(to_jsonb(x)) from (
 select moneda,sum(precio_mensual_acordado) as importe from erp_saas.suscripciones where estado='activa' and inicio_periodo<=now() and fin_periodo>now() group by moneda) x),'[]'::jsonb),
 'auditoria',coalesce((select jsonb_agg(to_jsonb(x) order by x.id desc) from (select id,actor,accion,objetivo,creado_en from erp_control.auditoria order by id desc limit 50) x),'[]'::jsonb)
 );
end $function$
;


create table erp_control.altas_pendientes (
 id uuid primary key,
 nombre text not null check(length(nombre) between 1 and 150),
 email text not null check(length(email) between 3 and 254),
 plan text not null references erp_saas.planes(codigo),
 precio numeric not null check(precio between 0 and 1000000 and round(precio,2)=precio),
 dias integer not null check(dias between 1 and 366),
 estado_inicial text not null check(estado_inicial in ('activa','prueba')),
 estado text not null default 'pendiente' check(estado in ('pendiente','completada','cancelada')),
 actor uuid not null,
 creada_en timestamptz not null default now(),
 ultimo_intento timestamptz,
 intentos integer not null default 0
);
alter table erp_control.altas_pendientes enable row level security;
revoke all on erp_control.altas_pendientes from public,anon,authenticated;
create unique index altas_pendientes_nombre_uq on erp_control.altas_pendientes(lower(btrim(nombre))) where estado='pendiente';
create or replace function erp_control.solicitar_alta(p_id uuid,p_nombre text,p_email text,p_plan text,p_precio numeric,p_dias integer,p_estado text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.assert_operador(); n text:=btrim(p_nombre); e text:=lower(btrim(p_email));
begin
 if p_id is null or n is null or length(n) not between 1 and 150 or n~'[[:cntrl:]]' or e is null or length(e)>254 or e!~'^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$' or p_precio is null or p_precio<0 or p_precio>1000000 or round(p_precio,2)<>p_precio or p_dias is null or p_dias not between 1 and 366 or p_estado is null or p_estado not in ('activa','prueba') or not exists(select 1 from erp_saas.planes where codigo=p_plan and publicado) then raise exception 'Datos de alta inválidos' using errcode='22023';end if;
 perform pg_advisory_xact_lock(hashtextextended(lower(n),94231));
 if exists(select 1 from erp_saas.empresas where lower(btrim(nombre))=lower(n)) then raise exception 'Ya existe una empresa con ese nombre' using errcode='23505';end if;
 insert into erp_control.altas_pendientes(id,nombre,email,plan,precio,dias,estado_inicial,actor) values(p_id,n,e,p_plan,p_precio,p_dias,p_estado,a);
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'solicitud_alta',p_id::text,'{}',jsonb_build_object('plan',p_plan));
 return jsonb_build_object('id',p_id,'confirmada',exists(select 1 from auth.users where lower(email)=e and email_confirmed_at is not null));
end $$;
create or replace function erp_control.listar_altas()
returns jsonb language plpgsql security definer set search_path='' as $$
begin perform erp_control.assert_operador();
return coalesce((select jsonb_agg(to_jsonb(x) order by x.creada_en desc) from (
 select p.id,p.nombre,p.email,p.plan,p.precio,p.dias,p.estado_inicial,p.creada_en,p.ultimo_intento,p.intentos,
 case when exists(select 1 from auth.users u where lower(u.email)=p.email and u.email_confirmed_at is not null) then 'confirmada'
 when exists(select 1 from auth.users u where lower(u.email)=p.email) then 'pendiente_correo'
 else 'sin_cuenta' end estado_cuenta
 from erp_control.altas_pendientes p where p.estado='pendiente' order by p.creada_en desc limit 500) x),'[]'::jsonb);
end $$;
create or replace function erp_control.reservar_invitacion(p_id uuid)
returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.assert_operador(); p erp_control.altas_pendientes%rowtype;
begin
 perform pg_advisory_xact_lock(85642177);
 select * into p from erp_control.altas_pendientes where id=p_id and estado='pendiente' for update;
 if not found then raise exception 'Solicitud inexistente' using errcode='22023';end if;
 if exists(select 1 from auth.users u where lower(u.email)=p.email and u.email_confirmed_at is not null) then return jsonb_build_object('estado','confirmada');end if;
 if exists(select 1 from auth.users u where lower(u.email)=p.email) then return jsonb_build_object('estado','pendiente_correo');end if;
 if exists(select 1 from erp_control.altas_pendientes q where q.email=p.email and q.ultimo_intento>now()-interval '10 minutes') or (select count(*) from erp_control.auditoria where accion='intento_invitacion' and creado_en>now()-interval '1 hour')>=10 then raise exception 'Límite de invitaciones; inténtalo más tarde' using errcode='22023';end if;
 update erp_control.altas_pendientes set ultimo_intento=now(),intentos=intentos+1 where id=p_id;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'intento_invitacion',p_id::text,'{}','{}');
 return jsonb_build_object('estado','enviar','email',p.email);
end $$;
create or replace function erp_control.completar_alta(p_id uuid)
returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.assert_operador();p erp_control.altas_pendientes%rowtype;res jsonb;
begin select * into p from erp_control.altas_pendientes where id=p_id and estado='pendiente' for update;
 if not found then raise exception 'Solicitud inexistente o ya completada' using errcode='22023';end if;
 res:=erp_control.alta_empresa(p.id,p.nombre,p.email,p.plan,p.precio,p.dias,p.estado_inicial);
 update erp_control.altas_pendientes set estado='completada' where id=p_id;return res;
end $$;
create or replace function erp_control.cancelar_alta(p_id uuid)
returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=erp_control.assert_operador();
begin update erp_control.altas_pendientes set estado='cancelada' where id=p_id and estado='pendiente';
 if not found then raise exception 'Solicitud inexistente' using errcode='22023';end if;
 insert into erp_control.auditoria(actor,accion,objetivo,antes,despues) values(a,'cancelar_solicitud_alta',p_id::text,'{}','{}');
 return jsonb_build_object('estado','cancelada');
end $$;
create or replace function public.erp_admin_solicitar_alta(p_id uuid,p_nombre text,p_email text,p_plan text,p_precio numeric,p_dias integer,p_estado text) returns jsonb language sql security invoker set search_path='' as $$ select erp_control.solicitar_alta(p_id,p_nombre,p_email,p_plan,p_precio,p_dias,p_estado) $$;
create or replace function public.erp_admin_listar_altas() returns jsonb language sql security invoker set search_path='' as $$ select erp_control.listar_altas() $$;
create or replace function public.erp_admin_reservar_invitacion(p_id uuid) returns jsonb language sql security invoker set search_path='' as $$ select erp_control.reservar_invitacion(p_id) $$;
create or replace function public.erp_admin_completar_alta(p_id uuid) returns jsonb language sql security invoker set search_path='' as $$ select erp_control.completar_alta(p_id) $$;
create or replace function public.erp_admin_cancelar_alta(p_id uuid) returns jsonb language sql security invoker set search_path='' as $$ select erp_control.cancelar_alta(p_id) $$;
revoke all on function erp_control.solicitar_alta(uuid,text,text,text,numeric,integer,text) from public,anon,authenticated;
revoke all on function public.erp_admin_solicitar_alta(uuid,text,text,text,numeric,integer,text) from public,anon,authenticated;
grant execute on function erp_control.solicitar_alta(uuid,text,text,text,numeric,integer,text) to authenticated;
grant execute on function public.erp_admin_solicitar_alta(uuid,text,text,text,numeric,integer,text) to authenticated;
revoke all on function erp_control.listar_altas() from public,anon,authenticated;
revoke all on function public.erp_admin_listar_altas() from public,anon,authenticated;
grant execute on function erp_control.listar_altas() to authenticated;
grant execute on function public.erp_admin_listar_altas() to authenticated;
revoke all on function erp_control.reservar_invitacion(uuid) from public,anon,authenticated;
revoke all on function public.erp_admin_reservar_invitacion(uuid) from public,anon,authenticated;
grant execute on function erp_control.reservar_invitacion(uuid) to authenticated;
grant execute on function public.erp_admin_reservar_invitacion(uuid) to authenticated;
revoke all on function erp_control.completar_alta(uuid) from public,anon,authenticated;
revoke all on function public.erp_admin_completar_alta(uuid) from public,anon,authenticated;
grant execute on function erp_control.completar_alta(uuid) to authenticated;
grant execute on function public.erp_admin_completar_alta(uuid) to authenticated;
revoke all on function erp_control.cancelar_alta(uuid) from public,anon,authenticated;
revoke all on function public.erp_admin_cancelar_alta(uuid) from public,anon,authenticated;
grant execute on function erp_control.cancelar_alta(uuid) to authenticated;
grant execute on function public.erp_admin_cancelar_alta(uuid) to authenticated;
do $dt_seed$ declare c uuid;u uuid; begin
select u0.id,e.id into strict u,c from auth.users u0 join erp_saas.membresias m on m.usuario_id=u0.id join erp_saas.empresas e on e.id=m.empresa_id where lower(u0.email)='info@domusterragt.com' and u0.email_confirmed_at is not null and e.activa and m.activa and m.rol='admin';
if (select count(*) from erp_saas.empresas)<>1 or not exists(select 1 from public.identidad_empresa where empresa_id=c) then raise exception 'PROD_EXPECTED_COMPANY';end if;
if (select count(*) from erp_saas.plan_modulos where plan_codigo='empresarial_interno')<>17 then raise exception 'PROD_PLAN_MODULES';end if;
insert into erp_saas.suscripciones(empresa_id,plan_codigo,estado,precio_mensual_acordado,moneda,inicio_periodo,fin_periodo) values(c,'empresarial_interno','activa',0,'GTQ',now(),now()+interval '1 year');
end $dt_seed$;
-- Keep administration inaccessible until the production application and permissions are verified.

-- Keep new, not-yet-cut-over schemas inaccessible until the front end and final reconciliation pass.
revoke all on all tables in schema erp_multi,erp_control from anon,authenticated,public;
revoke all on all functions in schema erp_multi,erp_control from anon,authenticated,public;
revoke all on all sequences in schema erp_multi,erp_control from anon,authenticated,public;
revoke usage on schema erp_multi,erp_control from anon,authenticated,public;
do $lock_new$ declare f record;begin
for f in select p.oid::regprocedure as sig from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and (p.proname like 'erp_admin_%' or p.proname in ('erp_actividad_ping','erp_plan_contexto')) loop execute format('revoke execute on function %s from public,anon,authenticated',f.sig);end loop;
end $lock_new$;
