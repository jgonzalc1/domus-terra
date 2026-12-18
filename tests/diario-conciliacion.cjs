// Partidas de diario manuales que usan la cuenta de un banco aparecen en su conciliación.
const fs=require('fs'),vm=require('vm'),assert=require('assert');
const t=fs.readFileSync(__dirname+'/../index.html','utf8');
const grab=(start,end)=>{const i=t.indexOf(start);assert(i>=0,start);const j=t.indexOf(end,i);return t.slice(i,j);};
const src=grab('function erpDiarioEsManual(','function guardarAsiento(');
let asientos=[],movs=[],writes=0;
const cuentas=[{id:'c1',codigo:'1102',nombre:'Banco Industrial'},{id:'c2',codigo:'1103',nombre:'Banrural'},{id:'c3',codigo:'5101',nombre:'Gastos'}];
const bancos=[{id:'b1',nombre:'BI',cuentaContable:'1102'},{id:'b2',nombre:'Banrural',cuentaContable:'1103'}];
const ctx=vm.createContext({console,Map,Date,getBancos:()=>bancos,getCuentas:()=>cuentas,getAsientos:()=>asientos,
  getMovBancos:()=>movs,setMovBancos:a=>{movs=a;writes++;}});
vm.runInContext(src,ctx);
vm.runInContext(grab('function erpBancoMesCerrado(','function erpConcilEstado('),ctx);
const S=()=>ctx.erpSincronizarDiarioBancos();
// egreso: débito gasto, crédito banco
asientos=[{id:'asi_1',numero:1,fecha:'2026-12-10',descripcion:'Pago luz',debitoId:'c3',creditoId:'c1',monto:150}];
S();assert.equal(movs.length,1);assert.equal(movs[0].tipo,'egreso');assert.equal(movs[0].bancoId,'b1');assert.equal(movs[0].monto,150);assert.equal(movs[0].conciliado,false);
// idempotente
const w=writes;S();assert.equal(writes,w,'sin cambios no escribe');assert.equal(movs.length,1);
// edición actualiza
asientos[0].monto=175;S();assert.equal(movs[0].monto,175);
// anulación anula el movimiento
asientos[0].anulado=true;S();assert.equal(movs[0].anulado,true);
// conciliado no se toca
asientos=[{id:'asi_2',numero:2,fecha:'2026-12-11',descripcion:'Depósito',debitoId:'c2',creditoId:'c3',monto:500}];
S();const m2=movs.find(m=>m.asientoId==='asi_2');assert.equal(m2.tipo,'deposito');assert.equal(m2.bancoId,'b2');
m2.conciliado=true;asientos[0].monto=999;S();assert.equal(m2.monto,500,'conciliado no cambia');
assert.ok(ctx.erpDiarioMovConciliado('asi_2'));
// transferencia entre bancos: dos movimientos
asientos=[{id:'asi_3',numero:3,fecha:'2026-12-12',descripcion:'Traslado',debitoId:'c2',creditoId:'c1',monto:80}];movs=[];
S();assert.equal(movs.length,2);assert.deepEqual(movs.map(m=>m.tipo).sort(),['deposito','egreso']);
// asientos generados por otros módulos se ignoran
asientos=[{id:'x',origen:'bancos',movBancoId:'m',debitoId:'c3',creditoId:'c1',monto:10,fecha:'2026-12-01'},{id:'asi_9',tipo:'retiro_banco',debitoId:'c3',creditoId:'c1',monto:5,fecha:'2026-12-01'}];movs=[];
S();assert.equal(movs.length,0,'solo partidas manuales');
// banco ambiguo (dos bancos con la misma cuenta) no genera
bancos.push({id:'b3',cuentaContable:'1102'});asientos=[{id:'asi_4',fecha:'2026-12-01',debitoId:'c3',creditoId:'c1',monto:5}];
S();assert.equal(movs.length,0,'cuenta compartida: no adivina banco');
// mes de conciliación cerrado: no se crean ni cambian movimientos
bancos.pop();movs=[];bancos[0].mesesCerrados=['2026-12'];
asientos=[{id:'asi_5',fecha:'2026-12-05',debitoId:'c3',creditoId:'c1',monto:5}];S();assert.equal(movs.length,0,'mes cerrado no recibe movimientos');
bancos[0].mesesCerrados=[];S();assert.equal(movs.length,1);bancos[0].mesesCerrados=['2026-12'];asientos[0].anulado=true;S();assert.equal(movs[0].anulado,false,'mes cerrado no se altera');
assert(t.includes("if(mov.origen==='diario')"),'no se anula desde Bancos');
console.log('OK: partidas de diario reflejadas en la conciliación bancaria.');
