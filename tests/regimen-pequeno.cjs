// Régimen y datos del contador en la nube; facturas de Pequeño Contribuyente sin IVA y 5% calculado aparte.
const fs=require('fs'),assert=require('assert'),path=require('path');
const html=fs.readFileSync(path.join(__dirname,'..','index.html'),'utf8');
const fn=n=>{const i=html.indexOf('\nfunction '+n+'(');assert(i>=0,n+' no encontrada');const una=html.slice(i+1,html.indexOf('\n',i+1));return una.endsWith('}')?una+'\n':html.slice(i,html.indexOf('\n}\n',i)+3);};
const linea=re=>html.match(re)[0]+'\n';
// 1. Lectura desde la nube
const nube=(local,datos)=>{
 const m=new Map([['cfg',JSON.stringify(local)]]);const ls={getItem:k=>m.has(k)?m.get(k):null,setItem:(k,v)=>m.set(k,v),removeItem:k=>m.delete(k)};
 new Function('erpLocalStorage','CONFIG_KEY','setConfig','erpSafeLogo','actualizarSidebar','crypto','row',"let erpIdentityDraftLogo='';"+linea(/^const ERP_IDENTITY_FIELDS=.*$/m)+linea(/^const ERP_FISCAL_FIELDS=.*$/m)+fn('erpApplyCloudIdentity')+";erpApplyCloudIdentity(row,'a');")
  (ls,'cfg',c=>m.set('cfg',JSON.stringify(c)),()=>'',()=>{},{randomUUID:()=>'u'},{datos,logo:''});
 return JSON.parse(m.get('cfg'));
};
const nuevo=nube({},{regimen:'general',moneda:'GTQ',simboloMoneda:'Q',limiteRegimen:'150000',contador:'Contador de prueba',nitContador:'1'});
assert.deepStrictEqual([nuevo.regimen,nuevo.limiteRegimen,nuevo.contador],['general',150000,'Contador de prueba'],'un navegador nuevo toma los datos de la nube');
const previo=nube({regimen:'general',contador:'Local',claveCierre:'x'},{nombreEmpresa:'E'});
assert.deepStrictEqual([previo.regimen,previo.contador,previo.claveCierre],['general','Local','x'],'sin datos en la nube se conserva lo local');
assert.strictEqual(nube({regimen:'general'},{regimen:'otro',moneda:'<b>'}).regimen,'general','un valor no válido se ignora');
assert(!/claveCierre/.test(linea(/^const ERP_FISCAL_FIELDS=.*$/m)),'la contraseña de cierre no va a la nube');
// 2. Factura según régimen
const factura=(regimen,{editando=null,ingresos=[],marcado=true,tipo='factura'}={})=>{
 const el={'ing-aplica-iva':{checked:marcado,disabled:false},'ing-iva-label':{},'ing-tot-subtotal':{},'ing-tot-iva':{},'ing-tot-total':{},'ing-peq-nota':{hidden:true},'ing-tipo':{value:tipo}};
 const fila={querySelectorAll:()=>[{value:'1'},{value:'1000'}],querySelector:()=>null};
 new Function('document','getConfig','getRegimen','getIngresos','_ingresoEditandoId',linea(/^const ERP_TASA_PEQUENO.*$/m)+fn('erpImpuestoPequeno')+fn('erpIngresoSinIva')+fn('erpIngresoIvaRegimen')+fn('calcularTotalesIngreso')+';calcularTotalesIngreso();')
  ({getElementById:i=>el[i]||null,querySelectorAll:()=>[fila]},()=>({}),()=>regimen,()=>ingresos,editando);
 return el;
};
let f=factura('pequeno');
assert.deepStrictEqual([f['ing-aplica-iva'].checked,f['ing-aplica-iva'].disabled,f['ing-tot-iva'].textContent,f['ing-tot-total'].textContent,f['ing-peq-nota'].hidden],[false,true,'Q 0.00','Q 1,000.00',false]);
assert(f['ing-peq-nota'].textContent.includes('Q 50.00'),'el 5% se informa aparte');
f=factura('general');
assert.deepStrictEqual([f['ing-aplica-iva'].disabled,f['ing-tot-iva'].textContent,f['ing-tot-total'].textContent,f['ing-peq-nota'].hidden],[false,'Q 120.00','Q 1,120.00',true]);
f=factura('pequeno',{editando:'v',ingresos:[{id:'v',tipo:'factura',aplicaIva:true}]});
assert.deepStrictEqual([f['ing-aplica-iva'].checked,f['ing-tot-total'].textContent],[true,'Q 1,120.00'],'una factura anterior con IVA no cambia');
assert.strictEqual(factura('pequeno',{tipo:'recibo',marcado:false})['ing-peq-nota'].hidden,true);
assert(html.includes("document.getElementById('ing-aplica-iva').checked && !erpIngresoSinIva()"),'al guardar tampoco se admite IVA');
// 3. Resumen del mes
const resumen=(regimen,ingresos)=>{const div={style:{}};new Function('document','getConfig','getIngresos','getGastos','fmt',linea(/^const ERP_TASA_PEQUENO.*$/m)+fn('erpImpuestoPequeno')+fn('actualizarResumenIVA')+";actualizarResumenIVA('2026-12');")({getElementById:()=>div},()=>({regimen}),()=>ingresos,()=>[],n=>n.toFixed(2));return div.innerHTML;};
const ventas=[{tipo:'factura',fecha:'2026-12-01',total:1000},{tipo:'factura',fecha:'2026-12-02',total:500,estado:'anulado'},{tipo:'recibo',fecha:'2026-12-03',total:300},{tipo:'factura',fecha:'2026-11-30',total:900}];
assert(/Q 1000\.00[\s\S]*Q 50\.00/.test(resumen('pequeno',ventas)));
assert(/IVA Débito Fiscal/.test(resumen('general',ventas)));
console.log('OK régimen en la nube y Pequeño Contribuyente');
