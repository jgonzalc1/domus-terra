'use strict';
// El reporte del proyecto incluye las reuniones del cronograma en la sección 2.
const fs=require('fs'),vm=require('vm'),assert=require('assert');
const html=fs.readFileSync(__dirname+'/../index.html','utf8');
const fn=n=>{const i=html.indexOf('function '+n+'(');assert.ok(i>0,n);let d=0,j=html.indexOf('{',i);for(let k=j;k<html.length;k++){if(html[k]==='{')d++;else if(html[k]==='}'&&--d===0)return html.slice(i,k+1);}};
const ctx={erpDocumentLogo:()=>'',erpLocalStorage:{getItem:()=>'[]'},calcPresupTotal:()=>0,getGastos:()=>[],Date,JSON,Math,parseFloat,String};
// Cualquier otra función global del ERP que use el reporte se simula con un valor neutro.
const neutro=new Proxy(function(){},{get:(o,k)=>k===Symbol.toPrimitive?()=>'':neutro,apply:()=>neutro});
const base={...ctx};for(const k of ['getConfig','erpDocumentHeader','erpDocumentFooter'])base[k]=()=>({});
vm.createContext(base);Object.assign(ctx,base);
vm.runInContext([fn('calcAvanceGantt'),fn('erpIdentityHtml'),fn('erpReunionEstado'),fn('generarHTMLReporte')].join('\n'),base);
const p={id:'p1',nombre:'Casa',avance:0,actividades:[{nombre:'Muros',avance:50,inicio:'2026-12-01',fin:'2026-12-04'},{nombre:'Techo',avance:100}],reuniones:[
 {id:'r2',fecha:'2026-12-20',hora:'10:00',asunto:'Revisión <b>planos</b>',lugar:'Obra',estado:'realizada'},
 {id:'r1',fecha:'2026-12-10',hora:'09:00',asunto:'Arranque',estado:'cancelada'}]};
base.getProyecto=()=>p;
let out;for(let n=0;n<30;n++){try{out=base.generarHTMLReporte(p);break;}catch(e){const m=/(\w+) is not defined/.exec(e.message);if(!m)throw e;base[m[1]]=()=>neutro;}}
assert.ok(out.includes('63%'),'avance general = ponderado del cronograma (no p.avance)');
const s2=out.slice(out.indexOf('2. Cronograma'),out.indexOf('3. Presupuesto'));
assert.ok(s2.includes('Reuniones del proyecto'),'sección de reuniones');
assert.ok(s2.indexOf('Arranque')<s2.indexOf('Revisión'),'orden por fecha');
assert.ok(s2.includes('Revisión &lt;b&gt;planos&lt;/b&gt;'),'texto escapado');
assert.ok(s2.includes('✔ Realizada')&&s2.includes('✕ Cancelada'),'estados');
assert.ok(!base.generarHTMLReporte({...p,reuniones:[]}).includes('Reuniones del proyecto'),'sin reuniones no hay tabla');
if(process.env.REPORTE_HTML)fs.writeFileSync(process.env.REPORTE_HTML,'<meta charset=utf-8><body style="font-family:Arial;padding:20px">'+s2);
console.log('OK: reporte del proyecto con reuniones.');
