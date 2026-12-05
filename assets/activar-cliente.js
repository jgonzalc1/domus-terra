'use strict';
(()=>{
const $=id=>document.getElementById(id),cfg=window.DOMUS_TERRA_PRODUCTION;
const hash=new URLSearchParams(location.hash.slice(1)),type=hash.get('type'),access=hash.get('access_token'),refresh=hash.get('refresh_token');
if(location.hash)history.replaceState(null,'',location.pathname+location.search);
if(cfg?.enabled!==true||cfg.url!=='https://fzbevtsxdqzskqfqanyi.supabase.co'||!cfg.publishableKey?.startsWith('sb_publishable_')||!window.supabase){$('message').textContent='Configuración de producción no disponible.';return}
const sb=window.supabase.createClient(cfg.url,cfg.publishableKey,{auth:{persistSession:false,autoRefreshToken:true,detectSessionInUrl:false}});
let busy=false,factor=null;
function form(name){for(const id of ['password-form','login-form','mfa-form'])$(id).hidden=id!==name}
function setBusy(value){busy=value;document.querySelectorAll('button').forEach(b=>b.disabled=value)}
async function check(p){const r=await p;if(r.error)throw r.error;return r.data}
function clear(){for(const id of ['password','confirm','login-password','code'])$(id).value='';$('secret').textContent='';$('qr').removeAttribute('src');$('enrollment').hidden=true;factor=null}
async function done(){form(null);clear();$('message').textContent='Tu cuenta está verificada y protegida con doble factor. El administrador de Domus Terra finalizará la habilitación de tu empresa. Este es el entorno de producción.';await sb.auth.signOut({scope:'local'})}
async function prepare(){await check(sb.auth.getUser());const l=await check(sb.auth.mfa.getAuthenticatorAssuranceLevel());if(l.currentLevel==='aal2'){await done();return}
 const factors=await check(sb.auth.mfa.listFactors());factor=factors.totp.find(f=>f.status==='verified')?.id;
 if(!factor){const a=await check(sb.auth.mfa.enroll({factorType:'totp',friendlyName:'Domus Terra Cliente'}));factor=a.id;$('secret').textContent=a.totp.secret;if(a.totp.qr_code?.startsWith('data:image/svg+xml'))$('qr').src=a.totp.qr_code;$('enrollment').hidden=false}
 $('message').textContent='Configura el segundo factor y escribe el código de tu autenticador.';form('mfa-form')}
async function run(fn){if(busy)return;setBusy(true);$('auth-status').textContent='';try{await fn()}catch(_){$('auth-status').textContent='No se pudo completar el paso. Verifica los datos o vuelve a intentar.'}finally{setBusy(false)}}
$('password-form').addEventListener('submit',e=>{e.preventDefault();run(async()=>{const a=$('password').value,b=$('confirm').value;if(a.length<12||a!==b){$('auth-status').textContent='Usa al menos 12 caracteres y confirma la misma contraseña.';return}const u=await check(sb.auth.getUser());if(!u.user?.id)throw Error();await check(sb.auth.updateUser({password:a}));clear();await prepare()})});
$('login-form').addEventListener('submit',e=>{e.preventDefault();run(async()=>{await check(sb.auth.signInWithPassword({email:$('email').value.trim(),password:$('login-password').value}));clear();await prepare()})});
$('mfa-form').addEventListener('submit',e=>{e.preventDefault();run(async()=>{if(!factor)throw Error();const c=await check(sb.auth.mfa.challenge({factorId:factor}));await check(sb.auth.mfa.verify({factorId:factor,challengeId:c.id,code:$('code').value}));await done()})});
(async()=>{if(type==='invite'&&access&&refresh){setBusy(true);try{await check(sb.auth.setSession({access_token:access,refresh_token:refresh}));const u=await check(sb.auth.getUser());if(!u.user?.id)throw Error();$('message').textContent='Correo verificado. Elige una contraseña exclusiva de Domus Terra.';form('password-form')}catch(_){await sb.auth.signOut({scope:'local'});$('message').textContent='La invitación no es válida o ha vencido. Contacta al administrador.';form('login-form')}finally{setBusy(false)}}else{$('message').textContent='Si ya estableciste tu contraseña, ingresa para finalizar la activación. Si no, abre la invitación enviada a tu correo.';form('login-form')}})();
})();
