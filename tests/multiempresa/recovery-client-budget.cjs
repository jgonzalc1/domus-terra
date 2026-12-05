// Regression test for client cloud round-trip without losing null/zero distinction.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const html = fs.readFileSync(require('node:path').join(__dirname,'../../index.html'),'utf8');
function extract(from,to){const a=html.indexOf(from),b=html.indexOf(to,a);assert(a>=0&&b>a);return html.slice(a,b);}
const source='const ERP_SYNC_SCHEMA={}; const DB={'+extract('  _mapFromSupabase(k, row)','#never'.replace('#never','  // Leer todos los registros de una tabla'))+extract('  _mapToSupabase(k, record)','  // Sync tabla completa a Supabase')+'}; DB;';
const DB=vm.runInNewContext(source);
for(const [value,expected] of [[null,null],['',null],['   ',null],[0,0],[123.45,123.45],['42',42]]){
 const remote={id:'QA',nombre:'QA',presupuesto:value};
 assert.equal(DB._mapToSupabase('clientes',DB._mapFromSupabase('clientes',remote)).presupuesto,expected);
}
console.log('6 comprobaciones de presupuesto de cliente: OK');
