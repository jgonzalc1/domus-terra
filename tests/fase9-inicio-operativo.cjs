const fs=require('fs'),vm=require('vm'),assert=require('node:assert/strict'),path=require('path');
const html=fs.readFileSync(path.resolve(__dirname,'../index.html'),'utf8');
const src=[...html.matchAll(/<script\b(?![^>]*\bsrc\s*=)[^>]*>([\s\S]*?)<\/script>/gi)].map(m=>m[1]).join('\n');
new vm.Script(src);
const marker=html.indexOf('<details id="cfg-technical-tools">');
for(const id of ['cfg-auto-enable','cfg-auto-save-now','cfg-auto-result','cfg-auto-toggle']){
 assert.equal((html.match(new RegExp('id="'+id+'"','g'))||[]).length,1);
 assert.ok(html.indexOf('id="'+id+'"')<marker);
}
let syncs=0,refreshes=0,indicator=0,result={ok:1,err:0},thrown=null,values=new Map([['dt_sync_auto','true']]),elements=new Map();
const el=id=>{if(!elements.has(id))elements.set(id,{disabled:false,textContent:''});return elements.get(id)};
const ctx=vm.createContext({_sbConnected:true,erpAutoBusy:false,localStorage:{getItem:k=>values.get(k),setItem:(k,v)=>values.set(k,v)},document:{getElementById:el},erpAutoState:m=>el('cfg-auto-result').textContent=m,erpDisableAutoSync:()=>values.set('dt_sync_auto','false'),erpRefreshAutoControls:()=>refreshes++,actualizarIndicadorConexion:()=>indicator++,erpSafeSyncAll:async opt=>{assert.equal(opt.automatic,true);syncs++;assert.equal(el('cfg-auto-save-now').disabled,true);if(thrown)throw thrown;return result;}});
const start=src.indexOf('async function erpSaveNow('),end=src.indexOf('async function erpAutoTick(',start);vm.runInContext(src.slice(start,end),ctx);
(async()=>{
 const run=()=>vm.runInContext('erpSaveNow()',ctx);
 await run();assert.match(el('cfg-auto-result').textContent,/confirmados en la nube/);assert.equal(syncs,1);
 result={ok:0,err:0};await run();assert.match(el('cfg-auto-result').textContent,/No hay cambios/);
 result={ok:0,err:1,fallos:['conflicto']};await run();assert.match(el('cfg-auto-result').textContent,/Tus datos locales se conservan/);assert.equal(values.get('dt_sync_auto'),'false');
 await run();assert.equal(syncs,3);
 values.set('dt_sync_auto','true');ctx._sbConnected=false;await run();assert.equal(syncs,3);
 ctx._sbConnected=true;ctx.erpAutoBusy=true;await run();assert.equal(syncs,3);
 ctx.erpAutoBusy=false;thrown=new Error('sesión cambió');await run();assert.equal(values.get('dt_sync_auto'),'false');assert.match(el('cfg-auto-result').textContent,/sesión cambió/);
 assert.equal(refreshes,4);assert.equal(indicator,4);console.log('OK: inicio operativo, botones visibles, confirmación, conflicto, pausa, desconexión y sesión inválida.');
})().catch(e=>{console.error(e);process.exitCode=1;});
