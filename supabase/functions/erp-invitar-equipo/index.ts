import { createClient } from "npm:@supabase/supabase-js@2.120.0";
// SEC-011: invita a un integrante del equipo de obra (rol «Proyectos y obra») a los proyectos que elige el administrador.
// La autorización la decide la base de datos (erp_equipo_reservar_invitacion: administrador de la empresa con MFA,
// plan con proyectos, proyectos existentes y límites). Esta función solo envía el correo y cierra la reserva.
const SITE="https://erp.domusterra.net";
const ORIGINS=new Set(["https://erp.domusterra.net","https://jgonzalc1.github.io"]);
const PORTAL=SITE+"/arquitectos.html";
const URL="https://fzbevtsxdqzskqfqanyi.supabase.co";
const UUID=/^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/i;

// Correo propio para el equipo de obra (Resend, dominio verificado). No usa la plantilla «invite» de Supabase, que
// está escrita para clientes que contratan el ERP.
//  - Cuenta nueva: botón con el enlace de activación que genera Supabase (generateLink, tipo invite).
//  - Cuenta existente: aviso de proyectos asignados con el botón al portal.
const PASO='<tr><td style="padding:0 0 10px;font-size:14px;line-height:1.5;color:#0A0A0A"><span style="display:inline-block;width:22px;height:22px;border-radius:11px;background:#1A56DB;color:#FFFFFF;text-align:center;font-size:12px;line-height:22px;font-weight:bold;margin-right:8px">N</span>TEXTO</td></tr>';
function plantilla(nueva:boolean,enlace:string):string{
 const pasos=(nueva?["Presione «Activar mi cuenta» y cree su contraseña.","Configure el doble factor con una app de autenticación (Google Authenticator, Microsoft Authenticator u otra) y escriba el código de 6 dígitos.","Elija el proyecto y comience a reportar avances y bitácora desde la obra."]
  :["Ingrese con su correo y su contraseña.","Escriba el código de 6 dígitos de su app de autenticación.","Elija el proyecto que se le asignó."]).map((s,i)=>PASO.replace("N",String(i+1)).replace("TEXTO",s)).join("");
 const titulo=nueva?"Le invitamos al Portal del Arquitecto":"Tiene proyectos asignados";
 const intro=nueva?"Domus Terra le dio acceso a uno o más proyectos de construcción. Desde el portal puede consultar el presupuesto, el cronograma y las compras, y enviar avances y bitácora con fotos directamente desde la obra."
  :"Domus Terra le asignó uno o más proyectos en el Portal del Arquitecto. Ya puede consultarlos y enviar avances y bitácora con fotos desde la obra.";
 const boton=nueva?"Activar mi cuenta":"Abrir el portal";
 const nota=nueva?"El enlace es personal y vence pronto. Si vence, pida al administrador que le reenvíe la invitación.":"Si no esperaba este mensaje, ignórelo.";
 return '<div style="font-family:Arial,Helvetica,sans-serif;background:#F0F2F5;padding:24px 12px;color:#0A0A0A"><table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:560px;margin:0 auto;background:#FFFFFF;border-radius:8px">'
  +'<tr><td style="background:#0F1623;color:#FFFFFF;padding:18px 24px;border-radius:8px 8px 0 0"><div style="font-weight:bold;letter-spacing:2px;font-size:15px">DOMUS TERRA</div><div style="font-size:12px;color:#CBD5E1;margin-top:2px">Portal del Arquitecto</div></td></tr>'
  +'<tr><td style="padding:24px"><h1 style="font-size:20px;margin:0 0 12px;color:#0F1623">'+titulo+'</h1><p style="font-size:14px;line-height:1.6;margin:0 0 20px">'+intro+'</p>'
  +'<p style="margin:0 0 24px"><a href="'+enlace+'" style="background:#1A56DB;color:#FFFFFF;text-decoration:none;padding:12px 22px;border-radius:6px;font-weight:bold;display:inline-block">'+boton+'</a></p>'
  +'<table role="presentation" cellpadding="0" cellspacing="0" style="margin:0 0 16px">'+pasos+'</table>'
  +'<p style="font-size:13px;line-height:1.5;margin:0 0 16px;color:#334155">Consejo: en el teléfono, abra el portal y use «Agregar a pantalla de inicio» para tenerlo como una app.</p>'
  +'<p style="font-size:12px;color:#64748b;margin:0">'+nota+'</p></td></tr>'
  +'<tr><td style="padding:14px 24px;border-top:1px solid #E2E8F0;font-size:11px;color:#94A3B8">erp.domusterra.net · Este correo se envió porque un administrador de Domus Terra le dio acceso.</td></tr></table></div>';
}
async function enviar(email:string,nueva:boolean,enlace:string):Promise<boolean>{
 const key=Deno.env.get("RESEND_API_KEY");if(!key)return false;
 const from=Deno.env.get("CORREO_REMITENTE")||"Domus Terra <cuentas@notificaciones.domusterra.net>";
 const subject=nueva?"Invitación al Portal del Arquitecto · Domus Terra":"Tiene proyectos asignados en Domus Terra";
 try{
  const ctl=new AbortController();const timer=setTimeout(()=>ctl.abort(),8000);
  const r=await fetch("https://api.resend.com/emails",{method:"POST",signal:ctl.signal,headers:{"Authorization":"Bearer "+key,"Content-Type":"application/json"},body:JSON.stringify({from,to:[email],subject,html:plantilla(nueva,enlace)})});
  clearTimeout(timer);return r.ok;
 }catch(_){return false}
}

Deno.serve(async (req: Request) => {
 const origin=req.headers.get("origin");
 const headers={"Access-Control-Allow-Origin":origin&&ORIGINS.has(origin)?origin:SITE,"Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS","Vary":"Origin","Content-Type":"application/json"};
 const respond=(code:number,data:unknown)=>new Response(JSON.stringify(data),{status:code,headers});
 if(origin && !ORIGINS.has(origin))return respond(403,{error:"Origen no autorizado"});
 if(req.method==="OPTIONS")return new Response(null,{status:204,headers});
 if(req.method!=="POST")return respond(405,{error:"Método inválido"});
 const token=req.headers.get("Authorization")?.match(/^Bearer ([^\s]+)$/i)?.[1];
 const url=Deno.env.get("SUPABASE_URL"),anon=Deno.env.get("SUPABASE_ANON_KEY"),service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
 if(url!==URL||!anon||!service)return respond(503,{error:"Configuración no disponible"});
 if(!token)return respond(401,{error:"Autenticación requerida"});
 try{
  const raw=await req.text();if(raw.length>8192)return respond(413,{error:"Solicitud inválida"});
  const input=JSON.parse(raw);
  const keys=input&&typeof input==="object"&&!Array.isArray(input)?Object.keys(input).sort().join(","):"";
  if(keys!=="email,empresa_id,proyectos"||typeof input.empresa_id!=="string"||!UUID.test(input.empresa_id)||typeof input.email!=="string"||input.email.length>254
     ||!Array.isArray(input.proyectos)||input.proyectos.length<1||input.proyectos.length>50||input.proyectos.some((p:unknown)=>typeof p!=="string"||p.length<1||p.length>120))
   return respond(400,{error:"Solicitud inválida"});
  const caller=createClient(url,anon,{global:{headers:{Authorization:"Bearer "+token}},auth:{persistSession:false,autoRefreshToken:false}});
  const who=await caller.auth.getUser(token);if(who.error||!who.data.user)return respond(401,{error:"Sesión no válida"});
  const {data,error}=await caller.rpc("erp_equipo_reservar_invitacion",{p_empresa:input.empresa_id,p_email:input.email,p_proyectos:input.proyectos});
  if(error){
   const code=error.code==="42501"?403:error.code==="P0002"?404:400;
   const known=["42501","22023","P0001","P0002"].includes(String(error.code));
   return respond(code,{error:known?error.message:"No se pudo reservar la invitación"});
  }
  if(typeof data?.invitacion_id!=="string"||!UUID.test(data.invitacion_id)||typeof data.email!=="string")return respond(400,{error:"Solicitud inválida"});
  // Esta clave nunca se devuelve ni se usa en el navegador.
  const admin=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
  // Con cuenta existente la invitación queda vigente aunque el aviso no salga: la persona la acepta al ingresar.
  let enviado=false,avisado=false;
  // Supabase crea el enlace de activación (y la cuenta, si no existía); el correo lo enviamos nosotros.
  // Una cuenta ya activada no admite invitación: recibe el aviso de proyectos asignados y la acepta al ingresar.
  const r=await admin.auth.admin.generateLink({type:"invite",email:data.email,options:{redirectTo:PORTAL}});
  const enlace=r.data?.properties?.action_link,creada=r.data?.user?.id;
  if(!r.error&&typeof enlace==="string"&&enlace.startsWith(URL+"/auth/v1/verify?")){
   enviado=avisado=await enviar(data.email,true,enlace);
   // Si el correo no salió, se borra la cuenta recién creada (nunca se usó) para que el reintento vuelva a invitar.
   if(!enviado&&data.cuenta_existente!==true&&typeof creada==="string"&&UUID.test(creada))await admin.auth.admin.deleteUser(creada).catch(()=>null);
  }else if(data.cuenta_existente===true){enviado=true;avisado=await enviar(data.email,false,PORTAL);}
  await admin.rpc("erp_equipo_cerrar_invitacion",{p_invitacion:data.invitacion_id,p_estado:enviado?"enviada":"fallida"});
  if(!enviado)return respond(502,{error:"El proveedor de correo no aceptó la invitación. Reintente en unos minutos."});
  return respond(200,{estado:"enviada",email:data.email,cuenta_existente:data.cuenta_existente===true,aviso_enviado:avisado});
 }catch(_){return respond(400,{error:"No se pudo procesar la invitación"});}
});
