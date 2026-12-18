// Construcción de invitaciones iCalendar (RFC 5545) para reuniones del ERP. Sin dependencias.
// Guatemala no usa horario de verano: hora local = UTC-6 todo el año.
const OFFSET_GT_MIN = 360;

export function escaparIcs(v) {
  return String(v ?? "").replace(/\r\n?/g, "\n").replace(/[\\;,]/g, (c) => "\\" + c).replace(/\n/g, "\\n");
}
// Pliega líneas a 75 octetos UTF-8 sin partir caracteres (RFC 5545, 3.1).
const enc = new TextEncoder();
export function plegar(linea) {
  const out = []; let actual = "", bytes = 0;
  for (const c of linea) {
    const b = enc.encode(c).length, max = out.length ? 74 : 75; // las continuaciones llevan un espacio inicial
    if (bytes + b > max) { out.push(actual); actual = ""; bytes = 0; }
    actual += c; bytes += b;
  }
  out.push(actual);
  return out.map((t, i) => (i ? " " + t : t)).join("\r\n");
}
export function utcIcs(fecha, hora, minutosExtra = 0) {
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(fecha), h = /^(\d{2}):(\d{2})$/.exec(hora);
  if (!m || !h) throw new Error("Fecha u hora inválida");
  const ms = Date.UTC(+m[1], +m[2] - 1, +m[3], +h[1], +h[2]) + (OFFSET_GT_MIN + minutosExtra) * 60000;
  const d = new Date(ms); if (isNaN(ms)) throw new Error("Fecha inválida");
  const p = (n) => String(n).padStart(2, "0");
  return `${d.getUTCFullYear()}${p(d.getUTCMonth() + 1)}${p(d.getUTCDate())}T${p(d.getUTCHours())}${p(d.getUTCMinutes())}00Z`;
}
const correoOk = (v) => typeof v === "string" && v.length <= 254 && /^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$/.test(v);
const nombreOk = (v) => String(v ?? "").replace(/["\\\r\n:;,]/g, " ").trim().slice(0, 80);

// datos: { uid, secuencia, metodo:'REQUEST'|'CANCEL', asunto, descripcion, lugar, fecha, hora, duracion,
//          organizador:{nombre,correo}, asistentes:[{nombre,correo}], ahora: Date }
export function crearIcs(d) {
  if (!["REQUEST", "CANCEL"].includes(d.metodo)) throw new Error("Método inválido");
  if (!correoOk(d.organizador?.correo)) throw new Error("Organizador inválido");
  const dur = Math.min(Math.max(Number(d.duracion) || 60, 15), 600);
  const ahora = d.ahora instanceof Date ? d.ahora : new Date();
  const p = (n) => String(n).padStart(2, "0");
  const stamp = `${ahora.getUTCFullYear()}${p(ahora.getUTCMonth() + 1)}${p(ahora.getUTCDate())}T${p(ahora.getUTCHours())}${p(ahora.getUTCMinutes())}${p(ahora.getUTCSeconds())}Z`;
  const l = [
    "BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Domus Terra//ERP//ES", "CALSCALE:GREGORIAN", "METHOD:" + d.metodo,
    "BEGIN:VEVENT",
    "UID:" + escaparIcs(d.uid),
    "SEQUENCE:" + Math.max(0, Math.floor(Number(d.secuencia) || 0)),
    "DTSTAMP:" + stamp,
    "DTSTART:" + utcIcs(d.fecha, d.hora),
    "DTEND:" + utcIcs(d.fecha, d.hora, dur),
    "SUMMARY:" + escaparIcs(String(d.asunto || "Reunión").slice(0, 200)),
  ];
  if (d.lugar) l.push("LOCATION:" + escaparIcs(String(d.lugar).slice(0, 200)));
  if (d.descripcion) l.push("DESCRIPTION:" + escaparIcs(String(d.descripcion).slice(0, 3000)));
  const org = nombreOk(d.organizador.nombre);
  l.push("ORGANIZER" + (org ? ';CN="' + org + '"' : "") + ":mailto:" + d.organizador.correo);
  for (const a of (d.asistentes || []).filter((x) => correoOk(x?.correo)).slice(0, 10)) {
    const cn = nombreOk(a.nombre);
    l.push("ATTENDEE" + (cn ? ';CN="' + cn + '"' : "") + ";ROLE=REQ-PARTICIPANT;PARTSTAT=NEEDS-ACTION;RSVP=TRUE:mailto:" + a.correo);
  }
  l.push("STATUS:" + (d.metodo === "CANCEL" ? "CANCELLED" : "CONFIRMED"), "TRANSP:OPAQUE");
  if (d.metodo === "REQUEST") l.push("BEGIN:VALARM", "ACTION:DISPLAY", "DESCRIPTION:" + escaparIcs(String(d.asunto || "Reunión").slice(0, 200)), "TRIGGER:-PT30M", "END:VALARM");
  l.push("END:VEVENT", "END:VCALENDAR");
  return l.map(plegar).join("\r\n") + "\r\n";
}
