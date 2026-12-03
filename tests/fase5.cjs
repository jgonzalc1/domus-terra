const fs=require('fs'),vm=require('vm'),assert=require('assert/strict'),path=require('path');
const html=fs.readFileSync(path.resolve(__dirname,'../index.html'),'utf8');
const src=[...html.matchAll(/<script\b(?![^>]*\bsrc\s*=)[^>]*>([\s\S]*?)<\/script>/gi)].map(m=>m[1]).join('\n');
new vm.Script(src);
const store=new Map(),els=new Map(),getEl=id=>{if(!els.has(id))els.set(id,{style:{},value:'',hidden:false,textContent:''});return els.get(id)};
const ctx=vm.createContext({console:{warn(){},log(){}},crypto:require('crypto').webcrypto,TextEncoder,TextDecoder,atob,btoa,localStorage:{getItem:k=>store.get(k)??null,setItem:(k,v)=>store.set(k,v),key:i=>[...store.keys()][i],get length(){return store.size}},document:{getElementById:getEl,visibilityState:'visible'},navigator:{locks:{request:async(_n,_o,cb)=>cb({})}},mostrarToast(){},actualizarIndicadorConexion(){},authMostrarOverlay:v=>{ctx.overlay=v},authMostrarError:v=>{ctx.authError=v},authMostrarLogout(){},setInterval(){return 1}});
const setup=src.slice(src.indexOf('const TABLE_MAP'),src.indexOf('// Estado de conexión'))+'\nlet _sbConnected=true,_sbInitialized=true,_sbClient;\n'+src.slice(src.indexOf('function getTableName(k)'),src.indexOf('// Inicializar Supabase al cargar la página'))+'\n'+src.slice(src.indexOf('let erpAuthGeneration='),src.indexOf('let erpCloudViewVersion='));
vm.runInContext(setup,ctx);
const run=s=>vm.runInContext(s,ctx);let passed=0;
const check=(label,x,y)=>{assert.deepEqual(JSON.parse(JSON.stringify(x)),y,label);passed++;console.log('OK '+label)};
const rejects=async(label,p,re)=>{await assert.rejects(p,re);passed++;console.log('OK '+label)};
let actor='owner',rows=[],ops=[],mode='',level={currentLevel:'aal1',nextLevel:'aal1'};
const mock={auth:{getUser:async()=>({data:{user:actor?{id:actor,email:'qa'}:null}}),mfa:{getAuthenticatorAssuranceLevel:async()=>({data:level}),listFactors:async()=>({data:{totp:[{id:'factor',status:'verified'}]}})}},from(t){ops.push(['read',t]);const q={select(){return q},order(){return q},range(){return Promise.resolve({data:rows})}};return q},async rpc(n,p){ops.push(['rpc',n,p]);if(mode==='reject')return {error:{message:'conflicto'}};return {data:p.p_changes.map(c=>({...c.expected,...c.new}))}}};
ctx.mock=mock;run('_sbClient=mock');
(async()=>{
for(const [key,record,fields] of [
 ['presupuestos',{id:'p',numero:'P1',clienteId:'c',total:'100',extra:'QA'},{cliente_id:'c',total:100}],
 ['presupuesto_items',{id:'i',presupuestoId:'p',descripcion:'QA',precioUnitario:'20',cantidad:2},{presupuesto_id:'p',precio_unitario:20}],
 ['cxp',{id:'c',concepto:'QA',montoOriginal:100,montoPagado:20,saldo:80},{monto_original:100,monto_pagado:20}],
 ['seguimiento',{id:'s',titulo:'QA',avancePct:40,fechaVencimiento:''},{avance_pct:40,fecha_vencimiento:null}]
]){
 ctx.record=record; const mapped=run("DB._mapToSupabase('"+key+"',record)");for(const [k,v] of Object.entries(fields))check(key+' '+k,mapped[k],v);
 ctx.mapped=mapped;check(key+' reconstrucción',run("erpRecoveryRow('"+key+"',mapped,[]).id"),record.id);
}
check('saldo generado excluido',run("Object.hasOwn(DB._mapToSupabase('cxp',{id:'c',saldo:100}),'saldo')"),false);
check('metadato conserva campo no relacional',run("DB._mapToSupabase('presupuestos',{id:'p',extra:'QA'}).datos_app.extra"),'QA');
const reset=()=>{store.clear();store.set('dt_sync_owner','owner');rows=[];ops=[];actor='owner';mode='';run('_sbConnected=true');};
reset();store.set('dt_seguimiento','[{"id":"new","titulo":"QA"}]');await run("erpSafeSyncTable('seguimiento','owner')");check('nuevo mediante CAS',ops.filter(o=>o[0]==='rpc')[0][2].p_changes[0].expected,null);
reset();store.set('dt_seguimiento','[{"id":"s","titulo":"QA"}]');rows=[{id:'s',titulo:'QA',datos_app:{}}];await run("erpSafeSyncTable('seguimiento','owner')");check('equivalente sin escribir',ops.filter(o=>o[0]==='rpc').length,0);
reset();store.set('dt_seguimiento','[{"id":"s","titulo":"nuevo"}]');rows=[{id:'s',titulo:'viejo',datos_app:{}}];ctx.remote=rows[0];store.set('dt_sync_remote',JSON.stringify({seguimiento:{s:run('erpCloudHash(remote)')}}));await run("erpSafeSyncTable('seguimiento','owner')");check('modifica con base exacta',ops.filter(o=>o[0]==='rpc')[0][2].p_changes[0].expected,rows[0]);
reset();store.set('dt_seguimiento','[{"id":"s","titulo":"nuevo"}]');rows=[{id:'s',titulo:'otro',datos_app:{}}];await rejects('sin base no sobrescribe',run("erpSafeSyncTable('seguimiento','owner')"),/conflicto remoto/);check('sin RPC',ops.filter(o=>o[0]==='rpc').length,0);
reset();store.set('dt_seguimiento','[]');rows=[{id:'s',titulo:'otro',datos_app:{}}];await rejects('no elimina remoto',run("erpSafeSyncTable('seguimiento','owner')"),/sin copia local/);
reset();store.set('dt_seguimiento','[{"id":"s","titulo":"QA"}]');store.set('dt_sync_remote','{"seguimiento":{"s":"hash"}}');await rejects('no resucita eliminado remoto',run("erpSafeSyncTable('seguimiento','owner')"),/desaparecido/);
reset();actor='other';await rejects('cuenta ajena bloqueada',run('erpSafeSyncAll()'),/vinculada/);
reset();store.set('dt_seguimiento','[{"id":"s","titulo":"QA"}]');mode='reject';await rejects('conflicto RPC informado',run("erpSafeSyncTable('seguimiento','owner')"),/conflicto/);
const tables=run('ERP_BACKUP_TABLES');check('41 tablas',tables.length,41);
const payload={version:2,cloud:{format:1,tables:Object.fromEntries(tables.map(k=>[k,k==='cuentas_contables'?[{id:'a'}]:[]]))},local:{dt_config:'{}'}};ctx.payload=payload;
const encrypted=await run("erpEncryptBackup(payload,'password-qa-1234')");ctx.encrypted=encrypted;check('cifrado sin texto financiero',encrypted.includes('dt_config'),false);
check('descifrado y verificación',(await run("erpDecryptBackup(encrypted,'password-qa-1234')")).summary,{tables:41,records:1,accounts:1});
await rejects('contraseña incorrecta',run("erpDecryptBackup(encrypted,'wrong-password-123')"),/operation|decrypt/i);
const tamper=JSON.parse(encrypted);tamper.ciphertext=(tamper.ciphertext[0]==='A'?'B':'A')+tamper.ciphertext.slice(1);ctx.tamper=JSON.stringify(tamper);await rejects('alteración detectada',run("erpDecryptBackup(tamper,'password-qa-1234')"),/operation|decrypt/i);
delete payload.cloud.tables.clientes;await rejects('tabla faltante no cifra',run("erpEncryptBackup(payload,'password-qa-1234')"),/41 tablas/);
reset();ctx.session={user:{id:'owner'}};
level={currentLevel:'aal1',nextLevel:'aal1'};check('login sin factor',await run('erpAcceptSession(session)'),true);check('ERP visible',ctx.overlay,false);
level={currentLevel:'aal1',nextLevel:'aal2'};check('MFA requerido',await run('erpAcceptSession(session)'),false);check('datos ocultos',ctx.overlay,true);check('factor elegido',run('erpMfaFactor'),'factor');
level={currentLevel:'aal2',nextLevel:'aal2'};check('MFA verificado permite sesión',await run('erpAcceptSession(session)'),true);
store.set('dt_sync_owner','other');check('caché de otro propietario denegada',await run('erpAcceptSession(session)'),false);
actor=null;check('sesión inválida denegada',await run('erpAcceptSession(session)'),false);
console.log(JSON.stringify({passed,failures:0}));
})().catch(e=>{console.error(e);process.exitCode=1});
