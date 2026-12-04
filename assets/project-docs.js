(function(root,factory){
 const api=factory();
 if(typeof module==='object'&&module.exports)module.exports=api;
 else root.DomusProjectFiles=api;
})(typeof window==='object'?window:null,function(){
 'use strict';
 const BUCKET='erp-proyecto-documentos',MAX_FILE=6*1024*1024,MAX_FILES=500,MAX_ARCHIVE=30*1024*1024;
 const TYPES={pdf:'application/pdf',jpg:'image/jpeg',jpeg:'image/jpeg',png:'image/png',webp:'image/webp',
  docx:'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  xlsx:'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'};
 const uidPattern=/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
 const projectPattern=/^[A-Za-z0-9_-]{1,100}$/;
 const keyPattern=/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}--[A-Za-z0-9_.-]{1,120}$/i;
 function prefix(actor,project){
  if(!uidPattern.test(actor)||!projectPattern.test(project))throw Error('Identificador de cuenta o proyecto no válido.');
  return actor+'/'+project;
 }
 function checkedFile(file){
  if(!file||!Number.isSafeInteger(file.size)||file.size<=0||file.size>MAX_FILE)throw Error('Seleccione un archivo de hasta 6 MiB.');
  const match=String(file.name||'').match(/\.([a-z0-9]+)$/i),ext=match?.[1].toLowerCase();
  if(!ext||!Object.hasOwn(TYPES,ext)||file.type!==TYPES[ext])throw Error('Tipo de archivo no admitido. Use PDF, JPG, PNG, WEBP, DOCX o XLSX.');
  const name=String(file.name).normalize('NFKD').replace(/[\u0300-\u036f]/g,'').replace(/[^A-Za-z0-9_.-]/g,'_').replace(/^\.+/,'').replace(/\.{2,}/g,'.');
  const base=name.slice(0,-ext.length-1).slice(0,100)||'documento';
  return {name:base+'.'+ext,type:TYPES[ext]};
 }
 function checkedKey(name){if(!keyPattern.test(name))throw Error('Nombre de documento no reconocido.');return name;}
 const readableName=key=>checkedKey(key).slice(38);
 function create({client,actor,cryptoApi}){
  if(!client||typeof actor!=='function'||!cryptoApi)throw Error('Storage no disponible.');
  async function context(project){
   const user=await actor(),path=prefix(user,project);
   const a=await client.auth.mfa.getAuthenticatorAssuranceLevel();
   if(a.error||a.data?.currentLevel!=='aal2')throw Error('Requiere iniciar sesión con segundo factor.');
   const r=await client.from('proyectos').select('id').eq('id',project).maybeSingle();
   if(r.error||!r.data||String(r.data.id)!==project)throw Error('El proyecto debe estar guardado y verificado en la nube.');
   if(await actor()!==user)throw Error('La sesión cambió.');
   return {user,path};
  }
  const bucket=()=>client.storage.from(BUCKET);
  async function ensure(c){if(await actor()!==c.user)throw Error('La sesión cambió.');}
  async function list(project){
   const c=await context(project),rows=[];
   for(let offset=0;;offset+=100){
    const r=await bucket().list(c.path,{limit:100,offset,sortBy:{column:'name',order:'asc'}});
    if(r.error||!Array.isArray(r.data))throw Error('No se pudo consultar Storage privado. Compruebe su habilitación.');
    await ensure(c);
    for(const row of r.data){
     if(!row?.id)continue;
     const key=checkedKey(row.name);
     if(rows.some(x=>x.key===key))throw Error('La lista cambió; vuelva a consultar.');
     rows.push({key,name:readableName(key),size:Number.isSafeInteger(row.metadata?.size)?row.metadata.size:null,createdAt:row.created_at||null});
     if(rows.length>MAX_FILES)throw Error('Se superó el límite de listado seguro; solicite asistencia.');
    }
    if(r.data.length<100)break;
    if(offset>=MAX_FILES)throw Error('Listado incompleto; solicite asistencia.');
   }
   return rows;
  }
  async function upload(project,file){
   const safe=checkedFile(file),c=await context(project);
   const key=checkedKey(cryptoApi.randomUUID()+'--'+safe.name);
   const r=await bucket().upload(c.path+'/'+key,file,{contentType:safe.type,upsert:false,cacheControl:'0'});
   if(r.error)throw Error('No se pudo guardar el archivo. Revise la conexión, permisos y cuota.');
   await ensure(c);
   return {key,name:safe.name};
  }
  async function download(project,key){
   checkedKey(key);const c=await context(project);
   const r=await bucket().download(c.path+'/'+key);
   if(r.error||!r.data||typeof r.data.arrayBuffer!=='function'||r.data.size>MAX_FILE)throw Error('No se pudo descargar el archivo.');
   await ensure(c);
   return r.data;
  }
  async function collect(project){
   // Copia acotada, sólo documentos del proyecto actual. No se presenta como respaldo global.
   const user=await actor();const rows=await list(project);
   if(rows.some(r=>r.size===null||r.size<0||r.size>MAX_FILE)||rows.reduce((n,r)=>n+r.size,0)>MAX_ARCHIVE)throw Error('La copia supera 30 MiB o faltan tamaños verificados.');
   let total=0;const docs=[];
   for(const row of rows){
    const blob=await download(project,row.key);
    if(await actor()!==user||blob.size!==row.size)throw Error('Los documentos cambiaron durante la copia.');
    total+=blob.size;if(total>MAX_ARCHIVE)throw Error('La copia supera 30 MiB.');
    const bytes=new Uint8Array(await blob.arrayBuffer());
    const hash=new Uint8Array(await cryptoApi.subtle.digest('SHA-256',bytes));
    docs.push({key:row.key,size:bytes.length,sha256:Array.from(hash,x=>x.toString(16).padStart(2,'0')).join(''),data:toB64(bytes)});
   }
   const after=await list(project);
   if(await actor()!==user||JSON.stringify(rows)!==JSON.stringify(after))throw Error('La lista de documentos cambió durante la copia.');
   return {format:'domus-project-files-v1',project,createdAt:new Date().toISOString(),files:docs};
  }
  return {context,list,upload,download,collect};
 }
 function toB64(bytes){let out='';for(let i=0;i<bytes.length;i+=8192)out+=String.fromCharCode(...bytes.slice(i,i+8192));return btoa(out);}
 function fromB64(s){return Uint8Array.from(atob(s),x=>x.charCodeAt(0));}
 async function validate(payload,c){
  if(payload?.format!=='domus-project-files-v1'||!projectPattern.test(payload.project)||!Array.isArray(payload.files)||payload.files.length>MAX_FILES)throw Error('Formato inválido.');
  let total=0;const seen=new Set();
  for(const d of payload.files){
   checkedKey(d.key);
   if(seen.has(d.key)||!Number.isSafeInteger(d.size)||d.size<1||d.size>MAX_FILE||typeof d.data!=='string'||d.data.length>Math.ceil(d.size/3)*4)throw Error('Manifiesto inválido.');
   seen.add(d.key);const bytes=fromB64(d.data);
   total+=bytes.length;if(bytes.length!==d.size||total>MAX_ARCHIVE)throw Error('Tamaño no válido.');
   const hash=Array.from(new Uint8Array(await c.subtle.digest('SHA-256',bytes)),x=>x.toString(16).padStart(2,'0')).join('');
   if(hash!==d.sha256)throw Error('La huella del archivo no coincide.');
  }
  return {files:payload.files.length,bytes:total};
 }
 async function derive(c,password,salt){
  if(typeof password!=='string'||password.length<12)throw Error('Use una contraseña nueva de al menos 12 caracteres.');
  const material=await c.subtle.importKey('raw',new TextEncoder().encode(password),'PBKDF2',false,['deriveKey']);
  return c.subtle.deriveKey({name:'PBKDF2',salt,iterations:310000,hash:'SHA-256'},material,{name:'AES-GCM',length:256},false,['encrypt','decrypt']);
 }
 const aad=()=>new TextEncoder().encode('Domus Terra ERP project files v1');
 async function seal(payload,password,c){
  await validate(payload,c);
  const salt=c.getRandomValues(new Uint8Array(16)),iv=c.getRandomValues(new Uint8Array(12)),key=await derive(c,password,salt);
  const enc=await c.subtle.encrypt({name:'AES-GCM',iv,additionalData:aad()},key,new TextEncoder().encode(JSON.stringify(payload)));
  return JSON.stringify({format:'domus-project-files-encrypted-v1',kdf:'PBKDF2-SHA256',iterations:310000,salt:toB64(salt),iv:toB64(iv),ciphertext:toB64(new Uint8Array(enc))});
 }
 async function open(text,password,c){
  if(typeof text!=='string'||text.length>60*1024*1024)throw Error('Archivo cifrado demasiado grande.');
  const e=JSON.parse(text);
  if(e.format!=='domus-project-files-encrypted-v1'||e.kdf!=='PBKDF2-SHA256'||e.iterations!==310000)throw Error('Formato no válido.');
  const salt=fromB64(e.salt),iv=fromB64(e.iv);if(salt.length!==16||iv.length!==12)throw Error('Cabecera no válida.');
  const key=await derive(c,password,salt),plain=await c.subtle.decrypt({name:'AES-GCM',iv,additionalData:aad()},key,fromB64(e.ciphertext));
  const payload=JSON.parse(new TextDecoder().decode(plain));return {payload,summary:await validate(payload,c)};
 }
 return {BUCKET,MAX_FILE,MAX_FILES,MAX_ARCHIVE,prefix,checkedFile,checkedKey,readableName,create,validate,seal,open};
});
