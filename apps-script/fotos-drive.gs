/* Animaux Maison · Fotos de la Bitácora de Sesión → Google Drive
   Se pega en script.google.com y se publica como aplicación web:
     Ejecutar como: yo · Quién tiene acceso: cualquier usuario.
   El portal manda cada foto ya reducida. Este programa revisa que venga de tu sesión del portal,
   la guarda en tu Drive (Animaux Maison · Trabajos › mes › día y mascota) y devuelve el enlace.
   Al conectarlo desde el portal queda a nombre de esa cuenta; después solo acepta esa cuenta.
   (Para cambiarla: Configuración del proyecto › Propiedades de la secuencia de comandos › CORREO.)
   Las fotos nunca pasan por Supabase. */

const SB_URL = 'https://obnrfdphmjkfilfxvqym.supabase.co';
const SB_KEY = 'sb_publishable_Sy1dO6QIMxecx9kGXuPjmw_h7gOtMxs';
const RAIZ = 'Animaux Maison · Trabajos';

function doPost(e) {
  try {
    const p = JSON.parse(e.postData.contents);
    const correo = quien_(p.token);
    if (!correo) return sale_({ok: false, error: 'sesion'});
    const props = PropertiesService.getScriptProperties();
    const dueno = props.getProperty('CORREO');
    if (dueno && dueno !== correo) return sale_({ok: false, error: 'cuenta'});
    if (p.probar) { if (!dueno) props.setProperty('CORREO', correo); return sale_({ok: true, listo: true}); }
    if (!/^image\/(jpeg|png|webp)$/.test(p.tipo || '') || !p.datos) return sale_({ok: false, error: 'foto'});
    const bytes = Utilities.base64Decode(p.datos);
    if (bytes.length > 8 * 1024 * 1024) return sale_({ok: false, error: 'grande'});
    if (!dueno) props.setProperty('CORREO', correo);
    const fecha = /^\d{4}-\d{2}-\d{2}$/.test(p.fecha || '') ? p.fecha : Utilities.formatDate(new Date(), 'America/Puerto_Rico', 'yyyy-MM-dd');
    const cuando = p.cuando === 'despues' ? 'después' : 'antes';
    const lock = LockService.getScriptLock();
    lock.waitLock(20000);
    let carpeta;
    try { carpeta = sub_(sub_(raiz_(props), fecha.slice(0, 7)), fecha + ' · ' + (limpio_(p.carpeta) || 'Sesión')); }
    finally { lock.releaseLock(); }
    const nombre = fecha + ' · ' + (limpio_(p.mascota) || 'Mascota') + ' · ' + cuando + ' ' + Utilities.formatDate(new Date(), 'America/Puerto_Rico', 'HHmmss') + '.jpg';
    const f = carpeta.createFile(Utilities.newBlob(bytes, p.tipo, nombre));
    return sale_({ok: true, id: f.getId(), url: f.getUrl(), carpeta: carpeta.getUrl()});
  } catch (err) {
    return sale_({ok: false, error: 'falla'});
  }
}

// Para probar la dirección desde el portal
function doGet() { return sale_({ok: true, listo: true}); }

// Córrelo una vez desde el editor para darle permiso a Drive
function autorizar() { raiz_(PropertiesService.getScriptProperties()); UrlFetchApp.fetch(SB_URL + '/auth/v1/health', {headers: {apikey: SB_KEY}, muteHttpExceptions: true}); }

function quien_(token) {
  if (!token) return '';
  const r = UrlFetchApp.fetch(SB_URL + '/auth/v1/user', {headers: {apikey: SB_KEY, Authorization: 'Bearer ' + token}, muteHttpExceptions: true});
  if (r.getResponseCode() !== 200) return '';
  return String(JSON.parse(r.getContentText()).email || '').toLowerCase();
}
function raiz_(props) {
  const id = props.getProperty('CARPETA');
  if (id) { try { const c = DriveApp.getFolderById(id); if (!c.isTrashed()) return c; } catch (e) {} }
  const it = DriveApp.getFoldersByName(RAIZ), c = it.hasNext() ? it.next() : DriveApp.createFolder(RAIZ);
  props.setProperty('CARPETA', c.getId());
  return c;
}
function sub_(padre, nombre) { const it = padre.getFoldersByName(nombre); return it.hasNext() ? it.next() : padre.createFolder(nombre); }
function limpio_(t) { return String(t || '').replace(/[\\/:*?"<>|#\[\]]/g, ' ').replace(/\s+/g, ' ').trim().slice(0, 60); }
function sale_(x) { return ContentService.createTextOutput(JSON.stringify(x)).setMimeType(ContentService.MimeType.JSON); }
