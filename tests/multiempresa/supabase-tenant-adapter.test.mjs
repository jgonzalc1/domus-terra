import test from 'node:test';
import assert from 'node:assert/strict';
import {createSupabaseTenantAdapter} from '../../src/multiempresa/supabase-tenant-adapter.mjs';
const A='10000000-0000-4000-8000-000000000001',B='10000000-0000-4000-8000-000000000002',U='20000000-0000-4000-8000-000000000001';
function setup(opts={}){
 const calls=[];const result=data=>({data,error:null});
 const state={aal:'aal2',actor:U,allow:[A,B],rows:[{empresa_id:A,id:'1'},{empresa_id:A,id:'2'}],...opts};
 function query(schema,table){const q={schema,table,empresa:null};return {select(){return this;},eq(k,v){q[k]=v;return this;},order(){return this;},async range(from,to){calls.push({...q,from,to});return result(state.rows.slice(from,to+1));},async maybeSingle(){calls.push(q);return result({empresa_id:q.empresa_id,datos:{nombreEmpresa:q.empresa_id===A?'Empresa A':'Empresa B'},logo:null});}}}
 const client={auth:{getUser:async()=>result({user:{id:state.actor}}),mfa:{getAuthenticatorAssuranceLevel:async()=>result({currentLevel:state.aal})}},schema(schema){return {from:table=>query(schema,table),async rpc(name,args){calls.push({schema,name,args});if(name==='es_admin_empresa')return result(state.allow.includes(args.p_empresa));return result(name==='erp_backup_snapshot'?{format:3,empresa_id:args.p_empresa,tables:{}}:[]);}}},from:table=>query('public',table),async rpc(name){calls.push({schema:'public',name});return result([{empresa_id:A,rol:'admin'},{empresa_id:B,rol:'admin'}]);}};
 return {adapter:createSupabaseTenantAdapter(client,{pageSize:2}),calls,state};
}
test('Solo empresas aprobadas en el listado',async()=>{const {adapter}=setup({allow:[A]});assert.deepEqual((await adapter.listCompanies()).companies.map(x=>x.empresa_id),[A]);});
test('Bloquea listado sin MFA',async()=>{const {adapter}=setup({aal:'aal1'});await assert.rejects(adapter.listCompanies());});
test('Verificación rechaza empresa ajena',async()=>{const {adapter}=setup({allow:[A]});await assert.rejects(adapter.verify({actor:U,empresa:B}));});
test('Consulta paginada usa esquema y empresa de forma explícita',async()=>{const {adapter,calls}=setup();const rows=await adapter.read({actor:U,schema:'erp_multi',table:'clientes',empresa_id:A});assert.equal(rows.length,2);assert.deepEqual(calls.filter(c=>c.table).map(c=>[c.schema,c.empresa_id,c.from,c.to]),[['erp_multi',A,0,1],['erp_multi',A,2,3]]);});
test('Consulta bloquea respuesta ajena',async()=>{const {adapter}=setup({rows:[{empresa_id:B,id:'1'}]});await assert.rejects(adapter.read({actor:U,schema:'erp_multi',table:'clientes',empresa_id:A}));});
test('Consulta no usa esquema público para operación',async()=>{const {adapter}=setup();await assert.rejects(adapter.read({actor:U,schema:'public',table:'clientes',empresa_id:A}));});
test('Identidad usa filtro de empresa',async()=>{const {adapter,calls}=setup();assert.equal((await adapter.identity({actor:U,empresa_id:A})).empresa_id,A);assert.equal(calls.find(c=>c.table==='identidad_empresa').empresa_id,A);});
test('Guardado incluye empresa en RPC',async()=>{const {adapter,calls}=setup();await adapter.sync({actor:U,empresa_id:A,table:'clientes',changes:[]});assert.equal(calls.find(c=>c.name==='erp_sync_cas').args.p_empresa,A);});
test('Respaldo incluye empresa en RPC',async()=>{const {adapter,calls}=setup();await adapter.backup({actor:U,empresa_id:B});assert.equal(calls.find(c=>c.name==='erp_backup_snapshot').args.p_empresa,B);});
test('Cambio de sesión invalida guardado',async()=>{const {adapter,state}=setup();state.actor='20000000-0000-4000-8000-000000000002';await assert.rejects(adapter.sync({actor:U,empresa_id:A,table:'clientes',changes:[]}));});
