const fs=require('fs'),vm=require('vm'),assert=require('node:assert/strict'),path=require('path');
const html=fs.readFileSync(path.resolve(__dirname,'../index.html'),'utf8');
const src=[...html.matchAll(/<script\b(?![^>]*\bsrc\s*=)[^>]*>([\s\S]*?)<\/script>/gi)].map(m=>m[1]).join('\n');
new vm.Script(src);
const marker=html.indexOf('<details id="cfg-technical-tools">'),end=html.indexOf('</details>',marker);
assert.ok(marker>0&&end>marker);
for(const id of ['cfg-reconcile-cloud','cfg-test-recovery','cfg-audit-search','cfg-sync-cloud','cfg-import-file'])assert.ok(html.indexOf('id="'+id+'"')>marker&&html.indexOf('id="'+id+'"')<end,id);
for(const id of ['cfg-respaldo-estado','cfg-cloud-backup-password','cfg-mfa-enroll','cfg-simple-cloud','cfg-auto-enable','cfg-auto-save-now','cfg-auto-result'])assert.ok(html.indexOf('id="'+id+'"')<marker,id);
const store=new Map(),elements=new Map(),el=id=>{if(!elements.has(id))elements.set(id,{style:{},textContent:'',innerHTML:''});return elements.get(id)};
const ctx=vm.createContext({localStorage:{getItem:k=>store.get(k)||null},document:{getElementById:el},_sbConnected:true,erpAutoBusy:false,DB:{_pendingKeys:()=>[]},Date});
for(const name of ['erpBackupEvidence','actualizarEstadoRespaldo','actualizarBannerRespaldo','erpRefreshAutoControls']){
 const start=src.indexOf('function '+name+'('),stop=src.indexOf('\n}',start)+2;vm.runInContext(src.slice(start,stop),ctx);
}
const run=s=>vm.runInContext(s,ctx);const iso=d=>new Date(Date.now()-d*86400000).toISOString();
store.set('dt_ultimo_respaldo',iso(0));run('actualizarEstadoRespaldo();actualizarBannerRespaldo()');assert.match(el('cfg-respaldo-label').textContent,/Sin copia/);assert.equal(html.includes('id="dash-respaldo-banner"'),false);
store.set('dt_cloud_backup_date',iso(0));run('actualizarEstadoRespaldo()');assert.match(el('cfg-respaldo-sub').textContent,/guardado no está verificado/);
store.set('dt_cloud_backup_auto_date',iso(0));run('actualizarEstadoRespaldo();actualizarBannerRespaldo()');assert.match(el('cfg-respaldo-label').textContent,/comprobada/);assert.equal(html.includes('id="dash-respaldo-banner"'),false);
store.set('dt_cloud_backup_auto_date',iso(4));run('actualizarEstadoRespaldo();actualizarBannerRespaldo()');assert.match(el('cfg-respaldo-label').textContent,/actualizar/);assert.equal(html.includes('id="dash-respaldo-banner"'),false);
store.set('dt_cloud_backup_auto_date','fecha no válida');assert.equal(run('erpBackupEvidence().days'),null);
run('erpRefreshAutoControls()');assert.match(el('cfg-simple-cloud').textContent,/desactivado/);store.set('dt_sync_auto','true');run('erpRefreshAutoControls()');assert.match(el('cfg-simple-cloud').textContent,/no hay cambios locales marcados/);
ctx.DB._pendingKeys=()=>['clientes'];run('erpRefreshAutoControls()');assert.match(el('cfg-simple-cloud').textContent,/pendientes/);ctx._sbConnected=false;run('erpRefreshAutoControls()');assert.match(el('cfg-simple-cloud').textContent,/Sin conexión/);
console.log('OK: herramientas técnicas plegadas, MFA y copia visibles, tres estados de respaldo y conexión verificados.');
