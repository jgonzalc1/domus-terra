import { createClient } from "npm:@supabase/supabase-js@2.120.0";
const SITE="https://erp.domusterra.net";
const ORIGINS=new Set(["https://erp.domusterra.net","https://jgonzalc1.github.io"]);
const REDIRECT=SITE+"/activar-cliente.html";
const URL="https://fzbevtsxdqzskqfqanyi.supabase.co";
// Correo "Continúa tu contratación" para clientes que ya crearon su cuenta. Usa Resend (secreto RESEND_API_KEY;
// remitente opcional CORREO_REMITENTE). Sin la clave, se responde como antes ("confirmada").
async function continuar(email:string,id:string):Promise<boolean>{
 const key=Deno.env.get("RESEND_API_KEY");if(!key)return false;
 const from=Deno.env.get("CORREO_REMITENTE")||"Domus Terra <cuentas@notificaciones.domusterra.net>";
 const link=SITE+"/contratar.html?solicitud="+encodeURIComponent(id);
 const html='<div style="font-family:Arial,Helvetica,sans-serif;background:#F0F2F5;padding:24px 12px;color:#0A0A0A"><table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:560px;margin:0 auto;background:#FFFFFF;border-radius:8px"><tr><td style="background:#0F1623;padding:24px 32px;color:#FFFFFF;font-size:20px;font-weight:bold;letter-spacing:2px">DOMUS TERRA</td></tr><tr><td style="padding:32px;font-size:15px;line-height:1.6"><h1 style="margin:0 0 16px;font-size:22px;color:#0F1623">Continúa tu contratación</h1><p>Tu cuenta ya está creada. Para activar tu empresa solo falta que inicies sesión, aceptes las condiciones del servicio y pagues con tarjeta en la página segura de Recurrente.</p><p style="margin:24px 0"><a href="'+link+'" style="display:inline-block;background:#1A56DB;color:#FFFFFF;padding:14px 28px;border-radius:6px;font-weight:bold;text-decoration:none">Continuar mi contratación</a></p><p style="font-size:14px;color:#4A5262">Inicia sesión con este correo y tu contraseña. Domus Terra nunca te pedirá tu contraseña ni los datos de tu tarjeta por correo o WhatsApp. Si no solicitaste este servicio, ignora este mensaje.</p></td></tr><tr><td style="padding:20px 32px;background:#F0F2F5;font-size:12px;color:#6B7280">Desarrollo Empresarial G&amp;G, S.A. · ¿Dudas? <a href="mailto:info@domusterragt.com" style="color:#1A56DB">info@domusterragt.com</a></td></tr></table></div>';
 try{
  const ctl=new AbortController();const timer=setTimeout(()=>ctl.abort(),8000);
  const r=await fetch("https://api.resend.com/emails",{method:"POST",signal:ctl.signal,headers:{"Authorization":"Bearer "+key,"Content-Type":"application/json"},body:JSON.stringify({from,to:[email],reply_to:"info@domusterragt.com",subject:"Continúa tu contratación de Domus Terra",html})});
  clearTimeout(timer);return r.ok;
 }catch(_){return false}
}
// Correo de la prueba gratuita (alta marcada como prueba). No usa la plantilla «invite» de Supabase, que habla de pago con tarjeta.
async function correoPrueba(email:string,dias:number,nueva:boolean,enlace:string):Promise<boolean>{
 const key=Deno.env.get("RESEND_API_KEY");if(!key)return false;
 const from=Deno.env.get("CORREO_REMITENTE")||"Domus Terra <cuentas@notificaciones.domusterra.net>";
 const li=(t:string)=>'<li style="margin:0 0 8px">'+t+'</li>';
 const pasos=(nueva?li("Presiona el botón y crea una contraseña de al menos 12 caracteres."):li("Presiona el botón e ingresa con este correo y tu contraseña. Si aún no la creaste, usa «Olvidé mi contraseña» en <a href=\""+SITE+"/\" style=\"color:#1A56DB\">erp.domusterra.net</a>."))
  +li("Activa el doble factor con una aplicación de autenticación (Google Authenticator, Microsoft Authenticator u otra).")+li("Lee y acepta las condiciones de uso. En ese momento se crea tu empresa de prueba y empiezan a contar los "+dias+" días.");
 const html='<div style="font-family:Arial,Helvetica,sans-serif;background:#F0F2F5;padding:24px 12px;color:#0A0A0A"><table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:560px;margin:0 auto;background:#FFFFFF;border-radius:8px"><tr><td style="background:#0F1623;padding:24px 32px;color:#FFFFFF;font-size:20px;font-weight:bold;letter-spacing:2px">DOMUS TERRA</td></tr><tr><td style="padding:32px;font-size:15px;line-height:1.6"><h1 style="margin:0 0 16px;font-size:22px;color:#0F1623">Tu prueba gratuita de '+dias+' días</h1><p>Tienes acceso al plan Empresarial de Domus Terra ERP, con todos sus módulos, en una empresa de prueba solo para ti.</p><p style="margin:24px 0"><a href="'+enlace+'" style="display:inline-block;background:#1A56DB;color:#FFFFFF;padding:14px 28px;border-radius:6px;font-weight:bold;text-decoration:none">'+(nueva?"Activar mi prueba":"Continuar mi activación")+'</a></p><ol style="padding-left:20px;margin:0 0 16px">'+pasos+'</ol><p style="background:#F0F2F5;border-radius:6px;padding:14px 16px;font-size:14px">Sin costo, sin tarjeta y sin renovación automática. Al terminar, el acceso se pausa y tus datos se conservan.</p><p style="font-size:14px;color:#4A5262">'+(nueva?"El enlace es personal y vence pronto; si vence, pide que te lo reenvíen. ":"")+'Domus Terra nunca te pedirá tu contraseña por correo o WhatsApp. Si no esperabas este mensaje, ignóralo.</p></td></tr><tr><td style="padding:20px 32px;background:#F0F2F5;font-size:12px;color:#6B7280">Desarrollo Empresarial G&amp;G, S.A. · ¿Dudas? <a href="mailto:info@domusterragt.com" style="color:#1A56DB">info@domusterragt.com</a></td></tr></table></div>';
 try{
  const ctl=new AbortController();const timer=setTimeout(()=>ctl.abort(),8000);
  const r=await fetch("https://api.resend.com/emails",{method:"POST",signal:ctl.signal,headers:{"Authorization":"Bearer "+key,"Content-Type":"application/json"},body:JSON.stringify({from,to:[email],reply_to:"info@domusterragt.com",subject:"Tu prueba gratuita de Domus Terra ERP",html})});
  clearTimeout(timer);return r.ok;
 }catch(_){return false}
}
Deno.serve(async (req: Request) => {
 const origin=req.headers.get("origin");
 const headers={"Access-Control-Allow-Origin":origin&&ORIGINS.has(origin)?origin:SITE,"Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS","Vary":"Origin","Content-Type":"application/json","Cache-Control":"no-store"};
 const respond=(code:number,data:unknown)=>new Response(JSON.stringify(data),{status:code,headers});
 if(origin && !ORIGINS.has(origin))return respond(403,{error:"Origen no autorizado"});
 if(req.method==="OPTIONS")return new Response(null,{status:204,headers});
 if(req.method!=="POST")return respond(405,{error:"Método inválido"});
 const token=req.headers.get("Authorization")?.match(/^Bearer ([^\s]+)$/i)?.[1];
 const url=Deno.env.get("SUPABASE_URL"),anon=Deno.env.get("SUPABASE_ANON_KEY"),service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
 if(url!==URL||!anon||!service)return respond(503,{error:"Configuración no disponible"});
 if(!token)return respond(401,{error:"Autenticación requerida"});
 try{
  const raw=await req.text();if(raw.length>1024)return respond(413,{error:"Solicitud inválida"});
  const input=JSON.parse(raw);
  // Exactamente uno: id (alta pendiente) o solicitud_id (solicitud comercial).
  const uuid=(v:unknown)=>typeof v==="string"&&/^([a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12})$/i.test(v);
  const keys=input&&typeof input==="object"&&!Array.isArray(input)?Object.keys(input):[];
  if(keys.length!==1||!(keys[0]==="id"||keys[0]==="solicitud_id")||!uuid(input[keys[0]]))return respond(400,{error:"Solicitud inválida"});
  const solicitud=keys[0]==="solicitud_id",id=input[keys[0]] as string;
  const caller=createClient(url,anon,{global:{headers:{Authorization:"Bearer "+token}},auth:{persistSession:false,autoRefreshToken:false}});
  const who=await caller.auth.getUser(token);if(who.error||!who.data.user)return respond(401,{error:"Sesión no válida"});
  const {data,error}=solicitud?await caller.rpc("erp_admin_reservar_invitacion_solicitud",{p_solicitud:id}):await caller.rpc("erp_admin_reservar_invitacion",{p_id:id});
  if(error)return respond(error.code==="42501"?403:400,{error:error.code==="42501"?"Requiere operador autorizado y doble factor":"Solicitud no disponible o límite de invitaciones"});
  if(data?.estado==="confirmada"||data?.estado==="pendiente_correo")return respond(200,{estado:data.estado});
  if(solicitud&&data?.estado==="continuar"&&typeof data.email==="string"){
   if(!Deno.env.get("RESEND_API_KEY"))return respond(200,{estado:"confirmada"});
   return (await continuar(data.email,id))?respond(200,{estado:"continuar_enviado"}):respond(502,{error:"El proveedor de correo no aceptó el mensaje. Reintenta después de 10 minutos."});
  }
  if(!solicitud&&data?.tipo==="prueba"&&typeof data.email==="string"&&Number.isInteger(data.dias)&&(data.estado==="enviar"||data.estado==="continuar")){
   const fallo=()=>respond(502,{error:"El proveedor de correo no aceptó la invitación. Reintenta después de 10 minutos."});
   if(!Deno.env.get("RESEND_API_KEY"))return respond(503,{error:"El envío de correos no está configurado"});
   if(data.estado==="continuar")return (await correoPrueba(data.email,data.dias,false,REDIRECT))?respond(200,{estado:"continuar_enviado"}):fallo();
   const admin=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
   const r=await admin.auth.admin.generateLink({type:"invite",email:data.email,options:{redirectTo:REDIRECT}});
   const enlace=r.data?.properties?.action_link,creada=r.data?.user?.id;
   if(r.error||typeof enlace!=="string"||!enlace.startsWith(URL+"/auth/v1/verify?"))return fallo();
   if(await correoPrueba(data.email,data.dias,true,enlace))return respond(200,{estado:"enviada"});
   // Si el correo no salió, se borra solo la cuenta recién creada (nunca se usó).
   if(data.cuenta_existente===false&&typeof creada==="string")await admin.auth.admin.deleteUser(creada).catch(()=>null);
   return fallo();
  }
  if(data?.estado!=="enviar"||typeof data.email!=="string")return respond(400,{error:"Solicitud inválida"});
  // Esta clave nunca se devuelve ni se usa en el navegador.
  const admin=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
  // La solicitud solo se guarda como referencia de navegación; el servidor vuelve a autorizar cada paso.
  const result=await admin.auth.admin.inviteUserByEmail(data.email,solicitud?{redirectTo:REDIRECT,data:{domus_solicitud:id}}:{redirectTo:REDIRECT});
  if(result.error)return respond(502,{error:"El proveedor de correo no aceptó la invitación. Revisa el estado y reintenta después de 10 minutos."});
  return respond(200,{estado:"enviada"});
 }catch(_){return respond(400,{error:"No se pudo procesar la invitación"});}
});