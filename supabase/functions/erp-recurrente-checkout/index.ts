const SITE="https://erp.domusterra.net";
const ORIGINS=new Set(["https://erp.domusterra.net","https://jgonzalc1.github.io"]);
Deno.serve(async(req)=>{
const origin=req.headers.get("origin")??"";
const headers={"Access-Control-Allow-Origin":ORIGINS.has(origin)?origin:SITE,"Vary":"Origin","Access-Control-Allow-Headers":"authorization,apikey,content-type,x-client-info","Access-Control-Allow-Methods":"POST,OPTIONS","Cache-Control":"no-store","Content-Type":"application/json"};
const out=(status:number,data:unknown)=>new Response(JSON.stringify(data),{status,headers});
if(req.method==="OPTIONS")return new Response(null,{status:204,headers});
if(req.method!=="POST")return out(405,{error:"Método no permitido"});
const jwt=req.headers.get("authorization");if(!jwt?.startsWith("Bearer "))return out(401,{error:"Sesión requerida"});
try{
const base=Deno.env.get("SUPABASE_URL"),anon=Deno.env.get("SUPABASE_ANON_KEY"),service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"),key=Deno.env.get("RECURRENTE_SECRET_KEY")?.trim();
if(!base||!anon||!service||!key?.startsWith("sk_live_"))return out(503,{error:"Configuración de producción incompleta"});
const body=await req.json();const solicitud=body?.solicitud_id;
if(typeof solicitud!=="string"||! /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(solicitud))return out(400,{error:"Solicitud inválida"});
const rpc=(name:string,data:unknown,admin=false)=>fetch(base+"/rest/v1/rpc/"+name,{method:"POST",headers:{apikey:admin?service:anon,Authorization:admin?"Bearer "+service:jwt,"Content-Type":"application/json"},body:JSON.stringify(data),signal:AbortSignal.timeout(10000)});
const rr=await rpc("erp_cliente_reservar_checkout",{p_solicitud:solicitud});if(!rr.ok)return out(403,{error:"Solicitud no autorizada, condiciones pendientes o pago no habilitado"});
const r=await rr.json();if(!["basico","profesional","empresarial"].includes(r.plan)||r.moneda!=="GTQ"||!Number.isSafeInteger(r.importe_centavos))return out(409,{error:"Plan inválido"});
let product:any=null;let cursor="";const link="https://app.recurrente.com/s/domusterra1/domus-terra-erp-"+r.plan;
for(let i=0;i<10;i++){
const u=new URL("https://app.recurrente.com/api/products");u.searchParams.set("limit","100");if(cursor)u.searchParams.set("starting_after",cursor);
const res=await fetch(u,{headers:{"X-SECRET-KEY":key,"X-List-Format":"envelope","Accept":"application/json"},redirect:"error",signal:AbortSignal.timeout(10000)});
if(!res.ok)return out(502,{error:"No se pudo verificar el producto"});
const j=await res.json(),list=Array.isArray(j)?j:j.data;if(!Array.isArray(list))return out(502,{error:"Catálogo inválido"});
product=list.find((p:any)=>p.storefront_link===link);if(product)break;
if(j.has_more!==true)break;const next=list.at(-1)?.id;if(typeof next!=="string"||next===cursor)break;cursor=next;
}
if(!product||product.status!=="active"||product.adjustable_quantity!==false)return out(409,{error:"Producto no disponible o cantidad ajustable"});
const prices=(product.prices||[]).filter((p:any)=>p.status==="active"&&p.charge_type==="recurring"&&p.currency==="GTQ"&&p.amount_in_cents===r.importe_centavos&&p.billing_interval==="month"&&p.billing_interval_count===1&&!p.free_trial_interval_count&&!p.defer_to_billing_day&&(!p.proration_behavior||p.proration_behavior==="none")&&!p.periods_before_automatic_cancellation);
if(prices.length!==1)return out(409,{error:"Precio mensual no coincide o configuración incompatible"});
const price=prices[0].id;
// The reservation RPC has already authenticated the same bearer and required AAL2.
// Verify the token with Auth before using its session identifier for the server-only RPC.
const userRes=await fetch(base+"/auth/v1/user",{headers:{apikey:anon,Authorization:jwt},signal:AbortSignal.timeout(8000)});
if(!userRes.ok)return out(401,{error:"Sesión no autorizada"});
const user=await userRes.json();
const token=jwt.slice(7).split(".");
if(token.length!==3)return out(401,{error:"Sesión no autorizada"});
const part=token[1].replace(/-/g,"+").replace(/_/g,"/");
const claims=JSON.parse(atob(part.padEnd(Math.ceil(part.length/4)*4,"=")));
const uuid=(x:unknown)=>typeof x==="string"&&/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(x);
if(!uuid(user.id)||claims.sub!==user.id||claims.aal!=="aal2"||!uuid(claims.session_id))return out(403,{error:"Sesión no autorizada"});
const pr=await rpc("erp_recurrente_checkout_preparar",{p_referencia:r.referencia,p_precio:price,p_usuario:user.id,p_sesion:claims.session_id},true);if(!pr.ok)return out(409,{error:"Reserva no disponible; requiere revisión"});
const prepared=await pr.json();if(prepared.estado==="creado"&&prepared.url)return out(200,{url:prepared.url,referencia:r.referencia});
const payload={items:[{price_id:price,quantity:1}],metadata:{domus_referencia:r.referencia},success_url:SITE+"/contratar.html?resultado=recibido",cancel_url:SITE+"/contratar.html?resultado=cancelado",expires_at:new Date(Date.parse(prepared.intento_en)+3600000).toISOString()};
if(Date.parse(payload.expires_at)<=Date.now())return out(409,{error:"Reserva vencida; requiere revisión"});
const cr=await fetch("https://app.recurrente.com/api/checkouts",{method:"POST",headers:{"X-SECRET-KEY":key,"Idempotency-Key":r.referencia,"Content-Type":"application/json"},body:JSON.stringify(payload),redirect:"error",signal:AbortSignal.timeout(15000)});
if(!cr.ok)return out(502,{error:"Recurrente no creó el checkout",estado_api:cr.status});
const c=await cr.json();if(typeof c.id!=="string"||c.checkout_url!=="https://app.recurrente.com/checkout-session/"+c.id||c.status!=="unpaid"||!Array.isArray(c.items)||c.items.length!==1||c.items[0].price_id!==price||c.items[0].quantity!==1||(c.total_in_cents!=null&&c.total_in_cents!==r.importe_centavos))return out(502,{error:"Checkout requiere revisión"});
const saved=await rpc("erp_recurrente_checkout_guardar",{p_referencia:r.referencia,p_externo:c.id,p_url:c.checkout_url,p_precio:price},true);if(!saved.ok)return out(503,{error:"No se guardó la referencia; reintentar sin crear otro pago"});
return out(200,{url:c.checkout_url,referencia:r.referencia});
}catch{return out(503,{error:"No se pudo completar el checkout"});}
});