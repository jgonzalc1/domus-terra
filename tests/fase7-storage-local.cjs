const assert=require('node:assert/strict'),fs=require('node:fs'),vm=require('node:vm');
const {webcrypto}=require('node:crypto');
const api=require('../assets/project-docs.js');
const ID='11111111-1111-4111-8111-111111111111',other='22222222-2222-4222-8222-222222222222',P='proy_test';
const html=fs.readFileSync(require('path').join(__dirname,'../index.html'),'utf8');
const sql=fs.readFileSync(require('path').join(__dirname,'../supabase/manual/fase6-storage-proyectos.sql'),'utf8');
new vm.Script([...html.matchAll(/<script\b(?![^>]*\bsrc\s*=)[^>]*>([\s\S]*?)<\/script>/gi)].map(x=>x[1]).join('\n'));
assert.match(html,/const ERP_PROJECT_DOCS_ACTIVE=false;/);
assert.match(html,/erpProjectDocsReset\(\);\s*if\(tab==='documentos'/);
assert.match(sql,/AS RESTRICTIVE\s+FOR ALL TO authenticated/);
assert.match(sql,/auth.jwt\(\)->>'aal'\)='aal2'/);
assert.match(sql,/FOR DELETE TO authenticated/);
assert.match(sql,/false,6291456/);
assert.equal(api.prefix(ID,P),ID+'/'+P);
assert.throws(()=>api.prefix(ID,'../otro'));
assert.throws(()=>api.checkedFile({name:'script.html',type:'text/html',size:15}));
assert.throws(()=>api.checkedFile({name:'x.pdf',type:'image/jpeg',size:20}));
assert.throws(()=>api.checkedFile({name:'x.pdf',type:'application/pdf',size:api.MAX_FILE+1}));
assert.equal(api.checkedFile({name:'Árbol de Obra.pdf',type:'application/pdf',size:5}).name,'Arbol_de_Obra.pdf');
let actor=ID,levels='aal2',project=P,storage=new Map(),uploads=0,lists=0,downloads=0,flipActor=false;
const client={auth:{mfa:{getAuthenticatorAssuranceLevel:async()=>({data:{currentLevel:levels}})}},
 from:()=>({select(){return this},eq(k,v){this.id=v;return this},maybeSingle(){return Promise.resolve({data:this.id===project?{id:project}:null})}}),
 storage:{from:name=>{assert.equal(name,api.BUCKET);return{
  async upload(key,file,opts){assert.equal(opts.upsert,false);assert.equal(opts.contentType,'application/pdf');uploads++;storage.set(key,file);return {data:{path:key}}},
  async list(path,{limit,offset}){assert.equal(path,ID+'/'+P);lists++;return {data:[...storage.entries()].filter(([k])=>k.startsWith(path+'/')).map(([k,v])=>({name:k.split('/').at(-1),id:k,metadata:{size:v.size},created_at:'2026-12-04'})).slice(offset,offset+limit)}},
  async download(key){downloads++;const data=storage.get(key);if(flipActor)actor=other;return {data,error:!data}}
 }}}};
const store=api.create({client,actor:async()=>actor,cryptoApi:webcrypto});
(async()=>{
 const file=new Blob(['test'],{type:'application/pdf'});Object.defineProperty(file,'name',{value:'QA.pdf'});
 levels='aal1';await assert.rejects(store.upload(P,file),/segundo factor/);assert.equal(uploads,0);
 levels='aal2';await assert.rejects(store.upload('not_cloud',file),/nube/);assert.equal(uploads,0);
 const uploaded=await store.upload(P,file);assert.match(uploaded.key,/--QA.pdf$/);assert.equal(uploads,1);
 const rows=await store.list(P);assert.equal(rows.length,1);assert.equal(rows[0].size,4);assert.equal(rows[0].name,'QA.pdf');
 assert.equal(await (await store.download(P,uploaded.key)).text(),'test');
 await assert.rejects(store.download(P,'../fake'),/Nombre/);
 flipActor=true;await assert.rejects(store.download(P,uploaded.key),/sesión cambió/);flipActor=false;actor=ID;
 const payload=await store.collect(P);assert.equal(payload.files.length,1);assert.equal(payload.files[0].size,4);
 const enc=await api.seal(payload,'password-QA-1234',webcrypto);
 assert.ok(!enc.includes('QA.pdf'));
 const opened=await api.open(enc,'password-QA-1234',webcrypto);assert.deepEqual(opened.summary,{files:1,bytes:4});
 await assert.rejects(api.open(enc,'wrong-password-1234',webcrypto));
 const bad=JSON.parse(enc);bad.ciphertext=(bad.ciphertext[0]==='A'?'B':'A')+bad.ciphertext.slice(1);await assert.rejects(api.open(JSON.stringify(bad),'password-QA-1234',webcrypto));
 payload.files[0].sha256='000';await assert.rejects(api.seal(payload,'password-QA-1234',webcrypto),/huella/);
 console.log('OK: 29 comprobaciones de interfaz desactivada, capa de acceso, carga, listado, descarga, cambio de sesión, tamaño, cifrado, integridad y contraseña.');
})().catch(e=>{console.error(e);process.exitCode=1});
