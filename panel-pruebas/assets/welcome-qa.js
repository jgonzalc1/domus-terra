'use strict';
(() => {
const $=id=>document.getElementById(id);
const config=window.DOMUS_TERRA_STAGE, endpoint='https://yiulhfouvwdlmtpfckhs.supabase.co';
let _sbClient=null, erpAuthGeneration=0, selected=null, plan=null, actor=null, choices=[], factor=null, authBusy=false;
const erpTenantBridge={current:()=>selected};
const erpPlanData=()=>plan;
const ERP_PLAN_VIEWS={"clientes":["crm","cotizaciones"],"crm":["crm"],"proveedores":["compras","gastos"],"ordenes-compra":["compras"],"inventario":["inventario"],"proyectos":["proyectos"],"contabilidad":["contabilidad"],"bancos":["bancos"],"activos-fijos":["activos_fijos"],"presupuesto-contable":["presupuesto_contable"],"cxc":["cxc"],"cxp":["cxp"],"ingresos":["ingresos"],"gastos":["gastos"],"conectores":["configuracion"],"presupuestos":["presupuestos_construccion"],"materiales":["inventario","proyectos"],"seguimiento":["crm"],"nomina":["rrhh"],"retenciones":["contabilidad"]};

const erpPlanCanModule=mod=>!!(plan?.vigente&&Date.parse(plan.fin)>Date.now()&&plan.modulos.includes(mod));
const erpPlanCanView=id=>id==='dashboard'||id==='configuracion'||(Object.hasOwn(ERP_PLAN_VIEWS,id)&&ERP_PLAN_VIEWS[id].some(erpPlanCanModule));
const erpPlanBankSetupAllowed=()=>!erpPlanCanModule('bancos')&&(erpPlanCanModule('gastos')||erpPlanCanModule('ingresos'));
const erpPlanContaTab=()=>false;
function showView(){} function showCfgTab(){} // Navegación de negocio deliberadamente no disponible.
function mostrarToast(msg){$('message').textContent=msg;}
function dtWelcomeScope(){
 const sc=erpTenantBridge.current(),d=erpPlanData();
 return sc?.actor&&sc?.empresa&&d?.vigente&&Date.parse(d.fin)>Date.now()?{key:'dt-welcome-v1:'+sc.empresa+':'+sc.actor,plan:d.plan,empresa:sc.empresa,version:erpAuthGeneration}:null;
}
function dtWelcomeSteps(){
 const base=[
 ['empresa','Identidad empresarial','Revisa nombre comercial, razón social, NIT y logo. Guarda los cambios en la configuración.','configuracion','empresa'],
 ['contacto','Contacto y moneda','Confirma dirección, correo, teléfono y moneda de operación.','configuracion','contacto'],
 ['seguridad','Seguridad de tu cuenta','Revisa las opciones de tu perfil y protege tu contraseña y autenticador.','configuracion','perfil'],
 ['respaldo','Sincronización y respaldo','Consulta el estado de guardado y revisa cómo conservar una copia independiente.','configuracion','respaldo']
 ];
 if(erpPlanCanView('contabilidad'))base.splice(2,0,['fiscal','Fiscal y contabilidad','Revisa el régimen fiscal y los parámetros contables con tu contador antes de registrar operaciones.','configuracion','fiscal'],['catalogo','Catálogo contable','Revisa las cuentas y su clasificación antes de registrar movimientos.','contabilidad','cuentas']);
 if(erpPlanCanView('bancos'))base.push(['bancos','Cuentas bancarias','Configura las cuentas y verifica sus saldos iniciales.','bancos']);
 else if(erpPlanBankSetupAllowed())base.push(['banco-base','Cuenta de cobros y pagos','Si la necesitas, configura la cuenta bancaria de soporte en Empresa.','configuracion','empresa']);
 for(const [key,title,desc,view] of [
 ['clientes','Clientes','Registra tus primeros clientes.','clientes'],
 ['crm','Gestión comercial','Organiza oportunidades y revisa el flujo comercial.','crm'],
 ['ingresos','Ingresos','Revisa el registro de ingresos antes de iniciar operaciones.','ingresos'],
 ['gastos','Gastos','Revisa el registro de gastos y sus categorías.','gastos'],
 ['proveedores','Proveedores','Configura tus proveedores.','proveedores'],
 ['compras','Compras','Revisa las órdenes de compra.','ordenes-compra'],
 ['inventario','Inventario','Revisa artículos, unidades y existencias.','inventario'],
 ['proyectos','Proyectos','Configura los proyectos que correspondan a tu actividad.','proyectos'],
 ['activos','Activos fijos','Revisa el registro de activos y depreciación.','activos-fijos'],
 ['cxc','Cuentas por cobrar','Revisa tus saldos y documentos pendientes.','cxc'],
 ['cxp','Cuentas por pagar','Revisa tus obligaciones y vencimientos.','cxp']
 ])if(erpPlanCanView(view))base.push([key,title,desc,view]);
 if(erpPlanCanModule('rrhh'))base.push(['nomina','Nómina y planilla','Revisa los parámetros laborales y solicita la validación de tu responsable de nómina.','configuracion','nomina']);
 return base;
}
// Cloud checklist is separate from business data. Enable only after coordinated release.
const DT_WELCOME_CLOUD=true;
var dtWelcomeState=null,dtWelcomeRequest=0;
function dtWelcomeRead(scope){
 if(DT_WELCOME_CLOUD)return new Set(dtWelcomeState?.key===scope.key&&dtWelcomeState.version===scope.version?dtWelcomeState.items:[]);
 try{const a=JSON.parse(localStorage.getItem(scope.key)||'[]');return new Set(Array.isArray(a)?a.filter(x=>typeof x==='string'):[]);}catch(_){return new Set();}
}
function dtWelcomeSame(sc){const now=dtWelcomeScope();return now?.key===sc.key&&now?.version===sc.version;}
async function dtWelcomeCloud(sc,args={}){
 if(!dtWelcomeSame(sc)||!DT_WELCOME_CLOUD)return;
 const q=++dtWelcomeRequest;
 dtWelcomeState={key:sc.key,version:sc.version,items:[...dtWelcomeRead(sc)],busy:true,ready:false,error:false};dtWelcomeRender();
 try{
  const r=await _sbClient.rpc('erp_inicio_guiado',{p_empresa:sc.empresa,...args});
  if(q!==dtWelcomeRequest||!dtWelcomeSame(sc))return;
  if(r.error||r.data?.empresa_id!==sc.empresa||!Array.isArray(r.data.revisados)||r.data.revisados.some(x=>typeof x!=='string'))throw Error('Respuesta inválida');
  dtWelcomeState={key:sc.key,version:sc.version,items:r.data.revisados,busy:false,ready:true,error:false};
 }catch(_){if(q!==dtWelcomeRequest||!dtWelcomeSame(sc))return;dtWelcomeState={key:sc.key,version:sc.version,items:[],busy:false,ready:false,error:true};}
 dtWelcomeRender();
}
function dtWelcomeOpen(){if(!dtWelcomeScope()){mostrarToast('Verifica tu empresa y plan vigente','error');return;}showView('configuracion');showCfgTab('bienvenida');}
function dtWelcomeRefresh(){const sc=dtWelcomeScope();if(DT_WELCOME_CLOUD&&sc)void dtWelcomeCloud(sc);else dtWelcomeRender();}
function dtWelcomeReset(){const sc=dtWelcomeScope();if(!sc)return;if(DT_WELCOME_CLOUD&&(!dtWelcomeState?.ready||dtWelcomeState.busy))return;if(!confirm('¿Reiniciar únicamente tu lista personal de primeros pasos?'))return;if(DT_WELCOME_CLOUD){void dtWelcomeCloud(sc,{p_reiniciar:true});return;}try{localStorage.removeItem(sc.key);}catch(_){mostrarToast('No se pudo actualizar la lista local','error');return;}dtWelcomeRender();}
function dtWelcomeRender(){
 const root=document.getElementById('dt-welcome-steps'),status=document.getElementById('dt-welcome-status'),bar=document.getElementById('dt-welcome-progress');
 if(!root||!status||!bar)return;root.replaceChildren();const sc=dtWelcomeScope();if(!sc){status.textContent='Empresa o plan no verificado.';bar.max=1;bar.value=0;return;}
 const cloud=DT_WELCOME_CLOUD&&dtWelcomeState?.key===sc.key&&dtWelcomeState.version===sc.version?dtWelcomeState:null;
 const steps=dtWelcomeSteps(),done=dtWelcomeRead(sc);const count=steps.filter(x=>done.has(x[0])).length;bar.max=Math.max(1,steps.length);bar.value=count;
 status.textContent=DT_WELCOME_CLOUD&&!cloud?.ready?(cloud?.error?'No se pudo consultar el progreso. Pulsa Actualizar lista.':'Consultando progreso en la nube…'):count+' de '+steps.length+' pasos revisados'+(count===steps.length?' · Lista completada':'');
 for(const [id,title,desc,view,tab] of steps){
  const row=document.createElement('article');row.className='dt-welcome-step';const info=document.createElement('div'),h=document.createElement('strong'),p=document.createElement('p');h.textContent=title;p.textContent=desc;info.append(h,p);
  const actions=document.createElement('div');actions.className='dt-welcome-actions';const b=document.createElement('button');b.type='button';b.className='btn btn-secondary btn-sm';b.textContent='Abrir';b.onclick=()=>{if(dtWelcomeScope()?.key!==sc.key||!erpPlanCanView(view))return;showView(view);if(view==='configuracion'&&tab)showCfgTab(tab);if(view==='contabilidad'&&tab&&erpPlanContaTab(tab))showContaTab(tab);};
  const label=document.createElement('label'),input=document.createElement('input');input.type='checkbox';input.checked=done.has(id);input.disabled=DT_WELCOME_CLOUD&&!cloud?.ready;input.onchange=()=>{if(!dtWelcomeSame(sc))return;if(DT_WELCOME_CLOUD){if(cloud?.ready)void dtWelcomeCloud(sc,{p_paso:id,p_revisado:input.checked});return;}const next=dtWelcomeRead(sc);if(input.checked)next.add(id);else next.delete(id);try{localStorage.setItem(sc.key,JSON.stringify([...next]));}catch(_){mostrarToast('No se pudo guardar tu lista en este navegador','error');}dtWelcomeRender();};label.append(input,document.createTextNode(' Revisado'));actions.append(b,label);row.append(info,actions);root.append(row);
 }
}

const verifiedNames=new Set(['Empresa Alfa — Pruebas','Empresa Beta — Pruebas']);
function busy(v){authBusy=v;for(const el of document.querySelectorAll('#credentials button,#mfa button,#company'))el.disabled=v;}
function clearScope(){erpAuthGeneration++;dtWelcomeRequest++;dtWelcomeState=null;selected=null;plan=null;dtWelcomeRender();}
function clearSession(msg){clearScope();actor=null;choices=[];factor=null;$('company').replaceChildren();$('checklist').hidden=true;$('credentials').hidden=false;$('mfa').hidden=true;$('logout').hidden=true;$('password').value='';$('code').value='';$('message').textContent=msg||'';}
const checked=async (p,stage='Operación autorizada')=>{
 const r=await p;if(r.error){
  const code=typeof r.error.code==='string'&&/^[A-Za-z0-9_]{1,50}$/.test(r.error.code)?r.error.code:'';
  const detail={invalid_credentials:'Correo o contraseña de pruebas incorrectos.',email_not_confirmed:'La cuenta de pruebas no tiene correo confirmado.',over_request_rate_limit:'Demasiados intentos. Espera antes de volver a ingresar.',mfa_verification_failed:'Código de autenticación incorrecto o vencido.',mfa_challenge_expired:'El desafío de autenticación venció.',42501:'La cuenta o empresa no está autorizada.'}[code]||'No se pudo completar la operación.';
  throw Error(stage+': '+detail+(code?' ('+code+')':''));
 }return r.data;
};
async function selectCompany(){
 const g=++erpAuthGeneration;dtWelcomeRequest++;dtWelcomeState=null;selected=null;plan=null;dtWelcomeRender();
 const item=choices.find(c=>c.id===$('company').value);if(!item||!actor)return;
 const result=await checked(_sbClient.rpc('erp_plan_contexto',{p_empresa:item.id}),'Plan de la empresa');
 if(g!==erpAuthGeneration)return;
 if(result?.empresa_id!==item.id||result.vigente!==true||!Array.isArray(result.modulos)||!Number.isFinite(Date.parse(result.fin))||Date.parse(result.fin)<=Date.now())throw Error('Plan no vigente o no autorizado.');
 selected={actor,empresa:item.id};plan=result;
 $('plan').textContent='Plan: '+result.plan+' · '+item.name;
 dtWelcomeRefresh();
}
async function openChecklist(){
 const level=await checked(_sbClient.auth.mfa.getAuthenticatorAssuranceLevel(),'Nivel MFA');
 if(level.currentLevel!=='aal2')throw Error('Se requiere segundo factor verificado.');
 const user=await checked(_sbClient.auth.getUser(),'Sesión de usuario');actor=user?.user?.id;
 if(!actor)throw Error('Sesión no autorizada.');
 const list=await checked(_sbClient.rpc('erp_identidad_membresias'),'Empresas autorizadas');
 if(!Array.isArray(list))throw Error('Lista de empresas no disponible.');
 choices=[];
 for(const m of list){
  if(m?.rol!=='admin'||typeof m.empresa_id!=='string'||choices.some(c=>c.id===m.empresa_id))continue;
  const identity=await checked(_sbClient.from('identidad_empresa').select('empresa_id,datos').eq('empresa_id',m.empresa_id).maybeSingle());
  const name=identity?.datos?.nombreEmpresa;
  if(identity?.empresa_id===m.empresa_id&&verifiedNames.has(name))choices.push({id:m.empresa_id,name});
 }
 if(!choices.length)throw Error('La cuenta no tiene una empresa de pruebas autorizada.');
 $('company').replaceChildren();
 for(const c of choices){const o=document.createElement('option');o.value=c.id;o.textContent=c.name;$('company').append(o);}
 $('credentials').hidden=true;$('mfa').hidden=true;$('checklist').hidden=false;$('logout').hidden=false;
 $('message').textContent='MFA verificado. Solo se usa el entorno de pruebas.';
 await selectCompany();
}
async function lock(msg){clearSession(msg);try{await _sbClient?.auth.signOut({scope:'local'});}catch(_){}finally{$('message').textContent=msg||'Sesión cerrada.';}}
$('credentials').addEventListener('submit',async e=>{
 e.preventDefault();if(authBusy||!_sbClient)return;busy(true);$('message').textContent='';
 try{
  await checked(_sbClient.auth.signInWithPassword({email:$('email').value.trim(),password:$('password').value}),'Inicio de sesión');$('password').value='';
  const level=await checked(_sbClient.auth.mfa.getAuthenticatorAssuranceLevel(),'Nivel MFA');
  if(level.currentLevel==='aal2'){await openChecklist();return;}
  const factors=await checked(_sbClient.auth.mfa.listFactors(),'Factores MFA');factor=factors.totp.find(f=>f.status==='verified')?.id;
  if(!factor)throw Error('Usa una cuenta de pruebas con MFA registrado; esta página no registra nuevos factores.');
  $('credentials').hidden=true;$('mfa').hidden=false;$('code').focus();
 }catch(e){await lock(e.message);}finally{busy(false);}
});
$('mfa').addEventListener('submit',async e=>{
 e.preventDefault();if(authBusy||!factor)return;busy(true);
 try{const ch=await checked(_sbClient.auth.mfa.challenge({factorId:factor}),'Desafío MFA');await checked(_sbClient.auth.mfa.verify({factorId:factor,challengeId:ch.id,code:$('code').value}),'Verificación MFA');$('code').value='';await openChecklist();}
 catch(e){$('message').textContent=e.message;$('code').value='';}finally{busy(false);}
});
$('company').addEventListener('change',async()=>{if(authBusy)return;busy(true);try{await selectCompany();}catch(e){clearScope();$('message').textContent=e.message;}finally{busy(false);}});
$('refresh').addEventListener('click',()=>dtWelcomeRefresh());
$('reset').addEventListener('click',()=>dtWelcomeReset());
$('logout').addEventListener('click',()=>{if(!authBusy)void lock('Sesión cerrada.');});
if(config?.enabled===true&&config.url===endpoint&&config.publishableKey?.startsWith('sb_publishable_')&&window.supabase){
 _sbClient=window.supabase.createClient(endpoint,config.publishableKey,{auth:{persistSession:false,autoRefreshToken:true,detectSessionInUrl:false}});
 _sbClient.auth.onAuthStateChange(event=>{if(event==='SIGNED_OUT')clearSession($('message').textContent||'Sesión cerrada.');});
}else{$('message').textContent='Configuración de pruebas inválida. Acceso deshabilitado.';$('credentials').querySelector('button').disabled=true;}
})();
