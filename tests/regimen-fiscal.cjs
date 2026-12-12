const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const html=fs.readFileSync(require('node:path').resolve(__dirname,'../index.html'),'utf8');
const js=[...html.matchAll(/<script\b(?![^>]*\bsrc\s*=)[^>]*>([\s\S]*?)<\/script>/gi)].map(m=>m[1]).join('\n');
new vm.Script(js);
const start=js.indexOf('const ERP_REGIMENES_EMPRESA='),end=js.indexOf('function erpRenderHistorialRegimen',start);
assert.ok(start>=0&&end>start);
const ctx=vm.createContext({Date,Number,String,Array,Error,cfg:{}});
vm.runInContext('function getConfig(){return cfg;}\n'+js.slice(start,end),ctx);
const run=s=>vm.runInContext(s,ctx),plain=x=>JSON.parse(JSON.stringify(x));

// Sin historial: conserva el régimen actual desde el inicio (nada cambia para empresas existentes).
ctx.cfg={regimen:'general'};
assert.deepEqual(plain(run('erpRegimenHistorial(cfg)')),[{regimen:'general',desde:'2000-01-01'}]);
ctx.cfg={};
assert.equal(run("getRegimenEn('2026-05-10')"),'pequeno');

// Cambio a mitad de año: cada fecha usa su régimen.
ctx.cfg={regimen:'pequeno'};
const h=run("erpRegimenCambio(erpRegimenHistorial(cfg),'general','2026-09-01',['2026-07'])");
assert.deepEqual(plain(h),[{regimen:'pequeno',desde:'2000-01-01'},{regimen:'general',desde:'2026-09-01'}]);
ctx.cfg={regimen:'general',regimenes:h};
assert.equal(run("getRegimenEn('2026-08-31')"),'pequeno');
assert.equal(run("getRegimenEn('2026-09-01')"),'general');
assert.equal(run("getRegimenEn('2027-01-15')"),'general');

// Los documentos guardados conservan su régimen; los antiguos lo toman de su fecha.
assert.equal(run("erpRegimenDocumento({fecha:'2026-10-01',regimenFiscal:'pequeno'})"),'pequeno');
assert.equal(run("erpRegimenDocumento({fecha:'2026-03-01'})"),'pequeno');
assert.equal(run("erpRegimenDocumento({fecha:'2026-10-01'})"),'general');
assert.equal(run("erpRegimenDocumento({fecha:'2026-10-01',regimenFiscal:'<script>'})"),'general');

// Mismo régimen: no agrega entradas ni exige fecha.
assert.equal(run("erpRegimenCambio(cfg.regimenes,'general','',[]).length"),2);

// Validaciones.
assert.throws(()=>run("erpRegimenCambio(cfg.regimenes,'pequeno','',[])"),/fecha/);
assert.throws(()=>run("erpRegimenCambio(cfg.regimenes,'pequeno','2026-02-30',[])"),/fecha/);
assert.throws(()=>run("erpRegimenCambio(cfg.regimenes,'pequeno','2026-08-01',[])"),/posterior/);
assert.throws(()=>run("erpRegimenCambio(cfg.regimenes,'pequeno','2027-01-01',['2027-01'])"),/cerrado/);
assert.throws(()=>run("erpRegimenCambio(cfg.regimenes,'pequeno','2027-01-01',['2027-03'])"),/cerrado/);
assert.throws(()=>run("erpRegimenCambio(cfg.regimenes,'otro','2027-01-01',[])"),/no válido/);
assert.equal(run("erpRegimenCambio(cfg.regimenes,'pequeno','2027-01-01',['2026-12']).length"),3);

// Historial dañado o desordenado se normaliza.
ctx.cfg={regimen:'pequeno',regimenes:[{regimen:'general',desde:'2026-09-01'},{regimen:'x',desde:'2026-01-01'},{regimen:'pequeno',desde:'2000-01-01'},{regimen:'general',desde:'bad'}]};
assert.deepEqual(plain(run('erpRegimenHistorial(cfg)')),[{regimen:'pequeno',desde:'2000-01-01'},{regimen:'general',desde:'2026-09-01'}]);

// La interfaz y los reportes usan el régimen por fecha, no el actual.
for(const s of ['id="cfg-regimen-desde"','id="cfg-regimen-historial"','regimenFiscal: getRegimenEn(fecha)','erpRegimenDocumento(i) === \'pequeno\'','erpRegimenDocumento(i)===\'pequeno\'','!sinIva(getRegimenEn(g.fecha))','data.regimenFiscal=']) assert.ok(html.includes(s),s);
for(const s of ["const regimen = cfg.regimen || 'pequeno';"]) assert.ok(!html.includes(s),s);
console.log('OK: historial de régimen, vigencia por fecha, documentos, validaciones y reportes.');
