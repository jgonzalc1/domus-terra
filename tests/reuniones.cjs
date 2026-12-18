// Reuniones: se guardan en el cronograma del proyecto, sin tocar actividades ni avance.
const fs=require('fs'),vm=require('vm'),assert=require('assert');
const t=fs.readFileSync(__dirname+'/../index.html','utf8');
const i=t.indexOf('function erpReunionOpciones(');const j=t.indexOf('function erpFichaReunionesCliente(',i);assert(i>0&&j>i);
let proyectos=[{id:'p1',nombre:'Casa A',clienteId:'c1',actividades:[{id:'a1',avance:50}]},{id:'p2',nombre:'Casa B',clienteId:'c2'}];
const clientes=[{id:'c1',nombre:'Ana',email:'ana@example.com'},{id:'c2',nombre:'Beto'}];
const mk=()=>({value:'',checked:false,textContent:'',children:[],appendChild(o){this.children.push(o);},style:{}});
const els={};for(const k of ['reu-id','reu-proyecto-orig','reu-asunto','reu-fecha','reu-hora','reu-duracion','reu-lugar','reu-notas','reu-outlook','reu-cliente','reu-proyecto','modal-reu-titulo'])els[k]=mk();
let opened=[],toast='';
const ctx=vm.createContext({Date,URLSearchParams,String,Number,parseInt,proyectoActualId:null,
  document:{getElementById:k=>els[k],createElement:()=>({value:'',textContent:''})},
  getProyectos:()=>JSON.parse(JSON.stringify(proyectos)),setProyectos:a=>{proyectos=a;},getProyecto:id=>proyectos.find(p=>p.id===id),getClientes:()=>clientes,
  abrirModal(){},cerrarModal(){},mostrarToast:s=>{toast=s;},window:{open:u=>opened.push(u)},confirm:()=>true});
vm.runInContext(t.slice(i,j),ctx);
const invit=[];ctx.erpReunionEnviarInvitacion=(p,r,a)=>{invit.push([p,r,a]);};
ctx.abrirModalReunion({clienteId:'c1'});
assert.equal(els['reu-cliente'].value,'c1');
assert.deepEqual(els['reu-proyecto'].children.slice(1).map(o=>o.value),['p1'],'solo proyectos del cliente');
els['reu-asunto'].value='Revisión de planos';els['reu-fecha'].value='2026-12-20';els['reu-hora'].value='09:30';els['reu-duracion'].value='60';
els['reu-proyecto'].value='p1';els['reu-outlook'].checked=true;
ctx.guardarReunion();
assert.equal(proyectos[0].reuniones.length,1);assert.equal(proyectos[0].reuniones[0].asunto,'Revisión de planos');
assert.deepEqual(proyectos[0].actividades,[{id:'a1',avance:50}],'no toca actividades');
assert.equal(opened.length,0,'con proyecto no abre Outlook');assert.deepEqual(invit,[['p1',proyectos[0].reuniones[0].id,'enviar']],'el ERP envía la invitación');
// mover a otro proyecto al editar
ctx.abrirModalReunion({proyectoId:'p1',reunionId:proyectos[0].reuniones[0].id});
els['reu-cliente'].value='';ctx.erpReunionProyectosCliente();els['reu-proyecto'].value='p2';els['reu-outlook'].checked=false;ctx.guardarReunion();
assert.equal(proyectos[0].reuniones.length,0);assert.equal(proyectos[1].reuniones.length,1);assert.equal(invit.length,1);
// sin proyecto: no queda en cronograma y abre Outlook como respaldo
ctx.abrirModalReunion({clienteId:'c1'});els['reu-asunto'].value='Visita';els['reu-fecha'].value='2026-12-21';els['reu-hora'].value='10:00';els['reu-proyecto'].value='';els['reu-outlook'].checked=true;ctx.guardarReunion();
assert.equal(opened.length,1);assert.match(opened[0],/outlook\.office\.com/);assert.match(opened[0],/to=ana%40example\.com/);assert.equal(invit.length,1);
// sin asunto no guarda
ctx.abrirModalReunion({});els['reu-asunto'].value='';ctx.guardarReunion();assert.match(toast,/asunto/);
// avance del proyecto no usa reuniones
assert(!t.slice(t.indexOf('function calcAvanceGantt'),t.indexOf('function calcAvanceGantt')+900).includes('reuniones'));
console.log('OK: reuniones en el cronograma.');
