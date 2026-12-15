'use strict';
// SEC-011 · Configuración → Equipo de obra.
// El administrador invita al arquitecto (rol «Proyectos y obra») y decide a qué proyectos tiene acceso.
// Toda autorización ocurre en el servidor (RPC erp_equipo_* y Edge Function erp-invitar-equipo); esta vista
// solo muestra lo que el servidor devuelve. Los reportes del portal se incorporan al proyecto local (ver abajo).
(()=>{
const $=id=>document.getElementById(id);
let cargando=false,enviando=false,estado=null;

function el(tag,props={},...hijos){
 const n=document.createElement(tag);
 for(const [k,v] of Object.entries(props)){
  if(k==='class')n.className=v;else if(k==='text')n.textContent=v;else if(k==='on')for(const [ev,fn] of Object.entries(v))n.addEventListener(ev,fn);
  else if(v===true)n.setAttribute(k,'');else if(v!==false&&v!=null)n.setAttribute(k,String(v));
 }
 for(const h of hijos)if(h!=null)n.append(h);
 return n;
}
// _sbClient, erpTenantBridge y erpIdentityAal son variables globales del ERP (declaradas con let/const en index.html).
function contexto(){
 /* global _sbClient, erpTenantBridge, erpIdentityAal */
 const sb=typeof _sbClient!=='undefined'?_sbClient:null;
 const empresa=typeof erpTenantBridge!=='undefined'?erpTenantBridge.current?.()?.empresa:null;
 const aal=typeof erpIdentityAal!=='undefined'?erpIdentityAal:null;
 if(!sb||aal!=='aal2'||typeof empresa!=='string')return null;
 return {sb,empresa};
}
function proyectosLocales(){
 try{return (typeof window.getProyectos==='function'?window.getProyectos():[]).filter(p=>p&&typeof p.id==='string'&&p.estado!=='anulado')
  .map(p=>({id:p.id,nombre:String(p.nombre||p.codigo||p.id),codigo:String(p.codigo||'')})).sort((a,b)=>a.nombre.localeCompare(b.nombre,'es'));}
 catch(_){return [];}
}
function nombreProyecto(id){const p=proyectosLocales().find(x=>x.id===id);return p?p.nombre:id;}
function aviso(msg,tipo){if(typeof window.mostrarToast==='function')window.mostrarToast(msg,tipo||'info');}
function fecha(v){try{return new Date(v).toLocaleDateString('es-GT',{day:'2-digit',month:'short',year:'numeric'});}catch(_){return '';}}
async function errorDe(r){let m='';try{m=(await r.error?.context?.json())?.error||'';}catch(_){}return m||r.error?.message||'No se pudo completar la operación.';}
function status(t){const s=$('cfg-equipo-status');if(s)s.textContent=t;}

async function cargar(){
 const ctx=contexto();if(!ctx){status('Se requiere una sesión segura con doble factor.');return;}
 if(cargando)return;cargando=true;status('Consultando el equipo de obra…');
 try{
  const r=await ctx.sb.rpc('erp_equipo_listar',{p_empresa:ctx.empresa});
  if(r.error)throw Error(r.error.code==='42501'?'Solo el administrador puede gestionar el equipo de obra.':'No se pudo consultar el equipo de obra.');
  if(!r.data||!Array.isArray(r.data.miembros)||!Array.isArray(r.data.invitaciones))throw Error('Respuesta inválida del servidor.');
  estado=r.data;pintar();status('');
 }catch(e){estado=null;pintar();status(e.message);}
 finally{cargando=false;}
}

function pintar(){
 const lista=$('cfg-equipo-miembros'),invs=$('cfg-equipo-invitaciones'),opciones=$('cfg-equipo-proyectos');
 if(!lista||!invs||!opciones)return;
 const proyectos=proyectosLocales();
 opciones.replaceChildren(...(proyectos.length?proyectos.map(p=>el('label',{class:'cfg-equipo-check'},el('input',{type:'checkbox',value:p.id}),' '+p.nombre+(p.codigo?' · '+p.codigo:''))):[el('p',{class:'cfg-profile-note',text:'No hay proyectos registrados.'})]));
 const miembros=estado?.miembros||[];
 lista.replaceChildren(...(miembros.length?miembros.map(m=>tarjetaMiembro(m,proyectos)):[el('p',{class:'cfg-profile-note',text:estado?'Aún no hay integrantes en el equipo de obra.':'—'})]));
 const pendientes=(estado?.invitaciones||[]).filter(i=>['reservada','enviada','vencida','fallida'].includes(i.estado));
 invs.replaceChildren(...(pendientes.length?pendientes.map(tarjetaInvitacion):[el('p',{class:'cfg-profile-note',text:'Sin invitaciones pendientes.'})]));
}

function tarjetaMiembro(m,proyectos){
 const asign=Array.isArray(m.asignaciones)?m.asignaciones:[];
 const libres=proyectos.filter(p=>!asign.some(a=>a.proyecto_id===p.id));
 const sel=el('select',{class:'form-control','aria-label':'Proyecto para asignar'},el('option',{value:'',text:'Asignar otro proyecto…'}),...libres.map(p=>el('option',{value:p.id,text:p.nombre})));
 const fila=el('div',{class:'cfg-equipo-miembro'},
  el('div',{class:'cfg-profile-role-row'},el('strong',{text:String(m.email||'')}),
   el('span',{class:m.activa?'cfg-equipo-badge ok':'cfg-equipo-badge off',text:m.activa?'Activo':'Desactivado'})),
  el('ul',{class:'cfg-equipo-lista'},...(asign.length?asign.map(a=>el('li',{},el('span',{text:String(a.proyecto||nombreProyecto(a.proyecto_id))}),
     m.activa?el('button',{class:'btn btn-sm',type:'button',text:'Quitar',on:{click:()=>revocar(a.id,String(a.proyecto||a.proyecto_id))}}):null)):[el('li',{class:'cfg-profile-note',text:'Sin proyectos asignados.'})])));
 if(m.activa){
  fila.append(el('div',{class:'cfg-equipo-acciones'},sel,
   el('button',{class:'btn btn-primary btn-sm',type:'button',text:'Asignar',on:{click:()=>asignar(m.usuario_id,sel.value)}}),
   el('button',{class:'btn btn-sm cfg-equipo-peligro',type:'button',text:'Desactivar acceso',on:{click:()=>desactivar(m.usuario_id,String(m.email||''))}})));
 }
 return fila;
}
function tarjetaInvitacion(i){
 const etiquetas={reservada:'Enviando',enviada:'Enviada',vencida:'Vencida',fallida:'No se pudo enviar'};
 return el('div',{class:'cfg-equipo-miembro'},
  el('div',{class:'cfg-profile-role-row'},el('strong',{text:String(i.email||'')}),el('span',{class:'cfg-equipo-badge',text:etiquetas[i.estado]||i.estado})),
  el('p',{class:'cfg-profile-note',text:'Proyectos: '+(Array.isArray(i.proyectos)?i.proyectos.map(nombreProyecto).join(', '):'—')+' · Vence: '+fecha(i.expira_en)}),
  ['reservada','enviada'].includes(i.estado)?el('button',{class:'btn btn-sm',type:'button',text:'Cancelar invitación',on:{click:()=>cancelar(i.id)}}):null);
}

async function accion(fn,ok){
 const ctx=contexto();if(!ctx){aviso('Se requiere una sesión segura con doble factor.','error');return;}
 try{await fn(ctx);if(ok)aviso(ok,'success');}catch(e){aviso(e.message,'error');}
 await cargar();
}
function asignar(usuario,proyecto){if(!proyecto){aviso('Elija un proyecto.','error');return;}
 return accion(async ctx=>{const r=await ctx.sb.rpc('erp_equipo_asignar',{p_empresa:ctx.empresa,p_usuario:usuario,p_proyecto:proyecto});if(r.error)throw Error('No se pudo asignar el proyecto.');},'Proyecto asignado.');}
function revocar(id,nombre){if(!confirm('¿Quitar el acceso a «'+nombre+'»?'))return;
 return accion(async ctx=>{const r=await ctx.sb.rpc('erp_equipo_revocar',{p_asignacion:id});if(r.error)throw Error('No se pudo quitar el acceso.');},'Acceso retirado.');}
function desactivar(usuario,email){if(!confirm('¿Desactivar el acceso de '+email+' a todos los proyectos?'))return;
 return accion(async ctx=>{const r=await ctx.sb.rpc('erp_equipo_desactivar',{p_empresa:ctx.empresa,p_usuario:usuario});if(r.error)throw Error('No se pudo desactivar el acceso.');},'Acceso desactivado.');}
function cancelar(id){
 return accion(async ctx=>{const r=await ctx.sb.rpc('erp_equipo_cancelar_invitacion',{p_invitacion:id});if(r.error)throw Error('No se pudo cancelar la invitación.');},'Invitación cancelada.');}

async function invitar(ev){
 ev.preventDefault();if(enviando)return;
 const ctx=contexto();if(!ctx){aviso('Se requiere una sesión segura con doble factor.','error');return;}
 const email=String($('cfg-equipo-email').value||'').trim().toLowerCase();
 const proyectos=[...$('cfg-equipo-proyectos').querySelectorAll('input[type=checkbox]:checked')].map(x=>x.value);
 if(!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)){aviso('Escriba un correo válido.','error');return;}
 if(!proyectos.length){aviso('Elija al menos un proyecto.','error');return;}
 enviando=true;const btn=$('cfg-equipo-invitar');btn.disabled=true;btn.textContent='Enviando…';
 try{
  const r=await ctx.sb.functions.invoke('erp-invitar-equipo',{body:{empresa_id:ctx.empresa,email,proyectos}});
  if(r.error)throw Error(await errorDe(r));
  if(r.data?.estado!=='enviada')throw Error('No se pudo enviar la invitación.');
  $('cfg-equipo-email').value='';$('cfg-equipo-proyectos').querySelectorAll('input:checked').forEach(x=>{x.checked=false;});
  aviso(r.data.cuenta_existente?'Se asignaron los proyectos. '+email+' ya tenía cuenta'+(r.data.aviso_enviado?' y recibió un aviso.':'; avísele que ingrese al portal.'):'Invitación enviada a '+email+'.','success');
 }catch(e){aviso(e.message,'error');}
 finally{enviando=false;btn.disabled=false;btn.textContent='Enviar invitación';await cargar();}
}

// ── Reportes del Portal del Arquitecto: se incorporan solos al proyecto ─────────────────────────────────
// El portal nunca escribe en los datos del ERP. Esta sesión de administrador (doble factor) trae los reportes
// pendientes, los aplica en los datos locales (avance de la actividad y bitácora del proyecto) y los sincroniza como
// cualquier edición del ERP; después los marca en el servidor. Cada aplicación queda registrada en el proyecto y se
// puede anular desde ahí: el avance vuelve al valor anterior y la entrada de bitácora se elimina.
const RUTA_FOTO=/^[a-f0-9-]{36}\/[A-Za-z0-9_-]{1,120}\/[a-f0-9-]{36}\/[a-f0-9-]{36}\.(jpg|png|webp)$/;
const URL_FOTOS='https://fzbevtsxdqzskqfqanyi.supabase.co/storage/';
let importando=false,ultimaImportacion=0;
function numero(v){const n=Number(v);return Number.isFinite(n)?Math.min(100,Math.max(0,Math.round(n*10)/10)):null;}
function bitacoraLocal(){try{const a=JSON.parse(erpLocalStorage.getItem('dt_bitacora')||'[]');return Array.isArray(a)?a:[];}catch(_){return [];}}
function refrescarVistas(){
 const visible=id=>{const n=$(id);return !!n&&n.style.display!=='none';};
 try{if(visible('proy-tab-gantt')&&typeof window.renderGanttProyecto==='function')window.renderGanttProyecto();}catch(_){}
 try{if(visible('proy-tab-bitacora')&&typeof window.renderBitacora==='function')window.renderBitacora();}catch(_){}
}
async function marcar(ctx,tipo,id,estadoNuevo){
 try{const r=await ctx.sb.rpc('erp_equipo_revisar_reporte',{p_tipo:tipo,p_id:id,p_estado:estadoNuevo});return !r.error&&r.data===true;}catch(_){return false;}
}
async function importarReportes(forzar){
 /* global erpLocalStorage, getProyectos, setProyectos, setBitacoraAll, erpPlanCanModule, erpAutoBusy */
 const ctx=contexto();
 if(!ctx||importando||document.visibilityState==='hidden')return 0;
 if(typeof erpPlanCanModule==='function'&&!erpPlanCanModule('proyectos'))return 0;
 if(typeof erpAutoBusy!=='undefined'&&erpAutoBusy)return 0;
 if(!forzar&&Date.now()-ultimaImportacion<120000)return 0;
 if(typeof getProyectos!=='function'||typeof setProyectos!=='function'||typeof setBitacoraAll!=='function'||typeof erpLocalStorage==='undefined')return 0;
 importando=true;ultimaImportacion=Date.now();
 try{
  const r=await ctx.sb.rpc('erp_equipo_reportes',{p_empresa:ctx.empresa});
  if(r.error||!r.data||!Array.isArray(r.data.avances)||!Array.isArray(r.data.bitacora))return 0;
  if(contexto()?.empresa!==ctx.empresa)return 0; // cambió de empresa mientras se consultaba
  const marcas=[];
  // Avance: del más antiguo al más reciente, para que quede el último reportado.
  const proyectos=getProyectos();let cambiaronProyectos=false;
  for(const rep of r.data.avances.filter(x=>x&&x.estado==='reportado').sort((a,b)=>String(a.creado_en).localeCompare(String(b.creado_en)))){
   const p=proyectos.find(x=>x&&x.id===rep.proyecto_id),act=Array.isArray(p?.actividades)?p.actividades.find(a=>a&&a.id===rep.actividad_id):null;
   const valor=numero(rep.avance);if(!act||valor==null)continue; // queda pendiente hasta que exista en este ERP
   if(!Array.isArray(act.portalHistorial))act.portalHistorial=[];
   const previo=act.portalHistorial.find(h=>h&&h.id===rep.id);
   if(previo){marcas.push(['avance',rep.id,'aplicado']);if(previo.anulado)marcas.push(['avance',rep.id,'anulado']);continue;}
   {
    act.portalHistorial.push({id:String(rep.id),avance:valor,previo:numero(act.avance)??0,autor:String(rep.autor||''),fecha:String(rep.creado_en||''),nota:String(rep.nota||'').slice(0,1000),aplicadoEn:new Date().toISOString()});
    if(act.portalHistorial.length>30)act.portalHistorial=act.portalHistorial.slice(-30);
    act.avance=valor;cambiaronProyectos=true;
   }
   marcas.push(['avance',rep.id,'aplicado']);
  }
  if(cambiaronProyectos)setProyectos(proyectos);
  // Bitácora: una entrada por reporte, identificada por portalId (no se duplica si se repite la importación).
  const ids=new Set(proyectos.map(p=>p&&p.id));const todos=bitacoraLocal();let cambioBitacora=false;
  for(const b of r.data.bitacora.filter(x=>x&&x.estado==='nuevo')){
   if(!ids.has(b.proyecto_id))continue;
   if(!todos.some(x=>x&&x.portalId===b.id)){
    const fotos=(Array.isArray(b.fotos)?b.fotos:[]).filter(f=>typeof f==='string'&&RUTA_FOTO.test(f)).slice(0,10);
    todos.push({id:'bit_portal_'+b.id,portalId:String(b.id),portalAutor:String(b.autor||''),portalFotos:fotos,proyectoId:b.proyecto_id,fecha:String(b.fecha||'').slice(0,10),
     tipo:fotos.length?'foto':'avance',clima:String(b.clima||''),residente:String(b.autor||''),descripcion:String(b.descripcion||''),incidencias:String(b.incidencias||''),
     linkFotos:'',personal:b.personal==null?'':String(b.personal),avance:null,creadoEn:String(b.creado_en||new Date().toISOString())});
    cambioBitacora=true;
   }
   marcas.push(['bitacora',b.id,'incorporado']);
  }
  if(cambioBitacora)setBitacoraAll(todos);
  let n=0;for(const [tipo,id,e] of marcas)if(await marcar(ctx,tipo,id,e))n++;
  if(cambiaronProyectos||cambioBitacora){refrescarVistas();if(n)aviso(n===1?'Se incorporó 1 reporte del Portal del Arquitecto.':'Se incorporaron '+n+' reportes del Portal del Arquitecto.','success');}
  return n;
 }catch(_){return 0;}finally{importando=false;}
}
async function anularAvance(proyectoId,actividadId,reporteId){
 const ctx=contexto();if(!ctx){aviso('Se requiere una sesión segura con doble factor.','error');return;}
 const proyectos=getProyectos(),p=proyectos.find(x=>x&&x.id===proyectoId),act=Array.isArray(p?.actividades)?p.actividades.find(a=>a&&a.id===actividadId):null;
 const h=Array.isArray(act?.portalHistorial)?act.portalHistorial.find(x=>x&&x.id===reporteId):null;
 if(!h||h.anulado){aviso('Ese reporte ya no está disponible.','error');return;}
 const actual=numero(act.avance)??0,revierte=actual===h.avance;
 const msg=revierte?'¿Anular este avance? «'+String(act.nombre||'Actividad')+'» volverá de '+h.avance+' % a '+h.previo+' %.'
  :'El avance de «'+String(act.nombre||'Actividad')+'» cambió después de este reporte (hoy '+actual+' %). ¿Anular el reporte sin cambiar el avance actual?';
 if(!confirm(msg))return;
 if(revierte)act.avance=h.previo;
 h.anulado=true;h.anuladoEn=new Date().toISOString();
 setProyectos(proyectos);
 const ok=await marcar(ctx,'avance',reporteId,'anulado');
 aviso(ok?'Avance anulado.':'Avance anulado en el ERP; el portal se actualizará en la próxima conexión.',ok?'success':'info');
 refrescarVistas();
}
async function anularBitacora(portalId){
 const ctx=contexto();if(ctx)await marcar(ctx,'bitacora',portalId,'anulado');
}
// Avances recibidos del portal en el proyecto abierto (pestaña Bitácora), con su botón Anular.
function pintarAvancesProyecto(proyectoId){
 const cont=$('bitacora-portal-avances');if(!cont)return;
 const p=(typeof getProyectos==='function'?getProyectos():[]).find(x=>x&&x.id===proyectoId);
 const filas=[];
 for(const a of (Array.isArray(p?.actividades)?p.actividades:[]))for(const h of (Array.isArray(a?.portalHistorial)?a.portalHistorial:[]))if(h&&!h.anulado)filas.push({a,h});
 filas.sort((x,y)=>String(y.h.fecha).localeCompare(String(x.h.fecha)));
 if(!filas.length){cont.replaceChildren();cont.style.display='none';return;}
 cont.style.display='';
 cont.replaceChildren(el('div',{class:'cfg-equipo-sub',text:'📲 Avances recibidos del Portal del Arquitecto'}),
  ...filas.slice(0,15).map(({a,h})=>el('div',{class:'bit-portal-avance'},
   el('div',{},el('strong',{text:String(a.nombre||'Actividad')+': '+h.previo+' % → '+h.avance+' %'}),
    el('span',{class:'cfg-profile-note',text:' · '+[h.autor,fecha(h.fecha)].filter(Boolean).join(' · ')+(h.nota?' · '+h.nota:'')})),
   el('button',{class:'btn btn-secondary btn-sm',type:'button',text:'Anular',on:{click:()=>anularAvance(proyectoId,a.id,h.id)}}))));
}
// Miniaturas de las fotos del portal dentro de la bitácora del ERP (URL firmadas de 10 minutos).
async function fotosEn(raiz){
 const ctx=contexto();if(!ctx||!raiz)return;
 const nodos=[...raiz.querySelectorAll('a[data-portal-ruta]')].filter(a=>RUTA_FOTO.test(a.dataset.portalRuta||''));
 const rutas=[...new Set(nodos.map(a=>a.dataset.portalRuta))].slice(0,50);if(!rutas.length)return;
 try{
  const r=await ctx.sb.functions.invoke('erp-portal-fotos',{body:{accion:'ver',rutas}});const urls=r.data?.urls||{};
  for(const a of nodos){const u=urls[a.dataset.portalRuta];
   if(typeof u==='string'&&u.startsWith(URL_FOTOS)){a.href=u;a.replaceChildren(el('img',{src:u,alt:'Foto de obra',loading:'lazy'}));}}
 }catch(_){}
}
window.erpPortalImportar=importarReportes;
window.erpPortalAnularBitacora=anularBitacora;
window.erpPortalAnularAvance=anularAvance;
window.erpPortalAvancesProyecto=pintarAvancesProyecto;
window.erpPortalFotosEn=fotosEn;
setInterval(()=>{importarReportes(false);},30000);
document.addEventListener('visibilitychange',()=>{if(document.visibilityState==='visible')importarReportes(false);});

window.erpEquipoRender=function(){pintar();cargar();importarReportes(true);};
document.addEventListener('DOMContentLoaded',()=>{$('cfg-equipo-form')?.addEventListener('submit',invitar);$('cfg-equipo-recargar')?.addEventListener('click',()=>cargar());});
})();
