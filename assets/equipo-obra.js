'use strict';
// SEC-011 · Configuración → Equipo de obra.
// El administrador invita al arquitecto (rol «Proyectos y obra») y decide a qué proyectos tiene acceso.
// Toda autorización ocurre en el servidor (RPC erp_equipo_* y Edge Function erp-invitar-equipo); esta vista
// solo muestra lo que el servidor devuelve y nunca escribe en las tablas del ERP.
(()=>{
const $=id=>document.getElementById(id);
let cargando=false,enviando=false,estado=null,reportes=null;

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

// ── Reportes de obra (avance y bitácora enviados desde el portal) ──────────────────────────────────────────
// El portal nunca escribe en los datos del ERP: aquí el administrador decide. «Aplicar» cambia el avance en el
// proyecto local y lo sincroniza como cualquier edición del ERP; «Agregar a la bitácora» crea la entrada local.
async function cargarReportes(){
 const ctx=contexto(),cont=$('cfg-equipo-reportes');if(!cont)return;
 if(!ctx){cont.replaceChildren(el('p',{class:'cfg-profile-note',text:'Se requiere una sesión segura con doble factor.'}));return;}
 try{
  const r=await ctx.sb.rpc('erp_equipo_reportes',{p_empresa:ctx.empresa});
  if(r.error||!r.data||!Array.isArray(r.data.avances)||!Array.isArray(r.data.bitacora))throw Error();
  reportes=r.data;pintarReportes();fotos(ctx);
 }catch(_){cont.replaceChildren(el('p',{class:'cfg-profile-note',text:'No se pudieron consultar los reportes de obra.'}));}
}
const ESTADOS={reportado:'Pendiente',nuevo:'Pendiente',aplicado:'Aplicado',incorporado:'Incorporado',descartado:'Descartado'};
function pintarReportes(){
 const cont=$('cfg-equipo-reportes');if(!cont||!reportes)return;
 const pend=reportes.avances.filter(r=>r.estado==='reportado').length+reportes.bitacora.filter(b=>b.estado==='nuevo').length;
 const btn=$('cfg-tab-btn-equipo');if(btn)btn.textContent='👷 Equipo de obra'+(pend?' ('+pend+')':'');
 const av=reportes.avances.map(r=>el('div',{class:'cfg-equipo-miembro'},
  el('div',{class:'cfg-profile-role-row'},el('strong',{text:String(r.proyecto||r.proyecto_id)+' · '+String(r.actividad||r.actividad_id)}),el('span',{class:'cfg-equipo-badge'+(r.estado==='reportado'?'':' ok'),text:ESTADOS[r.estado]||r.estado})),
  el('p',{class:'cfg-profile-note',text:'Avance reportado: '+Number(r.avance)+' % (en el ERP: '+(r.avance_erp==null?'—':Number(r.avance_erp)+' %')+') · '+String(r.autor||'')+' · '+fecha(r.creado_en)+(r.nota?' · '+r.nota:'')}),
  r.estado==='reportado'?el('div',{class:'cfg-equipo-acciones'},
   el('button',{class:'btn btn-primary btn-sm',type:'button',text:'Aplicar en el proyecto',on:{click:()=>aplicarAvance(r)}}),
   el('button',{class:'btn btn-sm',type:'button',text:'Descartar',on:{click:()=>revisar('avance',r.id,'descartado','Reporte descartado.')}})):null));
 const bi=reportes.bitacora.map(b=>el('div',{class:'cfg-equipo-miembro'},
  el('div',{class:'cfg-profile-role-row'},el('strong',{text:String(b.proyecto||b.proyecto_id)+' · '+fecha(b.fecha)}),el('span',{class:'cfg-equipo-badge'+(b.estado==='nuevo'?'':' ok'),text:ESTADOS[b.estado]||b.estado})),
  el('p',{class:'cfg-equipo-texto',text:String(b.descripcion||'')}),
  b.incidencias?el('p',{class:'cfg-profile-note',text:'Incidencias: '+b.incidencias}):null,
  Array.isArray(b.fotos)&&b.fotos.length?el('div',{class:'cfg-equipo-fotos'},...b.fotos.map(f=>el('a',{class:'cfg-equipo-foto','data-ruta':f,target:'_blank',rel:'noopener noreferrer',text:'Foto'}))):null,
  el('p',{class:'cfg-profile-note',text:[b.clima,b.personal!=null?'Personal: '+b.personal:'',b.autor||'',fecha(b.creado_en)].filter(Boolean).join(' · ')}),
  b.estado==='nuevo'?el('div',{class:'cfg-equipo-acciones'},
   el('button',{class:'btn btn-primary btn-sm',type:'button',text:'Agregar a la bitácora',on:{click:()=>incorporarBitacora(b)}}),
   el('button',{class:'btn btn-sm',type:'button',text:'Descartar',on:{click:()=>revisar('bitacora',b.id,'descartado','Registro descartado.')}})):null));
 cont.replaceChildren(
  el('h4',{class:'cfg-equipo-sub',text:'Avance por actividad'}),...(av.length?av:[el('p',{class:'cfg-profile-note',text:'Sin reportes de avance.'})]),
  el('h4',{class:'cfg-equipo-sub',text:'Bitácora con fotos'}),...(bi.length?bi:[el('p',{class:'cfg-profile-note',text:'Sin registros de bitácora.'})]));
}
async function fotos(ctx){
 const rutas=[...new Set(reportes.bitacora.flatMap(b=>Array.isArray(b.fotos)?b.fotos:[]))].slice(0,50);if(!rutas.length)return;
 try{
  const r=await ctx.sb.functions.invoke('erp-portal-fotos',{body:{accion:'ver',rutas}});const urls=r.data?.urls||{};
  for(const a of document.querySelectorAll('#cfg-equipo-reportes a[data-ruta]')){const u=urls[a.dataset.ruta];
   if(typeof u==='string'&&u.startsWith('https://fzbevtsxdqzskqfqanyi.supabase.co/storage/')){a.href=u;a.replaceChildren(el('img',{src:u,alt:'Foto de obra',loading:'lazy'}));}}
 }catch(_){}
}
async function revisar(tipo,id,estadoNuevo,ok){
 const ctx=contexto();if(!ctx){aviso('Se requiere una sesión segura con doble factor.','error');return false;}
 const r=await ctx.sb.rpc('erp_equipo_revisar_reporte',{p_tipo:tipo,p_id:id,p_estado:estadoNuevo});
 if(r.error||r.data!==true){aviso('No se pudo actualizar el reporte; quizá ya fue revisado.','error');await cargarReportes();return false;}
 if(ok)aviso(ok,'success');await cargarReportes();return true;
}
function aplicarAvance(r){
 /* global getProyectos, setProyectos */
 const lista=typeof getProyectos==='function'?getProyectos():[];
 const p=lista.find(x=>x.id===r.proyecto_id),act=Array.isArray(p?.actividades)?p.actividades.find(a=>a.id===r.actividad_id):null;
 if(!act){aviso('La actividad ya no existe en el proyecto del ERP.','error');return;}
 if(!confirm('¿Cambiar el avance de «'+String(act.nombre||'actividad')+'» de '+(Number(act.avance)||0)+' % a '+Number(r.avance)+' %?'))return;
 act.avance=Math.min(100,Math.max(0,Number(r.avance)||0));
 if(typeof setProyectos!=='function'){aviso('No se pudo guardar el proyecto.','error');return;}
 setProyectos(lista);
 return revisar('avance',r.id,'aplicado','Avance aplicado. Se sincronizará con la nube.');
}
function incorporarBitacora(b){
 /* global erpLocalStorage, setBitacoraAll */
 if(typeof erpLocalStorage==='undefined'||typeof setBitacoraAll!=='function'){aviso('No se pudo abrir la bitácora.','error');return;}
 if(!(typeof getProyectos==='function'?getProyectos():[]).some(p=>p.id===b.proyecto_id)){aviso('El proyecto ya no existe en el ERP.','error');return;}
 let todos=[];try{todos=JSON.parse(erpLocalStorage.getItem('dt_bitacora')||'[]');}catch(_){todos=[];}
 const n=Array.isArray(b.fotos)?b.fotos.length:0;
 todos.push({id:'bit_'+Date.now(),proyectoId:b.proyecto_id,fecha:String(b.fecha||''),tipo:n?'foto':'avance',clima:String(b.clima||''),
  residente:String(b.autor||''),descripcion:String(b.descripcion||''),incidencias:String(b.incidencias||''),
  linkFotos:n?'Portal del Arquitecto: '+n+' foto(s) (Configuración → Equipo de obra)':'',personal:b.personal==null?'':String(b.personal),avance:null,creadoEn:new Date().toISOString()});
 setBitacoraAll(todos);
 return revisar('bitacora',b.id,'incorporado','Agregado a la bitácora del proyecto.');
}

window.erpEquipoRender=function(){pintar();cargar();cargarReportes();};
document.addEventListener('DOMContentLoaded',()=>{$('cfg-equipo-form')?.addEventListener('submit',invitar);$('cfg-equipo-recargar')?.addEventListener('click',()=>cargar());$('cfg-equipo-reportes-recargar')?.addEventListener('click',()=>cargarReportes());});
})();
