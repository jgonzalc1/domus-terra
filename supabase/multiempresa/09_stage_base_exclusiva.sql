-- Entorno de pruebas exclusivo. Solo definiciones, no filas de producción.
CREATE SCHEMA erp_template;
CREATE SCHEMA erp_saas;
REVOKE ALL ON SCHEMA erp_template,erp_saas FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_saas."empresas" (id uuid DEFAULT gen_random_uuid() NOT NULL, nombre text NOT NULL, activa boolean DEFAULT true NOT NULL, creada_en timestamp with time zone DEFAULT now() NOT NULL, CONSTRAINT "empresas_nombre_check" CHECK (((length(btrim(nombre)) >= 1) AND (length(btrim(nombre)) <= 150))), CONSTRAINT "empresas_pkey" PRIMARY KEY (id));
ALTER TABLE erp_saas."empresas" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_saas."empresas" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_saas."empresas" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_saas."membresias" (empresa_id uuid NOT NULL, usuario_id uuid NOT NULL, rol text NOT NULL, activa boolean DEFAULT true NOT NULL, creada_en timestamp with time zone DEFAULT now() NOT NULL, CONSTRAINT "membresias_beta_solo_admin" CHECK (((NOT activa) OR (rol = 'admin'::text))), CONSTRAINT "membresias_pkey" PRIMARY KEY (empresa_id, usuario_id));
ALTER TABLE erp_saas."membresias" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_saas."membresias" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_saas."membresias" FROM PUBLIC,anon,authenticated;
CREATE TABLE erp_saas."roles_catalogo" (clave text NOT NULL, nombre text NOT NULL, descripcion text NOT NULL, permisos jsonb NOT NULL, habilitado boolean DEFAULT false NOT NULL, CONSTRAINT "roles_catalogo_permisos_check" CHECK ((jsonb_typeof(permisos) = 'array'::text)), CONSTRAINT "roles_catalogo_pkey" PRIMARY KEY (clave));
ALTER TABLE erp_saas."roles_catalogo" ENABLE ROW LEVEL SECURITY;
ALTER TABLE erp_saas."roles_catalogo" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON erp_saas."roles_catalogo" FROM PUBLIC,anon,authenticated;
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
CREATE TABLE public."identidad_empresa" (empresa_id uuid NOT NULL, datos jsonb DEFAULT '{}'::jsonb NOT NULL, logo text DEFAULT ''::text NOT NULL, updated_at timestamp with time zone DEFAULT now() NOT NULL, CONSTRAINT "identidad_empresa_correo_notificaciones_check" CHECK (((NOT (datos ? 'correoNotificaciones'::text)) OR ((jsonb_typeof((datos -> 'correoNotificaciones'::text)) = 'object'::text) AND ((datos -> 'correoNotificaciones'::text) ?& ARRAY['remitente'::text, 'replyTo'::text, 'firma'::text]) AND (((datos -> 'correoNotificaciones'::text) - ARRAY['remitente'::text, 'replyTo'::text, 'firma'::text]) = '{}'::jsonb) AND (jsonb_typeof(((datos -> 'correoNotificaciones'::text) -> 'remitente'::text)) = 'string'::text) AND ((length(((datos -> 'correoNotificaciones'::text) ->> 'remitente'::text)) >= 1) AND (length(((datos -> 'correoNotificaciones'::text) ->> 'remitente'::text)) <= 120)) AND (((datos -> 'correoNotificaciones'::text) ->> 'remitente'::text) !~ '[[:cntrl:]]'::text) AND (jsonb_typeof(((datos -> 'correoNotificaciones'::text) -> 'replyTo'::text)) = 'string'::text) AND ((length(((datos -> 'correoNotificaciones'::text) ->> 'replyTo'::text)) >= 3) AND (length(((datos -> 'correoNotificaciones'::text) ->> 'replyTo'::text)) <= 254)) AND (((datos -> 'correoNotificaciones'::text) ->> 'replyTo'::text) ~ '^[A-Za-z0-9.!_%+_-]+@[A-Za-z0-9.-]+[.][A-Za-z]{2,63}$'::text) AND (jsonb_typeof(((datos -> 'correoNotificaciones'::text) -> 'firma'::text)) = 'string'::text) AND (length(((datos -> 'correoNotificaciones'::text) ->> 'firma'::text)) <= 2000)))), CONSTRAINT "identidad_empresa_datos_check" CHECK (((jsonb_typeof(datos) = 'object'::text) AND (octet_length((datos)::text) <= 32768) AND (NOT (datos ? 'claveCierre'::text)))), CONSTRAINT "identidad_empresa_logo_check" CHECK (((length(logo) <= 1400000) AND ((logo = ''::text) OR (logo ~ '^data:image/(png|jpeg|webp);base64,[A-Za-z0-9+/=]+$'::text)))), CONSTRAINT "identidad_empresa_pkey" PRIMARY KEY (empresa_id));
ALTER TABLE public."identidad_empresa" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."identidad_empresa" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON public."identidad_empresa" FROM PUBLIC,anon,authenticated;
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
CREATE TABLE public."perfil_usuario" (user_id uuid NOT NULL, nombre text DEFAULT ''::text NOT NULL, updated_at timestamp with time zone DEFAULT now() NOT NULL, apellido text DEFAULT ''::text NOT NULL, cargo text DEFAULT ''::text NOT NULL, foto text, preferencias jsonb DEFAULT '{}'::jsonb NOT NULL, CONSTRAINT "perfil_usuario_apellido_check" CHECK ((length(apellido) <= 150)), CONSTRAINT "perfil_usuario_cargo_check" CHECK ((length(cargo) <= 120)), CONSTRAINT "perfil_usuario_foto_check" CHECK (((foto IS NULL) OR ((length(foto) <= 700000) AND (foto ~ '^data:image/(png|jpeg|webp);base64,[A-Za-z0-9+/]+={0,2}$'::text)))), CONSTRAINT "perfil_usuario_nombre_check" CHECK ((length(nombre) <= 150)), CONSTRAINT "perfil_usuario_pkey" PRIMARY KEY (user_id), CONSTRAINT "perfil_usuario_preferencias_check" CHECK (((jsonb_typeof(preferencias) = 'object'::text) AND (length((preferencias)::text) <= 2000) AND ((NOT (preferencias ? 'inicio'::text)) OR ((preferencias ->> 'inicio'::text) = ANY (ARRAY['dashboard'::text, 'contabilidad'::text, 'conectores'::text]))))));
ALTER TABLE public."perfil_usuario" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."perfil_usuario" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON public."perfil_usuario" FROM PUBLIC,anon,authenticated;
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
ALTER TABLE erp_saas."membresias" ADD CONSTRAINT "membresias_empresa_id_fkey" FOREIGN KEY (empresa_id) REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT;
ALTER TABLE erp_saas."membresias" ADD CONSTRAINT "membresias_rol_catalogo_fk" FOREIGN KEY (rol) REFERENCES erp_saas.roles_catalogo(clave);
ALTER TABLE erp_saas."membresias" ADD CONSTRAINT "membresias_usuario_id_fkey" FOREIGN KEY (usuario_id) REFERENCES auth.users(id) ON DELETE RESTRICT;
ALTER TABLE public."identidad_empresa" ADD CONSTRAINT "identidad_empresa_empresa_id_fkey" FOREIGN KEY (empresa_id) REFERENCES erp_saas.empresas(id) ON DELETE RESTRICT;
ALTER TABLE public."perfil_usuario" ADD CONSTRAINT "perfil_usuario_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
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

INSERT INTO erp_saas.roles_catalogo(clave,nombre,descripcion,permisos,habilitado) VALUES('admin','Administrador','Administrador de pruebas','[]'::jsonb,true);
INSERT INTO erp_saas.empresas(id,nombre) VALUES('10000000-0000-4000-8000-000000000001','Empresa Alfa — Pruebas'),('10000000-0000-4000-8000-000000000002','Empresa Beta — Pruebas');
INSERT INTO public.identidad_empresa(empresa_id,datos) VALUES('10000000-0000-4000-8000-000000000001','{"nombreEmpresa":"Empresa Alfa — Pruebas"}'),('10000000-0000-4000-8000-000000000002','{"nombreEmpresa":"Empresa Beta — Pruebas"}');
