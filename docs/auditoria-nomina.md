# Auditoría del ciclo de nómina

Prueba ficticia reproducida antes de cambiar fórmulas (no es cálculo fiscal):
salario mensual Q6,000, bono Q250, 8 horas extras, otros ingresos Q100,
sin otras deducciones. La versión anterior pagaba Q300 de extras en mensual
y Q600 distribuyendo 4 horas por quincena; netos Q6,274.69 y Q6,574.69
respectivamente, antes del redondeo por período. El divisor de quincena era 120
a pesar de usar salario mensual. Ahora ambas modalidades usan la tarifa de
hora extra revisada, sin presuponer jornada ni divisor.

Las cuotas e ISR definitivos deben proceder del cálculo autorizado para cada
empleado y período. No se calculan automáticamente para contabilizar; se exige
referencia a su respaldo. La referencia informativa de IGSS patronal se separa
de IRTRA/INTECAP (10.67% IGSS; no confundir con un total de aportes).
Si esos otros aportes aplican, se bloquea la contabilización hasta configurar
sus cuentas y tratamiento. Las demás deducciones requieren cuenta y concepto.
Honorarios se registran por su circuito documental de proveedores, no en planilla laboral.

Cuentas verificadas: 6101 y 6150 por departamento, 2111, 2112, 2113, 2120,
1102 y 1103. Salario y bonificación conservan la convención 30/15 días,
sujeta a revisión del período real. Se rechazan períodos cerrados, importes
inválidos, empleados sin ingreso válido y duplicidad de períodos.

Pago: registro posterior del comprobante real, no orden bancaria. Solo pago
total en Q con referencia única y cuenta bancaria válida. Débito 2120, crédito
banco, movimiento y vínculo; no se admiten duplicados. Anulación de planilla
no pagada en período abierto: conservar detalle/asientos con estado anulado
y motivo; excluir de acumulados. Una planilla pagada no se anula sin conciliación
de reversión bancaria. No se autoriza un pago de prueba real.

RLS: administrador con AAL2 autorizado; administrador AAL1 y otro usuario AAL2
sin acceso. Inspección y prueba de transacción revertida, sin datos ficticios
persistentes. La caché local y el control multiusuario de RRHH no son todavía
un almacenamiento confidencial multiempresa. Las escrituras de planilla, diario
y banco se sincronizan por separado; verificar conciliación antes del uso real.

Pruebas: node tests/nomina-auditoria.cjs. Incluye resultado mensual/quincenal
igual al usar tarifa y retenciones ficticias revisadas equivalentes, centavos,
periodos, deducciones, conciliación 2120, pago, rechazo de repetición, anulación
y acumulados. Los valores de prueba no son una recomendación fiscal.

**Actualización:** las cuentas de IRTRA/INTECAP, el asistente de cálculo, los acumulados individuales y la sincronización atómica descritos como pendientes en este documento fueron implementados posteriormente. Ver [correcciones-contables-nomina.md](correcciones-contables-nomina.md).
