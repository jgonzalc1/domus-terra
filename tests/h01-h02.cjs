const fs=require('fs'),vm=require('vm');
// Test unitario aislado: nunca llama Supabase ni SharePoint.
const path=require('path');
const html=fs.readFileSync(process.argv[2]||path.resolve(__dirname,'../index.html'),'utf8');
const src=[...html.matchAll(/<script\b(?![^>]*\bsrc\s*=)[^>]*>([\s\S]*?)<\/script>/gi)].map(m=>m[1]).join('\n');
new vm.Script(src);
function fn(n){const lines=src.split('\n');let i=lines.findIndex(l=>new RegExp('^(?:async )?function '+n+'\\(').test(l));if(i<0)throw Error(n);if(lines[i].trimEnd().endsWith('}'))return lines[i];let j=i+1;while(j<lines.length&&!/^}/.test(lines[j]))j++;return lines.slice(i,j+1).join('\n')}
let store=new Map(), elems=new Map(), toasts=[], calls=[];
const el=id=>{if(!elems.has(id))elems.set(id,{value:'',textContent:'',innerHTML:'',style:{},dataset:{},remove(){}});return elems.get(id)};
let ctx=vm.createContext({console:{warn(){},error(){},log(){}},localStorage:{getItem:k=>store.get(k)||null,setItem:(k,v)=>store.set(k,v),removeItem:k=>store.delete(k)},document:{getElementById:el,querySelectorAll:()=>[]},mostrarToast:(...a)=>toasts.push(a),confirm:()=>true,prompt:()=> '50',cerrarModal(){},renderOC(){},renderClientes(){},mostrarSeccion(){},setTimeout(){},getMoneda:()=> 'Q',fmt:n=>Number(n).toFixed(2),crypto:require('crypto').webcrypto});
let setup=src.slice(src.indexOf('const TABLE_MAP'),src.indexOf('// Estado de conexión'))+'\nlet _sbConnected=true,_sbInitialized=true,_sbClient;\n'+fn('getTableName')+'\n'+src.slice(src.indexOf('const ERP_LEGACY_KEYS = '),src.indexOf('// Inicializar Supabase al cargar la página'));
vm.runInContext(setup,ctx);
const run=s=>vm.runInContext(s,ctx); const add=n=>vm.runInContext(fn(n),ctx);
let failures=0,passCount=0,known=0;
const schemaPending = new Set();
function check(n,actual,expected){
  const pass=JSON.stringify(actual)===JSON.stringify(expected);
  if(pass)passCount++;else if(schemaPending.has(n))known++;else failures++;
  console.log(JSON.stringify({n,actual,expected,pass,pendingSchema:!pass&&schemaPending.has(n)}));
}
(async()=>{
check('01 mapeo creado',run("DB._mapToSupabase('clientes',{id:'x',creado:'2026-12-01',presupuesto:100}).created_at"),'2026-12-01');
check('01 edición parcial conserva nombre',run("DB._mapToSupabase('clientes',{spFolderUrl:'fake'}).nombre"),undefined);
check('02 proyectos conserva actividades JSONB',run("Array.isArray(DB._mapToSupabase('proyectos',{actividades:[]}).actividades)"),true);
check('04 proveedores mapea estado a activo',run("DB._mapToSupabase('proveedores',{estado:'activo'}).activo"),true);
check('06 ingresos mapea activoVentaId',run("DB._mapToSupabase('ingresos',{activoVentaId:'x'}).activo_venta_id==='x'"),true);
check('07 gastos mapea banco_id',run("DB._mapToSupabase('gastos',{bancoId:'x'}).banco_id"),'x');
run("_sbClient={from:()=>({upsert:async()=>({error:{message:'simulado'}})})}; localStorage.setItem('dt_clientes',JSON.stringify([{id:'x'}]))");
await run("DB.syncAll()");check('sync no reporta éxito si falla',toasts.at(-1)[1],'error');
run("_sbConnected=false");
for(let n of ['getCotizaciones','setCotizaciones','_normCot','cotizacionToProyecto','getClientes','calcStockArticulo','_calcularSaldoFactura','_calcularSaldoGasto','_actualizarCxCDesdeIngreso','marcarRecibidaOC','getOCs','setOCs','getIngresos','getAsientos','getAsientosActivos','setAsientos','getPeriodosCerrados','_cuentaOperativa','_validarPartidaDoble','_contabilizarAsientos','getPresupuestoContable','savePresupuestoContable','renderDetallePresupuesto','_tipoNombre','calcularTotalesCotizacion','getGastos']) {try{add(n)}catch(e){console.log('extract '+n+': '+e.message)}}
run("DB.set('cotizaciones',[{id:'q',clienteId:'x',aprobada:true,numero:'C1',totalTotal:100}]);DB.set('proyectos',[])");
try{run("cotizacionToProyecto('x','q');cotizacionToProyecto('x','q')");check('03 conversión única',run("DB.get('proyectos').length"),1)}catch(e){console.log('03 error '+e.message)}
ctx.getIvaCot=()=>0.12;ctx.document.querySelectorAll=()=>[{querySelectorAll:()=>[{value:'A'},{value:'2'},{value:''},{value:'100'}],querySelector:s=>el(s)}];run('calcularTotalesCotizacion()');check('03 2 x 100 con tasa ficticia 12%',el('cot-total-total').textContent,'Q224.00');
ctx.document.querySelectorAll=()=>[{querySelectorAll:()=>[{value:'A'},{value:'0'},{value:''},{value:'100'}],querySelector:s=>el(s)}];run('calcularTotalesCotizacion()');check('03 cantidad cero',el('cot-total-total').textContent,'Q0.00');
run("DB.set('ordenes_compra',[{id:'oc',numero:'OC1',total:1000,estado:'aprobada'}]);marcarRecibidaOC('oc',true)");check('04 recepción parcial y alerta',run("DB.get('ordenes_compra')[0]._montoRecibido"),500);check('04 alerta falta documento',toasts.some(t=>t[1]==='warning'&&t[0].includes('factura/documento')),true);
ctx.getMovsInv=()=>[{tipo:'entrada',cantidad:10},{tipo:'salida',cantidad:4},{tipo:'devolucion_recepcion',cantidad:1}].map((x,i)=>({...x,articuloId:'a',costoUnit:10,fecha:'2026-12-01',creadoEn:String(i)}));check('05 existencias',run("calcStockArticulo('a').stock"),7);
run("DB.set('ingresos',[{id:'f',tipo:'factura',total:1000},{tipo:'recibo',facturaRef:'f',total:400}])");
check('08 saldo parcial',run("_calcularSaldoFactura('f')"),600);
run("let f=DB.get('ingresos')[0];_actualizarCxCDesdeIngreso(f);_actualizarCxCDesdeIngreso(f)");check('08 auxiliar sin duplicado',run("DB.get('cxc').length"),1);
run("DB.set('ingresos',[...DB.get('ingresos'),{tipo:'recibo',facturaRef:'f',total:600}])");check('08 saldo final',run("_calcularSaldoFactura('f')"),0);
run("DB.set('gastos',[{id:'g',total:1000}]);DB.set('pagos_cxp',[{gastoRef:'g',monto:250}])");check('09 saldo parcial',run("_calcularSaldoGasto('g')"),750);
run("DB.set('pagos_cxp',[...DB.get('pagos_cxp'),{gastoRef:'g',monto:750}])");check('09 saldo final',run("_calcularSaldoGasto('g')"),0);
for(let n of ['guardarMovBanco','cerrarConciliacionMes'])add(n);
let bm=[], ba=[], bs=[{id:'b1',nombre:'A',cuentaContable:'1101',saldoInicial:500,saldoBanco:400},{id:'b2',nombre:'B',cuentaContable:'1102',saldoInicial:500}];
Object.assign(ctx,{getMovBancos:()=>bm,setMovBancos:a=>bm=a,getBancos:()=>bs,setBancos:a=>bs=a,getAsientos:()=>ba,setAsientos:a=>ba=a,getCuentas:()=>[{id:'ca',codigo:'1101'},{id:'cb',codigo:'1102'}],bancoPanelActualId:'b1',renderDetalleBanco(){},renderBancos(){},renderConciliacion(){}});
for(let [k,v] of Object.entries({'mb-fecha':'2026-12-01','mb-tipo':'transferencia','mb-banco':'b1','mb-banco-destino':'b2','mb-descripcion':'QA','mb-monto':'100','mb-referencia':'qa'}))el(k).value=v;
run("const PERIODOS_KEY='dt_periodos_cerrados';const DIARIO_KEY='dt_conta_diario'");run('guardarMovBanco()');check('10 transferencia dos movimientos',bm.map(m=>[m.bancoId,m.tipo,m.monto]),[['b1','egreso',100],['b2','deposito',100]]);check('10 asiento único',ba.length,1);
el('concil-mes').value='2026-12';run('cerrarConciliacionMes()');check('10 diferencia bloquea conciliación',toasts.at(-1)[1],'error');
bm[0].conciliado=true;run('cerrarConciliacionMes()');check('10 diferencia cero permite cerrar',bs[0].mesesCerrados,['2026-12']);
el('mb-banco-destino').value='';run('guardarMovBanco()');check('10 transferencia sin destino rechazada',bm.length,2);
for(let n of ['getAsientos','setAsientos'])add(n);
check('11 rechaza descuadre',run("_contabilizarAsientos([{debe:100,haber:90}],'QA','2026-12-01')"),false);
check('11 rechaza cuenta faltante',run("_contabilizarAsientos([{monto:100}],'QA','2026-12-01')"),false);
run("localStorage.setItem(PERIODOS_KEY,JSON.stringify(['2026-12']))");check('11 rechaza cierre',run("_contabilizarAsientos([{debe:100,haber:100}],'QA','2026-12-01')"),false);
ctx.getCuentas=()=>[{id:'e',codigo:'6000',nombre:'Gasto',tipo:'6'}];el('pc-anio').value='2026';
run("savePresupuestoContable({'2026':{e:{anual:1000}}});setAsientos([{fecha:'2026-12-01',debitoId:'e',creditoId:'b',monto:300}]);renderDetallePresupuesto()");check('12 presupuesto saldo 700',el('pc-tbody').innerHTML.includes('700.00'),true);
run("setAsientos([{fecha:'2026-12-01',debitoId:'e',creditoId:'b',monto:300},{fecha:'2026-12-02',debitoId:'b',creditoId:'e',monto:100}]);renderDetallePresupuesto()");check('12 reverso 100 deja ejecución 200',el('pc-tbody').innerHTML.includes('800.00'),true);
// Regresiones adicionales de seguridad/integridad, sin red y sin tocar datos reales.
for(const name of ['eliminarCliente','_registrarAsientoInv'])add(name);
run("DB.set('clientes',[{id:'keep',nombre:'Cliente QA',estado:'activo'}]);DB.set('proyectos',[{id:'p',clienteId:'keep'}]);eliminarCliente('keep')");
check('01 archivar conserva cliente y relación',run("[DB.get('clientes')[0].estado,DB.get('proyectos')[0].clienteId]"),['finalizado','keep']);
check('01 mapeo nube a app',run("DB._mapFromSupabase('clientes',{id:'x',telefono:'123',departamento:'QA'}).proyecto"),'QA');
ctx.getMovsInv=()=>[{articuloId:'a',tipo:'entrada',cantidad:10,fecha:'2026-12-01',creadoEn:'1',costoUnit:10},{articuloId:'a',tipo:'salida',cantidad:4,fecha:'2026-12-01',creadoEn:'2',costoUnit:10,anulado:true},{articuloId:'a',tipo:'entrada',cantidad:4,fecha:'2026-12-01',creadoEn:'3',costoUnit:10,_reverso:true}];
check('05 anulación conserva saldo real sin doble reverso',run("calcStockArticulo('a').stock"),10);
run("localStorage.setItem(PERIODOS_KEY,'[]');setAsientos([])");
ctx.getCuentas=()=>[{id:'i',codigo:'1120',nombre:'Inv'},{id:'p',codigo:'2101',nombre:'CxP'}];
check('05 inventario contabiliza en diario principal',run("_registrarAsientoInv({id:'mv',tipo:'entrada',cantidad:10,costoUnit:2,fecha:'2026-12-01'});getAsientos().length"),1);
check('05 asiento de inventario idempotente',run("_registrarAsientoInv({id:'mv',tipo:'entrada',cantidad:10,costoUnit:2,fecha:'2026-12-01'});getAsientos().length"),1);
ctx.getCuentas=()=>[{id:'i',codigo:'1120',nombre:'Inv'}];
check('05 inventario sin cuenta no contabiliza',run("_registrarAsientoInv({id:'mv2',tipo:'entrada',cantidad:10,costoUnit:2,fecha:'2026-12-01'})"),false);
check('11 diario local continúa marcado como pendiente',run("DB._pendingKeys().includes('diario')"),true);
add('limpiarAsientosHuerfanos');
run("DB.set('gastos',[]);setAsientos([{id:'orphan',gastoId:'missing',monto:100}])");
check('11 detectar huérfano sin eliminar',run("[limpiarAsientosHuerfanos(), getAsientos().length]"),[1,1]);

check('H01 proyecto ida/vuelta',run("(()=>{const p={id:'p1',nombre:'Obra QA',clienteId:'cl1',fechaInicio:'2026-12-03',fechaFin:'',cotizacionRef:'cot1',actividades:[{id:'act1',avance:15}],capitulos:[{id:'cap1'}],extraPlan:{a:1}};const r=DB._mapToSupabase('proyectos',p);const l=DB._mapFromSupabase('proyectos',r);return [r.cliente_id,r.fecha_fin_estimada,r.cotizacion_id,l.cotizacionId,l.actividades,l.capitulos,l.extraPlan]})()"),['cl1',null,'cot1','cot1',[{id:'act1',avance:15}],[{id:'cap1'}],{a:1}]);
check('H01 ingreso ida/vuelta',run("(()=>{const i={id:'i1',tipo:'factura',numero:'F1',fecha:'2026-12-03',clienteId:'c1',proyectoId:'p1',subtotal:100,iva:12,total:112,aplicaIva:true,activoVentaId:'a1',facturaRef:'',lineas:[{desc:'VENTA QA',cant:1,precio:100}],estado:'pendiente',otraReferencia:'x'};const r=DB._mapToSupabase('ingresos',i);const l=DB._mapFromSupabase('ingresos',r);return [r.numero_factura,r.concepto,r.iva_pct,r.activo_venta_id,r.factura_ref,l.activoVentaId,l.lineas,l.otraReferencia]})()"),['F1','VENTA QA',12,'a1',null,'a1',[{desc:'VENTA QA',cant:1,precio:100}],'x']);
check('H01 cotización versionada ida/vuelta',run("(()=>{const v={id:'c1',clienteId:'cl1',totalTotal:100,versiones:[{id:'v1'}],proyectoRef:'p1',_editadoEn:'fecha'};const r=DB._mapToSupabase('cotizaciones',v);const l=DB._mapFromSupabase('cotizaciones',r);return [r.proyecto_ref,l.proyectoRef,l.versiones,l._editadoEn,l.totalTotal]})()"),['p1','p1',[{id:'v1'}],'fecha',100]);
check('H01 datos_app no puede suplantar ID',run("DB._mapFromSupabase('ingresos',{id:'real',datos_app:{id:'falso',activoVentaId:'falso'},activo_venta_id:'valido'}).id"),'real');
check('H01 importe inválido bloqueado',run("(()=>{try{DB._mapToSupabase('ingresos',{subtotal:'error'});return false}catch{return true}})()"),true);
check('H01 cero se conserva',run("DB._mapToSupabase('cotizaciones',{totalTotal:0}).total_total"),0);
run("_sbConnected=true; _sbClient={from:()=>({select:()=>({order:()=>({range:async()=>({data:[],error:null})})}),upsert:()=>({select:async()=>({data:[],error:null})})})};localStorage.setItem('dt_proyectos',JSON.stringify([{id:'pr1',nombre:'QA'}]))");
check('H02 respuesta incompleta no confirma', (await run("DB._syncTableToSupabase('proyectos', DB.get('proyectos'))")).ok,false);
check('H02 conserva pendiente',run("DB._pendingKeys().includes('proyectos')"),true);
run("_sbClient={from:()=>({select:()=>({order:()=>({range:async()=>({data:[],error:null})})}),upsert:rows=>({select:async()=>({data:rows,error:null})})})}");
check('H02 respuesta completa confirma', (await run("DB._syncTableToSupabase('proyectos', DB.get('proyectos'))")).ok,true);
check('H02 limpia pendiente solamente tras confirmación',run("DB._pendingKeys().includes('proyectos')"),false);
check('H01 estados proyecto bidireccionales',run("DB._mapFromSupabase('proyectos', DB._mapToSupabase('proyectos',{estado:'finalizado'})).estado"),'finalizado');
check('H01 estado planificacion',run("DB._mapToSupabase('proyectos',{estado:'planificacion'}).estado"),'planificacion');
check('H01 estados ingreso bidireccionales',run("DB._mapFromSupabase('ingresos', DB._mapToSupabase('ingresos',{estado:'pagado'})).estado"),'pagado');
check('H01 ingreso vencido',run("DB._mapToSupabase('ingresos',{estado:'vencido'}).estado"),'vencido');
console.log(JSON.stringify({passCount,known,failures}));if(failures)process.exitCode=1;
})().catch(e=>{console.error(e.stack);process.exitCode=1});
