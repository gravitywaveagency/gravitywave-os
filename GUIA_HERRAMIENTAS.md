# Guía simple de tus herramientas — Gravity Wave OS

*Para Katherine · en lenguaje sencillo · 14 dic 2026*

> **Lo más importante:** ahora hay 3 piezas trabajando juntas, pero **tú casi no las tocas.** Yo manejo lo técnico. Tu trabajo diario sigue siendo *solo usar la app*.

---

## Las 3 piezas (y quién hace qué)

| Pieza | Qué es (en simple) | Qué haces TÚ | Qué hago YO |
|---|---|---|---|
| 🗄️ **Supabase** | La **caja fuerte** de tus datos en la nube: clientes, leads, reportes, diagnósticos | Casi nada. A veces, mirar tus datos | Crear/ajustar tablas, seguridad, todo lo técnico |
| 🌐 **Vercel** | La **vitrina**: pone tu app en una dirección web (URL) para abrirla desde cualquier equipo | Guardar el link y abrirlo | Publicar y actualizar la app |
| ✦ **Gravity Wave OS** | Tu **sistema** (la app de siempre, ahora en la nube) | Entrar con tu login y usarla | Mejorarla, arreglar cosas |

Piénsalo así: **Supabase guarda, Vercel muestra, y tú trabajas en la app.**

---

## 🌐 Tu dirección web (¡ya está en vivo!)

### 👉 https://gravity-wave-os-gravity-team1.vercel.app

Guárdala como **favorito** en tu iPad, laptop y celular 🔖.

## Tu día a día (3 pasos)

1. Abres tu **dirección web** (la de arriba).
2. **Inicias sesión** con el **correo y contraseña** que creaste en Supabase (Authentication → Users).
3. **Usas el sistema** igual que antes — pero tus datos se guardan solos en la nube y los ves desde cualquier dispositivo.

Arriba a la derecha verás un indicador **☁️ sincronizado** (y el botón **Salir**).

Eso es todo. No hay que "manejar" Vercel ni Supabase para el trabajo normal.

> **Tu primer inicio de sesión:** la primera vez entrarás a un sistema "en blanco" (en la nube aún no hay datos). Si ya tenías información en el archivo de Documents, la pasamos así: en Documents abres el archivo → **Exportar**; luego en la web → **Importar** ese archivo. (Si empezaste de cero, no hace falta.)

---

## Cosas puntuales que quizás hagas (opcional)

### Ver tus datos directamente en Supabase
1. Entra a **supabase.com** → tu proyecto `gravity-wave-os`.
2. Menú izquierdo → **Table Editor** (ícono de tabla).
3. Ahí ves tus clientes, leads, etc. como una hoja de cálculo. *(Solo para mirar; lo normal es usar la app.)*

### Si olvidas tu contraseña de login
Se recupera desde la pantalla de login de la app ("¿Olvidaste tu contraseña?") — te llega un correo.

---

## Reglas de oro 🛟

1. **No borres** el proyecto de Supabase ni el de Vercel (ahí vive todo).
2. **Guarda** la contraseña de la base de datos (la que generaste al crear el proyecto) en un lugar seguro.
3. Tu **archivo viejo** (`GravityWave_OS.html` en Documents) **queda como respaldo offline** — no lo botes.
4. Si algo se ve raro, **mándame una captura** y lo arreglo. No tienes que resolver nada técnico tú.

---

## Qué ya está listo ✅

- App conectada a Supabase + **login** funcionando.
- Publicada en Vercel → tu **dirección web** (arriba).
- Sincronización en la nube (respaldo + multi-dispositivo).

## Qué sigue (lo hago yo)

- Conectar la **entrada de leads** de tu checkup → que caigan en el OS.
- Portal del cliente (que el cliente vea su reporte).
- Opcional: dominio propio, ej. **os.gravitywavepr.com** (en vez de la dirección larga).

Avísame cuando entres por primera vez y me cuentas cómo se ve. 🌊
