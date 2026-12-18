'use strict';
// SEC-011 PR 2: controles estáticos del portal, la sección Equipo de obra y la Edge Function de invitación.
const fs=require('fs'),assert=require('assert');
const leer=f=>fs.readFileSync(f,'utf8');
const html=leer('arquitectos.html'),js=leer('assets/arquitectos.js'),eq=leer('assets/equipo-obra.js'),fn=leer('supabase/functions/erp-invitar-equipo/index.ts'),idx=leer('index.html');

// Portal: CSP estricta, SRI en la librería, solo clave publicable y solo RPC del portal.
assert.match(html,/Content-Security-Policy" content="default-src 'self'; script-src 'self' https:\/\/cdn\.jsdelivr\.net https:\/\/challenges\.cloudflare\.com; frame-src https:\/\/challenges\.cloudflare\.com; style-src 'self';/);
assert.match(html,/supabase-js@2\.120\.0\/dist\/umd\/supabase\.js" integrity="sha384-52qrr4g2otI6DO3GY9aVkrMvpcIQmZsUFXzMF3SqV\/x7cWDxfdXmNBaNj1lio1MV"/);
assert.doesNotMatch(html,/<script>(?!<\/script>)/,'sin scripts en línea');
for(const src of [js,eq]){
 assert.doesNotMatch(src,/innerHTML|outerHTML|insertAdjacentHTML|document\.write|eval\(|new Function/,'sin HTML dinámico');
 assert.doesNotMatch(src,/service_role|SERVICE_ROLE|sb_secret_/,'sin claves privilegiadas');
}
const rpcPortal=[...js.matchAll(/\.rpc\('([a-z_]+)'/g)].map(m=>m[1]);
assert.deepStrictEqual([...new Set(rpcPortal)].sort(),['erp_portal_aceptar_invitaciones','erp_portal_mis_proyectos','erp_portal_proyecto','erp_portal_registrar_bitacora','erp_portal_reportar_avance','erp_portal_reportes']);
assert.doesNotMatch(js,/storage\.from\('portal-obra'\)\.(upload|download|list|remove)\(/,'el portal solo sube con URL firmada');
assert.match(js,/uploadToSignedUrl\(r\.data\.ruta,r\.data\.token/);
assert.match(html,/img-src 'self' data: blob: https:\/\/fzbevtsxdqzskqfqanyi\.supabase\.co;/);
assert.doesNotMatch(js,/\bsb\.from\(|\.schema\(/,'el portal no lee tablas directamente');
assert.match(js,/storage:window\.sessionStorage/,'sesión solo en la pestaña');
assert.match(js,/INACTIVIDAD_MS=30\*60\*1000/);
assert.match(js,/code==='42501'\)\{await salir/,'cierra sesión si pierde el acceso');

// Equipo de obra en el ERP: solo RPC erp_equipo_* y la Edge Function.
const rpcEquipo=[...eq.matchAll(/\.rpc\('([a-z_]+)'/g)].map(m=>m[1]);
assert.ok(rpcEquipo.length>0&&rpcEquipo.every(n=>n.startsWith('erp_equipo_')),'equipo-obra usa solo erp_equipo_*');
assert.doesNotMatch(eq,/erp_equipo_cerrar_invitacion/,'el navegador no cierra invitaciones');
assert.match(eq,/functions\.invoke\('erp-invitar-equipo'/);
assert.match(idx,/<script defer src="assets\/equipo-obra\.js\?v=[0-9a-z-]+"><\/script>/);
assert.match(idx,/const CFG_TABS = \[[^\]]*'equipo'/);
assert.match(idx,/if\(tab==='equipo'&&!erpPlanCanModule\('proyectos'\)\)return;/);
assert.match(idx,/cfg-tab-btn-equipo'\)\?\.toggleAttribute\('data-dt-plan-hidden',!erpPlanCanModule\('proyectos'\)\)/);

// Edge Function: orígenes, entrada estricta, autorización en la BD con la sesión del usuario, cierre con service_role.
assert.match(fn,/const ORIGINS=new Set\(\["https:\/\/erp\.domusterra\.net","https:\/\/jgonzalc1\.github\.io"\]\);/);
assert.match(fn,/if\(origin && !ORIGINS\.has\(origin\)\)return respond\(403/);
assert.match(fn,/keys!=="email,empresa_id,proyectos"/);
assert.match(fn,/caller\.rpc\("erp_equipo_reservar_invitacion"/);
assert.match(fn,/admin\.rpc\("erp_equipo_cerrar_invitacion"/);
assert.doesNotMatch(fn,/inviteUserByEmail/,'el correo del arquitecto no usa la plantilla de clientes');
assert.match(fn,/generateLink\(\{type:"invite",email:data\.email,options:\{redirectTo:PORTAL\}\}\)/);
assert.match(fn,/enlace\.startsWith\(URL\+"\/auth\/v1\/verify\?"\)/,'solo se envía el enlace de verificación del proyecto');
assert.match(fn,/data\.cuenta_existente!==true&&typeof creada==="string"/,'solo se borra una cuenta recién creada');
assert.ok(fn.indexOf('caller.rpc("erp_equipo_reservar_invitacion"')<fn.indexOf('createClient(url,service'),'reserva antes de usar la clave de servicio');
// Fotos: bucket privado y URL firmadas emitidas solo tras autorizar en la BD con la sesión del usuario.
const fotos=leer('supabase/functions/erp-portal-fotos/index.ts'),mig=leer('supabase/migrations/20261215041454_portal_avance_bitacora.sql');
assert.match(fotos,/const ORIGINS=new Set\(\["https:\/\/erp\.domusterra\.net","https:\/\/jgonzalc1\.github\.io"\]\);/);
assert.match(fotos,/caller\.rpc\("erp_portal_reservar_foto"/);
assert.match(fotos,/caller\.rpc\("erp_portal_autorizar_fotos"/);
assert.ok(fotos.indexOf('caller.rpc("erp_portal_reservar_foto"')<fotos.indexOf('createSignedUploadUrl'),'reserva antes de firmar la subida');
assert.ok(fotos.indexOf('caller.rpc("erp_portal_autorizar_fotos"')<fotos.indexOf('createSignedUrls'),'autoriza antes de firmar la vista');
assert.match(fotos,/createSignedUrls\(lista,600\)/);
assert.match(mig,/values\('portal-obra','portal-obra',false,5242880/);
assert.doesNotMatch(mig,/create policy[^;]*storage\.objects/i,'sin políticas de storage para clientes');
assert.doesNotMatch(mig,/update erp_multi\.(proyectos|bitacora_obra)|insert into erp_multi\.(proyectos|bitacora_obra)/,'el portal no escribe en tablas sincronizadas por el ERP');
assert.match(eq,/erp_equipo_revisar_reporte/);
// Reportes automáticos: se aplican en los datos locales del ERP, sin duplicar, y luego se marcan en el servidor.
const mig5=leer('supabase/migrations/20261215043136_portal_reportes_automaticos.sql');
assert.doesNotMatch(mig5,/erp_multi\.(proyectos|bitacora_obra)\b/,'la migración no toca tablas sincronizadas por el ERP');
assert.match(mig5,/estado=case when p_estado='anulado' then 'aplicado' else 'reportado' end/);
const imp=eq.slice(eq.indexOf('async function importarReportes'),eq.indexOf('async function anularAvance'));
assert.ok(imp.indexOf('setProyectos(proyectos)')>0&&imp.indexOf('setProyectos(proyectos)')<imp.indexOf('await marcar('),'aplica localmente antes de marcar');
assert.ok(imp.indexOf('setBitacoraAll(todos)')<imp.indexOf('await marcar('),'agrega la bitácora antes de marcar');
assert.match(imp,/todos\.some\(x=>x&&x\.portalId===b\.id\)/,'no duplica entradas de bitácora');
assert.match(imp,/portalHistorial\.find\(h=>h&&h\.id===rep\.id\)/,'no aplica dos veces el mismo avance');
assert.match(imp,/contexto\(\)\?\.empresa!==ctx\.empresa/,'descarta la respuesta si cambió la empresa');
assert.match(eq,/u\.startsWith\(URL_FOTOS\)/);
assert.match(idx,/id="bitacora-portal-avances"/);
assert.match(idx,/window\.erpPortalAnularBitacora\(portalId\)/);
assert.match(idx,/data-portal-ruta="\$\{erpIdentityHtml\(r\)\}"/);
assert.doesNotMatch(idx,/id="cfg-equipo-reportes"/,'la bandeja manual ya no existe');
// Supabase Auth exige captcha: el ingreso y la recuperación envían el token de Turnstile.
assert.match(js,/signInWithPassword\(\{email:[^}]*password:[^}]*,options:\{captchaToken:captchaTok\}\}\)/);
assert.ok(js.includes("{redirectTo:PORTAL,captchaToken:captchaTok}"));
// Un factor TOTP sin verificar se elimina antes de registrar otro (evita el choque de nombre).
assert.ok(js.indexOf("status==='unverified'")>0&&js.indexOf("status==='unverified'")<js.indexOf('sb.auth.mfa.enroll('));
console.log('OK: portal de arquitectos (interfaz, equipo de obra e invitación).');
