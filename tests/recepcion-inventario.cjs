// Primera recepción de inventario: la cuenta puente 2103 se crea en ese momento y todavía no está en el catálogo guardado.
const fs=require('fs'),assert=require('assert'),path=require('path');
const html=fs.readFileSync(path.join(__dirname,'..','index.html'),'utf8');
const fn=n=>{const i=html.indexOf('\nfunction '+n+'(');assert(i>=0,n+' no encontrada');const f=html.indexOf('\n}\n',i);return html.slice(i,f+3);};
const guardadas=[{id:'c1120',codigo:'1120',tipo:'1',activa:true},{id:'g',codigo:'1100',grupo:true}];
const {validar,puente}=new Function('getCuentas','getPeriodosCerrados',
 fn('_cuentaOperativa')+fn('_validarPartidaDoble')+fn('erpCompraCuentaPuente')+';return {validar:_validarPartidaDoble,puente:erpCompraCuentaPuente};')(()=>guardadas,()=>[]);
const asiento=()=>[{debitoId:'1120',creditoId:'2103',monto:8500}];
const catalogo=guardadas.slice();puente(catalogo);
assert.throws(()=>validar(asiento(),'Recepción','2026-12-15'),/Cuenta inexistente/,'sin catálogo se valida contra lo guardado');
const e=asiento();validar(e,'Recepción','2026-12-15',catalogo);
assert.deepStrictEqual([e[0].debitoId,e[0].creditoId],['c1120','cta_inv_2103']);
assert.throws(()=>validar([{debitoId:'1100',creditoId:'2103',monto:1}],'Recepción','2026-12-15',catalogo),/Cuenta inexistente/);
assert(/_validarPartidaDoble\(asientos,'Recepción de inventario',fecha,cuentas\)/.test(fn('erpCompraConfirmarRecepcion')),'la recepción debe validar con el catálogo que va a guardar');
// El estado del activo se muestra como etiqueta y no como código HTML; un valor desconocido se escapa.
const celda=html.match(/\$\{(Object\.hasOwn\(ESTADO_ACTIVO_BADGE[^}]*)\}/);assert(celda,'celda de estado del activo');
const pinta=new Function('ESTADO_ACTIVO_BADGE','erpIdentityHtml','a','return '+celda[1]);
const esc=v=>String(v).replace(/</g,'&lt;');
assert.strictEqual(pinta({operativo:'<span>Operativo</span>'},esc,{estado:'operativo'}),'<span>Operativo</span>');
assert.strictEqual(pinta({},esc,{estado:'<img>'}),'&lt;img>');
console.log('OK primera recepción de inventario y estado del activo');
