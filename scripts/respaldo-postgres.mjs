// Respaldo lógico independiente de public, cifrado antes de depositar en destino.
// Uso: node scripts/respaldo-postgres.mjs backup <carpeta-existente>
//      node scripts/respaldo-postgres.mjs verify <archivo .dterp>
// Requiere PostgreSQL client tools, conexión configurada fuera de Git y TLS verify-full.
import { createCipheriv, createDecipheriv, randomBytes, scryptSync } from 'node:crypto';
import { createReadStream, createWriteStream } from 'node:fs';
import { mkdtemp, readFile, stat, open, rename, rm, chmod, access, realpath } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, resolve, dirname } from 'node:path';
import { pipeline } from 'node:stream/promises';
import { spawn } from 'node:child_process';
import { fileURLToPath } from 'node:url';
const MAGIC=Buffer.from('DTBACKUP1');
const SALT=16, IV=12, TAG=16, HEADER=MAGIC.length+SALT+IV;
const CHUNK=64*1024;
export function derive(password,salt){
  if(typeof password!=='string'||password.length<16)throw new Error('La contraseña independiente debe contener al menos 16 caracteres.');
  return scryptSync(password,salt,32,{N:32768,r:8,p:1,maxmem:64*1024*1024});
}
export async function encryptFile(source,dest,password){
  const salt=randomBytes(SALT),iv=randomBytes(IV),header=Buffer.concat([MAGIC,salt,iv]);
  const cipher=createCipheriv('aes-256-gcm',derive(password,salt),iv);cipher.setAAD(header);
  const fd=await open(dest,'wx',0o600);
  try { await fd.writeFile(header); } finally { await fd.close(); }
  try{
    await pipeline(createReadStream(source,{highWaterMark:CHUNK}),cipher,createWriteStream(dest,{flags:'a',mode:0o600}));
    const out=await open(dest,'a');try{await out.writeFile(cipher.getAuthTag());}finally{await out.close();}
  }catch(e){await rm(dest,{force:true});throw e;}
}
export async function decryptFile(source,dest,password){
  const f=await open(source,'r');let header,tag,size;
  try{size=(await f.stat()).size;if(size<HEADER+TAG)throw new Error('Archivo incompleto.');
    header=Buffer.alloc(HEADER);tag=Buffer.alloc(TAG);await f.read(header,0,HEADER,0);await f.read(tag,0,TAG,size-TAG);
  }finally{await f.close();}
  if(!header.subarray(0,MAGIC.length).equals(MAGIC))throw new Error('Formato no reconocido.');
  const salt=header.subarray(MAGIC.length,MAGIC.length+SALT),iv=header.subarray(MAGIC.length+SALT);
  const dec=createDecipheriv('aes-256-gcm',derive(password,salt),iv);dec.setAAD(header);dec.setAuthTag(tag);
  const allocated=await open(dest,'wx',0o600);await allocated.close();
  try{await pipeline(createReadStream(source,{start:HEADER,end:size-TAG-1,highWaterMark:CHUNK}),dec,createWriteStream(dest,{flags:'w',mode:0o600}));}
  catch(e){await rm(dest,{force:true});throw new Error('No se pudo autenticar el archivo cifrado.');}
}
async function run(command,args,{capture=false}={}){
  // Nunca imprimir la URL de conexión, los parámetros de autenticación o stderr de pg_dump.
  return new Promise((res,rej)=>{
    const p=spawn(command,args,{stdio:['ignore',capture?'pipe':'ignore','ignore'],env:{...process.env,PGSSLMODE:'verify-full',PGCONNECT_TIMEOUT:'20'}});
    let out='';if(capture)p.stdout.on('data',d=>{out+=String(d);if(out.length>8e6){p.kill();rej(new Error('Catálogo demasiado grande.'));}});
    p.on('error',()=>rej(new Error(command+' no está instalado o no pudo iniciarse.')));
    p.on('exit',code=>code===0?res(out):rej(new Error(command+' falló; revise conexión TLS, permisos y versiones de PostgreSQL.')));
  });
}
async function verifyArchive(path){
  const toc=await run('pg_restore',['--list',path],{capture:true});
  const tables=new Set([...toc.matchAll(/^\d+;\s+\d+\s+\d+\s+TABLE DATA public (\S+)/gm)].map(m=>m[1]));
  if(tables.size!==41||!tables.has('cuentas_contables')||!tables.has('auditoria_operaciones'))throw new Error('El archivo no contiene las 41 tablas esperadas; revisar cambios de esquema.');
  return tables.size;
}
async function getPassword(){
  const path=process.env.DT_BACKUP_PASSPHRASE_FILE;
  if(!path)throw new Error('Configure DT_BACKUP_PASSPHRASE_FILE fuera del repositorio.');
  const actual=await realpath(path),repo=await realpath(resolve(dirname(fileURLToPath(import.meta.url)),'..'));
  if(actual===repo||actual.startsWith(repo+(process.platform==='win32'?'\\':'/')))throw new Error('No guarde secretos dentro del repositorio.');
  const info=await stat(actual);
  if(!info.isFile()||(process.platform!=='win32'&&(info.mode&0o077)!==0))throw new Error('El archivo de contraseña debe ser privado (chmod 600).');
  return (await readFile(actual,'utf8')).replace(/\r?\n$/,'');
}
async function main(){
  const [mode,target]=process.argv.slice(2);
  if(!target||!['backup','verify'].includes(mode))throw new Error('Uso: backup <carpeta> | verify <archivo>');
  const password=await getPassword(),work=await mkdtemp(join(tmpdir(),'dt-backup-'));
  await chmod(work,0o700);
  let partial='';
  try{
    const dump=join(work,'public.dump');
    if(mode==='backup'){
      // El destino debe existir y ser seleccionado explícitamente; no guardar dentro de Git.
      const folder=await realpath(resolve(target));
      if(!(await stat(folder)).isDirectory())throw new Error('El destino debe ser una carpeta existente.');
      const repo=await realpath(resolve(dirname(fileURLToPath(import.meta.url)),'..'));
      if(folder===repo||folder.startsWith(repo+(process.platform==='win32'?'\\':'/')))throw new Error('Nunca guardar respaldos dentro del repositorio.');
      if(!process.env.PGSERVICE||!process.env.PGSSLROOTCERT)throw new Error('Configure PGSERVICE y PGSSLROOTCERT fuera del repositorio.');
      await access(process.env.PGSSLROOTCERT);
      if(!/^[A-Za-z0-9_.-]+$/.test(process.env.PGSERVICE))throw new Error('PGSERVICE inválido.');
      const quote=v=>"'"+String(v).replace(/\\/g,"\\\\").replace(/'/g,"\\'")+"'";
      const connection='service='+process.env.PGSERVICE+' sslmode=verify-full sslrootcert='+quote(process.env.PGSSLROOTCERT);
      // Incluye esquema público, datos, restricciones, funciones, políticas y ACL disponibles.
      await run('pg_dump',['--format=custom','--schema=public','--file='+dump,'--no-password','--dbname='+connection]);
      const count=await verifyArchive(dump);
      const name='domus-terra-public-'+new Date().toISOString().replace(/[:.]/g,'-')+'-'+randomBytes(4).toString('hex')+'.dterp';
      partial=join(folder,name+'.partial');
      await encryptFile(dump,partial,password);
      const validation=join(work,'validation.dump');await decryptFile(partial,validation,password);await verifyArchive(validation);
      const final=join(folder,name);await rename(partial,final);partial='';
      console.log('OK: '+count+' tablas públicas, archivo cifrado autenticado y catálogo pg_restore verificado: '+name);
    }else{
      await decryptFile(resolve(target),dump,password);
      const count=await verifyArchive(dump);
      console.log('OK: autenticación AES-GCM y catálogo pg_restore, '+count+' tablas. No se restauraron datos.');
    }
  }finally{if(partial)await rm(partial,{force:true});await rm(work,{recursive:true,force:true});}
}
if(process.argv[1]&&resolve(process.argv[1])===fileURLToPath(import.meta.url))main().catch(e=>{console.error(e.message);process.exitCode=1;});
