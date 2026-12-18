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

    const ident = await admin.from("identidad_empresa").select("datos").eq("empresa_id", empresa).maybeSingle();
    const cfg = (ident.data?.datos && typeof ident.data.datos === "object" ? ident.data.datos : {}) as Fila;
    const mail = (cfg.correoNotificaciones && typeof cfg.correoNotificaciones === "object" ? cfg.correoNotificaciones : {}) as Fila;
    const empresaNombre = texto(cfg.nombreEmpresa, 150) || texto(cfg.razonSocial, 150) || "Empresa";
    const nombreRemitente = (texto(mail.remitente, 120) || empresaNombre).replace(/[<>"\\\n\r,;:]/g, " ").trim().slice(0, 80) || "Empresa";
    const asunto = texto(r.asunto, 160), fecha = texto(r.fecha, 10), hora = texto(r.hora, 5), lugar = texto(r.lugar, 160), notas = texto(r.notas, 2000), proyNombre = texto(d.proyecto, 200);
    const cancelar = accion === "cancelar";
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
    const cuerpo = (intro: string) => '<div style="font-family:Arial,Helvetica,sans-serif;font-size:14px;line-height:1.6;color:#0A0A0A;max-width:600px">'
      + "<p>" + html(intro) + "</p><p><strong>" + html(asunto) + "</strong><br>" + html(fechaLarga(fecha, hora)) + (lugar ? "<br>Lugar: " + html(lugar) : "") + (proyNombre ? "<br>Proyecto: " + html(proyNombre) : "") + "</p>"
      + (notas && !cancelar ? '<p style="white-space:pre-line">' + html(notas) + "</p>" : "")
      + '<p style="white-space:pre-line">' + html(firma) + "</p></div>";
    const enviar = async (para: string, intro: string, sufijo: string) => {
      const ctl = new AbortController(), timer = setTimeout(() => ctl.abort(), 15000);
      const resp = await fetch("https://api.resend.com/emails", {
        method: "POST", signal: ctl.signal,
        headers: { "Authorization": "Bearer " + key, "Content-Type": "application/json", "Idempotency-Key": "envio-reunion-" + envio + "-" + sufijo },
        body: JSON.stringify({ from: nombreRemitente + " <" + REMITENTE + ">", to: [para], reply_to: copia, subject: titulo.slice(0, 200), html: cuerpo(intro),
          attachments: [{ filename: cancelar ? "cancelacion.ics" : "invitacion.ics", content: b64, content_type: "text/calendar; charset=utf-8; method=" + metodo }] }),
      }).finally(() => clearTimeout(timer));
      const res = await resp.json().catch(() => ({}));
      return resp.ok ? (typeof res?.id === "string" ? res.id : "ok") : null;
    };
    let idCliente: string | null = null;
    if (cliente) {
      idCliente = await enviar(cliente, cancelar ? "Le informamos que la siguiente reunión fue cancelada:" : "Le invitamos a la siguiente reunión. Puede aceptarla desde su correo para agregarla a su calendario:", "cliente");
      if (!idCliente) { await cerrar("fallido"); return respond(502, { error: "El proveedor de correo no aceptó la invitación. Intente de nuevo en unos minutos." }); }
    }
    const idCopia = await enviar(copia, (cancelar ? "Copia de la cancelación" : "Copia de la invitación") + (cliente ? " enviada a " + cliente : " (el cliente no tiene correo registrado)") + ". Abra el archivo adjunto para guardarla en su calendario.", "copia");
    if (!idCliente && !idCopia) { await cerrar("fallido"); return respond(502, { error: "El proveedor de correo no aceptó la invitación. Intente de nuevo en unos minutos." }); }
    await cerrar("enviado", idCliente || idCopia);
    return respond(200, { estado: "enviado", cliente, copia, copia_enviada: !!idCopia, secuencia: Number(d.secuencia) || 0 });
  } catch (_) {
    await cerrar("fallido").catch(() => {});
    return respond(400, { error: "No se pudo enviar la invitación" });
  }
});
