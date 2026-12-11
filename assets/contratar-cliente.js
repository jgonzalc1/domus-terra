'use strict';
// Flujo del cliente con solicitud comercial: sesión con doble factor, aceptación de documentos vigentes y pago con tarjeta mediante Recurrente.
// Solo usa funciones existentes del servidor; el navegador no decide precios, vigencia legal ni habilitación del pago.
(()=>{
 const $=id=>document.getElementById(id),params=new URLSearchParams(location.search);
 const UUID=/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
 const CHECKOUT=/^https:\/\/app\.recurrente\.com\/checkout-session\/ch_[A-Za-z0-9_-]{1,200}$/;
 const REQUIRED=['TC-001','PP-001','PS-001','PR-001','PSC-001'];
 const turnstileKey='0x4AAAAAAGpNAS7MHTXp14_c';
 const node=(tag,text)=>{const n=document.createElement(tag);if(text!==undefined)n.textContent=String(text);return n};
 const resultado=params.get('resultado'),solicitud=params.get('solicitud');
 const result=$('resultado');
 if(resultado==='recibido'){result.textContent='Recibimos la respuesta de Recurrente. El pago se verifica de forma automática y Domus Terra te contactará para habilitar tu empresa. No repitas el pago.';result.hidden=false}
 else if(resultado==='cancelado'){result.textContent='El pago fue cancelado y no se realizó ningún cargo. Puedes intentarlo de nuevo desde el enlace de tu solicitud.';result.hidden=false}
 if(solicitud===null)return;
 $('vista').hidden=true;$('pago').hidden=false;
 const msg=$('pago-msg'),status=$('pago-status');
 if(!UUID.test(solicitud)){msg.textContent='El enlace de la solicitud no es válido. Solicita uno nuevo a Domus Terra.';return}
 const cfg=window.DOMUS_TERRA_PRODUCTION;
 if(cfg?.enabled!==true||cfg.url!=='https://fzbevtsxdqzskqfqanyi.supabase.co'||!cfg.publishableKey?.startsWith('sb_publishable_')||!window.supabase){msg.textContent='Configuración de producción no disponible.';return}
 const sb=window.supabase.createClient(cfg.url,cfg.publishableKey,{auth:{persistSession:false,autoRefreshToken:true,detectSessionInUrl:false}});
 let busy=false,factor=null,docs=null,captchaToken='',captchaWidget=null;
 const forms=['login-form','mfa-form','legal-form','pay-form'];
 function show(name){for(const id of forms)$(id).hidden=id!==name}
 function setBusy(v){busy=v;document.querySelectorAll('#pago button').forEach(b=>b.disabled=v)}
 async function check(p){const r=await p;if(r.error)throw r.error;return r.data}
 function clear(){for(const id of ['login-password','code'])$(id).value='';$('secret').textContent='';$('qr').removeAttribute('src');$('enrollment').hidden=true}
 function resetCaptcha(){captchaToken='';if(captchaWidget!==null)window.turnstile?.reset(captchaWidget)}
 (()=>{const s=document.createElement('script');s.src='https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit';s.async=true;
  s.onload=()=>{try{captchaWidget=window.turnstile.render($('captcha'),{sitekey:turnstileKey,appearance:'always',size:'flexible',callback:t=>{captchaToken=t},'expired-callback':()=>{captchaToken=''},'error-callback':()=>{captchaToken='';return true}})}catch(_){status.textContent='No se pudo iniciar la verificación de seguridad. Recarga la página.'}};
  s.onerror=()=>{status.textContent='No se pudo cargar la verificación de seguridad. Revisa la conexión o bloqueadores.'};document.head.append(s)})();
 async function end(text){clear();docs=null;$('legal-documents').replaceChildren();try{await sb.auth.signOut({scope:'local'})}catch(_){}msg.textContent=text;show('login-form')}
 async function prepare(){
  const l=await check(sb.auth.mfa.getAuthenticatorAssuranceLevel());if(l.currentLevel==='aal2'){await loadLegal();return}
  const f=await check(sb.auth.mfa.listFactors());factor=f.totp.find(x=>x.status==='verified')?.id;
  if(!factor){const a=await check(sb.auth.mfa.enroll({factorType:'totp',friendlyName:'Domus Terra Cliente'}));factor=a.id;$('secret').textContent=a.totp.secret;if(a.totp.qr_code?.startsWith('data:image/svg+xml'))$('qr').src=a.totp.qr_code;$('enrollment').hidden=false;msg.textContent='Configura el doble factor con tu aplicación de autenticación y escribe el código.'}
  else msg.textContent='Escribe el código de tu aplicación de autenticación.';
  show('mfa-form');$('code').focus()
 }
 async function loadLegal(){
  clear();msg.textContent='Consultando los documentos vigentes…';show(null);
  const d=await check(sb.rpc('erp_solicitud_legal_pendientes',{p_solicitud:solicitud}));
  if(!d||d.listo!==true||!Array.isArray(d.documentos))throw Error('legal');
  if(d.documentos.length!==5||REQUIRED.some(c=>d.documentos.filter(x=>x.codigo===c).length!==1)||new Set(d.documentos.map(x=>x.id)).size!==5||d.documentos.some(x=>typeof x.id!=='string'||!x.version||!x.titulo||typeof x.contenido!=='string'||!x.contenido.trim()))throw Error('legal');
  docs=d.documentos;const root=$('legal-documents');root.replaceChildren();$('legal-authority').checked=false;
  for(const x of docs){
   const det=node('details'),body=node('pre',x.contenido);body.className='legal-doc';det.append(node('summary',x.titulo+' · versión '+x.version),body);
   const label=node('label'),box=node('input');box.type='checkbox';box.required=true;box.dataset.edicion=x.id;label.append(box,document.createTextNode(' He leído y acepto '+x.titulo+' ('+x.version+').'));
   root.append(det,label)
  }
  msg.textContent='Tu identidad está verificada. Lee y acepta los documentos vigentes de tu solicitud.';show('legal-form')
 }
 async function pay(){
  const r=await sb.functions.invoke('erp-recurrente-checkout',{body:{solicitud_id:solicitud}});
  if(r.error){let detail=null;try{detail=await r.error.context?.json()}catch(_){}
   const code=r.error.context?.status;
   if(code===403){msg.textContent='Tu aceptación quedó registrada. Domus Terra revisará tu solicitud y habilitará el pago con tarjeta; vuelve a este enlace cuando te lo indiquemos.';show(null);return}
   throw Error(typeof detail?.error==='string'?detail.error.slice(0,200):'pago')}
  const url=r.data?.url;if(typeof url!=='string'||!CHECKOUT.test(url))throw Error('Respuesta de pago inválida');
  msg.textContent='Redirigiendo a la página segura de pago de Recurrente…';show(null);location.assign(url)
 }
 async function run(fn){if(busy)return;setBusy(true);status.textContent='';try{await fn()}catch(e){status.textContent=e?.message&&!['legal','pago'].includes(e.message)&&!e.code?e.message:'No se pudo completar el paso. Verifica los datos o vuelve a intentar.';if(e?.code==='42501')await end('No tienes acceso a esta solicitud. Inicia sesión con el correo registrado en ella.')}finally{setBusy(false)}}
 $('login-form').addEventListener('submit',e=>{e.preventDefault();run(async()=>{if(!captchaToken){status.textContent='Completa la verificación de seguridad.';return}try{await check(sb.auth.signInWithPassword({email:$('email').value.trim(),password:$('login-password').value,options:{captchaToken}}))}finally{resetCaptcha()}clear();await prepare()})});
 $('mfa-form').addEventListener('submit',e=>{e.preventDefault();run(async()=>{if(!factor)throw Error();const c=await check(sb.auth.mfa.challenge({factorId:factor}));await check(sb.auth.mfa.verify({factorId:factor,challengeId:c.id,code:$('code').value}));await loadLegal()})});
 $('legal-form').addEventListener('submit',e=>{e.preventDefault();run(async()=>{
  if(!docs||!$('legal-authority').checked)throw Error('legal');
  const inputs=[...$('legal-documents').querySelectorAll('input[data-edicion]')];if(inputs.length!==5||inputs.some(x=>!x.checked))throw Error('legal');
  const r=await check(sb.rpc('erp_solicitud_legal_aceptar',{p_solicitud:solicitud,p_ediciones:inputs.map(x=>x.dataset.edicion),p_autorizado:true}));
  if(r?.aceptado!==true||r.solicitud_id!==solicitud)throw Error('legal');
  if(r.pago_habilitado===false){msg.textContent='Tu aceptación quedó registrada. Domus Terra está revisando tu solicitud y te avisará por correo cuando puedas pagar.';show(null);return}
  msg.textContent='Documentos aceptados. El cobro mensual se procesa con tarjeta mediante Recurrente; Domus Terra no recibe ni almacena los datos de tu tarjeta.';show('pay-form')
 })});
 $('pay-form').addEventListener('submit',e=>{e.preventDefault();run(pay)});
 msg.textContent='Inicia sesión con el correo registrado en tu solicitud.';show('login-form');
})();
