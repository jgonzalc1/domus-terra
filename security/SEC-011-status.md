# SEC-011 — Portal del Arquitecto · Registro

Fecha de inicio: 14 de diciembre de 2026 (Guatemala). Diagnóstico de la Fase 1: https://claude.ai/artifact/3qwJBRepMTamvYTC13Ebkx

## Decisiones del propietario (14-dic-2026)
- El arquitecto usa el rol existente `proyectos` («Proyectos y obra»); no se crea un rol nuevo.
- Sin gastos ni pagos por ahora: Supabase sigue en plan gratuito y no se usa IA de pago (volumen esperado: 3 a 10 documentos al mes).
- El portal separa **comprometido** de **ejecutado**. El cálculo de la pestaña Costos del ERP no cambia.
- Alcance de la primera versión aprobado: rol y asignaciones, inicio de sesión con MFA y selector de proyectos, dashboards en modo consulta, avance y bitácora con fotos, y carga de documentos con revisión manual.
- El ERP se publica en https://erp.domusterra.net (PR #37).

## Plan de la Fase 2 (un PR por paso; ninguno se aplica en producción sin autorización)
1. **Acceso por proyecto** (este PR): migración `20261215035609_portal_arquitectos_acceso.sql`, pruebas en `tests/portal-arquitectos/`.
2. Invitación del arquitecto desde el ERP (Edge Function `erp-invitar-equipo`, sección «Equipo de obra» en Configuración) y página `arquitectos.html` en modo consulta.
3. Registro de avance con historial y bitácora con fotos (Storage privado por empresa/proyecto).
4. Carga de facturas y cotizaciones con bandeja de revisión manual en el ERP.

## PR 1 — Acceso por proyecto
### Qué cambia
- Habilita `erp_saas.roles_catalogo.proyectos` (auditado con el operador activo).
  - No abre ninguna tabla del ERP: las políticas RLS de `erp_multi` siguen exigiendo `es_admin_empresa()` (solo `admin`).
  - `index.html` sigue listando solo membresías `admin` (`erpTenantListCompanies`), así que un arquitecto no puede entrar al ERP.
- Tabla `erp_multi.proyecto_asignaciones`, sin llave foránea a `proyectos`, porque el ERP reescribe esos registros al sincronizar. Tiene RLS y no da permisos a `anon` ni a `authenticated`.
- Tabla `erp_control.invitaciones_equipo`: el correo se guarda en minúsculas, vence a los 7 días, admite 20 invitaciones por día por empresa y no repite un envío al mismo correo antes de 2 minutos.
- Funciones internas, sin permiso de ejecución para clientes: `plan_incluye_modulo`, `es_miembro_proyectos`, `puede_ver_proyecto` y `proyecto_cifras`.
- RPC del administrador, que exigen `es_admin_empresa` con MFA:
  - `erp_equipo_reservar_invitacion`
  - `erp_equipo_cancelar_invitacion`
  - `erp_equipo_asignar`
  - `erp_equipo_revocar`
  - `erp_equipo_desactivar`
  - `erp_equipo_listar`
- RPC del servidor (solo `service_role`): `erp_equipo_cerrar_invitacion`.
- RPC del portal. Exigen sesión aal2 vigente, membresía `proyectos` activa, rol habilitado, plan con el módulo `proyectos` y asignación activa:
  - `erp_portal_aceptar_invitaciones`
  - `erp_portal_mis_proyectos`
  - `erp_portal_proyecto`
- Todo cambio de membresía o de asignación queda en `erp_control.auditoria`.

### Definiciones de cifras (`erp_multi.proyecto_cifras`)
| Cifra | Cálculo |
|---|---|
| Presupuesto | Suma de `capitulos[].renglones[].total`, igual que `calcPresupTotal` del ERP |
| Comprometido | Por cada OC del proyecto en estado `aprobada`, `recibida_parcial` o `recibida`: su total menos lo ya facturado con gastos vinculados (`oc_id`), sin bajar de cero. Las OC en `borrador` y `anulada` no cuentan |
| Ejecutado | Gastos del proyecto no anulados, con o sin OC |
| Pagado | Parte del ejecutado en estado `pagado` |
| Por pagar | Ejecutado − pagado |
| Saldo | Presupuesto − comprometido − ejecutado |
| Avance físico | Promedio del avance de las actividades ponderado por su duración en días, igual que `calcAvanceGantt` |
| Avance financiero | Ejecutado / presupuesto |

El portal nunca devuelve bancos, cuentas contables, nómina, configuración ni proyectos no asignados.

### Pruebas
`bash tests/portal-arquitectos/run.sh` levanta un PostgreSQL local con el esquema mínimo de producción y aplica la migración. Las funciones `sesion_multiempresa_vigente` y `es_admin_empresa` son copia literal de producción. Comprueba lo siguiente:
- Anónimo: no puede ejecutar ninguna función.
- Administrador:
  - sin MFA no puede invitar;
  - un administrador de otra empresa no puede invitar, asignar ni revocar;
  - correos y proyectos inválidos se rechazan;
  - hay un límite de reenvío al mismo correo.
- Invitaciones:
  - solo el servidor puede cerrarlas;
  - una persona distinta del invitado no puede aceptarlas;
  - una invitación vencida no se acepta;
  - sin MFA no se aceptan.
- Arquitecto:
  - ve solo los proyectos asignados;
  - no lee las tablas del ERP ni las tablas nuevas;
  - no ejecuta funciones de administrador;
  - no puede cambiar su propio rol.
- Las cifras de un caso de ejemplo cuadran: presupuesto 500 000, comprometido 85 000, ejecutado 200 000, pagado 15 000, saldo 215 000, avance físico 30 % y avance financiero 40 %. Se excluyen las OC en borrador o anuladas y los gastos anulados.
- El acceso se pierde al revocar la asignación, al desactivar al integrante, con un plan sin el módulo `proyectos`, con la sesión vencida y con el rol deshabilitado.

La prueba corre en el workflow `security-check.yml`.

### Reversión del PR 1
Antes de revertir, desactivar a los integrantes con `erp_equipo_desactivar`. Luego ejecutar:
```sql
drop function if exists public.erp_portal_proyecto(uuid,text), public.erp_portal_mis_proyectos(), public.erp_portal_aceptar_invitaciones(),
 public.erp_equipo_listar(uuid), public.erp_equipo_desactivar(uuid,uuid), public.erp_equipo_revocar(uuid), public.erp_equipo_asignar(uuid,uuid,text),
 public.erp_equipo_cancelar_invitacion(uuid), public.erp_equipo_cerrar_invitacion(uuid,text), public.erp_equipo_reservar_invitacion(uuid,text,text[]),
 erp_multi.proyecto_cifras(uuid,text), erp_multi.puede_ver_proyecto(uuid,text), erp_multi.es_miembro_proyectos(uuid), erp_multi.plan_incluye_modulo(uuid,text);
-- Conservar como evidencia (no borrar): erp_multi.proyecto_asignaciones y erp_control.invitaciones_equipo.
update erp_saas.roles_catalogo set habilitado=false where clave='proyectos'; -- con registro en erp_control.auditoria
```
Las membresías `proyectos` que existan quedan sin efecto al deshabilitar el rol.

## PR 2 — Invitación, Equipo de obra y portal en modo consulta
- Se agregó la Edge Function `erp-invitar-equipo` (verify_jwt=true). La base de datos autoriza la invitación con la sesión del usuario mediante `erp_equipo_reservar_invitacion`; la función solo envía el correo y cierra la reserva con `service_role`.
  - Si la persona no tiene cuenta, recibe la invitación de Supabase Auth con enlace a `arquitectos.html`.
  - Si ya tiene cuenta, recibe un aviso por Resend y acepta la invitación al iniciar sesión.
- En el ERP, Configuración → «Equipo de obra» (`assets/equipo-obra.js`) permite invitar, asignar o quitar proyectos, desactivar el acceso y cancelar invitaciones. La pestaña solo aparece si el plan incluye `proyectos`.
- La página `arquitectos.html` (`assets/arquitectos.js` y `assets/arquitectos.css`):
  - CSP estricta, sin scripts en línea, con SRI en supabase-js 2.120.0 y solo la clave publicable.
  - Sesión guardada en sessionStorage, cierre por 30 minutos de inactividad y doble factor obligatorio, con alta del factor en el primer ingreso.
  - Recuperación de contraseña y lectura únicamente mediante `erp_portal_*`.
  - Vistas: resumen, presupuesto, cronograma, compras y facturas, y bitácora.
  - Al cambiar de proyecto, la vista se vacía antes de cargar el nuevo.
- Pruebas: `node tests/portal-arquitectos-interfaz.cjs` (en CI). Además, revisión visual con datos simulados a 1440 px y 390 px: sin errores de consola y sin desbordamiento horizontal.
- **Activado el 15-dic-2026** (decisión del propietario, 21:51 Guatemala):
  - migración aplicada como versión `20261215035609`, con el md5 de las 14 funciones verificado contra la copia local;
  - `erp-invitar-equipo` v1 desplegada (verify_jwt=true; el código desplegado coincide con el del repositorio);
  - rol `proyectos` habilitado, con su registro en la auditoría.

## PR 3 — Avance y bitácora con fotos desde la obra
- **Diseño:** el portal no escribe en las tablas que sincroniza el ERP (`proyectos`, `bitacora_obra`). Si lo hiciera, la sincronización CAS del ERP se pausaría por conflicto. Los reportes quedan en tablas propias:
  - `erp_multi.portal_avances`
  - `erp_multi.portal_bitacora`
  - `erp_multi.portal_fotos`
- **Revisión en el ERP:** el administrador revisa en Configuración → Equipo de obra → «Reportes de obra».
  - «Aplicar en el proyecto» cambia el avance de la actividad en el ERP, que se sincroniza normalmente.
  - «Agregar a la bitácora» crea la entrada local.
  - La decisión queda auditada (`erp_equipo_revisar_reporte`).
- **Fotos:**
  - Se guardan en el bucket privado `portal-obra`: 5 MB máximo; JPEG, PNG o WebP. El navegador reduce cada foto a 1600 px en JPEG al 80 %, unos 300 KB.
  - No hay políticas de Storage para clientes. La Edge Function `erp-portal-fotos` (verify_jwt=true) emite URL firmadas solo después de que la base de datos autoriza con la sesión del usuario: `erp_portal_reservar_foto` para subir y `erp_portal_autorizar_fotos` para ver, durante 10 minutos.
  - Ruta de cada archivo: `<empresa>/<proyecto>/<usuario>/<uuid>.jpg`.
- **Límites:**
  - 60 fotos por día por persona y 300 por día por empresa;
  - 100 avances y 30 bitácoras por día por persona;
  - la fecha de la bitácora debe estar dentro de los últimos 30 días;
  - cada foto se usa una sola vez y debe existir en Storage.
- **Pruebas:** `tests/portal-arquitectos/pruebas-avance.sql`, que se ejecuta con `run.sh` y en CI. Además, revisión visual a 1440 px y 390 px: sin errores y sin desbordamiento (se corrigió un desborde que causaba el campo de archivo oculto).
- **Activación (15-dic-2026, autorizada por el propietario en la tarjeta «Sí, activar el paso 3»):** migración aplicada como versión `20261215041454` (md5 de las 7 funciones igual a la compilación local; bucket privado, 0 políticas de Storage, 0 permisos de tabla para anon/authenticated); `erp-portal-fotos` v1 desplegada (verify_jwt=true, fuente idéntica a la del repositorio).
- **Reversión del PR 3:** eliminar las 7 funciones nuevas y la Edge Function `erp-portal-fotos`. Las tablas y el bucket se conservan como evidencia; si el propietario decide borrarlos, vaciar antes el bucket desde el panel.

### Riesgos conocidos
- **Plan gratuito de Supabase sin respaldos diarios.** Antes de los PR 3 y 4 (fotos y documentos) conviene que el propietario confirme si acepta ese riesgo o prefiere el plan Pro. No se contrata nada sin su autorización.
- **Límite de usuarios del plan.** Cada arquitecto cuenta como usuario. El disparador `cuota_membresia` hace cumplir ese límite.

## PR 5 — Reportes automáticos y correo propio del arquitecto
- **Pedido del propietario (14-dic-2026):** no revisar los reportes en una bandeja aparte; deben entrar solos al proyecto y anularse desde ahí.
- **Incorporación automática** (`assets/equipo-obra.js`): con el ERP abierto en una sesión de administrador con doble factor, cada 2 minutos (y al volver a la pestaña) se consultan los reportes pendientes (`erp_equipo_reportes`):
  - el avance se aplica a la actividad, del más antiguo al más reciente, y queda registrado en `actividad.portalHistorial` con el valor anterior;
  - la bitácora se agrega como entrada local `bit_portal_<id>` con `portalId`, `portalAutor` y `portalFotos` (solo rutas válidas);
  - los cambios viajan por la sincronización normal del ERP; después se marca cada reporte en el servidor. Una importación repetida no duplica nada.
  - Un reporte de un proyecto o actividad que no existe en ese ERP queda pendiente.
- **Anulación dentro del proyecto** (pestaña Bitácora): «Anular» en un avance devuelve la actividad al valor anterior si nadie lo cambió después; en una entrada del portal la quita de la bitácora. Ambos marcan el reporte como `anulado` (nuevo estado; migración `20261215043136`, solo desde aplicado/incorporado, auditado).
- **Bandeja de Configuración retirada.** El portal muestra «En camino al ERP», «Aplicado en el proyecto», «En la bitácora del proyecto» o «Anulado por el administrador».
- **Correo de invitación propio** (`erp-invitar-equipo`): ya no usa la plantilla «invite» de Supabase. `generateLink` crea el enlace de activación y el correo sale por Resend con la plantilla del Portal del Arquitecto. Si el envío falla, la cuenta recién creada se borra para que el reintento funcione. Una cuenta ya activada recibe el aviso de proyectos asignados.
- **Pruebas:** `tests/portal-arquitectos/pruebas-automaticos.sql` (transiciones y permisos de anulación), `tests/portal-reportes-automaticos.cjs` (importación, sin duplicados, anulación y reimportación), guardas en `tests/portal-arquitectos-interfaz.cjs`.
- **Reversión:** volver a la versión anterior de `assets/equipo-obra.js`, `index.html`, `assets/arquitectos.js` y `erp-invitar-equipo`; la migración se revierte como indica su encabezado.
- **Activación (15-dic-2026, autorizada por el propietario en la tarjeta «Sí, publicar ahora»):** migración aplicada como versión `20261215043136` (md5 de `erp_equipo_revisar_reporte` igual al local; sin permiso para anon); `erp-invitar-equipo` v2 desplegada (verify_jwt=true, fuente idéntica a la del repositorio).
