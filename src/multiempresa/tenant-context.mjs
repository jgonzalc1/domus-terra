// Prototipo de contexto multiempresa. No conectar al ERP productivo hasta activar y probar el esquema aislado.
// La seguridad real depende de las políticas RLS del servidor; este módulo evita errores de alcance en el cliente.
const UUID=/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const SAFE_KEY=/^[a-z][a-z0-9_]{0,79}$/;
const MUTABLE=new Set(["clientes","proveedores","proyectos","cotizaciones","cuentas_contables","cuentas_bancarias","activos_fijos","empleados","articulos_inv","presupuestos","presupuesto_items","ordenes_compra","gastos","pagos_cxp","ingresos","cxc","cxp","movimientos_bancarios","movimientos_inventario","retenciones","seguimiento","diario_contable","planillas","vacaciones","mantenimientos","centros_costo","crm_leads","bitacora_obra","ordenes_cambio","fianzas","licencias_proyecto","pendientes_entrega","horas_maquina","traslados","presupuesto_contable","cierres_contables"]);
const TABLES=new Set(["activos_fijos","articulos_inv","bitacora_obra","centros_costo","cierres_contables","clientes","contactos","cotizaciones","crm_leads","cuentas_bancarias","cuentas_contables","cxc","cxp","diario_contable","diario_partidas","empleados","fianzas","gastos","horas_maquina","ingresos","licencias_proyecto","mantenimientos","materiales","movimientos_bancarios","movimientos_inventario","ordenes_cambio","ordenes_compra","pagos_cxp","pendientes_entrega","planilla_empleados","planillas","presupuesto_contable","presupuesto_items","presupuestos","proveedores","proyectos","retenciones","seguimiento","traslados","vacaciones","auditoria_operaciones"]);
function uuid(x){if(typeof x!=='string'||!UUID.test(x))throw new Error('Identificador inválido');return x.toLowerCase();}
function key(x){if(typeof x!=='string'||!SAFE_KEY.test(x))throw new Error('Clave inválida');return x;}
export function createTenantContext({verify,storage,transport}){
  if(typeof verify!=='function'||!storage||!transport||typeof transport.read!=='function')throw new Error('Dependencias incompletas');
  let active=null,generation=0,writes=0;
  function capture(){if(!active)throw new Error('Seleccione una empresa autorizada');return {...active,generation};}
  function assert(scope){if(!active||scope.generation!==generation||scope.actor!==active.actor||scope.empresa!==active.empresa)throw new Error('El contexto empresarial cambió');}
  function cacheKey(scope,name){return 'dt:v2:'+scope.actor+':'+scope.empresa+':'+key(name);}
  function rowsInScope(rows,scope){if(!Array.isArray(rows)||rows.some(row=>!row||row.empresa_id!==scope.empresa))throw new Error('Respuesta fuera de la empresa seleccionada');return rows;}
  function checkChanges(changes,scope){if(!Array.isArray(changes)||changes.length<1||changes.length>100)throw new Error('Lote inválido');const ids=new Set();return changes.map(ch=>{if(!ch||typeof ch!=='object'||!Object.hasOwn(ch,'expected')||!ch.new||typeof ch.new!=='object'||typeof ch.new.id!=='string'||!ch.new.id.trim()||ids.has(ch.new.id))throw new Error('Identidad de registro inválida');ids.add(ch.new.id);if(Object.hasOwn(ch.new,'empresa_id')&&ch.new.empresa_id!==scope.empresa)throw new Error('Empresa del registro inválida');if(ch.expected!==null&&(!ch.expected||ch.expected.id!==ch.new.id||ch.expected.empresa_id!==scope.empresa))throw new Error('Versión empresarial inválida');return {expected:ch.expected,new:{...ch.new,empresa_id:scope.empresa}};});}
  return Object.freeze({
    async select(actor,empresa){
      if(writes>0)throw new Error('Espere la confirmación del guardado antes de cambiar de empresa');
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
      const rows=await transport.read({actor:scope.actor,schema:'erp_multi',table,empresa_id:scope.empresa});
      assert(scope);return rowsInScope(rows,scope);
    },
    async identity(){const scope=capture();if(typeof transport.identity!=='function')throw new Error('Identidad no disponible');const row=await transport.identity({actor:scope.actor,empresa_id:scope.empresa});assert(scope);if(!row||row.empresa_id!==scope.empresa)throw new Error('Identidad de empresa inválida');return row;},
    async sync(table,changes){const scope=capture();if(!MUTABLE.has(table)||typeof transport.sync!=='function')throw new Error('Tabla no autorizada para sincronización');const lote=checkChanges(changes,scope);writes++;try{const rows=await transport.sync({actor:scope.actor,empresa_id:scope.empresa,table,changes:lote});assert(scope);rowsInScope(rows,scope);if(rows.length!==lote.length||rows.some((r,i)=>r.id!==lote[i].new.id))throw new Error('Respuesta de guardado incompleta');return rows;}finally{writes--; }},
    async syncAccounting(lots){const scope=capture(),names=['diario_contable','movimientos_bancarios','planillas'];if(!lots||Object.keys(lots).length!==3||names.some(t=>!Array.isArray(lots[t])||lots[t].length>1000)||typeof transport.syncAccounting!=='function')throw new Error('Lote contable inválido');const scoped={};for(const t of names){const ids=new Set();scoped[t]=[];for(let i=0;i<lots[t].length;i+=100){for(const x of checkChanges(lots[t].slice(i,i+100),scope)){if(ids.has(x.new.id))throw new Error('ID duplicado en lote');ids.add(x.new.id);scoped[t].push(x);}}}writes++;try{const result=await transport.syncAccounting({actor:scope.actor,empresa_id:scope.empresa,lots:scoped});assert(scope);if(!result||Object.keys(result).length!==3)throw new Error('Respuesta contable inválida');for(const t of names){rowsInScope(result[t],scope);if(result[t].length!==scoped[t].length||result[t].some((r,i)=>r.id!==scoped[t][i].new.id))throw new Error('Confirmación contable incompleta');}return result;}finally{writes--; }},
    async backup(){const scope=capture();if(typeof transport.backup!=='function')throw new Error('Respaldo no disponible');const result=await transport.backup({actor:scope.actor,empresa_id:scope.empresa});assert(scope);if(!result||result.format!==3||result.empresa_id!==scope.empresa||!result.tables||Array.isArray(result.tables))throw new Error('Respaldo empresarial inválido');const expected=[...TABLES,'identidad_empresa'];if(Object.keys(result.tables).length!==expected.length||expected.some(t=>!Object.hasOwn(result.tables,t)))throw new Error('Respaldo empresarial incompleto');for(const rows of Object.values(result.tables))rowsInScope(rows,scope);return result;}
    
  });
}
