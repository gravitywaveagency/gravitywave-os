# Gravity Wave Agency — sitio público (gravitywavepr.com)

Sitio estático de una sola página (HTML + CSS/JS inline) con las fuentes de marca.

## Estructura
- `index.html` — el sitio completo (landing + Business Checkup + formulario de brief).
- `assets/fonts/` — Gallant, Sherika, Beyond Comfort.
- `assets/*.svg` — logo, mark, orbit.
- `assets/icon/` — favicon + iconos de marca.
- `functions/api/lead.js` — (Cloudflare Pages Function) recibe el checkup y el brief.

## Backend de leads (Cloudflare)
- El front hace `POST /api/lead` con `URLSearchParams`.
- La función valida, guarda en **D1 `gravitywave-leads`** (tabla `leads`) y
  dispara el email vía el Worker `gravitywave-notify` (remitente avisos@gravitywavepr.com → gravitywave.agency@gmail.com).
- Tipos de lead: `brief` (contacto) y `checkup` (quiz con score/nivel).

> El código de `functions/api/lead.js` y sus *bindings* (D1 + email) viven en el
> proyecto de Cloudflare Pages. Al conectar este repo a Pages hay que incluir la
> función y mantener los bindings existentes. Probar en el *preview* antes de
> apuntar el dominio.
