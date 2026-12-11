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
