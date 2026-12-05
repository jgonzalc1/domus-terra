import json, pathlib, concurrent.futures, os
from live_auth import req,claims
p=pathlib.Path(os.environ.get('DT_QA_DIR','.stage-multiempresa')); S=json.loads((p/'sessions.json').read_text())
A='10000000-0000-4000-8000-000000000001'; B='10000000-0000-4000-8000-000000000002'
U=S['qa-alfa'];V=S['qa-beta'];W=S['qa-ambas']; checks=[]
def verify(label, value):
 if not value:raise AssertionError(label)
 checks.append(label);print('OK '+label,flush=True)
def call(t,table,method='GET',data=None,query='',schema='erp_multi',prefer=None):
 return req('/rest/v1/'+table+query,method,data,t,schema,prefer)
def good(r,label):
 status,body=r
 if status not in (200,201,204):raise RuntimeError(label+f': HTTP {status}, '+str({k:v for k,v in (body or {}).items() if k in ('code','message')}))
 return body
def cas(u,e,table,rows):
 return call(u['a2'],'rpc/erp_sync_cas','POST',{'p_actor':u['uid'],'p_empresa':e,'p_table':table,'p_changes':[{'expected':None,'new':r} for r in rows]})
def seed(u,e,name,value):
 verify(name+' alta cliente por RPC', good(cas(u,e,'clientes',[{'id':'QA-LIVE-CLIENT','nombre':'Cliente '+name}]),'cliente')[0]['empresa_id']==e)
 verify(name+' cotización por RPC',good(cas(u,e,'cotizaciones',[{'id':'QA-LIVE-QUOTE','numero':'QA-001','cliente_id':'QA-LIVE-CLIENT','cliente_nombre':'Cliente '+name,'total_sub':value,'total_iva':0,'total_total':value}]),'cotización')[0]['empresa_id']==e)
 ac=[{'id':'QA-1101','codigo':'1101','nombre':'Caja '+name,'tipo':'1','naturaleza':'deudora'},{'id':'QA-6100','codigo':'6100','nombre':'Gasto '+name,'tipo':'6','naturaleza':'deudora'}]
 verify(name+' cuentas por RPC',len(good(cas(u,e,'cuentas_contables',ac),'cuentas'))==2)
 row={'id':'QA-LIVE-JOURNAL','fecha':'2026-01-05','descripcion':'Asiento '+name,'partidas_sync':[{'tipo':'D','cuenta_codigo':'6100','monto':value,'descripcion':'D'},{'tipo':'C','cuenta_codigo':'1101','monto':value,'descripcion':'C'}],'datos_app':{'partidas':[{'tipo':'D','cuenta':'QA-6100','cuenta_codigo':'6100','monto':value,'descripcion':'D'},{'tipo':'C','cuenta':'QA-1101','cuenta_codigo':'1101','monto':value,'descripcion':'C'}]}}
 verify(name+' asiento balanceado por RPC',good(cas(u,e,'diario_contable',[row]),'diario')[0]['empresa_id']==e)
def inspect(u,e,other,name,value):
 t=u['a2']
 verify(name+' membresia real',good(call(t,'rpc/erp_identidad_membresias','POST',{},schema='public'),'membresías')==[{'empresa_id':e,'rol':'admin'}])
 for table,expected in [('clientes',1),('cotizaciones',1),('diario_contable',1),('diario_partidas',2),('cuentas_contables',2)]:
  data=good(call(t,table,query='?select=empresa_id,id'),'lectura '+table)
  verify(name+' lectura propia '+table,len(data)==expected and all(r['empresa_id']==e for r in data))
  verify(name+' lectura cruzada '+table,good(call(t,table,query='?select=id&empresa_id=eq.'+other),'lectura ajena')==[])
 verify(name+' cotización monto propio',good(call(t,'cotizaciones',query='?select=total_total'),'cotización')[0]['total_total']==value)
 verify(name+' partidas propias',sum(r['monto'] for r in good(call(t,'diario_partidas',query='?select=monto'),'partidas'))==2*value)
 verify(name+' identidad propia',good(call(t,'identidad_empresa',query='?select=empresa_id',schema='public'),'identidad')==[{'empresa_id':e}])
 bad=call(t,'clientes','POST',{'empresa_id':other,'id':'QA-LIVE-ATTACK','nombre':'Intento cruzado'},prefer='return=representation')
 verify(name+' inserción ajena rechazada',bad[0] in (401,403) and bad[1]['code']=='42501')
 for m in ['PATCH','DELETE']:
  result=call(t,'cotizaciones',m,{'total_total':99999} if m=='PATCH' else None,query='?empresa_id=eq.'+other+'&id=eq.QA-LIVE-QUOTE',prefer='return=representation')
  verify(name+' '+m+' cotización ajena sin efecto',good(result,'ataque cotización')==[])
 for label,actor,comp in [('empresa ajena',u['uid'],other),('actor ajeno',V['uid'] if u==U else U['uid'],e)]:
  bad=call(t,'rpc/erp_sync_cas','POST',{'p_actor':actor,'p_empresa':comp,'p_table':'clientes','p_changes':[{'expected':None,'new':{'id':'QA-LIVE-ATTACK','nombre':'Intento'}}]})
  verify(name+' RPC '+label,bad[0] in (401,403) and bad[1]['code']=='42501')
 bad=call(t,'rpc/erp_backup_snapshot','POST',{'p_actor':u['uid'],'p_empresa':other})
 verify(name+' respaldo ajeno rechazado',bad[0] in (401,403) and bad[1]['code']=='42501')
 backup=good(call(t,'rpc/erp_backup_snapshot','POST',{'p_actor':u['uid'],'p_empresa':e}),'respaldo')
 verify(name+' respaldo propio aislado',backup['empresa_id']==e and all(r.get('empresa_id')==e for rows in backup['tables'].values() for r in rows))
 verify(name+' sin MFA no lee registros reales',good(call(u['a1'],'clientes',query='?select=id'),'sin MFA')==[])
def both():
 t=W['a2']; x=good(call(t,'rpc/erp_identidad_membresias','POST',{},schema='public'),'membresías')
 verify('Multiempresa membresías autorizadas',{m['empresa_id'] for m in x}=={A,B})
 for e,value in [(A,100),(B,200)]:
  verify('Multiempresa filtro '+e[-1],good(call(t,'cotizaciones',query='?select=empresa_id,total_total&empresa_id=eq.'+e),'cotización')==[{'empresa_id':e,'total_total':value}])
  d=call(t,'dashboard_preferencias','POST',{'empresa_id':e,'user_id':W['uid'],'layout':[e[-1]]},prefer='return=representation')
  verify('Multiempresa dashboard '+e[-1],good(d,'preferencia')[0]['empresa_id']==e)
 rows=good(call(t,'dashboard_preferencias',query='?select=empresa_id,layout'),'preferencias')
 verify('Preferencias de misma cuenta independientes',len(rows)==2 and {tuple(r['layout']) for r in rows}=={('1',),('2',)})
 bad=call(t,'clientes','PATCH',{'empresa_id':A},query='?empresa_id=eq.'+B+'&id=eq.QA-LIVE-CLIENT',prefer='return=representation')
 verify('Ni doble membresía traslada registro',bad[0] in (401,403,409) and bad[1]['code']=='42501')
if __name__=='__main__':
 with concurrent.futures.ThreadPoolExecutor(max_workers=2) as ex:
  list(ex.map(lambda x:seed(*x),[(U,A,'Alfa',100),(V,B,'Beta',200)]))
 with concurrent.futures.ThreadPoolExecutor(max_workers=3) as ex:
  fs=[ex.submit(inspect,U,A,B,'Alfa',100),ex.submit(inspect,V,B,A,'Beta',200),ex.submit(both)]
  for f in fs:f.result()
 print('TOTAL',len(checks),flush=True)
 (p/'api-results.json').write_text(json.dumps(checks))
