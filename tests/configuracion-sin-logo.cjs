// Guardar Configuración en una empresa sin logo: la columna logo es NOT NULL, así que debe enviarse '' y nunca null.
const fs=require('fs'),assert=require('assert'),path=require('path');
const html=fs.readFileSync(path.join(__dirname,'..','index.html'),'utf8');
const ini=html.indexOf('async function erpSaveCompany('),fin=html.indexOf('async function erpSaveProfile(',ini);
assert(ini>0&&fin>ini,'erpSaveCompany no encontrada');
const fiscales=html.match(/^const ERP_FISCAL_FIELDS=.*$/m)[0];
const FISCAL={regimen:'general',moneda:'GTQ',simboloMoneda:'Q',limiteRegimen:0,contador:'',nitContador:'',colegiadoContador:'',contactoContador:''};
const prueba=async logo=>{
 let enviado;const q={update(v){enviado=v;return q},eq(){return q},select(){return q},maybeSingle:async()=>enviado.logo===null?{data:null,error:{code:'23502'}}:{data:{...enviado},error:null}};
 const run=new Function('erpTenantFrom','erpCloudActor',"let erpIdentityRow={empresa_id:'e',updated_at:'t',datos:{otro:1}},erpIdentityActor='a',erpAuthGeneration=1,erpIdentityAal='aal2';const ERP_IDENTITY_FIELDS=['nombreEmpresa'];"+fiscales+html.slice(ini,fin)+';return erpSaveCompany;');
 await run(()=>q,async()=>'a')({nombreEmpresa:'Empresa de prueba',...FISCAL,claveCierre:'secreta'},logo);return enviado;
};
(async()=>{
 for(const vacio of ['',null,undefined])assert.strictEqual((await prueba(vacio)).logo,'');
 const con=await prueba('data:image/png;base64,AAAA');
 assert.strictEqual(con.logo,'data:image/png;base64,AAAA');assert.deepStrictEqual(con.datos,{otro:1,nombreEmpresa:'Empresa de prueba',...FISCAL,limiteRegimen:'0'});
 console.log('OK configuración sin logo');
})().catch(e=>{console.error(e);process.exit(1)});
