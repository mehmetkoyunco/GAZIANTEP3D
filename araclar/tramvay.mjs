// Tramvay hattinin sehre yerlesmesi: 4_sehir.mjs kullanir. Hatlar ve peronlar tram_hat.mjs'den gelir.
//   yolAyir: raya ya da perona tasan yollari yana iter (kavsaklar bagli kalir)
//   tramKur: yatagin turu (cim, gomulu, durak), duvarlar, citler, direkler, peronlar, hemzemin gecitler -> veri/tram.json
import { izgara, izdusum, teget, boyu } from './tram_hat.mjs';
const kls = (v, a, b) => v < a ? a : v > b ? b : v, yum = (a, b, v) => { v = kls((v - a) / (b - a), 0, 1); return v * v * (3 - 2 * v); };
export const YATAK = 1.72, PER_IC = 1.22; // ray ekseninden yatagin dis duvarina, peronun ic kenarina
const PER_EN = [2.5, 3.9]; // yan peronun eni

/// Her ray parcasinin her noktasinda: sag ve sol yanda gereken bosluk, karsi ray (yanal, solda eksi; yoksa NaN), peron
export function kesit(T) {
  const ana = T.IZ.filter((r) => r.tur === 'ana'), P = ana.map((r) => r.p), ara = izgara(P);
  ana.forEach((r, k) => { const n = r.p.length / 2; r.kars = new Float32Array(n).fill(NaN); r.sag = new Float32Array(n).fill(YATAK); r.sol = new Float32Array(n).fill(YATAK); r.per = new Int16Array(n).fill(-1);
    for (let i = 0; i < n; i++) { const x = r.p[i * 2], z = r.p[i * 2 + 1], [tx, tz] = teget(r.p, i); let d = 9; ara(x, z, 10, (q, j) => { if (q === k) return; const o = P[q], [ux, uz] = teget(o, j); if (ux * tx + uz * tz > -.97) return; const dx = o[j * 2] - x, dz = o[j * 2 + 1] - z; if (Math.abs(dx * tx + dz * tz) > 1.2) return; const y = dz * tx - dx * tz; if (y < -2.2 && -y < d) d = -y; }); if (d < 9) { r.kars[i] = -d; r.sol[i] = d / 2; } } });
  T.PER.forEach((q, m) => { const r = ana[q.iz], i0 = Math.max(0, Math.round(q.s0 / 2)), i1 = Math.min(r.p.length / 2 - 1, Math.round(q.s1 / 2)); if (q.yan) { q.en = kls(q.dis - PER_IC, ...PER_EN); for (let i = i0; i <= i1; i++) { r.sag[i] = PER_IC + q.en + .12; r.per[i] = m; } } else { let s = 0, c = 0; for (let i = i0; i <= i1; i++) { r.per[i] = m; if (r.kars[i]) { s -= r.kars[i]; c++; } } q.en = s / c - 2 * PER_IC; } });
  T.ana = ana; T.ara = ara; T.P = P; return T;
}

export function yolAyir(yollar, T, kvL, { log }) {
  const { ana, ara, P } = T, D = new Map(), X = [], Z = [], AS = [], key = (x, z) => Math.round(x * 100) * 1e8 + Math.round(z * 100);
  const yakin = (x, z, r) => { let m = r * r, o = null; ara(x, z, r, (q, j) => { const d = (P[q][j * 2] - x) ** 2 + (P[q][j * 2 + 1] - z) ** 2; if (d < m) { m = d; o = [q, j]; } }); if (!o) return null; const e = izdusum(P[o[0]], x, z, o[1] - 2, o[1] + 1); return { k: o[0], i: Math.min(Math.round(e[0]), P[o[0]].length / 2 - 1), y: e[1], d: e[2] }; };
  const ilgili = yollar.filter((y) => { if (!y.arac || y.t.tunnel === 'yes') return false; for (let i = 0; i + 3 < y.p.length; i += 2) { const L = Math.hypot(y.p[i + 2] - y.p[i], y.p[i + 3] - y.p[i + 1]), n = Math.max(1, Math.ceil(L / 8)); for (let q = 0; q <= n; q++) if (yakin(y.p[i] + (y.p[i + 2] - y.p[i]) * q / n, y.p[i + 1] + (y.p[i + 3] - y.p[i + 1]) * q / n, 13)) return true; } return false; }), iset = new Set(ilgili);
  // dugumler; raya yakin parcalara 5 m'de bir ara nokta
  const dug = (x, z, a) => { const k = key(x, z); let i = D.get(k); if (i === undefined) { i = X.length; if (a) D.set(k, i); X.push(x); Z.push(z); AS.push(a); } return i; };
  const L = ilgili.map((y) => { const o = [dug(y.p[0], y.p[1], 1)]; for (let i = 0; i + 3 < y.p.length; i += 2) { const ax = y.p[i], az = y.p[i + 1], dx = y.p[i + 2] - ax, dz = y.p[i + 3] - az, l = Math.hypot(dx, dz), n = Math.ceil(l / 5); let yk = false; for (let q = 0; q <= n && !yk; q++) yk = !!yakin(ax + dx * q / n, az + dz * q / n, 14); if (yk) for (let q = 1; q < n; q++) o.push(dug(ax + dx * q / n, az + dz * q / n, 0)); const d = dug(y.p[i + 2], y.p[i + 3], 1); if (d !== o[o.length - 1]) o.push(d); } return o; });
  const N = X.length, F = Array.from({ length: N }, () => null), kom = Array.from({ length: N }, () => []); let cak0 = 0;
  L.forEach((o, yi) => { const y = ilgili[yi]; for (let i = 1; i < o.length; i++) { const w = 5 / Math.max(5, Math.hypot(X[o[i]] - X[o[i - 1]], Z[o[i]] - Z[o[i - 1]])); kom[o[i]].push([o[i - 1], w]); kom[o[i - 1]].push([o[i], w]); }
    const U = [0]; for (let i = 1; i < o.length; i++) U.push(U[i - 1] + Math.hypot(X[o[i]] - X[o[i - 1]], Z[o[i]] - Z[o[i - 1]]));
    const E = o.map((d, i) => { const a = o[Math.max(0, i - 1)], b = o[Math.min(o.length - 1, i + 1)], h = Math.hypot(X[b] - X[a], Z[b] - Z[a]) || 1, ux = (X[b] - X[a]) / h, uz = (Z[b] - Z[a]) / h, q = yakin(X[d], Z[d], 13); if (!q) return null; const [tx, tz] = teget(P[q.k], q.i); q.c = Math.abs(ux * tx + uz * tz); q.tx = tx; q.tz = tz; q.yy = q.y * (ana[q.k].kars[q.i] < 0 && q.y < 0 ? 1 : 1); return q; });
    // rayi kestigi yerler: yanal isaret degisir ya da dik gecer
    const kes = []; for (let i = 0; i < o.length; i++) { const e = E[i]; if (!e) continue; if (e.c < .93 && e.d < y.h + 2) kes.push(U[i]); else if (e.d < 1) kes.push(U[i]); const f = E[i + 1]; if (f && ((e.k === f.k && e.y * f.y < 0) || (e.k !== f.k && e.y < 0 && f.y < 0))) kes.push((U[i] + U[i + 1]) / 2); }
    o.forEach((d, i) => { const e = E[i]; if (!e || e.c < .93) return; const r = ana[e.k], sag = e.y > 0, g = (sag ? r.sag : r.sol)[e.i]; if (!sag && r.kars[e.i] < 0) return; /* iki rayin arasinda */ const m = y.h + g - e.d; if (m <= 0) return; let u = 99; for (const s of kes) u = Math.min(u, Math.abs(s - U[i])); const w = yum(7, 24, u); if (m > .3) cak0 += 5; if (w <= 0) return; const fx = -e.tz * (sag ? 1 : -1), fz = e.tx * (sag ? 1 : -1), M = Math.min(m, 3.6) * w; if (!F[d] || F[d][2] < M) F[d] = [fx, fz, M]; }); });
  let U = new Float64Array(N), W = new Float64Array(N); for (let t = 0; t < 160; t++) { const u2 = new Float64Array(N), w2 = new Float64Array(N); for (let i = 0; i < N; i++) { let sw = .02, su = 0, sv = 0; for (const [k, w] of kom[i]) { sw += w; su += U[k] * w; sv += W[k] * w; } let u = su / sw, v = sv / sw; const f = F[i]; if (f) { const e = f[2] - (u * f[0] + v * f[1]); if (e > 0) { u += f[0] * e * .85; v += f[1] * e * .85; } } u2[i] = u; w2[i] = v; } U = u2; W = w2; }
  let say = 0, enk = 0, top = 0; for (let i = 0; i < N; i++) { const m = Math.hypot(U[i], W[i]); if (m > .05) { say++; top += m; } enk = Math.max(enk, m); }
  // ilgili yollara baglanan ama kendisi raya yakin olmayan yollarin uclari da tasinir
  for (const y of yollar) { if (iset.has(y)) continue; for (let i = 0; i < y.p.length; i += 2) { const d = D.get(key(y.p[i], y.p[i + 1])); if (d !== undefined) { y.p[i] += U[d]; y.p[i + 1] += W[d]; } } }
  for (let i = 0; i < kvL.length; i += 2) { const d = D.get(key(kvL[i], kvL[i + 1])); if (d !== undefined) { kvL[i] += U[d]; kvL[i + 1] += W[d]; } }
  L.forEach((o, yi) => { const y = ilgili[yi], p = [X[o[0]] + U[o[0]], Z[o[0]] + W[o[0]]]; let a = 0; const px = (d) => X[d] + U[d], pz = (d) => Z[d] + W[d]; for (let i = 1; i < o.length; i++) { if (i < o.length - 1 && !AS[o[i]]) { const ax = px(o[a]), az = pz(o[a]), bx = px(o[i + 1]), bz = pz(o[i + 1]), h = Math.hypot(bx - ax, bz - az) || 1; let s = 0; for (let k = a + 1; k <= i; k++) s = Math.max(s, Math.abs((px(o[k]) - ax) * (bz - az) - (pz(o[k]) - az) * (bx - ax)) / h); if (s < .04) continue; } p.push(px(o[i]), pz(o[i])); a = i; } y.p = p; });
  log(`tramvay icin yol itme: ${ilgili.length} yol, cakisan ${cak0} m, kayan ${say} nokta, ortalama ${(top / Math.max(1, say)).toFixed(2)} m, en cok ${enk.toFixed(2)} m`);
}

/// (x, z) noktasinin tramvay yatagina uzakligi: icinde eksi. En cok 14 m aranir, yoksa 99
export function tramUzak(T, x, z) { let m = 14 * 14, k = -1, i = 0; T.ara(x, z, 14, (q, j) => { const p = T.P[q], d = (p[j * 2] - x) ** 2 + (p[j * 2 + 1] - z) ** 2; if (d < m) { m = d; k = q; i = j; } }); if (k < 0) return 99; const r = T.ana[k], e = izdusum(r.p, x, z, i - 2, i + 1), n = Math.min(Math.round(e[0]), r.sag.length - 1), g = e[1] > 0 ? r.sag[n] : r.sol[n]; return e[2] - g; }

/// Koprudeki tramvay: tabliye, rampa ve istinat duvarlarini yapiKur kursun diye iki rayin ortasindan gecen gecici yollar (hesaptan sonra listeden cikarilir)
export const adliyede = (x, z) => x > -3010 && x < -2860 && z > -2145 && z < -2090; // raylar duz betonun icinde; duvar yok, yoldan turuncu dubalarla ayrilir
export function tramKopru(T) {
  const o = []; for (const q of T.KOPRU) { const r = T.ana[0], e0 = izdusum(r.p, q[0], q[1]), e1 = izdusum(r.p, q[2], q[3]); if (e0[2] > 4 || e1[2] > 4) continue; const a = Math.round(Math.min(e0[0], e1[0])), b = Math.round(Math.max(e0[0], e1[0])), n = r.p.length / 2, R = 85;
    const orta = (i) => { const [tx, tz] = teget(r.p, i), g = r.kars[i] < 0 ? r.kars[i] / 2 : 0; return [r.p[i * 2] - tz * g, r.p[i * 2 + 1] + tx * g]; }, kes_ = (i, j) => { const L = []; for (let k = i; k < j; k += 4) L.push(...orta(k)); L.push(...orta(j)); return L; };
    let en = 0; for (const p of T.PER) for (const k of [0, 1]) if (p.iz === k && p.yan) { const m = izdusum(T.ana[k].p, ...orta((a + b) >> 1))[0] * 2; if (m > p.s0 - 20 && m < p.s1 + 20) en = Math.max(en, p.en); }
    const yap = (i, j, kop) => ({ t: { highway: 'secondary', ...(kop ? { bridge: 'yes', layer: '1' } : {}) }, p: kes_(i, j), i0: i, i1: j, yas: .5, h: kop && en ? 1.75 + PER_IC + en + .1 : 1.75 + YATAK, c: 'secondary', tek: true, gobek: false, sr: 2, ad: '', w: 9.6e6 + o.length, ana: true, arac: true, tas: 0, tram: true });
    o.push(yap(Math.max(0, a - R), a, false), yap(a, b, true), yap(b, Math.min(n - 1, b + R), false)); }
  return o;
}

/// Refuj gecidi peronun ortasindan geciyor ve onu bir aracin boyundan kisa birakiyorsa orada gecit yoktur
export function tramEngel(T) {
  return (ax, az, bx, bz) => { const L = Math.hypot(bx - ax, bz - az); for (let s = 0; s <= L; s += .5) { const x = ax + (bx - ax) * s / L, z = az + (bz - az) * s / L; let ek = false; T.ara(x, z, 1.1, (q, j) => { const e = izdusum(T.P[q], x, z, j - 1, j + 1); if (e[2] > .3) return; const c = Math.round(e[0]); for (const p of T.PER) if (p.iz === q) { const i0 = p.s0 / 2, i1 = p.s1 / 2; if (c > i0 - 3 && c < i1 + 3 && Math.max(c - 3 - i0, i1 - c - 3) * 2 < Math.min(46, p.s1 - p.s0 - 5)) ek = true; } }); if (ek) return true; } return false; };
}

// yatak turleri: 0 cim, 1 yola gomulu, 2 yaya gecidi (duz parke), 3 durak (kirmizi parke)
const YUK = [.115, .018, .024, .10]; // yatak ustunun araziye gore yuksekligi
export function tramKur(T, { yolD, yuk, yapida, gecitler, yayaYol, sanal, kotAl, rng, log }) {
  // koprudeki kot: kp[i] tabliyenin mutlak yuksekligi, yoksa NaN
  T.ana.forEach((r, k) => { r.kp = new Float32Array(r.p.length / 2).fill(NaN); for (const y of sanal) for (let i = 0; i < r.kp.length; i++) { const x = r.p[i * 2], z = r.p[i * 2 + 1]; let m = 6, s = 0; for (let q = 0; q + 3 < y.p.length; q += 2) { const vx = y.p[q + 2] - y.p[q], vz = y.p[q + 3] - y.p[q + 1], LL = vx * vx + vz * vz, t = kls(((x - y.p[q]) * vx + (z - y.p[q + 1]) * vz) / LL, 0, 1), d = Math.hypot(x - y.p[q] - vx * t, z - y.p[q + 1] - vz * t); if (d < m) { m = d; s = y.us[q / 2] + Math.sqrt(LL) * t; } } if (m < 5) { const h = kotAl(y, s); if (h !== null && h !== undefined && !(r.kp[i] > h)) r.kp[i] = h; } } });
  const N = 2, say = [0, 0, 0, 0], KOP = []; // nokta araligi 2 m
  const havada = (r, i) => r.kp[i] - yuk(r.p[i * 2], r.p[i * 2 + 1]) > .8; // tabliyede: alttan gecen yol sayilmaz
  // yayalarin raydan gectigi yerler: iki yolun zebralari arasi ve patikalar
  const YG = []; for (const [ax, az, bx, bz] of yayaYol) { const L = Math.hypot(bx - ax, bz - az); if (L < .5) continue; const gor = new Set(); for (let s = 0; s <= L; s += .5) { const x = ax + (bx - ax) * s / L, z = az + (bz - az) * s / L; T.ara(x, z, 1.1, (q, j) => { if (gor.has(q)) return; const e = izdusum(T.P[q], x, z, j - 1, j + 1); if (e[2] > .3 || havada(T.ana[q], Math.round(e[0]))) return; gor.add(q); YG.push([q, Math.round(e[0])]); }); } }
  // gecit peronun ortasina denk geliyorsa peron en uzun parcasina kisalir; iki ucundan hangisinde gecit varsa giris oradadir
  const adH = (t) => { let h = 7; for (const c of t) h = (h * 31 + c.codePointAt(0)) % 9973; return h / 9973; };
  const EK = []; // haritada yakininda gecit olmayan durak: giris ucunda raylarin ustunden yaya gecidi
  T.PER.forEach((q, m) => { const r = T.ana[q.iz], n = r.per.length, C = YG.filter(([k]) => k === q.iz).map(([, c]) => c).sort((a, b) => a - b); let i0 = Math.max(1, Math.ceil(q.s0 / 2)), i1 = Math.min(n - 2, Math.floor(q.s1 / 2)); const S = [i0 - 3, ...C.filter((c) => c > i0 - 3 && c < i1 + 3), i1 + 3]; let en = [0, i0, i1]; for (let i = 1; i < S.length; i++) { const a = Math.max(i0, S[i - 1] + 3), b = Math.min(i1, S[i] - 3); if (b - a > en[0]) en = [b - a, a, b]; } for (let i = i0; i <= i1; i++) if (r.per[i] === m) r.per[i] = -1; [, i0, i1] = en; for (let i = i0; i <= i1; i++) r.per[i] = m; q.i0 = i0; q.i1 = i1;
    const u0 = Math.min(99, ...C.filter((c) => c <= i0).map((c) => i0 - c)), u1 = Math.min(99, ...C.filter((c) => c >= i1).map((c) => c - i1)); q.gir = [u0 <= 9 ? 1 : 0, u1 <= 9 ? 1 : 0]; if (!q.gir[0] && !q.gir[1]) q.gir[u1 <= u0 ? 1 : 0] = 1; if (Math.min(u0, u1) > 9) EK.push([q, q.gir[1] ? i1 + 3 : i0 - 3]); const h = adH(q.ad); q.kirmizi = /Sanko|Olimpik|Ali İhsan|İbrahimli|Güneykent|Akkent Meydan|Burç|Adliye/.test(q.ad) ? 1 : 0; q.cit = q.yan && (/Masal|Muhtar/.test(q.ad) || (h > .42 && !/Şahinbey|Karataş M/.test(q.ad))) ? 1 : 0; });
  let ekG = 0; for (const [q, i] of EK) { const r = T.ana[q.iz], n = r.p.length / 2; if (i < 2 || i > n - 3 || havada(r, i) || adliyede(r.p[i * 2], r.p[i * 2 + 1])) continue; const t = teget(r.p, i), gor = new Set(); for (let o = -8; o <= PER_IC + q.en; o += .4) { const x = r.p[i * 2] - t[1] * o, z = r.p[i * 2 + 1] + t[0] * o; T.ara(x, z, 1.1, (k, j) => { if (gor.has(k)) return; const e = izdusum(T.P[k], x, z, j - 1, j + 1), c = Math.round(e[0]); if (e[2] > .3 || havada(T.ana[k], c) || T.ana[k].per[c] >= 0) return; gor.add(k); if (!YG.some(([a, b]) => a === k && Math.abs(b - c) < 4)) { YG.push([k, c]); ekG++; } }); } }
  log(`durak ucuna konan ray gecidi: ${EK.length} durak, ${ekG} ray`);
  T.ana.forEach((r, k) => { const n = r.p.length / 2; r.k = k; r.tip = new Uint8Array(n); r.w = [new Float32Array(n), new Float32Array(n)]; // w: sag ve sol dis duvarin eksene uzakligi
    const tg = Array.from({ length: n }, (_, i) => teget(r.p, i)); r.tg = tg; const at = (i, o) => [r.p[i * 2] - tg[i][1] * o, r.p[i * 2 + 1] + tg[i][0] * o], gom = new Uint8Array(n);
    for (let i = 0; i < n; i++) { const hv = havada(r, i), a = hv ? 9 : yolD(...at(i, 0)); gom[i] = a < -.25 ? 1 : 0; for (const y of [0, 1]) { const g = y ? -1 : 1, ka = r.kars[i]; let w = YATAK; if (y && ka < 0) { r.w[1][i] = -ka / 2; continue; } if (!y && r.per[i] >= 0 && T.PER[r.per[i]].yan) { r.w[0][i] = PER_IC; continue; } for (let o = 1.40; !hv && o <= YATAK + .001; o += .08) if (yolD(...at(i, o * g)) < .03) { w = o - .08; break; } if (w < 1.39) { if (yolD(...at(i, 1.1 * g)) < -.1) gom[i] = 1; w = 1.40; } r.w[y][i] = w; } if (!(r.kp[i] > -1e6) && yapida(r.p[i * 2], r.p[i * 2 + 1], 0)) KOP.push([k, i]); }
    // kisa bosluklar dolar, gomulu yer iki ucta 2 m tasar
    const doldur = (g, m) => { let son = -1; for (let i = 0; i < n; i++) if (g[i]) { if (son >= 0 && i - son > 1 && i - son <= m) for (let j = son + 1; j < i; j++) g[j] = 1; son = i; } }; doldur(gom, 5); { let i = 0; while (i < n) { if (!gom[i]) { i++; continue; } let j = i; while (j < n && gom[j]) j++; if (j - i < 2) for (let q = i; q < j; q++) gom[q] = 0; i = j; } } const g2 = gom.slice(); for (let i = 0; i < n; i++) if (gom[i]) { if (i) g2[i - 1] = 1; if (i < n - 1) g2[i + 1] = 1; } doldur(g2, 4);
    for (let i = 0; i < n; i++) r.tip[i] = g2[i] ? 1 : r.per[i] >= 0 ? 3 : 0;
    for (const y of [0, 1]) { const w = r.w[y], o = w.slice(); for (let i = 0; i < n; i++) { let m = 9; for (let j = Math.max(0, i - 3); j <= Math.min(n - 1, i + 3); j++) m = Math.min(m, w[j]); o[i] = r.per[i] >= 0 && !y ? w[i] : m; } for (let i = 0; i < n; i++) { let s = 0, c = 0; for (let j = Math.max(0, i - 3); j <= Math.min(n - 1, i + 3); j++) { s += o[j]; c++; } w[i] = r.per[i] >= 0 && !y ? o[i] : Math.min(s / c, y && r.kars[i] < 0 ? 9 : YATAK); } } });
  for (const [q, c] of YG) { const r = T.ana[q]; for (let i = Math.max(0, c - 1); i <= Math.min(r.tip.length - 1, c + 1); i++) if ((r.tip[i] === 0 || r.tip[i] === 3) && r.per[i] < 0) r.tip[i] = 2; }
  // gomulu yerle gecit arasinda kalan kisa cim parcasi da duz olur
  for (const r of T.ana) { const t = r.tip, n = t.length; let son = -99; for (let i = 0; i < n; i++) if (t[i] === 1 || t[i] === 2) { if (i - son > 1 && i - son <= 4 && r.per[i - 1] < 0) for (let j = son + 1; j < i; j++) t[j] = 2; son = i; }
    r.yu = Float32Array.from(t, (v) => YUK[v]); for (let i = 1; i < n; i++) r.yu[i] = Math.min(r.yu[i], r.yu[i - 1] + .028); for (let i = n - 2; i >= 0; i--) r.yu[i] = Math.min(r.yu[i], r.yu[i + 1] + .028); for (const v of t) say[v] += N; }
  // direkler: iki rayin ortasinda, dönemecte sik; yolun ve gecidin ortasina gelmez
  const direk = [], uy = (r, i) => r.tip[i] !== 1 && r.tip[i] !== 2, bosMu = (x, z, m, hv) => { let ok = true; T.ara(x, z, 3, (q, j) => { if (ok && izdusum(T.P[q], x, z, j - 1, j)[2] < m) ok = false; }); return ok && !direk.some((q) => Math.hypot(q.x - x, q.z - z) < 7) && (hv || (yolD(x, z) > .25 && !yapida(x, z, 1.2))); };
  T.ana.forEach((r, k) => { const n = r.p.length / 2, cift = (i) => r.kars[i] < 0, on = r.ad[0] === 'a'; if (!on && !Array.from(r.kars).some((v) => !(v < 0))) return;
    const egri = (i) => { const a = r.tg[Math.max(0, i - 4)], b = r.tg[Math.min(n - 1, i + 4)]; return Math.abs(Math.atan2(a[0] * b[1] - a[1] * b[0], a[0] * b[0] + a[1] * b[1])) / 16; }; let i = 3, son = -99;
    while (i < n - 1) { const c = egri(i), ara = c > .012 ? 9 : c > .005 ? 12 : 16; if (i - son < ara && son >= 0) { i++; continue; } let sec = -1; for (let d = 0; d < 9 && sec < 0; d++) for (const j of [i + d, i - d]) { if (j < 1 || j > n - 2 || j - son < 5 || !uy(r, j) || !uy(r, Math.min(n - 1, j + 1)) || !uy(r, j - 1)) continue; if (cift(j)) { if (!on) continue; const g = r.kars[j] / 2, x = r.p[j * 2] - r.tg[j][1] * g, z = r.p[j * 2 + 1] + r.tg[j][0] * g; if (!bosMu(x, z, 1.32, havada(r, j))) continue; direk.push({ x, z, k, i: j, tx: r.tg[j][0], tz: r.tg[j][1], g, tur: 0 }); } else { const o = r.w[0][j] + .30, x = r.p[j * 2] - r.tg[j][1] * o, z = r.p[j * 2 + 1] + r.tg[j][0] * o; if (!bosMu(x, z, 1.45, havada(r, j))) continue; direk.push({ x, z, k, i: j, tx: r.tg[j][0], tz: r.tg[j][1], g: o, tur: 1 }); } sec = j; break; } if (sec >= 0) { son = sec; i = sec + 5; } else i += 5; } });
  direk.forEach((d, i) => { d.no = i + 1; });
  // yatagin dis kenarindaki alcak duvar ve ustundeki tel cit. duv[y][i]: i ile i + 1 arasi, 0 yok 1 duvar 2 duvar ve cit; y: 0 sag, 1 sol (yalniz karsi ray yoksa)
  const hepsi = izgara(T.IZ.map((r) => r.p)), CARP = [], nok = (r, i, o) => [r.p[i * 2] - r.tg[i][1] * o, r.p[i * 2 + 1] + r.tg[i][0] * o]; let dvT = 0, ctT = 0;
  T.ana.forEach((r, k) => { const n = r.p.length / 2; r.duv = [new Uint8Array(n), new Uint8Array(n)]; const kati = (i) => r.tip[i] === 0 || r.tip[i] === 3;
    for (const y of [0, 1]) { const g = y ? -1 : 1, d = r.duv[y]; for (let i = 0; i + 1 < n; i++) { if (!kati(i) || !kati(i + 1) || r.per[i] >= 0 || r.per[i + 1] >= 0) { if (y || (r.per[i] >= 0 && T.PER[r.per[i]].yan) || (r.per[i + 1] >= 0 && T.PER[r.per[i + 1]].yan) || !kati(i) || !kati(i + 1)) continue; } if (y && (r.kars[i] < 0 || r.kars[i + 1] < 0)) continue; if (adliyede(r.p[i * 2], r.p[i * 2 + 1])) continue; let ok = true; for (const [j, e] of [[i, 0], [i, .5], [i + 1, 0]]) { const o = (r.w[y][j] - .09) * g, [x0, z0] = nok(r, j, o), [x1, z1] = nok(r, Math.min(n - 1, j + 1), o), x = x0 + (x1 - x0) * e, z = z0 + (z1 - z0) * e; if (!havada(r, j) && yolD(x, z) < -.02) ok = false; hepsi(x, z, 1.42, (q, a) => { if (ok && izdusum(T.IZ[q].p, x, z, a - 1, a)[2] < 1.25) ok = false; }); if (!ok) break; } if (ok) d[i] = 1; }
      for (let i = 0; i < n;) { if (!d[i]) { i++; continue; } let j = i; while (j < n && d[j]) j++; if (j - i < 3) for (let q = i; q < j; q++) d[q] = 0; else for (let q = i; q < j; q++) { const b = Math.floor(q / 110), h = Math.abs(Math.sin((b * 12.9898 + k * 78.233 + y * 3.7)) * 43758.5453) % 1; if (h > .16) { d[q] = 2; ctT += 2; } dvT += 2; } i = j; }
      for (let i = 0; i + 1 < n;) { if (!d[i]) { i++; continue; } let j = i + 1; while (j + 1 < n && d[j] && j - i < 3) j++; const o = (r.w[y][i] - .09) * g; CARP.push(...nok(r, i, o), ...nok(r, j, (r.w[y][j] - .09) * g)); i = j; } } });
  // peron: iki uzun kenari kapali, giris ucunda rampa acik, turnikede kapali
  const RAMPA = 2.5; T.PER.forEach((q) => { const r = T.ana[q.iz], a = q.yan ? PER_IC : -PER_IC, b = q.yan ? PER_IC + q.en : -PER_IC - q.en; for (const o of [a, b]) for (let i = q.i0; i < q.i1; i += 2) CARP.push(...nok(r, i, o), ...nok(r, Math.min(q.i1, i + 2), o)); for (const u of [0, 1]) { const i = u ? q.i1 - (q.gir[1] ? 3 : 0) : q.i0 + (q.gir[0] ? 3 : 0); CARP.push(...nok(r, i, a), ...nok(r, i, b)); }
    if (q.cit) for (let i = q.i0; i < q.i1; i += 2) { const j = Math.min(q.i1, i + 2); if (r.kars[i] < 0 && r.kars[j] < 0) CARP.push(...nok(r, i, r.kars[i] / 2), ...nok(r, j, r.kars[j] / 2)); } });
  for (const d of direk) CARP.push(d.x - .1, d.z, d.x + .1, d.z, d.x, d.z - .1, d.x, d.z + .1);
  T.carp = CARP; log(`tramvay duvari ${dvT} m, tel cit ${ctT} m, carpisma cizgisi ${CARP.length / 4}`);
  log(`tramvay yatagi: cim ${say[0]} m, gomulu ${say[1]} m, yaya gecidi ${say[2]} m (${YG.length}), durak ${say[3]} m; direk ${direk.length}; kopru ya da cukur ustunde ${KOP.length * 2} m`);
  T.direk = direk; T.kop = KOP; T.yayaGec = YG; return T;
}

/// 20_tram.mjs'nin okudugu yerlesim
export function tramYaz(T, yer, fs) {
  const f = (a, k = 1e3) => Array.from(a, (v) => Number.isFinite(v) ? Math.round(v * k) / k : null);
  fs.writeFileSync(yer, JSON.stringify({ ana: T.ana.map((r) => ({ ad: r.ad, p: f(r.p), tip: Array.from(r.tip), w: r.w.map((w) => f(w)), per: Array.from(r.per), kars: f(r.kars), yu: f(r.yu), kp: f(r.kp), duv: r.duv.map((d) => Array.from(d)) })), diger: T.IZ.filter((r) => r.tur !== 'ana').map((r) => ({ tur: r.tur, p: f(r.p) })), PER: T.PER, direk: T.direk, yayaGec: T.yayaGec, ROTA: T.ROTA.map((r) => ({ hat: r.hat, son: r.son, p: f(r.p) })) }));
}
