# Gravity Wave OS — Plan de Supabase (Fase 2)

*Documento técnico · 14 dic 2026 · para Katherine (Gravity Wave Agency)*

> **Resumen en una línea:** pasamos de un archivo local (datos en un solo navegador) a una app web alojada con base de datos en la nube — para tener **respaldo automático, acceso desde cualquier dispositivo, entrada de leads y portal del cliente**, sin perder lo que ya construimos.

---

## 1. Qué resuelve esta fase

Estas son las brechas P0 de tu auditoría que **solo** se pueden cerrar con base de datos:

| Brecha | Hoy (local) | Con Supabase |
|---|---|---|
| #1 Datos en riesgo | Todo vive en localStorage de un navegador; borrar caché = perderlo todo | Respaldo automático en la nube, multi-dispositivo |
| #3 Leads desconectados | Los leads de tu checkup viven en una Google Sheet, aparte del OS | Entran directo al OS como prospectos, con su score y brief adentro |
| #7 El cliente no ve nada | No hay portal ni aprobación con fecha | Portal del cliente (fase 2b) con aprobación registrada |

Todo lo que ya hicimos (Gravity Score, reloj del contrato, reportes con KPIs, Observatorio) **se conserva** — solo cambia *dónde* se guardan los datos.

---

## 2. La arquitectura, en simple

**Hoy:**
```
[Archivo .html en tu iPad] ──guarda──> [localStorage del navegador]
```

**Fase 2:**
```
[App web (URL) en cualquier dispositivo] ──┐
[Tu checkup / brief en la web]           ──┼──> [Supabase: base de datos en la nube]
[Portal del cliente (2b)]                ──┘
```

**Tres piezas nuevas:**
1. **Supabase** — la base de datos (Postgres) + autenticación + API, todo administrado. Plan gratis generoso.
2. **Alojamiento** — la app deja de ser un archivo y pasa a ser una página web con URL (ej. `os.gravitywavepr.com`). Así entra desde iPad, laptop o celular, siempre sincronizada.
3. **Login** — tú entras con tu correo; cada quien ve solo lo que le toca (tú todo; un cliente, solo lo suyo).

---

## 3. Las tablas (esquema de la base de datos)

Diseñadas para calzar con el modelo que **ya construimos** en el OS. Las principales:

### `leads` — lo que entra de tu checkup y formulario
| Campo | Ejemplo |
|---|---|
| id, created_at | automático |
| nombre, negocio, email, teléfono, industria | del formulario |
| necesidad, cuándo_empezar, reto | del brief |
| origen | `checkup` / `brief` |
| gravity_score, gravity_dims (jsonb), respuestas | del checkup |
| estado | `nuevo` → `contactado` → `convertido` / `descartado` |

### `clients` — prospectos y clientes (el mismo flujo que hoy)
nombre, email, teléfono, industria, **estado** (`prospecto`/`activo`/`pausado`/`archivado`), paquete, mrr, término_contrato, depósito, **fecha_inicio, fecha_fin, día_pago** (tu reloj del contrato), drive_link, notas, **lead_id** (de qué lead nació).

### `gravity_diagnoses` — el historial del Gravity Score
client_id, fecha, respuestas (jsonb), dims (jsonb), score, nivel, fuerza_débil.
→ El diagnóstico más viejo = **línea base**; el más nuevo = actual. (Es tu `gravityHistory` de hoy, pero en la nube.)

### `client_kpis` — KPIs del onboarding (90 días)
client_id, nombre, línea_base, meta, actual.

### `reports` — reportes mensuales
client_id, mes, resumen, logros (jsonb), próximos_pasos (jsonb), notas, métricas (jsonb).

### `expenses`, `activity`, y el Observatorio
`expenses` (gastos con fechas), `activity` (bitácora por cliente), y las tablas del Observatorio (`observations`, `patterns`, `hypotheses`, `experiments`) siguen el mismo patrón: cada "lista" de hoy se vuelve una tabla.

> **Clave:** el lead trae su **Gravity Score y brief adentro**. Cuando lo conviertes a cliente, ese diagnóstico se vuelve su **línea base** automáticamente. Eso es exactamente lo que vende tu web: *"hablamos de tu reto con contexto, no desde cero."*

---

## 4. Cómo entran los leads (de tu Google Sheet al OS)

Hoy tu checkup y formulario envían a un **Google Apps Script → Google Sheet**. Tres formas de conectarlo, de menos a más limpio:

- **Opción A (rápida):** el Apps Script actual, además de escribir en la Sheet, hace un `POST` a Supabase con cada lead nuevo. Casi no tocamos tu web. *(Recomendada para empezar.)*
- **Opción B (sin tocar la web):** una sincronización programada lee la Sheet cada X horas y mete los leads nuevos a Supabase.
- **Opción C (la más limpia, a futuro):** tu checkup/formulario escriben **directo** a Supabase (vía una función segura), y la Sheet queda opcional.

Empezamos con **A**: mínimo cambio, leads en tiempo real dentro del OS.

---

## 5. Autenticación (tu login) y seguridad

- **Tu acceso:** entras con tu correo (enlace mágico o correo+contraseña de Supabase Auth).
- **Reglas de seguridad (RLS):** la base de datos solo deja leer/escribir a quien está autenticado. Los leads de la web pueden *entrar* (insertar) pero nadie puede *leerlos* sin tu login.
- **Portal del cliente (fase 2b):** cada cliente entra y ve **solo su** reporte y aprueba su contenido (con fecha registrada → alimenta el reloj de aprobación de 5 días).
- **Privacidad — a tener en cuenta:** los datos pasan a vivir en la nube (Supabase), ya no solo en tu iPad. Es el modelo normal y seguro de cualquier sistema real, pero es un cambio respecto al "100% local". Supabase cumple estándares de la industria (cifrado, RLS). Tú sigues siendo la dueña de los datos y se pueden exportar cuando quieras.

---

## 6. Alojamiento (la app pasa a tener URL)

Para multi-dispositivo y portal, la app se aloja como página web. Opciones (todas con plan gratis):
- **Vercel** o **Netlify** o **Cloudflare Pages** — subes la app y queda en una URL.
- Opcional: dominio propio, ej. **`os.gravitywavepr.com`**.
- Tengo herramientas en esta sesión para ayudarte a desplegar cuando lleguemos ahí.

---

## 7. Migración de tus datos actuales

No se pierde nada:
1. Usas el botón **Exportar** del OS actual → genera un archivo con todos tus datos.
2. Un script de una sola vez los carga a Supabase (clientes, diagnósticos, reportes, gastos).
3. Verificamos que todo cuadre antes de apagar la versión local.

Durante la transición, la app puede funcionar en **modo híbrido** (localStorage + Supabase) para que nunca te quedes sin acceso.

---

## 8. Fases concretas

| Fase | Qué se hace | Resultado |
|---|---|---|
| **2.0 Fundaciones** | Crear proyecto Supabase, crear las tablas, reglas de seguridad | Base lista |
| **2.1 App ↔ Supabase** | La app lee/escribe en Supabase (en vez de solo localStorage) + tu login | Multi-dispositivo + respaldo |
| **2.2 Migración** | Pasar tus datos actuales | Todo en la nube |
| **2.3 Leads** | Conectar checkup/brief (Opción A) | Leads entran al OS |
| **2.4 Alojamiento** | Desplegar en URL (+ dominio opcional) | Acceso desde cualquier equipo |
| **2.5 Portal cliente** | Login y vista del cliente + aprobación con fecha | Cierra brecha #7 |

Cada fase es independiente y no rompe lo anterior. Podemos parar en cualquier punto y ya tendrás valor.

---

## 9. Qué necesito de ti

1. **Crear una cuenta de Supabase** (gratis) en [supabase.com](https://supabase.com) y un proyecto nuevo. Me compartes **la URL del proyecto** y la **clave pública (anon key)**. ⚠️ La clave **de servicio (service_role) NO** me la compartas por chat; esa se guarda aparte de forma segura.
2. **Decidir el alojamiento** (Vercel / Netlify / Cloudflare) — o dejas que yo recomiende uno.
3. **¿Dominio propio?** (ej. `os.gravitywavepr.com`) — opcional, lo podemos añadir después.
4. **Acceso al Apps Script** de tu checkup (para la Opción A de leads) — cuando lleguemos a la fase 2.3.

---

## 10. Costos estimados

- **Supabase:** plan gratis cubre de sobra para empezar (500 MB de base de datos, 50K usuarios activos/mes). Si creces, el siguiente plan ronda **$25/mes**.
- **Alojamiento:** gratis (Vercel/Netlify/Cloudflare).
- **Dominio:** opcional, ~$12/año.
- **API de Claude (IA):** sigue siendo tu misma key, pago por uso (centavos por consulta).

**Para empezar: $0.**

---

## 11. Riesgos y cómo los manejamos

| Riesgo | Mitigación |
|---|---|
| Perder datos en la migración | Modo híbrido + verificación antes de apagar lo local |
| Curva técnica (no eres técnica) | Yo hago el trabajo; tú solo creas la cuenta y apruebas pasos |
| Dependencia de la nube | Exportación de datos siempre disponible; Postgres es estándar |
| Privacidad | RLS + cifrado; datos exportables; tú eres la dueña |

---

## Próximo paso inmediato

Cuando digas, arrancamos con la **Fase 2.0**: tú creas la cuenta de Supabase y me pasas la URL + anon key, y yo creo todas las tablas y reglas de seguridad. De ahí seguimos fase por fase.

*(Mientras tanto, si prefieres, puedo seguir con los módulos locales que faltan: #5 Inteligencia de mercado y #8 Módulos de servicios.)*
