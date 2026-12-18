// El saldo según banco se guarda por mes: cambiar el de un mes no altera otro.
const fs=require('fs'),vm=require('vm'),assert=require('assert');
const t=fs.readFileSync(__dirname+'/../index.html','utf8');
const i=t.indexOf('function erpSaldoEstadoMes(');const j=t.indexOf('function cerrarConciliacionMes(',i);assert(i>0&&j>i);
let bancos=[{id:'b1',saldoBanco:1000,mesesCerrados:['2026-11']}];
const els={'concil-mes':{value:'2026-12'},'concil-saldo-banco':{value:'2500'}};
const ctx=vm.createContext({Object,Number,Math,isFinite,parseFloat,bancoPanelActualId:'b1',erpPlanRequire:()=>true,
  document:{getElementById:k=>els[k]},getBancos:()=>JSON.parse(JSON.stringify(bancos)),setBancos:a=>{bancos=a;},mostrarToast(){},renderConciliacion(){}});
vm.runInContext(t.slice(i,j),ctx);
const S=(b,m)=>ctx.erpSaldoEstadoMes(b,m);
assert.equal(S(bancos[0],'2026-10'),1000,'dato anterior sin meses: usa el saldo único');
ctx.erpGuardarSaldoEstadoMes();
assert.equal(S(bancos[0],'2026-12'),2500);assert.equal(S(bancos[0],'2026-11'),1000,'el mes cerrado conserva su saldo');
assert.equal(S(bancos[0],'2027-01'),null,'mes nuevo sin capturar');assert.equal(bancos[0].saldoBanco,2500,'tarjeta muestra el último');
els['concil-mes'].value='2026-11';els['concil-saldo-banco'].value='7';ctx.erpGuardarSaldoEstadoMes();
assert.equal(S(bancos[0],'2026-11'),1000,'mes cerrado no se modifica');
els['concil-mes'].value='2027-01';els['concil-saldo-banco'].value='300';ctx.erpGuardarSaldoEstadoMes();
assert.equal(S(bancos[0],'2026-12'),2500,'cambiar enero no altera diciembre');assert.equal(bancos[0].saldoBanco,300);
assert(t.includes('id="concil-saldo-banco"'),'campo en la conciliación');
console.log('OK: saldo según banco por mes.');
