// "Cerrar mes" de la conciliación bancaria bloquea de verdad y se puede reabrir.
const fs=require('fs'),vm=require('vm'),assert=require('assert');
const t=fs.readFileSync(__dirname+'/../index.html','utf8');
const grab=(a,b)=>{const i=t.indexOf(a);assert(i>=0,a);const j=t.indexOf(b,i);assert(j>i,b);return t.slice(i,j);};
let bancos=[{id:'b1',saldoInicial:100,mesesCerrados:[],saldosEstado:{'2026-12':150}}];
let movs=[{id:'m1',bancoId:'b1',fecha:'2026-12-03',tipo:'deposito',monto:50,conciliado:false}];
const els={'concil-mes':{value:'2026-12'},'concil-estado':{style:{},textContent:''}};let toast='',confirmed=true,renders=0;
const ctx=vm.createContext({Object,Number,Math,Date,JSON,document:{getElementById:k=>els[k]},bancoPanelActualId:'b1',erpPlanRequire:()=>true,
  getBancos:()=>JSON.parse(JSON.stringify(bancos)),setBancos:a=>{bancos=a;},getMovBancos:()=>JSON.parse(JSON.stringify(movs)),setMovBancos:a=>{movs=a;},
  mostrarToast:s=>{toast=s;},renderConciliacion:()=>{renders++;},confirm:()=>confirmed,getPeriodosCerrados:()=>[]});
vm.runInContext(grab('function erpSaldoEstadoMes(','function erpGuardarSaldoEstadoMes('),ctx);
vm.runInContext(grab('function erpBancoMesCerrado(','function cerrarConciliacionMes('),ctx);
vm.runInContext(grab('function cerrarConciliacionMes(','\nfunction renderConciliacion(')+'\n'+grab('function marcarTodosConciliados(','// Saldo del estado de cuenta')+grab('function desmarcarTodosConciliados(','\nfunction renderConciliacion('),ctx);
// sin período: no cierra
els['concil-mes'].value='';ctx.cerrarConciliacionMes();assert.deepEqual(bancos[0].mesesCerrados,[]);assert.match(els['concil-estado'].textContent,/Seleccione/);
// con diferencia: no cierra y deja mensaje visible
els['concil-mes'].value='2026-12';ctx.cerrarConciliacionMes();assert.deepEqual(bancos[0].mesesCerrados,[]);assert.match(els['concil-estado'].textContent,/No se cerró/);
// conciliado: cierra
ctx.marcarTodosConciliados();assert.equal(movs[0].conciliado,true);ctx.cerrarConciliacionMes();assert.deepEqual(bancos[0].mesesCerrados,['2026-12']);
// mes cerrado: desmarcar no cambia nada
ctx.desmarcarTodosConciliados();assert.equal(movs[0].conciliado,true,'mes cerrado no se desmarca');assert.match(toast,/cerrada/);
// sin período, desmarcar omite meses cerrados
els['concil-mes'].value='';ctx.desmarcarTodosConciliados();assert.equal(movs[0].conciliado,true);
// reabrir
els['concil-mes'].value='2026-12';ctx.reabrirConciliacionMes();assert.deepEqual(bancos[0].mesesCerrados,[]);assert.equal(bancos[0].reaperturas.length,1);
assert(t.includes("if (erpBancoMesCerrado(bancoId, fecha) || (bancoDestinoId && erpBancoMesCerrado(bancoDestinoId, fecha)))"),'no se registran movimientos en mes cerrado');
assert(t.includes('id="concil-btn-reabrir"'),'botón Reabrir mes');
console.log('OK: cierre de conciliación bancaria.');
