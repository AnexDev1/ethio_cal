// Ethiopian calendar arithmetic, with the same rules as the app. Days are counted
// as Julian day numbers (jdn).
const mod = (a, b) => ((a % b) + b) % b;
const ethToJdn = (y, m, d) => 1724221 + 365 * (y - 1) + Math.floor(y / 4) + 30 * (m - 1) + d - 1;
const jdnToEth = j => {
  const r = j - 1724221, c = Math.floor(r / 1461), k = mod(r, 1461);
  const i = k < 365 ? 0 : k < 730 ? 1 : k < 1096 ? 2 : 3, n = k - [0, 365, 730, 1096][i];
  return { y: 4 * c + i + 1, m: Math.floor(n / 30) + 1, d: n % 30 + 1 };
};
const gregToJdn = (y, m, d) => Date.UTC(y, m - 1, d) / 864e5 + 2440588;
const jdnToGreg = j => { const t = new Date((j - 2440588) * 864e5); return { y: t.getUTCFullYear(), m: t.getUTCMonth() + 1, d: t.getUTCDate() }; };
const daysIn = (y, m) => m < 13 ? 30 : y % 4 === 3 ? 6 : 5;
/** 0 is Monday. */
const weekday = j => mod(j, 7);

/** Fasika by the Julian computus. */
const fasika = year => {
  const y = year + 8, a = y % 4, b = y % 7, c = y % 19, d = (19 * c + 15) % 30, e = (2 * a + 4 * b - d + 34) % 7;
  const m = Math.floor((d + e + 114) / 31), day = (d + e + 114) % 31 + 1;
  return day + Math.floor((153 * (m - 3) + 2) / 5) + 365 * (y + 4800) + Math.floor((y + 4800) / 4) - 32083;
};

const hijri = (() => {
  try { return new Intl.DateTimeFormat('en-u-ca-islamic-umalqura-nu-latn', { month: 'numeric', day: 'numeric', timeZone: 'UTC' }); } catch { return null; }
})();

const cache = {};
/** The holidays of an Ethiopian year, as [{jdn, h}] in order. */
function holidays(year) {
  if (cache[year]) return cache[year];
  const out = [], first = ethToJdn(year, 1, 1), easter = fasika(year), lunar = {};
  if (hijri) for (let j = first; j < ethToJdn(year + 1, 1, 1); j++) {
    const p = hijri.formatToParts(new Date((j - 2440588) * 864e5)), get = t => +p.find(x => x.type === t).value;
    (lunar[get('month') + '/' + get('day')] ??= []).push(j);
  }
  for (const h of DATA.holidays) {
    if (h.rule === 'fixed') out.push({ jdn: ethToJdn(year, h.m, h.d), h });
    else if (h.rule === 'genna') out.push({ jdn: ethToJdn(year, 4, year % 4 === 0 ? 28 : 29), h });
    else if (h.rule === 'easter') out.push({ jdn: easter + h.off, h });
    else if (h.rule === 'irreecha') { const from = ethToJdn(year, 1, 22); out.push({ jdn: from + 6 - weekday(from), h }); }
    else for (const j of lunar[h.m + '/' + h.d] ?? []) out.push({ jdn: j, h });
  }
  return cache[year] = out.sort((a, b) => a.jdn - b.jdn);
}
