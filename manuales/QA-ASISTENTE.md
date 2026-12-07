# QA interno — asistente y manuales ilustrativos

Fecha: 6 de diciembre de 2026 (Guatemala).
Rama: `desarrollo-interno-manuales-qa`, derivada de `fase-comercial-centro-legal`.
No desplegar ni fusionar con producción antes de la revisión coordinada.

## Resultados de esta intervención

- `node tests/welcome-ui.test.cjs`: seis grupos aprobados sobre las funciones extraídas del index.html de esta rama, mediante DOM y RPC simulados.
- Modo local: persistencia, cambio de usuario/empresa, reinicio y ausencia de RPC.
- Modo nube simulado: carga, marcado, desmarcado, reinicio, respuestas tardías, evento obsoleto de otra sesión, respuesta de empresa incorrecta, denegación RPC y recuperación mediante reintento.
- Plan no vigente y filtrado de enlaces de ayuda por permisos simulados.
- Once manuales nuevos: comprobación estática de HTML (un H1, tres figuras por documento, sin formularios activos ni scripts). Las figuras son maquetas, no capturas ni certificación de comportamiento real.
- `DT_WELCOME_CLOUD=false` se conserva. No se ejecutaron consultas a Supabase ni se activó una función en producción.

## Prueba de aceptación pendiente (staging, dos dispositivos)

Precondiciones: URL de staging confirmada, cuenta y empresa ficticias, MFA verificado, permiso para escribir únicamente progreso de pruebas y segunda combinación independiente. Confirmar que el entorno no utiliza datos de producción. Activar la bandera exclusivamente en una copia de ensayo, no en la rama comercial ni en producción.

| Caso | Acción | Resultado esperado |
|---|---|---|
| A1 | Abrir Inicio guiado en dispositivo A | Carga exitosa, pasos correctos para plan |
| A2 | Marcar un paso y recargar | Selección conservada |
| A3 | Abrir dispositivo B con mismo usuario/empresa, pulsar Actualizar lista | Aparece el progreso de A |
| A4 | Desmarcar desde B y actualizar A | Selección eliminada en ambos |
| A5 | Cambiar a otra combinación usuario/empresa | Lista independiente; no aparecen datos ajenos |
| A6 | Reiniciar solo combinación de prueba A, actualizar B | Ambos ven lista A vacía; combinación independiente intacta |
| A7 | Interrumpir red durante guardado; recuperar conexión | Aviso, edición bloqueada hasta nueva consulta, estado remoto verificado |
| A8 | Cambiar empresa/sesión durante una carga | Respuesta anterior ignorada |
| A9 | Revisar con MFA pendiente o sesión vencida | Acceso no autorizado; no exponer progreso |
| A10 | Abrir Centro de ayuda en Básico, Intermedio y Avanzado | Enlaces correspondientes a módulos disponibles; sin manuales rotos |
| A11 | Abrir manuales en móvil y escritorio, imprimir | Legibles, sin desbordamientos; datos ficticios y rótulo ilustrativo |

No trasladar la bandera activa a producción hasta contar con evidencia de estos casos y conformidad de la revisión. Limpiar únicamente el progreso de las combinaciones de prueba autorizadas cuando termine.

## Capturas

Capturar únicamente en staging con datos ficticios, sin credenciales, QR de MFA, claves, correos reales ni información empresarial real. Sustituir las maquetas solo después de verificar que los controles y etiquetas coinciden con la interfaz.
