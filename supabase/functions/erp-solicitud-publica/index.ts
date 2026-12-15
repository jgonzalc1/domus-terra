// Solicitud comercial pública desde contratar.html.
// Verifica Turnstile en el servidor y registra la solicitud mediante erp_solicitud_publica_crear (solo service_role).
// No crea cuentas, empresas ni cobros. Requiere el secreto TURNSTILE_SECRET_KEY configurado en Supabase.
// Desplegar con verify_jwt=false: el acceso se limita por origen, Turnstile y el límite por hora de la base de datos.
import { createClient } from "npm:@supabase/supabase-js@2.120.0";
const ORIGINS=new Set(["https://erp.domusterra.net","https://jgonzalc1.github.io"]);
const HOSTS=new Set(["erp.domusterra.net","jgonzalc1.github.io"]);
const URL="https://fzbevtsxdqzskqfqanyi.supabase.co";
const PLANES=new Set(["basico","profesional","empresarial"]);
const CAMPOS:Record<string,[number,number,boolean]>={razon_social:[1,150,true],nombre_comercial:[0,150,false],nit:[1,30,true],representante:[1,150,true],email:[6,254,true],telefono:[5,35,true]};
Deno.serve(async (req: Request) => {
 const origin=req.headers.get("origin")??"";
 const headers={"Access-Control-Allow-Origin":ORIGINS.has(origin)?origin:"https://erp.domusterra.net","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS","Vary":"Origin","Content-Type":"application/json","Cache-Control":"no-store"};
 const respond=(code:number,data:unknown)=>new Response(JSON.stringify(data),{status:code,headers});
 if(!ORIGINS.has(origin))return respond(403,{error:"Origen no autorizado"});
 if(req.method==="OPTIONS")return new Response(null,{status:204,headers});
 if(req.method!=="POST")return respond(405,{error:"Método inválido"});
 const url=Deno.env.get("SUPABASE_URL"),service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"),secret=Deno.env.get("TURNSTILE_SECRET_KEY");
 if(url!==URL||!service||!secret)return respond(503,{error:"La contratación en línea no está disponible en este momento."});
 try{
  const raw=await req.text();if(raw.length>4096)return respond(413,{error:"Solicitud inválida"});
  const input=JSON.parse(raw);
  if(!input||typeof input!=="object"||Array.isArray(input))return respond(400,{error:"Solicitud inválida"});
  const allowed=new Set([...Object.keys(CAMPOS),"plan","acepta","captcha"]);
  if(Object.keys(input).some(k=>!allowed.has(k)))return respond(400,{error:"Solicitud inválida"});
  const v:Record<string,string>={};
  for(const [k,[min,max,req]] of Object.entries(CAMPOS)){
   const x=input[k]??"";if(typeof x!=="string")return respond(400,{error:"Datos inválidos"});
   const t=x.trim();if((req&&t.length<min)||t.length>max||/[\u0000-\u001f\u007f]/.test(t))return respond(400,{error:"Revisa los datos del formulario."});
   v[k]=t;
  }
  if(!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(v.email))return respond(400,{error:"Revisa el correo electrónico."});
  if(typeof input.plan!=="string"||!PLANES.has(input.plan))return respond(400,{error:"Plan inválido"});
  if(input.acepta!==true)return respond(400,{error:"Debes aceptar el tratamiento de datos para enviar la solicitud."});
  if(typeof input.captcha!=="string"||input.captcha.length<10||input.captcha.length>2048)return respond(400,{error:"Completa la verificación de seguridad."});
  const ip=req.headers.get("cf-connecting-ip")??req.headers.get("x-forwarded-for")?.split(",")[0]?.trim()??"";
  const form=new FormData();form.append("secret",secret);form.append("response",input.captcha);if(ip)form.append("remoteip",ip);
  const check=await fetch("https://challenges.cloudflare.com/turnstile/v0/siteverify",{method:"POST",body:form});
  const verdict=check.ok?await check.json():null;
  if(verdict?.success!==true||!HOSTS.has(verdict.hostname))return respond(403,{error:"No se pudo comprobar la verificación de seguridad. Recarga la página e inténtalo de nuevo."});
  // Esta clave nunca se devuelve ni se usa en el navegador.
  const admin=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
  const {error}=await admin.rpc("erp_solicitud_publica_crear",{p_razon:v.razon_social,p_nombre:v.nombre_comercial,p_nit:v.nit,p_representante:v.representante,p_email:v.email,p_telefono:v.telefono,p_plan:input.plan});
  // Una solicitud abierta con el mismo correo o NIT responde igual que una nueva, para no revelar datos de terceros.
  if(!error||error.code==="23505")return respond(200,{recibida:true});
  if(error.code==="DT409")return respond(409,{error:"Este plan todavía no está disponible para contratación en línea. Escríbenos y te atenderemos."});
  if(error.code==="DT429")return respond(429,{error:"Recibimos muchas solicitudes en este momento. Inténtalo de nuevo más tarde."});
  if(error.code==="22023"||error.code==="23514")return respond(400,{error:"Revisa los datos del formulario."});
  return respond(500,{error:"No se pudo registrar la solicitud. Inténtalo más tarde."});
 }catch(_){return respond(400,{error:"No se pudo procesar la solicitud"});}
});
