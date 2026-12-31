// Binalarin parselleri. Her apartmanin cevresi duz cizgilerle sinirlanir: komsu binayla arasinin tam ortasi, kaldirimin ic kenari, acik yanda bina boyuna gore bir pay.
// Cikan parsele sinir duvari, on korkuluk ve kapisi, bahce zemini (5_zemin.py: c_parsel.*), agac, cali, avluya cekilmis araba; sitelerde oyun alani ve kamelya konur.
// Haritada parsel sinirlari ve bahce turu yazmaz: ikisi de TAHMIN (bina konumlari, yollar ve kaldirimlar gercek).
import fs from 'node:fs'; import path from 'node:path';
// c_parsel kayitlari: 1 yesil cokgen (binaya 1 m'den cok yaklasmaz), 2 yesili kesen yol; 45 ve ustu parselin doseme kodu (zemin.gdshader ile ayni, her turun 7 tonu var)
export const KOD = { yesil: 1, yol: 2, parke: 50, beton: 57, karo: 64, toprak: 71, arsa: 78 };

export function parselKur(B, { bG, segG, sx, sH, sA, sK, doe, alan, segU, kls, kutu, uygun, log }) {
  const t0 = Date.now(), O = new Array(B.length), P = new Array(B.length).fill(null); let adet = 0;
  const ob = (b) => O[b.i] ||= (() => { const d = doe(b.r) || { x: b.x, z: b.z, dx: 1, dz: 0, a: 4, b: 4 }, u = d.x * d.dx + d.z * d.dz, v = -d.x * d.dz + d.z * d.dx; return { dx: d.dx, dz: d.dz, u0: u - d.a / 2, u1: u + d.a / 2, v0: v - d.b / 2, v1: v + d.b / 2 }; })();
  const iz = (o, r) => { let a = 1e9, b = -1e9, c = 1e9, d = -1e9; for (let k = 0; k < r.length; k += 2) { const u = r[k] * o.dx + r[k + 1] * o.dz, v = -r[k] * o.dz + r[k + 1] * o.dx; if (u < a) a = u; if (u > b) b = u; if (v < c) c = v; if (v > d) d = v; } return [a, b, c, d]; };
  // iki binanin arasindan gecen dogru (A'dan C'ye bakan birim yon, orta yeri, aralik): ikisinin eksenlerinden araligi en genis gosteren. Iki bina icin de ayni cikar
  const ayir = (A, C) => {
    let en = -1e9, R = null;
    for (const [o, r, s] of [[ob(A), C.r, 1], [ob(C), A.r, -1]]) {
      const [a, b, c, d] = iz(o, r);
      for (const [g, nx, nz, m] of [[a - o.u1, o.dx, o.dz, (a + o.u1) / 2], [o.u0 - b, -o.dx, -o.dz, -(o.u0 + b) / 2], [c - o.v1, -o.dz, o.dx, (c + o.v1) / 2], [o.v0 - d, o.dz, -o.dx, -(o.v0 + d) / 2]])
        if (g > en + (s < 0 ? .05 : 0)) { en = g; R = s > 0 ? [nx, nz, m, g] : [-nx, -nz, -m, g]; }
    }
    return R;
  };
  // cokgen koseleri [x, z, o koseden baslayan kenarin etiketi]; n.p <= c yarisi kalir
  const kes = (Q, nx, nz, c, et) => {
    const S = []; let deg = false;
    for (let i = 0; i < Q.length; i++) {
      const a = Q[i], b = Q[(i + 1) % Q.length], da = nx * a[0] + nz * a[1] - c, db = nx * b[0] + nz * b[1] - c, X = () => { const t = da / (da - db); return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]; };
      if (da <= 0) { S.push(a); if (db > 0) { S.push([...X(), et]); deg = true; } } else if (db <= 0) { S.push([...X(), a[2]]); deg = true; }
    }
    if (!deg && S.length === Q.length) return Q; const T = S.filter((a, i) => { const b = S[(i + 1) % S.length]; return Math.hypot(a[0] - b[0], a[1] - b[1]) > .04; }); return T.length > 2 ? T : null;
  };
  const icinde = (Q, x, z) => { for (let i = 0; i < Q.length; i++) { const a = Q[i], b = Q[(i + 1) % Q.length]; if ((b[0] - a[0]) * (z - a[1]) - (b[1] - a[1]) * (x - a[0]) < 0) return false; } return true; };
  const segUzak = (Q, ax, az, bx, bz) => { if (icinde(Q, ax, az) || icinde(Q, bx, bz)) return 0; let m = 1e9; for (let i = 0; i < Q.length; i++) { const a = Q[i], b = Q[(i + 1) % Q.length]; m = Math.min(m, segU(a[0], a[1], ax, az, bx, bz), segU(ax, az, a[0], a[1], b[0], b[1]), segU(bx, bz, a[0], a[1], b[0], b[1]));
    const o1 = (bx - ax) * (a[1] - az) - (bz - az) * (a[0] - ax), o2 = (bx - ax) * (b[1] - az) - (bz - az) * (b[0] - ax), o3 = (b[0] - a[0]) * (az - a[1]) - (b[1] - a[1]) * (ax - a[0]), o4 = (b[0] - a[0]) * (bz - a[1]) - (b[1] - a[1]) * (bx - a[0]); if (o1 * o2 < 0 && o3 * o4 < 0) return 0; } return m; };
  const gor = new Int32Array(B.length).fill(-1), gorS = new Int32Array(sH.length).fill(-1);
  for (const b of B) {
    if (!uygun(b)) continue; const o = ob(b), site = b.kume || b.kat > 9, E = kls(4.5 + b.kat * .55 + Math.sqrt(b.S) * .10, 6, site ? 19 : 12);
    let Q = [[o.u0 - E, o.v0 - E], [o.u1 + E, o.v0 - E], [o.u1 + E, o.v1 + E], [o.u0 - E, o.v1 + E]].map(([u, v]) => [u * o.dx - v * o.dz, u * o.dz + v * o.dx, -1]);
    let x0 = 1e9, z0 = 1e9, x1 = -1e9, z1 = -1e9; for (const q of Q) { x0 = Math.min(x0, q[0]); x1 = Math.max(x1, q[0]); z0 = Math.min(z0, q[1]); z1 = Math.max(z1, q[1]); }
    const H = (g, f) => { const i0 = Math.max(0, Math.floor((x0 - g.ux) / g.h)), i1 = Math.min(g.n - 1, Math.floor((x1 - g.ux) / g.h)), j0 = Math.max(0, Math.floor((z0 - g.uz) / g.h)), j1 = Math.min(g.n - 1, Math.floor((z1 - g.uz) / g.h)); for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) { const c = j * g.n + i; for (let q = g.b[c]; q < g.b[c + 1]; q++) f(g.l[q]); } };
    H(bG, (e) => {
      if (gor[e] === b.i || !Q) return; gor[e] = b.i; const a = B[e]; if (a === b || a.S < 24 || a.k[0] > x1 || a.k[2] < x0 || a.k[1] > z1 || a.k[3] < z0) return;
      const l = b.i < e ? ayir(b, a) : ayir(a, b); if (!l || l[3] < -.5) return; const s = b.i < e ? 1 : -1; Q = kes(Q, s * l[0], s * l[1], s * l[2], e) || Q;
    });
    const Y = []; H(segG, (s) => { // yakin yol parcalari: binaya en yakinindan baslayarak
      if (gorS[s] === b.i || sK[s] === 4 || sK[s] === 2) return; gorS[s] = b.i; const q = s * 4, ax = sx[q], az = sx[q + 1], bx = sx[q + 2], bz = sx[q + 3]; let d = 1e9, px = 0, pz = 0, bxx = 0, bzz = 0;
      const dene = (x, z, X, Z) => { const e = Math.hypot(x - X, z - Z); if (e < d) { d = e; px = x; pz = z; bxx = X; bzz = Z; } }, ay = (x, z, a, c, e, f) => { const vx = e - a, vz = f - c, L = vx * vx + vz * vz, t = L ? kls(((x - a) * vx + (z - c) * vz) / L, 0, 1) : 0; return [a + vx * t, c + vz * t]; };
      for (let i = 0; i < b.r.length; i += 2) { const j = (i + 2) % b.r.length; dene(...ay(b.r[i], b.r[i + 1], ax, az, bx, bz), b.r[i], b.r[i + 1]); for (const [x, z] of [[ax, az], [bx, bz]]) { const g = ay(x, z, b.r[i], b.r[i + 1], b.r[j], b.r[j + 1]); dene(x, z, ...g); } }
      if (d - sH[s] < E + 4) Y.push([d - sH[s], s, px, pz, bxx, bzz, d]);
    }); Y.sort((p, q) => p[0] - q[0]);
    for (const [bo, s, px, pz, X, Z, d] of Y) {
      if (bo < .05) continue; const q = s * 4, ax = sx[q], az = sx[q + 1], bx = sx[q + 2], bz = sx[q + 3], w = sH[s], kw = Math.min(sA[s] ? (w > 2.9 ? 3.2 : w > 2.2 ? 2.6 : 1.9) : .7, Math.max(.04, bo - .25)); if (segUzak(Q, ax, az, bx, bz) > w + kw - .03) continue;
      const L = Math.hypot(bx - ax, bz - az); let ok = false; if (L > .5) { let nx = -(bz - az) / L, nz = (bx - ax) / L; let c = nx * ax + nz * az; if (nx * b.x + nz * b.z < c) { nx = -nx; nz = -nz; c = -c; } let m = 1e9; for (let i = 0; i < b.r.length; i += 2) m = Math.min(m, nx * b.r[i] + nz * b.r[i + 1] - c); if (m >= w + kw - .06) { Q = kes(Q, -nx, -nz, -(c + w + kw), -2 - s) || Q; ok = true; } }
      if (!ok && d > .3) { const nx = (X - px) / d, nz = (Z - pz) / d, c = nx * px + nz * pz + w + kw; let m = 1e9; for (let i = 0; i < b.r.length; i += 2) m = Math.min(m, nx * b.r[i] + nz * b.r[i + 1] - c); if (m > -.6) Q = kes(Q, -nx, -nz, -c, -2 - s) || Q; }
    }
    const S = alan(Q.flatMap((q) => [q[0], q[1]])); if (S < b.S * 1.04 + 4) continue; P[b.i] = { b, Q, S }; adet++;
  }
  // (x, z) hangi parselde
  const hc = new Map(), K = 24, kn = (i, j) => (i + 4096) * 8192 + j + 4096;
  for (const p of P) if (p) { let x0 = 1e9, z0 = 1e9, x1 = -1e9, z1 = -1e9; for (const q of p.Q) { x0 = Math.min(x0, q[0]); x1 = Math.max(x1, q[0]); z0 = Math.min(z0, q[1]); z1 = Math.max(z1, q[1]); } for (let i = Math.floor(x0 / K); i <= Math.floor(x1 / K); i++) for (let j = Math.floor(z0 / K); j <= Math.floor(z1 / K); j++) { const k = kn(i, j), L = hc.get(k); if (L) L.push(p); else hc.set(k, [p]); } }
  P.al = (x, z) => { for (const p of hc.get(kn(Math.floor(x / K), Math.floor(z / K))) || []) if (icinde(p.Q, x, z)) return p; return null; };
  log(`parsel: ${adet} bina, ${((Date.now() - t0) / 1000).toFixed(1)} sn`); return P;
}

// Parsellerin esyasi ve zemini. D: 4_sehir.mjs'nin yardimcilari
const OYR = [[.80, .16, .12], [.12, .38, .72], [.92, .62, .08], [.16, .52, .26]];
export function parselYap(P, D) {
  const { B, kenarlar, girisDuvari, girisYeri, yolD, duvarD, yuk, icinde, avluda, yesilde, suda, yapida, tramD, agYakin, agEkle, koy, agac, yonAci, bahceD, rng, kls, arabaTur, sec, saha, cizgi, V, log } = D, t0 = Date.now();
  const F = [], I = [], say = { parsel: 0, duvar: 0, korkuluk: 0, agac: 0, cali: 0, araba: 0, otopark: 0, oyun: 0 }, yaz = (Q, kod) => { if (!Q || Q.length < 3) return null; I.push(F.length / 2, Q.length, kod, 0); for (const q of Q) F.push(q[0], q[1]); return Q; };
  const ic = (Q, x, z, pay = 0) => { for (let i = 0; i < Q.length; i++) { const a = Q[i], b = Q[(i + 1) % Q.length], L = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1; if (((b[0] - a[0]) * (z - a[1]) - (b[1] - a[1]) * (x - a[0])) / L < pay) return false; } return true; };
  const kirp = (Q, nx, nz, c) => { if (!Q) return null; const S = []; for (let i = 0; i < Q.length; i++) { const a = Q[i], b = Q[(i + 1) % Q.length], da = nx * a[0] + nz * a[1] - c, db = nx * b[0] + nz * b[1] - c; if (da <= 0) S.push(a); if (da * db < 0) { const t = da / (da - db); S.push([a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]); } } return S.length > 2 ? S : null; }; // n.p <= c yarisi
  const kes2 = (Q, A) => { for (let i = 0; i < Q.length && A; i++) { const a = Q[i], b = Q[(i + 1) % Q.length], L = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1, nx = (b[1] - a[1]) / L, nz = -(b[0] - a[0]) / L; A = kirp(A, nx, nz, nx * a[0] + nz * a[1]); } return A; }; // A'nin Q icinde kalani
  const bosta = (x, z, d = .35) => duvarD(x, z) > d && icinde(x, z, 30) && !yesilde(x, z) && !avluda(x, z) && !yapida(x, z, .5) && tramD(x, z) > 4.5 && !suda(x, z);
  const duzMu = (ax, az, bx, bz) => { const a = yuk(ax, az), b = yuk(bx, bz), m = yuk((ax + bx) / 2, (az + bz) / 2); return Math.abs(a - b) < .34 && Math.abs(m - (a + b) / 2) < .13; };
  // a'dan b'ye duvar: yuksek sivali duvar (cduvar) uzun, korkuluklu alcak duvar (bahce) 2.5 m'lik parcalarla. bos: kapi araliklari [u0, u1]
  const hat = (ax, az, bx, bz, tip, by, rk, bos, sart) => {
    const L = Math.hypot(bx - ax, bz - az); if (L < 1.2) return; const tx = (bx - ax) / L, tz = (bz - az) / L, yk = tip >= .45 && tip < .7, n = Math.max(1, Math.round(L / 1.25)), w = L / n, ol = new Uint8Array(n), pt = (k) => [ax + tx * k * w, az + tz * k * w];
    for (let q = 0; q < n; q++) { const u = (q + .5) * w, x = ax + tx * u, z = az + tz * u; ol[q] = !bos.some(([a, b]) => u + w * .5 > a && u - w * .5 < b) && yolD(x, z) > .3 && (!sart || sart(x, z)) && !agYakin(x, z, .55) && bosta(x, z) ? 1 : 0; }
    for (let q = 0; q < n;) {
      if (!ol[q]) { q++; continue; } const mx = yk ? 6 : 2; let e = q + 1; while (e < n && ol[e] && e - q < mx) e++; while (e - q > 1 && !duzMu(...pt(q), ...pt(e))) e--;
      if (e - q === 1 && !ol[q - 1] && !ol[q + 1]) { q = e; continue; } // tek basina duran kirik parca olmasin
      const [x0, z0] = pt(q), [x1, z1] = pt(e), g = Math.min(yuk(x0, z0), yuk(x1, z1)); koy(yk ? 'cduvar' : 'bahce', (x0 + x1) / 2, g + (yk ? .02 : .08), (z0 + z1) / 2, yonAci(-tz, tx), (e - q) * w + .03, yk ? by : 1, 1, rk[0] / 255, rk[1] / 255, rk[2] / 255, tip); bahceD.ek(x0, z0, x1, z1); say[yk ? 'duvar' : 'korkuluk']++; q = e;
    }
  };
  const kumeP = new Map(), GRI = [[198, 192, 180], [184, 180, 172], [206, 196, 176], [172, 168, 160]];
  for (const p of P) {
    if (!p || (sec && !sec(p.b.x, p.b.z))) continue; const { b, Q } = p, N = Q.length, R = rng(Math.floor(b.x * 17 + b.z * 41) ^ 90211), kR = b.kume ? rng(b.kume * 7919 + 13) : R, u = kR(), u2 = kR(), u3 = kR(), kat = b.kat, acik = p.S - b.S, site = !!b.kume && acik > 160 || kat > 9 || (kat > 6 && p.S > b.S * 3.2);
    // zemin: 0 kilitli parke, 1 beton, 2 cim (bina dibi ve yollari parke), 3 toprak bahce, 4 karo
    const tur = kat < 3 ? (u < .34 && !b.duk ? 3 : u < .62 ? 1 : u < .80 ? 4 : 0) : site ? (u < .74 ? 2 : 0) : u < .16 ? 2 : u < .60 ? 0 : u < .82 ? 1 : u < .93 || b.duk ? 4 : 3; p.tur = tur; p.site = site; say.parsel++;
    yaz(Q, [KOD.parke, KOD.beton, KOD.parke, KOD.toprak, KOD.karo][tur] + Math.floor(u2 * 7));
    const kenar = kenarlar(b), gk = girisDuvari(kenar), DK = (b.duk || []).map((i) => kenar[i]).filter(Boolean), onde = (x, z) => DK.some((k) => (x - k.mx) * k.nx + (z - k.mz) * k.nz > .25), yolK = (l) => l <= -2;
    // kenarlar: birim yon, iceri bakan dik, binaya uzaklik
    const K = Q.map((a, i) => { const c = Q[(i + 1) % N], L = Math.hypot(c[0] - a[0], c[1] - a[1]) || 1, tx = (c[0] - a[0]) / L, tz = (c[1] - a[1]) / L, nx = -tz, nz = tx, c0 = nx * a[0] + nz * a[1]; let d = 1e9; for (let q = 0; q < b.r.length; q += 2) d = Math.min(d, nx * b.r[q] + nz * b.r[q + 1] - c0); const o = a[2] >= 0 ? B[a[2]] : null; return { a, c, L, tx, tz, nx, nz, c0, d, l: a[2], yol: yolK(a[2]), ayni: !!(o && b.kume && o.kume === b.kume), kom: o }; });
    const Y = [], G = [], yesil = (A) => { if (A && (A = yaz(A, KOD.yesil))) Y.push(A); }, kes = (A) => { if (A && (A = kes2(Q, A)) && (A = yaz(A, KOD.yol))) G.push(A); }, serit = (k, d0, d1) => kirp(kirp(Q, k.nx, k.nz, k.c0 + d1), -k.nx, -k.nz, -(k.c0 + d0)), cimde = (x, z, m = .2) => Y.some((A) => ic(A, x, z, m)) && !G.some((A) => ic(A, x, z, -.25));
    const dikd = (x, z, nx, nz, g0, g1, e0, e1) => { const tx = nz, tz = -nx, A = [[g0, e0], [g1, e0], [g1, e1], [g0, e1]].map(([s, e]) => [x + tx * s + nx * e, z + tz * s + nz * e]); return (A[1][0] - A[0][0]) * (A[2][1] - A[1][1]) - (A[1][1] - A[0][1]) * (A[2][0] - A[1][0]) < 0 ? A.reverse() : A; };
    // site otoparki: sokak boyunca, duvarsiz, dik park yerleri
    let ot = null; if (site && acik > 300) { let m = 12.5; K.forEach((k, i) => { if (k.yol && k.L > m && k.d > 8.4) { m = k.L; ot = { i, k }; } }); if (ot) { const n = Math.min(12, Math.floor((ot.k.L - 3.4) / 2.55)); ot.n = n; ot.s0 = (ot.k.L - n * 2.55) * (.15 + u3 * .7); ot.s1 = ot.s0 + n * 2.55; } }
    // yesil: site cimi, on bahce, yan ve arka seritler
    if (tur === 2) { let A = Q; for (const k of K) if (!k.ayni) A = kirp(A, -k.nx, -k.nz, -(k.c0 + .1)); yesil(A); }
    else if (tur !== 3 && kat > 2) for (const k of K) {
      if (k.ayni || k.L < 3) continue; const once = k.yol && !DK.length;
      if (k.yol) { if (!DK.some((e) => -(e.nx * k.nx + e.nz * k.nz) > .5) && k.d > 2.3 && u3 < .84) yesil(serit(k, .1, k.d - .85)); } else if (k.d > 2.9 && R() < (tur === 0 ? .62 : .34)) yesil(serit(k, .1, k.d > 6 ? 1.9 : 1.05));
    }
    if (ot) kes(dikd(ot.k.a[0] + ot.k.tx * (ot.s0 + ot.s1) / 2, ot.k.a[1] + ot.k.tz * (ot.s0 + ot.s1) / 2, ot.k.nx, ot.k.nz, -(ot.s1 - ot.s0) / 2 - .15, (ot.s1 - ot.s0) / 2 + .15, -.6, 5.35));
    for (const k of DK) kes(dikd(k.mx, k.mz, k.nx, k.nz, -k.L / 2 - .4, k.L / 2 + .4, -.2, 18));
    // kapidan sokaga yol
    let kapi = null; if (gk >= 0) { const k = kenar[gk], nb = Math.max(1, Math.round(k.L / b.bayH)), gi = girisYeri(b, (b.duk || []).includes(gk), nb); if (gi >= 0) { const t = (gi + .5) * k.L / nb, x = k.ax + k.nz * t, z = k.az - k.nx * t; let e = 0; while (e < 30 && ic(Q, x + k.nx * (e + .5), z + k.nz * (e + .5))) e += .5; kapi = { x, z, nx: k.nx, nz: k.nz, e }; if (e > .6) kes(dikd(x, z, k.nx, k.nz, -.85, .85, -.2, e + .8)); } }
    const yolda = (x, z, m = 1.7) => { if (!kapi) return false; const dx = x - kapi.x, dz = z - kapi.z; return dx * kapi.nx + dz * kapi.nz > 0 && Math.abs(dx * kapi.nz - dz * kapi.nx) < m; };
    // sinir duvarlari ve kapilar
    const rk = R() < .6 ? b.renk : GRI[Math.floor(R() * 4)], tipOn = u2 < .62 ? u2 * .7 : .71 + (u2 - .62) * .7, onYok = u3 > (kat < 3 ? .70 : .88), garaj = !site && acik > 80 && (tur === 0 || tur === 1 || tur === 4); let gj = null;
    if (garaj) { let m = 0; for (const k of K) if (k.yol && k.L > 9.5) { const sol = K[(K.indexOf(k) + N - 1) % N], sag = K[(K.indexOf(k) + 1) % N]; for (const [y, s] of [[sol, 2.05], [sag, k.L - 2.05]]) if (!y.ayni && y.d > 2.7 && y.d > m && !yolda(k.a[0] + k.tx * s, k.a[1] + k.tz * s, 2.9)) { m = y.d; gj = { k, s }; } } if (gj) { gj.x = gj.k.a[0] + gj.k.tx * gj.s; gj.z = gj.k.a[1] + gj.k.tz * gj.s; kes(dikd(gj.x, gj.z, gj.k.nx, gj.k.nz, -1.7, 1.7, -.6, gj.k.d + 7)); } }
    for (const k of K) {
      if (k.L < 1.5 || k.ayni) continue; const [ax, az] = k.a, [bx, bz] = k.c, sart = DK.length ? (x, z) => !onde(x, z) : null;
      if (k.yol) { // sokak yani
        if (onYok) continue; const bos = []; if (kapi && kapi.e < 29.5) { const X = kapi.x + kapi.nx * kapi.e, Z = kapi.z + kapi.nz * kapi.e, us = (X - ax) * k.tx + (Z - az) * k.tz; if (Math.abs((X - ax) * k.nx + (Z - az) * k.nz) < 1.6 && us > -1 && us < k.L + 1) bos.push([us - .95, us + .95]); }
        if (gj && gj.k === k) bos.push([gj.s - 1.72, gj.s + 1.72]); if (ot && ot.k === k) bos.push([ot.s0 - .3, ot.s1 + .3]); hat(ax, az, bx, bz, tipOn, 1, rk, bos, sart);
      } else {
        if (k.kom && P[k.l] && k.l < b.i && (!sec || sec(k.kom.x, k.kom.z))) continue; const v = R(), t2 = R(), by = 1.15 + R() * .8, r2 = R() < .45 ? rk : GRI[Math.floor(R() * 4)]; if (v < .08) continue; // ortak duvari kucuk numarali bina diker
        hat(ax, az, bx, bz, v < (site ? .55 : .26) ? (t2 < .5 ? t2 * .85 : .71 + (t2 - .5) * .5) : .46 + t2 * .23, by, r2, [], sart);
      }
    }
    // agac ve cali: yesil seritlerde; dosemede yalniz cukurlu agac
    let ag = 0, ca = 0; const agM = site ? 6 : 4, caM = site ? 9 : 7, tr = [0, 5, 4, 1, 3, 2][Math.floor(kR() * 5.5)], cit = u3 < .24;
    for (const k of K) {
      if (k.L < 4 || k.ayni) continue; const pt = (s, e) => [k.a[0] + k.tx * s + k.nx * e, k.a[1] + k.tz * s + k.nz * e];
      for (let s = 1.6 + R() * 2.6; s < k.L - 1.4 && ag < agM; s += site ? 5 + R() * 4 : 4.2 + R() * 4.5) { const e = 1.25 + R() * .9, v = R(), [x, z] = pt(s, e), cm = cimde(x, z, .3); if (v > (cm ? .72 : tur === 3 ? .6 : .10) || !ic(Q, x, z, .6) || onde(x, z) || yolda(x, z) || yolD(x, z) < 1.2 || (gj && Math.hypot(x - gj.x, z - gj.z) < 4.2) || (ot && ot.k === k && s > ot.s0 - 1 && s < ot.s1 + 1) || !bosta(x, z, 2.3)) continue; if (agac(x, z, R() < .7 ? tr : [0, 5, 4, 2, 3][Math.floor(R() * 5)], .48 + R() * .28, R, 3.4, cm || tur === 3 ? null : yonAci(k.tx, k.tz))) { ag++; say.agac++; } }
      for (let s = .9 + R() * 1.4; s < k.L - .7 && ca < caM; s += cit && k.yol ? .95 : 1.9 + R() * 2.8) { const e = .62 + R() * (cit ? .05 : .3), [x, z] = pt(s, e); if (R() > (cit && k.yol ? .95 : .55) || !(cimde(x, z, .05) || tur === 3) || !ic(Q, x, z, .4) || onde(x, z) || yolda(x, z, 1.4) || yolD(x, z) < .9 || agYakin(x, z, .8) || (gj && Math.hypot(x - gj.x, z - gj.z) < 3) || (ot && ot.k === k && s > ot.s0 - .8 && s < ot.s1 + .8) || !bosta(x, z, 1.0)) continue;
        const q = cit && k.yol ? .78 + R() * .1 : .62 + R() * .55, y = R(); koy('calilik', x, yuk(x, z) - .05, z, R() * 6.28, q, q * (.85 + R() * .4), q, ...(y < .55 ? [1, 1, 1] : y < .8 ? [.84, .98, .86] : [1.16, 1.10, .74]), R() * .98); agEkle(x, z); ca++; say.cali++; }
    }
    // avluya cekilmis arabalar: komsu sinirina kosut
    if (gj) { let n = 0; const mx = 1 + Math.floor(R() * 2.6); for (const k of K) { if (k.yol || k.ayni || k.L < 7 || k.d < 3.1) continue; const e = 1.40; for (let s = 3.4; s < k.L - 3 && n < mx; s += 5.3 + R() * .8) { if (R() > .6) continue; const x = k.a[0] + k.tx * s + k.nx * e, z = k.a[1] + k.tz * s + k.nz * e; if ([-2.1, 0, 2.1].some((q) => { const X = x + k.tx * q, Z = z + k.tz * q; return !ic(Q, X, Z, .9) || onde(X, Z) || cimde(X, Z, -.6) || yolda(X, Z, 1.9) || yolD(X, Z) < 1.6 || agYakin(X, Z, 1.6) || !bosta(X, Z, 1.3); })) continue; const f = R() < .5 ? 1 : -1; koy('araba' + arabaTur(R()), x, yuk(x, z), z, yonAci(k.tx * f, k.tz * f) + (R() - .5) * .05, 1, 1, 1, R(), R(), R(), 2 + R() * .98); for (const q of [-1.6, 0, 1.6]) agEkle(x + k.tx * q, z + k.tz * q); n++; say.araba++; } } }
    if (ot) { const { k } = ot, pt = (s, e) => [k.a[0] + k.tx * s + k.nx * e, k.a[1] + k.tz * s + k.nz * e]; for (let q = 0; q <= ot.n; q++) { const s = ot.s0 + q * 2.55, [ax, az] = pt(s, .2), [bx, bz] = pt(s, 5.1); if (!yolda(ax, az, 1.2) && bosta(ax, az, .6) && bosta(bx, bz, .6)) cizgi.push([ax, az, bx, bz, .10]); if (q === ot.n || R() > .60) continue; const [x, z] = pt(s + 1.275, 2.75); if ([.6, 2.7, 4.9].some((e) => { const [X, Z] = pt(s + 1.275, e); return yolda(X, Z, 2.1) || agYakin(X, Z, 1.4) || !bosta(X, Z, 1.3); })) continue; const f = R() < .7 ? 1 : -1; koy('araba' + arabaTur(R()), x, yuk(x, z), z, yonAci(k.nx * f, k.nz * f) + (R() - .5) * .05, 1, 1, 1, R(), R(), R(), 2 + R() * .98); for (const e of [1.2, 2.7, 4.2]) agEkle(...pt(s + 1.275, e)); say.otopark++; } }
    if (b.kume && site) (kumeP.get(b.kume) || kumeP.set(b.kume, []).get(b.kume)).push(p);
  }
  // sitelerin ortak bahcesi: oyun alani, kamelya ve banklar, binalardan en uzak yerde
  for (const [k, L] of kumeP) {
    if (L.length < 3) continue; const R = rng(k * 131 + 7), A = [];
    for (const p of L) { let x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9; for (const q of p.Q) { x0 = Math.min(x0, q[0]); x1 = Math.max(x1, q[0]); z0 = Math.min(z0, q[1]); z1 = Math.max(z1, q[1]); } for (let x = x0 + 2; x < x1; x += 3) for (let z = z0 + 2; z < z1; z += 3) if (ic(p.Q, x, z, 1.5)) { const d = Math.min(duvarD(x, z), yolD(x, z) + 1); if (d > 5.4 && bosta(x, z, 5)) A.push([d + R() * .5, x, z, p]); } }
    A.sort((a, b) => b[0] - a[0]); const S = []; for (const q of A) { if (S.length >= 2 + Math.floor(L.length / 6)) break; if (S.some((s) => Math.hypot(s[1] - q[1], s[2] - q[2]) < 17) || agYakin(q[1], q[2], 3.8)) continue; S.push(q); }
    S.forEach(([, x, z, p], i) => { const q0 = p.Q[0], q1 = p.Q[1], a = Math.atan2(q1[0] - q0[0], q1[1] - q0[1]), y = yuk(x, z); if (Math.abs(yuk(x + 3, z) - y) > .5 || Math.abs(yuk(x, z + 3) - y) > .5) return;
      if (i % 2 === 0) { saha.push([x, z, Math.cos(a), -Math.sin(a), 8.4, 8.4, 5 + Math.floor(R() * 3)]); koy('oyun', x, y + .02, z, a, 1, 1, 1, ...OYR[Math.floor(R() * 4)], R()); } else koy('kamelya', x, y, z, a, 1, 1, 1, 1, 1, 1, R()); say.oyun++;
      for (const e of [4.9, -4.9]) { const X = x + Math.cos(a) * e, Z = z - Math.sin(a) * e; if (bosta(X, Z, 1.2) && !agYakin(X, Z, 1)) koy('bank', X, yuk(X, Z), Z, a + (e > 0 ? -1 : 1) * Math.PI / 2, 1, 1, 1, 1, 1, 1, R()); } agEkle(x, z); });
  }
  fs.writeFileSync(path.join(V, 'c_parsel.f32'), Buffer.from(Float32Array.from(F).buffer)); fs.writeFileSync(path.join(V, 'c_parsel.i32'), Buffer.from(Int32Array.from(I).buffer));
  log(`parsel esyasi ${((Date.now() - t0) / 1000).toFixed(1)} sn`, JSON.stringify(say)); return say;
}
