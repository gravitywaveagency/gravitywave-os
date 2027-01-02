/**
 * POST /api/lead — Cloudflare Pages Function
 * Recibe el Business Checkup y el Brief desde gravitywavepr.com,
 * guarda el lead en D1 (binding env.DB -> base "gravitywave-leads", tabla "leads")
 * y, para los briefs, dispara el aviso por email vía el Worker gravitywave-notify.
 *
 * NOTA: los nombres de binding (DB / NOTIFY / NOTIFY_URL) se ajustan a la
 * configuración real del proyecto Pages antes de ir a producción.
 */

const clean = (s) => (s == null ? "" : String(s)).replace(/[\r\n]+/g, " ").trim();

export async function onRequestPost({ request, env }) {
  try {
    // --- leer cuerpo (form-urlencoded o JSON) ---
    const ct = request.headers.get("content-type") || "";
    let d = {};
    if (ct.includes("application/json")) {
      d = await request.json();
    } else {
      const fd = await request.formData();
      for (const [k, v] of fd) d[k] = v;
    }

    // --- anti-spam: honeypot oculto "website" ---
    if (clean(d.website)) return Response.json({ ok: true });

    const tipo = clean(d.type) || "brief";
    const email = clean(d.email);
    const phone = clean(d.phone || d.telefono);

    // el checkup no pide correo; el brief sí requiere correo o teléfono
    if (tipo !== "checkup" && !email && !phone) {
      return Response.json({ ok: false, error: "Falta correo o teléfono" }, { status: 400 });
    }

    const country = request.headers.get("cf-ipcountry") || (request.cf && request.cf.country) || "";
    const ua = request.headers.get("user-agent") || "";
    const mensaje = d.challenge != null ? String(d.challenge).trim() : "";

    // --- guardar en D1 ---
    if (env.DB) {
      await env.DB.prepare(
        `INSERT INTO leads
           (tipo,nombre,email,empresa,telefono,servicio,presupuesto,mensaje,score,nivel,detalle,payload,ip_country,user_agent)
         VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?)`
      ).bind(
        tipo,
        clean(d.name),
        email,
        clean(d.company),
        phone,
        clean(d.need),
        clean(d.budget || d.presupuesto),
        mensaje,
        clean(d.score),
        clean(d.level),
        clean(d.weakest),
        JSON.stringify(d),
        country,
        ua
      ).run();
    }

    // --- email de aviso (solo briefs) ---
    if (tipo === "brief") {
      const notify = {
        nombre: clean(d.name),
        empresa: clean(d.company),
        email,
        telefono: phone,
        servicio: clean(d.need),
        cuando: clean(d.when),
        mensaje,
        pagina: clean(d.page),
      };
      try {
        if (env.NOTIFY && typeof env.NOTIFY.fetch === "function") {
          await env.NOTIFY.fetch("https://notify.internal/", {
            method: "POST",
            headers: { "content-type": "application/json" },
            body: JSON.stringify(notify),
          });
        } else if (env.NOTIFY_URL) {
          await fetch(env.NOTIFY_URL, {
            method: "POST",
            headers: { "content-type": "application/json" },
            body: JSON.stringify(notify),
          });
        }
      } catch (_) {
        /* no bloquear el guardado si el email falla */
      }
    }

    return Response.json({ ok: true });
  } catch (e) {
    return Response.json({ ok: false, error: String(e && e.message) }, { status: 500 });
  }
}

// GET /api/lead -> healthcheck
export const onRequestGet = () =>
  Response.json({ ok: true, service: "lead" });
