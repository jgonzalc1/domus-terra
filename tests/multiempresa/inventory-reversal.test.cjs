const assert=require('node:assert/strict'),fs=require('node:fs'),vm=require('node:vm');
const html=fs.readFileSync(process.argv[2]||'index.html','utf8');
function extract(start,end){const a=html.indexOf(start),b=html.indexOf(end,a+1);assert(a>=0&&b>a);return html.slice(a,b);}
const source=extract('function erpInvAuditOnly','/* ── Render KPIs')+extract('const ERP_INV_UNIDADES','/* ── Artículos CRUD')+extract('function anularMovInventario','/* ── Kardex por artículo')+extract('function renderKardex','// ========== ALL MATERIALES');
const art={id:'a',unidad:'UND',nombre:'Prueba'},storage=new Map(),nodes={'inv-kardex-art':{value:'a'},'inv-kardex-tabla':{innerHTML:''}};
let logs=[],periodos=[],reason='Prueba',fail=false;
const read=k=>JSON.parse(storage.get(k)||'[]'),write=(k,v)=>storage.set(k,JSON.stringify(v));
const context={getMovsInv:()=>read('dt_inv_movimientos'),setMovsInv:v=>write('dt_inv_movimientos',v),getArticulosInv:()=>[art],erpReadLocalStrict:()=>read('dt_conta_diario'),erpLocalStorage:{getItem:k=>storage.get(k)??null,setItem:(k,v)=>storage.set(k,v),removeItem:k=>storage.delete(k)},DB:{set:(k,v)=>{if(fail)throw Error('simulado');write('dt_conta_diario',v)}},erpPlanRequire:()=>true,erpAutoBusy:false,erpSyncManualBusy:false,erpSyncEnabling:false,getPeriodosCerrados:()=>periodos,mostrarToast:(s)=>logs.push(s),prompt:()=>reason,renderInventario:()=>{},document:{getElementById:k=>nodes[k]},erpIdentityHtml:x=>String(x??''),tipoColor:()=>'',fmt:x=>Number(x).toFixed(2)};
vm.createContext(context);vm.runInContext(source,context);
const mov=(id,tipo,cantidad,costoUnit=5,fecha='2026-01-01')=>({id,articuloId:'a',articuloNombre:'Prueba',unidad:'UND',tipo,cantidad,costoUnit,fecha,creadoEn:fecha+'T00:00:00Z'});
const seed=()=>mov('base','entrada',10);
const reset=(moves,diario=[])=>{storage.clear();write('dt_inv_movimientos',moves);write('dt_conta_diario',diario);logs=[];periodos=[];reason='Prueba';fail=false;art.permitirNeg=false;};
for(const tipo of ['entrada','salida','ajuste_mas','ajuste_menos','traslado','devolucion','devolucion_recepcion']){
 reset([seed(),mov('x',tipo,3,8,'2026-01-02')],[{id:'asiento_inv_x',origen:'inventario',refMovId:'x'},{id:'otro',refMovId:'x'}]);
 const before=context.calcStockArticulo('a').stock;assert.equal(before,['entrada','ajuste_mas','devolucion_recepcion'].includes(tipo)?13:7);
 context.anularMovInventario('x');let after=context.calcStockArticulo('a');assert.equal(after.stock,10);assert.equal(after.costoPromedio,5);assert.equal(after.valorTotal,50);
 assert(read('dt_conta_diario').every(x=>x.anulado));assert.equal(read('dt_inv_movimientos').length,3);
 context.renderKardex();assert.match(nodes['inv-kardex-tabla'].innerHTML,/Reverso de auditoría — sin efecto en existencias/);assert.match(nodes['inv-kardex-tabla'].innerHTML,/10\.0000<\/td><td style="text-align:right;">Q5\.00<\/td><td style="text-align:right;">Q50\.00/);
 context.anularMovInventario('x');context.anularMovInventario('rev_x');assert.equal(read('dt_inv_movimientos').length,3);
}
reset([seed(),mov('x','entrada',3,5,'2026-01-02'),mov('y','salida',12,5,'2026-01-03'),mov('z','entrada',5,5,'2026-01-04')]);context.anularMovInventario('x');assert(!read('dt_inv_movimientos')[1].anulado);
reset([seed(),mov('x','salida',3,5,'2026-01-02')]);periodos=['2026-01'];context.anularMovInventario('x');assert(!read('dt_inv_movimientos')[1].anulado);
reset([seed(),mov('x','salida',3)],[{refMovId:'x',cerrado:true}]);context.anularMovInventario('x');assert(!read('dt_inv_movimientos')[1].anulado);
reset([seed(),mov('x','salida',3)]);reason=null;context.anularMovInventario('x');assert(!read('dt_inv_movimientos')[1].anulado);
reset([seed(),mov('x','salida',3)],[{refMovId:'x'}]);fail=true;context.anularMovInventario('x');assert(!read('dt_inv_movimientos')[1].anulado);assert(!read('dt_conta_diario')[0].anulado);
reset([seed(),mov('x','salida',3),{...mov('rev_x','entrada',3),_reverso:true,refMovId:'x'}]);context.anularMovInventario('x');assert(!read('dt_inv_movimientos')[1].anulado);
console.log('OK: seven inventory types, Kardex/cost, linked journal entries, repeated/reverse cancellation, locked periods, historical negative, cancel prompt, rollback, duplicate guard.');
