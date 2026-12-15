import { createClient } from "npm:@supabase/supabase-js@2.120.0";
// SEC-011 · Fotos del Portal del Arquitecto (bucket privado `portal-obra`, sin políticas para clientes).
// La base de datos autoriza con la sesión del usuario; esta función solo emite URL firmadas de corta duración.
//  - {accion:"subir", empresa_id, proyecto_id, tipo}: reserva la ruta (erp_portal_reservar_foto) y devuelve una URL
//    firmada de subida para esa ruta exacta.
//  - {accion:"ver", rutas:[...]}: devuelve URL firmadas (10 minutos) solo de las rutas que la persona puede ver
//    (erp_portal_autorizar_fotos: administrador de la empresa o integrante asignado al proyecto).
const SITE="https://erp.domusterra.net";
const ORIGINS=new Set(["https://erp.domusterra.net","https://jgonzalc1.github.io"]);
const URL="https://fzbevtsxdqzskqfqanyi.supabase.co";
const BUCKET="portal-obra";
const UUID=/^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/i;
const RUTA=/^[a-f0-9-]{36}\/[A-Za-z0-9_-]{1,120}\/[a-f0-9-]{36}\/[a-f0-9-]{36}\.(jpg|png|webp)$/;
const TIPOS=new Set(["image/jpeg","image/png","image/webp"]);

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
  const raw=await req.text();if(raw.length>16384)return respond(413,{error:"Solicitud inválida"});
  const input=JSON.parse(raw);
  if(!input||typeof input!=="object"||Array.isArray(input))return respond(400,{error:"Solicitud inválida"});
  const keys=Object.keys(input).sort().join(",");
  const caller=createClient(url,anon,{global:{headers:{Authorization:"Bearer "+token}},auth:{persistSession:false,autoRefreshToken:false}});
  const who=await caller.auth.getUser(token);if(who.error||!who.data.user)return respond(401,{error:"Sesión no válida"});
  // Esta clave nunca se devuelve ni se usa en el navegador.
  const admin=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
  if(input.accion==="subir"){
   if(keys!=="accion,empresa_id,proyecto_id,tipo"||typeof input.empresa_id!=="string"||!UUID.test(input.empresa_id)
      ||typeof input.proyecto_id!=="string"||!/^[A-Za-z0-9_-]{1,120}$/.test(input.proyecto_id)||!TIPOS.has(input.tipo))return respond(400,{error:"Solicitud inválida"});
   const {data:ruta,error}=await caller.rpc("erp_portal_reservar_foto",{p_empresa:input.empresa_id,p_proyecto:input.proyecto_id,p_tipo:input.tipo});
   if(error)return respond(error.code==="42501"?403:400,{error:["42501","22023","P0001"].includes(String(error.code))?error.message:"No se pudo reservar la foto"});
   if(typeof ruta!=="string"||!RUTA.test(ruta)||!ruta.startsWith(input.empresa_id+"/"+input.proyecto_id+"/"+who.data.user.id+"/"))return respond(400,{error:"Solicitud inválida"});
   const firmado=await admin.storage.from(BUCKET).createSignedUploadUrl(ruta);
   if(firmado.error||!firmado.data?.token)return respond(502,{error:"No se pudo preparar la subida. Reintente."});
   return respond(200,{ruta,token:firmado.data.token});
  }
  if(input.accion==="ver"){
   if(keys!=="accion,rutas"||!Array.isArray(input.rutas)||input.rutas.length<1||input.rutas.length>50||input.rutas.some((r:unknown)=>typeof r!=="string"||!RUTA.test(r)))return respond(400,{error:"Solicitud inválida"});
   const {data:permitidas,error}=await caller.rpc("erp_portal_autorizar_fotos",{p_rutas:input.rutas});
   if(error)return respond(error.code==="42501"?403:400,{error:"No autorizado"});
   const lista=Array.isArray(permitidas)?permitidas.filter((r:unknown)=>typeof r==="string"&&input.rutas.includes(r)):[];
   if(!lista.length)return respond(200,{urls:{}});
   const firmadas=await admin.storage.from(BUCKET).createSignedUrls(lista,600);
   if(firmadas.error)return respond(502,{error:"No se pudieron preparar las fotos"});
   const urls:Record<string,string>={};
   for(const f of firmadas.data||[])if(f.path&&f.signedUrl&&lista.includes(f.path))urls[f.path]=f.signedUrl;
   return respond(200,{urls});
  }
  return respond(400,{error:"Solicitud inválida"});
 }catch(_){return respond(400,{error:"No se pudo procesar la solicitud"});}
});
