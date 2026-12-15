// Migración de GitHub Pages a erp.domusterra.net: lista cerrada de orígenes y enlaces al dominio nuevo.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const root=path.resolve(__dirname,'..'),read=p=>fs.readFileSync(path.join(root,p),'utf8');
assert.equal(read('CNAME').trim(),'erp.domusterra.net');
const ORIG='["https://erp.domusterra.net","https://jgonzalc1.github.io"]';
const fns=['erp-enviar-documento','erp-invitar-cliente','erp-rechazar-solicitud','erp-recurrente-checkout','erp-recurrente-diagnostico','erp-solicitud-publica'];
for(const f of fns){
 const src=read('supabase/functions/'+f+'/index.ts'),flat=src.replace(/\s+/g,'');
 assert.ok(flat.includes('newSet('+ORIG+')'),f+': lista de orígenes');
 assert.ok(!/Access-Control-Allow-Origin"\s*:\s*"\*"/.test(src),f+': sin comodín');
 assert.ok(!src.includes('/domus-terra/'),f+': sin ruta de GitHub Pages');
 assert.ok(!/"Access-Control-Allow-Origin"\s*:\s*(SITE|"https:\/\/jgonzalc1\.github\.io")\s*,/.test(src),f+': CORS refleja solo orígenes permitidos');
}
const pub=read('supabase/functions/erp-solicitud-publica/index.ts');
assert.ok(pub.includes('if(!ORIGINS.has(origin))')&&pub.includes('!HOSTS.has(verdict.hostname)'));
assert.ok(pub.includes('const HOSTS=new Set(["erp.domusterra.net","jgonzalc1.github.io"]);'));
const inv=read('supabase/functions/erp-invitar-cliente/index.ts');
assert.ok(inv.includes('const REDIRECT=SITE+"/activar-cliente.html";')&&inv.includes('const SITE="https://erp.domusterra.net";'));
const chk=read('supabase/functions/erp-recurrente-checkout/index.ts');
assert.ok(chk.includes('success_url:SITE+"/contratar.html?resultado=recibido"')&&chk.includes('cancel_url:SITE+"/contratar.html?resultado=cancelado"'));
// Sin URL fija de GitHub Pages: la recuperación vuelve a la página actual.
for(const p of ['assets/superadmin.js','panel-pruebas/assets/superadmin.js']){const src=read(p);assert.equal(src.match(/https:\/\/[a-z0-9.-]+\/domus-terra\//g),null,p);assert.ok(src.includes('redirectTo:location.origin+location.pathname'),p);}
console.log('OK: dominio corporativo (CNAME, orígenes y enlaces).');
