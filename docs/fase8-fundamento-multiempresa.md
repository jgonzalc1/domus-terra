# Fase 8 — fundamento multiempresa

Se implementó en Supabase la base administrativa de empresas y membresías, en un esquema separado de la operación actual. La empresa inicial se asoció al propietario existente con el rol administrador. No se crearon otros usuarios ni se activaron altas públicas.

## Seguridad y validación
- MFA obligatorio, RLS para los nuevos registros, lectura limitada a membresías activas del usuario.
- Sin modificación de roles ni alta de empresas desde el navegador. Las operaciones administrativas permanecen controladas.
- Ensayo transaccional con identidades simuladas: administrador, AAL1, usuario no miembro, membresía inactiva, intentos de autoasignación, empresa sin miembros. Se confirmó el rollback.
- Migración aditiva aplicada y verificada sin alterar tablas operativas, catálogo contable, usuarios ni auditoría existente.
- Se ajustaron las nuevas políticas para evitar advertencias adicionales de rendimiento.
- No se modificó el cliente web ni se habilitó acceso a terceros. La aplicación permanece monousuario hasta completar el aislamiento de todas las operaciones.

## Pendientes
Migración de datos por empresa y relaciones compuestas, contratos de sincronización, auditoría y respaldos por empresa, aislamiento de caché, gestión segura de invitaciones y permisos, interfaz y pruebas de aceptación reales. El registro administrativo no equivale todavía al lanzamiento de SaaS multiempresa.

El historial completo de migraciones está en Supabase. Los detalles internos de la base no se publican en este repositorio público.
