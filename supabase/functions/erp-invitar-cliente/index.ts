import { createClient } from "npm:@supabase/supabase-js@2.47.10";
const SITE="https://jgonzalc1.github.io";
const REDIRECT=SITE+"/domus-terra/panel-pruebas/activar-cliente.html";
const URL="https://yiulhfouvwdlmtpfckhs.supabase.co";
Deno.serve(async (req: Request) => {
 const origin=req.headers.get("origin");
 const headers={"Access-Control-Allow-Origin":SITE,"Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS","Vary":"Origin","Content-Type":"application/json","Cache-Control":"no-store"};
 const respond=(code:number,data:unknown)=>new Response(JSON.stringify(data),{status:code,headers});
 if(origin && origin!==SITE)return respond(403,{error:"Origen no autorizado"});
 if(req.method==="OPTIONS")return new Response(null,{status:204,headers});
 if(req.method!=="POST")return respond(405,{error:"Método inválido"});
 const token=req.headers.get("Authorization")?.match(/^Bearer ([^\s]+)$/i)?.[1];
 const url=Deno.env.get("SUPABASE_URL"),anon=Deno.env.get("SUPABASE_ANON_KEY"),service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
 if(url!==URL||!anon||!service)return respond(503,{error:"Configuración no disponible"});
 if(!token)return respond(401,{error:"Autenticación requerida"});
 try{
  const raw=await req.text();if(raw.length>1024)return respond(413,{error:"Solicitud inválida"});
  const input=JSON.parse(raw);const id=input?.id;
  if(typeof id!=="string"||!/^([a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12})$/i.test(id))return respond(400,{error:"Solicitud inválida"});
  const caller=createClient(url,anon,{global:{headers:{Authorization:"Bearer "+token}},auth:{persistSession:false,autoRefreshToken:false}});
  const who=await caller.auth.getUser(token);if(who.error||!who.data.user)return respond(401,{error:"Sesión no válida"});
  const {data,error}=await caller.rpc("erp_admin_reservar_invitacion",{p_id:id});
  if(error)return respond(error.code==="42501"?403:400,{error:error.code==="42501"?"Requiere operador autorizado y doble factor":"Solicitud no disponible o límite de invitaciones"});
  if(data?.estado==="confirmada"||data?.estado==="pendiente_correo")return respond(200,{estado:data.estado});
  if(data?.estado!=="enviar"||typeof data.email!=="string")return respond(400,{error:"Solicitud inválida"});
  // Esta clave nunca se devuelve ni se usa en el navegador.
  const admin=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
  const result=await admin.auth.admin.inviteUserByEmail(data.email,{redirectTo:REDIRECT});
  if(result.error)return respond(502,{error:"El proveedor de correo no aceptó la invitación. Revisa el estado y reintenta después de 10 minutos."});
  return respond(200,{estado:"enviada"});
 }catch(_){return respond(400,{error:"No se pudo procesar la invitación"});}
});