const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict'),path=require('node:path');
const html=fs.readFileSync(path.resolve(__dirname,'../index.html'),'utf8');
const src=[...html.matchAll(/<script\b(?![^>]*\bsrc\s*=)[^>]*>([\s\S]*?)<\/script>/gi)].map(m=>m[1]).join('\n');
new vm.Script(src);
const el=new Map(),getEl=id=>{if(!el.has(id))el.set(id,{value:'',checked:false,style:{},hidden:false});return el.get(id)};
let activos=[],ingresos=[],asientos=[],mants=[],ocs=[],cerrados=[],toasts=[],guardados=0,dep=0;
const clone=x=>JSON.parse(JSON.stringify(x));
const cuentas=['1202','1210','1102','1110','4201','6210','2110'].map(codigo=>({codigo,id:codigo,nombre:codigo,activa:true}));
let forma=[{value:'Venta'}, {value:'1'}, {value:'1000'}];
const ctx=vm.createContext({Date,crypto:require('node:crypto').webcrypto,_bajaActivoId:'a',_vincularActivoId:'a',_revertirActivoId:'a',_ingresoEditandoId:null,document:{getElementById:getEl,querySelectorAll:()=>[{querySelectorAll:()=>forma}],querySelector:()=>({value:'mismo'})},getActivos:()=>clone(activos),getIngresos:()=>clone(ingresos),getAsientos:()=>clone(asientos),getAsientosActivos:()=>clone(asientos.filter(x=>!x.anulado)),getPeriodosCerrados:()=>cerrados,getCuentas:()=>cuentas,getGastos:()=>[],getClientes:()=>[{id:'c',nombre:'QA'}],getMoneda:()=>'Q',getMants:()=>clone(mants),getOCs:()=>ocs,depAcumContable:()=>dep,fmt:n=>String(n),mostrarToast:m=>toasts.push(m),setActivos:x=>{activos=clone(x);guardados++},setIngresos:x=>{ingresos=clone(x);guardados++},setAsientos:x=>{asientos=clone(x);guardados++},setMants:x=>{mants=clone(x);guardados++},cerrarModal(){},switchTabActivos(){},renderActivos(){},renderActivosBaja(){},renderIngresos(){},_actualizarCxCDesdeIngreso(){},_cuentaOperativa:id=>cuentas.find(c=>c.id===id),_validarPartidaDoble(a){if(a.some(x=>!cuentas.some(c=>c.id===x.debitoId)||!cuentas.some(c=>c.id===x.creditoId)||x.monto<=0))throw Error('asiento inválido')},_contabilizarAsientos(a){if(a.some(x=>!cuentas.some(c=>c.id===x.debitoId)||!cuentas.some(c=>c.id===x.creditoId)||x.monto<=0))return false;asientos.push(...clone(a));guardados++;return true},validarNumeroIngreso:()=>true,CUENTAS_INGRESO:{factura:{credito:{cod:'4201'},debito:{cod:'1110'}}}});
function load(n){const a=src.indexOf('function '+n+'('),b=src.indexOf('\n}',a)+2;assert.ok(a>=0,n);vm.runInContext(src.slice(a,b),ctx)}
const start=src.indexOf('const AF_RESPALDO_OPCIONES='),end=src.indexOf('function abrirModalBajaActivo(',start);vm.runInContext(src.slice(start,end),ctx);
for(const n of ['activoMesIndice','calcDepreciacion','montoDepreciacionMes','confirmarBajaActivo','confirmarVincularFactura','confirmarRevertirBaja','guardarMantenimiento','guardarIngreso'])load(n);
const run=s=>vm.runInContext(s,ctx);
const set=(k,v)=>getEl(k).value=v;
const base=()=>({id:'a',nombre:'Equipo',estado:'operativo',fechaAdq:'2025-01-01',valorCompra:800,valorResidual:0,vidaUtil:5,cuentaContable:'1202'});
activos=[base()];set('baja-razon','siniestro');set('baja-fecha','2026-11-25');set('baja-obs','Caso QA');set('baja-respaldo-tipo','delito');dep=100;
run('confirmarBajaActivo()');assert.match(toasts.at(-1),/respaldo/);assert.equal(guardados,0);
set('baja-respaldo-ref','certificación QA');getEl('baja-respaldo-verificado').checked=true;cerrados=['2026-11'];run('confirmarBajaActivo()');assert.match(toasts.at(-1),/cerrado/);assert.equal(guardados,0);
cerrados=[];run('confirmarBajaActivo()');assert.equal(activos[0].estado,'baja');assert.equal(activos[0].respaldoBaja.tipo,'delito');assert.equal(asientos.length,2);assert.ok(asientos.every(a=>a.bajaId===activos[0].bajaId));assert.equal(asientos.reduce((s,a)=>s+a.monto,0),800);
run('confirmarBajaActivo()');assert.equal(asientos.length,2);ctx.a=activos[0];assert.equal(run("montoDepreciacionMes(a,'2026-12',100)"),0);
run('confirmarRevertirBaja()');assert.equal(activos[0].estado,'operativo');assert.equal(activos[0].bajasHistorial.length,1);assert.ok(asientos.every(a=>a.anulado));
activos=[base()];asientos=[];ingresos=[];dep=100;
set('baja-razon','venta');set('baja-cliente','c');set('baja-precio','1000');run('confirmarBajaActivo()');assert.equal(activos[0].estadoBaja,'factura_pendiente');assert.equal(asientos.length,0);
ingresos=[{id:'f',tipo:'factura',estado:'pendiente',clienteId:'c',fecha:'2026-11-25'}];set('vincular-factura-select','f');run('confirmarVincularFactura()');assert.equal(ingresos[0].activoVentaId,undefined);assert.match(toasts.at(-1),/asientos/);
ingresos=[];set('ing-tipo','factura');set('ing-num','QA-1');set('ing-fecha','2026-11-25');set('ing-cliente','c');set('ing-estado','pendiente');getEl('ing-aplica-iva').checked=true;getEl('ing-es-venta-activo').checked=true;set('ing-activo-baja-select','a');
run('guardarIngreso()');assert.equal(ingresos.length,1);assert.equal(activos[0].facturaVentaId,ingresos[0].id);assert.equal(activos[0].estadoBaja,'contabilizada');assert.equal(asientos.length,4);assert.ok(asientos.every(a=>a.ingresoId===ingresos[0].id&&a.bajaId===activos[0].bajaId));assert.equal(asientos.filter(a=>a.debitoId==='1110').reduce((s,a)=>s+a.monto,0),1120);
run('guardarIngreso()');assert.equal(ingresos.length,1);assert.equal(asientos.length,4);assert.match(toasts.at(-1),/factura activa/);
run('confirmarRevertirBaja()');assert.equal(activos[0].estado,'baja');assert.match(toasts.at(-1),/factura/);
activos=[base()];ocs=[{id:'oc',estado:'aprobada'}];set('mant-activo-id','a');set('mant-fecha','2026-11-25');set('mant-descripcion','QA');set('mant-tipo','mayor');set('mant-costo','120');set('mant-horas','3');set('mant-oc','oc');set('mant-clasificacion','mejora');set('mant-trabajos','ampliación de capacidad');set('mant-repuestos','repuesto QA');run('guardarMantenimiento()');assert.equal(mants[0].horas,3);assert.equal(mants[0].ocId,'oc');assert.equal(mants[0].estadoCapitalizacion,'pendiente_revision');assert.equal(activos[0].valorCompra,800);
set('mant-oc','noexiste');run('guardarMantenimiento()');assert.equal(mants.length,1);
const schemaStart=src.indexOf('const ERP_SYNC_SCHEMA = {'),schemaEnd=src.indexOf('\n};',schemaStart)+3;
vm.runInContext(src.slice(schemaStart,schemaEnd),ctx);load('erpMapToCloud');load('erpMapFromCloud');
ctx.m=mants[0];assert.equal(run("erpMapFromCloud('mantenimientos',erpMapToCloud('mantenimientos',m)).ocId"),'oc');assert.equal(run("erpMapFromCloud('mantenimientos',erpMapToCloud('mantenimientos',m)).estadoCapitalizacion"),'pendiente_revision');
ctx.af={...base(),estado:'baja',bajaId:'baja-qa',respaldoBaja:{tipo:'delito',referencia:'QA'},asientosBajaIds:['asi']};
assert.equal(run("erpMapFromCloud('activos',erpMapToCloud('activos',af)).respaldoBaja.referencia"),'QA');
assert.equal(run("erpMapFromCloud('activos',erpMapToCloud('activos',af)).bajaId"),'baja-qa');
// CxC must equal the invoice total even if the asset is sold at a loss.
ctx.af2={id:'a',valorCompra:800,bajaId:'b'};ctx.doc={id:'f',fecha:'2026-11-30',numero:'QA'};
for(const [precio,iva,gan,per] of [[500,60,0,200],[700,84,0,0],[1000,120,300,0]]){
 ctx.precio=precio;ctx.iva=iva;const rows=run("afPartidasVenta(af2,'1202',100,precio,iva,doc,0)");
 const net=(id)=>rows.reduce((z,x)=>z+(x.debitoId===id?x.monto:0)-(x.creditoId===id?x.monto:0),0);
 assert.equal(net('1110'),precio+iva);assert.equal(net('1102'),0);assert.equal(net('1202'),-800);assert.equal(net('1210'),100);assert.equal(net('4201'),-gan||0);assert.equal(net('6210'),per);assert.equal(net('2110'),-iva);
}
assert.throws(()=>run("afPartidasVenta(af2,'1202',900,500,60,doc,0)"),/depreciación/);
console.log('OK: soporte de baja, período, duplicados, reversión, IVA registrado, vínculo documento-asientos, mantenimiento, mejora y persistencia de metadatos.');
