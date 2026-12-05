# Validación contra API real de Supabase — 2026-12-05

Solo proyecto aislado `yiulhfouvwdlmtpfckhs`. No publicar ni aplicar a producción.

## Usuarios y resultados
- Tres cuentas ficticias creadas desde Authentication (sin invitaciones) y cuatro membresías: Alfa, Beta y ambas.
- Las tres iniciaron sesión con contraseña, no devolvieron clientes ni membresías en AAL1, y obtuvieron JWT AAL2 tras registrar/verificar TOTP mediante el servicio Auth real.
- 59 comprobaciones HTTP de escritura y lectura, usando tokens AAL2 reales; 17 comprobaciones adicionales con el SDK Supabase 2.47.10 y el código de selector/puente extraído de index.html. Total de estas suites: 76, sin errores.
- Clientes, cotizaciones y asientos con IDs idénticos en ambas empresas se mantuvieron separados. Cotización Alfa Q100 / Beta Q200, asientos con partidas de Q100 y Q200 respectivamente.
- Las consultas a otra empresa retornaron cero filas; INSERT ajeno, suplantación de actor, RPC de empresa ajena y respaldo ajeno fueron rechazados. PATCH/DELETE de cotización ajena afectaron cero filas. Ni el administrador con doble membresía pudo cambiar empresa de un registro. La selección y caché del ERP se comprobaron con las respuestas reales de la API.
- Verificación de conteos: 3 usuarios con MFA verificado, 4 membresías, 2 clientes, 2 cotizaciones, 2 asientos, 4 partidas, 0 registros del intento de cruce. Producción mantiene 18 asientos, 36 partidas, 2 planillas y 1 empresa.
- Las credenciales, tokens y secretos TOTP se conservan fuera del repositorio. Las pruebas live son específicas del proyecto QA y requieren un directorio privado `DT_QA_DIR` con config.json y sessions.json. No subir esos archivos a Git. live_auth.py y live_api.py son inicializaciones de una sola ejecución sobre cuentas sin TOTP y registros QA vacíos; live-erp-sdk.cjs se puede ejecutar con fixtures existentes y JWT válidos. Instalar SDK 2.47.10 en entorno local de pruebas.

## Estado
La navegación integral de todos los módulos todavía está en validación. Las suites HTTP y SDK no certifican por sí solas la presentación visual de informes, impresiones o la recuperación de todas las tablas.

## Incidencias de la primera prueba Chromium
El inicio de sesión, el reto TOTP y la selección de Alfa se ejecutaron en el ERP completo local, conectado mediante HTTPS al proyecto QA. La hidratación se bloqueó correctamente por incompatibilidad de recuperación. Se identificó que el presupuesto NULL de clientes se transformaba en cero y que el fixture SQL del diario no incluía las partidas en `datos_app` tal como las genera el ERP. Se corrigió el mapeo de clientes (commit `5ab5030`), se completaron exclusivamente los dos asientos ficticios por RPC de versión sin alterar importes, y se actualizó la semilla de prueba. Se añadieron 6 regresiones sobre NULL, vacío, cero e importes, todas satisfactorias. La lectura de hidratación se ejecuta ahora en lotes de cuatro comprobando actor, empresa y generación antes y después de cada lote (`a0a7fbc`). La validación estricta no se relajó.

## Segunda ejecución Chromium (posterior a la corrección)
Con el `index.html` verificado por hash `02e52a80854918ff5c65c73dcefb117ef9be4cc8` se reprodujeron inicio de sesión real, MFA TOTP, selector de las dos membresías, carga completa del ERP Alfa y cambio de empresa por el botón de la interfaz. Alfa mostró cliente Alfa, cotización QA-LIVE-QUOTE Q100 y asiento Alfa; tras cambiar a Beta, el ERP cargó cliente Beta, cotización con el mismo identificador Q200 y asiento Beta. Las comprobaciones de ámbito y datos de ambas cachés fueron satisfactorias. El entorno es QA, no producción. Quedan pruebas funcionales de módulos, generación de documentos/impresión y migración controlada de datos antes de publicación.
