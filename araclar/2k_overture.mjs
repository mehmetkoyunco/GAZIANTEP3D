// Overture Maps "Places" kaydindan Gaziantep: node araclar/2k_overture.mjs indirilen/overture veri
// Butun dunyayi tasiyan 810 MB'lik parquet dosyasindan yalniz sehri kapsayan satir gruplarinin gereken sutunlari iner (yaklasik 2 MB): ad, tur, adres, konum, guven, kaynak, lisans.
// Telefon, e-posta, sosyal medya sutunlari indirilmez. Ikinci calistirmada ag kullanilmaz: indirilen/overture icindeki ham sutunlar yeniden acilir.
import fs from 'node:fs'; import path from 'node:path'; import zlib from 'node:zlib';
const [, , D, V] = process.argv, SURUM = '2026-12-16.0', KOK = 'https://overturemaps-us-west-2.s3.amazonaws.com/', KUTU = [37.234, 36.960, 37.506, 37.178], AJ = { 'User-Agent': 'city-game-research/1.0' };
const SUTUN = ['names.primary', 'basic_category', 'taxonomy.primary', 'confidence', 'operating_status', 'brand.names.primary', 'bbox.xmin', 'bbox.ymin', 'addresses.list.element.freeform', 'addresses.list.element.locality', 'sources.list.element.dataset', 'sources.list.element.license', 'sources.list.element.update_time'];
const ham = path.join(D, `yer_${SURUM}.bin`), diz = path.join(D, `yer_${SURUM}.json`);
const al = async (u, a, b) => { for (let k = 0; ; k++) try { const r = await fetch(u, { headers: { ...AJ, Range: `bytes=${a}-${b - 1}` } }); if (r.status !== 206) throw Error('http ' + r.status); return Buffer.from(await r.arrayBuffer()); } catch (e) { if (k > 3) throw e; await new Promise((q) => setTimeout(q, 800 * (k + 1))); } };
function thrift(b, o = 0) { // Thrift compact
  let p = o; const vi = () => { let r = 0n, s = 0n; for (;;) { const c = b[p++]; r |= BigInt(c & 127) << s; if (!(c & 128)) return r; s += 7n; } }, zz = () => { const v = vi(); return Number((v >> 1n) ^ -(v & 1n)); };
  const val = (t) => { switch (t) { case 1: return true; case 2: return false; case 3: return b.readInt8(p++); case 4: case 5: case 6: return zz(); case 7: { const v = b.readDoubleLE(p); p += 8; return v; } case 8: { const n = Number(vi()), v = b.subarray(p, p + n); p += n; return v; }
    case 9: case 10: { const h = b[p++]; let n = h >> 4; const e = h & 15; if (n === 15) n = Number(vi()); const L = []; for (let i = 0; i < n; i++) L.push(e === 1 || e === 2 ? b[p++] === 1 : val(e)); return L; } case 11: { const n = Number(vi()); if (!n) return []; const kv = b[p++], M = []; for (let i = 0; i < n; i++) M.push([val(kv >> 4), val(kv & 15)]); return M; } case 12: return st(); default: throw Error('tur ' + t); } };
  const st = () => { const S = {}; let id = 0; for (;;) { const h = b[p++]; if (!h) return S; const d = h >> 4; id = d ? id + d : zz(); S[id] = val(h & 15); } }; const v = st(); return [v, p];
}
if (!fs.existsSync(ham)) {
  fs.mkdirSync(D, { recursive: true }); const x = await (await fetch(KOK + `?list-type=2&prefix=release/${SURUM}/theme=places/`, { headers: AJ })).text(), F = [...x.matchAll(/<Key>([^<]+)<\/Key>[\s\S]*?<Size>(\d+)<\/Size>/g)].map((m) => [m[1], +m[2]]);
  const [k, boy] = F.find(([q]) => /part-00014-/.test(q)), s = await al(KOK + k, boy - 65536, boy), n = s.readUInt32LE(s.length - 8), ust = thrift(n + 8 <= 65536 ? s.subarray(s.length - 8 - n, s.length - 8) : await al(KOK + k, boy - 8 - n, boy - 8))[0];
  const f = (q) => q && q.length === 4 ? q.readFloatLE(0) : q && q.length === 8 ? q.readDoubleLE(0) : NaN, yol = [], S = [], yuru = (i, d, r, ad) => { const e = ust[2][i], d2 = d + (e[3] === 1 || e[3] === 2 ? 1 : 0), r2 = r + (e[3] === 2 ? 1 : 0), a = i ? [...ad, e[4].toString()] : []; let j = i + 1; if (!e[5]) yol.push([a.join('.'), e[1], d2, r2]); else for (let c = 0; c < e[5]; c++) j = yuru(j, d2, r2, a); return j; }; yuru(0, 0, 0, []);
  const P = []; let ofs = 0; const L = [];
  for (const [gi, g] of ust[4].entries()) { const C = {}; for (const c of g[1]) C[c[3][3].map(String).join('.')] = c[3]; const st = (q, e) => f(C[q][12]?.[e] ?? C[q][12]?.[e - 4]); if (!(st('bbox.xmin', 6) < KUTU[2] && st('bbox.xmax', 5) > KUTU[0] && st('bbox.ymin', 6) < KUTU[3] && st('bbox.ymax', 5) > KUTU[1])) continue;
    for (const q of SUTUN) { const c = C[q], t = yol.find((y) => y[0] === q); if (!c || !t) throw Error('sutun yok: ' + q); const bas = Math.min(c[11] ?? Infinity, c[9]); L.push([bas, c[7]]); P.push({ g: gi, satir: g[3], q, tur: t[1], D: t[2], R: t[3], kod: c[4], n: c[5], ofs, boy: c[7] }); ofs += c[7]; } }
  const B = new Array(L.length); let sira = 0; await Promise.all(Array.from({ length: 6 }, async () => { while (sira < L.length) { const i = sira++; B[i] = await al(KOK + k, L[i][0], L[i][0] + L[i][1]); } }));
  fs.writeFileSync(ham, Buffer.concat(B)); fs.writeFileSync(diz, JSON.stringify({ surum: SURUM, dosya: k, P })); console.log(`indi: ${(ofs / 1e6).toFixed(2)} MB, ${L.length} sutun parcasi`);
}
const H = fs.readFileSync(ham), { P } = JSON.parse(fs.readFileSync(diz, 'utf8'));
const ac = (kod, b, n) => kod === 6 ? zlib.zstdDecompressSync(b) : kod === 2 ? zlib.gunzipSync(b) : kod === 0 ? b : (() => { throw Error('sikistirma ' + kod); })();
function rle(b, p, son, w, n) { // uzunluk ve bit paketli karisik dizi
  const O = new Int32Array(n); let i = 0; const by = (w + 7) >> 3; while (i < n && p < son) { let h = 0, s = 0; for (;;) { const c = b[p++]; h |= (c & 127) << s; if (!(c & 128)) break; s += 7; }
    if (h & 1) { const g = (h >> 1) * 8; let bit = 0; for (let q = 0; q < g; q++, bit += w) { if (i >= n) continue; let v = 0; for (let e = 0; e < w; e++) if (b[p + ((bit + e) >> 3)] >> ((bit + e) & 7) & 1) v |= 1 << e; O[i++] = v; } p += (h >> 1) * w; } else { let v = 0; for (let e = 0; e < by; e++) v |= b[p + e] << (8 * e); p += by; for (let q = h >> 1; q > 0 && i < n; q--) O[i++] = v; } }
  return O;
}
const genis = (m) => 32 - Math.clz32(m), duz = (b, p, tur, n) => { const O = new Array(n); for (let i = 0; i < n; i++) if (tur === 6) { const L = b.readUInt32LE(p); O[i] = b.toString('utf8', p + 4, p + 4 + L); p += 4 + L; } else if (tur === 4) { O[i] = b.readFloatLE(p); p += 4; } else if (tur === 5) { O[i] = b.readDoubleLE(p); p += 8; } else throw Error('tur ' + tur); return O; };
function sutun(c) { // -> satir basina deger (tekrarlanan sutunda dizi)
  const b = H.subarray(c.ofs, c.ofs + c.boy), S = []; let p = 0, dict = null, gelen = 0;
  while (gelen < c.n) {
    const [h, q] = thrift(b, p), ic = b.subarray(q, q + h[3]); p = q + h[3];
    if (h[1] === 2) { dict = duz(ac(c.kod, ic, h[2]), 0, c.tur, h[7][1]); continue; } if (h[1] !== 0 && h[1] !== 3) continue;
    let u, e = 0, n, enc, Dl, Rl; if (h[1] === 0) { u = ac(c.kod, ic, h[2]); n = h[5][1]; enc = h[5][2]; const sev = (m) => { if (!m) return new Int32Array(n); const L = u.readUInt32LE(e), O = rle(u, e + 4, e + 4 + L, genis(m), n); e += 4 + L; return O; }; Rl = sev(c.R); Dl = c.D ? sev(c.D) : null; }
    else { const v = h[8]; n = v[1]; enc = v[4]; Rl = c.R ? rle(ic, 0, v[6], genis(c.R), n) : new Int32Array(n); Dl = c.D ? rle(ic, v[6], v[6] + v[5], genis(c.D), n) : null; const g = ic.subarray(v[5] + v[6]); u = v[7] === false ? g : ac(c.kod, g, h[2] - v[5] - v[6]); }
    let dolu = 0; if (Dl) { for (const d of Dl) if (d === c.D) dolu++; } else dolu = n; let W; if (enc === 8 || enc === 2) { const w = u[e]; W = Array.from(rle(u, e + 1, u.length, w, dolu), (i) => dict[i]); } else if (enc === 0) W = duz(u, e, c.tur, dolu); else throw Error('kodlama ' + enc);
    for (let i = 0, k = 0; i < n; i++) { const v = !Dl || Dl[i] === c.D ? W[k++] : null; if (c.R) { if (Rl[i] === 0) S.push([]); if (v !== null) S[S.length - 1].push(v); } else S.push(v); } gelen += n;
  }
  if (S.length !== c.satir) throw Error(`${c.q}: ${S.length} satir, beklenen ${c.satir}`); return S;
}
const yer = []; for (const g of [...new Set(P.map((c) => c.g))]) {
  const C = {}; for (const c of P) if (c.g === g) C[c.q] = sutun(c);
  for (let i = 0; i < C['names.primary'].length; i++) { const lon = C['bbox.xmin'][i], lat = C['bbox.ymin'][i]; if (!(lon > KUTU[0] && lon < KUTU[2] && lat > KUTU[1] && lat < KUTU[3])) continue;
    yer.push({ ad: C['names.primary'][i], tur: C['basic_category'][i], tur2: C['taxonomy.primary'][i], guven: +(+C['confidence'][i]).toFixed(3), durum: C['operating_status'][i], marka: C['brand.names.primary'][i], x: +((lon - 37.3833) * 88934.2112).toFixed(1), z: +(-(lat - 37.0664) * 110978.8871).toFixed(1), adres: C['addresses.list.element.freeform'][i][0] || '', ilce: C['addresses.list.element.locality'][i][0] || '', kaynak: [...new Set(C['sources.list.element.dataset'][i])], lisans: [...new Set(C['sources.list.element.license'][i])], tarih: (C['sources.list.element.update_time'][i].sort().pop() || '').slice(0, 10) }); } }
fs.writeFileSync(path.join(V, 'overture.json'), JSON.stringify(yer)); const say = (f) => { const m = {}; for (const y of yer) { const a = [].concat(f(y)).join('+'); m[a] = (m[a] || 0) + 1; } return Object.entries(m).sort((a, b) => b[1] - a[1]); };
console.log('Gaziantep:', yer.length, 'kayit | kaynak', say((y) => y.kaynak).slice(0, 8), '| lisans', say((y) => y.lisans).slice(0, 8), '| durum', say((y) => y.durum), '| yil', say((y) => y.tarih.slice(0, 4))); console.log(say((y) => y.tur).slice(0, 90).map(([a, n]) => a + ' ' + n).join(', '));
