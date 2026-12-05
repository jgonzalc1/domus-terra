(function(root){
'use strict';
const UUID=/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const operational=new Set(["activos_fijos","articulos_inv","bitacora_obra","centros_costo","cierres_contables","clientes","contactos","cotizaciones","crm_leads","cuentas_bancarias","cuentas_contables","cxc","cxp","diario_contable","diario_partidas","empleados","fianzas","gastos","horas_maquina","ingresos","licencias_proyecto","mantenimientos","materiales","movimientos_bancarios","movimientos_inventario","ordenes_cambio","ordenes_compra","pagos_cxp","pendientes_entrega","planilla_empleados","planillas","presupuesto_contable","presupuesto_items","presupuestos","proveedores","proyectos","retenciones","seguimiento","traslados","vacaciones","auditoria_operaciones"]),prefs=new Set(['dashboard_preferencias','dashboard_contable_preferencias']);
const RPC=new Set(['erp_sync_cas','erp_sync_nomina_cas','erp_backup_snapshot','erp_mi_contexto_rol','erp_nomina_acceso']);
function uid(v){if(typeof v!=='string'||!UUID.test(v))throw new Error('Identificador inválido');return v.toLowerCase();}
function create(native){
 let bound=null,locked=true;
 function scope(){if(locked||!bound)throw new Error('Seleccione una empresa autorizada');return bound;}
 function prefix(){const x=scope();return 'dt:stage:v1:'+x.actor+':'+x.empresa+':';}
 function key(k){k=String(k);if(!k||k.length>500)throw new Error('Clave inválida');return prefix()+k;}
 function keys(){if(locked||!bound)return [];const p=prefix(),out=[];for(let i=0;i<native.length;i++){const k=native.key(i);if(k?.startsWith(p))out.push(k.slice(p.length));}return out;}
 const storage=Object.freeze({getItem:k=>locked?null:native.getItem(key(k)),setItem:(k,v)=>native.setItem(key(k),String(v)),removeItem:k=>native.removeItem(key(k)),key:i=>keys()[Number(i)]??null,get length(){return keys().length;}});
 function decorate(value,company,user,requireUser=false){const one=row=>{if(!row||typeof row!=='object'||Array.isArray(row))throw new Error('Registro inválido');if(Object.hasOwn(row,'empresa_id')&&row.empresa_id!==company)throw new Error('Empresa del registro inválida');if(requireUser&&Object.hasOwn(row,'user_id')&&row.user_id!==user)throw new Error('Usuario del registro inválido');return {...row,empresa_id:company,...(requireUser?{user_id:user}:{})};};return Array.isArray(value)?value.map(one):one(value);}
 return Object.freeze({
  storage,bind(actor,empresa){actor=uid(actor);empresa=uid(empresa);if(bound&&(locked||bound.actor!==actor||bound.empresa!==empresa))throw new Error('El contexto del documento no puede cambiar; recargue el ERP');if(!bound)bound=Object.freeze({actor,empresa});locked=false;return {...bound};},lock(){locked=true;},bound(){return bound?{...bound}:null;},current(){return locked?null:{...bound};},lockName(){return 'domus-terra-stage-sync:'+scope().actor+':'+scope().empresa;},
  from(client,table){const x=scope(),company=x.empresa,actor=x.actor,isPref=prefs.has(table),isOperational=operational.has(table),identity=table==='identidad_empresa',profile=table==='perfil_usuario';
   if(!isPref&&!isOperational&&!identity&&!profile)throw new Error('Tabla fuera de contrato multiempresa');
   const req=()=>{scope();return (isOperational||isPref?client.schema('erp_multi'):client).from(table);};
   const filter=q=>{if(!profile)q=q.eq('empresa_id',company);if(profile||isPref)q=q.eq('user_id',actor);return q;};
   const row=v=>{if(identity){if(!v||typeof v!=='object'||Array.isArray(v)||(Object.hasOwn(v,'empresa_id')&&v.empresa_id!==company))throw new Error('Identidad empresarial inválida');const {empresa_id,...rest}=v;return rest;}if(profile){if(!v||typeof v!=='object'||Array.isArray(v)||(Object.hasOwn(v,'user_id')&&v.user_id!==actor))throw new Error('Usuario inválido');return {...v,user_id:actor};}return decorate(v,company,actor,isPref);};
   return Object.freeze({
    select(...args){return filter(req().select(...args));},
    insert(v){if(!isOperational||table==='auditoria_operaciones')throw new Error('Inserción no autorizada');return req().insert(row(v));},
    update(v){if(table==='auditoria_operaciones')throw new Error('Auditoría no modificable');return filter(req().update(row(v)));},
    delete(){if(!isOperational||['diario_contable','diario_partidas','cierres_contables','auditoria_operaciones'].includes(table))throw new Error('Eliminación no autorizada');return filter(req().delete());},
    upsert(v,opts={}){if(identity||table==='auditoria_operaciones')throw new Error('Upsert no autorizado');if(profile&&Object.hasOwn(v,'user_id')&&v.user_id!==actor)throw new Error('Usuario inválido');return req().upsert(row(v),{...opts,onConflict:profile?'user_id':isPref?'empresa_id,user_id':'empresa_id,id'});}
   });
  },
  async rpc(client,name,args={}){const x=scope();if(!RPC.has(name))throw new Error('RPC sin contrato de empresa');if(Object.hasOwn(args,'p_actor')&&args.p_actor!==x.actor)throw new Error('Actor incorrecto');if(Object.hasOwn(args,'p_empresa')&&args.p_empresa!==x.empresa)throw new Error('Empresa incorrecta');const requested={...args,p_empresa:x.empresa};if(['erp_sync_cas','erp_sync_nomina_cas','erp_backup_snapshot'].includes(name))requested.p_actor=x.actor;const r=await client.schema('erp_multi').rpc(name,requested);if(locked)throw new Error('La sesión se cerró');return r;}
 });
}
const api=Object.freeze({create});if(typeof module==='object'&&module.exports)module.exports=api;else root.DomusMultiBridge=api;
})(typeof window==='object'?window:globalThis);
