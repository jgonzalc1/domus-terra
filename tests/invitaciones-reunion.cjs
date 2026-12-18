const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),assert=require('node:assert/strict');
const html=fs.readFileSync(path.resolve(__dirname,'../index.html'),'utf8');
const js=[...html.matchAll(/<script\b(?![^>]*\bsrc\s*=)[^>]*>([\s\S]*?)<\/script>/gi)].map(m=>m[1]).join('\n');
new vm.Script(js);
const dir=path.resolve(__dirname,'../supabase/functions/erp-enviar-reunion');
const fn=fs.readFileSync(path.join(dir,'index.ts'),'utf8');
const sql=fs.readFileSync(path.resolve(__dirname,'../supabase/migrations/20261218202537_invitaciones_reunion.sql'),'utf8');
// Navegador: solo ids y acción; nunca correo ni contenido.
assert.ok(js.includes("functions.invoke('erp-enviar-reunion',{body:{accion,empresa_id:empresa,proyecto_id:proyectoId,reunion_id:reunionId}})"));
assert.ok(js.includes("erpReunionEnviarInvitacion(p.id,r.id,'cancelar')"));
assert.ok(js.includes('márquela como Cancelada primero'));
// No compite con la sincronización automática: espera a que suba el proyecto.
{const i=html.indexOf('async function erpReunionEnviarInvitacion('),f=html.slice(i,html.indexOf('\n}\n',i));
 assert.ok(i>0&&f.includes('await erpReunionEsperarNube()')&&!f.includes('erpSafeSyncAll'));
 const s=html.indexOf('async function erpReunionEsperarNube('),src=html.slice(s,html.indexOf('\n}\n',s)+2);
 let pend=['proyectos'],colas=0,programado=0;
 const ctx=vm.createContext({Date,Promise,setTimeout:(fn)=>{fn();},DB:{_pendingKeys:()=>pend,_queues:{get size(){return colas;}}},erpAutoBusy:false,erpSyncManualBusy:false,erpSyncEnabling:false,erpAutoDebounce:null,
   erpQueueAutoSave:()=>{programado++;pend=[];}});
 vm.runInContext(src,ctx);
 globalThis.__esperar=ctx.erpReunionEsperarNube;globalThis.__prog=()=>programado;}
// Servidor: orígenes cerrados, cuerpo acotado, reserva con sesión antes de service role, sin claves.
assert.ok(fn.includes('ORIGINS.has(origin)')&&fn.includes('raw.length > 512'));
assert.ok(fn.indexOf('erp_reunion_reservar_envio')<fn.indexOf('createClient(url, service'));
assert.ok(fn.includes('erp_documento_cerrar_envio'));
assert.ok(!/re_[A-Za-z0-9]{10,}/.test(fn));
// Base de datos: admin con MFA, límites, solo authenticated.
for(const s of ['erp_multi.es_admin_empresa(p_empresa)',"interval '2 minutes'",'>=30','>=150','grant execute on function public.erp_reunion_reservar_envio(uuid,text,text,text) to authenticated'])assert.ok(sql.includes(s),s);
(async()=>{
  assert.equal(await globalThis.__esperar(5000),true);assert.equal(globalThis.__prog(),1,'programa la sincronización normal');
  const {crearIcs,utcIcs}=await import(path.join(dir,'ics.js'));
  assert.equal(utcIcs('2026-12-20','09:30',0),'20261220T153000Z');
  const base={uid:'reu_1.p@e.erp.domusterra.net',secuencia:0,asunto:'Revisión; planos, fase 2',descripcion:'Línea 1\nLínea 2 '+'ñ'.repeat(80),lugar:'Oficina',fecha:'2026-12-20',hora:'09:30',duracion:90,organizador:{nombre:'Domus Terra',correo:'info@example.com'},asistentes:[{nombre:'Cliente',correo:'c@example.com'}],ahora:new Date('2026-12-18T00:00:00Z')};
  const req=crearIcs({...base,metodo:'REQUEST'});
  assert.ok(req.includes('METHOD:REQUEST')&&req.includes('DTSTART:20261220T153000Z')&&req.includes('DTEND:20261220T170000Z'));
  assert.ok(req.includes('SUMMARY:Revisión\\; planos\\, fase 2'));
  for(const l of req.split('\r\n'))assert.ok(Buffer.byteLength(l)<=75,l);
  const can=crearIcs({...base,metodo:'CANCEL',secuencia:1});
  assert.ok(can.includes('METHOD:CANCEL')&&can.includes('STATUS:CANCELLED')&&can.includes('SEQUENCE:1'));
  { const fn=require('fs').readFileSync(require('path').join(__dirname,'..','supabase/functions/erp-enviar-reunion/index.ts'),'utf8');
    assert.ok(fn.includes('select("datos,logo")')&&fn.includes('content_id: "logo-empresa"')&&fn.includes('cid:logo-empresa'),'logo en línea');
    assert.ok(!/src="data:image/.test(fn),'sin data: en el HTML'); }
  console.log('OK: invitaciones de reunión (cliente, servidor, base de datos e ICS).');
})().catch(e=>{console.error(e);process.exit(1);});
