'use strict';
// SEC-011 · Configuración → Equipo de obra.
// El administrador invita al arquitecto (rol «Proyectos y obra») y decide a qué proyectos tiene acceso.
// Toda autorización ocurre en el servidor (RPC erp_equipo_* y Edge Function erp-invitar-equipo); esta vista
// solo muestra lo que el servidor devuelve y nunca escribe en las tablas del ERP.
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

window.erpEquipoRender=function(){pintar();cargar();};
document.addEventListener('DOMContentLoaded',()=>{$('cfg-equipo-form')?.addEventListener('submit',invitar);$('cfg-equipo-recargar')?.addEventListener('click',()=>cargar());});
})();
