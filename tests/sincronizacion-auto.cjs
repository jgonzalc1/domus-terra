// Reanudación automática de la sincronización: solo se detiene si el usuario la pausó.
const fs=require('fs'),vm=require('vm'),assert=require('assert');
const t=fs.readFileSync(__dirname+'/../index.html','utf8');
const grab=(start,end)=>{const i=t.indexOf(start);assert(i>=0,start);const j=t.indexOf(end,i);return t.slice(i,j);};
const src=grab('function erpDisableAutoSync(','function erpRefreshAutoControls(');
const store=new Map();let enables=0;
const ctx=vm.createContext({_sbConnected:true,erpAutoBusy:false,erpSyncEnabling:false,erpSyncManualBusy:false,document:{visibilityState:'visible'},Date,
  erpLocalStorage:{getItem:k=>store.has(k)?store.get(k):null,setItem:(k,v)=>store.set(k,String(v)),removeItem:k=>store.delete(k)},
  actualizarIndicadorConexion(){},erpAutoState(){},erpEnableAutoSync:async()=>{enables++;}});
vm.runInContext(src,ctx);
ctx.erpDisableAutoSync('user');assert.equal(store.get('dt_sync_paused'),'user');ctx.erpAutoResume();assert.equal(enables,0,'no reanuda pausa del usuario');
ctx.erpDisableAutoSync();assert.equal(store.get('dt_sync_paused'),'error');ctx.erpAutoResume();assert.equal(enables,1,'reanuda tras error');
ctx.erpAutoResume();assert.equal(enables,1,'espera 10 minutos entre intentos');
vm.runInContext('erpAutoResumeAt=0',ctx);store.set('dt_sync_auto','true');ctx.erpAutoResume();assert.equal(enables,1,'no hace nada si ya está activa');
assert(t.includes("erpLocalStorage.setItem('dt_sync_auto','true');erpLocalStorage.removeItem('dt_sync_paused');erpLocalStorage.setItem('dt_sync_owner',actor)"),'la carga verificada desde la nube deja la sincronización activa');
assert(t.includes(`onclick="erpDisableAutoSync('user')"`),'el botón Pausar marca la pausa como del usuario');
console.log('OK: sincronización automática siempre activa salvo pausa del usuario.');
