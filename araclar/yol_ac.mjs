// Haritada bazi sokaklarin cizgisi binalarin dibinden, bazen icinden gecer. Her sokak bisikletle gecilebilsin diye:
//   1) sokak cizgisi iki yandaki duvarlarin ortasina kaydirilir (kavsaklar bagli kalir),
//   2) cikmaz sokagin bina icinde kalan ucu kesilir,
//   3) yine de sigmayan yerde binadan yer acilir: ya kosesi kirpilir ya da altindan bir gecit acilir.
// 4_sehir.mjs kullanir. binalar: {r: dis halka (alani arti), d: [avlular (alani eksi)], S, x, z}, yollar: {p: [x, z, ...], h, arac}

const kls = (v, a, b) => v < a ? a : v > b ? b : v;
const alan = (r) => { let s = 0; for (let i = 0, n = r.length; i < n; i += 2) { const j = (i + 2) % n; s += r[i] * r[j + 1] - r[j] * r[i + 1]; } return s / 2; };
const icte = (r, x, z) => { let c = false; for (let i = 0, n = r.length, j = n - 2; i < n; j = i, i += 2) if ((r[i + 1] > z) !== (r[j + 1] > z) && x < (r[j] - r[i]) * (z - r[i + 1]) / (r[j + 1] - r[i + 1]) + r[i]) c = !c; return c; };
const ters = (r) => { const o = []; for (let i = r.length - 2; i >= 0; i -= 2) o.push(r[i], r[i + 1]); return o; };

function kesisimAlani(P, C) { // C disbukey, ikisinin de alani arti
  let q = P; for (let i = 0; i < C.length && q.length; i += 2) {
    const j = (i + 2) % C.length, ax = C[i], az = C[i + 1], ex = C[j] - ax, ez = C[j + 1] - az, o = [], s = (k) => ex * (q[k + 1] - az) - ez * (q[k] - ax);
    for (let a = 0; a < q.length; a += 2) { const b = (a + 2) % q.length, u = s(a), v = s(b); if (u >= 0) o.push(q[a], q[a + 1]); if ((u >= 0) !== (v >= 0)) { const t = u / (u - v); o.push(q[a] + (q[b] - q[a]) * t, q[a + 1] + (q[b + 1] - q[a + 1]) * t); } }
    q = o;
  }
  return q.length ? alan(q) : 0;
}
/** P eksi C (Greiner-Hormann): kalan halkalar. Ikisinin de alani arti olmali. C bir bosluk olarak tamamen icerideyse 'delik' doner. */
export function fark(P, C) {
  for (let tur = 0; tur < 6; tur++) {
    const e = tur * .0037, D = tur ? C.map((v, i) => v + e * (i & 1 ? .61 : 1)) : C, son = dene(P, D); if (son) return son;
  }
  return null;
  function dene(P, C) {
    const dug = (r) => { const l = []; for (let i = 0; i < r.length; i += 2) l.push({ x: r[i], z: r[i + 1], a: 0, k: null }); return l; }, A = dug(P), B = dug(C), ka = A.map(() => []), kb = B.map(() => []); let n = 0;
    for (let i = 0; i < A.length; i++) for (let j = 0; j < B.length; j++) {
      const p = A[i], q = A[(i + 1) % A.length], u = B[j], v = B[(j + 1) % B.length], d = (q.x - p.x) * (v.z - u.z) - (q.z - p.z) * (v.x - u.x); if (Math.abs(d) < 1e-9) continue;
      const s = ((u.x - p.x) * (v.z - u.z) - (u.z - p.z) * (v.x - u.x)) / d, t = ((u.x - p.x) * (q.z - p.z) - (u.z - p.z) * (q.x - p.x)) / d;
      if (s < -1e-7 || s > 1 + 1e-7 || t < -1e-7 || t > 1 + 1e-7) continue; if (s < 1e-7 || s > 1 - 1e-7 || t < 1e-7 || t > 1 - 1e-7) return null; // tam kosede: cok az kaydirip yeniden dene
      const x = p.x + (q.x - p.x) * s, z = p.z + (q.z - p.z) * s, a = { x, z, a: s }, b = { x, z, a: t }; a.k = b; b.k = a; ka[i].push(a); kb[j].push(b); n++;
    }
    if (!n) return icte(C, P[0], P[1]) ? [] : icte(P, C[0], C[1]) ? 'delik' : [P];
    const bag = (l, k) => { const o = l.flatMap((v, i) => [v, ...k[i].sort((a, b) => a.a - b.a)]); o.forEach((v, i) => { v.s = o[(i + 1) % o.length]; v.o = o[(i + o.length - 1) % o.length]; }); return o; }, LA = bag(A, ka); bag(B, kb);
    let ic = icte(C, P[0], P[1]); for (const v of LA) if (v.k) { v.cik = ic; ic = !ic; }
    const son = []; for (const b0 of LA) if (b0.k && b0.cik && !b0.g) {
      const r = []; let v = b0, guard = 0; do { v.g = true; r.push(v.x, v.z); for (v = v.s; !v.k; v = v.s) r.push(v.x, v.z); v.g = true; r.push(v.x, v.z); for (v = v.k.o; !v.k; v = v.o) r.push(v.x, v.z); v = v.k; if (++guard > 400) return null; } while (v !== b0);
      son.push(r);
    }
    const S = son.reduce((a, r) => a + alan(r), 0); return Math.abs(S - (alan(P) - kesisimAlani(P, C))) < .05 + alan(P) * 1e-4 ? son : null;
  }
}

export function yolAc(yollar, binalar, kvL, { csr, temizle, log, sabit }) {
  // ---------- duvarlar: 10 m'lik karelerde
  let ne = 0; for (const b of binalar) { ne += b.r.length / 2; for (const h of b.d) ne += h.length / 2; }
  const E = new Float64Array(ne * 4), EB = new Int32Array(ne); ne = 0;
  binalar.forEach((b, bi) => { for (const r of [b.r, ...b.d]) for (let i = 0, n = r.length; i < n; i += 2) { const j = (i + 2) % n; E[ne * 4] = r[i]; E[ne * 4 + 1] = r[i + 1]; E[ne * 4 + 2] = r[j]; E[ne * 4 + 3] = r[j + 1]; EB[ne++] = bi; } });
  const PAY = 2.9, G = csr(10, ne, (i, K) => { const q = i * 4; K[0] = Math.min(E[q], E[q + 2]) - PAY; K[1] = Math.min(E[q + 1], E[q + 3]) - PAY; K[2] = Math.max(E[q], E[q + 2]) + PAY; K[3] = Math.max(E[q + 1], E[q + 3]) + PAY; });
  const kb = binalar.map((b) => { let a = 1e9, c = 1e9, d = -1e9, e = -1e9; for (let i = 0; i < b.r.length; i += 2) { a = Math.min(a, b.r[i]); d = Math.max(d, b.r[i]); c = Math.min(c, b.r[i + 1]); e = Math.max(e, b.r[i + 1]); } return [a, c, d, e]; }), GB = csr(20, binalar.length, (i, K) => { [K[0], K[1], K[2], K[3]] = kb[i]; });
  const icinde = (b, x, z) => { const k = kb[b]; return x >= k[0] && x <= k[2] && z >= k[1] && z <= k[3] && icte(binalar[b].r, x, z) && !binalar[b].d.some((h) => icte(h, x, z)); };
  const binaAl = (x, z) => { const c = GB.al(x, z); if (c >= 0) for (let q = GB.b[c]; q < GB.b[c + 1]; q++) if (icinde(GB.l[q], x, z)) return GB.l[q]; return -1; };
  // bir noktanin cevresindeki binalar: her biri icin en yakin duvar noktasi
  const yb = new Int32Array(64), yd = new Float64Array(64), yx = new Float64Array(64), yz = new Float64Array(64); let yn = 0;
  function yakin(x, z, T) {
    yn = 0; const c = G.al(x, z), T2 = T * T; if (c < 0) return 99; let en = 99;
    for (let q = G.b[c]; q < G.b[c + 1]; q++) {
      const e = G.l[q], o = e * 4, vx = E[o + 2] - E[o], vz = E[o + 3] - E[o + 1], L = vx * vx + vz * vz; let t = L ? ((x - E[o]) * vx + (z - E[o + 1]) * vz) / L : 0; t = t < 0 ? 0 : t > 1 ? 1 : t; const cx = E[o] + vx * t, cz = E[o + 1] + vz * t, d2 = (x - cx) * (x - cx) + (z - cz) * (z - cz); if (d2 >= T2) continue; const d = Math.sqrt(d2); if (d < en) en = d;
      let i = 0; while (i < yn && yb[i] !== EB[e]) i++; if (i === 64) continue; if (i === yn) { yb[yn] = EB[e]; yd[yn++] = 99; } if (d < yd[i]) { yd[i] = d; yx[i] = cx; yz[i] = cz; }
    }
    return en;
  }
  /** en yakin duvara uzaklik (en cok PAY); bina icindeyse eksi */
  const acik = (x, z) => { const d = yakin(x, z, PAY); return binaAl(x, z) >= 0 ? -d : d; };

  // ---------- 1) sokak agi: kavsaklar ortak dugum, duvara yakin kisimlar 3 m'de bir noktali
  const no = new Map(), X = [], Z = [], T = [], K = [], asil = []; const key = (x, z) => Math.round(x * 100) * 1e8 + Math.round(z * 100);
  const dugum = (x, z, t) => { const k = key(x, z); let i = no.get(k); if (i === undefined) { i = X.length; no.set(k, i); X.push(x); Z.push(z); T.push(t); K.push(0); asil.push(1); } else T[i] = Math.max(T[i], t); K[i]++; return i; };
  const yolD = yollar.map((y) => {
    const t = y.alt ? 0 : kls(y.h, 1.25, 2.6) + .2, o = []; // y.alt: tunel, binalarin altindan gecer
    for (let q = 0; q < y.p.length; q += 2) {
      if (q) { const ax = y.p[q - 2], az = y.p[q - 1], dx = y.p[q] - ax, dz = y.p[q + 1] - az, L = Math.hypot(dx, dz), n = Math.ceil(L / 2); let yk = false; for (let i = 0; i <= n && !yk && t; i++) yk = yakin(ax + dx * i / n, az + dz * i / n, t) < 99 || binaAl(ax + dx * i / n, az + dz * i / n) >= 0; if (yk && L > 3.6) { const m = Math.ceil(L / 3); for (let i = 1; i < m; i++) { o.push(X.length); X.push(ax + dx * i / m); Z.push(az + dz * i / m); T.push(t); K.push(1); asil.push(0); } } }
      const d = dugum(y.p[q], y.p[q + 1], t); if (o[o.length - 1] !== d) o.push(d);
    }
    return o;
  });
  const N = X.length, der = new Int32Array(N + 1); for (const o of yolD) for (let i = 1; i < o.length; i++) { der[o[i - 1] + 1]++; der[o[i] + 1]++; } for (let i = 0; i < N; i++) der[i + 1] += der[i];
  const kom = new Int32Array(der[N]), agr = new Float32Array(der[N]), yer = der.slice(0, N); for (const o of yolD) for (let i = 1; i < o.length; i++) { const a = o[i - 1], b = o[i], w = 3 / Math.max(3, Math.hypot(X[a] - X[b], Z[a] - Z[b])); kom[yer[a]] = b; agr[yer[a]++] = w; kom[yer[b]] = a; agr[yer[b]++] = w; }
  // etkin dugumler: duvara yakin olanlar ve 12 komsu otesine kadar cevresi
  let etkin = new Uint8Array(N); for (let i = 0; i < N; i++) if (T[i] && !sabit(X[i], Z[i]) && (yakin(X[i], Z[i], T[i]) < 99 || binaAl(X[i], Z[i]) >= 0)) etkin[i] = 1;
  for (let t = 2; t < 12; t++) for (let i = 0; i < N; i++) if (etkin[i] === t - 1) for (let q = der[i]; q < der[i + 1]; q++) if (!etkin[kom[q]] && !sabit(X[kom[q]], Z[kom[q]])) etkin[kom[q]] = t;
  const L = []; for (let i = 0; i < N; i++) if (etkin[i]) L.push(i); etkin = null;
  let U = new Float64Array(N), W = new Float64Array(N), U2 = new Float64Array(N), W2 = new Float64Array(N);
  for (let tur = 0; tur < 70; tur++) {
    for (const i of L) {
      const x = X[i] + U[i], z = Z[i] + W[i]; let fx = 0, fz = 0; const ic = T[i] ? binaAl(x, z) : -1; if (T[i] && (yakin(x, z, ic >= 0 ? PAY : T[i]) < 99 || ic >= 0)) for (let q = 0; q < yn; q++) {
        const d = Math.max(yd[q], 1e-4), b = yb[q], g = b === ic; if (ic >= 0 && !g) continue; const m = g ? T[i] + d : T[i] - d, s = (g ? -1 : 1) * m / d; fx += (x - yx[q]) * s; fz += (z - yz[q]) * s;
      }
      let sw = 0, su = 0, sv = 0; for (let q = der[i]; q < der[i + 1]; q++) { const w = agr[q], k = kom[q]; sw += w; su += U[k] * w; sv += W[k] * w; }
      const kat = .9, b = 1 + kat * sw + .015; let u = (U[i] + fx * .5 + kat * su) / b, v = (W[i] + fz * .5 + kat * sv) / b; const m = Math.sqrt(u * u + v * v), en = 3.2; if (m > en) { u *= en / m; v *= en / m; } U2[i] = u; W2[i] = v;
    }
    [U, U2, W, W2] = [U2, U, W2, W];
  }
  let kay = 0, enk = 0, kaySay = 0; for (const i of L) { const m = Math.hypot(U[i], W[i]); if (m > .05) { kay += m; kaySay++; } enk = Math.max(enk, m); }
  for (let i = 0; i < kvL.length; i += 2) { const k = no.get(key(kvL[i], kvL[i + 1])); if (k !== undefined) { kvL[i] += U[k]; kvL[i + 1] += W[k]; } }
  for (let i = 0; i < N; i++) { X[i] += U[i]; Z[i] += W[i]; }
  yollar.forEach((y, yi) => { // yeni cizgi: ayni dogrudaki ara noktalar atilir
    const o = yolD[yi], p = [X[o[0]], Z[o[0]]]; let a = 0;
    for (let i = 1; i < o.length; i++) { // a ile i+1 arasindaki atlanan noktalar dogrudan sapiyorsa i'yi yaz
      if (i < o.length - 1 && !asil[o[i]]) { const ax = X[o[a]], az = Z[o[a]], bx = X[o[i + 1]], bz = Z[o[i + 1]], D = Math.hypot(bx - ax, bz - az) || 1; let s = 0; for (let k = a + 1; k <= i; k++) s = Math.max(s, Math.abs((X[o[k]] - ax) * (bz - az) - (Z[o[k]] - az) * (bx - ax)) / D); if (s < .05) continue; }
      p.push(X[o[i]], Z[o[i]]); a = i;
    }
    y.p = p; y.uc = [K[o[0]] === 1, K[o[o.length - 1]] === 1]; // baska yola baglanmayan uclar
  });
  log(`sokak kaydirma: ${N} nokta, ${L.length} etkin, kayan ${kaySay}, ortalama ${(kay / Math.max(1, kaySay)).toFixed(2)} m, en cok ${enk.toFixed(2)} m`);

  // ---------- 2) cikmaz sokagin bina icinde kalan ucu
  let kesik = 0, kesM = 0, silinen = 0;
  for (const y of yollar) for (const ucu of [0, 1]) if (y.uc[ucu] && y.p.length && !y.alt) {
    const p = ucu ? ters(y.p) : y.p, S = []; let s = 0; for (let i = 0; i + 3 < p.length; i += 2) { const L = Math.hypot(p[i + 2] - p[i], p[i + 3] - p[i + 1]), n = Math.max(1, Math.ceil(L / .4)); for (let q = 0; q < n; q++) S.push([p[i] + (p[i + 2] - p[i]) * q / n, p[i + 1] + (p[i + 3] - p[i + 1]) * q / n, i, s + L * q / n]); s += L; }
    let k = 0; while (k < S.length && acik(S[k][0], S[k][1]) < .75) k++; if (!k || sabit(p[0], p[1])) continue;
    if (k >= S.length) { if (y.uc[1 - ucu] || s < 12) { y.p = []; silinen++; kesM += s; } continue; } // bastan sona bina icinde
    kesik++; kesM += S[k][3]; const v = [S[k][0], S[k][1], ...p.slice(S[k][2] + 2)]; y.p = ucu ? ters(v) : v;
  }
  for (let i = yollar.length - 1; i >= 0; i--) if (yollar[i].p.length < 4) yollar.splice(i, 1);

  // ---------- 3) yine de sigmayan yerler: binadan yer ac
  const is = new Map(); for (const y of yollar) {
    if (y.alt) continue;
    const w = y.arac ? 1.25 : .95, en = y.arac ? .85 : .7;
    for (let i = 0; i + 3 < y.p.length; i += 2) { const ax = y.p[i], az = y.p[i + 1], dx = y.p[i + 2] - ax, dz = y.p[i + 3] - az, L = Math.hypot(dx, dz), n = Math.max(1, Math.ceil(L / .5)), var_ = new Set(); if (L < .02) continue;
      for (let q = 0; q <= n; q++) { const x = ax + dx * q / n, z = az + dz * q / n; if (sabit(x, z)) continue; const ic = binaAl(x, z); if (ic >= 0) var_.add(ic); yakin(x, z, en); for (let k = 0; k < yn; k++) var_.add(yb[k]); }
      for (const b of var_) { if (!is.has(b)) is.set(b, []); const tx = dx / L, tz = dz / L, e = .45; is.get(b).push([[ax - tx * e, az - tz * e, ax + dx + tx * e, az + dz + tz * e], w, y]); } }
  }
  const say = { kirpilan: 0, gecit: 0, yok: 0, olmadi: 0, delik: 0 }, ornek = [], dikd = ([a, b, c, d], w) => { const L = Math.hypot(c - a, d - b), nx = -(d - b) / L * w, nz = (c - a) / L * w; const r = [a - nx, b - nz, c - nx, d - nz, c + nx, d + nz, a + nx, b + nz]; return alan(r) > 0 ? r : ters(r); };
  for (const [bi, l] of is) {
    const b = binalar[bi], S0 = alan(b.r); let P = null;
    for (const genis of [false, true]) { let par = [b.r], bek = l.map(([s, w, y]) => dikd(s, genis && y.ana ? Math.max(w, Math.min(y.h + .3, 6)) : w)), sorun = false; // ana yolun ustundeki binada gecit yol kadar genis
    for (let tur = 0; tur < 3 && bek.length; tur++) { const kal = []; for (const C of bek) { const y = []; let d = false; for (const p of par) { const f = fark(p, C); if (f === null) { sorun = true; y.push(p); } else if (f === 'delik') { d = true; y.push(p); } else y.push(...f); } par = y; if (d) kal.push(C); } if (kal.length === bek.length) { say.delik++; break; } bek = kal; }
    if (sorun) say.olmadi++;
    // avlular: gecide degen avlu parcadan cikarilir, digerleri kendi parcasinda kalir
    const av = new Map(); for (const h of b.d) { const H = ters(h), y = []; for (const p of par) { const f = fark(p, H); if (f === 'delik') { if (!av.has(p)) av.set(p, []); av.get(p).push(h); y.push(p); } else if (f === null) y.push(p); else { for (const q of f) if (q !== p && av.has(p)) av.set(q, av.get(p)); y.push(...f); } } par = y; }
    P = par.map((p) => ({ d: av.get(p) || [], r: temizle(p, 1) })).filter((p) => p.r && alan(p.r) > 6 && alan(p.r) / cevre(p.r) > .45).sort((a, c) => alan(c.r) - alan(a.r)); if (P.length < 2 || S0 < 60 || !l.some(([, , y]) => y.ana)) break; }
    if (!P.length) { b.sil = true; say.yok++; ornek.push(['yok', bi, S0]); continue; }
    if (P.length === 1 || S0 < 60) { b.r = P[0].r; b.d = P[0].d; b.yeni = true; say.kirpilan++; ornek.push(['kirpilan', bi, S0]); }
    else { b.alt = P; b.yolu = l.map(([s]) => s); say.gecit++; ornek.push(['gecit', bi, S0]); } // alt kat parcalara ayrilir, ust katlar yolun ustunde kalir
  }
  log(`cikmaz uc kesilen ${kesik} (${kesM.toFixed(0)} m), silinen yol ${silinen}; yer acilan bina ${is.size}: ${JSON.stringify(say)}`);
  return { ornek };
}
const cevre = (r) => { let s = 0; for (let i = 0; i < r.length; i += 2) { const j = (i + 2) % r.length; s += Math.hypot(r[j] - r[i], r[j + 1] - r[i + 1]); } return s; };
