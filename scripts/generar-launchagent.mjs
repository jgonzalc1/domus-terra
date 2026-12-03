// Generador de configuración launchd sin contraseñas ni tokens.
import { writeFileSync, closeSync, openSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { resolve, isAbsolute, join } from 'node:path';
export const label='com.domusterra.erp.backup';
const esc=s=>String(s).replace(/[&<>"']/g,x=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&apos;'}[x]));
const str=s=>'<string>'+esc(s)+'</string>';
export function generatePlist({node,runner,dest,privateDir,logs,path,hour}){
 if(![node,runner,dest,privateDir,logs].every(x=>typeof x==='string'&&isAbsolute(x)&&!/[\u0000-\u001f]/.test(x)))throw Error('Rutas absolutas requeridas.');
 if(!Number.isInteger(hour)||hour<0||hour>23)throw Error('Hora inválida.');
 if(!path||/[\u0000-\u001f]/.test(path))throw Error('PATH inválido.');
 const env={PATH:path,PGSERVICE:'domus_terra',PGSERVICEFILE:join(privateDir,'pg_service.conf'),PGPASSFILE:join(privateDir,'pgpass'),PGSSLROOTCERT:join(privateDir,'ca.crt'),PGSSLMODE:'verify-full',PGCONNECT_TIMEOUT:'20',DT_BACKUP_PASSPHRASE_FILE:join(privateDir,'passphrase')};
 return '<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n<plist version="1.0"><dict>\n'+
 '<key>Label</key>'+str(label)+'\n<key>ProgramArguments</key><array>'+[node,runner,'backup',dest].map(str).join('')+'</array>\n'+
 '<key>StartCalendarInterval</key><dict><key>Hour</key><integer>'+hour+'</integer><key>Minute</key><integer>0</integer></dict>\n'+
 '<key>EnvironmentVariables</key><dict>'+Object.entries(env).map(([k,v])=>'<key>'+k+'</key>'+str(v)).join('')+'</dict>\n'+
 '<key>StandardOutPath</key>'+str(join(logs,'backup.log'))+'\n<key>StandardErrorPath</key>'+str(join(logs,'backup-error.log'))+'\n'+
 '<key>Umask</key><integer>63</integer>\n</dict></plist>\n';
}
if(process.argv[1]&&resolve(process.argv[1])===fileURLToPath(import.meta.url)){
 const [plist,node,runner,dest,privateDir,logs,path,hour]=process.argv.slice(2);
 const data=generatePlist({node,runner,dest,privateDir,logs,path,hour:Number(hour)});
 if(!isAbsolute(plist)||!isAbsolute(logs))throw Error('Rutas inválidas.');
 // Crear registros privados antes de launchd; no sobrescribir archivos existentes.
 for(const name of ['backup.log','backup-error.log']){const fd=openSync(join(logs,name),'wx',0o600);closeSync(fd);}
 writeFileSync(plist,data,{mode:0o600,flag:'wx'});
}
