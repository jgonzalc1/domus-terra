import test from 'node:test';
import assert from 'node:assert/strict';
import {createTenantContext} from '../../src/multiempresa/tenant-context.mjs';
const A='10000000-0000-4000-8000-000000000001',B='10000000-0000-4000-8000-000000000002',U='20000000-0000-4000-8000-000000000001',V='20000000-0000-4000-8000-000000000002';
const verified=({actor,empresa})=>({actor,empresa,aal:'aal2',role:'admin',enabled:true});
function setup(opts={}){
  const data=new Map([['dt_clientes','legacy']]),calls=[];
  const storage={getItem:k=>data.get(k)??null,setItem:(k,v)=>data.set(k,v),removeItem:k=>data.delete(k)};
  const transport={read:async q=>{calls.push(q);return [{empresa_id:q.empresa_id,id:'CLI-1'}];}};
  const ctx=createTenantContext({verify:async q=>verified(q),storage,transport,...opts});return {ctx,data,calls};
}
test('No consulta sin empresa',async()=>{const {ctx}=setup();await assert.rejects(ctx.read('clientes'));});
test('MFA obligatorio',async()=>{const {ctx}=setup({verify:async q=>({...verified(q),aal:'aal1'})});await assert.rejects(ctx.select(U,A));assert.equal(ctx.current(),null);});
test('Rol deshabilitado',async()=>{const {ctx}=setup({verify:async q=>({...verified(q),enabled:false})});await assert.rejects(ctx.select(U,A));});
test('Verificación debe coincidir con la empresa solicitada',async()=>{const {ctx}=setup({verify:async q=>({...verified(q),empresa:B})});await assert.rejects(ctx.select(U,A));});
test('Caché aislada entre empresas',async()=>{const {ctx,data}=setup();await ctx.select(U,A);ctx.cacheWrite('clientes',[{id:'A'}]);await ctx.select(U,B);assert.equal(ctx.cacheRead('clientes'),null);ctx.cacheWrite('clientes',[{id:'B'}]);await ctx.select(U,A);assert.deepEqual(ctx.cacheRead('clientes'),[{id:'A'}]);assert.equal(data.get('dt_clientes'),'legacy');});
test('Caché aislada entre usuarios de la misma empresa',async()=>{const {ctx}=setup();await ctx.select(U,A);ctx.cacheWrite('clientes',['A']);await ctx.select(V,A);assert.equal(ctx.cacheRead('clientes'),null);});
test('Elimina únicamente clave del contexto',async()=>{const {ctx,data}=setup();await ctx.select(U,A);ctx.cacheWrite('clientes',[1]);await ctx.select(U,B);ctx.cacheWrite('clientes',[2]);ctx.cacheRemove('clientes');await ctx.select(U,A);assert.deepEqual(ctx.cacheRead('clientes'),[1]);assert.equal(data.get('dt_clientes'),'legacy');});
test('Consulta obliga filtro de empresa y esquema',async()=>{const {ctx,calls}=setup();await ctx.select(U,A);await ctx.read('clientes');assert.deepEqual(calls,[{schema:'erp_multi',table:'clientes',empresa_id:A}]);});
test('Bloquea tabla ajena al catálogo',async()=>{const {ctx}=setup();await ctx.select(U,A);await assert.rejects(ctx.read('membresias'));});
test('Rechaza respuesta que mezcla empresas',async()=>{const {ctx}=setup({transport:{read:async()=>[{empresa_id:B}]}});await ctx.select(U,A);await assert.rejects(ctx.read('clientes'));});
test('Descarta respuesta retrasada al cambiar empresa',async()=>{let resolve;const {ctx}=setup({transport:{read:()=>new Promise(r=>resolve=r)}});await ctx.select(U,A);const pending=ctx.read('clientes');await ctx.select(U,B);resolve([{empresa_id:A}]);await assert.rejects(pending);});
test('Descarta verificación de selección antigua',async()=>{let resolve;const {ctx}=setup({verify:q=>q.empresa===A?new Promise(r=>resolve=()=>r(verified(q))):Promise.resolve(verified(q))});const first=ctx.select(U,A);await ctx.select(U,B);resolve();await assert.rejects(first);assert.equal(ctx.current().empresa,B);});
test('Logout invalida contexto y caché queda inaccesible',async()=>{const {ctx}=setup();await ctx.select(U,A);ctx.clear();assert.throws(()=>ctx.cacheRead('clientes'));});
