'use strict';
const {createClient}=require('@supabase/supabase-js'),{create}=require('../../assets/legacy-tenant-bridge.js'),vm=require('node:vm'),assert=require('node:assert/strict'),fs=require('node:fs');
const path=require('node:path'),dir=path.resolve(process.env.DT_QA_DIR||'.stage-multiempresa');const c=JSON.parse(fs.readFileSync(path.join(dir,'config.json'))),s=JSON.parse(fs.readFileSync(path.join(dir,'sessions.json'))),helper=fs.readFileSync(path.resolve(__dirname,'../../index.html'),'utf8').match(/let _sbClient = null;[\s\S]*?let _sbConnected = false;/)[0];if(c.url!=='https://yiulhfouvwdlmtpfckhs.supabase.co')throw Error('Solo proyecto QA');
const A='10000000-0000-4000-8000-000000000001',B='10000000-0000-4000-8000-000000000002';
let count=0;function ok(msg,val){assert.ok(val,msg);console.log('OK '+msg);count++}
function storage(){const m=new Map;return {get length(){return m.size},key:i=>Array.from(m.keys())[i]??null,getItem:k=>m.get(k)??null,setItem:(k,v)=>m.set(k,String(v)),removeItem:k=>m.delete(k)}}
function setup(user,local=storage(),session=storage()){
 const client=createClient(c.url,c.key,{auth:{persistSession:false,autoRefreshToken:false,detectSessionInUrl:false},global:{headers:{Authorization:'Bearer '+user.a2}}});
 const bridge=create(local),nodes=new Map();let reloads=0;
 const document={getElementById(id){if(!nodes.has(id))nodes.set(id,{style:{},children:[],replaceChildren(){this.children=[]},append(x){this.children.push(x)}});return nodes.get(id)},createElement(){return {}}}
 const ctx=vm.createContext({URL,SUPABASE_URL:c.url,SUPABASE_KEY:c.key,window:{DOMUS_TERRA_STAGE:{enabled:true}},erpTenantBridge:bridge,erpLocalStorage:bridge.storage,sessionStorage:session,document,location:{reload(){reloads++}},erpAuthGeneration:1,erpSecurityRecordActivity(){},client,console});
 vm.runInContext(helper+'\n_sbClient=client;',ctx);
 return {client,bridge,nodes,local,session,ctx,get reloads(){return reloads},run:x=>vm.runInContext(x,ctx),async select(){return this.run("erpTenantEnsureCompany('"+user.uid+"',1)")}}
}
async function checkOne(label,company,amount){
 const a=setup(s[label]);ok(label+' selector ERP real',await a.select()===true&&a.bridge.current().empresa===company);
 const q=await a.bridge.from(a.client,'cotizaciones').select('empresa_id,id,total_total').eq('id','QA-LIVE-QUOTE').single();
 ok(label+' SDK + puente consulta cotización',!q.error&&q.data.empresa_id===company&&q.data.total_total===amount);
 const d=await a.bridge.from(a.client,'diario_partidas').select('empresa_id,monto').eq('asiento_id','QA-LIVE-JOURNAL');
 ok(label+' SDK + puente diario',!d.error&&d.data.length===2&&d.data.every(x=>x.empresa_id===company&&x.monto===amount));
 a.bridge.storage.setItem('dt_cotizaciones',JSON.stringify(q.data));
 ok(label+' caché propia',JSON.parse(a.bridge.storage.getItem('dt_cotizaciones')).total_total===amount);
 return a;
}
(async()=>{
 const [a,b]=await Promise.all([checkOne('qa-alfa',A,100),checkOne('qa-beta',B,200)]);
 const local=storage(),ses=storage(),u=setup(s['qa-ambas'],local,ses);
 ok('ERP muestra selector doble con membresías de API real',await u.select()===false&&u.nodes.get('erp-tenant-select').children.length===2);
 u.nodes.get('erp-tenant-select').value=A;u.run('erpConfirmarEmpresa()');ok('ERP requiere recarga al seleccionar Alfa',u.reloads===1);
 const x=setup(s['qa-ambas'],local,ses);ok('ERP recarga Alfa',await x.select()===true&&x.bridge.current().empresa===A);
 const ar=await x.bridge.from(x.client,'cotizaciones').select('empresa_id,total_total').single();ok('Doble membresía activa Alfa por filtro real',!ar.error&&ar.data.total_total===100);
 x.bridge.storage.setItem('dt_cotizaciones',JSON.stringify(ar.data));x.bridge.lock();
 await assert.rejects(async()=>x.bridge.from(x.client,'cotizaciones').select('*'));count++;console.log('OK contexto Alfa bloqueado tras cambio');
 ses.setItem('domus-stage-selected-company-v1',JSON.stringify({actor:s['qa-ambas'].uid,empresa:B}));
 const y=setup(s['qa-ambas'],local,ses);ok('ERP contexto Beta nuevo documento',await y.select()===true&&y.bridge.current().empresa===B);
 ok('ERP no reutiliza caché Alfa',y.bridge.storage.getItem('dt_cotizaciones')===null);
 const br=await y.bridge.from(y.client,'cotizaciones').select('empresa_id,total_total').single();ok('Doble membresía activa Beta por filtro real',!br.error&&br.data.total_total===200);
 y.bridge.storage.setItem('dt_cotizaciones',JSON.stringify(br.data));
 const z=setup(s['qa-ambas'],local,storage());z.bridge.bind(s['qa-ambas'].uid,A);ok('Caché Alfa conservó importe de su empresa',JSON.parse(z.bridge.storage.getItem('dt_cotizaciones')).total_total===100);
 console.log('TOTAL '+count);fs.writeFileSync(path.join(dir,'sdk-results.json'),JSON.stringify({count}));
})().catch(e=>{console.error(e.name+': '+e.message);process.exit(1)});
