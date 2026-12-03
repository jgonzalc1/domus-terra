const fs=require('fs'),vm=require('vm'),assert=require('assert/strict'),path=require('path');
const html=fs.readFileSync(process.argv[2]||path.resolve(__dirname,'../index.html'),'utf8');
const src=[...html.matchAll(/<script\b(?![^>]*\bsrc\s*=)[^>]*>([\s\S]*?)<\/script>/gi)].map(m=>m[1]).join('\n');
new vm.Script(src);
const setup=src.slice(src.indexOf('const TABLE_MAP'),src.indexOf('// Estado de conexión'))+'\nlet _sbConnected=true,_sbInitialized=true,_sbClient;\n'+src.slice(src.indexOf('function getTableName(k)'),src.indexOf('// Inicializar Supabase al cargar la página'));
const ctx=vm.createContext({console,localStorage:{getItem(){throw Error('No debe leer caché');},setItem(){throw Error('No debe escribir caché');}},mostrarToast(){},crypto:require('crypto').webcrypto});
vm.runInContext(setup,ctx);
const run=s=>vm.runInContext(s,ctx);let passed=0;
function check(label,actual,expected){assert.deepEqual(JSON.parse(JSON.stringify(actual)),expected,label);passed++;console.log('OK '+label);}
async function reject(label,call,re){await assert.rejects(call,re);passed++;console.log('OK '+label);}
let operations=[],fixture={},actorCalls=0,authSwap=false,authDenied=false;
const mock={
  auth:{getUser:async()=>({data:{user:authDenied?null:{id:authSwap&&++actorCalls>1?'otro':'qa'}}})},
  from(table){
    operations.push(['from',table]);let q={
      select(arg){operations.push(['select',arg]);return q;},
      eq(...a){operations.push(['eq',...a]);return q;},
      lt(...a){operations.push(['lt',...a]);return q;},
      gte(...a){operations.push(['gte',...a]);return q;},
      order(...a){operations.push(['order',...a]);return q;},
      limit(n){operations.push(['limit',n]);return Promise.resolve(fixture[table]||{data:[]});},
      range(a,b){operations.push(['range',a,b]);const r=fixture[table]||{data:[]};return Promise.resolve(r.error?r:{data:r.data.slice(a,b+1)});}
    };
    return q;
  }
};
ctx.mock=mock;run('_sbClient=mock');
(async()=>{
  fixture.auditoria_operaciones={data:Array.from({length:51},(_,i)=>({id:100-i,tabla:'clientes',operacion:'INSERT',registro_id:'qa',actor_id:null,fecha:'2026-01-01T00:00:00Z'}))};
  const audit=await run("erpAuditRead({tabla:'clientes',operacion:'INSERT',desde:'2026-01-01',hasta:'2026-01-02',before:'101'})");
  check('auditoría 50 filas y cursor',[audit.rows.length,audit.next],[50,'51']);
  check('sólo columnas de auditoría',operations.find(x=>x[0]==='select'),['select','id,tabla,registro_id,operacion,actor_id,fecha']);
  check('filtros exactos',operations.filter(x=>['eq','gte','lt'].includes(x[0])),[['eq','tabla','clientes'],['eq','operacion','INSERT'],['gte','fecha','2026-01-01T00:00:00.000Z'],['lt','fecha','2026-01-03T00:00:00.000Z'],['lt','id','101']]);
  await reject('tabla no permitida',()=>run("erpAuditRead({tabla:'auth.users'})"),/Tabla no válida/);
  await reject('operación inválida',()=>run("erpAuditRead({operacion:'DROP'})"),/Operación no válida/);
  await reject('fecha inexistente',()=>run("erpAuditRead({desde:'2026-02-31'})"),/Fecha inválida/);
  await reject('rango invertido',()=>run("erpAuditRead({desde:'2026-12-02',hasta:'2026-12-01'})"),/invertido/);
  fixture.auditoria_operaciones={data:[]};check('auditoría vacía no inventa eventos',(await run('erpAuditRead()')).rows.length,0);
  fixture.auditoria_operaciones={error:{message:'denegado'}};await reject('consulta denegada',()=>run('erpAuditRead()'),/denegado/);
  fixture.auditoria_operaciones={data:[]};authSwap=true;actorCalls=0;await reject('cambio de sesión en auditoría',()=>run('erpAuditRead()'),/sesión cambió/);authSwap=false;
  authDenied=true;await reject('sin sesión se bloquea antes de consultar',()=>run('erpAuditRead()'),/No hay sesión/);authDenied=false;
  const cloudAccounts=run("[{id:'d',codigo:'1101',nombre:'Caja',tipo:'1',naturaleza:'deudora'},{id:'c',codigo:'4101',nombre:'Ventas',tipo:'4',naturaleza:'acreedora'}]");
  ctx.cloudAccounts=cloudAccounts;
  fixture={cuentas_contables:{data:run("cloudAccounts.map(c=>erpMapToCloud('cuentas',c))")},diario_contable:{data:run("[erpMapToCloud('diario',{id:'j',fecha:'2026-12-03',descripcion:'QA',debitoId:'d',creditoId:'c',monto:100},cloudAccounts)]")},centros_costo:{data:run("[erpMapToCloud('centros_costo',{id:'cc',codigo:'A',nombre:'QA',activo:true})]")}};
  operations=[];let rr=await run('erpVerifyCloudRecovery()');
  check('reconstrucción validada sin caché, incluido diario',[rr.total,rr.verified,rr.review,rr.queryErrors],[4,4,0,0]);
  check('tablas vacías no verificadas',rr.empty,run('ERP_SYNC_ORDER.length')-3);
  check('consulta sólo las tablas del contrato',operations.filter(x=>x[0]==='from').length,run('ERP_SYNC_ORDER.length'));
  fixture.diario_contable.data[0].partidas_sync[0].monto=999;
  rr=await run('erpVerifyCloudRecovery()');check('diferencia contable informada',[rr.verified,rr.review],[3,1]);
  fixture.proveedores={error:{message:'denegado'}};rr=await run('erpVerifyCloudRecovery()');check('errores remotos visibles',rr.queryErrors,1);
  fixture.centros_costo.data.push(fixture.centros_costo.data[0]);rr=await run('erpVerifyCloudRecovery()');check('IDs duplicados bloqueados',rr.rows.find(x=>x.key==='centros_costo').review,2);
  fixture.presupuestos={data:[{id:'b',importe:10}]};rr=await run('erpVerifyCloudRecovery()');check('columna remota desconocida no se certifica',rr.rows.find(x=>x.key==='presupuestos').review,1);
  authSwap=true;actorCalls=0;await reject('cambio de sesión descarta recuperación',()=>run('erpVerifyCloudRecovery()'),/sesión cambió/);
  console.log(JSON.stringify({passed,failures:0}));
})().catch(e=>{console.error(e);process.exitCode=1;});
