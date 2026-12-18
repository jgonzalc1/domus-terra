const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const src = fs.readFileSync('index.html','utf8');
const marker = '<b>QA & texto</b>';
const escaped = '&lt;b&gt;QA &amp; texto&lt;/b&gt;';
const nodes = {
  'mb-tipo':{value:'deposito'},'mb-banco':{value:'b'},
  'mb-cuenta-contable':{value:'410',options:[{text:marker}],selectedIndex:0},
  'mb-asiento-preview':{style:{}},'concil-mes':{value:'2026-01'},
  'est-resultados-render':{dataset:{}},'ret-anio-reporte':{value:'2026'},'ret-reporte-contenido':{}
};
let printed='',toast='',opened=0;
const ctx=vm.createContext({
 document:{getElementById:n=>nodes[n]},
 window:{open:()=>{opened++;return {document:{write:s=>printed=s,close(){}}}}},
 bancoPanelActualId:'b',
 getBancos:()=>[{id:'b',nombre:marker,cuentaContable:'110',saldoInicial:100,saldoBanco:150}],
 getConfig:()=>({nombreEmpresa:'QA',telefono:marker,simboloMoneda:marker}),
 getMovBancos:()=>[{bancoId:'b',fecha:'2026-01-10',tipo:'deposito',monto:50,conciliado:true,descripcion:marker}],
 mostrarToast:s=>toast=s,erpDocumentLogo:()=>'',
 getAsientosActivos:()=>[{fecha:'2026-01-01'},{fecha:'2026-02-01'}],
 calcSaldosCuentas:()=>({a:{id:'a',tipo:'4',codigo:'410',nombre:marker,saldo:100},b:{id:'b',tipo:'5',codigo:'510',nombre:'Costo',saldo:30},c:{id:'c',tipo:'6',codigo:'610',nombre:'Gasto',saldo:20}}),
 MESES_NOMBRES:['Enero','Febrero','Marzo','Abril','Mayo','Junio','Julio','Agosto','Septiembre','Octubre','Noviembre','Diciembre'],
 getRetenciones:()=>[{fecha:'2026-01-01',tipo:'iva',montoRetenido:10},{fecha:'2026-02-01',tipo:'isr',montoRetenido:20}]
});
for(const n of ['erpIdentityHtml','fmt','fmtMoney','actualizarPreviewAsientoMB','erpSaldoEstadoMes','imprimirConciliacion','renderEstadoResultadosMultimes','renderReporteSAT']){
 const start=src.indexOf('function '+n+'(');assert.ok(start>=0,n);
 const end=src.indexOf('\nfunction ',start+1);
 let code=src.slice(start,end);
 if(n==='erpIdentityHtml'||n==='fmt') code=code.split('\n')[0];
 if(n==='fmtMoney') code=code.slice(0,code.indexOf('\n}')+2);
 vm.runInContext(code,ctx,{timeout:1000});
}
const run=code=>vm.runInContext(code,ctx,{timeout:1000});
run('actualizarPreviewAsientoMB()');
assert.ok(nodes['mb-asiento-preview'].textContent.includes(marker));
assert.equal(nodes['mb-asiento-preview'].innerHTML,undefined);
nodes['mb-tipo'].value='retiro';run('actualizarPreviewAsientoMB()');
assert.ok(nodes['mb-asiento-preview'].textContent.includes('Débito: 410'));
console.log('PASS: bank preview deposit/withdrawal, literal text');
run('imprimirConciliacion()');
assert.ok(printed.includes(escaped));assert.ok(!printed.includes(marker));assert.ok(printed.includes('150.00'));assert.ok(printed.includes('CONCILIADO'));
nodes['concil-mes'].value='2026-99';run('imprimirConciliacion()');assert.equal(opened,1);assert.equal(toast,'Período inválido');
console.log('PASS: reconciliation escaping, balance, invalid period');
run("renderEstadoResultadosMultimes(['2026-01','2026-02'])");
let h=nodes['est-resultados-render'].innerHTML;assert.ok(h.includes(escaped));assert.ok(!h.includes(marker));assert.ok(h.includes('UTILIDAD NETA'));assert.ok(h.includes('100.00'));
run("renderEstadoResultadosMultimes(['2026-99'])");assert.equal(nodes['est-resultados-render'].textContent,'Período inválido');
console.log('PASS: income statement escaping, totals, invalid month');
run('renderReporteSAT()');h=nodes['ret-reporte-contenido'].innerHTML;assert.ok(h.includes('TOTALES 2026'));assert.ok(h.includes('30.00'));
nodes['ret-anio-reporte'].value=marker;run('renderReporteSAT()');assert.equal(nodes['ret-reporte-contenido'].textContent,'Año inválido');
console.log('PASS: tax withholding totals, invalid year');
