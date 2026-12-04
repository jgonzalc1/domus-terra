const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict'),path=require('node:path');
const html=fs.readFileSync(path.resolve(__dirname,'../index.html'),'utf8');
const start=html.indexOf('async function erpSafeSyncNomina('),end=html.indexOf('async function erpSafeSyncAll(',start);
let local,remote,pending,store,mode,calls,actor;
const keys=['diario','movimientos','planillas'],table={diario:'diario_contable',movimientos:'movimientos_bancarios',planillas:'planillas'};
const hash=x=>JSON.stringify(x);
function reset(){local={diario:[{id:'as',dato:1}],movimientos:[{id:'mv',dato:2}],planillas:[{id:'pl',dato:3}]};remote={diario:[],movimientos:[],planillas:[]};pending=new Set(keys);store={};mode='ok';calls=[];actor='owner';}
reset();
const ctx=vm.createContext({TABLE_MAP:table,erpCloudActor:async()=>actor,erpReadLocalStrict:k=>local[k],erpReadRemoteAll:async k=>remote[k],erpFingerprint:hash,erpCloudHash:hash,erpCompareRows:(k,l,r)=>({onlyRemote:r.filter(x=>!l.some(y=>y.id===x.id)).length}),erpCompareMapped:(a,b)=>hash(a)===hash(b),DB:{_mapToSupabase:(k,r)=>r,_setPending:(k,b)=>b?pending.add(k):pending.delete(k)},localStorage:{getItem:k=>store[k]||null,setItem:(k,v)=>store[k]=v},_sbClient:{rpc:async(n,args)=>{calls.push([n,args]);if(mode==='error')return {error:{message:'rechazado'}};const data=Object.fromEntries(Object.entries(args.p_lotes).map(([k,rs])=>[k,rs.map(x=>x.new)]));if(mode==='incompleto')data.planillas=[];return {data};}}});
vm.runInContext(html.slice(start,end),ctx);
const run=()=>vm.runInContext("erpSafeSyncNomina('owner')",ctx);
(async()=>{
 await run();assert.equal(calls.length,1);assert.equal(calls[0][0],'erp_sync_nomina_cas');assert.equal(Object.keys(calls[0][1].p_lotes).length,3);assert.equal(pending.size,0);
 reset();mode='error';await assert.rejects(run(),/rechazado/);assert.equal(pending.size,3);assert.equal(store.dt_sync_remote,undefined);
 reset();mode='incompleto';await assert.rejects(run(),/incompleta/);assert.equal(pending.size,3);assert.equal(store.dt_sync_remote,undefined);
 reset();remote.planillas=[{id:'otro',dato:5}];await assert.rejects(run(),/sin copia local/);assert.equal(calls.length,0);assert.equal(pending.size,3);
 reset();remote.diario=[{id:'as',dato:99}];await assert.rejects(run(),/conflicto remoto/);assert.equal(calls.length,0);
 reset();actor='otro';await assert.rejects(run(),/sesión cambió/);assert.equal(calls.length,0);
 console.log('OK: 17 pruebas de sincronización atómica, conflicto, respuesta incompleta y sesión.');
})().catch(e=>{console.error(e);process.exitCode=1});
