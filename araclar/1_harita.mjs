// Turkiye OpenStreetMap dosyasindan (.osm.pbf) Gaziantep cevresini ayiklar.
// Dosya blok blok okunur, bellege tamami alinmaz.
//   node 1_harita.mjs <turkey-latest.osm.pbf> <cikis klasoru>
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';

const [pbf, out] = process.argv.slice(2);
const SOUTH = 36.96, NORTH = 37.18, WEST = 37.23, EAST = 37.52;
export const LAT0 = 37.0664, LON0 = 37.3833; // oyun dunyasinin merkezi: Gaziantep Kalesi
const phi = LAT0 * Math.PI / 180;
const M_LAT = 111132.92 - 559.82 * Math.cos(2 * phi) + 1.175 * Math.cos(4 * phi);
const M_LON = 111412.84 * Math.cos(phi) - 93.5 * Math.cos(3 * phi) + 0.118 * Math.cos(5 * phi);

let B, P; // okunan tampon ve konum
function uv() {
  let c = B[P++]; if (c < 128) return c;
  let r = c & 127;
  c = B[P++]; r |= (c & 127) << 7; if (c < 128) return r;
  c = B[P++]; r |= (c & 127) << 14; if (c < 128) return r;
  c = B[P++]; r |= (c & 127) << 21; if (c < 128) return r;
  let m = 268435456, x = r;
  do { c = B[P++]; x += (c & 127) * m; m *= 128; } while (c >= 128);
  return x;
}
function sv() {
  const n = uv();
  if (n < 2147483648) return (n & 1) ? -((n + 1) / 2) : n / 2;
  return (n % 2) ? -((n + 1) / 2) : n / 2;
}
function skip(w) { if (w === 0) uv(); else if (w === 2) { const l = uv(); P += l; } else if (w === 5) P += 4; else if (w === 1) P += 8; else throw new Error('wire ' + w); }

class Grow {
  constructor(T, n) { this.a = new T(n); this.n = 0; }
  push(v) { if (this.n === this.a.length) { const b = new this.a.constructor(this.a.length * 2); b.set(this.a); this.a = b; } this.a[this.n++] = v; }
  view() { return this.a.subarray(0, this.n); }
}

const nid = new Grow(Float64Array, 1 << 20), nx = new Grow(Float32Array, 1 << 20), nz = new Grow(Float32Array, 1 << 20);
const BM = new Uint8Array(1 << 24), BMN = 134217728;
const wid = new Grow(Float64Array, 1 << 18), woff = new Grow(Int32Array, 1 << 18), wtag = new Grow(Int32Array, 1 << 18), wref = new Grow(Int32Array, 1 << 21);
const tagList = [{}], tagIdx = new Map([['{}', 0]]);
const points = [], rels = [], wayIndex = new Map();
let ID = new Float64Array(65536), LA = new Float64Array(65536), LO = new Float64Array(65536), FL = new Uint8Array(65536), REF = new Float64Array(65536);
let totalNodes = 0, totalWays = 0, totalRels = 0, sorted = true, last = -1;

const find = (id) => { // sirali dugum listesinde ikili arama
  const k = id % BMN; if (!(BM[k >>> 3] & (1 << (k & 7)))) return -1;
  let lo = 0, hi = nid.n - 1; const a = nid.a;
  while (lo <= hi) { const m = (lo + hi) >> 1, v = a[m]; if (v < id) lo = m + 1; else if (v > id) hi = m - 1; else return m; }
  return -1;
};

function block(buf) {
  B = buf; P = 0; const end = buf.length;
  let ss = -1, se = 0, gran = 100; const groups = [];
  while (P < end) {
    const t = uv(), f = t >>> 3, w = t & 7;
    if (w === 2) { const l = uv(); if (f === 1) { ss = P; se = P + l; } else if (f === 2) groups.push(P, P + l); P += l; }
    else if (w === 0) { const v = uv(); if (f === 17) gran = v; } else skip(w);
  }
  let strs = null;
  const S = (i) => {
    if (!strs) { strs = []; const keep = P; P = ss; while (P < se) { const t = uv(); const l = uv(); if ((t >>> 3) === 1) strs.push([P, P + l]); P += l; } P = keep; }
    const s = strs[i]; if (typeof s === 'string') return s;
    return strs[i] = buf.toString('utf8', s[0], s[1]);
  };
  const k = gran * 1e-9;
  const la1 = SOUTH / k, la2 = NORTH / k, lo1 = WEST / k, lo2 = EAST / k;
  for (let g = 0; g < groups.length; g += 2) {
    P = groups[g]; const ge = groups[g + 1];
    while (P < ge) {
      const t = uv(), f = t >>> 3, w = t & 7;
      if (w !== 2) { skip(w); continue; }
      const l = uv(), s = P, e = P + l;
      if (f === 2) dense(s, e); else if (f === 3) way(s, e); else if (f === 4) relation(s, e);
      P = e;
    }
  }
  function tagsFrom(ks, ke, vs, ve) {
    const keys = []; P = ks; while (P < ke) keys.push(uv());
    const o = {}; P = vs; for (const q of keys) o[S(q)] = S(uv());
    return o;
  }
  function dense(s, e) {
    let is = 0, ie = 0, as = 0, os = 0, vs = -1;
    P = s;
    while (P < e) { const t = uv(), f = t >>> 3, w = t & 7; if (w === 2) { const l = uv(); if (f === 1) { is = P; ie = P + l; } else if (f === 8) as = P; else if (f === 9) os = P; else if (f === 10 && l > 0) vs = P; P += l; } else skip(w); }
    let n = 0, v = 0; P = is;
    while (P < ie) { v += sv(); if (n === ID.length) { const g2 = (a) => { const b = new a.constructor(a.length * 2); b.set(a); return b; }; ID = g2(ID); LA = g2(LA); LO = g2(LO); FL = g2(FL); } ID[n++] = v; }
    P = as; v = 0; for (let i = 0; i < n; i++) { v += sv(); LA[i] = v; }
    P = os; v = 0; for (let i = 0; i < n; i++) { v += sv(); LO[i] = v; }
    totalNodes += n; let any = false;
    for (let i = 0; i < n; i++) {
      const a = LA[i], o = LO[i];
      if (a > la1 && a < la2 && o > lo1 && o < lo2) {
        any = true; FL[i] = 1; const id = ID[i]; if (id < last) sorted = false; last = id;
        nid.push(id); nx.push((o * k - LON0) * M_LON); nz.push(-(a * k - LAT0) * M_LAT);
        const q = id % BMN; BM[q >>> 3] |= 1 << (q & 7);
      } else FL[i] = 0;
    }
    if (any && vs >= 0) {
      P = vs;
      for (let i = 0; i < n; i++) {
        let o = null;
        for (;;) { const a = uv(); if (a === 0) break; const b = uv(); if (FL[i]) { o ??= {}; const keep = P; o[S(a)] = S(b); P = keep; } }
        if (o) points.push({ x: +((LO[i] * k - LON0) * M_LON).toFixed(2), z: +(-(LA[i] * k - LAT0) * M_LAT).toFixed(2), t: o });
      }
    }
  }
  function way(s, e) {
    totalWays++;
    let id = 0, ks = 0, ke = 0, vs = 0, ve = 0, rs = -1, re = 0; P = s;
    while (P < e) { const t = uv(), f = t >>> 3, w = t & 7; if (w === 0) { const v = uv(); if (f === 1) id = v; } else if (w === 2) { const l = uv(); if (f === 2) { ks = P; ke = P + l; } else if (f === 3) { vs = P; ve = P + l; } else if (f === 8) { rs = P; re = P + l; } P += l; } else skip(w); }
    if (rs < 0) return;
    let n = 0, r = 0, hit = 0; P = rs;
    while (P < re) { r += sv(); const i = find(r); if (i >= 0) { if (n === REF.length) { const b = new Float64Array(n * 2); b.set(REF); REF = b; } REF[n++] = i; hit = 1; } }
    if (!hit) return;
    const tg = tagsFrom(ks, ke, vs, ve), key = JSON.stringify(tg);
    let ti = tagIdx.get(key); if (ti === undefined) { ti = tagList.length; tagList.push(tg); tagIdx.set(key, ti); }
    wayIndex.set(id, wid.n); wid.push(id); woff.push(wref.n); wtag.push(ti);
    for (let i = 0; i < n; i++) wref.push(REF[i]);
  }
  function relation(s, e) {
    totalRels++;
    let id = 0, ks = 0, ke = 0, vs = 0, ve = 0, os = 0, ms = 0, me = 0, ts = 0; P = s;
    while (P < e) { const t = uv(), f = t >>> 3, w = t & 7; if (w === 0) { const v = uv(); if (f === 1) id = v; } else if (w === 2) { const l = uv(); if (f === 2) { ks = P; ke = P + l; } else if (f === 3) { vs = P; ve = P + l; } else if (f === 8) os = P; else if (f === 9) { ms = P; me = P + l; } else if (f === 10) ts = P; P += l; } else skip(w); }
    const ids = []; let r = 0; P = ms; while (P < me) { r += sv(); ids.push(r); }
    const roles = []; P = os; for (let i = 0; i < ids.length; i++) roles.push(uv());
    const types = []; P = ts; for (let i = 0; i < ids.length; i++) types.push(uv());
    const m = []; for (let i = 0; i < ids.length; i++) if (types[i] === 1) { const j = wayIndex.get(ids[i]); if (j !== undefined) m.push([j, roles[i]]); }
    if (!m.length) return;
    const tg = tagsFrom(ks, ke, vs, ve); if (tg.type !== 'multipolygon' && tg.type !== 'boundary') return;
    rels.push({ id, t: tg, eksik: ids.length - m.length, m: m.map(([j, q]) => [j, S(q)]) });
  }
}

const t0 = Date.now(), fd = fs.openSync(pbf, 'r'), size = fs.fstatSync(fd).size, h4 = Buffer.alloc(4);
let off = 0, blobs = 0;
while (off < size) {
  fs.readSync(fd, h4, 0, 4, off); const hl = h4.readUInt32BE(0); off += 4;
  const h = Buffer.allocUnsafe(hl); fs.readSync(fd, h, 0, hl, off); off += hl;
  B = h; P = 0; let type = '', ds = 0;
  while (P < hl) { const t = uv(), f = t >>> 3, w = t & 7; if (w === 2) { const l = uv(); if (f === 1) type = h.toString('utf8', P, P + l); P += l; } else { const v = uv(); if (f === 3) ds = v; } }
  const d = Buffer.allocUnsafe(ds); fs.readSync(fd, d, 0, ds, off); off += ds; blobs++;
  if (type !== 'OSMData') continue;
  B = d; P = 0; let raw = null;
  while (P < ds) { const t = uv(), f = t >>> 3, w = t & 7; if (w === 2) { const l = uv(); if (f === 1) raw = d.subarray(P, P + l); else if (f === 3) raw = zlib.inflateSync(d.subarray(P, P + l)); else throw new Error('sikistirma turu ' + f); P += l; } else skip(w); }
  block(raw);
}
woff.push(wref.n);
if (!sorted) throw new Error('dugumler sirali degil');

fs.mkdirSync(out, { recursive: true });
const W8 = (n, a) => fs.writeFileSync(path.join(out, n), Buffer.from(a.buffer, a.byteOffset, a.byteLength));
const xy = new Float32Array(nid.n * 2); for (let i = 0; i < nid.n; i++) { xy[i * 2] = nx.a[i]; xy[i * 2 + 1] = nz.a[i]; }
W8('dugum.f32', xy); W8('yol_ref.i32', wref.view()); W8('yol_bas.i32', woff.view()); W8('yol_etiket.i32', wtag.view());
fs.writeFileSync(path.join(out, 'etiket.json'), JSON.stringify(tagList));
fs.writeFileSync(path.join(out, 'nokta.json'), JSON.stringify(points));
fs.writeFileSync(path.join(out, 'iliski.json'), JSON.stringify(rels));
fs.writeFileSync(path.join(out, 'merkez.json'), JSON.stringify({ LAT0, LON0, M_LAT, M_LON, SOUTH, NORTH, WEST, EAST }));

// ozet
let bld = 0; const km = {};
for (let i = 0; i < wid.n; i++) {
  const t = tagList[wtag.a[i]]; if (t.building) bld++;
  if (t.highway) { let L = 0; for (let j = woff.a[i] + 1; j < woff.a[i + 1]; j++) { const a = wref.a[j - 1], b = wref.a[j]; L += Math.hypot(nx.a[a] - nx.a[b], nz.a[a] - nz.a[b]); } km[t.highway] = (km[t.highway] || 0) + L / 1000; }
}
console.log(`sure ${((Date.now() - t0) / 1000).toFixed(1)} sn | blok ${blobs} | Turkiye: ${totalNodes} dugum, ${totalWays} yol, ${totalRels} iliski`);
console.log(`Gaziantep: ${nid.n} dugum, ${wid.n} yol/sekil, ${bld} bina, ${points.length} etiketli nokta, ${rels.length} iliski, ${tagList.length} farkli etiket`);
console.log('km:', Object.entries(km).sort((a, b) => b[1] - a[1]).map(([a, b]) => `${a} ${b.toFixed(0)}`).join(', '));
console.log('toplam km', Object.values(km).reduce((a, b) => a + b, 0).toFixed(0), '| azami bellek', (process.resourceUsage().maxRSS / 1024).toFixed(0), 'MB');
