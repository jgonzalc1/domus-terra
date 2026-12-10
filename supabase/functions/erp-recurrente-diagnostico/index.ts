Deno.serve(async (req: Request) => {
 const origin=req.headers.get("origin");
 const headers={"Content-Type":"application/json","Cache-Control":"no-store","Access-Control-Allow-Origin":"https://jgonzalc1.github.io","Access-Control-Allow-Headers":"authorization, apikey, content-type, x-client-info","Access-Control-Allow-Methods":"POST, OPTIONS","Vary":"Origin"};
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
 const link="https://app.recurrente.com/s/domus-terra/domus-terra-erp-"+plan;
 const p=products.find(p=>p.storefront_link===link);
 if(!p)return {plan,encontrado:false};
 const prices=Array.isArray(p.prices)?p.prices.map((v:any)=>({id:v.id,amount_in_cents:v.amount_in_cents,currency:v.currency,charge_type:v.charge_type,billing_interval:v.billing_interval,billing_interval_count:v.billing_interval_count,status:v.status,free_trial_interval_count:v.free_trial_interval_count,periods_before_automatic_cancellation:v.periods_before_automatic_cancellation})): [];
 return {plan,encontrado:true,id:p.id,nombre:p.name,estado:p.status,metodos:p.payment_method_types,cantidad_ajustable:p.adjustable_quantity,terminos_configurados:typeof p.custom_terms_and_conditions==="string"&&p.custom_terms_and_conditions.trim().length>0,precios:prices,importe_coincide:prices.some((v:any)=>v.amount_in_cents===cents&&v.currency==="GTQ"&&v.status==="active")};
 });
 return out({conectado:true,ambiente:key.startsWith("sk_test_")?"pruebas":key.startsWith("sk_live_")?"real":"no identificado",consulta_completa:!more,planes});
 }catch{return out({error:"No se pudo completar la consulta"},502);}
});