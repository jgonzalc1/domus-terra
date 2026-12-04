# Correcciones de activos fijos, nómina y sincronización (diciembre de 2026)

## Activos fijos e ingresos
Cuentas verificadas contra el catálogo existente: 1110 clientes, 1102 banco,
2110 débito fiscal IVA, 1210 depreciación acumulada, 4201 ganancia, 6210 pérdida.
CxC equivale al importe de la factura (precio + IVA); baja el costo completo
del activo, se reconoce la depreciación acumulada y el resultado de venta.
Pruebas de venta con ganancia, al valor en libros y con pérdida, sin usar banco
como cuenta de clientes. La cuenta de débito fiscal también se corrige en facturas ordinarias.

## Nómina
Diez cuentas nuevas: 2114 IRTRA por pagar, 2115 INTECAP por pagar; 6151 y
6152 con sufijos ADM, DIS, OBR, VTA. IDs estables en aplicación y nube.
El empleador confirma independientemente la aplicabilidad de los dos aportes.
Se registran gastos por departamento y pasivos separados, sin disminuir el
líquido del empleado. Los totales y detalles normalizados en Supabase incluyen
ambos aportes; se revisa la conciliación de los pasivos al confirmar la transacción.

Asistente de cálculo: IGSS 4.83% laboral, 10.67% patronal, IRTRA 1% e INTECAP
1% en sus bases respectivas revisadas. No presupone bases afectas ni salario
mínimo, y solicita cotejar el resultado con planilla electrónica.
Horas extraordinarias: mínimo 150% de la hora ordinaria aprobada; no se
supone la jornada ni un divisor fijo. No valida el máximo diario sin registro diario.
ISR: proyección de renta neta anual afecta y cuotas deducibles revisadas;
Decreto 13-2026, deducción extraordinaria Q3,024 para 2026, total personal
Q51,024; desde 2027 el importe anual publicado por SAT se debe introducir,
no se presume. Tramos de Art. 73 de Decreto 10-2012.
La proyección presenta impuesto anual, referencia mensual, retención acumulada,
saldo/exceso; la retención del período se revisa y confirma. No sustituye el
procedimiento SAT de liquidación de cierre, devolución/exceso ni la verificación
de situaciones especiales. Acumulados por empleado excluyen planillas anuladas.

Fuentes oficiales consultadas:
- https://www.igssgt.org/noticias/2022/10/03/el-igss-fija-cuota-minima-de-contribuciones-a-la-seguridad-social/
- https://www.igssgt.org/wp-content/uploads/2026/11/IGSS-EN-CIFRAS-2025-preliminar.pdf
- https://www.mintrabajo.gob.gt/wp-content/uploads/2026/06/Codigo-de-Trabajo.pdf
- https://www.congreso.gob.gt/assets/uploads/info_legislativo/decretos/2012/010-2012.pdf
- https://www.congreso.gob.gt/noticias_congreso/16092/2026/

## Consistencia y seguridad
El guardado verificado de diario, banco y planilla usa una sola RPC invoker
con CAS y controles de sesión AAL2. Un conflicto revierte el lote completo.
Las restricciones diferidas de PostgreSQL previenen asientos de nómina
huérfanos y planillas pagadas sin movimiento y conciliación; el servidor
rechaza solapamientos de períodos. Las otras tablas mantienen su circuito
existente. No se ordenan transferencias reales. La caché local aún no es
una base transaccional ni está cifrada; se recomienda el perfil privado del
administrador y no compartirlo. El acceso RRHH comprueba RLS + MFA antes
de abrir el módulo. Los roles futuros del catálogo de SaaS no otorgan
acceso a la base operativa hasta implementar aislamiento por empresa;
no se creó ni habilitó otro usuario.

## Pruebas
Ejecutar `node tests/nomina-auditoria.cjs`, `node tests/nomina-transaccion.cjs`,
`node tests/ciclo-activo-fijo.cjs`, y el conjunto `tests/*.cjs`.
Las pruebas antiguas H01/H02 y módulos se actualizaron al contrato vigente
(sin omitir fallos). La base de producción se verificó en una transacción
revertida, con devengo, pago, partidas, aportes normalizados, rechazo de
asiento huérfano, solapamiento y acceso ajeno/AAL1. No se dejó ningún
registro ficticio. Se conserva el plan Free.
