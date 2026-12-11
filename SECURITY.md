# Seguridad de DOMUS TERRA ERP

## Reportar vulnerabilidades

Enviar un reporte privado a info@domusterragt.com. No publicar credenciales, datos empresariales ni pruebas con información de clientes en issues públicos. Incluir descripción, versión afectada, impacto y pasos de reproducción no destructivos.

## Reglas de operación

- No almacenar claves privadas, tokens, credenciales de Recurrente, service_role ni respaldos en GitHub.
- Las claves públicas de Supabase no sustituyen las políticas RLS.
- Las credenciales financieras se gestionan como secretos de Edge Functions en Supabase.
- Revisar cambios de autenticación, autorización y pagos antes de habilitar cobros.
- No efectuar pruebas destructivas en producción.
- Ante exposición de una credencial, revocarla y rotarla de inmediato; eliminarla del archivo no basta.

Los controles pendientes de configuración y pruebas se documentan en el procedimiento de infraestructura.
