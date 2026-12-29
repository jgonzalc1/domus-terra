'use strict';
(()=>{
const $=id=>document.getElementById(id),cfg=window.DOMUS_TERRA_PRODUCTION;
const hash=new URLSearchParams(location.hash.slice(1)),type=hash.get('type'),access=hash.get('access_token'),refresh=hash.get('refresh_token');
if(location.hash)history.replaceState(null,'',location.pathname+location.search);
if(cfg?.enabled!==true||cfg.url!=='https://fzbevtsxdqzskqfqanyi.supabase.co'||!cfg.publishableKey?.startsWith('sb_publishable_')||!window.supabase){$('message').textContent='Configuración de producción no disponible.';return}
const sb=window.supabase.createClient(cfg.url,cfg.publishableKey,{auth:{persistSession:false,autoRefreshToken:true,detectSessionInUrl:false}});
let busy=false,factor=null,legalState=null,solicitudHint=null;
// Cloudflare Turnstile en el ingreso (Supabase exige el token). Clave pública del sitio.
const turnstileKey='0x4AAAAAAGpNAS7MHTXp14_c';let captchaWidget=null,captchaToken='',captchaLoading=false;
function captchaStatus(t){$('client-captcha-status').textContent=t}
function initCaptcha(){if(captchaLoading)return;captchaLoading=true;captchaStatus('Cargando verificación de seguridad…');const s=document.createElement('script');s.src='https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit';s.async=true;
s.onload=()=>{try{captchaWidget=window.turnstile.render($('client-captcha'),{sitekey:turnstileKey,appearance:'always',size:'flexible',callback:t=>{captchaToken=t;captchaStatus('')},'expired-callback':()=>{captchaToken='';captchaStatus('Verificación vencida. Espera la nueva comprobación.')},'timeout-callback':()=>{captchaToken='';captchaStatus('Tiempo agotado. Recarga la página.')},'error-callback':()=>{captchaToken='';captchaStatus('No se pudo verificar. Recarga la página.');return true}})}catch(_){captchaStatus('No se pudo iniciar la verificación. Recarga la página.')}};
s.onerror=()=>captchaStatus('No se pudo cargar la verificación de Cloudflare.');document.head.appendChild(s)}
function resetCaptcha(){captchaToken='';if(captchaWidget!==null)window.turnstile?.reset(captchaWidget)}
// Referencia de navegación guardada en la invitación de una solicitud comercial; el servidor vuelve a autorizar cada paso.
function hint(u){const v=u?.user?.user_metadata?.domus_solicitud;solicitudHint=typeof v==='string'&&/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(v)?v:null}
// El backend decide la vigencia legal; no hay un segundo interruptor en el navegador.
function form(name){for(const id of ['password-form','login-form','mfa-form','legal-form'])if($(id))$(id).hidden=id!==name;if(name==='login-form')initCaptcha()}
function setBusy(value){busy=value;document.querySelectorAll('button').forEach(b=>b.disabled=value)}
async function check(p){const r=await p;if(r.error)throw r.error;return r.data}
function clear(){for(const id of ['password','confirm','login-password','code'])$(id).value='';$('secret').textContent='';$('qr').removeAttribute('src');$('enrollment').hidden=true;factor=null}
// Prueba gratuita: la marca y los días los decide el servidor; aquí solo se muestran.
const fecha=v=>new Intl.DateTimeFormat('es-GT',{dateStyle:'long',timeZone:'America/Guatemala'}).format(new Date(v));
let trials=[];
async function loadTrials(){const r=await check(sb.rpc('erp_pruebas_por_activar'));if(!Array.isArray(r))throw Error();trials=r;const n=$('trial-notice');n.replaceChildren();n.hidden=!trials.length;if(trials.length)n.append(legalNode('strong','Prueba gratuita de '+trials[0].dias+' días · plan Empresarial'),legalNode('span','Sin costo, sin tarjeta y sin renovación automática. Los días empiezan a contar cuando aceptas las condiciones. Al terminar, el acceso se pausa y tus datos se conservan.'))}
async function activateTrials(){let last=null;for(const t of trials)last=await check(sb.rpc('erp_prueba_activar',{p_id:t.id}));return last}
async function finishActivation(){
 if(trials.length){const p=await activateTrials();if(!p?.empresa_id||!p.fin)throw Error();form(null);clear();legalState=null;trials=[];$('legal-documents')?.replaceChildren();
  const n=$('trial-notice');n.replaceChildren(legalNode('strong',p.nombre),legalNode('span','Inicio: '+fecha(p.inicio)),legalNode('span','Vence: '+fecha(p.fin)+' (al final del día)'),legalNode('span','Días restantes: '+p.dias_restantes));n.hidden=false;
  $('message').textContent='¡Listo! Tu empresa de prueba está activa y eres su Administrador. Ingresa con tu correo, tu contraseña y el código de tu autenticador.';$('enter-erp').hidden=false;await sb.auth.signOut({scope:'local'});return}
 form(null);clear();legalState=null;$('legal-documents')?.replaceChildren();const next=solicitudHint;$('message').textContent=next?'Tu cuenta está verificada y protegida con doble factor. Te llevamos a tu solicitud de contratación para aceptar las condiciones y pagar con tarjeta.':'Tu cuenta está verificada y protegida con doble factor. El administrador de Domus Terra finalizará la habilitación de tu empresa. Este es el entorno de producción.';await sb.auth.signOut({scope:'local'});if(next)location.assign('contratar.html?solicitud='+encodeURIComponent(next))}
function legalNode(tag,txt){const node=document.createElement(tag);if(txt!==undefined)node.textContent=txt;return node}
async function done(){
 clear();
 form(null);$('message').textContent='Consultando los documentos legales vigentes…';
 try{
  await loadTrials();
  const data=await check(sb.rpc('erp_legal_pendientes'));
  if(!data||typeof data.obligatorio!=='boolean'||!Array.isArray(data.altas)||!Array.isArray(data.documentos))throw Error('Respuesta inválida');
  if(!data.obligatorio){await finishActivation();return}
  if(!data.altas.length){
   const own=await check(sb.rpc('erp_identidad_membresias'));
   if(!solicitudHint&&Array.isArray(own)&&own.length){form(null);$('message').textContent='Tu cuenta ya está activa. Ingresa al ERP con tu correo, tu contraseña y el código de tu autenticador.';$('enter-erp').hidden=false;await sb.auth.signOut({scope:'local'});return}
   await finishActivation();return}
  const required=['TC-001','PP-001','PS-001','PR-001','PSC-001'];
  if(data.listo!==true){await sb.auth.signOut({scope:'local'});$('message').textContent='La documentación legal aún no está completamente publicada. Tu cuenta está verificada, pero el alta de la empresa no puede finalizarse todavía. Contacta a Domus Terra.';form('login-form');return}
  if(data.documentos.length!==5||required.some(c=>data.documentos.filter(d=>d.codigo===c).length!==1)||new Set(data.documentos.map(d=>d.id)).size!==5||data.documentos.some(d=>typeof d.id!=='string'||!d.version||!d.titulo||typeof d.contenido!=='string'||!d.contenido.trim()))throw Error('Documentos no vigentes');
  legalState={data,remaining:[...data.altas]};
  renderLegal();
 }catch(e){legalState=null;await sb.auth.signOut({scope:'local'});$('message').textContent='No se pudieron verificar los documentos vigentes. Tu activación legal no se ha completado. Inicia sesión para reintentar.';form('login-form');}
}
function renderLegal(){
 const {data,remaining}=legalState,alta=remaining[0],root=$('legal-documents');root.replaceChildren();$('legal-authority').checked=false;
 root.append(legalNode('h3',alta.nombre),legalNode('p','Solicitud '+remaining.length+' pendiente(s) de revisión.'));
 for(const d of data.documentos){
  const details=legalNode('details'),summary=legalNode('summary',d.titulo+' · '+d.version),body=legalNode('pre',d.contenido);
  body.className='dt-legal-document';details.append(summary,body);
  const label=legalNode('label'),checkbox=legalNode('input');checkbox.type='checkbox';checkbox.required=true;checkbox.dataset.edicion=d.id;
  label.append(checkbox,document.createTextNode(' He leído y acepto '+d.titulo+' ('+d.version+').'));
  root.append(details,label);
 }
 $('message').textContent='Tu identidad está verificada. Revisa y acepta los documentos de esta empresa.';form('legal-form');
}
$('legal-form')?.addEventListener('submit',e=>{e.preventDefault();run(async()=>{
 if(!legalState||!$('legal-authority').checked)throw Error();
 const inputs=[...$('legal-documents').querySelectorAll('input[data-edicion]')];
 if(inputs.length!==5||inputs.some(x=>!x.checked))throw Error();
 const alta=legalState.remaining[0],ids=inputs.map(x=>x.dataset.edicion);
 const result=await check(sb.rpc('erp_legal_aceptar',{p_alta:alta.id,p_ediciones:ids,p_autorizado:true}));
 if(result?.aceptado!==true||result.alta_id!==alta.id)throw Error();
 legalState.remaining.shift();
 if(legalState.remaining.length){renderLegal();return}
 await finishActivation();
})});
async function prepare(){hint(await check(sb.auth.getUser()));const l=await check(sb.auth.mfa.getAuthenticatorAssuranceLevel());if(l.currentLevel==='aal2'){await done();return}
 const factors=await check(sb.auth.mfa.listFactors());factor=factors.totp.find(f=>f.status==='verified')?.id;
 if(!factor){const a=await check(sb.auth.mfa.enroll({factorType:'totp',friendlyName:'Domus Terra Cliente'}));factor=a.id;$('secret').textContent=a.totp.secret;if(a.totp.qr_code?.startsWith('data:image/svg+xml'))$('qr').src=a.totp.qr_code;$('enrollment').hidden=false}
 $('message').textContent='Configura el segundo factor y escribe el código de tu autenticador.';form('mfa-form')}
async function run(fn){if(busy)return;setBusy(true);$('auth-status').textContent='';try{await fn()}catch(_){$('auth-status').textContent='No se pudo completar el paso. Verifica los datos o vuelve a intentar.'}finally{setBusy(false)}}
$('password-form').addEventListener('submit',e=>{e.preventDefault();run(async()=>{const a=$('password').value,b=$('confirm').value;if(a.length<12||a!==b){$('auth-status').textContent='Usa al menos 12 caracteres y confirma la misma contraseña.';return}const u=await check(sb.auth.getUser());if(!u.user?.id)throw Error();await check(sb.auth.updateUser({password:a}));clear();await prepare()})});
$('login-form').addEventListener('submit',e=>{e.preventDefault();run(async()=>{if(!captchaToken){$('auth-status').textContent='Completa la verificación de seguridad.';return}try{await check(sb.auth.signInWithPassword({email:$('email').value.trim(),password:$('login-password').value,options:{captchaToken}}))}finally{resetCaptcha()}clear();await prepare()})});
$('mfa-form').addEventListener('submit',e=>{e.preventDefault();run(async()=>{if(!factor)throw Error();const c=await check(sb.auth.mfa.challenge({factorId:factor}));await check(sb.auth.mfa.verify({factorId:factor,challengeId:c.id,code:$('code').value}));await done()})});
(async()=>{if(type==='invite'&&access&&refresh){setBusy(true);try{await check(sb.auth.setSession({access_token:access,refresh_token:refresh}));const u=await check(sb.auth.getUser());if(!u.user?.id)throw Error();hint(u);$('message').textContent='Correo verificado. Elige una contraseña exclusiva de Domus Terra.';form('password-form')}catch(_){await sb.auth.signOut({scope:'local'});$('message').textContent='La invitación no es válida o ha vencido. Contacta al administrador.';form('login-form')}finally{setBusy(false)}}else{$('message').textContent='Si ya estableciste tu contraseña, ingresa para finalizar la activación. Si no, abre la invitación enviada a tu correo.';form('login-form')}})();
})();
