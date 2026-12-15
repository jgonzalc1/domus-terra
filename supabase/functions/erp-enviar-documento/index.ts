import { createClient } from "npm:@supabase/supabase-js@2.120.0";
import { PDFDocument, StandardFonts, rgb, type PDFFont, type PDFPage } from "npm:pdf-lib@1.17.1";

// Envía una cotización o factura por correo con el PDF adjunto.
// El navegador solo indica empresa, tipo e id: el destinatario y el contenido salen de la base de datos.
// La autorización (administrador + MFA), los límites y el registro los aplica erp_documento_reservar_envio.
const ORIGINS = new Set(["https://erp.domusterra.net", "https://jgonzalc1.github.io"]);
const URL_PROYECTO = "https://fzbevtsxdqzskqfqanyi.supabase.co";
const REMITENTE = "sistema@notificaciones.domusterra.net";

type Fila = Record<string, unknown>;
const texto = (v: unknown, max = 500) => typeof v === "string" ? v.slice(0, max) : (typeof v === "number" && Number.isFinite(v) ? String(v) : "");
const numero = (v: unknown) => { const n = Number(v); return Number.isFinite(n) ? n : 0; };
const correoValido = (v: unknown): v is string => typeof v === "string" && v.length <= 254 && /^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$/.test(v);
const html = (v: unknown) => texto(v, 6000).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]!));
export function dinero(n: number): string {
  const s = Math.abs(n).toFixed(2), [e, d] = s.split(".");
  return (n < 0 ? "-" : "") + "Q " + e.replace(/\B(?=(\d{3})+(?!\d))/g, ",") + "." + d;
}
// Las fuentes estándar del PDF solo cubren Latin-1 y algunos signos; lo demás se omite.
const EXTRA = new Set([..."—–‘’“”•…€™"]);
export function limpiar(v: unknown, max = 2000): string {
  return texto(v, max).normalize("NFC").replace(/\r\n?/g, "\n").split("").filter((c) => {
    const k = c.charCodeAt(0);
    return c === "\n" || (k >= 32 && k <= 126) || (k >= 160 && k <= 255) || EXTRA.has(c);
  }).join("");
}
export function partir(t: string, font: PDFFont, size: number, ancho: number): string[] {
  const out: string[] = [];
  for (const parrafo of limpiar(t, 6000).split("\n")) {
    let linea = "";
    for (const palabra of parrafo.split(/\s+/).filter(Boolean)) {
      let p = palabra;
      while (font.widthOfTextAtSize(p, size) > ancho) { // palabra más larga que la columna
        let i = p.length - 1;
        while (i > 1 && font.widthOfTextAtSize(p.slice(0, i), size) > ancho) i--;
        if (linea) { out.push(linea); linea = ""; }
        out.push(p.slice(0, i)); p = p.slice(i);
      }
      const prueba = linea ? linea + " " + p : p;
      if (font.widthOfTextAtSize(prueba, size) <= ancho) linea = prueba; else { if (linea) out.push(linea); linea = p; }
    }
    out.push(linea);
  }
  return out;
}

type Linea = { desc: string; cant: number; precio: number | null; importe: number };
type Documento = {
  tipo: "cotizacion" | "factura"; titulo: string; numero: string; fecha: string;
  cliente: { nombre: string; nit: string; direccion: string; correo: string; telefono: string };
  proyecto: string; lineas: Linea[]; subtotal: number; iva: number; total: number;
  notas: string; terminos: string[]; pago: string;
};
type Empresa = { nombre: string; razon: string; nit: string; direccion: string; telefono: string; email: string; web: string; logo: string };

const AZUL_OSCURO = rgb(0x0F / 255, 0x16 / 255, 0x23 / 255), AZUL = rgb(0x1A / 255, 0x56 / 255, 0xDB / 255);
const GRIS = rgb(0.29, 0.32, 0.38), GRIS_CLARO = rgb(0.94, 0.95, 0.96), BLANCO = rgb(1, 1, 1), NEGRO = rgb(0.04, 0.04, 0.04);

export async function crearPdf(doc: Documento, emp: Empresa): Promise<Uint8Array> {
  const pdf = await PDFDocument.create();
  pdf.setTitle(limpiar(doc.titulo + " " + doc.numero)); pdf.setAuthor(limpiar(emp.nombre)); pdf.setProducer("Domus Terra ERP"); pdf.setCreator("Domus Terra ERP");
  const f = await pdf.embedFont(StandardFonts.Helvetica), fb = await pdf.embedFont(StandardFonts.HelveticaBold);
  let logo: Awaited<ReturnType<typeof pdf.embedPng>> | null = null;
  const m = /^data:image\/(png|jpeg);base64,([A-Za-z0-9+/=]+)$/.exec(emp.logo);
  if (m && m[2].length <= 1_400_000) {
    try { const bytes = Uint8Array.from(atob(m[2]), (c) => c.charCodeAt(0)); logo = m[1] === "png" ? await pdf.embedPng(bytes) : await pdf.embedJpg(bytes); } catch { logo = null; }
  }
  const W = 612, H = 792, M = 48, ANCHO = W - 2 * M;
  let page: PDFPage = pdf.addPage([W, H]), y = H;
  const escribir = (t: string, x: number, yy: number, size = 10, font = f, color = NEGRO) => page.drawText(limpiar(t, 400), { x, y: yy, size, font, color });
  const derecha = (t: string, xr: number, yy: number, size = 10, font = f, color = NEGRO) => { const s = limpiar(t, 400); page.drawText(s, { x: xr - font.widthOfTextAtSize(s, size), y: yy, size, font, color }); };

  // Encabezado
  page.drawRectangle({ x: 0, y: H - 96, width: W, height: 96, color: AZUL_OSCURO });
  let xNombre = M;
  if (logo) { const esc = Math.min(72 / logo.height, 180 / logo.width), lh = logo.height * esc; page.drawImage(logo, { x: M, y: H - 48 - lh / 2, width: logo.width * esc, height: lh }); xNombre = M + logo.width * esc + 14; }
  const libre = W - M - 150 - xNombre, nom = limpiar(emp.nombre || "Empresa", 150);
  let tam = 16; while (tam > 9 && fb.widthOfTextAtSize(nom, tam) > libre) tam -= 0.5;
  escribir(nom, xNombre, H - 46, tam, fb, BLANCO);
  if (emp.razon && emp.razon !== emp.nombre) { const raz = partir(emp.razon, f, 9, libre)[0] || ""; escribir(raz, xNombre, H - 62, 9, f, rgb(0.79, 0.81, 0.85)); }
  derecha(doc.titulo.toUpperCase(), W - M, H - 44, 16, fb, BLANCO);
  derecha(doc.numero, W - M, H - 60, 10, f, rgb(0.79, 0.81, 0.85));
  derecha(doc.fecha, W - M, H - 74, 9, f, rgb(0.79, 0.81, 0.85));
  y = H - 120;

  // Emisor y cliente
  const datosEmp = [emp.nit ? "NIT: " + emp.nit : "", emp.direccion, [emp.telefono ? "Tel: " + emp.telefono : "", emp.email].filter(Boolean).join(" · "), emp.web].filter(Boolean);
  const datosCli = [doc.cliente.nombre, doc.cliente.nit ? "NIT: " + doc.cliente.nit : "", doc.cliente.direccion, [doc.cliente.telefono, doc.cliente.correo].filter(Boolean).join(" · "), doc.proyecto ? "Proyecto: " + doc.proyecto : ""].filter(Boolean);
  escribir("DE", M, y, 8, fb, GRIS); escribir(doc.tipo === "factura" ? "FACTURAR A" : "PARA", M + ANCHO / 2, y, 8, fb, GRIS);
  let y1 = y - 14, y2 = y - 14;
  for (const l of datosEmp) for (const p of partir(l, f, 9, ANCHO / 2 - 16)) { escribir(p, M, y1, 9); y1 -= 12; }
  for (const [i, l] of datosCli.entries()) for (const p of partir(l, i === 0 ? fb : f, 9, ANCHO / 2 - 8)) { escribir(p, M + ANCHO / 2, y2, 9, i === 0 ? fb : f); y2 -= 12; }
  y = Math.min(y1, y2) - 14;

  // Tabla
  const conPrecio = doc.lineas.some((l) => l.precio !== null);
  const cols = conPrecio ? { desc: M + 8, cant: M + ANCHO - 200, precio: M + ANCHO - 90, imp: M + ANCHO - 8 } : { desc: M + 8, cant: M + ANCHO - 110, precio: 0, imp: M + ANCHO - 8 };
  const anchoDesc = (conPrecio ? ANCHO - 230 : ANCHO - 140);
  const cabecera = () => {
    page.drawRectangle({ x: M, y: y - 6, width: ANCHO, height: 20, color: AZUL });
    escribir("Descripción", cols.desc, y, 9, fb, BLANCO); derecha("Cant.", cols.cant, y, 9, fb, BLANCO);
    if (conPrecio) derecha("Precio", cols.precio, y, 9, fb, BLANCO);
    derecha("Importe", cols.imp, y, 9, fb, BLANCO); y -= 22;
  };
  const nuevaPagina = () => { page = pdf.addPage([W, H]); y = H - M; };
  cabecera();
  for (const [i, l] of doc.lineas.entries()) {
    const lineas = partir(l.desc || "—", f, 9, anchoDesc), alto = lineas.length * 12 + 6;
    if (y - alto < 70) { nuevaPagina(); cabecera(); }
    if (i % 2 === 1) page.drawRectangle({ x: M, y: y - alto + 10, width: ANCHO, height: alto, color: GRIS_CLARO });
    lineas.forEach((t, k) => escribir(t, cols.desc, y - k * 12, 9));
    derecha(String(Number(l.cant.toFixed(4))), cols.cant, y, 9);
    if (conPrecio && l.precio !== null) derecha(dinero(l.precio), cols.precio, y, 9);
    derecha(dinero(l.importe), cols.imp, y, 9);
    y -= alto;
  }

  // Totales
  if (y < 110) nuevaPagina();
  page.drawLine({ start: { x: M + ANCHO - 230, y: y + 4 }, end: { x: M + ANCHO, y: y + 4 }, thickness: 0.8, color: GRIS }); y -= 12;
  const fila = (k: string, v: number, fuerte = false) => { escribir(k, M + ANCHO - 230, y, fuerte ? 11 : 9, fuerte ? fb : f, fuerte ? AZUL_OSCURO : GRIS); derecha(dinero(v), M + ANCHO - 8, y, fuerte ? 11 : 9, fuerte ? fb : f, fuerte ? AZUL_OSCURO : NEGRO); y -= fuerte ? 18 : 14; };
  fila("Subtotal", doc.subtotal);
  if (doc.iva > 0) fila("IVA", doc.iva);
  fila("Total", doc.total, true);
  y -= 10;

  // Notas, términos y pago
  const seccion = (titulo: string, lineas: string[]) => {
    const cuerpo = lineas.flatMap((t) => partir(t, f, 9, ANCHO));
    if (!cuerpo.some(Boolean)) return;
    if (y < 90 + Math.min(cuerpo.length, 6) * 12) nuevaPagina();
    escribir(titulo, M, y, 9, fb, AZUL_OSCURO); y -= 13;
    for (const t of cuerpo) { if (y < 60) nuevaPagina(); escribir(t, M, y, 9, f, GRIS); y -= 12; }
    y -= 8;
  };
  if (doc.notas) seccion("Notas", [doc.notas]);
  if (doc.terminos.length) seccion("Términos y condiciones", doc.terminos.map((t, i) => (i + 1) + ". " + t));
  if (doc.pago) seccion("Forma de pago", [doc.pago]);
  if (doc.tipo === "factura") seccion("Aviso", ["Documento generado por el ERP de " + (emp.nombre || "la empresa") + ". No sustituye la factura electrónica (FEL) certificada ante la SAT."]);

  // Pie de página
  const paginas = pdf.getPages();
  paginas.forEach((p, i) => {
    const pie = limpiar((emp.nombre || "Empresa") + " · " + doc.titulo + " " + doc.numero + " · Página " + (i + 1) + " de " + paginas.length);
    p.drawText(pie, { x: M, y: 28, size: 8, font: f, color: GRIS });
  });
  return await pdf.save();
}

export function armarCotizacion(c: Fila, cli: Fila | null, cfg: Fila): Documento {
  const items = Array.isArray(c.items) ? c.items as Fila[] : [];
  const conf = (cfg.cotizacionConfig && typeof cfg.cotizacionConfig === "object" ? cfg.cotizacionConfig : {}) as Fila;
  const terminos = texto(conf.terminos, 6000).split(/\r?\n/).map((t) => t.trim()).filter(Boolean);
  const vig = Number(conf.vigenciaDias);
  if (Number.isInteger(vig) && vig >= 1 && vig <= 3650) terminos.unshift("Esta cotización tiene una vigencia de " + vig + " días calendario a partir de la fecha de emisión.");
  return {
    tipo: "cotizacion", titulo: "Cotización", numero: texto(c.numero, 60) || "S/N", fecha: texto(c.fecha_display, 60) || texto(c.fecha, 20),
    cliente: { nombre: texto(c.cliente_nombre, 200) || texto(cli?.nombre, 200) || "Cliente", nit: texto(cli?.nit, 30), direccion: texto(cli?.direccion, 300), correo: texto(c.email, 254) || texto(cli?.email, 254), telefono: texto(c.tel, 40) || texto(cli?.telefono, 40) },
    proyecto: texto(c.proyecto, 200),
    lineas: items.slice(0, 300).map((it) => {
      const titulo = texto(it.titulo, 300), desc = texto(it.desc, 3000), cant = numero(it.cantidad) || 1;
      return { desc: titulo && desc ? titulo + " — " + desc : titulo || desc, cant, precio: null, importe: numero(it.sub) };
    }),
    subtotal: numero(c.total_sub), iva: numero(c.total_iva), total: numero(c.total_total),
    notas: texto(c.notas, 3000), terminos, pago: texto(conf.pago, 2000),
  };
}

export function fechaCorta(v: string): string { const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(v); return m ? m[3] + "/" + m[2] + "/" + m[1] : v; }

export function armarFactura(i: Fila, cli: Fila | null): Documento {
  const lineas = Array.isArray(i.lineas) ? i.lineas as Fila[] : [];
  const iva = numero(i.iva_monto), total = numero(i.total);
  return {
    tipo: "factura", titulo: "Factura", numero: texto(i.numero_factura, 60) || "S/N", fecha: fechaCorta(texto(i.fecha, 20)),
    cliente: { nombre: texto(i.cliente_nombre, 200) || texto(cli?.nombre, 200) || "Cliente", nit: texto(cli?.nit, 30) || "C/F", direccion: texto(cli?.direccion, 300), correo: texto(cli?.email, 254), telefono: texto(cli?.telefono, 40) },
    proyecto: "",
    lineas: lineas.slice(0, 300).map((l) => { const cant = numero(l.cant) || 1, precio = numero(l.precio); return { desc: texto(l.desc, 3000), cant, precio, importe: cant * precio }; }),
    subtotal: numero(i.base) || total - iva, iva, total, notas: texto(i.notas, 3000), terminos: [], pago: "",
  };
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
    const empresa = input?.empresa_id, tipo = input?.tipo, id = input?.documento_id;
    if (keys !== "documento_id,empresa_id,tipo" || typeof empresa !== "string" || !/^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/i.test(empresa) || (tipo !== "cotizacion" && tipo !== "factura") || typeof id !== "string" || !/^[A-Za-z0-9_.-]{1,120}$/.test(id)) return respond(400, { error: "Solicitud inválida" });
    const caller = createClient(url, anon, { global: { headers: { Authorization: "Bearer " + token } }, auth: { persistSession: false, autoRefreshToken: false } });
    const who = await caller.auth.getUser(token); if (who.error || !who.data.user) return respond(401, { error: "Sesión no válida" });
    const reserva = await caller.rpc("erp_documento_reservar_envio", { p_empresa: empresa, p_tipo: tipo, p_documento: id });
    if (reserva.error) {
      const c = reserva.error.code;
      const msg = c === "42501" ? "Requiere administrador de la empresa con doble factor" : c === "P0002" ? "Documento no encontrado. Guárdelo y espere a que se sincronice." : ["P0001", "22023"].includes(c ?? "") ? reserva.error.message : "No se pudo preparar el envío";
      return respond(c === "42501" ? 403 : c === "P0002" ? 404 : c === "P0001" ? 429 : 400, { error: msg });
    }
    envio = String(reserva.data?.envio_id || ""); const para = reserva.data?.destinatario;
    admin = createClient(url, service, { auth: { persistSession: false, autoRefreshToken: false } });
    if (!envio || !correoValido(para)) { await cerrar("fallido"); return respond(400, { error: "Destinatario no válido" }); }

    // Contenido desde la base de datos, siempre filtrado por empresa.
    const ident = await admin.from("identidad_empresa").select("datos,logo").eq("empresa_id", empresa).maybeSingle();
    const cfg = (ident.data?.datos && typeof ident.data.datos === "object" ? ident.data.datos : {}) as Fila;
    const mail = (cfg.correoNotificaciones && typeof cfg.correoNotificaciones === "object" ? cfg.correoNotificaciones : {}) as Fila;
    const replyTo = correoValido(mail.replyTo) ? mail.replyTo : correoValido(cfg.email) ? cfg.email : null;
    if (ident.error || !replyTo) { await cerrar("fallido"); return respond(400, { error: "Configure el correo de respuesta en Configuración → Correo antes de enviar." }); }
    const tabla = tipo === "cotizacion" ? "cotizaciones" : "ingresos";
    const fila = await admin.schema("erp_multi").from(tabla).select("*").eq("empresa_id", empresa).eq("id", id).maybeSingle();
    if (fila.error || !fila.data) { await cerrar("fallido"); return respond(404, { error: "Documento no encontrado" }); }
    const d = fila.data as Fila;
    const cli = d.cliente_id ? (await admin.schema("erp_multi").from("clientes").select("nombre,nit,direccion,email,telefono").eq("empresa_id", empresa).eq("id", String(d.cliente_id)).maybeSingle()).data as Fila | null : null;
    const emp: Empresa = { nombre: texto(cfg.nombreEmpresa, 150) || texto(cfg.razonSocial, 150), razon: texto(cfg.razonSocial, 200), nit: texto(cfg.nit, 30), direccion: texto(cfg.direccion, 300), telefono: texto(cfg.telefono, 40), email: texto(cfg.email, 254), web: texto(cfg.sitioWeb, 200), logo: texto(ident.data?.logo, 1_500_000) };
    const doc = tipo === "cotizacion" ? armarCotizacion(d, cli, cfg) : armarFactura(d, cli);
    const pdf = await crearPdf(doc, emp);
    let b64 = ""; for (let i = 0; i < pdf.length; i += 0x8000) b64 += String.fromCharCode(...pdf.subarray(i, i + 0x8000)); b64 = btoa(b64);

    const nombreRemitente = limpiar(texto(mail.remitente, 120) || emp.nombre || "Empresa", 120).replace(/[<>"\\\n\r,;:]/g, " ").trim().slice(0, 80) || "Empresa";
    const firma = texto(mail.firma, 2000) || ["Atentamente,", emp.nombre, emp.email, emp.telefono, emp.web].filter(Boolean).join("\n");
    const asunto = limpiar(doc.titulo + " " + doc.numero + (doc.proyecto ? " — " + doc.proyecto : "") + " | " + (emp.nombre || "Empresa"), 200).replace(/\n/g, " ");
    const intro = doc.tipo === "cotizacion"
      ? "Adjuntamos la cotización " + doc.numero + (doc.fecha ? " con fecha " + doc.fecha : "") + (doc.proyecto ? ", correspondiente al proyecto " + doc.proyecto : "") + "."
      : "Adjuntamos la factura " + doc.numero + (doc.fecha ? " con fecha " + doc.fecha : "") + ".";
    const cuerpo = '<div style="font-family:Arial,Helvetica,sans-serif;font-size:14px;line-height:1.6;color:#0A0A0A;max-width:600px">'
      + "<p>Estimado/a " + html(doc.cliente.nombre) + ":</p><p>" + html(intro) + "</p>"
      + "<p><strong>Total: " + html(dinero(doc.total)) + "</strong></p><p>Quedamos atentos a sus comentarios.</p>"
      + '<p style="white-space:pre-line">' + html(firma) + "</p>"
      + '<p style="font-size:12px;color:#6B7280">Para responder, use la opción Responder de su correo.</p></div>';
    const archivo = (doc.titulo + "-" + doc.numero).replace(/[^A-Za-z0-9_.-]+/g, "_").slice(0, 80) + ".pdf";
    const ctl = new AbortController(), timer = setTimeout(() => ctl.abort(), 15000);
    const r = await fetch("https://api.resend.com/emails", {
      method: "POST", signal: ctl.signal,
      headers: { "Authorization": "Bearer " + key, "Content-Type": "application/json", "Idempotency-Key": "envio-documento-" + envio },
      body: JSON.stringify({ from: nombreRemitente + " <" + REMITENTE + ">", to: [para], reply_to: replyTo, subject: asunto, html: cuerpo, attachments: [{ filename: archivo, content: b64 }] }),
    }).finally(() => clearTimeout(timer));
    const res = await r.json().catch(() => ({}));
    if (!r.ok) { await cerrar("fallido"); return respond(502, { error: "El proveedor de correo no aceptó el mensaje. Intente de nuevo en unos minutos." }); }
    await cerrar("enviado", typeof res?.id === "string" ? res.id : null);
    return respond(200, { estado: "enviado", destinatario: para });
  } catch (_) {
    await cerrar("fallido").catch(() => {});
    return respond(400, { error: "No se pudo enviar el documento" });
  }
});
