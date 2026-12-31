{
  const $ = s => document.querySelector(s), $$ = s => [...document.querySelectorAll(s)];
  const NS = 'http://www.w3.org/2000/svg';
  const make = (tag, props = {}, ...kids) => { const e = document.createElement(tag); Object.assign(e, props); e.append(...kids); return e; };
  const svg = (tag, attrs) => { const e = document.createElementNS(NS, tag); for (const k in attrs) e.setAttribute(k, attrs[k]); return e; };

  // ---- Language ---------------------------------------------------------------
  let lang = 'en';
  try { lang = localStorage.getItem('lang') ?? (navigator.language.startsWith('am') ? 'am' : 'en'); } catch {}
  const pick = o => o[lang];
  const english = new Map($$('[data-am]').map(e => [e, e.innerHTML]));
  const setLang = to => {
    lang = to === 'am' ? 'am' : 'en';
    document.documentElement.lang = lang;
    for (const [e, en] of english) e.innerHTML = lang === 'am' ? e.dataset.am : en;
    for (const i of $$('[data-shot]')) i.src = `img/${i.dataset.shot}_${lang}.webp`;
    for (const b of $$('[data-lang]')) b.setAttribute('aria-pressed', b.dataset.lang === lang);
    draw();
  };
  for (const b of $$('[data-lang]')) b.onclick = () => { try { localStorage.setItem('lang', b.dataset.lang); } catch {} setLang(b.dataset.lang); };

  // ---- Woven bands, one pattern for each month ----------------------------------
  const band = (box, month, main, tint, ink, cell = 4) => {
    const q = DATA.tibeb[month - 1], id = 'w' + Math.random().toString(36).slice(2), s = svg('svg', { width: '100%', height: 9 * cell, 'aria-hidden': true });
    const p = svg('pattern', { id, width: 12 * cell, height: 9 * cell, patternUnits: 'userSpaceOnUse' });
    for (let r = 0; r < 9; r++) for (let c = 0; c < 12; c++) {
      const ch = q[r > 4 ? 8 - r : r][c > 6 ? 12 - c : c];
      if (ch !== '.') p.append(svg('rect', { x: c * cell, y: r * cell, width: cell + .2, height: cell + .2, fill: { 1: main, 2: tint, 3: ink }[ch] }));
    }
    s.append(p, svg('rect', { width: '100%', height: '100%', fill: `url(#${id})` }));
    box.replaceChildren(s);
  };

  // ---- Now, in Addis Ababa ------------------------------------------------------
  const clock = new Intl.DateTimeFormat('en-GB', { timeZone: 'Africa/Addis_Ababa', year: 'numeric', month: 'numeric', day: 'numeric', hour: 'numeric', minute: 'numeric', hourCycle: 'h23' });
  const now = () => { const p = Object.fromEntries(clock.formatToParts(new Date()).map(x => [x.type, +x.value])); return { jdn: gregToJdn(p.year, p.month, p.day), h: p.hour, min: p.minute }; };
  const geez = n => (n >= 10 ? '፲፳፴'[Math.floor(n / 10) - 1] : '') + (n % 10 ? '፩፪፫፬፭፮፯፰፱'[n % 10 - 1] : '');
  const ethText = j => { const e = jdnToEth(j); return `${pick(DATA.months)[e.m - 1]} ${e.d}, ${e.y}`; };
  const gregText = j => { const g = jdnToGreg(j); return `${pick(DATA.gmonths)[g.m - 1]} ${g.d}, ${g.y}`; };
  const until = n => lang === 'am' ? (n === 0 ? 'ዛሬ' : n === 1 ? 'ነገ' : `${n} ቀን`) : n === 0 ? 'today' : n === 1 ? 'tomorrow' : `${n} days`;
  const put = (k, v) => { for (const e of $$(`[data-now="${k}"]`)) e.textContent = v; };

  const dots = $('#day-dots');
  if (dots) for (let i = 0; i < 48; i++) dots.append(make('i'));
  const tick = () => {
    const t = now(), e = jdnToEth(t.jdn), h = (t.h + 6) % 12 || 12, name = pick(DATA.months)[e.m - 1], day = pick(DATA.days)[weekday(t.jdn)], g = jdnToGreg(t.jdn);
    const next = [...holidays(e.y), ...holidays(e.y + 1)].find(x => x.jdn >= t.jdn);
    put('time', `${h}:${String(t.min).padStart(2, '0')}`);
    put('line', `${pick(DATA.periods)[Math.floor(((t.h + 18) % 24) / 6)]} · ${day} · ${name} ${e.d}`);
    put('western', `${t.h}:${String(t.min).padStart(2, '0')}`); put('day', e.d); put('weekday', day); put('month', `${name} ${e.y}`); put('greg', gregText(t.jdn)); put('geez', geez(e.d)); put('short', `${name} · ${day}`);
    put('monthday', `${name} ${e.d}`); put('year', e.y); put('gshort', `${pick(DATA.gmonths)[g.m - 1]} ${g.d}`);
    put('next', next.h[lang]); put('left', until(next.jdn - t.jdn));
    // The Ethiopian day begins at sunrise, six in the morning.
    const at = Math.floor(((t.h + 18) % 24 * 60 + t.min) / 30);
    if (dots) [...dots.children].forEach((d, i) => d.className = i < at ? 'past' : i === at ? 'at' : '');
  };

  // ---- The year as a flower -----------------------------------------------------
  const today = jdnToEth(now().jdn);
  let shown = { y: today.y, m: today.m };
  const flower = $('#flower'), petals = [];
  if (flower) {
    DATA.petals.forEach((d, i) => {
      const p = svg('path', { d, fill: DATA.colors[i], tabindex: 0, role: 'button' });
      p.onclick = () => { shown.m = i + 1; drawMonth(); };
      p.onkeydown = e => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); p.onclick(); } };
      petals.push(p); flower.append(p);
    });
    flower.append(svg('circle', { cx: 200, cy: 200, r: 42, fill: '#1D1512' }));
    const label = svg('text', { x: 200, y: 209, 'text-anchor': 'middle', fill: '#F8EDE2', 'font-size': 25, 'font-weight': 800 }); label.id = 'flower-year'; flower.append(label);
    $('#year-back').onclick = () => { shown.y--; drawMonth(); };
    $('#year-next').onclick = () => { shown.y++; drawMonth(); };
  }
  const drawMonth = () => {
    if (!flower) return;
    const { y, m } = shown, t = now().jdn, first = ethToJdn(y, m, 1), count = daysIn(y, m), color = DATA.colors[m - 1];
    petals.forEach((p, i) => { p.setAttribute('aria-label', pick(DATA.months)[i]); p.setAttribute('aria-pressed', i + 1 === m); });
    $('#flower-year').textContent = y;
    $('#month').style.setProperty('--c', color);
    $('#month-name').textContent = `${pick(DATA.months)[m - 1]} ${y}`;
    $('#month-range').textContent = `${gregText(first)} – ${gregText(first + count - 1)}`;
    band($('#month-band'), m, color, color + '88', '#1D1512');
    const here = holidays(y).filter(x => x.jdn >= first && x.jdn < first + count), marked = new Map(here.map(x => [x.jdn, x]));
    const grid = $('#month-days'); grid.replaceChildren();
    for (let i = 0; i < 7; i++) grid.append(make('b', { textContent: pick(DATA.short)[(i + 6) % 7] }));
    for (let i = (weekday(first) + 1) % 7; i > 0; i--) grid.append(make('span'));
    for (let d = 0; d < count; d++) {
      const j = first + d, x = marked.get(j), cell = make('span', { className: (x ? x.h.pub ? 'feast ' : 'minor ' : '') + (j === t ? 'now' : '') }, String(d + 1), make('small', { textContent: jdnToGreg(j).d }));
      if (x) cell.title = x.h[lang];
      grid.append(cell);
    }
    $('#month-list').replaceChildren(...here.map(x => make('li', {}, make('b', { textContent: jdnToEth(x.jdn).d }), make('span', { textContent: x.h[lang] }))));
    $('#month-none').hidden = here.length > 0;
  };

  // ---- Converter ----------------------------------------------------------------
  const ed = $('#eth-day'), em = $('#eth-month'), ey = $('#eth-year'), gd = $('#greg');
  let chosen = now().jdn;
  const drawConverter = () => {
    if (!ed) return;
    const e = jdnToEth(chosen), g = jdnToGreg(chosen), feast = holidays(e.y).filter(x => x.jdn === chosen).map(x => x.h[lang]).join(' · ');
    em.replaceChildren(...pick(DATA.months).map((n, i) => make('option', { value: i + 1, textContent: n, selected: i + 1 === e.m })));
    ed.replaceChildren(...Array.from({ length: daysIn(e.y, e.m) }, (_, i) => make('option', { value: i + 1, textContent: i + 1, selected: i + 1 === e.d })));
    if (document.activeElement !== ey) ey.value = e.y;
    if (document.activeElement !== gd) gd.value = `${g.y}-${String(g.m).padStart(2, '0')}-${String(g.d).padStart(2, '0')}`;
    $('#result-day').textContent = pick(DATA.days)[weekday(chosen)];
    $('#result-eth').textContent = ethText(chosen); $('#result-greg').textContent = gregText(chosen); $('#result-feast').textContent = feast;
  };
  if (ed) {
    const fromEth = () => { const y = +ey.value, m = +em.value; if (!Number.isInteger(y) || y < 1000 || y > 3000) return; chosen = ethToJdn(y, m, Math.min(+ed.value, daysIn(y, m))); drawConverter(); };
    ed.onchange = em.onchange = ey.oninput = fromEth; ey.onblur = drawConverter;
    gd.oninput = () => { const [y, m, d] = gd.value.split('-').map(Number); if (!(y >= 1008 && y <= 3000)) return; chosen = gregToJdn(y, m, d); drawConverter(); };
    $('#to-today').onclick = () => { chosen = now().jdn; drawConverter(); };
  }

  const draw = () => { tick(); drawMonth(); drawConverter(); };
  for (const b of $$('[data-band]')) band(b, +b.dataset.band, '#1D1512', '#1D151288', '#1D1512', 3);
  setLang(lang);
  setInterval(tick, 1000);
}
