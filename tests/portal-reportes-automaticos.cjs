'use strict';
// SEC-011 PR 5: el ERP incorpora solo los reportes del portal y permite anularlos (simulación sin navegador).
const fs=require('fs'),vm=require('vm'),assert=require('assert');
const codigo=fs.readFileSync('assets/equipo-obra.js','utf8');
const A='aaaaaaaa-0000-0000-0000-000000000001',U='00000000-0000-0000-0000-0000000000a1';
const foto=A+'/P1/'+U+'/11111111-1111-1111-1111-111111111111.jpg';
function entorno(servidor){
 const store={dt_bitacora:'[]'};let proyectos=[{id:'P1',nombre:'Casa',actividades:[{id:'A1',nombre:'Cimientos',avance:20},{id:'A2',nombre:'Muros',avance:0}]}];
 const marcas=[],avisos=[];let confirmar=true;
 const sb={rpc:async(n,a)=>{if(n==='erp_equipo_reportes')return {data:JSON.parse(JSON.stringify(servidor))};
   if(n==='erp_equipo_revisar_reporte'){marcas.push([a.p_tipo,a.p_id,a.p_estado]);return {data:true};}return {error:{message:'x'}};},functions:{invoke:async()=>({data:{urls:{}}})}};
 const ctx={window:{},document:{getElementById:()=>null,addEventListener:()=>{},visibilityState:'visible',querySelectorAll:()=>[]},
  setInterval:()=>0,confirm:()=>confirmar,console,
  _sbClient:sb,erpTenantBridge:{current:()=>({empresa:A})},erpIdentityAal:'aal2',erpPlanCanModule:()=>true,erpAutoBusy:false,
  erpLocalStorage:{getItem:k=>store[k]??null},getProyectos:()=>JSON.parse(JSON.stringify(proyectos)),setProyectos:a=>{proyectos=JSON.parse(JSON.stringify(a));},
  setBitacoraAll:a=>{store.dt_bitacora=JSON.stringify(a);}};
 ctx.window.mostrarToast=(m)=>avisos.push(m);
 vm.createContext(ctx);vm.runInContext(codigo,ctx);
 return {w:ctx.window,marcas,avisos,proyectos:()=>proyectos,bitacora:()=>JSON.parse(store.dt_bitacora),setConfirmar:v=>{confirmar=v;}};
}
(async()=>{
 const servidor={avances:[
  {id:'r2',proyecto_id:'P1',actividad_id:'A1',avance:45,estado:'reportado',creado_en:'2026-12-15T10:00:00Z',autor:'arq@x.com'},
  {id:'r1',proyecto_id:'P1',actividad_id:'A1',avance:35,estado:'reportado',creado_en:'2026-12-15T09:00:00Z',autor:'arq@x.com'},
  {id:'r3',proyecto_id:'PX',actividad_id:'A1',avance:90,estado:'reportado',creado_en:'2026-12-15T09:00:00Z'},
  {id:'r4',proyecto_id:'P1',actividad_id:'A2',avance:10,estado:'descartado',creado_en:'2026-12-15T09:00:00Z'}],
  bitacora:[{id:'b1',proyecto_id:'P1',fecha:'2026-12-15',descripcion:'Fundición',fotos:[foto,'../malo.jpg'],estado:'nuevo',autor:'arq@x.com',personal:8},
   {id:'b2',proyecto_id:'PX',fecha:'2026-12-15',descripcion:'Otro',fotos:[],estado:'nuevo'}]};
 const e=entorno(servidor);
 assert.strictEqual(await e.w.erpPortalImportar(true),3);
 const a1=e.proyectos()[0].actividades[0];
 assert.strictEqual(a1.avance,45,'queda el último reportado');
 assert.deepStrictEqual(a1.portalHistorial.map(h=>[h.id,h.previo,h.avance]),[['r1',20,35],['r2',35,45]]);
 assert.strictEqual(e.proyectos()[0].actividades[1].avance,0,'descartado no se aplica');
 const bit=e.bitacora();assert.strictEqual(bit.length,1,'solo proyectos existentes');
 assert.strictEqual(bit[0].portalId,'b1');assert.deepStrictEqual(bit[0].portalFotos,[foto],'solo rutas válidas');assert.strictEqual(bit[0].tipo,'foto');
 assert.deepStrictEqual(e.marcas,[['avance','r1','aplicado'],['avance','r2','aplicado'],['bitacora','b1','incorporado']],'proyecto ausente queda pendiente');
 // Repetir (p. ej. si el marcado falló): no duplica ni vuelve a cambiar el avance.
 e.marcas.length=0;await e.w.erpPortalImportar(true);
 assert.strictEqual(e.bitacora().length,1);assert.strictEqual(e.proyectos()[0].actividades[0].portalHistorial.length,2);
 assert.strictEqual(e.proyectos()[0].actividades[0].avance,45);
 // Anular el último avance: vuelve al valor anterior.
 e.marcas.length=0;await e.w.erpPortalAnularBitacora('b1');assert.deepStrictEqual(e.marcas,[['bitacora','b1','anulado']]);
 // Anular el avance r2 (el vigente): la actividad vuelve a 35 %.
 e.marcas.length=0;await e.w.erpPortalAnularAvance('P1','A1','r2');
 assert.strictEqual(e.proyectos()[0].actividades[0].avance,35);assert.deepStrictEqual(e.marcas,[['avance','r2','anulado']]);
 // Repetir importación tras anular: no se vuelve a aplicar r2.
 e.marcas.length=0;await e.w.erpPortalImportar(true);
 assert.strictEqual(e.proyectos()[0].actividades[0].avance,35,'anulado no se reaplica');
 assert.deepStrictEqual(e.marcas.filter(m=>m[1]==='r2'),[['avance','r2','aplicado'],['avance','r2','anulado']],'re-sincroniza el estado anulado');
 // Anular r1 cuando el avance ya cambió por una edición manual: no se pisa el valor actual.
 e.proyectos()[0].actividades[0].avance=60;e.marcas.length=0;await e.w.erpPortalAnularAvance('P1','A1','r1');
 assert.strictEqual(e.proyectos()[0].actividades[0].avance,60);assert.deepStrictEqual(e.marcas,[['avance','r1','anulado']]);
 e.proyectos()[0].actividades[0].avance=35;
 // Cancelar la confirmación no cambia nada.
 e.setConfirmar(false);e.marcas.length=0;await e.w.erpPortalAnularAvance('P1','A2','r9');
 assert.strictEqual(e.marcas.length,0);
 console.log('OK: reportes del portal se incorporan solos, sin duplicar, y se pueden anular.');
})().catch(err=>{console.error(err);process.exit(1);});
