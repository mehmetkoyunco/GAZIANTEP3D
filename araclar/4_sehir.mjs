// Gercek harita verisinden butun sehri uretir. Sehir 480 m'lik parcalara bolunur; oyun surdukce yalniz yakindakileri yukler.
//   node --max-old-space-size=1000 4_sehir.mjs <veri> <oyun/veri> <ayar.json>        PARCA=27_25,28_25 : yalniz bu parcalar
// Cikti: veri/p/i_j.geo (binalar, yol cizgileri, duvar carpismasi; zstd), veri/p/i_j.esy (esyalar), oyun/veri/uzak.* (uzaktan gorunen butun sehir),
//        oyun/veri/yollar.bin + adlar.json (butun sokaklar), veri/c_* (5_zemin.py icin cizim verisi)
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import zlib from 'node:zlib';
import { yolAc } from './yol_ac.mjs';
import { kotKur } from './kot.mjs';
import { yapiKur } from './yapi.mjs';
import { trafikKur, seritler, PARK_ORTA, tohum, ortaNokta } from './trafik.mjs';
import { belediye, sade } from './belediye.mjs';
import { enKesit, govdeAyir } from './en_kesit.mjs';
import { levhaKur, kasisKur, parkYeri } from './levha.mjs';
import { yayaAg } from './yaya.mjs';
import { hatKur } from './tram_hat.mjs';
import { katKur } from './kat.mjs';
import { mahalleler, icte as mahIcte } from './mahalle.mjs';
import { isletmeKur, dukkanBol, dukkanOnu, icNo, ogrenciPay, karisimKur, siklik, dukkanPay, OFIS, OFB, NO, sanayiKapi, camekan } from './isletme.mjs';
import { parselKur, parselYap } from './parsel.mjs';
import { ozelKur } from './ozel.mjs';
import { ozelYapKur } from './ozel_yap.mjs';
import { tasarim } from './tasar.mjs';
import { parkKur } from './park.mjs';
import { otoparkAlan, otoparkKur } from './otopark.mjs';
import { OZEL_PARK, PARK_YOL, GENISLIK, camli } from './park_ozel.mjs';
import { kesit, yolAyir, tramUzak, tramKopru, tramKur, tramYaz, tramEngel, PER_IC } from './tramvay.mjs';
os.setPriority(os.constants.priority.PRIORITY_BELOW_NORMAL);

const [V, OUT, AY] = process.argv.slice(2);
const A = JSON.parse(fs.readFileSync(AY)), UX = A.UZAK_X, UZ = A.UZAK_Z, UB = A.UZAK_BOY, PB = A.PARCA, PN = UB / PB, KB = A.KARE, HN = UB / A.HUCRE + 1;
const oku = (n, T) => { const b = fs.readFileSync(path.join(V, n)); const u = new Uint8Array(b.length); u.set(b); return new T(u.buffer); };
const js = (n) => JSON.parse(fs.readFileSync(path.join(V, n)));
let dug = oku('dugum.f32', Float32Array), ref = oku('yol_ref.i32', Int32Array), bas = oku('yol_bas.i32', Int32Array), etk = oku('yol_etiket.i32', Int32Array);
{ // hanlar: haritada kaymis kavsagi yerine alir (dugum: [no, x, z]), kapinin onune yola kose ekler (nokta: [yol, kacinci koseden sonra, x, z])
  const H = js('han_alan.json'); for (const [n, x, z] of H.dugum || []) { dug[n * 2] = x; dug[n * 2 + 1] = z; }
  const E = (H.nokta || []).sort((a, b) => a[0] - b[0] || a[1] - b[1]); if (E.length) {
    const d2 = new Float32Array(dug.length + E.length * 2), r2 = new Int32Array(ref.length + E.length), b2 = new Int32Array(bas.length); d2.set(dug); let s = 0;
    E.forEach(([w, i, x, z], k) => { const p = bas[w] + i + 1; r2.set(ref.subarray(s, p), s + k); r2[p + k] = dug.length / 2 + k; d2[dug.length + k * 2] = x; d2[dug.length + k * 2 + 1] = z; s = p; }); r2.set(ref.subarray(s), s + E.length);
    let k = 0; for (let i = 0; i < bas.length; i++) { while (k < E.length && E[k][0] < i) k++; b2[i] = bas[i] + k; } dug = d2; ref = r2; bas = b2;
  }
}
{ const H = js('kent_alan.json'); for (const [n, x, z] of H.dugum || []) { dug[n * 2] = x; dug[n * 2 + 1] = z; } for (const [w, o] of H.etiket || []) etk[w] = etk[o]; } // buyuk yapilarin onunde haritada kaymis yol noktasi ve eskimis yol turu (fotograftan)
const etiket = js('etiket.json'), nokta = js('nokta.json'), iliski = js('iliski.json');
const Y5 = oku('yuk5.i16', Int16Array), nds = oku('ndsm.f32', Float32Array), DN = UB / 30 + 1;
fs.mkdirSync(OUT, { recursive: true }); fs.mkdirSync(path.join(V, 'p'), { recursive: true });
const t0 = Date.now(), log = (...a) => console.log(((Date.now() - t0) / 1000).toFixed(1) + 's', `[${(process.memoryUsage().rss / 1048576).toFixed(0)} MB]`, ...a);

// ---------- yardimcilar
function rng(s) { s = (s * 2654435761) >>> 0; return () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
const kls = (v, a, b) => v < a ? a : v > b ? b : v;
const yum = (a, b, v) => { v = kls((v - a) / (b - a), 0, 1); return v * v * (3 - 2 * v); };
function yuk(x, z) { // arazi agiyla ayni ucgen aradegeri
  const fx = (x - UX) / 5, fz = (z - UZ) / 5, i = kls(Math.floor(fx), 0, HN - 2), j = kls(Math.floor(fz), 0, HN - 2), u = kls(fx - i, 0, 1), v = kls(fz - j, 0, 1), k = j * HN + i, a = Y5[k], b = Y5[k + 1], c = Y5[k + HN], d = Y5[k + HN + 1];
  return (u + v <= 1 ? a + u * (b - a) + v * (c - a) : d + (1 - u) * (c - d) + (1 - v) * (b - d)) / 50;
}
function izg(g, n, h, x, z) { const fx = (x - UX) / h, fz = (z - UZ) / h, i = kls(Math.floor(fx), 0, n - 2), j = kls(Math.floor(fz), 0, n - 2), u = kls(fx - i, 0, 1), v = kls(fz - j, 0, 1), k = j * n + i; return (g[k] * (1 - u) + g[k + 1] * u) * (1 - v) + (g[k + n] * (1 - u) + g[k + n + 1] * u) * v; }
const ndsm = (x, z) => izg(nds, DN, 30, x, z);
const icinde = (x, z, p = 0) => x >= UX + p && z >= UZ + p && x < UX + UB - p && z < UZ + UB - p;
const parcaNo = (x, z) => kls(Math.floor((z - UZ) / PB), 0, PN - 1) * PN + kls(Math.floor((x - UX) / PB), 0, PN - 1);
const alan = (r) => { let s = 0; for (let i = 0, n = r.length; i < n; i += 2) { const j = (i + 2) % n; s += r[i] * r[j + 1] - r[j] * r[i + 1]; } return s / 2; };
function temizle(r, yon) { // tekrar eden ve ayni dogrudaki noktalari at, yonu duzelt
  let p = []; for (let i = 0; i < r.length; i += 2) p.push([r[i], r[i + 1]]);
  for (let tur = 0; tur < 3; tur++) {
    const q = [];
    for (let i = 0; i < p.length; i++) {
      const a = q.length ? q[q.length - 1] : p[(i + p.length - 1) % p.length], b = p[i], c = p[(i + 1) % p.length];
      if (Math.hypot(b[0] - a[0], b[1] - a[1]) < .08) continue;
      const L = Math.hypot(c[0] - a[0], c[1] - a[1]);
      if (L > .01 && Math.abs((b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])) / L < .06 && (b[0] - a[0]) * (c[0] - b[0]) + (b[1] - a[1]) * (c[1] - b[1]) > 0) continue;
      q.push(b);
    }
    if (q.length === p.length) break; p = q;
  }
  if (p.length < 3) return null;
  let o = p.flat(); const s = alan(o); if (Math.abs(s) < 4) return null;
  if ((s > 0) !== (yon > 0)) { o = []; for (let i = p.length - 1; i >= 0; i--) o.push(p[i][0], p[i][1]); }
  return o;
}
function icte(r, x, z) { let c = false; for (let i = 0, n = r.length, j = n - 2; i < n; j = i, i += 2) if ((r[i + 1] > z) !== (r[j + 1] > z) && x < (r[j] - r[i]) * (z - r[i + 1]) / (r[j + 1] - r[i + 1]) + r[i]) c = !c; return c; }
const kutu = (r) => { let a = 1e9, b = 1e9, c = -1e9, d = -1e9; for (let i = 0; i < r.length; i += 2) { a = Math.min(a, r[i]); c = Math.max(c, r[i]); b = Math.min(b, r[i + 1]); d = Math.max(d, r[i + 1]); } return [a, b, c, d]; };
const orta = (r) => { const k = kutu(r); let x = 0, z = 0, s = 0; const ox = k[0], oz = k[1]; for (let i = 0, n = r.length; i < n; i += 2) { const j = (i + 2) % n, w = (r[i] - ox) * (r[j + 1] - oz) - (r[j] - ox) * (r[i + 1] - oz); s += w; x += (r[i] + r[j] - 2 * ox) * w; z += (r[i + 1] + r[j + 1] - 2 * oz) * w; } return [ox + x / (3 * s), oz + z / (3 * s)]; };
function doe(r) { // en kucuk donuk dikdortgen: merkez, eksen, boylar
  let en = null;
  for (let i = 0, n = r.length; i < n; i += 2) {
    const j = (i + 2) % n; let dx = r[j] - r[i], dz = r[j + 1] - r[i + 1]; const L = Math.hypot(dx, dz); if (L < .5) continue; dx /= L; dz /= L;
    let a = 1e9, b = -1e9, c = 1e9, d = -1e9;
    for (let k = 0; k < n; k += 2) { const u = r[k] * dx + r[k + 1] * dz, v = -r[k] * dz + r[k + 1] * dx; a = Math.min(a, u); b = Math.max(b, u); c = Math.min(c, v); d = Math.max(d, v); }
    const S = (b - a) * (d - c); if (!en || S < en.S) { const u = (a + b) / 2, v = (c + d) / 2; en = { S, x: u * dx - v * dz, z: u * dz + v * dx, dx, dz, a: b - a, b: d - c }; }
  }
  return en;
}
function kulak(r, delik) { // kulak kesme ucgenleme (delikler kopruyle birlestirilir)
  let p = []; for (let i = 0; i < r.length; i += 2) p.push([r[i], r[i + 1]]);
  for (const h of (delik || []).map((h) => { const q = []; for (let i = 0; i < h.length; i += 2) q.push([h[i], h[i + 1]]); return q; }).sort((a, b) => Math.max(...b.map((v) => v[0])) - Math.max(...a.map((v) => v[0])))) {
    let hi = 0; h.forEach((v, i) => { if (v[0] > h[hi][0]) hi = i; });
    let en = -1, ed = 1e18; const H = h[hi];
    for (let i = 0; i < p.length; i++) {
      const d = (p[i][0] - H[0]) ** 2 + (p[i][1] - H[1]) ** 2; if (d >= ed) continue;
      let ok = true;
      for (const R of [p, h]) for (let k = 0; k < R.length && ok; k++) { const a = R[k], b = R[(k + 1) % R.length]; if (a === p[i] || b === p[i] || a === H || b === H) continue; if (kesis(p[i], H, a, b)) ok = false; }
      if (ok) { ed = d; en = i; }
    }
    if (en < 0) continue;
    const q = []; for (let i = 0; i <= h.length; i++) q.push(h[(hi + i) % h.length]);
    p = [...p.slice(0, en + 1), ...q, p[en], ...p.slice(en + 1)];
  }
  const idx = p.map((_, i) => i), t = []; let guard = 0, i = 0;
  const cr = (a, b, c) => (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]);
  while (idx.length > 3 && guard < idx.length * 2) {
    const n = idx.length, ia = idx[(i + n - 1) % n], ib = idx[i % n], ic = idx[(i + 1) % n], a = p[ia], b = p[ib], c = p[ic];
    let kul = cr(a, b, c) > 1e-6;
    if (kul) for (const k of idx) { if (k === ia || k === ib || k === ic) continue; const v = p[k]; if ((v[0] === a[0] && v[1] === a[1]) || (v[0] === b[0] && v[1] === b[1]) || (v[0] === c[0] && v[1] === c[1])) continue; if (cr(a, b, v) >= 0 && cr(b, c, v) >= 0 && cr(c, a, v) >= 0) { kul = false; break; } }
    if (kul || guard > n + 2) { if (kul || cr(a, b, c) > 0) t.push(ia, ib, ic); idx.splice(i % n, 1); guard = 0; i = Math.max(0, (i % n) - 1); } else { i = (i + 1) % n; guard++; }
  }
  if (idx.length === 3) t.push(...idx);
  return { p, t };
}
function kesis(a, b, c, d) { const o = (p, q, r) => Math.sign((q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])); return o(a, b, c) !== o(a, b, d) && o(c, d, a) !== o(c, d, b); }
class Dizi { // buyuyen tipli dizi
  constructor(T, n = 4096) { this.a = new T(n); this.n = 0; }
  ek(...v) { if (this.n + v.length > this.a.length) { const b = new this.a.constructor(Math.max(this.a.length * 2, this.n + v.length)); b.set(this.a); this.a = b; } for (let i = 0; i < v.length; i++) this.a[this.n++] = v[i]; }
  get son() { return this.a.subarray(0, this.n); }
}
function csr(h, adet, kut) { // kare izgara: her hucrede hangi kutular var. kut(i, K): K = [x0, z0, x1, z1]
  const n = Math.ceil(UB / h), b = new Int32Array(n * n + 1), K = [0, 0, 0, 0];
  const gez = (f) => { for (let i = 0; i < adet; i++) { kut(i, K); const x0 = Math.floor((K[0] - UX) / h), z0 = Math.floor((K[1] - UZ) / h), x1 = Math.floor((K[2] - UX) / h), z1 = Math.floor((K[3] - UZ) / h); if (x1 < 0 || z1 < 0 || x0 >= n || z0 >= n) continue; for (let j = Math.max(0, z0); j <= Math.min(n - 1, z1); j++) for (let q = Math.max(0, x0); q <= Math.min(n - 1, x1); q++) f(j * n + q, i); } };
  gez((c) => { b[c + 1]++; }); for (let c = 0; c < n * n; c++) b[c + 1] += b[c];
  const yer = b.slice(0, n * n), l = new Int32Array(b[n * n]); gez((c, i) => { l[yer[c]++] = i; });
  return { h, n, b, l, ux: UX, uz: UZ, al(x, z) { const i = Math.floor((x - UX) / h), j = Math.floor((z - UZ) / h); return i < 0 || j < 0 || i >= n || j >= n ? -1 : j * n + i; } };
}
function segU(x, z, a, b, c, d) { const vx = c - a, vz = d - b, L = vx * vx + vz * vz; let t = L ? ((x - a) * vx + (z - b) * vz) / L : 0; t = t < 0 ? 0 : t > 1 ? 1 : t; const p = x - a - t * vx, q = z - b - t * vz; return Math.sqrt(p * p + q * q); }

// ---------- haritadan sekiller
const cizgi = (w) => { const o = []; for (let i = bas[w]; i < bas[w + 1]; i++) o.push(dug[ref[i] * 2], dug[ref[i] * 2 + 1]); return o; };
const kapali = (w) => bas[w + 1] - bas[w] > 3 && ref[bas[w]] === ref[bas[w + 1] - 1];
function halkalar(uye) { // iliski parcalarini halkalara birlestir
  const par = uye.map((w) => Array.from(ref.subarray(bas[w], bas[w + 1]))).filter((a) => a.length > 1), son = [];
  while (par.length) { let h = par.pop(), d = true; while (d && h[0] !== h[h.length - 1]) { d = false; for (let i = 0; i < par.length; i++) { const q = par[i], e = h[h.length - 1]; if (q[0] === e) h = h.concat(q.slice(1)); else if (q[q.length - 1] === e) h = h.concat(q.slice(0, -1).reverse()); else continue; par.splice(i, 1); d = true; break; } } if (h[0] === h[h.length - 1] && h.length > 3) son.push(h.flatMap((n) => [dug[n * 2], dug[n * 2 + 1]])); }
  return son;
}
const sekil = []; // {t, r, d}
for (let w = 0; w < etk.length; w++) { const t = etiket[etk[w]]; if (kapali(w) && !t.highway && Object.keys(t).length) sekil.push({ t, r: cizgi(w), d: [], w }); }
for (const I of iliski) if (I.t.type === 'multipolygon') { const dis = halkalar(I.m.filter((m) => m[1] !== 'inner').map((m) => m[0])), ic = halkalar(I.m.filter((m) => m[1] === 'inner').map((m) => m[0])); for (const r of dis) { const q = ic.filter((h) => icte(r, h[0], h[1])); sekil.push({ t: I.t, r, d: q, il: I.id }); } }

const ibadet = nokta.filter((n) => n.t.amenity === 'place_of_worship');
const yesiller = [], sular = [], ozel = [], binalar = [], ANIT = ['cami_alan.json', 'han_alan.json', 'kent_alan.json'].map((a) => JSON.parse(fs.readFileSync(path.join(V, a)))), HAN = ANIT[1], KENT = ANIT[2], hanSil = new Set([...HAN.sil, ...KENT.sil]); // ANIT: fotograflardan ayrica modellenen yapilar (9_cami.py, 17_han.py, 21_kent.mjs)
for (const s of sekil) {
  const t = s.t;
  if ((t.building && t.building !== 'no') || t['building:part'] || s.w === 54668) { // 54668: Cengiz Gokcek hastanesinin duvar cizgisi, haritada yalniz 'hastane' diye isaretli
    if ((t['building:part'] && !t.building) || hanSil.has(s.w) || hanSil.has(-s.il)) continue; // hanlarin ve carsinin haritadaki binalari: yerlerine modelleri gelir
    const r = temizle(s.r, 1); if (!r) continue;
    const S = alan(r); if (S < 9) continue; const [x, z] = orta(r), an = ANIT.find((a) => a.merkez && S > 300 && Math.hypot(a.merkez[0] - x, a.merkez[1] - z) < 12);
    if (an) { const q = temizle(an.r, 1) || temizle([...an.r].reverse().flatMap((v, i, a) => i % 2 ? [] : [a[i + 1], v]), 1), [X, Z] = orta(q); binalar.push({ t, r: q, d: [], S: alan(q), x: X, z: Z, anit: true }); console.log('anit:', t.name, alan(q).toFixed(0), 'm2'); continue; }
    binalar.push({ t, r, d: s.d.map((h) => temizle(h, -1)).filter((h) => h && -alan(h) > 9), S, x, z });
  } else if (t.natural === 'water' || t.waterway === 'riverbank' || t.landuse === 'reservoir') { const r = temizle(s.r, 1); if (r) sular.push(r); }
  else if (/^(park|garden|golf_course|nature_reserve|pitch|playground)$/.test(t.leisure || '') || /^(grass|forest|cemetery|recreation_ground|village_green|meadow|orchard|flowerbed)$/.test(t.landuse || '') || /^(wood|scrub|grassland|heath)$/.test(t.natural || '') || t.tourism === 'zoo') {
    const r = temizle(s.r, 1); if (r) yesiller.push({ r, tur: t.landuse === 'cemetery' ? 'mezar' : (t.landuse === 'forest' || t.natural === 'wood') ? 'orman' : t.leisure === 'pitch' ? 'saha' : (t.landuse === 'orchard' ? 'bahce' : (t.leisure === 'park' || t.leisure === 'garden' || t.tourism === 'zoo') ? 'park' : 'cim'), S: alan(r), ad: t.name || '', sp: t.sport || '', oyun: t.leisure === 'playground', w: s.w });
  }
  if (t.historic || t.tourism || t.amenity === 'marketplace') { const r = temizle(s.r, 1); if (r) ozel.push({ t, r, S: alan(r), m: orta(r) }); }
}
for (const a of ANIT) for (const e of a.ek || []) { const q = temizle(e.r, 1) || temizle([...e.r].reverse().flatMap((v, i, r) => i % 2 ? [] : [r[i + 1], v]), 1), [x, z] = orta(q); binalar.push({ t: e.t, r: q, d: [], S: alan(q), x, z, ...(e.sehir ? {} : { anit: true, boy: e.h }) }); } // haritada olmayan, fotografta gorunen komsu yapilar
for (const q of KENT.cim || []) { const r = temizle(q, 1) || temizle([...q].reverse().flatMap((v, i, a) => i % 2 ? [] : [a[i + 1], v]), 1); if (r) yesiller.push({ r, tur: 'cim', S: alan(r), ad: '', sp: '', oyun: false, w: -1 }); } // universite kapisinin onundeki bakimli cimler
log(`bina ${binalar.length}, yesil ${yesiller.length}, su ${sular.length}, ozel ${ozel.length}`);

// ---------- yollar
const GEN = { motorway: 12, motorway_link: 6, trunk: 11, trunk_link: 6, primary: 10, primary_link: 6, secondary: 9, secondary_link: 5.6, tertiary: 8, tertiary_link: 5.6, residential: 6.2, unclassified: 6.2, road: 6, living_street: 5, service: 4.2, pedestrian: 5.5, footway: 2.2, path: 1.7, steps: 2.4, cycleway: 2.4, track: 3 };
const ANA = /^(motorway|trunk|primary|secondary|tertiary)/, ARAC = /^(motorway|trunk|primary|secondary|tertiary|residential|unclassified|living_street|service|road)/;
const CARSI = [44, 430]; // Bakircilar Carsisi cevresi
const adDuz = (s) => s.replace(/(^|[\s(])I(nönü|stasyon|stiklal|stanbul|smet|brahim|zmir|ncili)/g, '$1İ$2'); // haritada noktasiz yazilmis adlar
const yollar = [], derece = new Map(), ray = [];
for (let w = 0; w < etk.length; w++) {
  const t = etiket[etk[w]];
  if (t.railway === 'rail' && t.tunnel !== 'yes') { const p = cizgi(w); if (p.length >= 4) ray.push({ p, t, tram: false }); }
  if (!t.highway || !GEN[t.highway] || t.area === 'yes') continue;
  const p = cizgi(w); if (p.length < 4) continue;
  const ty = /^(-1|reverse)$/.test(t.oneway || '') ? -1 : /^(yes|true|1)$/.test(t.oneway || '') || (t.highway === 'motorway' && t.oneway !== 'no') ? 1 : 0; if (ty < 0) for (let i = 0, j = p.length - 2; i < j; i += 2, j -= 2) { const x = p[i], z = p[i + 1]; p[i] = p[j]; p[i + 1] = p[j + 1]; p[j] = x; p[j + 1] = z; } // -1: cizimin tersine tek yon
  let g = GEN[t.highway]; const sr = parseInt(t.lanes) || 0; if (sr) g = Math.max(g * .8, sr * 3.1); else if (ty && ANA.test(t.highway)) g = Math.min(g, 7.4);
  const ry = rng(w + 5)(), yas = /^Üniversite Bulvar/.test(t.name || '') ? .08 : kls((ANA.test(t.highway) ? .22 + ry * .55 : .38 + ry * .62) + (t.highway === 'service' ? .1 : 0), 0, 1); /* Universite Bulvari bastan asfaltlandi (haber7.com) */ // asfaltin yasi: 0 yeni, 1 eski
  const gobek = /^(roundabout|circular)$/.test(t.junction || '');
  yollar.push({ t, p, yas, sabitEn: w in GENISLIK, h: GENISLIK[w] ?? g / 2, c: t.highway, tek: !!ty || gobek, gobek, sr, ad: adDuz(t.name || ''), w, ana: ANA.test(t.highway), arac: ARAC.test(t.highway) });
  if (ARAC.test(t.highway) && t.highway !== 'service') for (let i = bas[w]; i < bas[w + 1]; i++) derece.set(ref[i], (derece.get(ref[i]) || 0) + (i === bas[w] || i === bas[w + 1] - 1 ? 1 : 2));
}
for (const y of HAN.yol) yollar.push({ t: y.t, p: y.p, yas: .5, h: (y.g || 4) / 2, c: y.t.highway, tek: false, gobek: false, sr: 0, ad: y.ad, w: 9e6 + yollar.length, ana: false, arac: false, han: true, gizli: y.gizli }); // han gecitleri, avlular, carsi ici
for (const y of PARK_YOL) yollar.push({ t: { highway: 'footway', surface: 'paving_stones' }, p: y.p, yas: .4, h: y.g / 2, c: 'footway', tek: false, gobek: false, sr: 0, ad: y.ad, w: 9.5e6 + yollar.length, ana: false, arac: false });
const handa = (x, z, pay = 0) => HAN.alan.some((r) => icte(r, x, z) || (pay > 0 && r.some((_, i) => !(i & 1) && segU(x, z, r[i], r[i + 1], r[(i + 2) % r.length], r[(i + 3) % r.length]) < pay)));
const kvL = []; for (const [n, d] of derece) if (d >= 3 && icinde(dug[n * 2], dug[n * 2 + 1])) kvL.push(dug[n * 2], dug[n * 2 + 1]);
// tramvay (tram_hat.mjs, tramvay.mjs): raylar, peronlar; haritada raya tasan yollar yana itilir
const TRAM = kesit(hatKur({ dug, ref, bas, etk, etiket, nokta, log })), tramD = (x, z) => tramUzak(TRAM, x, z), tramDon = (x, z) => tramD(x, z) < 34 && TRAM.ana.some((r) => { const p = r.p, n = p.length / 2; let k = -1, m = 34; for (let i = 0; i < n; i++) { const d = Math.hypot(p[i * 2] - x, p[i * 2 + 1] - z); if (d < m) { m = d; k = i; } } if (k < 0) return false; const yon = (u) => { let a = k, s = 0; while (a + u >= 0 && a + u < n && s < 34) { s += Math.hypot(p[(a + u) * 2] - p[a * 2], p[(a + u) * 2 + 1] - p[a * 2 + 1]); a += u; } const b = Math.max(0, Math.min(n - 1, a - u * 3)); return Math.atan2((p[a * 2] - p[b * 2]) * u, (p[a * 2 + 1] - p[b * 2 + 1]) * u); }; const f = Math.abs(yon(1) - yon(-1)); return Math.min(f, 2 * Math.PI - f) > .6; }); /* kavsakta ray 35 dereceden cok donuyor mu */ void 0; for (const r of TRAM.IZ) ray.push({ p: r.p, t: {}, tram: true, tur: r.tur });
derece.clear(); dug = ref = bas = etk = null;
let kavsak = null; // sokaklar duzeltildikten sonra kurulur
const kavsakD = (x, z) => { let m = 99; const c = kavsak.al(x, z); if (c >= 0) for (let q = kavsak.b[c]; q < kavsak.b[c + 1]; q++) { const i = kavsak.l[q] * 2, d = Math.hypot(kvL[i] - x, kvL[i + 1] - z); if (d < m) m = d; } return m; };

// ---------- binalar icin arama yapilari
let bG; const binaIzgara = () => { binalar.forEach((b, i) => { b.i = i; b.k = kutu(b.r); }); bG = csr(20, binalar.length, (i, K) => { const k = binalar[i].k; K[0] = k[0]; K[1] = k[1]; K[2] = k[2]; K[3] = k[3]; }); };
// binalarin dibinden ya da icinden gecen sokaklari ac (kale kendi modeliyle geldigi icin cevresi oldugu gibi kalir)
// belediyenin acik verisi: gercek isiklar, duraklar, kameralar, bisiklet istasyonlari, kasisler, yol kenari otoparklari
const BEL = belediye('indirilen/belediye', js('merkez.json'), icinde);
enKesit(yollar, binalar, { tohum, log }); parkYeri(yollar, BEL.park, log);
for (const s of sekil) if (s.t.amenity === 'traffic_park') for (const y of yollar) { let n = 0; for (let i = 0; i < y.p.length; i += 2) if (icte(s.r, y.p[i], y.p[i + 1])) n++; if (n * 2 > y.p.length * .7) { y.mini = true; y.h = Math.min(y.h, 1.7); } } // cocuk trafik egitim parki: minik yollar, minik kopru
govdeAyir(yollar, kvL, { log }); if (process.env.YALNIZ === 'en') process.exit(0);
yolAyir(yollar, TRAM, kvL, { log });
kotKur(yollar, ray, { yuk, csr, log }); for (const y of yollar) y.alt = y.yapi === 2; // tuneller binalarin altindan gecer
yolAc(yollar, binalar, kvL, { csr, temizle, log, sabit: (x, z) => Math.hypot(x - 12, z - 2) < 112 || handa(x, z, 14) });
for (const b of binalar) if (b.yeni) { b.toh = [b.x, b.z, b.S]; b.S = alan(b.r); [b.x, b.z] = orta(b.r); } // tohum eski yerden: rengi ve kati degismesin
{ let n = 0; for (const b of binalar) if (!b.sil) binalar[n++] = b; binalar.length = n; }
kavsak = csr(20, kvL.length / 2, (i, K) => { K[0] = kvL[i * 2] - 20; K[1] = kvL[i * 2 + 1] - 20; K[2] = kvL[i * 2] + 20; K[3] = kvL[i * 2 + 1] + 20; });
binaIzgara();
const binada = (x, z, haric) => { const c = bG.al(x, z); if (c >= 0) for (let q = bG.b[c]; q < bG.b[c + 1]; q++) { const b = binalar[bG.l[q]], k = b.k; if (b !== haric && x >= k[0] && x <= k[2] && z >= k[1] && z <= k[3] && (b.alt ? b.alt.some((p) => icte(p.r, x, z)) : icte(b.r, x, z))) return b; } return null; };
function duvarD(x, z) { // en yakin duvara uzaklik (en cok 10 m), bina icindeyse eksi
  let m = 10; const n = bG.n, i0 = Math.max(0, Math.floor((x - 10 - UX) / 20)), i1 = Math.min(n - 1, Math.floor((x + 10 - UX) / 20)), j0 = Math.max(0, Math.floor((z - 10 - UZ) / 20)), j1 = Math.min(n - 1, Math.floor((z + 10 - UZ) / 20));
  for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) { const c = j * n + i; for (let q = bG.b[c]; q < bG.b[c + 1]; q++) { const b = binalar[bG.l[q]], k = b.k; if (x < k[0] - m || x > k[2] + m || z < k[1] - m || z > k[3] + m) continue; for (const { r } of b.alt || [b]) { const u = r.length; for (let a = 0, e = u - 2; a < u; e = a, a += 2) { const d = segU(x, z, r[e], r[e + 1], r[a], r[a + 1]); if (d < m) m = d; } } } }
  return binada(x, z) ? -m : m;
}

// sokak genisligi iki yandaki binalara sigacak kadar olsun
let dar = 0;
for (const y of yollar) {
  if (y.alt) continue; const o = [];
  for (let i = 0; i + 3 < y.p.length; i += 2) { const L = Math.hypot(y.p[i + 2] - y.p[i], y.p[i + 3] - y.p[i + 1]), n = Math.max(1, Math.round(L / 5)); for (let q = 0; q < n; q++) { const u = (q + .5) / n; o.push(duvarD(y.p[i] + (y.p[i + 2] - y.p[i]) * u, y.p[i + 1] + (y.p[i + 3] - y.p[i + 1]) * u)); } }
  o.sort((a, b) => a - b); const c = o[Math.floor(o.length * .3)];
  if (c < 10) { const yeni = kls(c - (c > 4.2 ? 1.5 : c > 2.8 ? .8 : .15), 1.3, y.h); if (yeni < y.h - .05) { y.h = yeni; dar++; } }
}

// ---------- cevre istatistigi: doluluk, ortalama parsel, yerlesim yogunlugu
const GH = 60, GN = UB / GH, dol = new Float32Array(GN * GN), say = new Float32Array(GN * GN);
const gi = (x, z) => kls(Math.floor((z - UZ) / GH), 0, GN - 1) * GN + kls(Math.floor((x - UX) / GH), 0, GN - 1);
for (const b of binalar) { dol[gi(b.x, b.z)] += b.S; say[gi(b.x, b.z)]++; }
const bula = (g) => { const o = new Float32Array(g.length); for (let j = 0; j < GN; j++) for (let i = 0; i < GN; i++) { let s = 0, n = 0; for (let b = -1; b <= 1; b++) for (let a = -1; a <= 1; a++) { const u = i + a, v = j + b; if (u < 0 || v < 0 || u >= GN || v >= GN) continue; const w = (a ? 1 : 2) * (b ? 1 : 2); s += g[v * GN + u] * w; n += w; } o[j * GN + i] = s / n; } return o; };
const dolB = bula(dol), sayB = bula(say), kentG = bula(bula(sayB)).map((v, i) => kls(Math.max(v / 2.2, dolB[i] / 520), 0, 1));
const kent = (x, z) => izg(kentG, GN, GH, x - 30, z - 30); // 0 kir, 1 mahalle ici

// ---------- yol parcalari: tek dizi ve arama izgarasi
for (const y of yollar) {
  const eski = 1 - yum(380, 620, Math.min(Math.hypot(y.p[0], y.p[1] - 120), Math.hypot(y.p[0] - CARSI[0], y.p[1] - CARSI[1]) * 1.1)), yz = y.t.surface || '', kn = kent(y.p[0], y.p[1]);
  y.tas = /^(pedestrian|steps)$/.test(y.c) || (/^(footway|path|cycleway)$/.test(y.c) && kn > .25) || /paving|sett|cobble|stone/.test(yz) || (/^(residential|living_street|service|unclassified)$/.test(y.c) && eski > .5 && !/asphalt/.test(yz)) ? 1 : 0;
  if (!y.tas && (/unpaved|compacted|gravel|dirt|ground|sand|earth/.test(yz) || (/^(track|path|footway|cycleway)$/.test(y.c) && !/asphalt|paved|concrete/.test(yz)))) y.tas = 2; // toprak yol
}
// kopruler, alt gecitler, tuneller ve rampalar: kendi govdeleriyle, gercek kotunda. y.yz: yol parcasinin turu (0 yerde, 1 dolgu, 2 acik kopru, 3 cukur, 4 kapali)
const SAN = tramKopru(TRAM); yollar.push(...SAN); // koprudeki tramvay
kotKur(yollar, ray, { yuk, csr, log }); const YAPI = yapiKur(yollar, { yuk, csr, log, UX, UZ, PB, PN, V, CIK: OUT, icinde }), yaY = Float32Array.from(YAPI.yer); yollar.length -= SAN.length;
const yaG = csr(20, yaY.length / 7, (i, K) => { const q = i * 7, g = yaY[q + 4] + 3; K[0] = Math.min(yaY[q], yaY[q + 2]) - g; K[1] = Math.min(yaY[q + 1], yaY[q + 3]) - g; K[2] = Math.max(yaY[q], yaY[q + 2]) + g; K[3] = Math.max(yaY[q + 1], yaY[q + 3]) + g; });
function yapida(x, z, pay) { const c = yaG.al(x, z); if (c >= 0) for (let q = yaG.b[c]; q < yaG.b[c + 1]; q++) { const o = yaG.l[q] * 7; if (yaY[o + 5] !== 4 && segU(x, z, yaY[o], yaY[o + 1], yaY[o + 2], yaY[o + 3]) < yaY[o + 4] + .3 + pay) return true; } return false; } // kopru, rampa ya da cukurun ustunde mi
// kavsagi haritada olmayan isiklar (yan yolu cizilmemis) da yol ortasi isigi gibi kurulur
{ const K = []; for (const p of BEL.kavsak) { let m = 1e9; for (let i = 0; i < kvL.length; i += 2) m = Math.min(m, Math.hypot(kvL[i] - p.x, kvL[i + 1] - p.z)); (m > 60 ? BEL.yaya : K).push(p); } BEL.kavsak = K; }
const GECIT = nokta.filter((n) => n.t.highway === 'crossing' && icinde(n.x, n.z, 30)).map((n) => ({ x: n.x, z: n.z }));
ortaNokta(yollar, BEL.yaya, { kavsakD, log }); ortaNokta(yollar, GECIT, { kavsakD, log, en: 9 });
kasisKur(yollar, BEL.kasis, { nokta, sade, kavsakD, icinde, tramD, log });
let ns = 0; for (const y of yollar) ns += y.p.length / 2 - 1;
const sx = new Float64Array(ns * 4), sH = new Float32Array(ns), sY = new Int32Array(ns), sA = new Uint8Array(ns), sK = new Uint8Array(ns), sU = new Float32Array(ns); ns = 0;
yollar.forEach((y, i) => { let s = 0; y.s0 = ns; for (let q = 0; q + 3 < y.p.length; q += 2) { sx.set([y.p[q], y.p[q + 1], y.p[q + 2], y.p[q + 3]], ns * 4); sH[ns] = y.h; sY[ns] = i; sA[ns] = y.arac ? 1 : 0; sK[ns] = y.yz ? y.yz[q / 2] : 0; sU[ns++] = s; s += Math.hypot(y.p[q + 2] - y.p[q], y.p[q + 3] - y.p[q + 1]); } y.L = s; });
const segK = (e) => (i, K) => { const q = i * 4, g = e + sH[i]; K[0] = Math.min(sx[q], sx[q + 2]) - g; K[1] = Math.min(sx[q + 1], sx[q + 3]) - g; K[2] = Math.max(sx[q], sx[q + 2]) + g; K[3] = Math.max(sx[q + 1], sx[q + 3]) + g; };
const segG = csr(25, ns, segK(24)), segP = csr(PB, ns, segK(4));
let enS = -1; // son yolD sorgusunun buldugu parca
function yolUst(x, z, alt) { let m = 99; const c = segG.al(x, z); if (c >= 0) for (let q = segG.b[c]; q < segG.b[c + 1]; q++) { const s = segG.l[q], o = s * 4; if (sA[s] && (alt || sK[s] !== 4)) m = Math.min(m, segU(x, z, sx[o], sx[o + 1], sx[o + 2], sx[o + 3]) - sH[s]); } return m; } // tasit yolunun kenarina uzaklik; alt: tunel ve alt gecit de sayilir
function yolD(x, z, haric = -1, arac = false, ust = true) { let m = 99; enS = -1; const c = segG.al(x, z); if (c >= 0) for (let q = segG.b[c]; q < segG.b[c + 1]; q++) { const s = segG.l[q]; if (sK[s] === 4 || (!ust && sK[s] === 2) || sY[s] === haric || (arac && !sA[s])) continue; const o = s * 4, d = segU(x, z, sx[o], sx[o + 1], sx[o + 2], sx[o + 3]) - sH[s]; if (d < m) { m = d; enS = s; } } return m; }

// noktayla isaretli camiler: icindeki ya da dibindeki binayi cami say; bina yoksa kucuk bir mahalle camisi koy
let yeniCami = 0;
for (const n of ibadet) {
  if ((n.t.religion || 'muslim') !== 'muslim' || !icinde(n.x, n.z, 60)) continue; let b = binada(n.x, n.z);
  if (!b) for (let r = 4; r <= 16 && !b; r += 4) for (let a = 0; a < 8 && !b; a++) b = binada(n.x + Math.cos(a * .785) * r, n.z + Math.sin(a * .785) * r);
  if (b) { if (b.S > 60 && b.S < 6000) b.t = { ...b.t, amenity: 'place_of_worship' }; continue; }
  const d = yolD(n.x, n.z); let ux = 1, uz = 0; if (enS >= 0) { const o = enS * 4, L = Math.hypot(sx[o + 2] - sx[o], sx[o + 3] - sx[o + 1]) || 1; ux = (sx[o + 2] - sx[o]) / L; uz = (sx[o + 3] - sx[o + 1]) / L; }
  if (d < 9.5 || duvarD(n.x, n.z) < 9.9) continue; const g = 6.5, r = []; for (const [p, q] of [[-g, -g], [g, -g], [g, g], [-g, g]]) r.push(n.x + ux * p - uz * q, n.z + uz * p + ux * q);
  binalar.push({ t: { building: 'mosque' }, r: alan(r) > 0 ? r : [r[0], r[1], r[6], r[7], r[4], r[5], r[2], r[3]], d: [], S: 4 * g * g, x: n.x, z: n.z }); yeniCami++;
}
if (yeniCami) binaIzgara();
log(`yol ${yollar.length} (${ns} parca, ${(yollar.reduce((a, y) => a + y.L, 0) / 1000).toFixed(0)} km), kavsak ${kvL.length / 2}, daraltilan sokak ${dar}, ray ${ray.length}, eklenen cami ${yeniCami}`);
// serit agi, kavsaklar, trafik isiklari (oyun/veri/trafik.bin)
const TRAFIK = trafikKur(yollar, { yuk, YAPI, csr, log, UX, UZ, kent, icinde, isikli: { kavsak: BEL.kavsak, yaya: BEL.yaya, dalga: BEL.dalga, gecit: GECIT, harita: nokta.filter((n) => n.t.highway === 'traffic_signals').map((n) => [n.x, n.z]) }, CIK: OUT, V, tramDon });
const YAYA = yayaAg(yollar, { kent, icinde, log, UX, UZ, V, engel: tramEngel(TRAM) });
tramKur(TRAM, { yolD: (x, z) => yolD(x, z, -1, true, false), yuk, yapida, gecitler: TRAFIK.gecit, yayaYol: [...YAYA.refuj, ...yollar.filter((y) => !y.arac && !y.alt).flatMap((y) => { const o = []; for (let i = 0; i + 3 < y.p.length; i += 2) if (!(y.yz && y.yz[i / 2] === 2)) if (tramD(y.p[i], y.p[i + 1]) < 60 || tramD(y.p[i + 2], y.p[i + 3]) < 60) o.push([y.p[i], y.p[i + 1], y.p[i + 2], y.p[i + 3]]); return o; })], sanal: SAN, kotAl: YAPI.kotAl, rng, log });
tramYaz(TRAM, path.join(V, 'tram.json'), fs);
if (process.env.YALNIZ === 'tram') { fs.writeFileSync(path.join(V, 'tram_dene.json'), JSON.stringify({ ana: TRAM.ana.map((r) => ({ ad: r.ad, p: r.p, tip: Array.from(r.tip), w0: Array.from(r.w[0]), w1: Array.from(r.w[1]), per: Array.from(r.per), kars: Array.from(r.kars), yu: Array.from(r.yu), kp: Array.from(r.kp) })), IZ: TRAM.IZ.filter((r) => r.tur !== 'ana').map((r) => ({ tur: r.tur, p: r.p })), PER: TRAM.PER, direk: TRAM.direk, kop: TRAM.kop, yol: yollar.flatMap((y) => { const o = []; for (let i = 0; i + 3 < y.p.length; i += 2) if (Math.min(tramD(y.p[i], y.p[i + 1]), tramD(y.p[i + 2], y.p[i + 3])) < 50 || Math.hypot(y.p[i + 2] - y.p[i], y.p[i + 3] - y.p[i + 1]) > 40) o.push([y.p[i], y.p[i + 1], y.p[i + 2], y.p[i + 3], y.h, y.arac ? 1 : 0, y.yz ? y.yz[i / 2] : 0]); return o; }), gecit: TRAFIK.gecit, refuj: YAYA.refuj })); process.exit(0); }
if (process.env.YALNIZ === 'trafik') process.exit(0);

// dis cephe renkleri (sRGB) ve agirliklari: Antep fotograflarindaki gibi cogu kirli beyaz, krem, bej, gri
const DUZ = [[232, 226, 212, 12], [237, 232, 222, 12], [228, 216, 194, 11], [222, 208, 182, 10], [214, 198, 168, 8], [240, 237, 230, 12], [208, 200, 188, 8], [200, 190, 172, 7], [230, 214, 176, 6], [222, 200, 170, 6], [204, 184, 156, 5], [212, 210, 206, 7], [192, 190, 186, 5], [226, 204, 190, 4], [206, 210, 198, 3], [202, 210, 216, 3], [190, 158, 124, 3], [186, 166, 140, 4], [214, 180, 112, 2], [196, 132, 94, 2], [168, 96, 80, 1.2], [148, 156, 160, 2]];
const EVR = [[142, 176, 190], [160, 184, 156], [226, 200, 134], [218, 172, 152], [184, 200, 212], [196, 206, 176], [232, 222, 206], [210, 188, 160]], DUZT = DUZ.reduce((a, d) => a + d[3], 0); // tek katli mahalle evlerinin boyalari
const renkSec = (u) => { let t = u * DUZT; for (const d of DUZ) { t -= d[3]; if (t <= 0) return d; } return DUZ[0]; };
const TASR = [[255, 251, 243], [250, 241, 226], [242, 232, 216], [246, 245, 241], [232, 224, 212]];
const cami = (t) => t.building === 'mosque' || (t.amenity === 'place_of_worship' && (t.religion || 'muslim') === 'muslim');
// ---------- kat sayisi, tarz, renk
// Kati haritada yazmayan binalarin tahmini, mahalledeki satilik daire ilanlarinin "kat sayisi"na gore duzeltilir: [carpan, bu kattan sonrasi yariya iner, en cok]
const MKAT = { 'Bülbülzade': [.94, 5.6, 9], 'Yeditepe': [.95, 5.6, 9], 'Güneykent': [1, 6.4, 10], 'Batıkent': [1, 5.8, 9], 'Atatürk': [1.04, 6.2, 9], 'Pancarlı': [1, 5.8, 9], 'Binevler': [1, 6, 9], 'Karataş': [1.04, 8, 12], 'Şahintepe': [1.04, 8, 12], 'Akkent': [1, 9, 13] };
const MKL = mahalleler(V).filter((m) => MKAT[m.ad]).map((m) => ({ ...m, q: MKAT[m.ad] })), mahKat = (x, z, k) => { for (const m of MKL) if (x > m.k[0] && x < m.k[2] && z > m.k[1] && z < m.k[3] && mahIcte(m.p, x, z)) { const [c, s, u] = m.q; k *= c; return Math.min(u, k <= s ? k : s + (k - s) * .5); } return k; };
// Yeni semtlerin bloklari tek renk degil: fotograflardaki gibi renkli dikey kusak, koyu dograma, kompozit levha, beyaz sove. Pay: semtteki yeni blok orani (tahmin). b.yc = tur (1..7) + 8 * renk (0..5), cephe.gdshader okur
const MYENI = { 'Karataş': .74, 'Şahintepe': .68, 'Akkent': .74, 'İbrahimli': .70, 'Batıkent': .64, 'Atatürk': .60, 'Güneykent': .58, '15 Temmuz': .62, 'Yeditepe': .46, 'Bülbülzade': .44, 'Pancarlı': .42, 'Binevler': .38, 'Osmangazi': .36 }, MYL = mahalleler(V).filter((m) => MYENI[m.ad]);
const YRENK = [[238, 235, 228], [233, 227, 213], [227, 217, 197], [215, 209, 199], [207, 205, 200], [236, 228, 206], [223, 205, 177], [240, 238, 234], [198, 192, 182], [229, 221, 209]], YIKI = [[76, 80, 84], [140, 126, 110], [124, 58, 50], [130, 92, 60], [176, 118, 84], [110, 122, 134]];
const sec1 = (w, u) => { let t = u * w.reduce((a, v) => a + v, 0); for (let i = 0; i < w.length; i++) { t -= w[i]; if (t <= 0) return i; } return 0; };
function yeniCephe(b, tx, tz, S, zor = false) {
  b.yc = 0; if (b.stil !== 0 || b.kat < 4 || S < 110 || b.eski > .3) return; let pay = .24; for (const m of MYL) if (tx > m.k[0] && tx < m.k[2] && tz > m.k[1] && tz < m.k[3] && mahIcte(m.p, tx, tz)) { pay = MYENI[m.ad]; break; }
  const h = (q) => { const v = Math.sin((b.site ? b.site[0] * 971.3 + b.site[1] * 57.1 : b.th * 1303.7 + b.x * .013) + q * 37.719) * 43758.5453; return v - Math.floor(v); }; if (!zor && h(1) > pay * (b.kat > 6 ? 1.15 : 1)) return;
  b.yc = 1 + sec1([.17, .17, .13, .14, .13, .13, .13], h(2)) + 8 * sec1([.27, .22, .15, .18, .10, .08], h(3)); const c = YRENK[Math.floor(h(4) * YRENK.length)], f = .96 + h(5) * .05; b.renk = c.map((v) => Math.min(255, v * f));
}
function bilgi(b, y) {
  const [tx, tz, tS] = b.toh || [b.x, b.z, b.S], R = rng(Math.floor(tx * 31 + tz * 17) ^ Math.floor(tS * 13)); b.R = R; b.th = R();
  const g = gi(b.x, b.z), par = sayB[g] > 0 ? dolB[g] / sayB[g] : b.S;
  const dK = Math.hypot(b.x, b.z), dC = Math.hypot(b.x - CARSI[0], b.z - CARSI[1]), dB = Math.hypot(b.x + 860, b.z - 560);
  b.eski = Math.max(1 - yum(420, 980, Math.min(dK, dC)), .9 - yum(220, 480, dB)) * (1 - yum(170, 300, par));
  b.cami = cami(b.t) && b.S > 60; b.fab = /industrial|warehouse|hangar|shed|garage|roof|greenhouse|farm/.test(b.t.building || '');
  const S = b.S, c = R(); let k = parseInt(b.t['building:levels']);
  if (!(k > 0 && k < 60)) {
    k = parseFloat(b.t.height) > 2 ? Math.round(parseFloat(b.t.height) / 3.1) : 0;
    if (!k) {
      k = b.kt * (b.kume ? 1 : .84 + c * .32); // kati bilinen en benzer 7 binanin ortancasi (kat.mjs)
      if (S < 35) k = Math.min(k, 1.4); else if (S < 75) k = Math.min(k, 2.4); else if (S < 110) k = Math.min(k, 3.4); else if (S > 2500 && !b.kume) k = Math.min(k, 3);
      if (y && y.ana && !b.kume) k += S > 110 ? .6 : .3;
      if (S < 35) k = 1; // bufe, trafo, kulube
      if (S >= 110) k = mahKat(tx, tz, k);
      if (b.eski > .35) k = Math.min(k, S > 260 ? 3.4 : S > 130 ? 2.8 : 2.4);
      if (dK < 260) k = Math.min(k, 2.3);
      if (b.fab || (S > 1600 && par > 600)) k = Math.min(k, 2);
      const kn = kentG[g]; if (kn < .3 && !b.kume) k = Math.min(k, S > 500 ? 2 : 1.6 + c); // koy evleri ve ciftlikler alcak
    }
  }
  b.kat = kls(Math.round(k), 1, 24);
  if (b.cami) { b.stil = 4; b.kat = 2; }
  else if (b.fab || (S > 1800 && par > 700 && b.kat <= 2)) b.stil = 3;
  else if (b.eski > .30 && b.kat <= 3 && R() < b.eski * 1.05) b.stil = 1;
  else if (b.kat >= 4 && S > 260 && (y && y.ana) && R() < .16) b.stil = 2;
  else b.stil = 0;
  // ayni sitenin bloklari ayni boyali: 170 m'lik karelerde ortak renk ve susleme
  const sR = rng(Math.floor(tx / 170) * 9176 + Math.floor(tz / 170) * 6971 + 5), site = b.stil === 0 && b.kat >= 5 && S > 170 && sR() < .62 && R() < .8; b.site = site ? [sR(), sR(), sR(), sR(), sR()] : null;
  const d = b.stil === 0 && b.kat <= 2 && S < 190 && R() < .34 ? EVR[Math.floor(R() * EVR.length)] : renkSec(site ? b.site[0] : R()), f = .95 + R() * (site ? .03 : .08), tr = TASR[Math.floor(R() * TASR.length)];
  b.bayH = b.stil === 1 ? 2.3 + R() * .5 : b.stil === 4 ? 3.4 : b.stil === 2 ? 1.6 : b.stil === 3 ? 4.5 : 2.9 + R() * .8;
  b.renk = b.stil === 1 || b.stil === 4 ? tr.map((v) => v * (.94 + R() * .06)) : b.stil === 3 ? [[206, 206, 200], [150, 178, 196], [198, 186, 160], [180, 120, 96]][Math.floor(R() * 4)] : b.stil === 2 ? [180, 186, 190] : d.slice(0, 3).map((v) => Math.min(255, v * f));
  yeniCephe(b, tx, tz, S);
}
function kenarlar(b, s = b) { // her duvar: uclari, disa bakan yonu, bitisik bina, baktigi sokak. s: binanin tamami ya da gecitli binanin alt kat parcasi
  const kenar = [], tam = s === b;
  for (let h = -1; h < s.d.length; h++) { const r = h < 0 ? s.r : s.d[h]; for (let i = 0; i < r.length; i += 2) {
    const j = (i + 2) % r.length, dx = r[j] - r[i], dz = r[j + 1] - r[i + 1], L = Math.hypot(dx, dz); if (L < .05) continue;
    const nx = dz / L, nz = -dx / L, mx = (r[i] + r[j]) / 2, mz = (r[i + 1] + r[j + 1]) / 2;
    const k = { ax: r[j], az: r[j + 1], bx: r[i], bz: r[i + 1], nx, nz, L, mx, mz, icR: h >= 0 ? 1 : 0, yol: null, yd: 0 }; kenar.push(k);
    k.kom = binada(mx + nx * .55, mz + nz * .55, b); k.koms = k.kom ? [.03, .25, .75, .97].map((t) => binada(r[i] + dx * t + nx * .55, r[i + 1] + dz * t + nz * .55, b)) : null; k.dar = !k.kom && !!(binada(mx + nx * 2.2, mz + nz * 2.2, b));
    if (!k.kom && !k.dar && h < 0) {
      const d = yolD(mx + nx * 3, mz + nz * 3, -1, true), s = enS;
      if (s >= 0 && d < 9) { const o = s * 4, q = segU(mx, mz, sx[o], sx[o + 1], sx[o + 2], sx[o + 3]), q2 = segU(mx + nx * 2, mz + nz * 2, sx[o], sx[o + 1], sx[o + 2], sx[o + 3]); if (q2 < q - 1.1) { k.yol = yollar[sY[s]]; k.yd = d; } }
      if (!k.yol) { const d2 = yolD(mx + nx * 2, mz + nz * 2); if (enS >= 0 && yollar[sY[enS]].c === 'pedestrian' && d2 < 5) { k.yol = yollar[sY[enS]]; k.yd = d2; } }
      if (!k.yol && b.uy && tam) { const u = b.uy[kenar.length - 1]; if (u) { k.yol = u.yol; k.yd = u.yd; k.uz = 1; } } // on bahcenin gerisindeki kayitli isletme (isletme.mjs)
    }
  } }
  return kenar;
}
// kalenin alani (8_kale.py): surlar, hoyuk, hendek ve giris kendi modeliyle gelir; bina, agac, lamba konmaz
const KALE = JSON.parse(fs.readFileSync(path.join(V, 'kale_alan.json'))), parcaU = (x, z, ax, az, bx, bz) => { const dx = bx - ax, dz = bz - az, t = kls(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz || 1), 0, 1); return Math.hypot(x - ax - dx * t, z - az - dz * t); };
function kaleAlani(x, z, pay) { if (Math.abs(x) > 140 || Math.abs(z) > 140) return false; if (icte(KALE.alan, x, z)) return true; const r = KALE.alan; for (let i = 0, n = r.length, j = n - 2; i < n; j = i, i += 2) if (parcaU(x, z, r[j], r[j + 1], r[i], r[i + 1]) < pay) return true; const g = KALE.giris; return pay < 4 && parcaU(x, z, ...g) < 3.6; }
const OTO = otoparkAlan(sekil, temizle, rng, (r) => { for (let i = 0; i < r.length; i += 2) if (!icinde(r[i], r[i + 1], 60) || HAN.meydan?.some((m) => icte(m, r[i], r[i + 1]))) return false; return true; }), otoG = csr(48, OTO.length, (i, K) => { K[0] = OTO[i].k[0]; K[1] = OTO[i].k[1]; K[2] = OTO[i].k[2]; K[3] = OTO[i].k[3]; }), otoda = (x, z) => { const c = otoG.al(x, z); if (c >= 0) for (let q = otoG.b[c]; q < otoG.b[c + 1]; q++) if (icte(OTO[otoG.l[q]].r, x, z)) return true; return false; }; // haritadaki acik otoparklar (araclar/otopark.mjs)
fs.writeFileSync(path.join(V, 'c_oto.json'), JSON.stringify(OTO.filter((o) => !o.toprak).map((o) => ({ r: o.r, kod: o.kod }))));
const HGZ = (HAN.yol || []).filter((y) => y.gizli).map((y) => y.p), hanAgzi = (x, z) => HGZ.some((p) => { for (let i = 0; i + 3 < p.length; i += 2) if (segU(x, z, p[i], p[i + 1], p[i + 2], p[i + 3]) < 4.2) return true; return false; }); // han kapisinin onune araba park etmez
const MEY = ANIT.flatMap((a) => !a.meydan ? [] : Array.isArray(a.meydan[0]) ? a.meydan : [a.meydan]), BAS = [-121, 70], BOS = OZEL_PARK.flatMap((o) => o.bos || []), avluda = (x, z) => otoda(x, z) || MEY.some((m) => icte(m, x, z)) || Math.hypot(x - BAS[0], z - BAS[1]) < 13 || BOS.some(([a, b, r]) => (x - a) ** 2 + (z - b) ** 2 < r * r); // tas doseli avluya ve baslangic noktasinin dibine araba, lamba, agac konmaz
// giris: sokaga bakan en uzun duvarda, yoksa en uzun acik duvarda
function girisDuvari(kenar) { let g = -1, m = 0; kenar.forEach((k, ki) => { if (k.kom || k.dar || k.icR || k.L < 1.9) return; const w = k.L + (k.yol && !k.uz ? 1000 : 0); if (w > m) { m = w; g = ki; } }); return g; }
const girisYeri = (b, duk, nb) => b.stil === 3 || (duk && (nb < 2 || b.kat < 2)) ? -1 : Math.min(30, duk ? (b.th > .5 ? nb - 1 : 0) : nb > 4 ? Math.floor(nb / 2) : Math.floor(b.th * nb));
const orter = (b, o) => !!o && !o.atla && !o.alt && o.ust >= b.ust - .1;
const gorunmez = (b, k) => orter(b, k.kom) && k.koms.every((o) => orter(b, o)); // bitisik binalar duvarin tamamini orter ve en az bu kadar yuksek: duvar cizilmez
const carpKenar = (b) => b.alt ? b.alt.flatMap((s) => kenarlar(b, s)) : kenarlar(b); // yerdeki duvarlar (gecitli binada alt kat parcalari)

katKur(binalar, { UX, UZ, UB, doe, log, anaNokta: yollar.filter((y) => /^(trunk|primary|secondary|tertiary)$/.test(y.c)).flatMap((y) => y.p) });
for (const b of binalar) { const d = yolD(b.x, b.z, -1, true), ana = enS >= 0 && ANA.test(yollar[sY[enS]].c); bilgi(b, enS >= 0 ? { d, ana: ana && d < 30 } : null); b.anaYol = ana && d < 9 + Math.sqrt(b.S) * .6; }
{ // binadaki kayitli isletme sayisi: sanayi sitesinde cok isletmeli yapi tek fabrika degil, yan yana atolyelerdir
  const f = path.join(V, 'nokta_ek.json'); let n = 0; if (fs.existsSync(f)) for (const p of JSON.parse(fs.readFileSync(f, 'utf8'))) { let b = binada(p.x, p.z); for (let q = 0; q < 8 && !b; q++) b = binada(p.x + Math.cos(q * .785) * (q & 1 ? 9 : 5), p.z + Math.sin(q * .785) * (q & 1 ? 9 : 5)); if (b) { b.kay = (b.kay || 0) + 1; n++; } } log('binada kayitli isletme', n);
}
ozelKur(binalar, sekil, { alan, icte, kutu, orta, csr, rng, kls, kent, doe, log, eskiMi: (b) => b.eski > .3 });
for (const b of binalar) {
  if (b.oz?.site && b.oz.bl) { // siteler: bloklari gercek balkonlu, hepsi ayni cephede ve renkte
    const o = b.oz, [tx, tz] = b.toh || [b.x, b.z], r = rng(Math.floor(o.bl[0] * 1e6) * 7 + Math.floor(o.bl[1] * 1e6) + 17); b.oz = null; b.kat = parseInt(b.t['building:levels']) > 0 ? o.kat : kls(Math.round(mahKat(tx, tz, o.kat)), 5, 22);
    b.stil = 0; b.siteB = true; b.site = [r(), r(), r(), r(), r()]; b.renk = o.renk; b.bayH = 2.95 + o.bl[1] * .7; yeniCephe(b, tx, tz, b.S, true);
  }
  if (b.oz) { const o = b.oz; b.kat = o.kat; b.stil = 2; b.renk = o.renk; b.site = null; b.bayH = o.bay; b.zem = o.zem; if (o.boy) b.boy = o.boy; }
  let mn = 1e9, mx = -1e9; for (let i = 0; i < b.r.length; i += 2) { const q = yuk(b.r[i], b.r[i + 1]); mn = Math.min(mn, q); mx = Math.max(mx, q); }
  b.mn = mn; b.y0 = Math.min(mx, mn + (b.oz && !b.oz.gece ? Math.max(3.1, (mx - mn) * .55) : 3.1)) + .12; // zemin kat yokusun ust basina oturur, asagi yanda subasman ya da bodrum gorunur
  b.atla = !b.cami && (kaleAlani(b.x, b.z, 4) || KALE.bos.some(([x, z]) => Math.hypot(x - b.x, z - b.z) < 3) || (b.S < 60 && !b.anit && !b.oz && !b.t.name && yolUst(b.x, b.z, b.S < 35) < -.5)); // kale kendi modeliyle gelir; tasit yolunun ustunde gorunen kucuk kutu yapay zekanin yanlis taniyip haritaya koydugu bir sey
}
{ let A = 0, G = 0; const K = {}; for (const b of binalar) { if (b.stil === 3 || b.stil === 4 || (b.oz && !b.oz.site && !b.oz.gece)) continue; A += b.S; G += b.S * b.kat; const k = Math.min(b.kat, 16); K[k] = (K[k] || 0) + b.S; } log(`konut: taban ${(A / 1e6).toFixed(1)} km2, toplam kat alani ${(G / 1e6).toFixed(1)} km2, ortalama ${(G / A).toFixed(1)} kat; taban alani kata gore (bin m2)`, JSON.stringify(Object.fromEntries(Object.entries(K).map(([k, v]) => [k, Math.round(v / 1000)])))); if (process.env.YALNIZ === 'kat') { // mahalle mahalle kat dagilimi
  for (const m of mahalleler(V)) { if (process.env.MAH && !process.env.MAH.split(',').includes(m.ad)) continue; const L = binalar.filter((b) => b.S > 110 && b.stil !== 3 && b.stil !== 4 && b.x > m.k[0] && b.x < m.k[2] && b.z > m.k[1] && b.z < m.k[3] && mahIcte(m.p, b.x, b.z)), q = L.map((b) => b.kat).sort((a, b) => a - b), D = {}; for (const k of q) D[k] = (D[k] || 0) + 1; if (q.length > 20) console.log(m.ad, 'bina', q.length, 'ceyrekler', q[q.length >> 2], q[q.length >> 1], q[q.length * 3 >> 2], JSON.stringify(D)); }
  process.exit(0); } }
log('kat ve tarz bilgisi');
// dukkanlar ve son yukseklik: butun binalar icin once, boylece bitisik ve uzak binalar ayni yukseklikte olur
const stat = { kat: {}, stil: {}, dukkan: 0, balkon: 0, duvar: 0, ortak: 0, ucgen: 0 }, vitrin = new Dizi(Float32Array);
// fotograftan bilinen eski carsi yapilari: icindeki nokta -> bicim (kubbe ve tackapi: kent_gaziler.mjs)
for (const [x, z, o] of [[109, 578, { stil: 1, kat: 1, duzDam: 1, bosDam: 1, dukHep: 1 }], [114, 560, { stil: 1, kat: 1, duzDam: 1, bosDam: 1 }], [95, 573, { stil: 1, kat: 2 }], [92.5, 583, { stil: 1, kat: 2, duzDam: 1 }], [73, 601, { stil: 1, kat: 2, duzDam: 1 }], [86, 601, { stil: 1, kat: 1, duzDam: 1 }], [99, 601, { stil: 1, kat: 2 }], [113, 601, { stil: 1, kat: 2, duzDam: 1 }]]) { const b = binada(x, z); if (b) Object.assign(b, o, { site: null, bayH: 2.75, renk: [226, 214, 188] }); }
for (const b of binalar) if (b.stil === 2 && !b.oz && b.eski > .3) { b.stil = b.kat < 4 ? 1 : 0; b.bayH = b.stil ? 2.5 : 3.2; b.renk = b.stil ? [226, 214, 188] : [226, 220, 206]; } // eski carsida cam cepheli is hani yok
for (const b of binalar) if (b.oz && !b.anit && !b.atla && tasarim(b.oz.t).n > 31) for (const k of kenarlar(b)) if (!k.kom && !k.dar && k.L > 3.4) vitrin.ek(k.ax, k.az, k.bx, k.bz, k.nx, k.nz); // alisveris merkezi vitrinlerinin kaldirima vuran isigi
if (process.env.DBG) { const [x, z, r] = process.env.DBG.split(',').map(Number); for (const b of binalar) if (Math.hypot(b.x - x, b.z - z) < r) console.log(b.x.toFixed(0), b.z.toFixed(0), 'S', b.S.toFixed(0), 'stil', b.stil, 'kat', b.kat, 'eski', b.eski.toFixed(2), 'atla', b.atla, 'oz', b.oz && JSON.stringify(b.oz).slice(0, 160), JSON.stringify(b.t)); process.exit(0); }
const MASA = [], meydanDolu = (x, z, k, b, s) => { // kampus carsisinin ic meydani: karsi yapiya kadar yuruyecek yer kalir, komsu kafenin masasina girilmez
  if (MASA.some((m) => m[2] !== s && Math.hypot(m[0] - x, m[1] - z) < 2.2) || [[1.7, 0], [-1.7, 0], [0, 1.7], [0, -1.7]].some(([u, v]) => binada(x + u, z + v, b))) return true;
  const d = (x - k.ax) * k.nx + (z - k.az) * k.nz; for (let e = 1; e <= d + 4; e += .75) if (binada(x + k.nx * e, z + k.nz * e, b)) return true; return false; };
const dukYok = (k) => (KENT.dukYok || []).some(([x, z, r]) => Math.hypot(k.mx - x, k.mz - z) < r); // tackapi ve benzeri: bu duvarda dukkan acilmaz
const uzakYol = (k, b) => { for (let d = 5; d <= 34; d += 2.5) { const x = k.mx + k.nx * d, z = k.mz + k.nz * d; if (binada(x, z, b)) return null; if (yolD(x, z, -1, true) < .5 && enS >= 0) return { yol: yollar[sY[enS]], yd: d }; if (d < 21 && yolD(x, z) < .3 && enS >= 0 && /^(pedestrian|footway|living_street)$/.test(yollar[sY[enS]].c)) return { yol: yollar[sY[enS]], yd: d }; } return null; }; // on bahceli binanin yola bakan duvari
log('sokak karisimi', karisimKur(V, (x, z) => { yolD(x, z); if (enS < 0 || yollar[sY[enS]].c !== 'pedestrian') yolD(x, z, -1, true); return enS < 0 ? '' : yollar[sY[enS]].ad || '#' + yollar[sY[enS]].w; }), 'kayit');
for (const b of binalar) if (b.kcarsi && b.oz && !b.atla) kenarlar(b).forEach((k, q) => { // kampus carsisi: onu acik her duvar camekan olabilir, sokak yerine carsinin ic meydanina bakar
  if (k.yol || k.kom || k.dar || k.icR || k.L < 3 || [2, 3.6].some((d) => [.15, .5, .85].some((t) => binada(k.ax + (k.bx - k.ax) * t + k.nx * d, k.az + (k.bz - k.az) * t + k.nz * d, b)))) return;
  yolD(k.mx, k.mz); if (enS >= 0) (b.uy ??= {})[q] = { yol: yollar[sY[enS]], yd: 3.6 };
});
isletmeKur(binalar, { V, yok: dukYok, kenarlar, girisDuvari, girisYeri, icte, segU, icinde, log, uzakYol });
for (const b of binalar) if (b.isS && b.oz && !b.atla) kenarlar(b).forEach((k, ki) => { const nb = Math.max(1, Math.round(k.L / b.oz.bay)), bay = k.L / nb, w = Math.min(bay * .5 - .22, 2.3); for (const s of sanayiKapi(b, ki, bay, nb)) if (camekan(s.no)) { const P = (u) => [k.ax + k.nz * u, k.az - k.nx * u], u = (s.q + .5) * bay; vitrin.ek(...P(u - w), ...P(u + w), k.nx, k.nz); } }); // sanayi sitesindeki lokanta ve marketlerin camekani
for (const b of binalar) {
  if (b.atla) continue; const R = b.R, n = b.r.length; b.duk = null; b.tab = Math.floor(R() * 96); b.carsi = false;
  if (b.stil !== 3 && b.stil !== 4 && !b.alt && !b.oz) {
    const carsi = 1 - yum(260, 620, Math.hypot(b.x - CARSI[0], b.z - CARSI[1])); b.carsi = R() < Math.max(carsi * 1.1, b.stil === 1 ? .8 : 0); const kn = .2 + .8 * kent(b.x, b.z), og = ogrenciPay(b);
    kenarlar(b).forEach((k, q) => { if (!k.yol || k.L <= 2.6 || dukYok(k)) return; if (k.yol.ad === 'Gaziler Caddesi') b.carsi = false; const ana = ANA.test(k.yol.c), sk = siklik(k), o = k.uz ? 0 : b.dukHep ? 1 : k.yol.c === 'pedestrian' ? .92 * kn : Math.max(dukkanPay(sk, ana) * (ana ? Math.max(kn, Math.min(1, sk / 6)) : kn), carsi * .85, sk > .5 ? og * kn : 0), var_ = !!(b.is && b.is[q]), rs = R() < o; if (rs || var_) { if (k.uz) stat.bahceli = (stat.bahceli || 0) + 1; if (k.uz || (!rs && !k.yol.ana && k.yol.c !== 'pedestrian' && carsi < .5 && !og)) (b.tek ??= []).push(q); (b.duk ??= []).push(q); vitrin.ek(k.ax, k.az, k.bx, k.bz, k.nx, k.nz); stat.dukkan++; } });
  } else if (b.oz && (b.kcarsi || OFIS.test(b.oz.t)) && !b.oz.yapi && !b.anit && !b.alt && !b.boy) { // is hani ve oteller: carsi icindekilerin zemin kati dukkandir
    const kn = .2 + .8 * kent(b.x, b.z), KN = kenarlar(b), kc = b.kcarsi ? KN.reduce((m, k, q) => k.yol && !k.kom && !k.dar && !k.icR && (m < 0 || k.L > KN[m].L) ? q : m, -1) : -1; KN.forEach((k, q) => { if (!k.yol || k.kom || k.dar || k.icR || k.L <= 2.6 || dukYok(k)) return; const sk = siklik(k), rs = b.kcarsi ? q === kc || R() < .35 : !k.uz && R() < dukkanPay(sk, ANA.test(k.yol.c) || k.yol.c === 'pedestrian') * Math.max(kn, Math.min(1, sk / 6)); if (!rs && !(b.is && b.is[q])) return; if (!rs) (b.tek ??= []).push(q); (b.ozd ??= []).push(q); vitrin.ek(k.ax, k.az, k.bx, k.bz, k.nx, k.nz); stat.ozd = (stat.ozd || 0) + 1; });
  }
  b.zem = b.stil === 4 ? 0 : b.stil === 3 ? 4.2 : b.duk ? 3.7 : (b.stil === 1 ? 3.3 : 3.0);
  b.kirma = !b.alt && n === 8 && !b.d.length && b.stil !== 3 && b.stil !== 4 && b.S > 45 && b.S < 700 && (b.stil === 1 ? R() < .30 : b.site ? R() < 2 && b.site[4] < .42 : R() < .34) && !b.duzDam;
  b.H = b.stil === 4 ? kls(5.5 + Math.sqrt(b.S) * .16, 6, 11) : b.zem + (b.kat - 1) * 3 + (b.stil === 3 && b.kat === 1 ? 1.6 : 0);
  if (b.boy) { b.duk = null; b.kirma = false; b.H = b.boy - .95; }
  if (b.oz) { const o = b.oz; if (b.alt) { b.kurum = !o.site && !o.gece; b.oz = null; } else { b.kirma = o.cati === 'kirma' && n === 8 && !b.d.length && b.S < 2600; if (o.cati === 'kirma' && !b.kirma) o.cati = 'duz'; if (/besik|testere/.test(o.cati) && b.dolu < .93) { o.cati = 'duz'; o.renkCati = o.dam; } const g = o.boy || o.zem + (o.kat - 1) * o.kb; b.zem = o.zem; b.H = b.kirma ? g + .25 : o.cati === 'duz' ? (o.boy ? g - .95 : g) : g - .95 + (o.cati === 'gece' ? .16 : .3); } }
  if (b.alt) { // bina alti gecit: tavan, yolun en yuksek yerinden 3 m yukarida
    let yu = b.y0; for (const [ax, az, bx, bz] of b.yolu) for (let q = 0; q <= 6; q++) { const x = ax + (bx - ax) * q / 6, z = az + (bz - az) * q / 6; if (icte(b.r, x, z)) yu = Math.max(yu, yuk(x, z)); }
    b.gy = yu + 3.0; b.H = Math.max(b.H, b.gy - b.y0);
  }
  b.ust = b.y0 + b.H + (b.kirma ? 0 : .95);
  stat.kat[b.kat] = (stat.kat[b.kat] || 0) + 1; stat.stil[b.stil] = (stat.stil[b.stil] || 0) + 1;
}
if (process.env.DUR === 'isletme') { fs.writeFileSync(path.join(V, 'dene_vitrin.f32'), Buffer.from(vitrin.a.buffer, 0, vitrin.n * 4)); log('deneme', stat.dukkan, JSON.stringify(stat)); process.exit(0); }
log('kat dagilimi', JSON.stringify(stat.kat), 'tarz', JSON.stringify(stat.stil), 'dukkan duvari', stat.dukkan);

// ---------- yol boyundaki esyalar: lamba, agac, araba (butun sehir bir kerede, sonra parcalara dagitilir)
const TUR = ['balkon', 'camasir', 'tente', 'saksi', 'klima', 'canak', 'merdiven', 'lamba', 'kubbe', 'minare', 'gunes', 'agac0', 'agac1', 'agac2', 'agac3', 'araba0', 'araba1', 'araba2', 'araba3', 'araba4', 'araba5', 'tabela', 'dikey', 'direk', 'baba', 'cop', 'bahce', 'agac4', 'agac5', 'isik', 'bank', 'plamba', 'copk', 'kamelya', 'oyun', 'salincak', 'fitnes', 'palmiye', 'cicek', 'cali', 'kale', 'pota', 'telcit', 'masa', 'parktas', 'superagac', 'top', 'sarmasik', 'otokor', 'otlevha', 'tlevha', 'sdirek', 'slevha', 'durak', 'dlevha', 'kasis', 'gbdok', 'gbbis', 'gbkule', 'btamir', 'edskam', 'cduvar', 'calilik', 'kmasa', 'semsiye', 'tabure', 'manavt', 'askilik', 'apano', 'atm', 'eczane', 'dolapb', 'golgelik', 'takisik', 'asma', 'tezgah'], TNO = Object.fromEntries(TUR.map((t, i) => [t, i]));
let hed = new Dizi(Float32Array, 1 << 20); // kayit: tur, 3x4 donusum, 4 ozel deger (dunya koordinati)
function koy(tur, x, y, z, aci, ax, ay, az, c0 = 1, c1 = 1, c2 = 1, c3 = 0) { if (kaleAlani(x, z, 1.6)) return; const yp = YPAY[tur] ?? (tur.startsWith('araba') ? 1.2 : 0); if (yp && c3 < 2 && yapida(x, z, yp)) return; const c = Math.cos(aci), s = Math.sin(aci); hed.ek(TNO[tur], c * ax, 0, s * az, x, 0, ay, 0, y, -s * ax, 0, c * az, z, c0, c1, c2, c3); }
const YPAY = { lamba: .4, direk: .4, baba: .2, cop: .5, bahce: .3, cduvar: .3, calilik: .5, isik: .2, bank: .5, plamba: .3, copk: .3, kamelya: 1.8, oyun: 2, salincak: 1, fitnes: .6, palmiye: .6, cicek: .8, cali: .5, telcit: .3, masa: .9, parktas: .6 };
const yonAci = (nx, nz) => Math.atan2(nx, nz); // yerel +z ekseni (nx,nz) yonune baksin
const AGN = UB / 8, agB = new Int32Array(AGN * AGN).fill(-1), agL = new Dizi(Float32Array), agS = new Dizi(Int32Array); let agT = 0, arT = 0, laT = 0;
function agEkle(x, z) { const c = kls(Math.floor((z - UZ) / 8), 0, AGN - 1) * AGN + kls(Math.floor((x - UX) / 8), 0, AGN - 1); agL.ek(x, z); agS.ek(agB[c]); agB[c] = agS.n - 1; }
function agYakin(x, z, m) { const a = Math.floor((x - UX) / 8), b = Math.floor((z - UZ) / 8); for (let j = Math.max(0, b - 1); j <= Math.min(AGN - 1, b + 1); j++) for (let i = Math.max(0, a - 1); i <= Math.min(AGN - 1, a + 1); i++) for (let q = agB[j * AGN + i]; q >= 0; q = agS.a[q]) if (Math.hypot(agL.a[q * 2] - x, agL.a[q * 2 + 1] - z) < m) return true; return false; }
const TON = [[1, 1, 1], [1.12, 1.08, .8], [.86, 1.02, .86], [1.2, 1.05, .72], [.95, .92, .8]];
function agac(x, z, tur, b, R, ara = 3.2, yon = null) { // yon verilirse kaldirim agaci: cukuru yola paralel durur
  if (agYakin(x, z, ara) || yapida(x, z, 1.1)) return false; agEkle(x, z);
  const t = TON[Math.floor(R() * TON.length)], k = b * (.8 + R() * .45); koy('agac' + tur, x, yuk(x, z) - .08, z, yon === null ? R() * 6.28 : yon + Math.floor(R() * 4) * Math.PI / 2, k, k * (.9 + R() * .25), k, t[0], t[1], t[2], R() * .98 + (yon === null ? 0 : 1)); agT++; return true;
}
fs.writeFileSync(path.join(V, 'c_gecit.json'), JSON.stringify(binalar.filter((b) => b.alt).map((b) => [Math.round(b.S), +b.x.toFixed(1), +b.z.toFixed(1), +(b.gy - b.y0).toFixed(2), b.kat, b.yolu.map((s) => s.map((v) => +v.toFixed(2)))])));
const anaAgac = new Set(); // ana yol boyundaki agaclar uzaktan da gorunur
const gecitler = TRAFIK.gecit, gecitH = new Map(); // yaya gecitleri
for (const g of gecitler) { const k = Math.floor(g[0] / 16) * 65536 + Math.floor(g[1] / 16); if (!gecitH.has(k)) gecitH.set(k, []); gecitH.get(k).push(g); }
const gecitY = (x, z, m) => { const i = Math.floor(x / 16), j = Math.floor(z / 16); for (let a = -1; a <= 1; a++) for (let b = -1; b <= 1; b++) for (const g of gecitH.get((i + a) * 65536 + j + b) || []) if (Math.hypot(g[0] - x, g[1] - z) < m + g[4] * .3 && Math.abs((g[0] - x) * g[2] + (g[1] - z) * g[3]) < m) return true; return false; }; // (x,z) bir gecide yol boyunca m'den yakin mi
const arabaTur = (t) => t < .30 ? 0 : t < .55 ? 1 : t < .71 ? 2 : t < .82 ? 3 : t < .95 ? 4 : 5; // sedan, hatchback, hafif ticari, eski sedan, SUV, minibus
const tel = new Dizi(Float32Array), cikart = []; let diT = 0; // kablolar: ax ay az bx by bz yaricap; yere cizilenler: x z tx tz en boy no
const telGecer = (ax, ay, az, bx, by, bz) => { for (let q = 1; q < 10; q++) { const t = q / 10, o = binada(ax + (bx - ax) * t, az + (bz - az) * t); if (o && !o.atla && o.ust > ay + (by - ay) * t - .3) return false; } return true; };
function direkTel(x, z, on, R) { // onceki direge ve yakindaki evlere kablo
  const y = yuk(x, z); if (on && Math.hypot(on[0] - x, on[2] - z) < 54 && telGecer(on[0], on[1] + 7, on[2], x, y + 7, z)) { tel.ek(on[0], on[1] + 7.98, on[2], x, y + 7.98, z, .017, on[0], on[1] + 7.42, on[2], x, y + 7.42, z, .010); }
  let n = 0, o0 = null; for (let q = 0, s = Math.floor(R() * 8); q < 8 && n < 2; q++) { const a = (q * 3 + s) * Math.PI / 4, c = Math.cos(a), e = Math.sin(a); for (let r = 1; r < 13; r += .5) { const o = binada(x + c * r, z + e * r); if (!o) continue; if (o !== o0 && !o.atla && !o.cami && o.H > 2.4) { tel.ek(x, y + 7.4, z, x + c * (r - .1), Math.min(o.ust - .3, y + 6.4 + R() * .6), z + e * (r - .1), .008); n++; o0 = o; } break; } }
  return [x, y, z];
}
const dkH = new Map(); for (const d of BEL.durak) { const k = Math.floor(d.x / 20) * 65536 + Math.floor(d.z / 20); (dkH.get(k) || dkH.set(k, []).get(k)).push(d); }
const durakta = (x, z) => { const i = Math.floor(x / 20), j = Math.floor(z / 20); for (let a = -1; a <= 1; a++) for (let b = -1; b <= 1; b++) for (const d of dkH.get((i + a) * 65536 + j + b) || []) if (Math.hypot(d.x - x, d.z - z) < 11) return true; return false; };
let isT = 0; { // trafik isiklari: yaklasan suruculerin saginda kollu direk, genis tek yonlu yolda solda ikinci direk, gecidin obur ucunda yaya isigi
  const no = new Map(yollar.map((y, i) => [y, i])), kon = (b, u, s, o, tur, kol, ev, ters) => { for (const [ds, dk] of [[0, 0], [1.2, 0], [0, .5], [2.4, 0], [0, 1.0], [-1, .3]]) { const q = TRAFIK.yer(b, u, Math.min(s + ds, b.L * .8), -(o + Math.sign(o) * dk)); if (!icinde(q.X, q.Z, 30) || duvarD(q.X, q.Z) < .4 || tramD(q.X, q.Z) < .3 || yolD(q.X, q.Z, no.get(b.y)) < .2 || agYakin(q.X, q.Z, 1)) continue; const E = TRAFIK.EVR[ev], n = ters ? -1 : 1; const yz = b.yapi[u], ac = yonAci(q.tx * n, q.tz * n), us = b.y.us[u ? b.i1 : b.i0] + (u ? -1 : 1) * Math.min(s + ds, b.L * .8); if (yz) hed.ek(TNO.isik, Math.cos(ac), 0, Math.sin(ac), q.X, 0, 1, 0, YAPI.kotAl(b.y, us) ?? yuk(q.X, q.Z), -Math.sin(ac), 0, Math.cos(ac), q.Z, E[0], E[1], E[2], tur + kls(kol, 0, 9.9) / 10); else koy('isik', q.X, yuk(q.X, q.Z), q.Z, ac, 1, 1, 1, E[0], E[1], E[2], tur + kls(kol, 0, 9.9) / 10); agEkle(q.X, q.Z); isT++; return true; } return false; };
  for (const { b, u, s, ev, yaya, cikis } of TRAFIK.direk) { const y = b.y, r = seritler(y), or = u ? r.or : -r.or, sg = u ? r.sag : -r.sol, o = y.h + .55; if (cikis) { kon(b, u, s, o, 2, 0, ev, false); kon(b, u, s, -o, 2, 0, ev, true); continue; } kon(b, u, s, o, yaya ? 0 : 1, kls(o - (or + sg) / 2 + (r.dar ? .4 : 0), 2.3, 6), ev, false); if (y.tek && y.h >= 3.3) kon(b, u, s, -o, yaya ? 3 : 4, 0, ev, false); else if (yaya) kon(b, u, s, -o, 2, 0, ev, true); }
}
yollar.forEach((y, yi) => {
  seritler(y); const R = rng(y.w + 77), ana = y.ana, P = y.p; let s = 0; const tu = R(), tur = tu < .36 ? 0 : tu < .62 ? 5 : tu < .85 ? 4 : tu < .92 ? 1 : tu < .95 ? 2 : 3, oto = /^(motorway|trunk)/.test(y.c), oyol = /^motorway/.test(y.c);
  let on = null, mg = 5 + R() * 20, iz = 6 + R() * 18, le = 10 + R() * 40, du = 3, co = 12 + R() * 70; const dubali = y.tas === 1 && y.h >= 1.9 && Math.hypot(P[0] - 20, P[1] - 180) < 760 && R() < .6;
  let la = 8 + R() * 14, ag = 5 + R() * 6, ar = [4 + R() * 6, 4 + R() * 6], yan = R() < .5 ? 1 : -1;
  if (y.arac && y.tas !== 2) for (let i = 0; i + 3 < P.length; i += 2) {
    const ax = P[i], az = P[i + 1], dx = P[i + 2] - ax, dz = P[i + 3] - az, L = Math.hypot(dx, dz); if (L < .01) continue; const tx = dx / L, tz = dz / L, nx = -tz, nz = tx; if (y.yz && y.yz[i / 2]) { s += L; on = null; continue; } // kopru ve rampalarin esyasi kendisiyle gelir
    for (let a = 0; a < L; a += 1) {
      const g = s + a; if (g < la && g < ag && g < ar[0] && g < ar[1] && g < mg && g < iz && g < le && g < co && !(dubali && g >= du)) continue;
      const x = ax + tx * a, z = az + tz * a; if (!icinde(x, z, 30)) continue; const kd = kavsakD(x, z), kn = kent(x, z);
      if (g >= la) { if (y.c === 'service' || (ana ? kn < .02 && !(oto && Math.hypot(x, z) < 8000) : kn < .12)) la = g + 12; else { if (oyol) yan = 1; const o = (y.h + (oyol ? 1.7 : .55)) * yan, px = x + nx * o, pz = z + nz * o; if (kd > 5 && duvarD(px, pz) > .7 && yolD(px, pz, yi) > .5 && !avluda(px, pz) && !agYakin(px, pz, 1.4)) { koy(ana ? 'lamba' : 'direk', px, yuk(px, pz), pz, yonAci(-nx * yan, -nz * yan), 1, 1, 1, 1, 1, 1, R()); laT++; if (ana) yan = oyol ? 1 : -yan; else { on = direkTel(px, pz, on, R); diT++; } agEkle(px, pz); la = g + (oyol ? 40 : ana ? 27 : 31); } else la = g + 2; } }
      const ts = Math.max(0, y.h - .8);
      if (g >= mg) { mg = g + 24 + R() * 30; if (kn > .1 && y.h > 1.6) { const o = (R() - .5) * ts * 1.2; cikart.push([x + nx * o, z + nz * o, tx, tz, .68, .68, R() < .62 ? 0 : R() < .6 ? 1 : 15]); } }
      if (g >= iz) { iz = g + 26 + R() * 18; if (kn > .15 && y.h > 2 && kd > 3) { const e = R() < .5 ? 1 : -1, o = (y.h - .27) * e; if (yolD(x + nx * (o + e * .5), z + nz * (o + e * .5), yi) > .1) cikart.push([x + nx * o, z + nz * o, tx, tz, .36, .66, 2]); } }
      if (g >= le) { le = g + 14 + R() * 46; if (kn > .15 && y.tas === 0) { const o = (R() - .5) * 2 * ts, b = .8 + R() * 1.5; cikart.push([x + nx * o, z + nz * o, R() < .5 ? tx : -tz, R() < .5 ? tz : tx, b, b * (.8 + R() * .7), R() < .7 ? 8 : 10]); } }
      if (dubali && g >= du) { du = g + 2.4; const o = (y.h + .26) * yan, px = x + nx * o, pz = z + nz * o; if (kd > 3.5 && duvarD(px, pz) > 1.1 && yolD(px, pz, yi) > .4 && !avluda(px, pz) && !agYakin(px, pz, .8)) koy('baba', px, yuk(px, pz) - .01, pz, 0, 1, 1, 1, 1, 1, 1, R()); }
      if (g >= co) { co = g + 70 + R() * 80; const e = R() < .5 ? 1 : -1, o = (y.h + .85) * e, px = x + nx * o, pz = z + nz * o; if (kn > .2 && kd > 7 && !oto && duvarD(px, pz) > .95 && yolD(px, pz, yi) > .7 && !avluda(px, pz) && !agYakin(px, pz, 1.8)) { koy('cop', px, yuk(px, pz), pz, yonAci(-nx * e, -nz * e) + (R() - .5) * .2, 1, 1, 1, ...(R() < .55 ? [.52, .54, .55] : R() < .6 ? [.10, .32, .17] : [.16, .30, .46]), R()); agEkle(px, pz); } }
      if (g >= ag) { ag = g + (ana ? 8.5 + R() * 2 : 9 + R() * 14); const ol = ana ? .12 + .88 * kn : .45 * kls(kn * 3, .15, 1); for (const e of [1, -1]) { if (R() > ol || (oyol && e < 0)) continue; const o = (y.h + (oyol ? 6 + R() * 5 : 1.25)) * e, px = x + nx * o, pz = z + nz * o; if (kd > 8 && duvarD(px, pz) > (ana ? 2.1 : 1.9) && yolD(px, pz, yi) > .8 && !avluda(px, pz)) if (agac(px, pz, R() < .90 ? tur : [0, 5, 4][Math.floor(R() * 3)], ana ? .92 : .76, R, 3, yonAci(tx, tz)) && ana) anaAgac.add(hed.n / 17 - 1); } }
      for (const e of [0, 1]) if (g >= ar[e]) { if (y.park[e]) { const o = (y.h - PARK_ORTA) * (e ? 1 : -1), px = x + nx * o, pz = z + nz * o, yn = y.tek || e ? 1 : -1; if (kd > (ana ? 12 : 8) && R() < (y.parkZ ? .86 : e ? .66 : .56) * kls(kn * 2.2 - .15, 0, 1) && !gecitY(px, pz, 6) && !durakta(px, pz) && !(y.kasis || []).some((q) => Math.abs(q - g) < 3) && duvarD(px, pz) > 1.25 && yolD(px, pz, yi, true) > 1.2 && !avluda(px, pz) && !hanAgzi(px, pz)) { koy('araba' + arabaTur(R()), px, yuk(px, pz), pz, yonAci(tx * yn, tz * yn) + (R() - .5) * .04, 1, 1, 1, R(), R(), R(), R()); arT++; } } ar[e] = g + 5.4 + R() * 5; }
    }
    s += L;
  }
});
{ const R = rng(777); for (const { b, u, s, L, S } of TRAFIK.ok) for (const q of [s, s + 19]) if (L > q + 8) for (const [o, no] of S) { const p = TRAFIK.yer(b, u, q, -o); if (icinde(p.X, p.Z, 30) && kent(p.X, p.Z) > .06 && !gecitY(p.X, p.Z, 4)) cikart.push([p.X, p.Z, -p.tx, -p.tz, 1.15, 3.2, no]); } // serit oklari
  for (const { b, u, s, L } of TRAFIK.ok) if (R() < .3 && L > 60 && !b.y.tek && b.isik[u] < 0) { const r = seritler(b.y), o = u ? r.ileri[0] : r.geri[0], p = TRAFIK.yer(b, u, s + 9, -o); if (kent(p.X, p.Z) > .1) cikart.push([p.X, p.Z, -p.tx, -p.tz, Math.min(2.4, b.y.h - .5), 2.4, 3]); } }
{ const R = rng(4242), L = YAPI.lamba; for (let i = 0; i < L.length; i += 5) if (icinde(L[i], L[i + 2], 30)) { koy('lamba', L[i], L[i + 1], L[i + 2], yonAci(L[i + 3], L[i + 4]), 1, 1, 1, 1, 1, 1, 2 + R() * .98); laT++; } } // kopru ve rampa lambalari (son deger >= 2)
// apartman parselleri: sinir duvari, bahce, garaj (araclar/parsel.mjs). Kendi arsasi haritada olan kurumlarin (okul, hastane, fabrika...) icinde kurulmaz
const yesG = csr(40, yesiller.length, (i, K) => { const k = kutu(yesiller[i].r); K[0] = k[0]; K[1] = k[1]; K[2] = k[2]; K[3] = k[3]; }), yesilde = (x, z) => { const c = yesG.al(x, z); if (c >= 0) for (let q = yesG.b[c]; q < yesG.b[c + 1]; q++) if (icte(yesiller[yesG.l[q]].r, x, z)) return true; return false; };
const KURUM = sekil.filter((s) => (/^(school|university|college|kindergarten|hospital|clinic|police|fire_station|place_of_worship|bus_station|marketplace|grave_yard|prison|courthouse|townhall|fuel|parking)$/.test(s.t.amenity || '') || /^(industrial|military|commercial|retail|religious|education|railway|cemetery|construction|farmyard)$/.test(s.t.landuse || '') || /^(sports_centre|stadium|park)$/.test(s.t.leisure || '')) && !s.t.building), kurG = csr(60, KURUM.length, (i, K) => { const k = kutu(KURUM[i].r); K[0] = k[0]; K[1] = k[1]; K[2] = k[2]; K[3] = k[3]; }), kurumda = (x, z) => { const c = kurG.al(x, z); if (c >= 0) for (let q = kurG.b[c]; q < kurG.b[c + 1]; q++) if (icte(KURUM[kurG.l[q]].r, x, z)) return true; return false; };
const PARSEL = parselKur(binalar, { bG, segG, sx, sH, sA, sK, doe, alan, segU, kls, log, uygun: (b) => (b.stil === 0 || (b.stil === 2 && !b.oz)) && b.S > 60 && !b.atla && !b.anit && !b.cami && !b.alt && !b.kurum && (!b.oz || b.oz.site) && b.eski < .25 && kent(b.x, b.z) > .16 && !yesilde(b.x, b.z) && !otoda(b.x, b.z) && !kurumda(b.x, b.z) });
// parseli olmayan apartman bahcesinin on duvari: kaldirimin ic kenarinda alcak duvar ve demir korkuluk, giriste kapi boslugu
const bahceD = new Dizi(Float32Array); let baT = 0;
for (const b of binalar) {
  if (PARSEL[b.i] || b.stil !== 0 || b.kat < 3 || b.alt || b.atla || b.anit || b.S < 110) continue; const R = rng(Math.floor(b.x * 13 + b.z * 29)); if (R() > .80) continue;
  const kenar = kenarlar(b), gk = girisDuvari(kenar), tip = R(), rk = b.renk;
  kenar.forEach((k, ki) => {
    if (!k.yol || k.icR || k.L < 6 || k.yd < 1.9 || (b.duk && b.duk.includes(ki))) return; const tx = k.nz, tz = -k.nx, of = k.yd - .25, nb = Math.max(1, Math.round(k.L / b.bayH)), gu = ki === gk ? (girisYeri(b, false, nb) + .5) * k.L / nb : -9, a = yonAci(k.nx, k.nz), n = Math.max(1, Math.round((k.L + 2) / 2.5)), w = (k.L + 2) / n;
    for (let q = 0; q < n; q++) {
      const u = -1 + (q + .5) * w; if (Math.abs(u - gu) < w * .5 + .75) continue; let iyi = true; const pt = (e) => [k.ax + tx * (u + e * w) + k.nx * of, k.az + tz * (u + e * w) + k.nz * of];
      for (const e of [-.5, 0, .5]) { const [x, z] = pt(e), d = yolD(x, z, -1, true); if (d < 2.4 || yolD(x, z) < .9 || duvarD(x, z) < .8 || !icinde(x, z, 30) || avluda(x, z)) { iyi = false; break; } } const [x, z] = pt(0); if (!iyi || agYakin(x, z, 1.5) || yapida(x, z, .4)) continue;
      const [ax, az] = pt(-.5), [bx, bz] = pt(.5), ya = Math.min(yuk(ax, az), yuk(bx, bz)); koy('bahce', x, ya + .08, z, a, w + .02, 1, 1, rk[0] / 255, rk[1] / 255, rk[2] / 255, tip); bahceD.ek(ax, az, bx, bz); baT++;
    }
  });
}
// suyun ustunden gecen yol: iki yaninda tas korkuluk; kaldirimi kuru kalir (su.gdshader yolun 1.9 m otesine kadar suyu cizmez)
const suL = js('su.json'), suKu = suL.map(([, r]) => kutu(r)), suda = (x, z) => suL.some(([, r], i) => { const k = suKu[i]; return x > k[0] && z > k[1] && x < k[2] && z < k[3] && icte(r, x, z); }); let koT = 0;
for (let s = 0; s < ns; s++) { const o = s * 4, ax = sx[o], az = sx[o + 1], bx = sx[o + 2], bz = sx[o + 3], L = Math.hypot(bx - ax, bz - az); if (sK[s] || L < .5 || !suKu.some((k) => Math.max(ax, bx) > k[0] - 9 && Math.min(ax, bx) < k[2] + 9 && Math.max(az, bz) > k[1] - 9 && Math.min(az, bz) < k[3] + 9)) continue;
  const n = Math.max(1, Math.round(L / 2.5)), w = L / n, tx = (bx - ax) / L, tz = (bz - az) / L; for (const g of [1, -1]) for (let q = 0; q < n; q++) { const f = (sH[s] + 2.02) * g, pt = (e) => [ax + tx * ((q + .5 + e) * w) - tz * f, az + tz * ((q + .5 + e) * w) + tx * f], [x, z] = pt(0);
    if (![0, 2.4, -2.4].some((e) => suda(x + tx * e, z + tz * e)) || [-.5, 0, .5].some((e) => yolD(...pt(e)) < 1.95) || !icinde(x, z, 30) || duvarD(x, z) < .4 || yapida(x, z, .4)) continue; const [cx, cz] = pt(-.5), [dx, dz] = pt(.5);
    koy('bahce', x, Math.min(yuk(cx, cz), yuk(dx, dz)) + .06, z, yonAci(-tz * g, tx * g), w + .04, 1, 1, .60, .56, .50, .9); bahceD.ek(cx, cz, dx, dz); koT++; } }
log(`suyun ustunden gecen yollara ${koT} parca korkuluk`);
const { YAZI: YOLYAZI, KAS } = levhaKur({ yollar, nokta, seritler, yuk, yolD, duvarD, icinde, koy, yonAci, bahceD, hed, TNO, log, rng, agEkle, agYakin, yapida, tramD, kavsakD, gecitY, BEL, IS: TRAFIK.IS, otoda });
fs.writeFileSync(path.join(OUT, 'kasis.bin'), Buffer.from(Float32Array.from(KAS).buffer)); // x z tx tz yari genislik
fs.writeFileSync(path.join(OUT, 'kurum_yol.json'), JSON.stringify(YOLYAZI));
for (const [x, z, dx, dz, t] of HAN.araba || []) { const R = rng(Math.floor(x * 31 + z * 17)); for (let q = 0; q < 5; q++) R(); koy('araba' + (t ?? arabaTur(R())), x, yuk(x, z), z, yonAci(dx, dz) + (R() - .5) * .07, 1, 1, 1, R(), R(), R(), R()); arT++; } // han avlularinda park etmis arabalar
for (const [x, z, t, b] of [...(HAN.agac || []), ...(KENT.agac || [])]) { const R = rng(Math.floor(x * 13 + z * 29)), k = b * (.9 + R() * .2); koy('agac' + t, x, yuk(x, z) - .08, z, R() * 6.28, k, k, k, 1, 1, 1, R() * .98); agEkle(x, z); agT++; }
for (const y of yollar) if (y.ad === 'Gaziler Caddesi' && y.c === 'pedestrian') { let s = 9; for (let i = 0; i + 3 < y.p.length; i += 2) { const dx = y.p[i + 2] - y.p[i], dz = y.p[i + 3] - y.p[i + 1], L = Math.hypot(dx, dz); while (s < L) { const x = y.p[i] + dx / L * s, z = y.p[i + 1] + dz / L * s, nx = -dz / L, nz = dx / L, g = yuk(x, z), tut = (e) => { for (let d = 1.5; d < 8.5; d += .2) { const b = binada(x + nx * d * e, z + nz * d * e); if (b) return !b.atla && (b.ust > g + 5 || b.duzDam) ? d : 0; } return 0; }, a = tut(1), c = tut(-1); if (!a || !c || a + c < 5) { s += 2.5; continue; } const o = (a - c) / 2; koy('takisik', x + nx * o, g + 4.85, z + nz * o, yonAci(dx / L, dz / L), (a + c) / 8.4, 1, 1, 1, 1, 1, 2); s += 14; } s -= L; } } // caddenin ustunde iki cepheye tutunan isik kemerleri
for (const [t, x, z, a, k, y] of KENT.esya || []) koy(t, x, (y ?? yuk(x, z)) - .02, z, a, k, k, k, ...(t === 'cali' ? [.31, .45, .21] : [1, 1, 1]), 0); // buyuk yapilarin onundeki cali, bank
// parklar ve spor sahalari (araclar/park.mjs)
const PARK = parkKur({ yesiller, yollar, koy, yuk, doe, icte, segU, duvarD, yolD: (x, z, h = -1, a = false) => yolD(x, z, h, a), suda, rng, kls, yonAci, log, agac: (x, z, t, k, R) => { if (agYakin(x, z, 1.5)) return; const b = k * (.92 + R() * .16); koy('agac' + t, x, yuk(x, z) - .08, z, R() * 6.28, b, b, b, 1, 1, 1, R() * .98); agEkle(x, z); agT++; }, ozelPark: OZEL_PARK, camli });
fs.writeFileSync(path.join(OUT, 'kurum_park.json'), JSON.stringify(PARK.ad));
arT += otoparkKur(OTO, { yollar, icte, yolD, yolNo: () => sY[enS], duvarD, agYakin, agEkle, yapida, suda, icinde, yuk, koy, yonAci, arabaTur, rng, segU, cizgi: PARK.cizgi, log });
{ const S = process.env.PARCA ? new Set(process.env.PARCA.split(',')) : null, sec = S && ((x, z) => { const i = Math.floor((x - UX) / PB), j = Math.floor((z - UZ) / PB); for (let a = -1; a <= 1; a++) for (let b = -1; b <= 1; b++) if (S.has(`${Math.floor((x + a * 30 - UX) / PB)}_${Math.floor((z + b * 30 - UZ) / PB)}`)) return true; return S.has(`${i}_${j}`); }); // yalniz secilen parcalar ve 30 m cevresi
  parselYap(PARSEL, { B: binalar, kenarlar, girisDuvari, girisYeri, yolD, duvarD, yuk, icinde, avluda, yesilde, suda, yapida, tramD, agYakin, agEkle, koy, agac, yonAci, bahceD, rng, kls, arabaTur, sec, saha: PARK.saha, cizgi: PARK.cizgi, V, log }); }
const yolE = hed.son, yeN = yolE.length / 17, yeB = new Int32Array(PN * PN + 1), yeL = new Int32Array(yeN);
for (let i = 0; i < yeN; i++) yeB[parcaNo(yolE[i * 17 + 4], yolE[i * 17 + 12]) + 1]++; for (let i = 0; i < PN * PN; i++) yeB[i + 1] += yeB[i];
{ const y = yeB.slice(); for (let i = 0; i < yeN; i++) yeL[y[parcaNo(yolE[i * 17 + 4], yolE[i * 17 + 12])]++] = i; }
log(`yol boyu: lamba ${laT}, agac ${agT}, araba ${arT}, yaya gecidi ${gecitler.length}, direk ${diT}, isik diregi ${isT}, kablo ${tel.n / 7}, bahce duvari ${baT}, yer isareti ${cikart.length}`);

// ---------- parca uretimi
const yuv = (v) => Math.round(v * 64) / 64; // 1.5 cm'ye yuvarla: gozle gorulmez, dosya cok kuculur
let ox = 0, oz = 0, parca = null; // o anki parcanin merkezi ve 3x3 karenin tamponlari
const bosKare = () => ({ dp: [], dn: [], du: [], dv: [], d0: [], d1: [], cp: [], cn: [], cu: [], c1: [], ci: [] });
const kareNo = (x, z) => kls(Math.floor((z - oz) / KB + 1.5), 0, 2) * 3 + kls(Math.floor((x - ox) / KB + 1.5), 0, 2);
function duvar(P, k, y0, y1, taban, H, kod, bay, mask, zem, renk, th, u0 = 0, u1 = k.L) { // a: u=0 ucu, b: u=L ucu. UV2.x: duvar boyu (1/8 m) * 2048 + tabana gore zemin yuksekligi
  const dx = (k.bx - k.ax) / k.L, dz = (k.bz - k.az) / k.L, X = (u) => u <= 0 ? k.ax : u >= k.L ? k.bx : k.ax + dx * u, Z = (u) => u <= 0 ? k.az : u >= k.L ? k.bz : k.az + dz * u;
  const yer = (u) => yuk(X(u) + k.nx * .4, Z(u) + k.nz * .4) - taban;
  if (u1 - u0 > 9 && Math.abs(yer((u0 + u1) / 2) - (yer(u0) + yer(u1)) / 2) > .12) { const bm = bay % 64, n = Math.round((u1 - u0) / bm), or = u0 + Math.round(n / 2) * bm; if (or - u0 > 2 && u1 - or > 2) { duvar(P, k, y0, y1, taban, H, kod, bay, mask, zem, renk, th, u0, or); duvar(P, k, y0, y1, taban, H, kod, bay, mask, zem, renk, th, or, u1); return; } }
  const ax = yuv(X(u0) - ox), az = yuv(Z(u0) - oz), bx = yuv(X(u1) - ox), bz = yuv(Z(u1) - oz), a = yuv(y0), b = yuv(y1), ua = yuv(u0), ub = yuv(u1), nx = Math.round(k.nx * 512) / 512, nz = Math.round(k.nz * 512) / 512;
  const lk = Math.min(8191, Math.floor(k.L * 8)) * 2048, ga = lk + kls(Math.round((yer(u0) + 8) * 128), 0, 2047), gb = lk + kls(Math.round((yer(u1) + 8) * 128), 0, 2047);
  P.dp.push(ax, a, az, ax, b, az, bx, b, bz, bx, a, bz);
  for (let q = 0; q < 4; q++) { P.dn.push(nx, 0, nz); P.dv.push(q < 2 ? ga : gb, H); P.d0.push(kod, bay, mask, zem); P.d1.push(renk[0], renk[1], renk[2], th * 255); }
  P.du.push(ua, a - taban, ua, b - taban, ub, b - taban, ub, a - taban);
}
function yuzey(P, pts, uvs, tri, renk, tip, n) {
  const i = P.cp.length / 3, nx = Math.round(n[0] * 512) / 512, ny = Math.round(n[1] * 512) / 512, nz = Math.round(n[2] * 512) / 512;
  for (let q = 0; q < pts.length; q++) { P.cp.push(yuv(pts[q][0] - ox), yuv(pts[q][1]), yuv(pts[q][2] - oz)); P.cn.push(nx, ny, nz); if (uvs) P.cu.push(yuv(uvs[q][0]), yuv(uvs[q][1])); else P.cu.push(0, 0); P.c1.push(renk[0], renk[1], renk[2], tip); }
  for (const t of tri) P.ci.push(i + t);
}
function yuzN(a, b, c) { const u = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], v = [c[0] - a[0], c[1] - a[1], c[2] - a[2]]; let n = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]; const L = Math.hypot(...n) || 1; n = n.map((q) => q / L); return n[1] < 0 ? n.map((q) => -q) : n; }

const DOR = [0, 1, 2, 0, 2, 3], TER = [0, 2, 1, 0, 3, 2];
function dort(P, p, uv, renk, tip, n) { const u = [0, 1, 2].map((q) => p[2][q] - p[0][q]), v = [0, 1, 2].map((q) => p[1][q] - p[0][q]); yuzey(P, p, uv, (u[1] * v[2] - u[2] * v[1]) * n[0] + (u[2] * v[0] - u[0] * v[2]) * n[1] + (u[0] * v[1] - u[1] * v[0]) * n[2] > 0 ? DOR : TER, renk, tip, n); } // on yuzu n'e bakan dortgen
function camiKur(b, f) { // f(tur, x, y, z, aci, sx, sy, sz): kubbe ve minareler
  const o = doe(b.r), m = Math.min(o.a, o.b), R = rng(Math.floor(b.x * 7 + b.z * 3)), H = b.H + .95, y0 = b.y0;
  const r = kls(m * .33, 2.2, 11), an = Math.atan2(o.dz, o.dx); f('kubbe', o.x, y0 + H + .1, o.z, -an, r, r, r);
  if (Math.max(o.a, o.b) > m * 1.45 && m > 9) for (const s of [-1, 1]) f('kubbe', o.x + o.dx * s * (r * 1.35), y0 + H + .05, o.z + o.dz * s * (r * 1.35), -an, r * .45, r * .45, r * .45);
  const h = kls(17 + Math.sqrt(b.S) * .55, 18, 42), sy = b.S > 900 ? 2 : 1, kose = Math.floor(R() * 4);
  for (let q = 0; q < sy; q++) { const a = (kose + q * 2) % 4, su = a & 1 ? 1 : -1, sv = a & 2 ? 1 : -1, x = o.x + o.dx * su * (o.a / 2 - .9) - o.dz * sv * (o.b / 2 - .9), z = o.z + o.dz * su * (o.a / 2 - .9) + o.dx * sv * (o.b / 2 - .9); f('minare', x, y0 - .5, z, R() * 3, kls(h / 24, .85, 1.5), h, kls(h / 24, .85, 1.5)); }
}

let ozelYap = null;
function binaYap(b, carp) {
  if (b.oz && !b.anit) { ozelYap(b, carp); if (b.ozd) { const s = Object.create(b); Object.assign(s, { asil: b, oz: null, stil: 2, duk: b.ozd, serit: 1, zem: b.oz.zem, ust: b.y0 + b.oz.zem, bayH: OFB, carsi: false, site: null, kirma: false }); binaYap(s, []); } return; } // is haninin zemin kati: normal dukkan cephesi
  if (b.anit) { for (const k of kenarlar(b)) carp.push(k.ax, k.az, k.bx, k.bz); return; } // govdesi kendi modeliyle gelir, burada yalniz carpisma cizgisi
  const R = b.R, P = parca[kareNo(b.x, b.z)], n = b.r.length, kendi = b.asil || b, kenar = kenarlar(kendi), { zem, kirma, H: govde, ust } = b, H = govde + .95;
  const sR = b.site ? (q) => b.site[q] : R; // sitede bloklar ayni suslemeyi paylasir
  const yce = b.stil === 0 ? b.yc || 0 : 0, ytur = yce & 7, deko = ((b.stil === 1 ? false : yce ? ytur === 6 || (ytur === 2 && sR(1) < .5) : sR(1) < .50) ? 16 : 0) + (b.stil === 0 && b.kat > 2 && !yce && sR(2) < .40 ? 32 : 0) + (R() < (b.stil === 1 ? .8 : yce ? .64 : .24) ? 64 : 0);
  const bayH = b.bayH;
  const u0 = sR(3), balT = u0 < .26 ? 0 : u0 < .54 ? 1 : u0 < .68 ? 2 : u0 < .82 ? 3 : 4, u1 = sR(4), balTur = yce ? (u1 < .10 ? u1 * .9 : u1 < .52 ? .27 + (u1 - .10) * .8 : .63 + (u1 - .52) * .26) : u1 < .24 ? u1 : u1 < .80 ? .27 + (u1 - .24) * .6 : .63 + (u1 - .80) * .6, balRenk = R() < .6 ? (yce && sR(1) < .55 ? YIKI[yce >> 3] : b.renk) : [238, 236, 231], alt = b.alt ? b.gy : b.mn - .8, dpB = 1.15 + Math.floor(b.th * 3) * .15;
  const kapK = b.stil !== 0 ? 0 : yce ? (R() < .22 ? 0 : R() < .72 ? 2 : 1) : b.kat > 2 ? (R() < .28 ? 0 : R() < .5 ? 1 : R() < .4 ? 2 : 3) : (R() < .45 ? 0 : R() < .25 ? 1 : 3);
  const girK = girisDuvari(kenar);
  kenar.forEach((k, ki) => {
    if (b.serit ? !b.duk.includes(ki) : gorunmez(b, k)) { stat.ortak++; return; }
    const duk = !!b.duk && b.duk.includes(ki), nb = Math.max(1, Math.round(k.L / bayH)), bay = k.L / nb; let st = b.stil, mask = 0;
    if ((k.kom || k.dar) && st !== 3) st = b.stil === 1 || b.stil === 4 ? 4 : 5;
    if (k.kom && b.stil === 1) st = 1;
    const kor = !!(k.kom || k.dar), tx = k.nz, tz = -k.nx, a = yonAci(k.nx, k.nz), taban = (f) => b.y0 + (f ? zem + (f - 1) * 3 : 0), gir = ki === girK ? girisYeri(b, duk, nb) : -1;
    const ack = !k.yol && !kor && !k.icR && b.kat > 4 && ![.2, .5, .8].some((t) => binada(k.ax + (k.bx - k.ax) * t + k.nx * 7, k.az + (k.bz - k.az) * t + k.nz * 7, b)); if (ack) stat.ack = (stat.ack || 0) + 1; // onu acik yuksek blok: sokaktan uzak olsa da her yani pencereli ve balkonlu
    if (b.stil === 0 && b.kat >= 3 && !kor && k.L > 5.5 && nb < 23 && !k.icR && (k.yol || b.th * 7 % 1 < (ack ? .92 : .62)) && !binada(k.mx + k.nx * 2.6, k.mz + k.nz * 2.6, b)) {
      const gr = []; // yan yana araliklar tek uzun balkon olur: [ilk, son]
      if (nb < 3) gr.push([0, nb - 1]); else if (balT === 0) gr.push([Math.floor(nb * .25), Math.max(Math.floor(nb * .25), Math.ceil(nb * .75) - 1)]); else if (balT === 1) { const w = Math.max(1, Math.min(3, Math.floor(nb * .3))); gr.push([0, w - 1], [nb - w, nb - 1]); }
      else if (balT === 2) for (let q = 1; q < nb; q += 2) gr.push([q, q]); else if (balT === 3) for (let q = 1; q < nb - 1; q += 4) gr.push([q, Math.min(q + 2, nb - 2)]); else gr.push([0, Math.min(1, nb - 2)], [nb - 1, nb - 1]);
      for (const [q0, q1] of gr) {
        for (let q = q0; q <= q1; q++) mask |= 1 << q;
        const u = (q0 + q1 + 1) / 2 * bay, x = k.ax + tx * u, z = k.az + tz * u, gw = (q1 - q0 + 1) * bay - .26;
        const yer = Math.max(...[-.45, 0, .45].map((e) => yuk(x + tx * gw * e + k.nx * dpB, z + tz * gw * e + k.nz * dpB))); // yokusta yere gomulen balkon konmaz
        for (let f = 1; f < b.kat; f++) {
          const y = taban(f); if (y < yer + 2.4) continue; const kpl = R() < .13; stat.balkon++; koy('balkon', x, y, z, a, gw, kpl ? 2.84 : 1, dpB, balRenk[0] / 255, balRenk[1] / 255, balRenk[2] / 255, kpl ? .77 + R() * .14 : balTur);
          if (f === b.kat - 1 && kpl) koy('balkon', x, y + 3, z, a, gw + .1, 1, dpB + .05, balRenk[0] / 255, balRenk[1] / 255, balRenk[2] / 255, .96); if (kpl) continue;
          const cw = Math.min(gw * .85, 2.7), co = (R() - .5) * (gw - cw - .2), X = x + tx * co, Z = z + tz * co; if (R() < .13) koy('camasir', X, y + 1.0, Z, a, cw, 1, dpB, R(), R(), R(), R()); else if (R() < .16) koy('saksi', X, y + .98, Z, a, Math.min(gw, 2.6), 1, dpB, R(), 0, 0, 0);
        }
      }
    }
    const kod = (kor && b.stil !== 1 && b.stil !== 4 ? 5 : (st === 4 && b.stil === 1 ? 1 : st)) + (duk ? 8 : 0) + deko + (gir + 1) * 128 + (k.yol || ack ? 4096 : 0) + kapK * 8192 + b.tab * 32768 + (b.carsi ? 4194304 : 0) + (kor && (b.stil === 1 || b.stil === 4) ? 8388608 : 0);
    // yokusta her dukkan ve giris kapisi kendi onundeki zemine oturur
    const tb = new Array(nb).fill(b.y0), dk = new Array(nb).fill(duk), IS = duk && !kor && !b.alt ? dukkanBol(b, ki, k, nb, bay, gir, R) : [], sb = new Array(nb).fill(null), tk = new Array(nb).fill(b.tab); for (const s of IS) for (let q = s.q0; q < s.q1; q++) { sb[q] = s; tk[q] = 96 + icNo(s, q); }
    if (duk && !(b.carsi && !(b.tek && b.tek.includes(ki)))) for (let q = 0; q < nb; q++) if (!sb[q] && q !== gir) dk[q] = false; // sokak arasinda yalniz kayitli dukkan: yani konut kalir
    if (!kor && !b.alt && b.stil !== 4 && b.stil !== 3 && (duk || gir >= 0)) {
      for (let q = 0; q < nb; q++) if (duk || q === gir) { let g = -1e9; for (const e of [.08, .5, .92]) g = Math.max(g, yuk(k.ax + tx * (q + e) * bay + k.nx * .4, k.az + tz * (q + e) * bay + k.nz * .4)); tb[q] = Math.min(g + .14, b.y0 + zem - 2.7); if (duk && zem + b.y0 - tb[q] < 3.2) { dk[q] = false; if (q !== gir) tb[q] = b.y0; } }
      if (duk && dk.every((v) => v)) { const m = Math.max(...tb); if (m - Math.min(...tb) < .26) tb.fill(m); }
      for (const s of IS) { const g = tb.slice(s.q0, s.q1), m = Math.max(...g); if (g.length > 1 && m - Math.min(...g) < .5 && zem + b.y0 - m >= 3.2) for (let q = s.q0; q < s.q1; q++) if (dk[q]) tb[q] = m; }
    }
    { const dv = (y0, y1, t, kd, u0, u1) => duvar(P, k, y0, y1, t, H + b.y0 - t, kd, bay + 64 * yce, mask, zem + b.y0 - t, b.renk, b.th, u0, u1), seg = [];
      for (let q0 = 0, q = 1; q <= nb; q++) if (q === nb || Math.abs(tb[q] - tb[q0]) > .02 || dk[q] !== dk[q0] || tk[q] !== tk[q0]) { seg.push([q0, q]); q0 = q; }
      if (seg.length === 1 && Math.abs(tb[0] - b.y0) < .05 && tk[0] === b.tab && dk[0] === duk) { tb.fill(b.y0); dv(alt, ust, b.y0, kod, 0, k.L); }
      else { if (ust > b.y0 + zem + .05) dv(b.y0 + zem, ust, b.y0, kod, 0, k.L); for (const [q0, q1] of seg) dv(alt, b.y0 + zem, tb[q0], (dk[q0] || !duk ? kod : kod - 8) + (tk[q0] - b.tab) * 32768, q0 * bay, q1 === nb ? k.L : q1 * bay); } }
    if (!b.alt) carp.push(k.ax, k.az, k.bx, k.bz); stat.duvar++;
    if (kor) return;
    if (gir >= 0 && b.stil === 0 && b.kat > 2 && k.yd !== undefined) { const u = (gir + .5) * bay; koy('balkon', k.ax + tx * u, tb[gir] + 2.66, k.az + tz * u, a, 2.3, 1, 1.05, .86, .85, .82, .96); } // giris sundurmasi
    if (duk) {
      const gaz = k.yol.ad === 'Gaziler Caddesi' && k.yol.c === 'pedestrian', sac = ((b.carsi && b.stil === 1) || gaz) && !binada(k.mx + k.nx * 1.5, k.mz + k.nz * 1.5, kendi), gzR = gaz ? [[150, 164, 180], [118, 58, 48], [96, 88, 82], [150, 164, 180]][Math.floor(R() * 4)] : null; // Gaziler: dukkanlarin ustunde oluklu sac
      if (gaz && sac && R() < .62) { const m = Math.max(1, Math.round(k.L / 2)); for (let q = 0; q < m; q++) { const u = (q + .5) * k.L / m; koy('golgelik', k.ax + tx * u, b.y0 + zem + .62, k.az + tz * u, a, k.L / m, 1, 1, 1, 1, 1, 2); } }
      if (sac) { // carsi: dukkanlarin ustunde kiremit sacak
        const g = 1.2, A = (u, d, h) => [k.ax + tx * u + k.nx * d, b.y0 + zem + h, k.az + tz * u + k.nz * d], L = k.L, e = .10, u2 = [A(-e, .02, .06), A(L + e, .02, .06), A(L + e, g, -.36), A(-e, g, -.36)], n = Math.hypot(.42, g - .02), nu = [k.nx * .42 / n, (g - .02) / n, k.nz * .42 / n];
        dort(P, [u2[3], u2[2], u2[1], u2[0]], [[0, 0], [L, 0], [L, n], [0, n]], gzR || [232, 226, 220], gzR ? 160 : 255, nu); const d = u2.map((v) => [v[0], v[1] - .07, v[2]]); dort(P, d, null, [104, 70, 44], 128, nu.map((v) => -v)); dort(P, [u2[3], u2[2], d[2], d[3]], null, [92, 60, 38], 128, [k.nx, 0, k.nz]);
      }
      for (let q = 0; q < nb; q++) {
        if (q === gir || !dk[q] || sb[q]) continue; const y = tb[q] + Math.min(zem + b.y0 - tb[q] - 1.12, 2.62) + .07, u = (q + .5) * bay, x = k.ax + tx * u, z = k.az + tz * u, no = b.carsi ? (b.tab + q * 11) % 32 : 32 + (b.tab + q * 37) % 64, eT = b.stil === 1; if (y < yuk(x + k.nx * .5, z + k.nz * .5) + 1.9) continue;
        koy('tabela', x, y + (eT ? .02 : 0), z, a, bay * (eT ? .84 : .965), eT ? .50 : .84, eT ? .09 : .17, no, R(), eT ? 1 : 0, R());
        if (!sac && R() < .34 && k.yd > .4 && bay > 1.8 && y > yuk(x + k.nx, z + k.nz) + 2.0) koy('tente', x, y - .02, z, a, bay * .95, 1, 1.15 + R() * .5, R(), R(), R(), R());
        }
      for (const s of IS) { // semtin dukkanlari ve kayitli isletmeler: genis dukkana genis tabela
        if (!dk[s.q0] || !dk[s.q1 - 1]) continue; const w = (s.q1 - s.q0) * bay, yt = Math.max(...tb.slice(s.q0, s.q1)), y = yt + Math.min(zem + b.y0 - yt - 1.12, 2.62) + .07, n = Math.max(1, Math.round(w / 5.4)), c = R(), d = R(), th = w / n > 4.6 ? .92 : .84, sc = [R(), R(), R(), R()], ta = { kafe: .85, bufe: .6, lokanta: .6, manav: .95, market: .6, pasta: .6, giyim: .35 }[s.on] ?? .24;
        const M = [(s.q0 + s.q1) / 2 * bay]; if ([.06, .5, .94].some((e) => { const u = (s.q0 + (s.q1 - s.q0) * e) * bay; return y < yuk(k.ax + tx * u + k.nx * .5, k.az + tz * u + k.nz * .5) + 1.9; })) continue;
        for (let e = 0; e < n; e++) { const u = s.q0 * bay + (e + .5) * w / n; koy('tabela', k.ax + tx * u, y, k.az + tz * u, a, w / n * (n > 1 ? .985 : .965), th, .17, n > 1 && e === n - 1 && s.on === 'banka' ? NO.BANKAMATİK : s.no, c, 0, d); }
        const acik = !sac && k.yd > -1.2 && y > yuk(k.ax + tx * M[0] + k.nx, k.az + tz * M[0] + k.nz) + 2.0; if (acik && R() < ta) for (let q = s.q0; q < s.q1; q++) koy('tente', k.ax + tx * (q + .5) * bay, y - .02, k.az + tz * (q + .5) * bay, a, bay * .985, 1, 1.15 + sc[0] * .5, sc[1], sc[2], sc[3], sc[0]);
        const yaya = k.yol.c === 'pedestrian'; dukkanOnu(s, { k, bay, a, tx, tz, y: yt, R, koy: kendi.kcarsi ? (ad, x, y, z, ...q) => { if (ad === 'kmasa') MASA.push([x, z, s]); koy(ad, x, y, z, ...q); } : koy, yuk, ust: b.y0 + zem - yt, yaya, bos: (x, z) => kendi.kcarsi && meydanDolu(x, z, k, kendi, s) ? 0 : yaya ? 9 : yolD(x, z, -1, true), eks: (x, z) => { const m = yolD(x, z); return enS < 0 ? 99 : m + sH[enS]; } }); stat.gercek = (stat.gercek || 0) + s.g;
        if (b.kat > 1 && s.q0 && R() < .26 && !(mask >> Math.min(s.q0, 22) & 1) && !(mask >> Math.min(s.q0 - 1, 22) & 1)) koy('dikey', k.ax + tx * s.q0 * bay, b.y0 + zem + .25, k.az + tz * s.q0 * bay, a, .15, 1.5 + R() * .9, .55 + R() * .15, s.no, R(), 0, R());
      }
    }
    if (b.stil < 2) for (let f = b.duk || b.alt ? 1 : 0; f < b.kat; f++) for (let q = 0; q < nb; q++) if (!(mask & (1 << q)) && (f || q !== gir) && R() < (b.stil === 0 ? .15 : .05) && bay > 2) { const u = (q + .5) * bay + (R() - .5) * .8, y = taban(f) + (f ? .36 : 2.68); if (y < yuk(k.ax + tx * u + k.nx * .5, k.az + tz * u + k.nz * .5) + 1.9) continue; koy('klima', k.ax + tx * u, y, k.az + tz * u, a, 1, 1, 1, 0, 0, 0, R()); }
  });
  if (b.serit) return;
  if (b.alt) { // alt kat: yolun iki yanindaki parcalar; gecide bakan duvarlar duz sivali, ustte tavan
    const di = [b.r, ...b.d], disi = (k) => di.every((r) => { for (let i = 0; i < r.length; i += 2) { const j = (i + 2) % r.length; if (segU(k.mx, k.mz, r[i], r[i + 1], r[j], r[j + 1]) < .2) return false; } return true; });
    for (const k of carpKenar(b)) { const ic = disi(k), nb = Math.max(1, Math.round(k.L / bayH)); duvar(P, k, b.mn - .8, b.gy, b.y0, H, ic || k.kom || k.dar ? 5 : b.stil, k.L / nb, 0, zem, b.renk, b.th); carp.push(k.ax, k.az, k.bx, k.bz); stat.duvar++; }
    const u = kulak(b.r, b.d), t = []; for (let i = 0; i < u.t.length; i += 3) t.push(u.t[i], u.t[i + 2], u.t[i + 1]); yuzey(P, u.p.map((v) => [v[0], b.gy, v[1]]), null, t, b.renk.map((v) => v * .9), 0, [0, -1, 0]);
  }
  const cr = b.stil === 3 ? b.renk : [[205, 202, 196], [186, 180, 170], [222, 218, 208], [172, 160, 146]][Math.floor(R() * 4)];
  if (kirma) { // kiremit kirma cati
    const q = []; for (let i = 0; i < 8; i += 2) q.push([b.r[i], b.r[i + 1]]);
    const u0 = Math.hypot(q[1][0] - q[0][0], q[1][1] - q[0][1]) + Math.hypot(q[3][0] - q[2][0], q[3][1] - q[2][1]), u1 = Math.hypot(q[2][0] - q[1][0], q[2][1] - q[1][1]) + Math.hypot(q[0][0] - q[3][0], q[0][1] - q[3][1]);
    const s = u0 >= u1 ? q : [q[1], q[2], q[3], q[0]]; // s0-s1 ve s2-s3 uzun kenarlar
    const cx = b.x, cz = b.z, e = s.map(([x, z]) => { const L = Math.hypot(x - cx, z - cz); return [x + (x - cx) / L * .62, z + (z - cz) / L * .62]; });
    const m1 = [(e[1][0] + e[2][0]) / 2, (e[1][1] + e[2][1]) / 2], m0 = [(e[3][0] + e[0][0]) / 2, (e[3][1] + e[0][1]) / 2], U = Math.hypot(m1[0] - m0[0], m1[1] - m0[1]), G = Math.min(u0, u1) / 2 + .8, k = Math.min(.5, G / 2 / U), yk = ust - .02, h = G / 2 * (.42 + b.th * .14);
    const A3 = (p, y) => [p[0], y, p[1]], r0 = [m0[0] + (m1[0] - m0[0]) * k, m0[1] + (m1[1] - m0[1]) * k], r1 = [m1[0] - (m1[0] - m0[0]) * k, m1[1] - (m1[1] - m0[1]) * k];
    const kr = [255, 250, 245].map((v) => v * (.82 + b.th * .2));
    const yz = (p) => { const nn = yuzN(p[0], p[1], p[2]), T = [p[1][0] - p[0][0], 0, p[1][2] - p[0][2]], L = Math.hypot(T[0], T[2]) || 1; const uv = p.map((v) => { const u = ((v[0] - p[0][0]) * T[0] + (v[2] - p[0][2]) * T[2]) / L; const w = Math.hypot(Math.abs(((v[0] - p[0][0]) * T[2] - (v[2] - p[0][2]) * T[0]) / L), v[1] - p[0][1]); return [u, w]; }); yuzey(P, p, uv, p.length === 4 ? [0, 1, 2, 0, 2, 3] : [0, 1, 2], kr, 255, nn); };
    yz([A3(e[0], yk), A3(e[1], yk), A3(r1, yk + h), A3(r0, yk + h)]); yz([A3(e[1], yk), A3(e[2], yk), A3(r1, yk + h)]); yz([A3(e[2], yk), A3(e[3], yk), A3(r0, yk + h), A3(r1, yk + h)]); yz([A3(e[3], yk), A3(e[0], yk), A3(r0, yk + h)]);
    return;
  }
  const yc = ust - .85, u = kulak(b.r, b.d);
  yuzey(P, u.p.map((v) => [v[0], yc, v[1]]), null, u.t, cr, 0, [0, 1, 0]);
  const m = n / 2; if (m < 40) { // parapet: ust ve ic yuz
    const ic = [];
    for (let i = 0; i < m; i++) { const p = [b.r[i * 2], b.r[i * 2 + 1]], a = [b.r[((i + m - 1) % m) * 2], b.r[((i + m - 1) % m) * 2 + 1]], c = [b.r[((i + 1) % m) * 2], b.r[((i + 1) % m) * 2 + 1]]; let d1 = [p[0] - a[0], p[1] - a[1]], d2 = [c[0] - p[0], c[1] - p[1]]; const l1 = Math.hypot(...d1), l2 = Math.hypot(...d2); d1 = [d1[0] / l1, d1[1] / l1]; d2 = [d2[0] / l2, d2[1] / l2]; const nx = -d1[1] - d2[1], nz = d1[0] + d2[0], q = 1 + d1[0] * d2[0] + d1[1] * d2[1], s = q < .25 ? 1.2 : .22 / q; ic.push([p[0] + nx * s, p[1] + nz * s]); }
    const pr = b.renk.map((v) => v * .93), kr = [0, 1, 2, 0, 2, 3];
    for (let i = 0; i < m; i++) {
      const j = (i + 1) % m, a = [b.r[i * 2], b.r[i * 2 + 1]], c = [b.r[j * 2], b.r[j * 2 + 1]], ia = ic[i], ic2 = ic[j];
      yuzey(P, [[a[0], ust, a[1]], [c[0], ust, c[1]], [ic2[0], ust, ic2[1]], [ia[0], ust, ia[1]]], null, kr, pr, 128, [0, 1, 0]);
      const L = Math.hypot(c[0] - a[0], c[1] - a[1]) || 1; yuzey(P, [[ia[0], ust, ia[1]], [ic2[0], ust, ic2[1]], [ic2[0], yc, ic2[1]], [ia[0], yc, ia[1]]], null, kr, pr, 128, [-(c[1] - a[1]) / L, 0, (c[0] - a[0]) / L]);
    }
  }
  if (b.stil < 3 && b.S > 40 && !b.kurum && !b.bosDam) { // cati esyalari (altindan gecilen kurum kapisinda gunes isiticisi, canak olmaz)
    const kb = kutu(b.r), kon = [], dene = (pay) => { for (let q = 0; q < 14; q++) { const x = kb[0] + R() * (kb[2] - kb[0]), z = kb[1] + R() * (kb[3] - kb[1]); if (!icte(b.r, x, z) || b.d.some((h) => icte(h, x, z))) continue; let m2 = 99; for (let i = 0; i < n; i += 2) { const j = (i + 2) % n; m2 = Math.min(m2, segU(x, z, b.r[i], b.r[i + 1], b.r[j], b.r[j + 1])); } if (m2 < pay) continue; if (kon.some((v) => Math.hypot(v[0] - x, v[1] - z) < pay + v[2] - .3)) continue; kon.push([x, z, pay]); return [x, z]; } return null; };
    const kx = kenar.reduce((a, k) => k.L > a.L ? k : a), an = yonAci(kx.nx, kx.nz); let p;
    if (b.kat >= 3 && b.S > 95 && (p = dene(2.2))) koy('merdiven', p[0], yc, p[1], an, 3.0 + R(), 2.4, 3.4 + R(), b.renk[0] / 255, b.renk[1] / 255, b.renk[2] / 255, 0);
    const gs = kls(Math.round(b.S / 75 * (b.kat > 2 ? 1.25 : .7) + R() * .9), 0, 9); for (let q = 0; q < gs; q++) if ((p = dene(1.25))) koy('gunes', p[0], yc, p[1], (R() - .5) * .25, 1, 1, 1, R(), 0, 0, 0);
    const cn = Math.floor(R() * 3 * Math.min(1.6, b.S / 120)); for (let q = 0; q < cn; q++) if ((p = dene(.6))) koy('canak', p[0], yc, p[1], (R() - .5) * .7, 1, 1, 1, R(), 0, 0, 0);
  }
}

// yol cizgileri ve raylar: ust uste binen dortgenler noktalarini paylasir
let sp, suv, sc, si;
function serit(ax, az, bx, bz, g, tur, met, u0, ic, adim = 5) { // a->b boyunca g genislikte; ic(x,z): bu adim cizilsin mi. tur: 0 duz .5 kesik 1 gecit, met: 0 boya .5 balast 1 ray
  const dx = bx - ax, dz = bz - az, L = Math.hypot(dx, dz); if (L < .02) return; const n = Math.max(1, Math.ceil(L / adim)), nx = -dz / L * g / 2, nz = dx / L * g / 2; let son = -1;
  for (let q = 0; q < n; q++) {
    const a = q / n, b = (q + 1) / n; if (!ic(ax + dx * (a + b) / 2, az + dz * (a + b) / 2)) { son = -1; continue; }
    const uc = (t) => { const x = ax + dx * t, z = az + dz * t, i = sp.length / 3, h = met === 1 ? .05 : .025; for (const e of [1, -1]) { const X = x + nx * e, Z = z + nz * e; sp.push(yuv(X - ox), Math.round((yuk(X, Z) + h) * 256) / 256, yuv(Z - oz)); suv.push(e > 0 ? (tur === 1 ? g : 0) : (tur === 1 ? 0 : 1), yuv(u0 + L * t)); sc.push(tur, met, 0, 1); } return i; };
    if (son < 0) son = uc(a); const y = uc(b); si.push(son, y + 1, y, son, son + 1, y + 1); son = y;
  }
}
for (let i = cikart.length - 1; i >= 0; i--) if (tramD(cikart[i][0], cikart[i][1]) < Math.max(cikart[i][4], cikart[i][5]) * .45) cikart.splice(i, 1); // rayin ustune rogar kapagi, ok, yama gelmez
const telS = tel.son, ciP = csr(PB, cikart.length, (i, K) => { K[0] = K[2] = cikart[i][0]; K[1] = K[3] = cikart[i][1]; }), teP = csr(PB, telS.length / 7, (i, K) => { K[0] = K[2] = (telS[i * 7] + telS[i * 7 + 3]) / 2; K[1] = K[3] = (telS[i * 7 + 2] + telS[i * 7 + 5]) / 2; });
function kablo(ax, ay, az, bx, by, bz, r) { // ortasi sarkan kablo; kalinligi golgelendirici verir
  const L = Math.hypot(bx - ax, bz - az), n = Math.max(3, Math.min(10, Math.round(L / 4))), sark = L * L * .00055 + .12; let a = Math.atan2(bz - az, bx - ax) / Math.PI; a -= Math.floor(a); const i = sp.length / 3;
  for (let q = 0; q <= n; q++) { const t = q / n, x = ax + (bx - ax) * t - ox, y = ay + (by - ay) * t - sark * 4 * t * (1 - t), z = az + (bz - az) * t - oz; for (const e of [1, -1]) { sp.push(x, y, z); suv.push(e, q); sc.push(a, 0, r * 20, 0); } if (q) { const o = i + q * 2; si.push(o - 2, o + 1, o, o - 2, o - 1, o + 1); } }
}
function yerIsareti(x, z, tx, tz, en, boy, no) { // (tx,tz): yazinin yukarisi
  const n = Math.max(1, Math.ceil(boy / 1.3)), rx = -tz, rz = tx, i = sp.length / 3; for (let q = 0; q <= n; q++) { const v = (q / n - .5) * boy; for (const e of [-.5, .5]) { const X = x + tx * v + rx * e * en, Z = z + tz * v + rz * e * en; sp.push(yuv(X - ox), Math.round((yuk(X, Z) + .025) * 256) / 256, yuv(Z - oz)); suv.push(e + .5, 1 - q / n); sc.push(0, 0, no / 16, .5); } if (q) { const o = i + q * 2; si.push(o - 2, o - 1, o + 1, o - 2, o + 1, o); } }
}
function sahaYer(x, z, tx, tz, en, boy, tur) { // spor sahasi ve oyun alani zemini; UV metre, COLOR: tur / 8, yari en / 64, yari boy / 64, .35
  const nu = Math.max(1, Math.ceil(boy / 2.5)), nv = Math.max(1, Math.ceil(en / 2.5)), i = sp.length / 3, m = nv + 1; for (let a = 0; a <= nu; a++) for (let b = 0; b <= nv; b++) { const u = (a / nu - .5) * boy, v = (b / nv - .5) * en, X = x + tx * u - tz * v, Z = z + tz * u + tx * v; sp.push(yuv(X - ox), Math.round((yuk(X, Z) + .015) * 256) / 256, yuv(Z - oz)); suv.push(v, u); sc.push(tur / 16, en / 128, boy / 128, .35); if (a && b) { const o = i + a * m + b; si.push(o - m - 1, o - 1, o, o - m - 1, o, o - m); } }
}
const SERIT = PARK.serit.map(([p, en, tur]) => { // desenli park yolu: koselerde kesiksiz seritler halinde, 2,5 m'lik adimlarla
  const q = []; let s = 0; for (let i = 0; i + 3 < p.length; i += 2) { const L = Math.hypot(p[i + 2] - p[i], p[i + 3] - p[i + 1]), n = Math.max(1, Math.round(L / 2.5)), tx = (p[i + 2] - p[i]) / L, tz = (p[i + 3] - p[i + 1]) / L; for (let k = 0; k < n; k++) q.push([p[i] + tx * L * k / n, p[i + 1] + tz * L * k / n, tx, tz, s + L * k / n]); s += L; if (i + 5 >= p.length) q.push([p[i + 2], p[i + 3], tx, tz, s]); }
  return { en, tur, s, q: q.map((a, i) => { const b = q[Math.max(0, i - 1)], x = a[2] + b[2], z = a[3] + b[3], l = Math.hypot(x, z); return [a[0], a[1], x / l, z / l, a[4]]; }) }; });
function seritYer({ q, en, tur, s }, ic) { for (let i = 0; i + 1 < q.length; i++) { const A = q[i], B = q[i + 1]; if (!ic((A[0] + B[0]) / 2, (A[1] + B[1]) / 2)) continue; const n = Math.max(2, Math.ceil(en / 2.5)), o = sp.length / 3; for (const [x, z, tx, tz, u] of [A, B]) for (let k = 0; k <= n; k++) { const v = (k / n - .5) * en, X = x - tz * v, Z = z + tx * v; sp.push(yuv(X - ox), Math.round((yuk(X, Z) + .015) * 256) / 256, yuv(Z - oz)); suv.push(v, u); sc.push(tur / 16, en / 128, 0, .35); } for (let k = 0; k < n; k++) si.push(o + k, o + k + 1, o + n + 2 + k, o + k, o + n + 2 + k, o + n + 1 + k); } }
const saP = csr(PB, PARK.saha.length, (i, K) => { K[0] = K[2] = PARK.saha[i][0]; K[1] = K[3] = PARK.saha[i][1]; }), ciZ = csr(PB, PARK.cizgi.length, (i, K) => { const s = PARK.cizgi[i]; K[0] = K[2] = (s[0] + s[2]) / 2; K[1] = K[3] = (s[1] + s[3]) / 2; });
yesiller.forEach((y) => { y.k = kutu(y.r); }); const yesP = csr(PB, yesiller.length, (i, K) => { const k = yesiller[i].k; K[0] = k[0]; K[1] = k[1]; K[2] = k[2]; K[3] = k[3]; });
const icYesil = (x, z, y) => { const c = yesP.al(x, z); if (c >= 0) for (let q = yesP.b[c]; q < yesP.b[c + 1]; q++) { const o = yesiller[yesP.l[q]]; if (o !== y && (o.S < y.S || (o.S === y.S && o.k[0] < y.k[0])) && o.tur !== 'saha' && o.S >= 60 && x > o.k[0] && x < o.k[2] && z > o.k[1] && z < o.k[3] && icte(o.r, x, z)) return true; } return false; }; // ic ice yesil alanlarda agaci yalniz en kucugu diker (iki kat sik olmasin)
const suK = []; // su kiyisi: bisiklet suya giremez (kopru ve yol gecen yerler acik)
for (const [, r] of suL) for (let i = 0; i < r.length; i += 2) { const j = (i + 2) % r.length, L = Math.hypot(r[j] - r[i], r[j + 1] - r[i + 1]), n = Math.max(1, Math.round(L / 4)); for (let q = 0; q < n; q++) { const s = [0, 1].flatMap((e) => [r[i] + (r[j] - r[i]) * (q + e) / n, r[i + 1] + (r[j + 1] - r[i + 1]) * (q + e) / n]); if (yolD((s[0] + s[2]) / 2, (s[1] + s[3]) / 2) > 2.2) suK.push(...s); } }
const rayS = []; for (const r of ray) if (!r.tram || r.tur === 'depo') for (let i = 0, s = 0; i + 3 < r.p.length; i += 2) { rayS.push([r.p[i], r.p[i + 1], r.p[i + 2], r.p[i + 3], r.tram, s]); s += Math.hypot(r.p[i + 2] - r.p[i], r.p[i + 3] - r.p[i + 1]); }
{ const o = rayS.flatMap((r) => [r[0], r[1], r[2], r[3], r[4] ? 1 : 0]); for (const r of TRAM.ana) for (let i = 0; i + 3 < r.p.length; i += 2) o.push(r.p[i], r.p[i + 1], r.p[i + 2], r.p[i + 3], 1); for (const q of TRAM.PER) { const r = TRAM.ana[q.iz], m = (q.yan ? 1 : -1) * (PER_IC + q.en / 2), a = (i) => [r.p[i * 2] - r.tg[i][1] * m, r.p[i * 2 + 1] + r.tg[i][0] * m]; for (let i = q.i0; i < q.i1; i += 2) o.push(...a(i), ...a(Math.min(q.i1, i + 2)), 1); } fs.writeFileSync(path.join(V, 'c_ray.f32'), Buffer.from(Float32Array.from(o).buffer)); } // rayin ustune agac, direk, araba konmasin
const f32 = (a) => Buffer.from(Float32Array.from(a).buffer), i32 = (a) => Buffer.from(Int32Array.from(a).buffer), u8 = (a) => Buffer.from(Uint8Array.from(a, (v) => kls(Math.round(v), 0, 255)).buffer);
const tb = Array.from({ length: PN * PN }, () => []); for (const b of binalar) if (!b.atla && icinde(b.x, b.z)) tb[parcaNo(b.x, b.z)].push(b);

const ADLAR = []; ozelYap = ozelYapKur({ adlar: ADLAR, duvar, yuzey, dort, koy, kulak, doe, yuk, icte, segU, kenarlar, binada, gorunmez, kare: (x, z) => parca[kareNo(x, z)], bosKare, yonAci, kls, kutu, rng, stat, yolD });
function parcaYap(k) {
  const pi = k % PN, pj = Math.floor(k / PN), x0 = UX + pi * PB, z0 = UZ + pj * PB, x1 = x0 + PB, z1 = z0 + PB, ic = (x, z) => x >= x0 && z >= z0 && x < x1 && z < z1, R = rng(k * 7919 + 13);
  ox = x0 + PB / 2; oz = z0 + PB / 2; parca = Array.from({ length: 9 }, bosKare); hed = new Dizi(Float32Array, 17 * 4096); sp = []; suv = []; sc = []; si = []; const carp = [];
  for (let q = yeB[k]; q < yeB[k + 1]; q++) { const o = yeL[q] * 17; hed.ek(...yolE.subarray(o, o + 17)); }
  for (const b of tb[k]) { binaYap(b, carp); if (b.cami && !b.anit) camiKur(b, koy); }
  for (const a of ANIT) for (const [ax, az, bx, bz] of a.engel || []) if (Math.max(ax, bx) > x0 - 1 && Math.min(ax, bx) < x1 + 1 && Math.max(az, bz) > z0 - 1 && Math.min(az, bz) < z1 + 1) carp.push(ax, az, bx, bz); // bank, agac, sadirvan, bahce duvari
  // komsu parcadaki binalarin bu parcaya tasan duvarlari
  const gor = new Set(), n20 = bG.n; for (let j = Math.max(0, Math.floor((z0 - 1 - UZ) / 20)); j <= Math.min(n20 - 1, Math.floor((z1 + 1 - UZ) / 20)); j++) for (let i = Math.max(0, Math.floor((x0 - 1 - UX) / 20)); i <= Math.min(n20 - 1, Math.floor((x1 + 1 - UX) / 20)); i++) { if (i * 20 > x0 - UX + 20 && i * 20 < x1 - UX - 40 && j * 20 > z0 - UZ + 20 && j * 20 < z1 - UZ - 40) continue; const c = j * n20 + i; for (let q = bG.b[c]; q < bG.b[c + 1]; q++) { const b = binalar[bG.l[q]]; if (!b.atla && !ic(b.x, b.z)) gor.add(b); } }
  for (const b of gor) for (const e of carpKenar(b)) if ((b.alt || !gorunmez(b, e)) && Math.max(e.ax, e.bx) > x0 - 1 && Math.min(e.ax, e.bx) < x1 + 1 && Math.max(e.az, e.bz) > z0 - 1 && Math.min(e.az, e.bz) < z1 + 1) carp.push(e.ax, e.az, e.bx, e.bz);
  for (let i = 0; i < suK.length; i += 4) if (Math.max(suK[i], suK[i + 2]) > x0 - 1 && Math.min(suK[i], suK[i + 2]) < x1 + 1 && Math.max(suK[i + 1], suK[i + 3]) > z0 - 1 && Math.min(suK[i + 1], suK[i + 3]) < z1 + 1) carp.push(suK[i], suK[i + 1], suK[i + 2], suK[i + 3]);
  { const q = bahceD.a; for (let i = 0; i < bahceD.n; i += 4) if (Math.max(q[i], q[i + 2]) > x0 - 1 && Math.min(q[i], q[i + 2]) < x1 + 1 && Math.max(q[i + 1], q[i + 3]) > z0 - 1 && Math.min(q[i + 1], q[i + 3]) < z1 + 1) carp.push(q[i], q[i + 1], q[i + 2], q[i + 3]); }
  { const q = TRAM.carp; for (let i = 0; i < q.length; i += 4) if (Math.max(q[i], q[i + 2]) > x0 - 1 && Math.min(q[i], q[i + 2]) < x1 + 1 && Math.max(q[i + 1], q[i + 3]) > z0 - 1 && Math.min(q[i + 1], q[i + 3]) < z1 + 1) carp.push(q[i], q[i + 1], q[i + 2], q[i + 3]); } // tramvay duvari, cit, peron
  // yol cizgileri
  for (let q = segP.b[k]; q < segP.b[k + 1]; q++) {
    const s = segP.l[q], y = yollar[sY[s]], o = s * 4; if (sK[s] || !y.ana || y.h <= 2.3 || y.tas === 2) continue; const ax = sx[o], az = sx[o + 1], bx = sx[o + 2], bz = sx[o + 3], L = Math.hypot(bx - ax, bz - az); if (L < .02) continue; const nx = -(bz - az) / L, nz = (bx - ax) / L, ofs = [];
    const r = seritler(y), oy = y.c === 'motorway'; for (let f = 1; f < r.n; f++) ofs.push([r.or + (r.sag - r.or) * f / r.n, oy ? .35 : .5]); for (let f = 1; f < r.m; f++) if (!r.dar) ofs.push([r.or + (r.sol - r.or) * f / r.m, .5]);
    if (!y.tek && !r.dar) { if (r.n > 1) ofs.push([r.or - .12, 0], [r.or + .12, 0]); else ofs.push([r.or, .5]); }
    if (/^(primary|trunk|motorway|secondary)/.test(y.c) || (y.c === 'tertiary' && (r.ps || r.pg))) for (const [f, p] of [[r.sag, r.pg], [r.sol, r.ps]]) if (p || !y.c.startsWith('tertiary')) ofs.push([f, 0]);
    const yk = gecitY((ax + bx) / 2, (az + bz) / 2, L / 2 + 4), izin = (X, Z) => ic(X, Z) && kavsakD(X, Z) >= y.h + 7.5 && !(yk && gecitY(X, Z, 2.4)); for (const [f, tr] of ofs) serit(ax + nx * f, az + nz * f, bx + nx * f, bz + nz * f, oy ? (tr ? .15 : .20) : .13, tr, 0, sU[s], izin, yk ? 1.6 : 5);
  }
  for (const { b, u, s } of TRAFIK.dur) { const r = seritler(b.y), a = u ? r.or : -r.or, c = u ? r.sag : -r.sol, p = TRAFIK.yer(b, u, s, -(b.y.tek || !r.dar ? a + .12 : 0)), q = TRAFIK.yer(b, u, s, -c); if (ic(p.x, p.z)) serit(p.X, p.Z, q.X, q.Z, .42, 0, 0, 0, () => true); } // dur cizgisi
  for (const [cx, cz, tx, tz, g] of gecitler) if (ic(cx, cz)) serit(cx - tx * 1.6, cz - tz * 1.6, cx + tx * 1.6, cz + tz * 1.6, g, 1, 0, 0, () => true);
  for (let q = ciP.b[k]; q < ciP.b[k + 1]; q++) yerIsareti(...cikart[ciP.l[q]]); for (let q = teP.b[k]; q < teP.b[k + 1]; q++) { const o = teP.l[q] * 7; kablo(...telS.subarray(o, o + 7)); }
  // raylar: yol gecitlerinde asfalt acik kalir, yalniz ray gecer
  for (const [ax, az, bx, bz, tram, s] of rayS) { if (Math.max(ax, bx) < x0 || Math.min(ax, bx) > x1 || Math.max(az, bz) < z0 || Math.min(az, bz) > z1) continue; const L = Math.hypot(bx - ax, bz - az) || 1, nx = -(bz - az) / L, nz = (bx - ax) / L; serit(ax, az, bx, bz, 3.4, 0, .5, s, (X, Z) => ic(X, Z) && yolD(X, Z, -1, true) > 0, 1.25); for (const f of [-.75, .75]) serit(ax + nx * f, az + nz * f, bx + nx * f, bz + nz * f, .075, 0, 1, s, ic); }
  for (const s of SERIT) seritYer(s, ic); for (let q = saP.b[k]; q < saP.b[k + 1]; q++) sahaYer(...PARK.saha[saP.l[q]]); for (let q = ciZ.b[k]; q < ciZ.b[k + 1]; q++) { const [a, b, c, d, g] = PARK.cizgi[ciZ.l[q]]; serit(a, b, c, d, g, 0, 0, 0, () => true); } // sahalar ve cizgileri
  // yesil alanlar ve bahceler
  for (let q = yesP.b[k]; q < yesP.b[k + 1]; q++) {
    const y = yesiller[yesP.l[q]]; if (y.tur === 'saha' || y.S < 60) continue; const a = Math.max(x0, y.k[0]), b = Math.min(x1, y.k[2]), c = Math.max(z0, y.k[1]), d = Math.min(z1, y.k[3]), cam = y.tur === 'park' && camli(y.ad), sik = cam ? 40 : { park: 62, orman: 44, mezar: 40, bahce: 60, cim: 150 }[y.tur], n = (b - a) * (d - c) / sik; if (b <= a || d <= c) continue;
    for (let e = 0; e < n; e++) { const x = a + R() * (b - a), z = c + R() * (d - c); if (!icte(y.r, x, z) || icYesil(x, z, y)) continue; const tr = R(), tur = y.tur === 'mezar' ? (tr < .8 ? 2 : 0) : cam ? (tr < .93 ? 1 : 0) : y.tur === 'orman' ? (tr < .75 ? 1 : 0) : tr < .24 ? 0 : tr < .46 ? 5 : tr < .58 ? 4 : tr < .78 ? 1 : tr < .90 ? 3 : 2; if (duvarD(x, z) > 2.2 && yolD(x, z) > .9 && Math.hypot(x - 12, z - 2) > 70 && !PARK.dolu(x, z, .5)) agac(x, z, tur, .95, R); }
  }
  for (let q = 0; q < 914; q++) { const x = x0 + R() * PB, z = z0 + R() * PB, u = R(), e = R(); if (u > kent(x, z) || Math.hypot(x - 12, z - 2) < 125 || PARSEL.al(x, z)) continue; if (e < .55 && duvarD(x, z) >= 2.6 && yolD(x, z) >= 2.2 && !otoda(x, z) && !PARK.dolu(x, z, .5) && !(HAN.meydan || []).some((m) => icte(m, x, z))) agac(x, z, R() < .34 ? 0 : R() < .45 ? 4 : R() < .35 ? 5 : R() < .5 ? 3 : R() < .6 ? 1 : 2, .72, R, 4.5); }
  // duvar carpismasi: 8 m'lik karelerde hangi duvarlar var
  const M = PB / 8, hc = Array.from({ length: M * M }, () => []), nc = carp.length / 4;
  for (let i = 0; i < nc; i++) { const [a, b, c, d] = [carp[i * 4] - x0, carp[i * 4 + 1] - z0, carp[i * 4 + 2] - x0, carp[i * 4 + 3] - z0]; for (let j = Math.max(0, Math.floor((Math.min(b, d) - .6) / 8)); j <= Math.min(M - 1, Math.floor((Math.max(b, d) + .6) / 8)); j++) for (let e = Math.max(0, Math.floor((Math.min(a, c) - .6) / 8)); e <= Math.min(M - 1, Math.floor((Math.max(a, c) + .6) / 8)); e++) if (segU(e * 8 + 4, j * 8 + 4, a, b, c, d) < 6.3) hc[j * M + e].push(i); }
  const hb = new Int32Array(M * M + 1); hc.forEach((l, i) => { hb[i + 1] = hb[i] + l.length; });
  // yaz: basliktaki sayilar dizi boylarini verir
  const bs = new Int32Array(32), B = []; parca.forEach((p, i) => { bs[i * 3] = p.dp.length / 12; bs[i * 3 + 1] = p.cp.length / 3; bs[i * 3 + 2] = p.ci.length; stat.ucgen += p.dp.length / 6 + p.ci.length / 3; }); bs[27] = sp.length / 3; bs[28] = si.length; bs[29] = nc; bs[30] = hb[M * M]; const oz9 = new Int32Array(9); parca.forEach((p, i) => { if (p.oz) { oz9[i] = p.oz.dp.length / 12; stat.ucgen += p.oz.dp.length / 6; } }); bs[31] = oz9.some((v) => v) ? 1 : 0;
  B.push(Buffer.from(bs.buffer)); if (bs[31]) B.push(Buffer.from(oz9.buffer)); const dy = (p) => { if (p && p.dp.length) B.push(f32(p.dp), f32(p.dn), f32(p.du), f32(p.dv), f32(p.d0), u8(p.d1)); }; for (const p of parca) { dy(p); dy(p.oz); if (p.ci.length) B.push(f32(p.cp), f32(p.cn), f32(p.cu), u8(p.c1), i32(p.ci)); }
  if (si.length) B.push(f32(sp), f32(suv), f32(sc), i32(si)); if (nc) B.push(f32(carp.map((v, i) => yuv(v - (i & 1 ? oz : ox))))); B.push(Buffer.from(hb.buffer), i32(hc.flat()));
  const ham = Buffer.concat(B), son = zlib.zstdCompressSync(ham, { params: { [zlib.constants.ZSTD_c_compressionLevel]: 13 } }), bas4 = Buffer.alloc(4); bas4.writeInt32LE(ham.length);
  fs.writeFileSync(path.join(V, 'p', `${pi}_${pj}.geo`), Buffer.concat([bas4, son])); fs.writeFileSync(path.join(V, 'p', `${pi}_${pj}.esy`), Buffer.from(hed.a.buffer, 0, hed.n * 4));
  return [ham.length, son.length, hed.n / 17];
}

// ---------- 5_zemin.py icin cizim verisi (once yazilir, parcalarla ayni anda islenebilsin)
{ const y = (n, a, T = Float32Array) => fs.writeFileSync(path.join(V, n), Buffer.from(T.from(a).buffer)), yr = []; for (let i = 0; i < ns; i++) if (sK[i] !== 2 && sK[i] !== 4 && !yollar[sY[i]].gizli) yr.push(i); /* acik kopru ve tuneller zemine boyanmaz */ const nr = yr.length, S = new Float32Array(nr * 7); yr.forEach((i, n) => { const w = yollar[sY[i]]; S.set([sx[i * 4], sx[i * 4 + 1], sx[i * 4 + 2], sx[i * 4 + 3], sH[i], w.tas, w.arac ? 1 : 0], n * 7); }); y('c_yol.f32', S);
  const Y2 = new Float32Array(nr * 3); yr.forEach((i, n) => { const w = yollar[sY[i]], kn = kent((sx[i * 4] + sx[i * 4 + 2]) / 2, (sx[i * 4 + 1] + sx[i * 4 + 3]) / 2); // asfaltin yasi, kenar tasi
    Y2[n * 3] = w.yas; Y2[n * 3 + 2] = w.han ? 1 : 0; Y2[n * 3 + 1] = w.tas === 2 || w.c === 'motorway' || w.c === 'motorway_link' ? 0 : /^trunk/.test(w.c) ? (kn > .2 ? 1 : 0) : kn < .03 ? 0 : kn < .08 ? .5 : 1; }); y('c_yol2.f32', Y2); y('c_gecitler.f32', gecitler.flat());
  const n = [], h = [], c = new Dizi(Float32Array); for (const b of binalar) if (!b.atla) for (const s of b.alt || [b]) for (const [q, r] of [s.r, ...s.d].entries()) { n.push(c.n / 2, r.length / 2, q ? 1 : 0); h.push(q ? 0 : b.y0 + b.H - b.mn + 1); for (const v of r) c.ek(v); } y('c_bina.f32', c.son); y('c_bina.i32', n, Int32Array); y('c_bina_y.f32', h);
  const T = { park: 0, cim: 0, saha: 0, bahce: 1, orman: 2, mezar: 0 }, g = [], gc = []; for (const s of yesiller) { g.push(gc.length / 2, s.r.length / 2, T[s.tur]); for (const v of s.r) gc.push(v); } y('c_yesil.i32', g, Int32Array); y('c_yesil.f32', gc);
  y('c_saha.f32', PARK.saha.flat()); y('c_kavsak.f32', kvL); y('c_vitrin.f32', vitrin.son); y('c_kent.f32', kentG); const L = []; for (let i = 0; i < yeN; i++) if (yolE[i * 17] === TNO.lamba || yolE[i * 17] === TNO.direk) L.push(yolE[i * 17 + 4], yolE[i * 17 + 12], yolE[i * 17 + 3], yolE[i * 17 + 11]); y('c_lamba.f32', L); y('c_lamba2.f32', TRAM.direk.flatMap((d) => { const nx = -d.tz, nz = d.tx; return d.tur ? [d.x, d.z, nx, nz] : [d.x, d.z, nx, nz, d.x, d.z, -nx, -nz]; }).concat(PARK.isik.map((v, i) => i & 2 ? v * .3 : v)).concat((KENT.isik || []).flatMap(([x, z]) => [x, z, 0, 0]))); fs.writeFileSync(path.join(V, 'c_tur.json'), JSON.stringify(TUR)); }

// ---------- uzaktan gorunen butun sehir (ANIT yapilari haric; onlarin kendi modeli uzaktan da gorunur): her bina bir kutu, camiler, agac kumeleri, su
{ const G = {}, L = [], B = []; let o = 0; const ek = (t, k, ...v) => { ((G[t] ??= {})[k] ??= new Dizi(Float32Array, 1024)).ek(...v); }, UBN = UB / 1000, k1 = (x, z) => Math.floor((z - UZ) / 1000) * UBN + Math.floor((x - UX) / 1000); let nk = 0, ncami = 0, na = 0;
  for (const b of binalar) {
    if (b.atla || b.anit || !icinde(b.x, b.z, 5)) continue; const d = doe(b.r); if (!d) continue; const h = b.ust - b.y0 + (b.kirma ? Math.min(d.a, d.b) * .12 : 0), sk = Math.sqrt(kls(b.S / (d.a * d.b), .45, 1)), a = -Math.atan2(d.dz, d.dx), c = Math.cos(a), s = Math.sin(a), sX = d.a * sk, sZ = d.b * sk;
    ek('kutu', k1(b.x, b.z), c * sX, 0, s * sZ, b.x, 0, h + 3, 0, b.y0 - 3, -s * sX, 0, c * sZ, b.z, b.renk[0] / 255, b.renk[1] / 255, b.renk[2] / 255, b.stil === 3 || (b.oz && /^(fab|depo|atl|spor)/.test(b.oz.t)) ? .3 : b.kirma ? .67 + b.th * .3 : b.th * .6 + .02); nk++;
    if (b.cami) { ncami++; camiKur(b, (t, x, y, z, a2, X, Y, Z) => { const c2 = Math.cos(a2), s2 = Math.sin(a2); ek('uzak_' + t, 0, c2 * X, 0, s2 * Z, x, 0, Y, 0, y, -s2 * X, 0, c2 * Z, z, 1, 1, 1, 0); }); }
  }
  for (const y of yesiller) { if (y.tur === 'saha' || y.S < 60) continue; const R = rng(Math.floor(y.k[0] * 3 + y.k[1])), sik = { park: 62, orman: 44, mezar: 40, bahce: 60, cim: 150 }[y.tur], n = Math.min((y.k[2] - y.k[0]) * (y.k[3] - y.k[1]) / sik / 4, 6000);
    for (let q = 0; q < n; q++) { const x = y.k[0] + R() * (y.k[2] - y.k[0]), z = y.k[1] + R() * (y.k[3] - y.k[1]); if (!icte(y.r, x, z) || icYesil(x, z, y) || otoda(x, z) || !icinde(x, z, 30) || (y.S < 4000 && yolD(x, z) < 1) || suda(x, z)) continue; const s = 3 + R() * 2.4, v = R(), ince = (y.tur === 'mezar' ? R() < .8 : R() < .1) ? .45 : 1; ek('uzak_agac', Math.floor((z - UZ) / 2000) * 12 + Math.floor((x - UX) / 2000), s * ince, 0, 0, x, 0, s * (ince < 1 ? 1.9 : 1.15), 0, yuk(x, z), 0, 0, s * ince, z, .8 + v * .4, .85 + v * .3, .8, v); na++; } }
  let nya = 0; for (let q = 0; q < yeN; q++) { const e = yolE.subarray(q * 17, q * 17 + 17); if (!anaAgac.has(q) || suda(e[4], e[12])) continue; const ince = e[0] === TNO.agac2 ? .4 : 1, s = Math.hypot(e[1], e[3]) * (e[0] === TNO.agac4 ? 3.4 : 4.9); // bulvar agaclari
    ek('uzak_agac', Math.floor((e[12] - UZ) / 2000) * 12 + Math.floor((e[4] - UX) / 2000), s * ince, 0, 0, e[4], 0, s * (ince < 1 ? 1.9 : 1.15), 0, e[8], 0, 0, s * ince, e[12], .8 + e[16] * .4, .85 + e[16] * .3, .8, e[16]); nya++; }
  for (const [t, e] of Object.entries(G)) for (const [k, a] of Object.entries(e)) { L.push([t, +k, a.n / 16, o]); if (t === 'uzak_agac') { const R = rng(+k + 7), w = new Float32Array(16); for (let i = a.n / 16 - 1; i > 0; i--) { const j = Math.floor(R() * (i + 1)) * 16; w.set(a.a.subarray(i * 16, i * 16 + 16)); a.a.copyWithin(i * 16, j, j + 16); a.a.set(w, j); } } /* karisik sira: oyun uzak kumelerin yalniz basini cizer */ const b = Buffer.from(a.a.buffer, 0, a.n * 4); B.push(b); o += b.length; }
  fs.writeFileSync(path.join(OUT, 'uzak.bin'), Buffer.concat(B)); fs.writeFileSync(path.join(OUT, 'uzak.json'), JSON.stringify(L));
  const sv = [], st = []; for (const [, r, y] of suL) { const u = kulak(alan(r) > 0 ? r : Array.from({ length: r.length / 2 }, (_, i) => [r[r.length - 2 - i * 2], r[r.length - 1 - i * 2]]).flat()), i = sv.length / 3; for (const p of u.p) { let en = 0, m = 1e9; for (let q = 0; q < y.length; q++) { const e = (r[q * 2] - p[0]) ** 2 + (r[q * 2 + 1] - p[1]) ** 2; if (e < m) { m = e; en = q; } } sv.push(p[0], y[en], p[1]); } for (const t of u.t) st.push(i + t); }
  fs.writeFileSync(path.join(OUT, 'su.bin'), Buffer.concat([i32([sv.length / 3, st.length]), f32(sv), i32(st)]));
  log(`uzak gorunum: kutu ${nk}, cami ${ncami}, agac ${na} + yol boyu ${nya}, su ucgeni ${st.length / 3}, ${(o / 1e6).toFixed(0)} MB`); }

// ---------- butun sokaklar: en yakin sokak, sokak adi, kus bakisindan inis
{ const Y = yollar.map((y, i) => [y, i]).filter(([y]) => y.arac || y.c === 'pedestrian' || y.c === 'track'), ad = [''], adN = new Map([['', 0]]), bl = [], S = [], sy = []; let nY = 0;
  Y.forEach(([y]) => { const n = nY++; let n4 = -1; if (!adN.has(y.ad)) { adN.set(y.ad, ad.length); ad.push(y.ad); } bl.push(adN.get(y.ad), y.h, y.tas); for (let q = 0; q + 3 < y.p.length; q += 2) { const s = y.p.slice(q, q + 4); if (!icinde(s[0], s[1], 30) || !icinde(s[2], s[3], 30) || Math.hypot(s[2] - s[0], s[3] - s[1]) < .05) continue; const alt = y.yz && y.yz[q / 2] === 4; if (alt && n4 < 0) { n4 = nY++; bl.push(adN.get(y.ad), -y.h, y.tas); } S.push(...s); sy.push(alt ? n4 : n); } }); // tunel: yari genislik eksi
  const c = csr(40, sy.length, (i, K) => { const q = i * 4; K[0] = Math.min(S[q], S[q + 2]); K[1] = Math.min(S[q + 1], S[q + 3]); K[2] = Math.max(S[q], S[q + 2]); K[3] = Math.max(S[q + 1], S[q + 3]); });
  const ys = [], yb = new Int32Array(c.n * c.n + 1); for (let q = 0; q < c.n * c.n; q++) { const X = UX + (q % c.n) * 40 + 20, Z = UZ + Math.floor(q / c.n) * 40 + 20; for (let e = c.b[q]; e < c.b[q + 1]; e++) { const o = c.l[e] * 4; if (segU(X, Z, S[o], S[o + 1], S[o + 2], S[o + 3]) < 28.5) ys.push(c.l[e]); } yb[q + 1] = ys.length; }
  fs.writeFileSync(path.join(OUT, 'yollar.bin'), Buffer.concat([i32([sy.length, nY, ys.length, c.n]), f32(S), i32(sy), f32(bl), Buffer.from(yb.buffer), i32(ys)])); fs.writeFileSync(path.join(OUT, 'adlar.json'), JSON.stringify(ad)); log(`sokak bilgisi: ${sy.length} parca, ${nY} yol, ${ad.length} ayri ad`); }

const mah = nokta.filter((n) => /^(neighbourhood|quarter|suburb|village|hamlet|town)$/.test(n.t.place || '') && n.t.name && icinde(n.x, n.z)).map((n) => [n.t.name, Math.round(n.x), Math.round(n.z), /^(village|hamlet)$/.test(n.t.place) ? 1 : 0]);
const YER = /^(museum|attraction|castle|monument|archaeological_site|hospital|university|stadium|marketplace|bus_station|townhall|theatre|library|station|zoo|mosque)$/;
const yerOrta = (r) => { const k = kutu(r), x = (k[0] + k[2]) / 2, z = (k[1] + k[3]) / 2; return icte(r, x, z) ? [x, z] : [r[0], r[1]]; }, YER2 = (t, S) => t.shop === 'mall' && S > 1000 ? 'mall' : t.leisure === 'park' && S > 9000 && !/^(park|yeşil alan|çocuk parkı|park alanı|mesire alanı)$/i.test((t.name || '').trim()) ? 'park' : t.landuse === 'industrial' && S > 20000 ? 'industrial' : (t.office === 'government' || t.amenity === 'police' || t.amenity === 'courthouse') && S > 600 && /valili|emniyet m|adliye/i.test(t.name || '') ? 'townhall' : null;
const yer = [['KÜSGET Sanayi Sitesi', 'industrial', 4330, -1330, 1.2e6], ['İkonova Kuleleri', 'tower', -5838, 1560, 9000]]; for (const s of [...sekil.map((s) => { const [x, z] = yerOrta(s.r); return { t: s.t, x, z, S: Math.abs(alan(s.r)) }; }), ...nokta.map((n) => ({ t: n.t, x: n.x, z: n.z, S: 0 }))]) { const t = s.t, k = [t.tourism, t.historic, t.amenity, t.leisure, t.railway, t.building].find((v) => YER.test(v || '')) || YER2(t, s.S); if (t.name && k && icinde(s.x, s.z)) yer.push([t.name, k, Math.round(s.x), Math.round(s.z), Math.round(s.S)]); }
fs.writeFileSync(path.join(OUT, 'yerler.json'), JSON.stringify({ mahalle: mah, yer }));

// ---------- parcalari yaz
const sec = process.env.PARCA ? process.env.PARCA.split(',').map((s) => { const [i, j] = s.split('_').map(Number); return j * PN + i; }) : Array.from({ length: PN * PN }, (_, i) => i);
let hm = 0, sk = 0, es = 0, eb = [0, 0]; const t1 = Date.now(); sec.forEach((k, n) => { const [a, b, c] = parcaYap(k); hm += a; sk += b; es += c; if (a > eb[0]) eb = [a, k]; tb[k] = null; if (n % 500 === 499) log(`  ${n + 1}/${sec.length} parca, ham ${(hm / 1e6).toFixed(0)} MB, sikisik ${(sk / 1e6).toFixed(0)} MB, esya ${es}`); });
log(`parca ${sec.length}, ${((Date.now() - t1) / 1000).toFixed(0)} sn: duvar ${stat.duvar}, ortak duvar ${stat.ortak}, balkon ${stat.balkon}, ucgen ${(stat.ucgen / 1e6).toFixed(1)} M, ham ${(hm / 1e6).toFixed(0)} MB -> ${(sk / 1e6).toFixed(0)} MB, esya ${es}, agac ${agT}; en buyuk ${eb[1] % PN}_${Math.floor(eb[1] / PN)} ${(eb[0] / 1e6).toFixed(1)} MB; azami bellek ${(process.resourceUsage().maxRSS / 1024).toFixed(0)} MB`);
{ const F = path.join(OUT, 'kurum.json'), kn = (q) => Math.floor((q[3] - UZ) / PB) * PN + Math.floor((q[1] - UX) / PB), S = new Set(sec), es = process.env.PARCA && fs.existsSync(F) ? JSON.parse(fs.readFileSync(F)).filter((q) => !S.has(kn(q))) : []; fs.writeFileSync(F, JSON.stringify([...es, ...ADLAR])); log(`kurum adi: ${ADLAR.length} yeni, ${es.length} eski`); } // binalarin uzerindeki kurum adlari (oyun/kurum.gd)
