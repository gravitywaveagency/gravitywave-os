# Conectar tu checkup/formulario web a los Leads del OS

Tu web (checkup y formulario "work with us") ya envía los datos a un **Google Apps Script**. Solo hay que agregarle unas líneas para que, además, los mande a tu base de datos (Supabase). Así cada prospecto aparece solo en la página **Leads** del OS.

> No se toca el diseño de tu web ni se rompe lo que ya hace. Solo se **añade** el envío a Supabase.

---

## Pasos

### 1. Abre tu Apps Script
- Es el script detrás de tu checkup. Suele estar en la **Google Sheet** donde caen tus respuestas → menú **Extensiones → Apps Script**.
- (Si tu web usa otro script, ábrelo en [script.google.com](https://script.google.com).)

### 2. Pega esta función
Copia esto **al final** del archivo (debajo de todo lo que ya hay):

```javascript
// ===== Enviar leads a Gravity Wave OS (Supabase) =====
function sendToGravityOS(e) {
  var p = (e && e.parameter) ? e.parameter : {};
  if (p.website) return;  // anti-bot (honeypot): si viene lleno, es spam -> ignorar
  var SB_URL = 'https://obnrfdphmjkfilfxvqym.supabase.co/rest/v1/leads';
  var SB_KEY = 'sb_publishable_Sy1dO6QIMxecx9kGXuPjmw_h7gOtMxs';
  var row;
  if (p.type === 'brief') {
    row = {
      nombre: p.name, negocio: p.company, email: p.email, telefono: p.phone,
      industria: p.industry, necesidad: p.need, cuando_empezar: p.when,
      reto: p.challenge, origen: 'brief', estado: 'nuevo'
    };
  } else if (p.type === 'checkup') {
    row = {
      gravity_score: p.score ? Number(p.score) : null,
      gravity_dims: {
        estrategia: Number(p.strategy) || null,
        inteligencia: Number(p.intelligence) || null,
        crecimiento: Number(p.growth) || null,
        digital: Number(p.digital) || null
      },
      gravity_respuestas: p.answers ? String(p.answers).split(',') : [],
      necesidad: p.weakest ? ('Fuerza más débil: ' + p.weakest) : null,
      origen: 'checkup', estado: 'nuevo'
    };
  } else {
    return;
  }
  try {
    UrlFetchApp.fetch(SB_URL, {
      method: 'post',
      contentType: 'application/json',
      headers: { 'apikey': SB_KEY, 'Prefer': 'return=minimal' },
      payload: JSON.stringify(row),
      muteHttpExceptions: true
    });
  } catch (err) {
    // Si falla, no interrumpe lo que ya hace tu web
  }
}
```

### 3. Llama la función desde tu `doPost`
Busca la función que ya tienes llamada **`doPost(e)`**. Justo después de `function doPost(e) {`, añade esta línea:

```javascript
  sendToGravityOS(e);
```

Queda algo así:
```javascript
function doPost(e) {
  sendToGravityOS(e);   // <-- línea nueva
  // ... todo lo que ya tenías sigue igual ...
}
```

### 4. Vuelve a desplegar
- Arriba a la derecha: **Deploy (Implementar) → Manage deployments (Administrar implementaciones)**.
- En tu implementación web, edítala (ícono de lápiz) → **Version: New version** → **Deploy**.
- *(Esto publica el cambio sin cambiar tu URL `/exec`.)*

---

## Probar
1. Entra a tu web y **llena el formulario "work with us"** con datos de prueba.
2. Abre el OS → **Leads** → dale **↻ Actualizar**.
3. Debe aparecer el prospecto con su info. 🎉

> **Nota:** el **formulario "work with us"** trae nombre, correo, reto, etc. → es tu lead real para contactar.
> El **checkup** es anónimo (solo trae el Gravity Score, sin nombre) — útil como dato, pero el valioso para contactar es el formulario.

Si te atoras encontrando el Apps Script o el `doPost`, mándame una captura y te guío. 🌊
