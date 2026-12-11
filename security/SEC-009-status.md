# SEC-009 — Registro de seguridad y cierre pendiente

Fecha: 2026-12-10 (Guatemala).

## Evidencia
- SEC-009.4: ejecución 48692758064 exitosa; 20 paquetes instalados mediante npm ci, 617 blobs examinados, cero hallazgos del escáner, dos alertas bajas en la cadena Supabase, tres hashes CDN verificados. Pruebas funcionales confirmadas por el responsable.
- Centro Legal: ejecución 48694845149 exitosa.
- SEC-009.5: ruleset 29246743 activo, eliminación y force push bloqueados. Pendiente activar Pull Requests y check security obligatorio. Requiere administrador; mantener cero aprobaciones obligatorias si hay un único mantenedor y verificar una PR de prueba.
- SEC-009.6: CodeQL JavaScript/TypeScript configurado en commit 8cd2566bf92145ba17734d8c80f4b44f3f43e101. Primera ejecución 48695237579 pendiente de revisión.
- SEC-009.7: GHSA-8r88-6cj9-9fh5; PR #6 de Dependabot actualiza inventario a 2.120.0, no el CDN de producción. No fusionar por separado sin alinear dependencias desplegadas. Probar en entorno aislado sin datos reales: login/logout, MFA, recuperación, renovación, permisos y aislamiento multiempresa, módulos financieros, superadministración y centro legal. Generar SRI de archivos exactos y actualizar controles CDN en el mismo cambio. Revisar auditoría y plan de reversión antes de desplegar.
- SEC-009.8: commit 40acd9cb60d612b848085e2f047060d33c508a6d exige lockfile y checkout fijado por SHA. Permisos mínimos, sin persistencia de credenciales. Validar ejecución 48695237462.
- SEC-009.9: este registro es preliminar, no certifica ausencia de vulnerabilidades. Cerrar únicamente tras comprobar reglas, resultados de CodeQL y remediación o aceptación documentada del riesgo residual por el responsable.

## Evidencias y seguimiento
- https://github.com/jgonzalc1/domus-terra/rules/29246743
- https://github.com/jgonzalc1/domus-terra/actions/runs/48692758064
- https://github.com/jgonzalc1/domus-terra/actions/runs/48694845149
- https://github.com/jgonzalc1/domus-terra/actions/runs/48695237462
- https://github.com/jgonzalc1/domus-terra/actions/runs/48695237579
- https://github.com/jgonzalc1/domus-terra/pull/6

No se modificaron datos ni configuración de Supabase de producción.

## Validación del 10 de diciembre de 2026, 20:11 (Guatemala)
- Ruleset activo verificado mediante API: PR obligatorio, cero aprobaciones, check security obligatorio de GitHub Actions, sin bypass. Prueba de PR pendiente.
- Security checks #19 y #20 exitosos; CodeQL #1 y #2 exitosos, carga SARIF confirmada. Pendiente revisar alertas de CodeQL; éxito del workflow no implica ausencia de hallazgos.

## Cierre SEC-009.6 — 10 de diciembre de 2026 (Guatemala)
- PR #8 fusionado: 3827df7b6a1a0584b0d301e931ad09a8b521ef30.
- Security checks #24 y #25 exitosos; cuatro pruebas aisladas de regresión superadas.
- CodeQL #6 y #7 exitosos.
- Titular confirmó las cuatro pruebas funcionales en navegador a las 20:24.
- Captura de Code scanning de main a las 20:24:57: 0 abiertas, 4 cerradas. Evidencia aportada por el titular; no verificada mediante API de alertas.
- SEC-009.6 cerrado en su alcance; SEC-009.7 y SEC-009.9 pendientes.

---

# SEC-009 — Expediente final de seguridad

Fecha: 10 de diciembre de 2026, Guatemala. Alcance: controles SEC-009.1 a SEC-009.9 del repositorio DOMUS TERRA ERP. No constituye certificación ni prueba de ausencia universal de vulnerabilidades.

| Control | Resultado y evidencia |
|---|---|
| SEC-009.1 | Workflow de seguridad operativo; ejecución final #32 exitosa. |
| SEC-009.2 | Ruleset 29246743 activo, eliminación y force push bloqueados. |
| SEC-009.3 | Titular confirmó secret scanning y push protection nativos; escáner propio examinó 633 blobs, cero hallazgos de formatos seleccionados. Configuración nativa no verificada por API. |
| SEC-009.4 | Inventario fijado, lockfile y SRI; auditoría final sin vulnerabilidades conocidas en inventario. |
| SEC-009.5 | Pull Request obligatorio, check security obligatorio, cero aprobaciones por mantenedor único, sin bypass. PR #7 fusionado como prueba. |
| SEC-009.6 | Cuatro hallazgos altos de CodeQL corregidos por PR #8; captura del titular 20:24:57 confirmó 0 abiertos y 4 cerrados. Cuatro pruebas aisladas y cuatro funcionales exitosas. PR #9 registra evidencia. CodeQL #14 exitoso después de actualización; listado de alertas posterior no accesible por API. |
| SEC-009.7 | PR #10 fusionado, commit a704cc2711887635c261cd45c521ea83bb10dde1. Supabase JS 2.120.0 fijado en inventario y tres HTML. Auditoría npm nivel low: 0 vulnerabilidades. Tres archivos CDN con SRI verificado. Titular confirmó nueve pruebas funcionales con nueva versión a las 20:47:18. |
| SEC-009.8 | Acciones fijadas por SHA, permisos mínimos, checkout sin persistencia, npm ci sin scripts, pruebas y auditoría automatizadas. |
| SEC-009.9 | Informe consolidado; cierre documental sujeto a fusión de este PR y sus controles. |

## Evidencias
- Ruleset: https://github.com/jgonzalc1/domus-terra/rules/29246743
- PR #7: https://github.com/jgonzalc1/domus-terra/pull/7
- PR #8: https://github.com/jgonzalc1/domus-terra/pull/8
- PR #9: https://github.com/jgonzalc1/domus-terra/pull/9
- PR #10: https://github.com/jgonzalc1/domus-terra/pull/10
- Security checks #32: https://github.com/jgonzalc1/domus-terra/actions/runs/48700623438
- CodeQL #14: https://github.com/jgonzalc1/domus-terra/actions/runs/48700623465

## Validación funcional confirmada por el titular
Inicio y cierre de sesión, persistencia de sesión, MFA, recuperación de contraseña, aislamiento multiempresa, módulos financieros, Superadmin y Centro Legal: nueve de nueve exitosas con Supabase JS 2.120.0. Pruebas del titular, no ejecución independiente de navegador por el asistente.

## Riesgo residual y operación
Mantener auditoría semanal y por PR, revisar alertas CodeQL y Dependabot, no descartar hallazgos sin justificación. No se realizó pentest integral ni auditoría independiente de políticas RLS. Cero aprobaciones obligatorias por mantenedor único y CodeQL informativo; revisar si cambia el equipo. No se modificaron base de datos, permisos ni credenciales. Reversión de la actualización mediante PR que revierta conjuntamente inventario, referencias CDN y SRI; no forzar main. PR #6 de Dependabot queda redundante respecto de Supabase; revisar antes de cerrar, no fusionar aisladamente.
