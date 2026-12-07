// Ejecución: node tests/welcome-ui.test.cjs [ruta/index.html]
// Pruebas de lógica de interfaz con DOM y RPC simulados; no prueban Supabase ni dispositivos reales.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const html = fs.readFileSync(process.argv[2] || 'index.html','utf8');
const start=html.indexOf('function dtWelcomeScope(){'), end=html.indexOf('function erpSubscriptionRender(){',start);
assert(start >= 0 && end > start, 'No se encontró el bloque del asistente');
const original=html.slice(start,end);
const helpStart=html.indexOf('function dtHelpRender(){'), helpEnd=html.indexOf('function dtWelcomeScope(){',helpStart);
assert(helpStart>=0&&helpEnd>helpStart,'No se encontró el Centro de ayuda');
const helpSource=html.slice(helpStart,helpEnd);
assert(original.includes('const DT_WELCOME_CLOUD=false;'), 'La nube no debe estar activa en esta rama de QA');
class Element{
 constructor(tag){this.tag=tag;this.children=[];this.checked=false;this.disabled=false;this.textContent='';this.style={};this.value='';}
 get childElementCount(){return this.children.length;}
 append(...args){this.children.push(...args);}
 replaceChildren(){this.children=[];}
}
function fixture(cloud,advanced=false){
 const roots=Object.fromEntries(['dt-welcome-steps','dt-welcome-status','dt-welcome-progress','dt-help-results','dt-help-search'].map(k=>[k,new Element('root')]));
 const memory=new Map(), queue=[], calls=[];
 let tenant={actor:'actor-a',empresa:'empresa-a'};
 let plan={plan:'basico',vigente:true,fin:'2099-01-01'};
 const ctx=vm.createContext({
  document:{getElementById:id=>roots[id],createElement:t=>new Element(t),createTextNode:t=>t},
  erpTenantBridge:{current:()=>tenant},erpPlanData:()=>plan,erpAuthGeneration:1,
  erpPlanCanView:v=>advanced||['configuracion','clientes','crm','ingresos','gastos','contabilidad'].includes(v),
  erpPlanBankSetupAllowed:()=>false,erpPlanCanModule:()=>advanced,
  localStorage:{getItem:k=>memory.get(k)||null,setItem:(k,v)=>memory.set(k,v),removeItem:k=>memory.delete(k)},
  confirm:()=>true,mostrarToast:()=>{},showView:()=>{},showCfgTab:()=>{},erpPlanContaTab:()=>true,
  _sbClient:{rpc:(name,args)=>{calls.push({name,args});return new Promise(resolve=>queue.push({args,resolve}));}}
 });
 vm.runInContext(helpSource,ctx);
 vm.runInContext(cloud?original.replace('const DT_WELCOME_CLOUD=false;','const DT_WELCOME_CLOUD=true;'):original,ctx);
 return {roots,calls,queue,memory,ctx,run:code=>vm.runInContext(code,ctx),
  change:(actor,empresa)=>{tenant={actor,empresa};ctx.erpAuthGeneration++;},
  expire:()=>{plan={...plan,vigente:false};},
  box:()=>roots['dt-welcome-steps'].children[0].children[1].children[1].children[0],
  status:()=>roots['dt-welcome-status'].textContent};
}
const tick=()=>new Promise(r=>setImmediate(r));
const reply=(req,items,empresa=req.args.p_empresa)=>req.resolve({data:{empresa_id:empresa,revisados:items},error:null});
async function main(){
 const local=fixture(false);
 local.run('dtWelcomeRefresh()');
 assert.match(local.status(),/^0 de /);
 local.box().checked=true;local.box().onchange();
 assert.match(local.status(),/^1 de /);
 local.run('dtWelcomeRefresh()');assert.equal(local.box().checked,true);
 local.change('actor-a','empresa-b');local.run('dtWelcomeRefresh()');assert.equal(local.box().checked,false);
 local.change('actor-b','empresa-a');local.run('dtWelcomeRefresh()');assert.equal(local.box().checked,false);
 local.change('actor-a','empresa-a');local.run('dtWelcomeRefresh()');assert.equal(local.box().checked,true);
 local.run('dtWelcomeReset()');assert.equal(local.box().checked,false);
 assert.equal(local.calls.length,0);
 console.log('OK 1: modo local, recuperación, usuario/empresa y reinicio; cero RPC');
 const f=fixture(true);
 f.run('dtWelcomeRefresh()');assert.equal(f.box().disabled,true);
 assert.equal(f.calls[0].name,'erp_inicio_guiado');
 reply(f.queue.shift(),['empresa']);await tick();
 assert.equal(f.box().checked,true);assert.equal(f.box().disabled,false);
 const stale=f.box();
 f.box().checked=false;f.box().onchange();
 assert.equal(f.calls.at(-1).args.p_paso,'empresa');assert.equal(f.calls.at(-1).args.p_revisado,false);
 assert.equal(f.box().disabled,true);
 reply(f.queue.shift(),[]);await tick();assert.equal(f.box().checked,false);
 f.box().checked=true;f.box().onchange();
 assert.equal(f.calls.at(-1).args.p_revisado,true);
 reply(f.queue.shift(),['empresa']);await tick();assert.equal(f.box().checked,true);
 f.run('dtWelcomeReset()');assert.equal(f.calls.at(-1).args.p_reiniciar,true);
 reply(f.queue.shift(),[]);await tick();assert.equal(f.box().checked,false);
 console.log('OK 2: RPC simulado, recuperar, marcar, desmarcar y reiniciar');
 f.run('dtWelcomeRefresh()');const old=f.queue.shift();
 f.change('actor-b','empresa-b');f.run('dtWelcomeRefresh()');const current=f.queue.shift();
 reply(current,[]);await tick();reply(old,['empresa']);await tick();
 assert.equal(f.box().checked,false);
 const before=f.calls.length;stale.checked=true;stale.onchange();assert.equal(f.calls.length,before);
 console.log('OK 3: resultado tardío de otra sesión y evento obsoleto ignorados');
 f.run('dtWelcomeRefresh()');reply(f.queue.shift(),['empresa'],'empresa-ajena');await tick();
 assert.match(f.status(),/No se pudo consultar/);assert.equal(f.box().disabled,true);
 f.run('dtWelcomeRefresh()');f.queue.shift().resolve({error:{message:'denegado'}});await tick();
 assert.match(f.status(),/No se pudo consultar/);assert.equal(f.box().disabled,true);
 f.run('dtWelcomeRefresh()');reply(f.queue.shift(),['empresa']);await tick();assert.equal(f.box().checked,true);
 console.log('OK 4: empresa incorrecta y error RPC bloquean edición; reintento recupera');
 f.expire();f.run('dtWelcomeRefresh()');assert.match(f.status(),/no verificado/);assert.equal(f.roots['dt-welcome-steps'].children.length,0);
 console.log('OK 5: plan no vigente no muestra pasos');
 const links=f=>f.roots['dt-help-results'].children.flatMap(a=>a.children.filter(x=>x.tag==='a').map(x=>x.href));
 const basic=fixture(false);basic.run('dtHelpRender()');
 assert(links(basic).includes('manuales/clientes.html'));
 assert(links(basic).includes('manuales/cotizaciones.html'));
 assert(!links(basic).includes('manuales/nomina.html'));
 assert(!links(basic).includes('manuales/compras-inventario.html'));
 const advanced=fixture(false,true);advanced.run('dtHelpRender()');
 for(const path of ['nomina.html','compras-inventario.html','bancos-saldos.html','proyectos-activos.html'])assert(links(advanced).includes('manuales/'+path),path);
 advanced.roots['dt-help-search'].value='clientes';advanced.run('dtHelpRender()');
 assert(links(advanced).includes('manuales/clientes.html'));
 assert(!links(advanced).includes('manuales/nomina.html'));
 advanced.expire();advanced.run('dtHelpRender()');assert.equal(links(advanced).length,0);
 console.log('OK 6: enlaces del Centro de ayuda, búsqueda y filtro de módulos según permisos simulados');
}
main().catch(e=>{console.error(e);process.exitCode=1;});
