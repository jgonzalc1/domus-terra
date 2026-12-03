import { encryptFile,decryptFile,derive } from '../scripts/respaldo-postgres.mjs';
import { mkdtemp,writeFile,readFile,rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
const dir=await mkdtemp(join(tmpdir(),'dt-qa-'));
try{
 const data=randomBytes(200000), raw=join(dir,'raw'), enc=join(dir,'enc'), out=join(dir,'out'), pass='frase-QA-segura-larga-1234';
 await writeFile(raw,data);await encryptFile(raw,enc,pass);await decryptFile(enc,out,pass);
 assert.deepEqual(await readFile(out),data);
 assert.notDeepEqual(await readFile(enc),data);
 await assert.rejects(decryptFile(enc,out,pass),/EEXIST/);
 assert.deepEqual(await readFile(out),data);
 await assert.rejects(decryptFile(enc,join(dir,'wrong'),'otra frase larga 123'),/autenticar/);
 const tamper=await readFile(enc);tamper[50]^=1;await writeFile(join(dir,'tamper'),tamper);
 await assert.rejects(decryptFile(join(dir,'tamper'),join(dir,'bad'),pass),/autenticar/);
 assert.throws(()=>derive('corta',randomBytes(16)),/16 caracteres/);
 await assert.rejects(readFile(join(dir,'wrong')),/ENOENT/);
 await assert.rejects(readFile(join(dir,'bad')),/ENOENT/);
 console.log('9/9 pruebas: cifrado, recuperación exacta, contraseña, alteración y limpieza');
}finally{await rm(dir,{recursive:true,force:true});}
