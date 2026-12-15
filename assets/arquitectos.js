'use strict';
// SEC-011 · Portal del Arquitecto (modo consulta).
// Solo usa la clave publicable y las RPC erp_portal_*; el servidor verifica en cada llamada la sesión con doble
// factor, la membresía «Proyectos y obra», el plan y la asignación al proyecto. Nada se guarda en el navegador
// salvo la sesión de Supabase en sessionStorage (se borra al cerrar la pestaña).
(()=>{
const $=id=>document.getElementById(id),cfg=window.DOMUS_TERRA_PRODUCTION;
const PORTAL=location.origin+location.pathname;
const INACTIVIDAD_MS=30*60*1000;
const hash=new URLSearchParams(location.hash.slice(1)),tipoEnlace=hash.get('type'),access=hash.get('access_token'),refresh=hash.get('refresh_token');
if(location.hash)history.replaceState(null,'',location.pathname+location.search);
if(cfg?.enabled!==true||cfg.url!=='https://fzbevtsxdqzskqfqanyi.supabase.co'||!cfg.publishableKey?.startsWith('sb_publishable_')||!window.supabase){$('acceso-mensaje').textContent='Configuración de producción no disponible.';return;}
const sb=window.supabase.createClient(cfg.url,cfg.publishableKey,{auth:{persistSession:true,storage:window.sessionStorage,storageKey:'dt-portal-arquitectos',autoRefreshToken:true,detectSessionInUrl:false}});

let ocupado=false,factor=null,proyectos=[],actual=null,datos=null,vista='resumen',generacion=0,ultimaActividad=Date.now();

// ── Utilidades ────────────────────────────────────────────────────────────────────────────────────────
function el(tag,props={},...hijos){
 const n=document.createElement(tag);
 for(const [k,v] of Object.entries(props)){
  if(k==='class')n.className=v;else if(k==='text')n.textContent=v;else if(k==='style')n.style.cssText=v;
  else if(v===true)n.setAttribute(k,'');else if(v!==false&&v!=null)n.setAttribute(k,String(v));
 }
 for(const h of hijos)if(h!=null&&h!==false)n.append(h);
 return n;
}
async function ok(p){const r=await p;if(r.error)throw r.error;return r.data;}
const num=v=>{const n=typeof v==='number'?v:parseFloat(v);return Number.isFinite(n)?n:0;};
const q=v=>'Q '+num(v).toLocaleString('es-GT',{minimumFractionDigits:2,maximumFractionDigits:2});
const pct=v=>v==null?'—':Math.round(num(v))+' %';
function fecha(v){if(!v)return '—';const d=new Date(String(v).length===10?v+'T12:00:00':v);return Number.isNaN(d.getTime())?String(v):d.toLocaleDateString('es-GT',{day:'2-digit',month:'short',year:'numeric'});}
const ESTADOS_OC={aprobada:'Aprobada',recibida_parcial:'Recibida parcial',recibida:'Recibida',anulada:'Anulada'};
const ESTADOS_GASTO={pagado:'Pagado',pendiente:'Por pagar'};

// ── Acceso ────────────────────────────────────────────────────────────────────────────────────────────
function formulario(nombre){for(const id of ['f-login','f-clave','f-mfa','f-recuperar'])$(id).hidden=id!==nombre;}
function acceso(titulo,mensaje,form){$('app').hidden=true;$('acceso').hidden=false;$('acceso-titulo').textContent=titulo;$('acceso-mensaje').textContent=mensaje;formulario(form);}
function limpiar(){for(const id of ['clave1','clave2','login-clave','codigo'])$(id).value='';$('secreto').textContent='';$('qr').removeAttribute('src');$('enrolar').hidden=true;}
async function paso(fn){
 if(ocupado)return;ocupado=true;document.querySelectorAll('#acceso button').forEach(b=>b.disabled=true);$('acceso-error').textContent='';
 try{await fn();}catch(e){$('acceso-error').textContent=e?.mensaje||'No se pudo completar el paso. Verifique los datos e intente de nuevo.';}
 finally{ocupado=false;document.querySelectorAll('#acceso button').forEach(b=>b.disabled=false);}
}
async function segundoFactor(){
 const nivel=await ok(sb.auth.mfa.getAuthenticatorAssuranceLevel());
 if(nivel.currentLevel==='aal2'){await entrar();return;}
 const lista=await ok(sb.auth.mfa.listFactors());factor=lista.totp.find(f=>f.status==='verified')?.id||null;
 if(!factor){
  const a=await ok(sb.auth.mfa.enroll({factorType:'totp',friendlyName:'Domus Terra Portal'}));
  factor=a.id;$('secreto').textContent=a.totp.secret;if(a.totp.qr_code?.startsWith('data:image/svg+xml'))$('qr').src=a.totp.qr_code;$('enrolar').hidden=false;
  acceso('Proteja su cuenta','Configure el doble factor. Lo pediremos cada vez que ingrese.','f-mfa');return;
 }
 acceso('Doble factor','Escriba el código de 6 dígitos de su aplicación de autenticación.','f-mfa');
}
async function salir(mensaje){
 generacion++;proyectos=[];actual=null;datos=null;limpiarVistas();
 try{await sb.auth.signOut({scope:'local'});}catch(_){}
 limpiar();acceso('Ingresar',mensaje||'Ingrese con su correo, su contraseña y su código de doble factor.','f-login');
}

$('f-login').addEventListener('submit',e=>{e.preventDefault();paso(async()=>{
 await ok(sb.auth.signInWithPassword({email:$('login-email').value.trim(),password:$('login-clave').value}));limpiar();await segundoFactor();});});
$('f-clave').addEventListener('submit',e=>{e.preventDefault();paso(async()=>{
 const a=$('clave1').value,b=$('clave2').value;
 if(a.length<12||a!==b)throw {mensaje:'Use al menos 12 caracteres y escriba la misma contraseña dos veces.'};
 await ok(sb.auth.updateUser({password:a}));limpiar();await segundoFactor();});});
$('f-mfa').addEventListener('submit',e=>{e.preventDefault();paso(async()=>{
 if(!factor)throw Error();const c=await ok(sb.auth.mfa.challenge({factorId:factor}));
 await ok(sb.auth.mfa.verify({factorId:factor,challengeId:c.id,code:$('codigo').value.trim()}));limpiar();await entrar();});});
$('f-recuperar').addEventListener('submit',e=>{e.preventDefault();paso(async()=>{
 await ok(sb.auth.resetPasswordForEmail($('rec-email').value.trim(),{redirectTo:PORTAL}));
 acceso('Revise su correo','Si el correo está registrado, recibirá un enlace para elegir una contraseña nueva.','f-login');});});
$('olvide').addEventListener('click',()=>{$('rec-email').value=$('login-email').value;acceso('Recuperar contraseña','Le enviaremos un enlace a su correo.','f-recuperar');});
$('volver').addEventListener('click',()=>acceso('Ingresar','Ingrese con su correo, su contraseña y su código de doble factor.','f-login'));
$('salir').addEventListener('click',()=>salir());

// ── Portal ────────────────────────────────────────────────────────────────────────────────────────────
async function entrar(){
 const g=++generacion;
 const u=await ok(sb.auth.getUser());$('usuario').textContent=u.user?.email||'';
 await ok(sb.rpc('erp_portal_aceptar_invitaciones'));
 const lista=await ok(sb.rpc('erp_portal_mis_proyectos'));
 if(g!==generacion)return;
 proyectos=Array.isArray(lista)?lista.filter(p=>p&&typeof p.empresa_id==='string'&&typeof p.proyecto_id==='string'):[];
 if(!proyectos.length){await salir('Su cuenta está activa, pero aún no tiene proyectos asignados. Pida al administrador que le asigne un proyecto.');return;}
 const sel=$('proyecto');
 sel.replaceChildren(...proyectos.map((p,i)=>el('option',{value:String(i),text:(p.codigo?p.codigo+' · ':'')+p.nombre+(new Set(proyectos.map(x=>x.empresa_id)).size>1?' ('+p.empresa+')':'')})));
 let guardado=null;try{guardado=JSON.parse(sessionStorage.getItem('dt-portal-proyecto')||'null');}catch(_){}
 const idx=Math.max(0,proyectos.findIndex(p=>p.empresa_id===guardado?.e&&p.proyecto_id===guardado?.p));sel.value=String(idx);
 $('acceso').hidden=true;$('app').hidden=false;
 await abrir(proyectos[idx]);
}
function limpiarVistas(){for(const v of ['resumen','presupuesto','cronograma','compras','bitacora'])$('vista-'+v).replaceChildren();}
async function abrir(p){
 const g=++generacion;actual=p;datos=null;limpiarVistas();
 try{sessionStorage.setItem('dt-portal-proyecto',JSON.stringify({e:p.empresa_id,p:p.proyecto_id}));}catch(_){}
 $('estado').textContent='Cargando '+p.nombre+'…';
 try{
  const d=await ok(sb.rpc('erp_portal_proyecto',{p_empresa:p.empresa_id,p_proyecto:p.proyecto_id}));
  if(g!==generacion)return;
  if(!d||!d.proyecto||d.proyecto.id!==p.proyecto_id||d.proyecto.empresa_id!==p.empresa_id)throw Error();
  datos=d;$('estado').textContent='';pintar();
 }catch(e){
  if(g!==generacion)return;
  if(e?.code==='42501'){await salir('Su acceso a este proyecto cambió o la sesión venció. Ingrese de nuevo.');return;}
  $('estado').textContent='No se pudo cargar el proyecto. Intente con «Actualizar».';
 }
}
$('proyecto').addEventListener('change',e=>{const p=proyectos[Number(e.target.value)];if(p)abrir(p);});
$('actualizar').addEventListener('click',()=>{if(actual)abrir(actual);});
for(const b of document.querySelectorAll('[data-vista]'))b.addEventListener('click',()=>mostrar(b.dataset.vista));
function mostrar(v){
 vista=v;for(const b of document.querySelectorAll('[data-vista]'))b.classList.toggle('activo',b.dataset.vista===v);
 for(const s of ['resumen','presupuesto','cronograma','compras','bitacora'])$('vista-'+s).hidden=s!==v;
 window.scrollTo({top:0});
}

// ── Vistas ────────────────────────────────────────────────────────────────────────────────────────────
function pintar(){pintarResumen();pintarPresupuesto();pintarCronograma();pintarCompras();pintarBitacora();mostrar(vista);}
function titulo(texto,sub){return el('div',{class:'titulo'},el('h1',{text:texto}),sub?el('p',{text:sub}):null);}
function kpi(etiqueta,valor,nota,clase){return el('div',{class:'kpi'+(clase?' '+clase:'')},el('span',{text:etiqueta}),el('strong',{text:valor}),nota?el('small',{text:nota}):null);}
function barra(etiqueta,valor,clase){const v=Math.max(0,Math.min(100,num(valor)));
 return el('div',{class:'barra-avance'},el('div',{class:'barra-txt'},el('span',{text:etiqueta}),el('strong',{text:pct(valor)})),
  el('div',{class:'barra-pista',role:'progressbar','aria-valuemin':'0','aria-valuemax':'100','aria-valuenow':String(Math.round(v)),'aria-label':etiqueta},el('div',{class:'barra-relleno '+(clase||''),style:'width:'+v+'%'})));}
function vacio(t){return el('p',{class:'vacio',text:t});}
function tabla(cols,filas,clase){
 return el('div',{class:'tabla-envoltura'},el('table',{class:clase||''},el('thead',{},el('tr',{},...cols.map(c=>el('th',{class:c.num?'num':'',text:c.t})))),
  el('tbody',{},...filas.map(f=>el('tr',{},...f.map((v,i)=>el('td',{class:cols[i].num?'num':'','data-col':cols[i].t,text:v})))))));
}

function pintarResumen(){
 const p=datos.proyecto,c=datos.cifras||{};
 const cab=titulo(p.nombre,[p.codigo,p.cliente,p.ubicacion].filter(Boolean).join(' · '));
 const kpis=el('div',{class:'kpis'},
  kpi('Presupuesto vigente',q(c.presupuesto)),
  kpi('Comprometido',q(c.comprometido),'Órdenes de compra por facturar'),
  kpi('Ejecutado',q(c.ejecutado),'Pagado '+q(c.pagado)+' · por pagar '+q(c.por_pagar)),
  kpi('Saldo disponible',q(c.saldo),null,num(c.saldo)<0?'alerta':''));
 const fis=num(c.avance_fisico),fin=c.avance_financiero==null?null:num(c.avance_financiero);
 const avance=el('div',{class:'panel'},el('h2',{text:'Avance'}),barra('Avance físico',fis,'fisico'),barra('Avance financiero',fin??0,'financiero'));
 if(fin!=null&&fin-fis>10)avance.append(el('p',{class:'aviso',text:'Revisar: el avance financiero supera al físico por '+Math.round(fin-fis)+' puntos. No implica pérdida; conviene revisarlo con el administrador.'}));
 if(num(c.saldo)<0)avance.append(el('p',{class:'aviso',text:'El comprometido más lo ejecutado supera el presupuesto por '+q(-num(c.saldo))+'.'}));
 const fechas=el('div',{class:'panel'},el('h2',{text:'Datos del proyecto'}),el('dl',{class:'datos'},
  el('dt',{text:'Estado'}),el('dd',{text:p.estado||'—'}),
  el('dt',{text:'Inicio'}),el('dd',{text:fecha(p.fecha_inicio)}),
  el('dt',{text:'Fin estimado'}),el('dd',{text:fecha(p.fecha_fin_estimada)}),
  el('dt',{text:'Responsable'}),el('dd',{text:p.responsable||'—'})));
 const ultimas=(datos.bitacora||[]).slice(0,3);
 const bit=el('div',{class:'panel'},el('h2',{text:'Última bitácora'}),...(ultimas.length?ultimas.map(b=>el('div',{class:'nota'},el('strong',{text:fecha(b.fecha)}),el('p',{text:b.descripcion||'—'}))):[vacio('Sin registros de bitácora.')]));
 $('vista-resumen').replaceChildren(cab,kpis,el('div',{class:'rejilla'},avance,fechas),bit);
}
function pintarPresupuesto(){
 const caps=datos.capitulos||[];
 const nodos=caps.map(cap=>{
  const rs=cap.renglones||[],total=rs.reduce((s,r)=>s+num(r.total),0);
  return el('details',{class:'capitulo',open:caps.length<=3},el('summary',{},el('span',{text:cap.nombre||'Capítulo'}),el('strong',{text:q(total)})),
   rs.length?tabla([{t:'Renglón'},{t:'Unidad'},{t:'Cantidad',num:true},{t:'Total',num:true}],rs.map(r=>[r.descripcion||r.codigo||'—',r.unidad||'—',r.cantidad==null?'—':String(r.cantidad),q(r.total)])):vacio('Sin renglones.'));
 });
 $('vista-presupuesto').replaceChildren(titulo('Presupuesto por renglón','Total: '+q(datos.cifras?.presupuesto)),...(nodos.length?nodos:[vacio('El proyecto aún no tiene presupuesto por capítulos.')]));
}
function pintarCronograma(){
 const acts=datos.actividades||[];
 const filas=acts.map(a=>el('div',{class:'actividad'},el('div',{class:'actividad-cab'},el('strong',{text:a.nombre||'Actividad'}),el('span',{text:fecha(a.inicio)+' → '+fecha(a.fin)})),barra('Avance',num(a.avance),'fisico')));
 $('vista-cronograma').replaceChildren(titulo('Cronograma','Avance físico ponderado: '+pct(datos.cifras?.avance_fisico)),...(filas.length?filas:[vacio('El proyecto aún no tiene actividades en el cronograma.')]));
}
function pintarCompras(){
 const ocs=datos.ordenes_compra||[],gs=datos.gastos||[];
 $('vista-compras').replaceChildren(titulo('Compras y facturas','Comprometido '+q(datos.cifras?.comprometido)+' · Ejecutado '+q(datos.cifras?.ejecutado)),
  el('div',{class:'panel'},el('h2',{text:'Órdenes de compra'}),ocs.length?tabla([{t:'Número'},{t:'Fecha'},{t:'Proveedor'},{t:'Estado'},{t:'Total',num:true}],ocs.map(o=>[o.numero||'—',fecha(o.fecha),o.proveedor||'—',ESTADOS_OC[o.estado]||o.estado||'—',q(o.total)])):vacio('Sin órdenes de compra.')),
  el('div',{class:'panel'},el('h2',{text:'Facturas y gastos registrados'}),gs.length?tabla([{t:'Fecha'},{t:'Documento'},{t:'Concepto'},{t:'Proveedor'},{t:'Estado'},{t:'Total',num:true}],gs.map(g=>[fecha(g.fecha),g.documento||'—',g.concepto||'—',g.proveedor||'—',ESTADOS_GASTO[g.estado]||g.estado||'—',q(g.total)])):vacio('Sin facturas registradas.')));
}
function pintarBitacora(){
 const bs=datos.bitacora||[];
 const notas=bs.map(b=>el('article',{class:'nota'},el('div',{class:'nota-cab'},el('strong',{text:fecha(b.fecha)}),el('span',{text:[b.tipo,b.clima].filter(Boolean).join(' · ')})),
  el('p',{text:b.descripcion||'—'}),b.incidencias?el('p',{class:'incidencia',text:'Incidencias: '+b.incidencias}):null,
  el('small',{text:[b.residente?'Residente: '+b.residente:'',b.personal?'Personal: '+b.personal:'',b.avance!=null?'Avance: '+pct(b.avance):''].filter(Boolean).join(' · ')})));
 $('vista-bitacora').replaceChildren(titulo('Bitácora de obra','Últimos '+bs.length+' registros'),...(notas.length?notas:[vacio('Sin registros de bitácora.')]));
}

// ── Inactividad ───────────────────────────────────────────────────────────────────────────────────────
for(const ev of ['pointerdown','keydown','scroll','touchstart'])addEventListener(ev,()=>{ultimaActividad=Date.now();},{passive:true});
setInterval(()=>{if(!$('app').hidden&&Date.now()-ultimaActividad>INACTIVIDAD_MS)salir('La sesión se cerró por inactividad.');},60000);

// ── Inicio ────────────────────────────────────────────────────────────────────────────────────────────
(async()=>{
 if((tipoEnlace==='invite'||tipoEnlace==='recovery')&&access&&refresh){
  try{await ok(sb.auth.setSession({access_token:access,refresh_token:refresh}));const u=await ok(sb.auth.getUser());if(!u.user?.id)throw Error();
   acceso(tipoEnlace==='invite'?'Bienvenido':'Nueva contraseña',tipoEnlace==='invite'?'Su correo está verificado. Elija una contraseña exclusiva para Domus Terra (mínimo 12 caracteres).':'Elija una contraseña nueva (mínimo 12 caracteres).','f-clave');}
  catch(_){await salir('El enlace no es válido o ya venció. Ingrese con su contraseña o pida una invitación nueva.');}
  return;
 }
 try{const s=await ok(sb.auth.getSession());if(s.session){await paso(segundoFactor);return;}}catch(_){}
 acceso('Ingresar','Ingrese con su correo, su contraseña y su código de doble factor.','f-login');
})();
})();
