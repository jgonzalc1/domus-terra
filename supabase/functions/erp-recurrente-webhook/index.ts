import { Webhook } from "npm:svix@2.5.0";
const events=new Set(["intent.succeeded","intent.pending","intent.failed","intent.canceled","subscription.create","subscription.past_due","subscription.cancel","subscription.update","subscription.pause","subscription.unpause","subscription.reactivate","refund.create","dispute.create","dispute.update"]);
const ident=(v:unknown)=>typeof v==="string"&&/^[A-Za-z0-9_-]{1,200}$/.test(v)?v:null;
Deno.serve(async(req)=>{
 const out=(status:number,data:unknown)=>Response.json(data,{status,headers:{"Cache-Control":"no-store"}});
 if(req.method!=="POST")return out(405,{error:"method"});
 const secret=Deno.env.get("RECURRENTE_WEBHOOK_SECRET")?.trim();
 if(!secret)return out(503,{error:"not configured"});
 const id=req.headers.get("svix-id"),ts=req.headers.get("svix-timestamp"),sig=req.headers.get("svix-signature");
 if(!ident(id)||!ts||!sig||sig.length>4096||!/^\d{1,12}$/.test(ts))return out(401,{error:"signature required"});
 const epoch=Number(ts);
 if(!Number.isSafeInteger(epoch)||Math.abs(Date.now()/1000-epoch)>300)return out(401,{error:"invalid timestamp"});
 const limit=262144;
 if(Number(req.headers.get("content-length"))>limit)return out(413,{error:"too large"});
 let p:any;
 let raw:string;
 if(!req.body)return out(400,{error:"missing body"});
 const reader=req.body.getReader();
 const chunks:Uint8Array[]=[];let size=0;
 try{
 while(true){
 const {done,value}=await reader.read();if(done)break;
 size+=value.byteLength;
 if(size>limit){void reader.cancel().catch(()=>{});return out(413,{error:"too large"});}
 chunks.push(value);
 }
 const bytes=new Uint8Array(size);let offset=0;
 for(const chunk of chunks){bytes.set(chunk,offset);offset+=chunk.byteLength;}
 raw=new TextDecoder("utf-8",{fatal:true,ignoreBOM:true}).decode(bytes);
 }catch{return out(400,{error:"invalid body"});}
 finally{reader.releaseLock();}
 try{
 await new Webhook(secret).verify(raw,{"svix-id":id!,"svix-timestamp":ts,"svix-signature":sig});
 }catch{return out(401,{error:"invalid signature"});}
 try{p=JSON.parse(raw!);if(typeof p==="string")p=JSON.parse(p);}catch{return out(400,{error:"invalid JSON"});}
 if(!p||typeof p!=="object"||Array.isArray(p))return out(400,{error:"invalid payload"});
 const event=p.event_type;
 if(typeof event!=="string")return out(400,{error:"missing event"});
 if(!events.has(event))return out(200,{ignored:true});
 if(req.headers.get("webhook-test")==="true")return out(200,{received:true,test:true});
 const amount=Number.isSafeInteger(p.amount_in_cents)&&p.amount_in_cents>=0?p.amount_in_cents:null;
 const currency=typeof p.currency==="string"&&/^[A-Z]{3}$/.test(p.currency)?p.currency:null;
 try{
 const base=Deno.env.get("SUPABASE_URL"),key=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
 if(!base||!key)return out(503,{error:"storage unavailable"});
 const r=await fetch(base+"/rest/v1/rpc/erp_recurrente_registrar_evento",{method:"POST",headers:{apikey:key,Authorization:"Bearer "+key,"Content-Type":"application/json"},body:JSON.stringify({p_mensaje:id,p_evento:event,p_objeto:ident(p.id),p_suscripcion:ident(p.subscription_id)||ident(p.subscription?.id)||(event.startsWith("subscription.")?ident(p.id):null),p_importe:amount,p_moneda:currency}),signal:AbortSignal.timeout(8000)});
 if(!r.ok)return out(503,{error:"storage unavailable"});
 const duplicate=(await r.json())===false;
 const rpc=async(name:string,data:unknown)=>fetch(base+"/rest/v1/rpc/"+name,{method:"POST",headers:{apikey:key,Authorization:"Bearer "+key,"Content-Type":"application/json"},body:JSON.stringify(data),signal:AbortSignal.timeout(8000)});
 const token=(v:unknown)=>typeof v==="string"&&/^[a-zA-Z0-9_-]{1,80}$/.test(v)?v:null;
 const review=async()=>{const ref=ident(p.intent_id)||ident(p.intent?.id)||(event.startsWith("intent.")?ident(p.id):null);const q=await rpc("erp_recurrente_registrar_revision",{p_mensaje:id,p_estado:token(p.status),p_motivo:token(p.reason),p_intent:ref?.startsWith("in_")?ref:null});return q.ok&&await q.json()===true;};
 if(event!=="intent.succeeded"){
 if(["refund.create","dispute.create","dispute.update","subscription.cancel","subscription.update","subscription.pause","subscription.unpause","subscription.reactivate","subscription.past_due","intent.failed","intent.canceled"].includes(event)&&!await review())return out(503,{error:"review unavailable"});
 if(["subscription.cancel","subscription.update","subscription.reactivate","subscription.unpause"].includes(event)){
 const external=ident(p.id),api=Deno.env.get("RECURRENTE_SECRET_KEY")?.trim();
 if(!external?.startsWith("su_")||!api?.startsWith("sk_live_"))return out(200,{received:true,reconciliation:"review"});
 const sr=await fetch("https://app.recurrente.com/api/subscriptions/"+encodeURIComponent(external),{headers:{"X-SECRET-KEY":api,"Accept":"application/json"},redirect:"error",signal:AbortSignal.timeout(8000)});
 if(!sr.ok)return out(503,{error:"subscription verification unavailable"});
 const s=await sr.json();
 if(s.id!==external||s.test_clock_id!=null||!Number.isFinite(Date.parse(s.current_period_end))||!(s.cancel_at===null||Number.isFinite(Date.parse(s.cancel_at)))||!(s.ended_at===null||Number.isFinite(Date.parse(s.ended_at)))||typeof s.cancel_at_period_end!=="boolean")return out(200,{received:true,reconciliation:"review"});
 const cancel=s.cancel_at??(s.cancel_at_period_end?s.current_period_end:null);
 const cr=await rpc("erp_recurrente_estado_cancelacion",{p_mensaje:id,p_externa:external,p_estado:s.status,p_cancel_at:cancel,p_ended_at:s.ended_at,p_fin:s.current_period_end});
 if(!cr.ok)return out(503,{error:"cancellation reconciliation unavailable"});
 return out(200,{received:true,duplicate,reconciliation:await cr.json()});
 }
 return out(200,{received:true,duplicate});
 }
 const intent=ident(p.id), signedCheckout=ident(p.checkout?.id);
 if(!intent?.startsWith("in_")||amount===null||amount<=0||currency!=="GTQ")return out(200,{received:true,reconciliation:"review"});
 const apiKey=Deno.env.get("RECURRENTE_SECRET_KEY")?.trim();
 if(!apiKey?.startsWith("sk_live_"))return out(503,{error:"live verification unavailable"});
 const get=async(path:string)=>fetch("https://app.recurrente.com/api/"+path,{headers:{"X-SECRET-KEY":apiKey,"Accept":"application/json"},redirect:"error",signal:AbortSignal.timeout(8000)});
 const ir=await get("intents/"+encodeURIComponent(intent));
 if(!ir.ok)return out(503,{error:"intent verification unavailable"});
 const i=await ir.json();
 const checkoutId=ident(i.checkout?.id);
 if(i.id===intent&&i.status==="succeeded"&&i.amount_in_cents===amount&&i.currency===currency&&i.sandbox_id==null&&i.live_mode!==false&&ident(i.subscription?.id)?.startsWith("su_")&&(!checkoutId||i.checkout?.latest_intent?.id!==intent)){if(!await review())return out(503,{error:"review unavailable"});}
 if(i.id!==intent||i.status!=="succeeded"||i.amount_in_cents!==amount||i.currency!==currency||!checkoutId?.startsWith("ch_")||(signedCheckout!==null&&signedCheckout!==checkoutId)||i.sandbox_id!=null||i.live_mode===false)return out(200,{received:true,reconciliation:"review"});
 const cr=await get("checkouts/"+encodeURIComponent(checkoutId));
 if(!cr.ok)return out(503,{error:"checkout verification unavailable"});
 const c=await cr.json();
 const ref=c.metadata?.domus_referencia,price=ident(c.items?.[0]?.price_id);
 if(c.id!==checkoutId||c.status!=="paid"||c.live_mode!==true||c.currency!==currency||c.total_in_cents!==amount||c.latest_intent?.id!==intent||!Array.isArray(c.items)||c.items.length!==1||c.items[0].quantity!==1||!price||typeof ref!=="string"||!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(ref))return out(200,{received:true,reconciliation:"review"});
 const rec=await fetch(base+"/rest/v1/rpc/erp_recurrente_conciliar_inicial",{method:"POST",headers:{apikey:key,Authorization:"Bearer "+key,"Content-Type":"application/json"},body:JSON.stringify({p_mensaje:id,p_intent:intent,p_referencia:ref,p_checkout:checkoutId,p_precio:price,p_importe:amount,p_moneda:currency}),signal:AbortSignal.timeout(8000)});
 if(!rec.ok)return out(503,{error:"reconciliation unavailable"});
 const result=await rec.json();
 if(result==="confirmado"||result==="duplicado"){
 const external=ident(c.payment?.paymentable?.id);
 if(i.subscription?.id!=null&&i.subscription.id!==external)return out(200,{received:true,reconciliation:result,activation:"review"});
 if(c.payment?.paymentable?.type!=="Subscription"||!external?.startsWith("su_"))return out(503,{received:true,error:"subscription not yet available"});
 const sr=await get("subscriptions/"+encodeURIComponent(external));
 if(!sr.ok)return out(503,{error:"subscription verification unavailable"});
 const s=await sr.json();
 if(s.id!==external||s.checkout?.id!==checkoutId||s.status!=="active"||s.test_clock_id!=null||s.cancel_at_period_end===true||s.ended_at!=null||(Array.isArray(s.items)&&(s.items.length!==1||s.items[0].price_id!==price||s.items[0].quantity!==1))||typeof s.subscriber?.email!=="string"||!Number.isFinite(Date.parse(s.current_period_start))||!Number.isFinite(Date.parse(s.current_period_end)))return out(200,{received:true,reconciliation:result,activation:"review"});
 const vr=await fetch(base+"/rest/v1/rpc/erp_recurrente_vincular_periodo_inicial",{method:"POST",headers:{apikey:key,Authorization:"Bearer "+key,"Content-Type":"application/json"},body:JSON.stringify({p_ref:ref,p_checkout:checkoutId,p_externa:external,p_inicio:s.current_period_start,p_fin:s.current_period_end,p_precio:price,p_email:s.subscriber.email}),signal:AbortSignal.timeout(8000)});
 if(!vr.ok)return out(503,{error:"subscription link unavailable"});
 if(await vr.json()!==true)return out(200,{received:true,reconciliation:result,activation:"review"});
 const ar=await fetch(base+"/rest/v1/rpc/erp_recurrente_procesar_activacion",{method:"POST",headers:{apikey:key,Authorization:"Bearer "+key,"Content-Type":"application/json"},body:JSON.stringify({p_ref:ref}),signal:AbortSignal.timeout(8000)});
 if(!ar.ok)return out(503,{error:"activation processing unavailable"});
 return out(200,{received:true,duplicate,reconciliation:result,activation:await ar.json()});
 }
 return out(200,{received:true,duplicate,reconciliation:result});
 }catch{return out(503,{error:"storage unavailable"});}
});