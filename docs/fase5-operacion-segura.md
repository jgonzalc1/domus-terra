# Fase 5 — operación segura (2026-12-03)

## Supabase
- Migraciones aditivas: contratos de presupuestos, partidas, CxP y seguimiento; campo `datos_app` preserva extensiones.
- `erp_sync_cas` es SECURITY INVOKER, restringida a 36 tablas y a la cuenta autenticada. Compara la fila completa bajo bloqueo; no borra filas. Cada lote de hasta 100 filas es atómico; se detiene ante conflicto. La sincronización de varias tablas no es una transacción global.
- `erp_backup_snapshot` es STABLE, SECURITY INVOKER y sólo permite leer las 41 tablas públicas visibles bajo RLS. No incluye objetos externos, credenciales de Auth, esquema DDL ni secretos de plataforma.
- Las pruebas SQL deben ejecutarse con rollback y verificar que no quedan filas de QA. No ejecutar pruebas de escritura en una base con datos reales sin ambiente aislado.

## ERP / Configuración / Respaldo
1. Compare local/Supabase. No deben existir registros exclusivos, diferencias ni errores.
2. Active sincronización automática. Se vincula la caché local a la cuenta y se registran las versiones verificadas. Ejecuta cada 30 segundos mientras el ERP está abierto y visible; usa bloqueo entre pestañas. Se detiene ante conflicto, no borra filas, ni recupera archivos externos. En un nuevo dispositivo primero conciliar; no copiar datos de otra cuenta.
3. Exportar respaldo cifrado: contraseña propia de al menos 12 caracteres. AES-256-GCM con PBKDF2-SHA256, sal aleatoria y 310000 iteraciones. Se verifica descifrado antes de descargar. Guarde contraseña en un gestor seguro e independiente.
4. Para repetición diaria, elija una carpeta externa (idealmente carpeta respaldada y con acceso restringido). El permiso y contraseña se mantienen sólo en memoria; hay que reactivar tras cerrar/recargar el ERP. El respaldo automático no funciona con el navegador cerrado, ni reemplaza un backup PostgreSQL o de objetos.
5. Verificar archivo cifrado comprueba autenticidad, formato, tablas e IDs sin restaurar datos. Ensayar restauración íntegra en un proyecto de prueba antes de iniciar producción real. Mantener también migraciones y respaldo independiente de documentos y Auth.

## MFA y CAPTCHA
- MFA TOTP: comprobar segundo factor, registrar autenticador, ingresar la clave en el dispositivo propio y confirmar código. Autenticación AAL2 requerida en el frontend si hay factor verificado. La política RLS de AAL2 todavía no se impone: activarla después de verificar el factor y probar nuevo inicio de sesión.
- CAPTCHA: integración Turnstile preparada pero desactivada. Crear widget propio en Cloudflare, autorizando el dominio `jgonzalc1.github.io`. Configurar sólo site key pública en `ERP_TURNSTILE_SITE_KEY`. Nunca guardar secret key en GitHub: configurar exclusivamente en Supabase Auth > Bot and Abuse Protection. Activar únicamente después de desplegar la site key y comprobar el widget. Probar inicio de sesión.
- La aplicación no abre datos locales sin una sesión validada por Supabase. No es cifrado de localStorage en reposo, ni aislamiento multiempresa en el dispositivo.

## Simulacro de recuperación — 2026-12-03
Se ejecutó `tests/fase5-restauracion-integral.sql` en Supabase: snapshot obtenido como usuario autenticado y restaurado en tablas temporales aisladas, reconstruyendo tipos, restricciones, índices y claves foráneas internas. Resultado: 41/41 tablas, 208/208 filas, 40 claves foráneas, 0 diferencias, 0 FK externas. ROLLBACK; producción conservó 103 cuentas, 105 eventos de auditoría y 0 clientes. No equivale a restaurar otro proyecto, Auth, Storage ni documentos externos. No se ha configurado todavía una copia externa persistente con contraseña elegida por el propietario.

## Endurecimiento de MFA en el servidor
La interfaz solicita TOTP si hay un factor verificado; eso por sí solo no protege llamadas directas a PostgREST. El script **manual** `supabase/manual/fase5-activar-mfa-aal2.sql` añade políticas restrictivas AAL2 en las 41 tablas. No se ha aplicado: exige un propietario único con TOTP verificado y se niega a proceder si ha cambiado el esquema. Antes: registrar autenticador propio, guardar acceso de recuperación seguro, comprobar inicio de sesión nuevo con código, y sólo entonces activar y ejecutar `tests/fase5-mfa-aal2-db.sql`. Las sesiones AAL1 perderán acceso a registros; las AAL2 conservarán los permisos RLS existentes. El administrador de Supabase conserva acceso de emergencia; no se concede acceso público ni se cambian permisos de Auth.

Validación efectuada en una tabla temporal: `tests/fase5-mfa-politica-temporal.sql` confirmó que AAL1 no puede leer ni escribir a pesar de una política permisiva, mientras AAL2 puede leer e insertar. Rollback sin modificar producción. En la comprobación posterior al simulacro, todavía había 0 factores MFA verificados; por tanto no se instaló la política global.

## Respaldo independiente del navegador (opción de producción)
Se incorporó `scripts/respaldo-postgres.mjs` para programar una copia fuera de GitHub y del propio proyecto Supabase, incluso con el ERP cerrado. Requiere un equipo o servidor de confianza encendido, Node.js, cliente PostgreSQL compatible con la versión del servidor, y un destino externo elegido por el propietario. No se ha programado ni se ha probado contra producción desde este entorno porque no dispone de cliente PostgreSQL ni de las credenciales de conexión.

- Configurar **fuera de Git** un servicio libpq (PGSERVICE), su archivo de contraseña/gestor de secretos y certificado CA de Supabase (PGSSLROOTCERT). Usar conexión directa o pooler de sesión, no de transacciones. El proceso exige TLS `verify-full` y no solicita contraseñas de forma interactiva.
- Elegir una carpeta independiente, preferiblemente con acceso restringido y copias/versionado. Guardar la frase de cifrado (mínimo 16 caracteres) en un archivo privado fuera de Git, con permisos del propietario (0600 en Unix o ACL equivalente en Windows), y configurar `DT_BACKUP_PASSPHRASE_FILE`. No compartir la frase por chat ni guardarla junto a los respaldos.
- Ejecutar `node scripts/respaldo-postgres.mjs backup /ruta/carpeta-externa` para generar un archivo .dterp. El dump custom de las 41 tablas del esquema public (incluyendo estructura, datos, índices, restricciones, políticas y ACL disponibles) se cifra mediante AES-256-GCM con clave derivada por scrypt y sal aleatoria. El archivo final se publica sólo tras descifrado autenticado y validación del catálogo de pg_restore.
- Ejecutar `node scripts/respaldo-postgres.mjs verify /ruta/archivo.dterp` para autenticar el archivo y validar su catálogo. No toca ninguna base de datos.
- Programar el comando backup en el planificador del equipo (Task Scheduler o cron), con la cuenta y entorno de ejecución adecuados. Revisar el resultado diario y la existencia del archivo externo. **No** programarlo en un repositorio público ni colocar credenciales o datos allí.
- El archivo .dterp es distinto del JSON cifrado del ERP. Se excluyen esquemas Auth/Storage, archivos externos y configuración de plataforma. En un proyecto de prueba se debe revisar DDL/roles/usuarios y políticas con UUID, y ensayar una restauración completa con pg_restore antes de certificar recuperación de desastre. La validación de catálogo no equivale a una restauración completa.
