// Tek tek modellenen buyuk yapilarin ag yazicisi (21_kent.mjs). Iki yuzey: "oz" (ozel.gdshader cepheleri, dortgen) ve "ca" (cati.gdshader: duz boya, beton, sac, cam, isik).
// Koordinatlar dunya koordinatidir; yapi basina merkez cikarilir. Bolumler: hep (her uzakliktan gorunur), yakin (yalniz yakindan).
import { tasarim, TNO2 } from './tasar.mjs';
export const TIP = { beton: 0, isik: 56, cam: 96, boya: 128, sac: 160, kiremit: 255 };
const cik = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]], car = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], nok = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
export const V3 = { cik, car, nok, top: (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]], kat: (a, s) => [a[0] * s, a[1] * s, a[2] * s], boy: (a) => Math.hypot(...a), birim: (a) => { const L = Math.hypot(...a) || 1; return [a[0] / L, a[1] / L, a[2] / L]; }, ara: (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t] };
const { top, kat, birim, ara } = V3;
export class KentAg {
  constructor(ad, x, z, y0) { this.ad = ad; this.x = x; this.z = z; this.y0 = y0; this.b = {}; this.bolum = 'hep'; }
  get kova() { return this.b[this.bolum] ??= { oz: { p: [], n: [], u: [], u2: [], c0: [], c1: [] }, ca: { p: [], n: [], u: [], c: [], t: [] }, ts: { p: [], n: [], u: [], k: [], c: [], t: [] } }; }
  // cephe dortgeni: P 4 nokta, N tek ya da 4 normal, UV 4 [u, v(tabandan m)]. o: {t, bay, kb, ub, zem, H, renk, th, kor, arka, gir, L, yer}
  cephe(P, N, UV, o) {
    const g = this.kova.oz, t = tasarim(o.t), n4 = Array.isArray(N[0]) ? N : [N, N, N, N]; let s = [0, 1, 2, 3]; if (nok(car(cik(P[1], P[0]), cik(P[2], P[0])), n4[0]) > 0 || (nok(car(cik(P[1], P[0]), cik(P[2], P[0])), n4[0]) === 0 && nok(car(cik(P[2], P[0]), cik(P[3], P[0])), n4[0]) > 0)) s = [0, 3, 2, 1];
    const tn = TNO2[o.t]; if (tn === undefined) throw new Error('tasarim yok: ' + o.t); const no = (tn & 63) + 64 * ((o.gir ?? -1) + 1) + (o.kor ? 16384 : 0) + (o.arka ? 32768 : 0) + (tn > 63 ? 65536 : 0), bay = Math.min(o.bay ?? t.bay, 63.9), kb = Math.round((o.kb ?? t.kb) * 100), ub = o.ub ?? t.ub, zem = o.zem ?? t.zem, H = o.H ?? 400, L = Math.min(255, o.L ?? 200), yer = Math.max(-7.9, Math.min(7.9, o.yer ?? 0));
    const u2 = Math.floor(L * 8) * 2048 + Math.round((yer + 8) * 128), r = o.renk || [214, 208, 196], th = Math.round((o.th ?? .5) * 255);
    for (const i of s) { g.p.push(P[i][0] - this.x, P[i][1], P[i][2] - this.z); g.n.push(...n4[i]); g.u.push(UV[i][0], UV[i][1]); g.u2.push(u2, H); g.c0.push(no, bay + 64 * kb, ub, zem); g.c1.push(r[0], r[1], r[2], th); }
  }
  // boyali yuzey: cokgen (yelpaze) ya da verilen ucgenler
  yuz(P, N, renk, tip = 128, uv = null, tri = null) {
    const g = this.kova.ca, i0 = g.p.length / 3, n4 = Array.isArray(N[0]) ? N : P.map(() => N), rk = Array.isArray(renk[0]) ? renk : null; P.forEach((p, i) => { if (rk) renk = rk[i];  g.p.push(p[0] - this.x, p[1], p[2] - this.z); g.n.push(...n4[i]); g.u.push(uv ? uv[i][0] : p[0], uv ? uv[i][1] : p[2]); g.c.push(renk[0], renk[1], renk[2], tip); });
    if (!tri) { tri = []; for (let i = 1; i + 1 < P.length; i++) tri.push(0, i, i + 1); }
    for (let i = 0; i < tri.length; i += 3) { const [a, b, c] = [tri[i], tri[i + 1], tri[i + 2]], k = nok(car(cik(P[b], P[a]), cik(P[c], P[a])), n4[a]); if (k > 0) g.t.push(i0 + a, i0 + c, i0 + b); else g.t.push(i0 + a, i0 + b, i0 + c); }
  }
  // tas yuzey (kent_tas.gdshader): m {t tur, r renk, i projektor 0..1 (ya da nokta basina dizi), p ayar, s isik rengi 0 sicak 1 notr}
  tas(P, N, UV, m, tri = null) {
    const g = this.kova.ts, i0 = g.p.length / 3, n4 = Array.isArray(N[0]) ? N : P.map(() => N), I = Array.isArray(m.i) ? m.i : P.map(() => m.i ?? 0); P.forEach((p, i) => { g.p.push(p[0] - this.x, p[1], p[2] - this.z); g.n.push(...n4[i]); g.u.push(UV[i][0], UV[i][1]); g.k.push(m.t || 0, m.p || 0, m.s || 0, 0); g.c.push(m.r[0], m.r[1], m.r[2], Math.round(Math.max(0, Math.min(1, I[i])) * 255)); });
    if (!tri) { tri = []; for (let i = 1; i + 1 < P.length; i++) tri.push(0, i, i + 1); }
    for (let i = 0; i < tri.length; i += 3) { const [a, b, c] = [tri[i], tri[i + 1], tri[i + 2]], k = nok(car(cik(P[b], P[a]), cik(P[c], P[a])), n4[a]); if (k > 0) g.t.push(i0 + a, i0 + c, i0 + b); else g.t.push(i0 + a, i0 + b, i0 + c); }
  }
  // kutu: merkez c, birim eksenler X, Y, Z ve yari boylar
  kutuE(c, X, Y, Z, a, b, d, renk, tip = 128, uz = 1) { const q = (i, j, k) => top(top(top(c, kat(X, i * a)), kat(Y, j * b)), kat(Z, k * d)); for (const [E, A, B, ea, eb, ec] of [[X, Y, Z, b, d, a], [Y, X, Z, a, d, b], [Z, X, Y, a, b, d]]) for (const s of [-1, 1]) { if (E === Y && s < 0 && !uz) continue; const m = top(c, kat(E, s * ec)), f = (i, j) => top(top(m, kat(A, i * ea)), kat(B, j * eb)); this.yuz([f(-1, -1), f(1, -1), f(1, 1), f(-1, 1)], kat(E, s), renk, tip, [[0, 0], [ea * 2, 0], [ea * 2, eb * 2], [0, eb * 2]]); } }
  // dik kutu: plan merkezi, dx,dz boyunca en, enine g, y0-y1
  kutu(x, z, dx, dz, en, g, y0, y1, renk, tip = 128, alt = 0) { this.kutuE([x, (y0 + y1) / 2, z], [dx, 0, dz], [0, 1, 0], [-dz, 0, dx], en / 2, (y1 - y0) / 2, g / 2, renk, tip, alt); }
  // iki nokta arasi kiris
  kiris(a, b, w, renk, h = w, tip = 128) { const Z = birim(cik(b, a)), X = Math.abs(Z[1]) > .97 ? [1, 0, 0] : birim(car([0, 1, 0], Z)), Y = car(Z, X); this.kutuE(ara(a, b, .5), X, Y, Z, w / 2, h / 2, V3.boy(cik(b, a)) / 2, renk, tip); }
  // cizgi boyunca yuvarlak boru: pts 3B noktalar, r yaricap (sayi ya da dizi). panel verilirse oz yuzeyine derzli levha olarak
  boru(pts, r, n, renk, { panel = null, tip = 128, th = .5, kapak = true, yass = 1, tas = null } = {}) {
    const m = pts.length, R = (i) => Array.isArray(r) ? r[i] : r, hal = []; let ref = null, u = 0;
    for (let i = 0; i < m; i++) { const t = birim(cik(pts[Math.min(m - 1, i + 1)], pts[Math.max(0, i - 1)])); if (!ref) ref = Math.abs(t[1]) > .9 ? [1, 0, 0] : [0, 1, 0]; let A = cik(ref, kat(t, nok(ref, t))); A = birim(A); ref = A; const B = car(t, A); if (i) u += V3.boy(cik(pts[i], pts[i - 1])); hal.push({ t, u, h: Array.from({ length: n + 1 }, (_, k) => { const a = k / n * 2 * Math.PI, nn = top(kat(A, Math.cos(a)), kat(B, Math.sin(a) * yass)); return { p: top(pts[i], kat(nn, R(i))), n: birim(nn) }; }) }); }
    for (let i = 0; i + 1 < m; i++) for (let k = 0; k < n; k++) { const a = hal[i], b = hal[i + 1], P = [a.h[k].p, b.h[k].p, b.h[k + 1].p, a.h[k + 1].p], N = [a.h[k].n, b.h[k].n, b.h[k + 1].n, a.h[k + 1].n], v = (q) => 100 + q / n * 2 * Math.PI * R(i); if (panel) this.cephe(P, N, [[a.u, v(k)], [b.u, v(k)], [b.u, v(k + 1)], [a.u, v(k + 1)]], { t: panel, kor: 1, renk, th, H: 1000, L: 255 }); else if (tas) this.tas(P, N, [[a.u, v(k)], [b.u, v(k)], [b.u, v(k + 1)], [a.u, v(k + 1)]], tas, [0, 1, 2, 0, 2, 3]); else this.yuz(P, N, renk, tip, [[a.u, v(k)], [b.u, v(k)], [b.u, v(k + 1)], [a.u, v(k + 1)]], [0, 1, 2, 0, 2, 3]); }
    if (kapak) for (const [i, s] of [[0, -1], [m - 1, 1]]) this.yuz(hal[i].h.slice(0, n).map((q) => q.p), kat(hal[i].t, s), renk, 128);
  }
  // donel yuzey: profil [[r, y, nr?, ny?]...] asagidan yukari; a0-a1 yay
  donel(x, z, prof, n, renk, tip = 128, { a0 = 0, a1 = 2 * Math.PI, ex = 1, keskin = false, renkF = null } = {}) {
    const m = prof.length, nr = []; for (let i = 0; i < m; i++) { const a = prof[Math.max(0, i - 1)], b = prof[Math.min(m - 1, i + 1)]; const L = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1; nr.push([(b[1] - a[1]) / L, -(b[0] - a[0]) / L]); }
    for (let i = 0; i + 1 < m; i++) { const A = prof[i], B = prof[i + 1], L = Math.hypot(B[0] - A[0], B[1] - A[1]) || 1, f = [(B[1] - A[1]) / L, -(B[0] - A[0]) / L], na = keskin ? f : nr[i], nb = keskin ? f : nr[i + 1]; if (L < 1e-4) continue;
      for (let k = 0; k < n; k++) { const t0 = a0 + (a1 - a0) * k / n, t1 = a0 + (a1 - a0) * (k + 1) / n, c0 = Math.cos(t0), s0 = Math.sin(t0), c1 = Math.cos(t1), s1 = Math.sin(t1), P = [[x + c0 * A[0], A[1], z + s0 * A[0]], [x + c1 * A[0], A[1], z + s1 * A[0]], [x + c1 * B[0], B[1], z + s1 * B[0]], [x + c0 * B[0], B[1], z + s0 * B[0]]], N = [[c0 * na[0], na[1], s0 * na[0]], [c1 * na[0], na[1], s1 * na[0]], [c1 * nb[0], nb[1], s1 * nb[0]], [c0 * nb[0], nb[1], s0 * nb[0]]], r = renkF ? renkF(i, k) : renk; if (B[0] < 1e-3) this.yuz(P.slice(0, 3), N.slice(0, 3), r, tip, [[t0 * A[0], A[1]], [t1 * A[0], A[1]], [t1 * A[0], B[1]]]); else if (A[0] < 1e-3) this.yuz([P[0], P[2], P[3]], [N[0], N[2], N[3]], r, tip); else this.yuz(P, N, r, tip, [[t0 * A[0], A[1]], [t1 * A[0], A[1]], [t1 * B[0], B[1]], [t0 * B[0], B[1]]], [0, 1, 2, 0, 2, 3]); } }
  }
  // fiskiye: dip noktasi, boy, yaricap (kent.gd saydam dalga olarak cizer)
  fiskiye(x, y, z, h, r) { (this.su ??= []).push([+x.toFixed(2), +y.toFixed(2), +z.toFixed(2), h, r]); }
  say() { let u = 0; for (const k of Object.values(this.b)) u += k.oz.p.length / 6 + k.ca.t.length / 3 + k.ts.t.length / 3; return u; }
}
export function kentYaz(L) { // -> {bin, json}
  const par = [], yer = []; let o = 0; const ek = (a) => { const b = Buffer.from(a.buffer, a.byteOffset, a.byteLength); par.push(b); const y = [o, b.length]; o += b.length; if (o % 4) { const q = 4 - o % 4; par.push(Buffer.alloc(q)); o += q; } return y; }, n8 = (n) => { const r = new Float32Array(n.length); for (let i = 0; i < n.length; i++) r[i] = Math.round(n[i] * 1024) / 1024; return r; };
  for (const y of L) for (const [bol, k] of Object.entries(y.b)) { const q = { ad: y.ad, bol, x: y.x, z: y.z }; if (k.oz.p.length) q.oz = [k.oz.p.length / 12, ek(new Float32Array(k.oz.p)), ek(n8(k.oz.n)), ek(new Float32Array(k.oz.u)), ek(new Float32Array(k.oz.u2)), ek(new Float32Array(k.oz.c0)), ek(new Uint8Array(k.oz.c1))]; if (k.ca.t.length) q.ca = [k.ca.p.length / 3, ek(new Float32Array(k.ca.p)), ek(n8(k.ca.n)), ek(new Float32Array(k.ca.u)), ek(new Uint8Array(k.ca.c)), ek(new Int32Array(k.ca.t))]; if (k.ts.t.length) q.ts = [k.ts.p.length / 3, ek(new Float32Array(k.ts.p)), ek(n8(k.ts.n)), ek(new Float32Array(k.ts.u)), ek(new Uint8Array(k.ts.k)), ek(new Uint8Array(k.ts.c)), ek(new Int32Array(k.ts.t))]; if (y.uzak && y.uzak[bol]) q.uzak = y.uzak[bol]; yer.push(q); }
  return { bin: Buffer.concat(par), json: { yer, yazi: L.flatMap((y) => y.yazilar || []), su: L.flatMap((y) => y.su || []) } };
}
