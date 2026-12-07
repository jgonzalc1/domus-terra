'use strict';
(async()=>{
 const cfg=window.DOMUS_TERRA_PRODUCTION, status=document.getElementById('legal-status'), root=document.getElementById('legal-editions'), nav=document.getElementById('legal-nav');
 const codes=['TC-001','PP-001','PS-001','PR-001','PSC-001'];
 const refs={'TC-001':'terminos','PP-001':'privacidad','PS-001':'seguridad','PR-001':'respaldos','PSC-001':'suscripciones'};
 const node=(tag,text)=>{const el=document.createElement(tag);if(text!==undefined)el.textContent=String(text);return el};
 try{
  if(cfg?.enabled!==true||cfg.url!=='https://fzbevtsxdqzskqfqanyi.supabase.co'||!cfg.publishableKey?.startsWith('sb_publishable_')||!window.supabase)throw Error('Configuración inválida');
  const sb=window.supabase.createClient(cfg.url,cfg.publishableKey,{auth:{persistSession:false,autoRefreshToken:false,detectSessionInUrl:false}});
  const {data,error}=await sb.rpc('erp_legal_documentos_vigentes');if(error||!data||!Array.isArray(data.documentos))throw Error('Respuesta inválida');
  if(data.vigente!==true){status.textContent='Documentos legales en preparación. Todavía no hay versiones vigentes publicadas y las nuevas altas esperan su publicación.';return}
  if(data.documentos.length!==5||codes.some(c=>data.documentos.filter(d=>d.codigo===c).length!==1)||data.documentos.some(d=>typeof d.contenido!=='string'||!d.contenido.trim()||!d.version||!d.titulo))throw Error('Versión inválida');
  for(const c of codes){
   const d=data.documentos.find(x=>x.codigo===c),article=node('article');article.id=refs[c];
   const link=node('a',d.titulo);link.href='#'+article.id;nav.append(link);
   article.append(node('h2',d.titulo),node('small',d.codigo+' · Versión '+d.version),node('div',d.contenido));article.lastElementChild.className='legal-body';root.append(article);
  }
  nav.hidden=false;status.textContent='Documentos vigentes. Estas son las versiones que se presentan al cliente durante la activación.';
 }catch(_){status.textContent='No fue posible consultar los documentos vigentes. Intenta nuevamente más tarde.';root.replaceChildren();nav.hidden=true}
})();
