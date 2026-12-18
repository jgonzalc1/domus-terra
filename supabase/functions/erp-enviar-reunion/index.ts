import { createClient } from "npm:@supabase/supabase-js@2.120.0";
import { crearIcs } from "./ics.js";

// Envía la invitación de calendario (.ics) de una reunión del cronograma al cliente y una copia a la empresa.
// El navegador solo indica empresa, proyecto, reunión y acción: la reunión, el cliente y el correo de la
// empresa salen de la base de datos. La autorización (administrador + MFA), los límites y el registro los
// aplica erp_reunion_reservar_envio con la sesión del usuario.
const ORIGINS = new Set(["https://erp.domusterra.net", "https://jgonzalc1.github.io"]);
const URL_PROYECTO = "https://fzbevtsxdqzskqfqanyi.supabase.co";
const REMITENTE = "sistema@notificaciones.domusterra.net";
type Fila = Record<string, unknown>;
const texto = (v: unknown, max = 500) => typeof v === "string" ? v.slice(0, max) : "";
const correoValido = (v: unknown): v is string => typeof v === "string" && v.length <= 254 && /^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$/.test(v);
const html = (v: unknown) => texto(v, 6000).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]!));
const ID = /^[A-Za-z0-9_.-]{1,60}$/;

function fechaLarga(fecha: string, hora: string): string {
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(fecha);
  const meses = ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"];
  return m ? `${Number(m[3])} de ${meses[Number(m[2]) - 1] || ""} de ${m[1]}, ${hora} (hora de Guatemala)` : fecha + " " + hora;
}

Deno.serve(async (req: Request) => {
  const origin = req.headers.get("origin");
  const headers = { "Access-Control-Allow-Origin": origin && ORIGINS.has(origin) ? origin : "https://erp.domusterra.net", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type", "Access-Control-Allow-Methods": "POST, OPTIONS", "Vary": "Origin", "Content-Type": "application/json", "Cache-Control": "no-store" };
  const respond = (code: number, data: unknown) => new Response(JSON.stringify(data), { status: code, headers });
  if (origin && !ORIGINS.has(origin)) return respond(403, { error: "Origen no autorizado" });
  if (req.method === "OPTIONS") return new Response(null, { status: 204, headers });
  if (req.method !== "POST") return respond(405, { error: "Método inválido" });
  const token = req.headers.get("Authorization")?.match(/^Bearer ([^\s]+)$/i)?.[1];
  const url = Deno.env.get("SUPABASE_URL"), anon = Deno.env.get("SUPABASE_ANON_KEY"), service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"), key = Deno.env.get("RESEND_API_KEY");
  if (url !== URL_PROYECTO || !anon || !service || !key) return respond(503, { error: "Servicio de correo no disponible" });
  if (!token) return respond(401, { error: "Autenticación requerida" });
  let envio = "", admin: ReturnType<typeof createClient> | null = null;
  const cerrar = async (estado: "enviado" | "fallido", proveedor: string | null = null) => { if (admin && envio) await admin.rpc("erp_documento_cerrar_envio", { p_envio: envio, p_estado: estado, p_proveedor_id: proveedor }); };
  try {
    const raw = await req.text(); if (raw.length > 512) return respond(413, { error: "Solicitud inválida" });
    const input = JSON.parse(raw);
    const keys = input && typeof input === "object" && !Array.isArray(input) ? Object.keys(input).sort().join(",") : "";
    const empresa = input?.empresa_id, proyecto = input?.proyecto_id, reunionId = input?.reunion_id, accion = input?.accion;
    if (keys !== "accion,empresa_id,proyecto_id,reunion_id" || typeof empresa !== "string" || !/^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/i.test(empresa)
      || typeof proyecto !== "string" || !ID.test(proyecto) || typeof reunionId !== "string" || !ID.test(reunionId) || (accion !== "enviar" && accion !== "cancelar")) return respond(400, { error: "Solicitud inválida" });
    const caller = createClient(url, anon, { global: { headers: { Authorization: "Bearer " + token } }, auth: { persistSession: false, autoRefreshToken: false } });
    const who = await caller.auth.getUser(token); if (who.error || !who.data.user) return respond(401, { error: "Sesión no válida" });
    const reserva = await caller.rpc("erp_reunion_reservar_envio", { p_empresa: empresa, p_proyecto: proyecto, p_reunion: reunionId, p_accion: accion });
    if (reserva.error) {
      const c = reserva.error.code;
      const msg = c === "42501" ? "Requiere administrador de la empresa con doble factor" : c === "P0002" ? "La reunión aún no está en la nube. Espere a que se sincronice e intente de nuevo." : ["P0001", "22023"].includes(c ?? "") ? reserva.error.message : "No se pudo preparar el envío";
      return respond(c === "42501" ? 403 : c === "P0002" ? 404 : c === "P0001" ? 429 : 400, { error: msg });
    }
    const d = (reserva.data || {}) as Fila, r = (d.reunion || {}) as Fila;
    envio = String(d.envio_id || "");
    admin = createClient(url, service, { auth: { persistSession: false, autoRefreshToken: false } });
    const copia = d.copia;
    if (!envio || !correoValido(copia)) { await cerrar("fallido"); return respond(400, { error: "Destinatario no válido" }); }
    const cliente = correoValido(d.cliente) ? d.cliente : null;

    const ident = await admin.from("identidad_empresa").select("datos,logo").eq("empresa_id", empresa).maybeSingle();
    const cfg = (ident.data?.datos && typeof ident.data.datos === "object" ? ident.data.datos : {}) as Fila;
    const mail = (cfg.correoNotificaciones && typeof cfg.correoNotificaciones === "object" ? cfg.correoNotificaciones : {}) as Fila;
    const empresaNombre = texto(cfg.nombreEmpresa, 150) || texto(cfg.razonSocial, 150) || "Empresa";
    const nombreRemitente = (texto(mail.remitente, 120) || empresaNombre).replace(/[<>"\\\n\r,;:]/g, " ").trim().slice(0, 80) || "Empresa";
    const asunto = texto(r.asunto, 160), fecha = texto(r.fecha, 10), hora = texto(r.hora, 5), lugar = texto(r.lugar, 160), notas = texto(r.notas, 2000), proyNombre = texto(d.proyecto, 200);
    const cancelar = accion === "cancelar";
    // Logo de la empresa como imagen en línea (cid:), porque Gmail y Outlook bloquean imágenes data:.
    const mLogo = /^data:image\/(png|jpeg);base64,([A-Za-z0-9+/=]+)$/.exec(typeof ident.data?.logo === "string" ? ident.data.logo : "");
    const logo = mLogo && mLogo[2].length <= 700000 ? { tipo: "image/" + mLogo[1], b64: mLogo[2], archivo: "logo." + (mLogo[1] === "png" ? "png" : "jpg") } : null;
    const ics = crearIcs({
      uid: reunionId + "." + proyecto + "@" + empresa + ".erp.domusterra.net", secuencia: Number(d.secuencia) || 0, metodo: cancelar ? "CANCEL" : "REQUEST",
      asunto: asunto + (proyNombre ? " — " + proyNombre : ""), descripcion: [proyNombre ? "Proyecto: " + proyNombre : "", notas].filter(Boolean).join("\n"),
      lugar, fecha, hora, duracion: Number(r.duracion) || 60,
      organizador: { nombre: nombreRemitente, correo: copia }, asistentes: cliente ? [{ nombre: "", correo: cliente }] : [],
    });
    const b64 = btoa(String.fromCharCode(...new TextEncoder().encode(ics)));
    const metodo = cancelar ? "CANCEL" : "REQUEST";
    const titulo = (cancelar ? "Cancelada: " : "Invitación: ") + asunto + " — " + fechaLarga(fecha, hora);
    const firma = texto(mail.firma, 2000) || ["Atentamente,", empresaNombre].join("\n");
    // Mismo diseño de marca que los correos de cuenta (encabezado oscuro, tarjeta blanca, pie gris).
    const fila = (k: string, v: string) => v ? '<tr><td style="padding:6px 0;font-size:13px;color:#6B7280;width:90px;vertical-align:top">' + k + '</td><td style="padding:6px 0;font-size:15px;color:#0A0A0A">' + html(v) + "</td></tr>" : "";
    const cuerpo = (titulo1: string, intro: string) => '<div style="margin:0;padding:24px 12px;background:#F0F2F5;font-family:Arial,Helvetica,sans-serif;color:#0A0A0A">'
      + '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:560px;margin:0 auto;background:#FFFFFF;border-radius:8px;overflow:hidden">'
      + '<tr><td style="background:#0F1623;padding:24px 32px"><table role="presentation" cellpadding="0" cellspacing="0"><tr>'
      + (logo ? '<td style="padding:0 16px 0 0;vertical-align:middle"><div style="background:#FFFFFF;border-radius:6px;padding:8px 10px;display:inline-block"><img src="cid:logo-empresa" alt="' + html(empresaNombre) + '" height="56" style="display:block;height:56px;width:auto;max-width:180px;border:0"></div></td>' : "")
      + '<td style="vertical-align:middle"><p style="margin:0;color:#FFFFFF;font-size:20px;font-weight:bold;letter-spacing:2px">' + html(empresaNombre.toUpperCase()) + "</p>"
      + '<p style="margin:4px 0 0;color:#C9CED8;font-size:13px">' + (cancelar ? "Reunión cancelada" : "Invitación a reunión") + "</p></td></tr></table></td></tr>"
      + '<tr><td style="padding:32px"><h1 style="margin:0 0 16px;font-size:22px;color:#0F1623">' + html(titulo1) + "</h1>"
      + '<p style="margin:0 0 20px;font-size:15px;line-height:1.6">' + html(intro) + "</p>"
      + '<table role="presentation" cellpadding="0" cellspacing="0" style="width:100%;margin:0 0 20px;border-left:4px solid ' + (cancelar ? "#B91C1C" : "#1A56DB") + ';background:#F8FAFC"><tr><td style="padding:16px 20px"><table role="presentation" cellpadding="0" cellspacing="0">'
      + fila("Asunto", asunto) + fila("Fecha", fechaLarga(fecha, hora)) + fila("Duración", (Number(r.duracion) || 60) + " minutos") + fila("Lugar", lugar) + fila("Proyecto", proyNombre)
      + "</table></td></tr></table>"
      + (notas && !cancelar ? '<p style="margin:0 0 20px;font-size:14px;line-height:1.6;color:#4A5262;white-space:pre-line">' + html(notas) + "</p>" : "")
      + '<p style="margin:0;font-size:14px;line-height:1.6;color:#4A5262;white-space:pre-line">' + html(firma) + "</p></td></tr>"
      + '<tr><td style="padding:20px 32px;background:#F0F2F5;font-size:12px;line-height:1.6;color:#6B7280">' + html(empresaNombre)
      + '<br>¿Dudas? Responda este correo o escríbanos a <a href="mailto:' + html(copia) + '" style="color:#1A56DB">' + html(copia) + "</a></td></tr></table></div>";
    const enviar = async (para: string, titulo1: string, intro: string, sufijo: string) => {
      const ctl = new AbortController(), timer = setTimeout(() => ctl.abort(), 15000);
      const resp = await fetch("https://api.resend.com/emails", {
        method: "POST", signal: ctl.signal,
        headers: { "Authorization": "Bearer " + key, "Content-Type": "application/json", "Idempotency-Key": "envio-reunion-" + envio + "-" + sufijo },
        body: JSON.stringify({ from: nombreRemitente + " <" + REMITENTE + ">", to: [para], reply_to: copia, subject: titulo.slice(0, 200), html: cuerpo(titulo1, intro),
          attachments: [{ filename: cancelar ? "cancelacion.ics" : "invitacion.ics", content: b64, content_type: "text/calendar; charset=utf-8; method=" + metodo }]
            .concat(logo ? [{ filename: logo.archivo, content: logo.b64, content_type: logo.tipo, content_id: "logo-empresa" }] : []) }),
      }).finally(() => clearTimeout(timer));
      const res = await resp.json().catch(() => ({}));
      return resp.ok ? (typeof res?.id === "string" ? res.id : "ok") : null;
    };
    let idCliente: string | null = null;
    if (cliente) {
      idCliente = await enviar(cliente, cancelar ? "Reunión cancelada" : "Le invitamos a una reunión", cancelar ? "Le informamos que la siguiente reunión fue cancelada. Disculpe las molestias." : "Será un gusto reunirnos con usted. Puede aceptar la invitación desde su correo para agregarla a su calendario.", "cliente");
      if (!idCliente) { await cerrar("fallido"); return respond(502, { error: "El proveedor de correo no aceptó la invitación. Intente de nuevo en unos minutos." }); }
    }
    const idCopia = await enviar(copia, cancelar ? "Copia de la cancelación" : "Copia de la invitación", (cliente ? "Se envió al cliente (" + cliente + ")" : "El cliente no tiene correo registrado; no se le envió") + ". Abra el archivo adjunto para guardarla en su calendario.", "copia");
    if (!idCliente && !idCopia) { await cerrar("fallido"); return respond(502, { error: "El proveedor de correo no aceptó la invitación. Intente de nuevo en unos minutos." }); }
    await cerrar("enviado", idCliente || idCopia);
    return respond(200, { estado: "enviado", cliente, copia, copia_enviada: !!idCopia, secuencia: Number(d.secuencia) || 0 });
  } catch (_) {
    await cerrar("fallido").catch(() => {});
    return respond(400, { error: "No se pudo enviar la invitación" });
  }
});
