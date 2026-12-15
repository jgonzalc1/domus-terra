// Rechaza una solicitud comercial desde Superadmin y elimina la cuenta del cliente solo si nunca se usó.
// La base de datos decide (erp_admin_rechazar_solicitud, operador con doble factor reciente) y las llaves
// foráneas RESTRICT impiden borrar cuentas con empresa, aceptaciones legales o pagos.
import { createClient } from "npm:@supabase/supabase-js@2.120.0";
const SITE="https://erp.domusterra.net";
const ORIGINS=new Set(["https://erp.domusterra.net","https://jgonzalc1.github.io"]);
const URL="https://fzbevtsxdqzskqfqanyi.supabase.co";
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
  const raw=await req.text();if(raw.length>512)return respond(413,{error:"Solicitud inválida"});
  const input=JSON.parse(raw);
  const keys=input&&typeof input==="object"&&!Array.isArray(input)?Object.keys(input):[];
  if(keys.length!==1||keys[0]!=="solicitud_id"||typeof input.solicitud_id!=="string"||!/^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/i.test(input.solicitud_id))return respond(400,{error:"Solicitud inválida"});
  const caller=createClient(url,anon,{global:{headers:{Authorization:"Bearer "+token}},auth:{persistSession:false,autoRefreshToken:false}});
  const who=await caller.auth.getUser(token);if(who.error||!who.data.user)return respond(401,{error:"Sesión no válida"});
  const {data,error}=await caller.rpc("erp_admin_rechazar_solicitud",{p_solicitud:input.solicitud_id});
  if(error)return respond(error.code==="42501"?403:400,{error:error.code==="42501"?"Requiere operador autorizado y doble factor":(typeof error.message==="string"?error.message.slice(0,200):"Solicitud no disponible")});
  if(data?.rechazada!==true)return respond(400,{error:"Solicitud inválida"});
  const u=data.usuario_id;
  if(typeof u!=="string")return respond(200,{estado:"rechazada",cuenta:"conservada"});
  // Esta clave nunca se devuelve ni se usa en el navegador.
  const admin=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
  const del=await admin.auth.admin.deleteUser(u);
  return respond(200,{estado:"rechazada",cuenta:del.error?"conservada":"eliminada"});
 }catch(_){return respond(400,{error:"No se pudo procesar el rechazo"});}
});
