# Aislamiento multiempresa — desarrollo, no producción

Fecha: 2026-12-05.

## Estado
- `01_estructura_prototipo.sql` crea un esquema paralelo `erp_multi` con 40 tablas operativas vacías y una tabla nueva de auditoría. La empresa es obligatoria en cada fila, la clave primaria incluye empresa, 40 relaciones existentes se convierten a claves foráneas compuestas y el código contable es único por empresa. Los cambios de empresa de un registro se bloquean; la auditoría solo permite lectura al administrador de la empresa. No se concede acceso al esquema ni se expone a la API.
- `02_pruebas_aislamiento_ficticio.sql` reproduce la estructura contra dos empresas activas ficticias y una inactiva, en una transacción que se revierte. No utiliza registros de empresas reales. Resultado en PostgreSQL 17: 25/25 aserciones. Se verificó al finalizar que no quedaron esquemas de ensayo y que las cantidades de control en producción permanecieron iguales.
- `src/multiempresa/tenant-context.mjs` es un módulo de desarrollo para seleccionar empresa, validar una respuesta de autorización, separar caché por usuario y empresa, filtrar las lecturas y descartar respuestas de contextos anteriores. Incluye contexto de lectura, identidad, guardado CAS, guardado contable y respaldo con empresa explícita; no está integrado al ERP productivo. Resultado: 26/26 pruebas de contexto.

- `03_contabilidad_prototipo.sql`: 9 funciones y 14 disparadores adaptados, cuenta de cada partida del diario referenciada por empresa, bloqueos contables por empresa. `04_pruebas_contabilidad_ficticia.sql`: 20/20 aserciones.
- `05_rpc_prototipo.sql`: guardado CAS y lote contable con actor y empresa explícitos, respaldo empresarial formato 3, sin preferencias personales. `06_pruebas_rpc_ficticias.sql`: 21/21 aserciones.
- Las tres suites SQL son pruebas transaccionales alternativas; cada una crea y revierte su propio esquema de ensayo. No ejecutar en una base con un esquema de ensayo existente.

- `src/multiempresa/supabase-tenant-adapter.mjs`: adaptador hacia la futura API de Supabase, explícitamente acotado a empresa y actor autenticado; 10/10 pruebas con SDK simulado. No está conectado al esquema real.
- `multiempresa-preview.html` y módulos `preview-ui.mjs`, `demo-fixtures.mjs`, `report-model.mjs`: demostración local con dos empresas ficticias y una versión beta común. Incluye selector, métricas, alta de cliente ficticio en memoria, Diario General, impresión y archivo XLSX. 7/7 pruebas del modelo de demostración e informes. No utiliza tokens, almacenamiento del ERP ni llamadas de red a Supabase.
- Ejecutar pruebas de Node desde la raíz: `node --test tests/multiempresa/*.test.mjs`. Resultado 43/43 en esta etapa. La pantalla no se ha validado en un navegador completo porque no está instalado el binario del navegador local, ni está publicada. Para un entorno de desarrollo puede servirse la raíz por HTTP local y abrir `multiempresa-preview.html`; no fusionar a main como si fuera implementación productiva.


## Integración preliminar del ERP completo

- El `index.html` de esta rama incorpora el selector de empresa para administradores con MFA, la validación de membresía, caché separada por usuario y empresa, bloqueos específicos de sincronización y recarga del documento al cambiar de empresa. Las consultas, RPC y exportación de respaldos pasan por el contexto seleccionado. La hidratación inicial rechaza filas de otra empresa o cachés no conciliadas. No implica que todos los módulos o cálculos hayan sido validados funcionalmente.
- `assets/legacy-tenant-bridge.js`: puente de acceso con lista permitida de tablas/RPC, filtros y claves compuestas; `tests/multiempresa/legacy-tenant-bridge.test.cjs`: 24/24 pruebas de integración del adaptador con almacenamiento/SDK simulados. Ejecutar `node --test tests/multiempresa/*.test.*`. El código JS integrado se comprobó por sintaxis, no por ejecución en navegador real.
- `07_contexto_ui_prototipo.sql`: contratos de permisos y nómina, preferencias del dashboard por empresa y usuario. `08_pruebas_contexto_ui_ficticio.sql`: 14/14 pruebas SQL en una transacción revertida con identidades ficticias. Acumulado: 80 pruebas SQL + 67 pruebas de JS = 147 comprobaciones satisfactorias.
- Configuración de desarrollo: `assets/tenant-stage-config.js` queda deshabilitado, sin URL ni clave. El ERP bloquea expresamente el host de producción. No usar la clave de servicio en un navegador. No habilitar el entorno antes de contar con un proyecto de pruebas separado, provisionar esquema y membresías MFA ficticias, y asignar privilegios mínimos y exposición API solo en ese proyecto.
- Documentos adjuntos de proyectos siguen deshabilitados: el contrato anterior identifica actor/proyecto, no empresa; requiere bucket privado con ruta por empresa y políticas propias, además de probar respaldos de archivos. El almacenamiento local separado no cifra registros; reevaluar datos de nómina y cierre de sesión antes de habilitar clientes reales.
- Estado a 2026-12-05: producción sin cambios, no se publica esta rama. Conteos de control: 18 asientos, 36 partidas, 2 planillas, 1 empresa y 45 tablas públicas RLS activas; ningún esquema de ensayo persistente. Un único proyecto Supabase disponible; no se ha provisionado un nuevo proyecto ni incurrido en gastos.

## Restricciones
No ejecutar el prototipo en producción ni añadirlo al directorio de migraciones automáticas. No conectar clientes reales ni exponer el esquema en PostgREST. No copy/paste de credenciales, no migración de filas actuales, no eliminación de tablas. El módulo de cliente no sustituye RLS y la separación de claves de caché no equivale a cifrado.

La composición de tablas usa el esquema actual como plantilla sin copiar filas. Copia definiciones y restricciones de comprobación, no los disparadores contables ni todos los índices secundarios. El modelo de autorización usa las membresías y roles activos de `erp_saas`, no el esquema comercial `domus_saas`. Solo admin habilitado con MFA en este prototipo. El usuario miembro de varias empresas puede leer las que le correspondan a nivel de base de datos, pero toda consulta de interfaz debe operar con una empresa seleccionada. No otorgar permisos de eliminación sobre diario, partidas, cierres o auditoría.

## Antes de incorporar un cliente real
1. Validar las referencias no declaradas como FK en el esquema de origen y los identificadores incluidos en JSON. Las relaciones candidatas siguientes requieren validación de su significado y de datos huérfanos antes de crear restricciones:
   - `activos_fijos.gasto_id` → `gastos.id`
   - `cxc.asiento_id` → `diario_contable.id`
   - `cxc.ingreso_id` → `ingresos.id`
   - `cxp.asiento_id` → `diario_contable.id`
   - `gastos.asiento_id` → `diario_contable.id`
   - `gastos.banco_id` → `cuentas_bancarias.id`
   - `gastos.oc_id` → `ordenes_compra.id`
   - `ingresos.asiento_id` → `diario_contable.id`
   - `ingresos.banco_id` → `cuentas_bancarias.id`
   - `ingresos.activo_venta_id` → `activos_fijos.id`
   - `movimientos_bancarios.asiento_id` → `diario_contable.id`
   - `movimientos_bancarios.banco_destino_id` → `cuentas_bancarias.id`
   - `movimientos_bancarios.pago_id` → `pagos_cxp.id`
   - `movimientos_inventario.oc_id` → `ordenes_compra.id`
   - `movimientos_inventario.proyecto_id` → `proyectos.id`
   - `planillas.asiento_id`: agrupación lógica de nómina (no crear FK a diario_contable.id).
   - `proyectos.cotizacion_id` → `cotizaciones.id`
   - `retenciones.asiento_id` → `diario_contable.id`
   - `diario_partidas.cuenta_codigo`: FK compuesta implementada en el prototipo contable. Revisar referencias polimórficas y otros identificadores embebidos.
2. Prototipo de disparadores, cierre, diario y nómina desarrollado y probado. Revisar cobertura de validaciones de detalle, concurrencia en sesiones reales y privilegios antes de habilitar el acceso. El campo planillas.asiento_id es actualmente un identificador lógico de agrupación, no una FK al diario; se conserva esa semántica.
3. Prototipo RPC y respaldo empresarial desarrollado y probado. Integración preliminar en la rama de desarrollo; falta verificar cifrado, restauración, las concesiones mínimas y el alcance de preferencias personales con el navegador y API reales.
4. Prototipo de contexto, adaptador y demostración visual listo. El index.html ya incorpora un puente de contexto empresarial, bloqueo al cambiar, preferencias por empresa/usuario y recarga. Falta la validación funcional de cada módulo e informe con sesiones reales de prueba.
5. Probar dos cuentas de prueba reales con MFA en un entorno aislado mediante toda la interfaz, y todos los módulos. Verificar reingreso, cambio, sesiones caducadas, respaldo/restauración y que la empresa ajena no aparece ni en reportes ni en exportaciones. No habilitar roles nuevos antes de probar su matriz de permisos.
6. Preparar migración conservadora con inventario de registros, conciliación de saldos y respaldo cifrado verificado. Copiar solo a la empresa autorizada, comprobar equivalencia y obtener aprobación específica antes del cambio de producción. Dejar una ruta de reversión.

El proyecto público y su operación actual se mantienen intactos. La rama de desarrollo no se fusiona a main hasta pasar las pruebas.

## Validación operativa del ambiente aislado — 2026-12-05

El proyecto de pruebas separado (`yiulhfouvwdlmtpfckhs`) está activo. La estructura `09_stage_base_exclusiva.sql` contiene únicamente definiciones y dos empresas ficticias. `10_stage_permisos_minimos.sql` habilita privilegios explícitos para authenticated, políticas de membresías, identidad y perfil; no concede acceso anónimo. Configuración PostgREST limitada a los esquemas habituales y erp_multi. `erp_saas` y `erp_template` no se exponen por la API. No aplicar estos scripts a producción.

`11_pruebas_operativas_stage.sql`: 30/30 aserciones ejecutadas contra las tablas **instaladas** en el proyecto de pruebas, con transacción revertida e identidades sin contraseña utilizadas solo para simular claims de sesión en PostgreSQL. Se insertaron y comprobaron clientes y asientos con IDs iguales en dos empresas, lecturas y escrituras cruzadas, RPC, respaldo, MFA, anónimo y doble membresía. No equivale a una autenticación real de Supabase Auth. HTTP real anónimo a `erp_multi.clientes` devolvió 401/42501 (permiso denegado).

El `index.html` de esta rama y `assets/tenant-stage-config.js` se conectan exclusivamente al proyecto de pruebas mediante clave publicable. Puente mejorado: filtros contradictorios rechazados, respuestas fuera de contexto rechazadas, consultas pendientes descartadas tras bloquear, no se expone el objeto query sin envoltura. 30/30 pruebas del puente (6 nuevas), 8/8 pruebas de funciones reales del selector/sesión extraídas del HTML y ejecutadas con SDK de prueba. Aún no se realizó login real AAL2 ni ejecución integral de navegador. El administrador de dos empresas tiene permisos legítimos sobre ambas; la interfaz restringe el contexto seleccionado. Ambas empresas son ficticias y no existen usuarios persistentes aún.

Pendiente: crear cuentas ficticias por el panel de Auth, inscribir MFA, verificar API HTTP con JWT reales y recorrer módulos en navegador, incluyendo cotizaciones, exportación, respaldo y cambio de empresa. Mantener rama sin publicar ni fusionar. La función temporal de alta mediante service-role no se desplegó; se usará el flujo seguro del panel. Conteo de cierre: producción 18 asientos, 36 partidas, 2 planillas y 1 empresa; pruebas 2 empresas, 0 usuarios, 0 asientos y 43 tablas con RLS forzada. Asesores: solo avisos INFO de tablas intencionalmente cerradas.
