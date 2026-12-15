const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),assert=require('node:assert/strict');
const html=fs.readFileSync(path.resolve(__dirname,'../index.html'),'utf8');
const js=[...html.matchAll(/<script\b(?![^>]*\bsrc\s*=)[^>]*>([\s\S]*?)<\/script>/gi)].map(m=>m[1]).join('\n');
new vm.Script(js);
const fn=fs.readFileSync(path.resolve(__dirname,'../supabase/functions/erp-enviar-documento/index.ts'),'utf8');
const sql=fs.readFileSync(path.resolve(__dirname,'../supabase/migrations/20261212165110_envio_documentos_correo.sql'),'utf8');
// El navegador solo envía empresa, tipo e id; nada de destinatario ni contenido.
assert.ok(js.includes("functions.invoke('erp-enviar-documento',{body:{empresa_id:empresa,tipo:doc.tipo,documento_id:doc.id}})"));
assert.ok(!html.includes('Pendiente de conexión y verificación de Resend'));
assert.ok(html.includes('id="cot-correo-enviar"')&&html.includes('erpFacturaCorreoPreview(this.dataset.docId)'));
// Servidor: lista cerrada de orígenes (dominio corporativo y GitHub Pages en transición), cuerpo acotado, clave solo de entorno, reserva con la sesión del usuario antes de usar service role.
assert.ok(fn.includes('const ORIGINS = new Set(["https://erp.domusterra.net", "https://jgonzalc1.github.io"]);')&&fn.includes('if (origin && !ORIGINS.has(origin))')&&fn.includes('raw.length > 512'));
assert.ok(fn.indexOf('erp_documento_reservar_envio')<fn.indexOf('createClient(url, service'));
assert.ok(fn.includes('.eq("empresa_id", empresa).eq("id", id)'));
assert.ok(!/re_[A-Za-z0-9]{10,}/.test(fn));
// Base de datos: administrador con MFA, límites, registro sin acceso directo.
for(const s of ['erp_multi.es_admin_empresa(p_empresa)','interval \'2 minutes\'','>=30','>=150','enable row level security','revoke all on erp_control.envios_documento from public,anon,authenticated','grant execute on function public.erp_documento_cerrar_envio(uuid,text,text) to service_role'])assert.ok(sql.includes(s),s);
console.log('OK: envío de documentos (cliente, servidor y base de datos).');
