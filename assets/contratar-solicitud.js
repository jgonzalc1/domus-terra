'use strict';
// Solicitud pública de contratación. El servidor verifica Turnstile, el plan habilitado y el límite de solicitudes;
// aquí solo se validan los datos para orientar al cliente. No crea cuentas ni cobros.
(()=>{
 const $=id=>document.getElementById(id),params=new URLSearchParams(location.search);
 if(params.get('solicitud')!==null)return;
 const ENDPOINT='https://fzbevtsxdqzskqfqanyi.supabase.co/functions/v1/erp-solicitud-publica';
 const turnstileKey='0x4AAAAAAGpNAS7MHTXp14_c';
 const cfg=window.DOMUS_TERRA_PRODUCTION;
 const estado=$('s-estado'),boton=$('s-enviar'),campos=$('solicitud-campos'),acepta=$('s-acepta');
 if(cfg?.enabled!==true||cfg.url!=='https://fzbevtsxdqzskqfqanyi.supabase.co'||!cfg.publishableKey?.startsWith('sb_publishable_')){estado.textContent='La contratación en línea no está disponible en este momento.';return}
 let captchaToken='',widget=null,busy=false;
 campos.disabled=false;acepta.disabled=false;
 const sync=()=>{boton.disabled=busy||!captchaToken};
 const s=document.createElement('script');s.src='https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit';s.async=true;
 s.onload=()=>{try{widget=window.turnstile.render($('s-captcha'),{sitekey:turnstileKey,appearance:'always',size:'flexible',callback:t=>{captchaToken=t;sync()},'expired-callback':()=>{captchaToken='';sync()},'error-callback':()=>{captchaToken='';sync();return true}})}catch(_){estado.textContent='No se pudo iniciar la verificación de seguridad. Recarga la página.'}};
 s.onerror=()=>{estado.textContent='No se pudo cargar la verificación de seguridad. Revisa la conexión o bloqueadores.'};document.head.append(s);
 const ids={razon_social:'s-razon',nombre_comercial:'s-nombre',nit:'s-nit',representante:'s-representante',email:'s-email',telefono:'s-telefono'};
 boton.addEventListener('click',async()=>{
  if(busy)return;estado.textContent='';
  for(const id of Object.values(ids)){const el=$(id);if(!el.checkValidity()){el.reportValidity();return}}
  if(!acepta.checked){acepta.focus();estado.textContent='Debes autorizar el uso de tus datos para enviar la solicitud.';return}
  const body={plan:$('plan').value,acepta:true,captcha:captchaToken};
  for(const [k,id] of Object.entries(ids))body[k]=$(id).value.trim();
  busy=true;sync();estado.textContent='Enviando solicitud…';
  try{
   const r=await fetch(ENDPOINT,{method:'POST',headers:{'Content-Type':'application/json',apikey:cfg.publishableKey},body:JSON.stringify(body)});
   let d=null;try{d=await r.json()}catch(_){}
   if(r.ok&&d?.recibida===true){
    campos.disabled=true;acepta.disabled=true;$('plan').disabled=true;boton.hidden=true;$('s-captcha').hidden=true;
    $('s-aviso').textContent='Recibimos tu solicitud. Domus Terra la revisará y te enviará un correo para crear tu cuenta, aceptar las condiciones y pagar con tarjeta. Si ya tenías una solicitud abierta, continuaremos con esa.';
    estado.textContent='';return}
   estado.textContent=typeof d?.error==='string'?d.error.slice(0,200):'No se pudo enviar la solicitud. Inténtalo más tarde.';
  }catch(_){estado.textContent='No se pudo conectar con el servidor. Revisa tu conexión e inténtalo de nuevo.'}
  captchaToken='';if(widget!==null)window.turnstile?.reset(widget);busy=false;sync();
 });
})();
