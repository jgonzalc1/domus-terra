'use strict';
// SEC-011 · Portal del Arquitecto (modo consulta).
// Solo usa la clave publicable y las RPC erp_portal_*; el servidor verifica en cada llamada la sesión con doble
// factor, la membresía «Proyectos y obra», el plan y la asignación al proyecto. Nada se guarda en el navegador
// salvo la sesión de Supabase en sessionStorage (se borra al cerrar la pestaña).
(()=>{
const $=id=>document.getElementById(id),cfg=window.DOMUS_TERRA_PRODUCTION;
const PORTAL=location.origin+location.pathname;
const INACTIVIDAD_MS=30*60*1000;
const hash=new URLSearchParams(location.hash.slice(1)),tipoEnlace=hash.get('type'),access=hash.get('access_token'),refresh=hash.get('refresh_token'),errorEnlace=hash.get('error_code')||hash.get('error');
if(location.hash)history.replaceState(null,'',location.pathname+location.search);
if(cfg?.enabled!==true||cfg.url!=='https://fzbevtsxdqzskqfqanyi.supabase.co'||!cfg.publishableKey?.startsWith('sb_publishable_')||!window.supabase){$('acceso-mensaje').textContent='Configuración de producción no disponible.';return;}
const sb=window.supabase.createClient(cfg.url,cfg.publishableKey,{auth:{persistSession:true,storage:window.sessionStorage,storageKey:'dt-portal-arquitectos',autoRefreshToken:true,detectSessionInUrl:false}});

let ocupado=false,factor=null,proyectos=[],actual=null,datos=null,reportes=null,vista='resumen',generacion=0,ultimaActividad=Date.now(),enviando=false,fotosElegidas=[];
const VISTAS=['resumen','reportar','presupuesto','cronograma','compras','bitacora'];
const urlsFotos=new Map();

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
function formulario(nombre){for(const id of ['f-login','f-clave','f-mfa','f-recuperar'])$(id).hidden=id!==nombre;$('captcha').hidden=!['f-login','f-recuperar'].includes(nombre);if(!$('captcha').hidden)cargarCaptcha();}
// Verificación de Cloudflare Turnstile: Supabase Auth la exige para ingresar con contraseña y para recuperar la contraseña.
const TURNSTILE='0x4AAAAAAGpNAS7MHTXp14_c';let captchaToken='',captchaWidget=null,captchaCargando=false;
function cargarCaptcha(){
 if(captchaWidget!==null||captchaCargando)return;captchaCargando=true;
 const s=document.createElement('script');s.src='https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit';s.async=true;
 s.onload=()=>{try{captchaWidget=window.turnstile.render($('captcha'),{sitekey:TURNSTILE,size:'flexible',language:'es',callback:t=>{captchaToken=t;},'expired-callback':()=>{captchaToken='';},'error-callback':()=>{captchaToken='';}});}catch(_){$('acceso-error').textContent='No se pudo cargar la verificación de seguridad. Recargue la página.';}};
 s.onerror=()=>{captchaCargando=false;$('acceso-error').textContent='No se pudo cargar la verificación de seguridad. Revise su conexión y recargue la página.';};
 document.head.append(s);
}
function tomarCaptcha(){const t=captchaToken;if(!t)throw {mensaje:'Espere a que termine la verificación de seguridad (el recuadro de Cloudflare) e intente de nuevo.'};captchaToken='';if(captchaWidget!==null)window.turnstile?.reset(captchaWidget);return t;}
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
  // Un intento anterior sin terminar deja un factor «unverified» con el mismo nombre y bloquea el nuevo registro.
  for(const f of (lista.all||[]))if(f.factor_type==='totp'&&f.status==='unverified')await sb.auth.mfa.unenroll({factorId:f.id}).catch(()=>null);
  const a=await ok(sb.auth.mfa.enroll({factorType:'totp',friendlyName:'Domus Terra Portal'}));
  factor=a.id;$('secreto').textContent=a.totp.secret;if(a.totp.qr_code?.startsWith('data:image/svg+xml'))$('qr').src=a.totp.qr_code;
  // En el teléfono no se puede escanear la propia pantalla: enlace que abre la app de autenticación y botón para copiar la clave.
  const uri=typeof a.totp.uri==='string'&&a.totp.uri.startsWith('otpauth://totp/')?a.totp.uri:'';
  $('abrir-app').hidden=!uri;if(uri)$('abrir-app').href=uri;
  $('enrolar').hidden=false;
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
 const captchaTok=tomarCaptcha();await ok(sb.auth.signInWithPassword({email:$('login-email').value.trim(),password:$('login-clave').value,options:{captchaToken:captchaTok}}));limpiar();await segundoFactor();});});
$('f-clave').addEventListener('submit',e=>{e.preventDefault();paso(async()=>{
 const a=$('clave1').value,b=$('clave2').value;
 if(a.length<12||a!==b)throw {mensaje:'Use al menos 12 caracteres y escriba la misma contraseña dos veces.'};
 await ok(sb.auth.updateUser({password:a}));limpiar();await segundoFactor();});});
$('f-mfa').addEventListener('submit',e=>{e.preventDefault();paso(async()=>{
 if(!factor)throw Error();const c=await ok(sb.auth.mfa.challenge({factorId:factor}));
 await ok(sb.auth.mfa.verify({factorId:factor,challengeId:c.id,code:$('codigo').value.trim()}));limpiar();await entrar();});});
$('f-recuperar').addEventListener('submit',e=>{e.preventDefault();paso(async()=>{
 const captchaTok=tomarCaptcha();await ok(sb.auth.resetPasswordForEmail($('rec-email').value.trim(),{redirectTo:PORTAL,captchaToken:captchaTok}));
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
function limpiarVistas(){for(const v of VISTAS)$('vista-'+v).replaceChildren();for(const f of fotosElegidas)URL.revokeObjectURL(f.vista);fotosElegidas=[];urlsFotos.clear();}
async function abrir(p){
 const g=++generacion;actual=p;datos=null;reportes=null;limpiarVistas();
 try{sessionStorage.setItem('dt-portal-proyecto',JSON.stringify({e:p.empresa_id,p:p.proyecto_id}));}catch(_){}
 $('estado').textContent='Cargando '+p.nombre+'…';
 try{
  const [d,r]=await Promise.all([ok(sb.rpc('erp_portal_proyecto',{p_empresa:p.empresa_id,p_proyecto:p.proyecto_id})),ok(sb.rpc('erp_portal_reportes',{p_empresa:p.empresa_id,p_proyecto:p.proyecto_id}))]);
  if(g!==generacion)return;
  if(!d||!d.proyecto||d.proyecto.id!==p.proyecto_id||d.proyecto.empresa_id!==p.empresa_id)throw Error();
  datos=d;reportes=r&&Array.isArray(r.avances)&&Array.isArray(r.bitacora)?r:{avances:[],bitacora:[]};$('estado').textContent='';pintar();cargarFotos(g);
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
 for(const s of VISTAS)$('vista-'+s).hidden=s!==v;
 window.scrollTo({top:0});
}

// ── Vistas ────────────────────────────────────────────────────────────────────────────────────────────
function pintar(){pintarResumen();pintarReportar();pintarPresupuesto();pintarCronograma();pintarCompras();pintarBitacora();mostrar(vista);}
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
 const pend=new Map();for(const r of (reportes?.avances||[]))if(r.estado==='reportado'&&!pend.has(r.actividad_id))pend.set(r.actividad_id,r);
 const filas=acts.map(a=>{const r=pend.get(a.id);return el('div',{class:'actividad'},el('div',{class:'actividad-cab'},el('strong',{text:a.nombre||'Actividad'}),el('span',{text:fecha(a.inicio)+' → '+fecha(a.fin)})),barra('Avance en el ERP',num(a.avance),'fisico'),
  r?el('p',{class:'pendiente',text:'Reportado '+pct(r.avance)+' el '+fecha(r.creado_en)+' · se aplicará al abrir el ERP'}):null);});
 $('vista-cronograma').replaceChildren(titulo('Cronograma','Avance físico ponderado: '+pct(datos.cifras?.avance_fisico)),...(filas.length?filas:[vacio('El proyecto aún no tiene actividades en el cronograma.')]));
}
function pintarCompras(){
 const ocs=datos.ordenes_compra||[],gs=datos.gastos||[];
 $('vista-compras').replaceChildren(titulo('Compras y facturas','Comprometido '+q(datos.cifras?.comprometido)+' · Ejecutado '+q(datos.cifras?.ejecutado)),
  el('div',{class:'panel'},el('h2',{text:'Órdenes de compra'}),ocs.length?tabla([{t:'Número'},{t:'Fecha'},{t:'Proveedor'},{t:'Estado'},{t:'Total',num:true}],ocs.map(o=>[o.numero||'—',fecha(o.fecha),o.proveedor||'—',ESTADOS_OC[o.estado]||o.estado||'—',q(o.total)])):vacio('Sin órdenes de compra.')),
  el('div',{class:'panel'},el('h2',{text:'Facturas y gastos registrados'}),gs.length?tabla([{t:'Fecha'},{t:'Documento'},{t:'Concepto'},{t:'Proveedor'},{t:'Estado'},{t:'Total',num:true}],gs.map(g=>[fecha(g.fecha),g.documento||'—',g.concepto||'—',g.proveedor||'—',ESTADOS_GASTO[g.estado]||g.estado||'—',q(g.total)])):vacio('Sin facturas registradas.')));
}
function pintarBitacora(){
 const bs=(datos.bitacora||[]).filter(b=>!String(b.id||'').startsWith('bit_portal_')); // las del portal se muestran arriba, con fotos
 const notas=bs.map(b=>el('article',{class:'nota'},el('div',{class:'nota-cab'},el('strong',{text:fecha(b.fecha)}),el('span',{text:[b.tipo,b.clima].filter(Boolean).join(' · ')})),
  el('p',{text:b.descripcion||'—'}),b.incidencias?el('p',{class:'incidencia',text:'Incidencias: '+b.incidencias}):null,
  el('small',{text:[b.residente?'Residente: '+b.residente:'',b.personal?'Personal: '+b.personal:'',b.avance!=null?'Avance: '+pct(b.avance):''].filter(Boolean).join(' · ')})));
 const propios=(reportes?.bitacora||[]).filter(b=>b.estado!=='descartado').map(notaPortal);
 $('vista-bitacora').replaceChildren(titulo('Bitácora de obra','Registros del ERP y reportes enviados desde la obra'),
  ...(propios.length?[el('h2',{class:'subtitulo',text:'Enviados desde el portal'}),...propios]:[]),
  el('h2',{class:'subtitulo',text:'Bitácora oficial (ERP)'}),...(notas.length?notas:[vacio('Sin registros de bitácora.')]));
}

// ── Reportes desde la obra ───────────────────────────────────────────────────────────────────────────
const ESTADO_REP={reportado:'En camino al ERP',aplicado:'Aplicado en el proyecto',descartado:'Descartado',anulado:'Anulado por el administrador',nuevo:'En camino al ERP',incorporado:'En la bitácora del proyecto'};
function insignia(e){return el('span',{class:'insignia '+e,text:ESTADO_REP[e]||e});}
function hoy(){const d=new Date();return d.getFullYear()+'-'+String(d.getMonth()+1).padStart(2,'0')+'-'+String(d.getDate()).padStart(2,'0');}
function notaPortal(b){
 const galeria=el('div',{class:'galeria'},...(b.fotos||[]).map(r=>el('a',{class:'foto','data-ruta':r,target:'_blank',rel:'noopener noreferrer'},el('span',{text:'Foto'}))));
 return el('article',{class:'nota portal'},el('div',{class:'nota-cab'},el('strong',{text:fecha(b.fecha)}),insignia(b.estado)),
  el('p',{text:b.descripcion}),b.incidencias?el('p',{class:'incidencia',text:'Incidencias: '+b.incidencias}):null,
  (b.fotos||[]).length?galeria:null,
  el('small',{text:[b.clima,b.personal!=null?'Personal: '+b.personal:'',b.autor||''].filter(Boolean).join(' · ')}));
}
async function cargarFotos(g){
 const rutas=[...new Set((reportes?.bitacora||[]).flatMap(b=>b.fotos||[]))].filter(r=>!urlsFotos.has(r)).slice(0,50);
 if(rutas.length){
  try{const r=await sb.functions.invoke('erp-portal-fotos',{body:{accion:'ver',rutas}});if(g!==generacion)return;
   for(const [k,v] of Object.entries(r.data?.urls||{}))if(typeof v==='string'&&v.startsWith(cfg.url+'/storage/'))urlsFotos.set(k,v);}catch(_){}
 }
 for(const a of document.querySelectorAll('a.foto[data-ruta]')){const u=urlsFotos.get(a.dataset.ruta);if(!u||a.querySelector('img'))continue;
  a.href=u;a.replaceChildren(el('img',{src:u,alt:'Foto de obra',loading:'lazy'}));}
}
function pintarReportar(){
 const acts=datos.actividades||[];
 // Avance por actividad
 const selAct=el('select',{id:'rep-actividad',required:true},el('option',{value:'',text:'Elija una actividad…'}),...acts.map(a=>el('option',{value:a.id,text:(a.nombre||'Actividad')+' · aprobado '+pct(a.avance)})));
 const rango=el('input',{id:'rep-avance',type:'range',min:'0',max:'100',step:'5',value:'0'}),valor=el('output',{id:'rep-avance-valor',text:'0 %'});
 rango.addEventListener('input',()=>{valor.textContent=rango.value+' %';});
 selAct.addEventListener('change',()=>{const a=acts.find(x=>x.id===selAct.value);if(a){rango.value=String(Math.round(num(a.avance)));valor.textContent=rango.value+' %';}});
 const fAvance=el('form',{class:'panel formulario'},el('h2',{text:'Reportar avance'}),
  el('label',{},'Actividad',selAct),el('label',{},el('span',{class:'fila-valor'},'Avance real',valor),rango),
  el('label',{},'Nota (opcional)',el('textarea',{id:'rep-nota',rows:'2',maxlength:'1000',placeholder:'Ej.: zapatas fundidas, falta curado'})),
  el('button',{class:'primario',type:'submit',text:'Enviar avance'}));
 fAvance.addEventListener('submit',enviarAvance);
 if(!acts.length){fAvance.replaceChildren(el('h2',{text:'Reportar avance'}),vacio('El proyecto aún no tiene actividades en el cronograma.'));}
 // Bitácora con fotos
 const archivo=el('input',{id:'rep-fotos',type:'file',accept:'image/*',multiple:true,class:'oculto'});
 archivo.addEventListener('change',()=>agregarFotos(archivo));
 const fBit=el('form',{class:'panel formulario'},el('h2',{text:'Bitácora del día'}),
  el('div',{class:'dos'},el('label',{},'Fecha',el('input',{id:'rep-fecha',type:'date',value:hoy(),max:hoy(),required:true})),
   el('label',{},'Clima',el('select',{id:'rep-clima'},...['','Soleado','Nublado','Lluvia ligera','Lluvia fuerte','Viento'].map(c=>el('option',{value:c,text:c||'—'}))))),
  el('label',{},'Personal en obra',el('input',{id:'rep-personal',type:'number',min:'0',max:'2000',inputmode:'numeric'})),
  el('label',{},'¿Qué se hizo hoy? *',el('textarea',{id:'rep-descripcion',rows:'4',maxlength:'4000',required:true})),
  el('label',{},'Incidencias (opcional)',el('textarea',{id:'rep-incidencias',rows:'2',maxlength:'2000'})),
  el('div',{class:'fotos-cab'},el('span',{text:'Fotos (máximo 10)'}),el('label',{class:'boton-foto',for:'rep-fotos',text:'📷 Agregar fotos'}),archivo),
  el('div',{id:'rep-fotos-vista',class:'galeria'}),
  el('p',{id:'rep-progreso',class:'estado'}),
  el('button',{class:'primario',type:'submit',text:'Enviar bitácora'}));
 fBit.addEventListener('submit',enviarBitacora);
 // Mis reportes
 const avs=(reportes?.avances||[]).slice(0,10);
 const lista=el('div',{class:'panel'},el('h2',{text:'Avances reportados'}),...(avs.length?avs.map(r=>el('div',{class:'nota'},el('div',{class:'nota-cab'},el('strong',{text:(r.actividad||'Actividad')+' · '+pct(r.avance)}),insignia(r.estado)),
  el('small',{text:fecha(r.creado_en)+(r.autor?' · '+r.autor:'')+(r.nota?' · '+r.nota:'')}))):[vacio('Aún no hay avances reportados.')]));
 $('vista-reportar').replaceChildren(titulo('Reportar desde obra','Lo que envíe se incorpora al proyecto en cuanto el ERP esté abierto. El administrador puede anularlo si no corresponde.'),el('div',{class:'rejilla'},fAvance,fBit),lista);
 pintarFotosElegidas();
}
async function enviarAvance(e){
 e.preventDefault();if(enviando||!actual)return;
 const act=$('rep-actividad').value,av=Number($('rep-avance').value),nota=$('rep-nota').value.trim();
 if(!act){$('estado').textContent='Elija una actividad.';return;}
 enviando=true;e.submitter&&(e.submitter.disabled=true);
 try{await ok(sb.rpc('erp_portal_reportar_avance',{p_empresa:actual.empresa_id,p_proyecto:actual.proyecto_id,p_actividad:act,p_avance:av,p_nota:nota||null}));
  $('estado').textContent='Avance enviado. Se aplicará al proyecto en cuanto el ERP esté abierto.';await abrir(actual);mostrar('reportar');}
 catch(err){$('estado').textContent=err?.message&&err.code!=='42501'?err.message:'No se pudo enviar el avance.';if(err?.code==='42501')await salir('Su acceso a este proyecto cambió. Ingrese de nuevo.');}
 finally{enviando=false;if(e.submitter)e.submitter.disabled=false;}
}
function pintarFotosElegidas(){
 const cont=$('rep-fotos-vista');if(!cont)return;
 cont.replaceChildren(...fotosElegidas.map((f,i)=>{const quitar=el('button',{type:'button',class:'quitar','aria-label':'Quitar foto',text:'×'});
  quitar.addEventListener('click',()=>{URL.revokeObjectURL(f.vista);fotosElegidas.splice(i,1);pintarFotosElegidas();});
  return el('div',{class:'foto'},el('img',{src:f.vista,alt:'Foto seleccionada'}),quitar);}));
}
// Reduce la foto a 1600 px y JPEG 0,8 en el teléfono: ahorra datos y espacio (≈ 300 KB por foto).
async function comprimir(file){
 const img=await createImageBitmap(file).catch(()=>null);if(!img)throw {message:'No se pudo leer una de las imágenes.'};
 const escala=Math.min(1,1600/Math.max(img.width,img.height)),c=document.createElement('canvas');
 c.width=Math.round(img.width*escala);c.height=Math.round(img.height*escala);c.getContext('2d').drawImage(img,0,0,c.width,c.height);img.close?.();
 const blob=await new Promise(r=>c.toBlob(r,'image/jpeg',0.8));if(!blob||blob.size>5*1024*1024)throw {message:'Una imagen es demasiado grande.'};
 return blob;
}
async function agregarFotos(input){
 const nuevos=[...(input.files||[])].filter(f=>f.type.startsWith('image/'));input.value='';
 for(const f of nuevos){if(fotosElegidas.length>=10){$('estado').textContent='Máximo 10 fotos por registro.';break;}
  try{const blob=await comprimir(f);fotosElegidas.push({blob,vista:URL.createObjectURL(blob)});}catch(err){$('estado').textContent=err.message||'No se pudo procesar una foto.';}}
 pintarFotosElegidas();
}
async function enviarBitacora(e){
 e.preventDefault();if(enviando||!actual)return;
 const desc=$('rep-descripcion').value.trim();if(!desc){$('estado').textContent='Describa lo que se hizo hoy.';return;}
 enviando=true;const btn=e.submitter;if(btn)btn.disabled=true;const prog=$('rep-progreso');
 try{
  const rutas=[];
  for(let i=0;i<fotosElegidas.length;i++){
   prog.textContent='Subiendo foto '+(i+1)+' de '+fotosElegidas.length+'…';
   const r=await sb.functions.invoke('erp-portal-fotos',{body:{accion:'subir',empresa_id:actual.empresa_id,proyecto_id:actual.proyecto_id,tipo:'image/jpeg'}});
   if(r.error||typeof r.data?.ruta!=='string'||typeof r.data?.token!=='string'){let m='';try{m=(await r.error?.context?.json())?.error||'';}catch(_){}throw {message:m||'No se pudo preparar la subida de fotos.'};}
   await ok(sb.storage.from('portal-obra').uploadToSignedUrl(r.data.ruta,r.data.token,fotosElegidas[i].blob,{contentType:'image/jpeg'}));
   rutas.push(r.data.ruta);
  }
  prog.textContent='Guardando bitácora…';
  const per=$('rep-personal').value;
  await ok(sb.rpc('erp_portal_registrar_bitacora',{p_empresa:actual.empresa_id,p_proyecto:actual.proyecto_id,p_fecha:$('rep-fecha').value,p_clima:$('rep-clima').value||null,
   p_personal:per===''?null:Math.max(0,Math.min(2000,parseInt(per,10)||0)),p_descripcion:desc,p_incidencias:$('rep-incidencias').value.trim()||null,p_fotos:rutas}));
  for(const f of fotosElegidas)URL.revokeObjectURL(f.vista);fotosElegidas=[];
  $('estado').textContent='Bitácora enviada. Queda pendiente de revisión.';await abrir(actual);mostrar('bitacora');
 }catch(err){prog.textContent='';$('estado').textContent=err?.message&&err.code!=='42501'?err.message:'No se pudo enviar la bitácora.';if(err?.code==='42501')await salir('Su acceso a este proyecto cambió. Ingrese de nuevo.');}
 finally{enviando=false;if(btn)btn.disabled=false;}
}

// ── Inactividad ───────────────────────────────────────────────────────────────────────────────────────
$('copiar-clave')?.addEventListener('click',async()=>{const s=$('secreto').textContent.trim();if(!s)return;
 try{await navigator.clipboard.writeText(s);$('copiar-clave').textContent='✓ Clave copiada';}catch(_){const r=document.createRange();r.selectNodeContents($('secreto'));const sel=getSelection();sel.removeAllRanges();sel.addRange(r);$('copiar-clave').textContent='Clave seleccionada: cópiela';}
 setTimeout(()=>{$('copiar-clave').textContent='Copiar clave';},4000);});
for(const ev of ['pointerdown','keydown','scroll','touchstart'])addEventListener(ev,()=>{ultimaActividad=Date.now();},{passive:true});
setInterval(()=>{if(!$('app').hidden&&Date.now()-ultimaActividad>INACTIVIDAD_MS)salir('La sesión se cerró por inactividad.');},60000);

// ── Inicio ────────────────────────────────────────────────────────────────────────────────────────────
(async()=>{
 // Enlace de invitación o recuperación vencido o ya usado (Supabase devuelve #error_code=otp_expired).
 if(errorEnlace){
  acceso('El enlace venció','El enlace de activación venció o ya se usó. Por seguridad dura poco tiempo. Pida al administrador de Domus Terra que le reenvíe la invitación y ábrala en cuanto la reciba. Si ya creó su contraseña, ingrese abajo.','f-login');
  return;
 }
 if((tipoEnlace==='invite'||tipoEnlace==='recovery')&&access&&refresh){
  try{await ok(sb.auth.setSession({access_token:access,refresh_token:refresh}));const u=await ok(sb.auth.getUser());if(!u.user?.id)throw Error();
   acceso(tipoEnlace==='invite'?'Bienvenido':'Nueva contraseña',tipoEnlace==='invite'?'Su correo está verificado. Elija una contraseña exclusiva para Domus Terra (mínimo 12 caracteres).':'Elija una contraseña nueva (mínimo 12 caracteres).','f-clave');}
  catch(_){await salir('El enlace no es válido o ya venció. Si ya creó su contraseña, ingrese con ella; si no, pida al administrador que le reenvíe la invitación.');}
  return;
 }
 try{const s=await ok(sb.auth.getSession());if(s.session){await paso(segundoFactor);return;}}catch(_){}
 acceso('Ingresar','Ingrese con su correo, su contraseña y su código de doble factor.','f-login');
})();
})();
