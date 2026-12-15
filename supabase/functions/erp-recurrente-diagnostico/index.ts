const ORIGINS=new Set(["https://erp.domusterra.net","https://jgonzalc1.github.io"]);
Deno.serve(async (req: Request) => {
 const origin=req.headers.get("origin");
 const headers={"Content-Type":"application/json","Cache-Control":"no-store","Access-Control-Allow-Origin":origin&&ORIGINS.has(origin)?origin:"https://erp.domusterra.net","Access-Control-Allow-Headers":"authorization, apikey, content-type, x-client-info","Access-Control-Allow-Methods":"POST, OPTIONS","Vary":"Origin"};
 const out=(data:unknown,status=200)=>new Response(JSON.stringify(data),{status,headers});
 if(req.method==="OPTIONS")return new Response(null,{status:204,headers});
 if(req.method!=="POST")return out({error:"Método no permitido"},405);
 const authorization=req.headers.get("authorization");
 if(!authorization?.startsWith("Bearer "))return out({error:"Sesión requerida"},401);
 try {
 const base=Deno.env.get("SUPABASE_URL");
 const anon=Deno.env.get("SUPABASE_ANON_KEY") || JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS")||"{}").default;
 if(!base||!anon)return out({error:"Configuración interna incompleta"},503);
 const check=await fetch(base+"/rest/v1/rpc/erp_admin_cuenta_cobro_estado",{method:"POST",headers:{apikey:anon,Authorization:authorization,"Content-Type":"application/json"},body:"{}",signal:AbortSignal.timeout(8000)});
 if(!check.ok)return out({error:"Se requiere operador autorizado con MFA"},403);
 await check.body?.cancel();
 const key=Deno.env.get("RECURRENTE_SECRET_KEY")?.trim();
 if(!key)return out({error:"Falta RECURRENTE_SECRET_KEY"},503);
 const expected=[["basico",500],["profesional",1000],["empresarial",1500]] as const;
 const products=[];
 let cursor="";
 let more=true;
 for(let i=0;i<10&&more;i++){
 const url=new URL("https://app.recurrente.com/api/products");
 url.searchParams.set("limit","100");
 if(cursor)url.searchParams.set("starting_after",cursor);
 const res=await fetch(url,{headers:{"X-SECRET-KEY":key,"X-List-Format":"envelope","Accept":"application/json"},redirect:"error",signal:AbortSignal.timeout(10000)});
 if(!res.ok){await res.body?.cancel();return out({error:"Recurrente rechazó la consulta",estado_api:res.status},502);}
 const payload=await res.json();
 const list=Array.isArray(payload)?payload:payload.data;
 if(!Array.isArray(list))return out({error:"Respuesta inesperada de Recurrente"},502);
 products.push(...list);
 more=payload.has_more===true||res.headers.get("has-more")==="true";
 if(more){const next=list.at(-1)?.id;if(typeof next!=="string"||next===cursor)return out({error:"Paginación inválida"},502);cursor=next;}
 }
 const planes=expected.map(([plan,cents])=>{
 const link="https://app.recurrente.com/s/domusterra1/domus-terra-erp-"+plan;
 const p=products.find(p=>p.storefront_link===link);
 if(!p)return {plan,encontrado:false};
 const prices=Array.isArray(p.prices)?p.prices.map((v:any)=>({id:v.id,amount_in_cents:v.amount_in_cents,currency:v.currency,charge_type:v.charge_type,billing_interval:v.billing_interval,billing_interval_count:v.billing_interval_count,status:v.status,free_trial_interval_count:v.free_trial_interval_count,periods_before_automatic_cancellation:v.periods_before_automatic_cancellation})): [];
 return {plan,encontrado:true,id:p.id,nombre:p.name,estado:p.status,metodos:p.payment_method_types,cantidad_ajustable:p.adjustable_quantity,terminos_configurados:typeof p.custom_terms_and_conditions==="string"&&p.custom_terms_and_conditions.trim().length>0,precios:prices,importe_coincide:prices.some((v:any)=>v.amount_in_cents===cents&&v.currency==="GTQ"&&v.status==="active")};
 });
 // Expose only the presence and types of explicitly allowed fields, never their values.
 const paths=["id","status","raw_status","type","amount_in_cents","currency","created_at","live_mode","sandbox_id","test_clock_id","customer.id","customer.email","customer_id","product.id","subscription.id","subscription_id","checkout.id","checkout_id","payment.id","payment.paymentable.id","payment.paymentable.type","latest_intent.id","current_period_start","current_period_end","cancel_at_period_end","ended_at","subscriber.email","next_payment_attempt_at","payment_retries","total_in_cents","items","items.0.price_id","items.0.quantity","metadata.domus_referencia","invoice.id","invoice.period_start","invoice.period_end"];
 const shape=(obj:any)=>paths.flatMap(path=>{
 let v:any=obj;
 for(const part of path.split(".")){if(v===null||typeof v!=="object"||!Object.hasOwn(v,part))return [];v=v[part];}
 return [{campo:path,tipo:v===null?"null":Array.isArray(v)?"array":typeof v}];
 });
 const recursos=await Promise.all(["intents","checkouts","subscriptions"].map(async recurso=>{
 const get=async(path:string,listing=false)=>{
 const url=new URL("https://app.recurrente.com/api/"+path);
 if(listing)url.searchParams.set("limit","1");
 const response=await fetch(url,{headers:{"X-SECRET-KEY":key,"X-List-Format":"envelope","Accept":"application/json"},redirect:"error",signal:AbortSignal.timeout(8000)});
 if(!response.ok){await response.body?.cancel();return {http:response.status,body:null};}
 return {http:response.status,body:await response.json()};
 };
 try{
 const result=await get(recurso,true);
 const list=Array.isArray(result.body)?result.body:result.body?.data;
 const valid=Array.isArray(list);
 const sample=valid?list[0]:null;
 const id=sample?.id;
 const prefix=({intents:"in_",checkouts:"ch_",subscriptions:"su_"} as Record<string,string>)[recurso];
 let detalle=null;
 if(typeof id==="string"&&id.startsWith(prefix)&&/^[A-Za-z0-9_-]{1,200}$/.test(id)){
 const d=await get(recurso+"/"+encodeURIComponent(id));
 detalle={http:d.http,campos:shape(d.body),identificador_coincide:d.body?.id===id};
 }
 return {recurso,http:result.http,formato:valid?(Array.isArray(result.body)?"lista":"data"): "no reconocido",muestra:valid?list.length:null,campos:shape(sample),detalle};
 }catch{return {recurso,http:null,formato:"error de consulta",muestra:null,campos:[],detalle:null};}
 }));
 return out({conectado:true,ambiente:key.startsWith("sk_test_")?"pruebas":key.startsWith("sk_live_")?"real":"no identificado",consulta_completa:!more,planes,recursos});
 }catch{return out({error:"No se pudo completar la consulta"},502);}
});