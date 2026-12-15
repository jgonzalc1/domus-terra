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
// Bloques del correo (estilos en línea para clientes de correo).
const C={azul:"#1A56DB",tinta:"#0A0A0A",gris:"#334155",suave:"#64748b",fondo:"#F0F2F5",linea:"#E2E8F0",marino:"#0F1623"};
const h2=(s:string)=>'<h2 style="font-size:16px;margin:24px 0 10px;color:'+C.marino+'">'+s+'</h2>';
const p=(s:string)=>'<p style="font-size:14px;line-height:1.6;margin:0 0 12px;color:'+C.tinta+'">'+s+'</p>';
const lista=(items:string[])=>'<ul style="margin:0 0 12px;padding-left:20px;font-size:14px;line-height:1.6;color:'+C.tinta+'">'+items.map(s=>'<li style="margin:0 0 4px">'+s+'</li>').join("")+'</ul>';
function paso(n:number,titulo:string,cuerpo:string):string{
 return '<tr><td valign="top" style="padding:0 12px 16px 0;width:28px"><div style="width:26px;height:26px;border-radius:13px;background:'+C.azul+';color:#FFFFFF;text-align:center;font-size:13px;line-height:26px;font-weight:bold">'+n+'</div></td>'
  +'<td valign="top" style="padding:0 0 16px"><div style="font-size:14px;font-weight:bold;color:'+C.marino+';margin:3px 0 4px">'+titulo+'</div><div style="font-size:13px;line-height:1.6;color:'+C.gris+'">'+cuerpo+'</div></td></tr>';
}
function boton(enlace:string,texto:string):string{
 return '<p style="margin:0 0 8px"><a href="'+enlace+'" style="background:'+C.azul+';color:#FFFFFF;text-decoration:none;padding:12px 22px;border-radius:6px;font-weight:bold;display:inline-block">'+texto+'</a></p>';
}
function plantilla(nueva:boolean,enlace:string):string{
 const usos=lista([
  "<strong>Consultar</strong> sus proyectos asignados: presupuesto, lo comprometido en órdenes de compra, lo ejecutado, el saldo y el cronograma.",
  "<strong>Reportar el avance</strong> de cada actividad desde la obra.",
  "<strong>Llevar la bitácora</strong> diaria con fotos, clima, personal e incidencias.",
 ]);
 const pasos=[
  nueva?paso(1,"Active su cuenta","Presione el botón <strong>«Activar mi cuenta»</strong> de este correo y cree una contraseña de al menos 12 caracteres. Use una contraseña exclusiva para Domus Terra."):
   paso(1,"Ingrese al portal","Presione <strong>«Abrir el portal»</strong> e ingrese con su correo y su contraseña."),
  nueva?paso(2,"Configure el doble factor","Instale en su teléfono una app de autenticación gratuita (Google Authenticator o Microsoft Authenticator). En la app, elija <em>Agregar cuenta</em> y escanee el código QR que muestra el portal; si está en el mismo teléfono, copie el código de texto. Escriba en el portal los 6 dígitos que muestra la app. Desde entonces, cada vez que ingrese le pedirá su contraseña y el código de la app."):
   paso(2,"Escriba su código de seguridad","Abra su app de autenticación y escriba los 6 dígitos que muestra para Domus Terra."),
  paso(3,"Elija su proyecto","Verá solo los proyectos que el administrador le asignó. En <strong>Resumen</strong>, <strong>Presupuesto</strong>, <strong>Cronograma</strong>, <strong>Compras</strong> y <strong>Bitácora</strong> consulta la información del proyecto."),
  paso(4,"Reporte el avance","Abra <strong>Reportar</strong>, elija la actividad, mueva la barra hasta el porcentaje real de avance y, si hace falta, agregue una nota. Presione <strong>«Enviar avance»</strong>."),
  paso(5,"Registre la bitácora con fotos","En <strong>Reportar</strong>, complete la fecha, el clima, el personal presente, lo que se hizo y las incidencias. Presione <strong>«📷 Agregar fotos»</strong> para tomar fotos con la cámara o elegirlas de la galería (hasta 10 por registro; se reducen solas para que suban rápido aunque la señal sea débil). Presione <strong>«Enviar bitácora»</strong> y espere el mensaje de confirmación."),
  paso(6,"Listo","Lo que envía se incorpora al proyecto en el ERP de Domus Terra. En la sección <strong>Reportar</strong> ve el estado de cada envío; si el administrador anula alguno, también lo verá ahí."),
 ].join("");
 const consejos=lista([
  "En el teléfono, abra el portal y use <em>Compartir → Agregar a pantalla de inicio</em> (iPhone) o <em>⋮ → Agregar a la pantalla principal</em> (Android) para abrirlo como una app.",
  "Por seguridad, la sesión se cierra sola tras 30 minutos sin uso.",
  "La cuenta es personal: no la comparta. Si cambia de teléfono o pierde el acceso a la app de autenticación, avise al administrador de Domus Terra.",
 ]);
 const titulo=nueva?"Le invitamos al Portal del Arquitecto":"Tiene proyectos asignados";
 const intro=nueva?"Domus Terra le dio acceso a uno o más proyectos de construcción en el Portal del Arquitecto, una herramienta para dar seguimiento a la obra desde la computadora o el teléfono."
  :"Domus Terra le asignó uno o más proyectos en el Portal del Arquitecto. Ya puede consultarlos y enviar avances y bitácora con fotos desde la obra.";
 const nota=nueva?"El enlace de activación es personal y vence pronto. Si vence, pida al administrador que le reenvíe la invitación.":"Si no esperaba este mensaje, ignórelo.";
 return '<div style="font-family:Arial,Helvetica,sans-serif;background:'+C.fondo+';padding:24px 12px;color:'+C.tinta+'"><table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:600px;margin:0 auto;background:#FFFFFF;border-radius:8px">'
  +'<tr><td style="background:'+C.marino+';color:#FFFFFF;padding:18px 24px;border-radius:8px 8px 0 0"><div style="font-weight:bold;letter-spacing:2px;font-size:15px">DOMUS TERRA</div><div style="font-size:12px;color:#CBD5E1;margin-top:2px">Portal del Arquitecto</div></td></tr>'
  +'<tr><td style="padding:24px"><h1 style="font-size:21px;margin:0 0 12px;color:'+C.marino+'">'+titulo+'</h1>'+p(intro)
  +boton(enlace,nueva?"Activar mi cuenta":"Abrir el portal")
  +'<p style="font-size:12px;color:'+C.suave+';margin:0 0 4px">'+nota+'</p>'
  +h2("¿Para qué sirve?")+usos
  +h2(nueva?"Guía rápida: de la activación a su primer reporte":"Guía rápida")
  +'<table role="presentation" cellpadding="0" cellspacing="0" width="100%">'+pasos+'</table>'
  +h2("Consejos")+consejos
  +'</td></tr>'
  +'<tr><td style="padding:14px 24px;border-top:1px solid '+C.linea+';font-size:11px;color:#94A3B8">erp.domusterra.net/arquitectos.html · Recibe este correo porque un administrador de Domus Terra le dio acceso.</td></tr></table></div>';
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
