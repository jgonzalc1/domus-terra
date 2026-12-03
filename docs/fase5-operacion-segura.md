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
