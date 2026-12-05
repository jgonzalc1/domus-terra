import {createTenantContext} from './tenant-context.mjs';
import {createDemoTransport,memoryStorage,actor} from './demo-fixtures.mjs';
import {journalReport,journalXlsx} from './report-model.mjs';
const transport=createDemoTransport({delay:25}),ctx=createTenantContext({verify:transport.verify,storage:memoryStorage(),transport});
const el=id=>document.getElementById(id),txt=(id,v)=>{el(id).textContent=String(v);};
const money=v=>new Intl.NumberFormat('es-GT',{style:'currency',currency:'GTQ'}).format(v);
const status=(message,error=false)=>{txt('status',message);el('status').classList.toggle('error',error);};
const activeButtons=on=>{for(const id of ['print','excel','create','new-client'])el(id).disabled=!on;};
let generation=0,version=1,displayed=null,serial=0;
function renderVersion(){txt('version','Beta de prueba '+version);txt('release-note',version===1?'Cada reporte contiene solo registros de la empresa seleccionada.':'Mejora beta compartida: totales verificados y reporte identificado por empresa.');}
function resetView(){displayed=null;activeButtons(false);for(const id of ['sidebar-mark','report-mark','k-clients','k-projects','k-employees','k-journal','debe','haber'])txt(id,'—');txt('sidebar-name','Selecciona empresa');txt('report-company','Empresa no seleccionada');txt('report-identity','Los datos se muestran tras validar la selección.');txt('subtitle','Selecciona una empresa de prueba.');el('journal-body').replaceChildren();el('clients-body').replaceChildren();el('new-client').value='';document.documentElement.style.setProperty('--accent','#1a56db');}
function appendRow(parent,values,numeric=[]){const tr=document.createElement('tr');for(const [i,v] of values.entries()){const td=document.createElement('td');td.textContent=String(v);if(numeric.includes(i))td.className='num';tr.append(td);}el(parent).append(tr);}
async function selectCompany(empresa){
 const request=++generation;resetView();if(!empresa){ctx.clear();status('Selecciona una empresa.');return;}status('Validando empresa y cargando sus datos…');
 try{const scope=await ctx.select(actor,empresa);const [identity,clients,projects,employees,journal,lines]=await Promise.all([ctx.identity(),ctx.read('clientes'),ctx.read('proyectos'),ctx.read('empleados'),ctx.read('diario_contable'),ctx.read('diario_partidas')]);if(request!==generation)return;
 const r=journalReport(scope,identity,journal,lines);
 displayed=r;document.documentElement.style.setProperty('--accent',identity.color);txt('sidebar-mark',identity.initials);txt('report-mark',identity.initials);txt('sidebar-name',r.nombre);txt('subtitle','Información exclusiva de '+r.nombre+'.');txt('report-company',r.nombre);txt('report-identity',r.razon+' · NIT: '+r.nit+' · '+r.direccion);txt('k-clients',clients.length);txt('k-projects',projects.length);txt('k-employees',employees.length);txt('k-journal',journal.length);txt('debe',money(r.debe));txt('haber',money(r.haber));
 for(const p of r.rows)appendRow('journal-body',[p.id,p.fecha,p.descripcion,p.cuenta,money(p.debe),money(p.haber)],[4,5]);for(const c of clients)appendRow('clients-body',[c.id,c.nombre]);activeButtons(true);status('Empresa validada. El resto de empresas permanece separado.');
 }catch(e){if(request===generation){ctx.clear();resetView();status(e.message,true);}}
}
for(const company of transport.listCompanies()){const o=document.createElement('option');o.value=company.empresa_id;o.textContent=company.datos.nombreEmpresa;el('empresa').append(o);}
el('empresa').addEventListener('change',()=>void selectCompany(el('empresa').value));
el('update').addEventListener('click',()=>{version++;renderVersion();status('Actualización ficticia aplicada a la versión compartida. Los registros no cambiaron.');});
el('print').addEventListener('click',()=>{if(displayed&&ctx.current()?.empresa===displayed.empresa_id)window.print();});
el('excel').addEventListener('click',()=>{if(!displayed||ctx.current()?.empresa!==displayed.empresa_id)return;const url=URL.createObjectURL(new Blob([journalXlsx(displayed)],{type:'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'}));const a=document.createElement('a');a.href=url;a.download='diario-ficticio-'+displayed.nombre.toLowerCase().replace(/[^a-z0-9]+/g,'-')+'.xlsx';a.click();setTimeout(()=>URL.revokeObjectURL(url),10000);});
el('create-client').addEventListener('submit',async event=>{event.preventDefault();const scope=ctx.current(),name=el('new-client').value.trim();if(!scope||!name)return;el('empresa').disabled=true;activeButtons(false);try{await ctx.sync('clientes',[{expected:null,new:{id:'CLI-PRUEBA-'+(++serial),nombre:name}}]);if(ctx.current()?.empresa===scope.empresa)await selectCompany(scope.empresa);status('Cliente ficticio creado solo en esta empresa.');}catch(e){status(e.message,true);if(displayed)activeButtons(true);}finally{el('empresa').disabled=false;}});
renderVersion();el('empresa').selectedIndex=1;void selectCompany(el('empresa').value);
