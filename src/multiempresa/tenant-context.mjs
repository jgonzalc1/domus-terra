// Prototipo de contexto multiempresa. No conectar al ERP productivo hasta migrar RPC y sincronización.
// La seguridad real depende de las políticas RLS del servidor; este módulo evita errores de alcance en el cliente.
const UUID=/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const SAFE_KEY=/^[a-z][a-z0-9_]{0,79}$/;
const TABLES=new Set(["activos_fijos","articulos_inv","bitacora_obra","centros_costo","cierres_contables","clientes","contactos","cotizaciones","crm_leads","cuentas_bancarias","cuentas_contables","cxc","cxp","diario_contable","diario_partidas","empleados","fianzas","gastos","horas_maquina","ingresos","licencias_proyecto","mantenimientos","materiales","movimientos_bancarios","movimientos_inventario","ordenes_cambio","ordenes_compra","pagos_cxp","pendientes_entrega","planilla_empleados","planillas","presupuesto_contable","presupuesto_items","presupuestos","proveedores","proyectos","retenciones","seguimiento","traslados","vacaciones","auditoria_operaciones"]);
function uuid(x){if(typeof x!=='string'||!UUID.test(x))throw new Error('Identificador inválido');return x.toLowerCase();}
function key(x){if(typeof x!=='string'||!SAFE_KEY.test(x))throw new Error('Clave inválida');return x;}
export function createTenantContext({verify,storage,transport}){
  if(typeof verify!=='function'||!storage||!transport||typeof transport.read!=='function')throw new Error('Dependencias incompletas');
  let active=null,generation=0;
  function capture(){if(!active)throw new Error('Seleccione una empresa autorizada');return {...active,generation};}
  function assert(scope){if(!active||scope.generation!==generation||scope.actor!==active.actor||scope.empresa!==active.empresa)throw new Error('El contexto empresarial cambió');}
  function cacheKey(scope,name){return 'dt:v2:'+scope.actor+':'+scope.empresa+':'+key(name);}
  return Object.freeze({
    async select(actor,empresa){
      actor=uuid(actor);empresa=uuid(empresa);generation++;active=null;const version=generation;
      const auth=await verify({actor,empresa});if(version!==generation)throw new Error('El contexto empresarial cambió');
      if(!auth||uuid(auth.actor)!==actor||uuid(auth.empresa)!==empresa||auth.aal!=='aal2'||auth.role!=='admin'||auth.enabled!==true)throw new Error('Acceso empresarial denegado');
      active=Object.freeze({actor,empresa});return {...active};
    },
    clear(){generation++;active=null;},
    current(){return active?{...active}:null;},
    cacheRead(name){const scope=capture(),raw=storage.getItem(cacheKey(scope,name));return raw===null?null:JSON.parse(raw);},
    cacheWrite(name,value){const scope=capture(),raw=JSON.stringify(value);if(raw===undefined)throw new Error('Valor no serializable');storage.setItem(cacheKey(scope,name),raw);},
    cacheRemove(name){const scope=capture();storage.removeItem(cacheKey(scope,name));},
    async read(table){
      const scope=capture();if(!TABLES.has(table))throw new Error('Tabla no autorizada en este contexto');
      const rows=await transport.read({schema:'erp_multi',table,empresa_id:scope.empresa});
      assert(scope);if(!Array.isArray(rows)||rows.some(row=>!row||row.empresa_id!==scope.empresa))throw new Error('Respuesta fuera de la empresa seleccionada');
      return rows;
    }
  });
}
