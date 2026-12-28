'use strict';
// Comprobaciones estáticas y de lógica de la prueba gratuita en Superadministración, activación, ERP y correo.
const fs=require('fs'),path=require('path'),vm=require('vm'),assert=require('assert');
const read=f=>fs.readFileSync(path.join(__dirname,'..',f),'utf8');
const admin=read('assets/superadmin.js'),adminHtml=read('superadmin.html'),act=read('assets/activar-cliente.js'),actHtml=read('activar-cliente.html'),erp=read('index.html'),fn=read('supabase/functions/erp-invitar-cliente/index.ts');
// Superadministración: todo pasa por funciones del servidor y por el código del autenticador.
for(const s of ['erp_admin_crear_prueba','erp_admin_pruebas','erp_admin_prorrogar_prueba'])assert(admin.includes(s),s);
for(const id of ['trials','add-trial','trial-table','trial-metrics'])assert(adminHtml.includes('id="'+id+'"'),id);
assert(/function openTrial\(\)[^\n]*openCustom\(/.test(admin)&&/function openExtend\(x\)[^\n]*openCustom\(/.test(admin),'crear y prorrogar exigen confirmación con autenticador');
assert(admin.includes("x.estado==='prueba'&&s.trials.some"),'no se ofrece Renovar para pruebas');
// Activación: captcha en el ingreso y sin decidir fechas en el navegador.
assert(act.includes('options:{captchaToken}')&&actHtml.includes('frame-src https://challenges.cloudflare.com'),'ingreso con captcha');
assert(act.includes("rpc('erp_prueba_activar',{p_id:t.id})"),'activa con la función del servidor');
assert(!/innerHTML/.test(act),'sin innerHTML');
// Correo: el de prueba no habla de pagos.
const correo=fn.slice(fn.indexOf('async function correoPrueba'),fn.indexOf('Deno.serve(async'));
assert(/Sin costo, sin tarjeta y sin renovación automática/.test(correo)&&!/Recurrente|pagues|pagar/.test(correo),'correo sin cobro');
assert(fn.includes('enlace.startsWith(URL+"/auth/v1/verify?")'),'valida el enlace de activación');
// ERP: bloqueo al vencer, antes de cargar datos de la empresa.
const a=erp.indexOf('if(erpTrialBlock())return false;'),h=erp.indexOf('await erpTenantHydrate(user.data.user.id,version);');
assert(a>0&&h>a,'el bloqueo ocurre antes de cargar datos');
const src=erp.slice(erp.indexOf('function erpTrialDate('),erp.indexOf('function erpPlanBasic('));
const mk=()=>({hidden:true,textContent:'',style:{},children:[],classes:new Set(),focus(){},append(n){this.children.push(n)},replaceChildren(){this.children=[]},classList:{toggle(){}}});
const nodes={},ctx={document:{getElementById:i=>nodes[i]||=mk(),createElement:()=>mk()},plan:null,_sbConnected:true,erpTenantChoices:[{}],locked:0,erpAuthProgress(){},authMostrarError(){},erpPlanContext:{},erpTenantBridge:{lock(){ctx.locked++}},actualizarIndicadorConexion(){},sessionStorage:{removeItem(){}},location:{reload(){}}};
ctx.erpPlanData=()=>ctx.plan;vm.createContext(ctx);vm.runInContext(src,ctx);
ctx.plan={prueba:null};ctx.erpTrialRender();assert.strictEqual(nodes['erp-trial-banner'].hidden,true);assert.strictEqual(ctx.erpTrialBlock(),false);assert.strictEqual(ctx._sbConnected,true);
const p={inicio:'2026-12-28T18:00:00Z',fin:'2027-01-28T05:59:59Z',dias_restantes:30,vencida:false};
ctx.plan={prueba:p};ctx.erpTrialRender();const t=nodes['erp-trial-banner'].children.map(x=>x.textContent).join('|');
assert(/quedan 30 días/.test(t)&&/28 de diciembre de 2026/.test(t)&&/27 de enero de 2027/.test(t),t);assert.strictEqual(ctx.erpTrialBlock(),false);
assert.strictEqual(ctx.erpTrialDays({dias_restantes:1}),'queda 1 día');assert.strictEqual(ctx.erpTrialDays({dias_restantes:0}),'vence hoy');
ctx.plan={prueba:{...p,dias_restantes:0,vencida:true}};assert.strictEqual(ctx.erpTrialBlock(),true);
assert(ctx._sbConnected===false&&ctx.locked===1&&nodes['erp-trial-ended'].hidden===false,'vencida: bloquea');
console.log('pruebas-gratuitas-interfaz: OK');
