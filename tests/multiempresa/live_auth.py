import json, urllib.request, urllib.error, pathlib, os, base64,hmac,hashlib,struct,time,concurrent.futures
p=pathlib.Path(os.environ.get('DT_QA_DIR','.stage-multiempresa'))
c=json.loads((p/'config.json').read_text())
assert c['url']=='https://yiulhfouvwdlmtpfckhs.supabase.co'
def req(path,method='GET',data=None,token=None,schema=None,prefer=None):
 headers={'apikey':c['key'],'Content-Type':'application/json'}
 if token:headers['Authorization']='Bearer '+token
 if schema:headers['Accept-Profile' if method=='GET' else 'Content-Profile']=schema
 if prefer:headers['Prefer']=prefer
 r=urllib.request.Request(c['url']+path,data=None if data is None else json.dumps(data).encode(),headers=headers,method=method)
 try:
  with urllib.request.urlopen(r,timeout=30) as x:
   v=x.read().decode(); return x.status,json.loads(v) if v else None
 except urllib.error.HTTPError as e:
  v=e.read().decode()
  try:return e.code,json.loads(v)
  except:return e.code,{'message':v[:120]}
def check(code,data,expected=200):
 if code!=expected:raise RuntimeError(f'HTTP {code}: '+str({k:v for k,v in (data or {}).items() if k in ('code','message','msg','error','error_description')}))
 return data
def claims(t):
 s=t.split('.')[1];return json.loads(base64.urlsafe_b64decode(s+'='*(-len(s)%4)))
def totp(secret):
 k=base64.b32decode(secret.upper()+'='*(-len(secret)%8));h=hmac.new(k,struct.pack('>Q',int(time.time())//30),hashlib.sha1).digest();o=h[-1]&15;return str((struct.unpack('>I',h[o:o+4])[0]&0x7fffffff)%1000000).zfill(6)
def auth(u):
 label=u['email'].split('@')[0];code,d=req('/auth/v1/token?grant_type=password','POST',u);d=check(code,d);a1=d['access_token'];assert claims(a1)['aal']=='aal1'
 code,r=req('/rest/v1/clientes?select=id',token=a1,schema='erp_multi');assert code==200 and r==[],(label,code,r)
 code,r=req('/rest/v1/rpc/erp_identidad_membresias','POST',{},a1,'public');assert code==200 and r==[],(label,code,r)
 code,f=req('/auth/v1/factors','POST',{'factor_type':'totp','friendly_name':'QA Domus Terra'},a1);f=check(code,f)
 factor=f['id'];secret=f['totp']['secret'];code,ch=req(f'/auth/v1/factors/{factor}/challenge','POST',{},a1);ch=check(code,ch)
 code,v=req(f'/auth/v1/factors/{factor}/verify','POST',{'challenge_id':ch['id'],'code':totp(secret)},a1);v=check(code,v);a2=v['access_token'];assert claims(a2)['aal']=='aal2'
 uid=claims(a2)['sub']; print(f'{label}: AAL1 restringido; AAL2 obtenido, JWT real',flush=True)
 return label,{'uid':uid,'a1':a1,'a2':a2,'factor':factor,'secret':secret,'refresh_token':v.get('refresh_token')}
if __name__=='__main__':
 with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
  results=dict(pool.map(auth,c['users']))
 f=p/'sessions.json';f.write_text(json.dumps(results));f.chmod(0o600)
