/* ═══════════════════════════════════════════════════════════════
   ARCHIVO GRAVITY WAVE · Comportamiento de documentos
   - Barra de herramientas (volver al Archivo, imprimir, vaciar)
   - Encabezado/pie de cada hoja con número Bates GWA-0000DDPP
   - Campos editables (.f, .fb) y casillas (.ck) guardados en este navegador
   Configuración por documento en <body data-doc data-col data-title data-cls>
═══════════════════════════════════════════════════════════════ */
(function () {
  const B = document.body;
  const pad = (n, w = 2) => String(n).padStart(w, '0');
  const DOC = pad(B.dataset.doc || '0');
  const COL = B.dataset.col || '';
  const TITLE = B.dataset.title || document.title;
  const CLS = B.dataset.cls || 'Confidencial';
  const ROOT = B.dataset.root || '../';
  const bates = p => 'GWA-0000' + DOC + pad(p);

  /* Barra */
  if (B.dataset.bar !== 'off') {
    const bar = document.createElement('div');
    bar.className = 'gwf-bar';
    bar.innerHTML =
      '<span class="mark">Gravity Wave</span>' +
      '<a href="' + ROOT + 'index.html">◂ Archivo central</a>' +
      '<span class="id">Doc ' + DOC + '</span><span>' + TITLE + '</span>' +
      '<span class="sp"></span><span class="saved" id="gwfSaved"></span>' +
      (document.querySelector('.f,.fb,.ck') ? '<button type="button" data-act="reset">Vaciar campos</button>' : '') +
      '<button type="button" data-act="print">Imprimir / PDF</button>';
    B.prepend(bar);
    bar.addEventListener('click', e => {
      const a = e.target.closest('[data-act]');
      if (!a) return;
      if (a.dataset.act === 'print') window.print();
      if (a.dataset.act === 'reset' && confirm('¿Vaciar todos los campos de este documento?')) reset();
    });
  }

  /* Encabezado y pie por hoja */
  const sheets = [...document.querySelectorAll('.sheet')];
  sheets.forEach((s, i) => {
    const h = document.createElement('div');
    h.className = 'runhead';
    h.innerHTML = '<span>Archivo Gravity Wave · Doc ' + DOC + ' · Colección ' + COL + '</span><span>Clasificación: ' + CLS + '</span>';
    const f = document.createElement('div');
    f.className = 'runfoot';
    f.innerHTML = '<span>' + TITLE + ' · Página ' + (i + 1) + ' de ' + sheets.length + '</span><span class="bates">' + bates(i + 1) + '</span>';
    s.prepend(h);
    s.append(f);
  });

  /* Encabezado y pie al imprimir (numeración por página física) */
  if (sheets.length) {
    const q = s => s.replace(/"/g, '\\"');
    const st = document.createElement('style');
    const small = "font-family:'Courier Prime',monospace;font-size:7.5pt;letter-spacing:.1em;color:#7D7688;";
    st.textContent =
      '@media print{@page{' +
      '@top-left{content:"ARCHIVO GRAVITY WAVE · DOC ' + DOC + ' · COLECCIÓN ' + q(COL.toUpperCase()) + '";' + small + '}' +
      '@top-right{content:"CLASIFICACIÓN: ' + q(CLS.toUpperCase()) + '";' + small + '}' +
      '@bottom-left{content:"' + q(TITLE) + ' · Página " counter(page) " de " counter(pages);' + small + '}' +
      '@bottom-right{content:"GWA-0000' + DOC + '" counter(page, decimal-leading-zero);' +
      "font-family:'Courier Prime',monospace;font-size:10pt;font-weight:700;color:#1A1624;}" +
      '}}';
    document.head.append(st);
  }

  /* Campos y casillas */
  const KEY = 'gwf:doc:' + DOC;
  const fields = [...document.querySelectorAll('.f, .fb')];
  const checks = [...document.querySelectorAll('.ck')];
  if (!fields.length && !checks.length) return;

  const orig = fields.map(el => el.textContent);
  const origCk = checks.map(el => el.dataset.on === '1');
  let saved = {};
  try { saved = JSON.parse(localStorage.getItem(KEY) || '{}'); } catch (e) { saved = {}; }

  const mark = (el, i) => el.classList.toggle('done', el.textContent.trim() !== '' && el.textContent !== orig[i]);
  const setCk = (el, on) => { el.dataset.on = on ? '1' : '0'; el.textContent = on ? '☒' : '☐'; };

  let timer;
  function save() {
    const data = { f: fields.map(el => el.textContent), c: checks.map(el => el.dataset.on === '1') };
    try { localStorage.setItem(KEY, JSON.stringify(data)); } catch (e) { /* almacenamiento no disponible */ }
    const s = document.getElementById('gwfSaved');
    if (s) { s.textContent = '✓ Guardado en este navegador'; clearTimeout(timer); timer = setTimeout(() => { s.textContent = ''; }, 1800); }
  }
  function reset() {
    try { localStorage.removeItem(KEY); } catch (e) { /* nada */ }
    fields.forEach((el, i) => { el.textContent = orig[i]; mark(el, i); });
    checks.forEach((el, i) => setCk(el, origCk[i]));
  }

  fields.forEach((el, i) => {
    el.contentEditable = 'true';
    el.spellcheck = false;
    if (saved.f && typeof saved.f[i] === 'string') el.textContent = saved.f[i];
    mark(el, i);
    el.addEventListener('input', () => { mark(el, i); save(); });
    el.addEventListener('focus', () => {
      if (el.textContent !== orig[i]) return;
      const r = document.createRange();
      r.selectNodeContents(el);
      const sel = window.getSelection();
      sel.removeAllRanges();
      sel.addRange(r);
    });
    if (el.classList.contains('f')) {
      el.addEventListener('keydown', e => { if (e.key === 'Enter') { e.preventDefault(); el.blur(); } });
    }
    el.addEventListener('paste', e => {
      e.preventDefault();
      const text = (e.clipboardData || window.clipboardData).getData('text/plain');
      document.execCommand('insertText', false, text);
    });
  });

  checks.forEach((el, i) => {
    setCk(el, saved.c && typeof saved.c[i] === 'boolean' ? saved.c[i] : origCk[i]);
    el.setAttribute('role', 'checkbox');
    el.tabIndex = 0;
    const toggle = () => { setCk(el, el.dataset.on !== '1'); save(); };
    el.addEventListener('click', toggle);
    el.addEventListener('keydown', e => { if (e.key === ' ' || e.key === 'Enter') { e.preventDefault(); toggle(); } });
  });
})();
