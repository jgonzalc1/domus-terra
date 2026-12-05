'use strict';
const {create}=require('../../assets/legacy-tenant-bridge.js'),{readFileSync}=require('node:fs'),path=require('node:path'),vm=require('node:vm'),test=require('node:test'),assert=require('node:assert/strict');
const html=readFileSync(process.env.DT_STAGE_HTML||path.resolve(__dirname,'../../index.html'),'utf8');
const helpers=html.match(/let _sbClient = null;[\s\S]*?let _sbConnected = false;/)[0];
const A='10000000-0000-4000-8000-000000000001',B='10000000-0000-4000-8000-000000000002',U='20000000-0000-4000-8000-000000000001',V='20000000-0000-4000-8000-000000000002';
function storage(){const m=new Map();return {get length(){return m.size},key:i=>Array.from(m.keys())[i]??null,getItem:k=>m.get(k)??null,setItem:(k,v)=>m.set(k,String(v)),removeItem:k=>m.delete(k)};}
function harness({members=[A],permitted=members,saved=null,identityMismatch=false,url='https://yiulhfouvwdlmtpfckhs.supabase.co',enabled=true,version=1}={}){
 const local=storage(),sessionStorage=storage(),bridge=create(local),nodes=new Map(),calls=[];
 if(saved)sessionStorage.setItem('domus-stage-selected-company-v1',JSON.stringify(saved));
 const document={getElementById(id){if(!nodes.has(id))nodes.set(id,{style:{},children:[],replaceChildren(){this.children=[]},append(x){this.children.push(x)}});return nodes.get(id)},createElement(){return {}}};
 let reloads=0;
 const client={async rpc(name,args){calls.push([name,args]);return {data:members.map(empresa_id=>({empresa_id,rol:'admin'}))}},schema(s){assert.equal(s,'erp_multi');return {async rpc(name,{p_empresa}){calls.push([name,p_empresa]);return {data:permitted.includes(p_empresa)}}}},from(table){assert.equal(table,'identidad_empresa');return {select(){return this},eq(k,e){this.empresa=e;return this},async maybeSingle(){return {data:{empresa_id:identityMismatch?B:this.empresa,datos:{nombreEmpresa:this.empresa===A?'Alfa':'Beta'}}}}}}};
 const context=vm.createContext({URL,SUPABASE_URL:url,SUPABASE_KEY:'a'.repeat(40),window:{DOMUS_TERRA_STAGE:{enabled}},erpTenantBridge:bridge,erpLocalStorage:bridge.storage,sessionStorage,document,Location:{},location:{reload(){reloads++}},erpAuthGeneration:version,erpSecurityRecordActivity(){},client,console});
 vm.runInContext(helpers+'\n_sbClient=client;',context);
 return {context,bridge,nodes,calls,sessionStorage,get reloads(){return reloads},run:expr=>vm.runInContext(expr,context)};
}
test('ERP acepta exclusivamente host de pruebas habilitado',()=>{assert.equal(harness().run('erpTenantStageReady()'),true);assert.equal(harness({url:'https://fzbevtsxdqzskqfqanyi.supabase.co'}).run('erpTenantStageReady()'),false);assert.equal(harness({url:'https://otro.supabase.co'}).run('erpTenantStageReady()'),false);assert.equal(harness({enabled:false}).run('erpTenantStageReady()'),false);});
test('ERP selecciona automáticamente una única empresa autorizada',async()=>{const x=harness();assert.equal(await x.run("erpTenantEnsureCompany('"+U+"',1)"),true);assert.equal(x.bridge.current().empresa,A)});
test('ERP exige selector si existen dos empresas',async()=>{const x=harness({members:[A,B]});assert.equal(await x.run("erpTenantEnsureCompany('"+U+"',1)"),false);assert.equal(x.bridge.current(),null);assert.deepEqual(x.nodes.get('erp-tenant-select').children.map(c=>c.value),[A,B]);});
test('ERP no hereda empresa guardada por otro usuario',async()=>{const x=harness({members:[A,B],saved:{actor:V,empresa:B}});assert.equal(await x.run("erpTenantEnsureCompany('"+U+"',1)"),false);assert.equal(x.bridge.current(),null);});
test('ERP ignora membresía no autorizada por servidor',async()=>{const x=harness({members:[A,B],permitted:[A]});assert.equal(await x.run("erpTenantEnsureCompany('"+U+"',1)"),true);assert.equal(x.bridge.current().empresa,A);});
test('ERP rechaza identidad de otra empresa',async()=>{const x=harness({identityMismatch:true});await assert.rejects(x.run("erpTenantEnsureCompany('"+U+"',1)"));assert.equal(x.bridge.current(),null);});
test('ERP descarta selección si sesión cambió',async()=>{const x=harness({version:2});assert.equal(await x.run("erpTenantEnsureCompany('"+U+"',1)"),false);assert.equal(x.bridge.current(),null);});
test('ERP revalida membresía existente al renovar sesión',async()=>{const x=harness({permitted:[]});x.bridge.bind(U,A);await assert.rejects(x.run("erpTenantEnsureCompany('"+U+"',1)"));});
