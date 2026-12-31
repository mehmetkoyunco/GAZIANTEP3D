// Yollarin gercek kotu: haritada kopru (bridge) ve tunel (tunnel) diye isaretli yollar ustunden/altindan gecilen yola gore
// yukseltilir ya da alcaltilir; iki ucundaki yollar rampayla yumusakca araziye iner. 4_sehir.mjs kullanir.
//   y.kot(s): yolun basindan s metre ileride araziye gore kot farki (m).  y.yapi: 1 kopru, 2 tunel (kapali kisim), 0 oteki
const kls = (v, a, b) => v < a ? a : v > b ? b : v;
export const EGIM = .07; // en dik rampa (ana yollar); ara sokaklarda 1.5 kati
const YUM = .25; // rampanin iki ucundaki yumusak gecis payi
export function rampa(t) { // 0..1 -> 0..1, uclari yatay, ortasi duz egimli
  t = kls(t, 0, 1); const q = YUM, k = 1 / (1 - q); if (t < q) return t * t / (2 * q) * k; if (t > 1 - q) return 1 - (1 - t) * (1 - t) / (2 * q) * k; return (t - q / 2) * k;
}
const boyu = (U) => Math.max(18, Math.abs(U) / (EGIM * (1 - YUM))); // U kot farkini eritmek icin gereken rampa boyu
const pay = (U, d) => U === 0 ? 0 : U * rampa(1 - d / boyu(U));
const ACIK = { yol: 5.7, ray: 7.0, yaya: 4.4, mini: 2.75 }; // ustteki yolun yuzeyi ile alttakinin yuzeyi arasi (tabliye dahil)

export function kotKur(yollar, ray, { yuk, csr, log }) {
  const an = (x, z) => Math.round(x * 100) * 1e8 + Math.round(z * 100);
  // --- yollarin boyu ve dugumleri
  for (const y of yollar) { const n = y.p.length / 2; y.us = new Float64Array(n); for (let i = 1; i < n; i++) y.us[i] = y.us[i - 1] + Math.hypot(y.p[i * 2] - y.p[i * 2 - 2], y.p[i * 2 + 1] - y.p[i * 2 - 1]); y.L = y.us[n - 1]; y.yapi = 0; y.kes = []; y.pr = y.dg = y.mk = null; y.kotlu = y.merd = false; y.ekS = []; y.uza = [0, 0]; y.sah = [0, 0]; }
  const nerede = (y, s) => { const u = y.us; let a = 0, b = u.length - 2; while (a < b) { const m = (a + b + 1) >> 1; if (u[m] <= s) a = m; else b = m - 1; } const L = u[a + 1] - u[a] || 1, t = kls((s - u[a]) / L, 0, 1); return [y.p[a * 2] + (y.p[a * 2 + 2] - y.p[a * 2]) * t, y.p[a * 2 + 1] + (y.p[a * 2 + 3] - y.p[a * 2 + 1]) * t, a, t]; };
  const arazi = (y, s) => { const [x, z] = nerede(y, s); return yuk(x, z); };
  // --- kesisimler: yapi yollari ile oteki yollar ve raylar
  const S = [], SY = []; yollar.forEach((y, i) => { for (let q = 0; q + 3 < y.p.length; q += 2) { S.push(y.p[q], y.p[q + 1], y.p[q + 2], y.p[q + 3]); SY.push([y, q / 2]); } });
  const rays = ray.map((r) => { const y = { p: r.p, ray: true, t: r.t || {}, tunel: r.tunel, yapi: 0, h: 1.6 }; const n = r.p.length / 2; y.us = new Float64Array(n); for (let i = 1; i < n; i++) y.us[i] = y.us[i - 1] + Math.hypot(r.p[i * 2] - r.p[i * 2 - 2], r.p[i * 2 + 1] - r.p[i * 2 - 1]); y.L = y.us[n - 1]; return y; });
  for (const y of rays) if (!y.tunel) for (let q = 0; q + 3 < y.p.length; q += 2) { S.push(y.p[q], y.p[q + 1], y.p[q + 2], y.p[q + 3]); SY.push([y, q / 2]); }
  const G = csr(25, SY.length, (i, K) => { const q = i * 4; K[0] = Math.min(S[q], S[q + 2]); K[1] = Math.min(S[q + 1], S[q + 3]); K[2] = Math.max(S[q], S[q + 2]); K[3] = Math.max(S[q + 1], S[q + 3]); });
  const yaya = (y) => !y.ray && !y.arac, kat = (y) => parseInt(y.t.layer) || (y.t.bridge && y.t.bridge !== 'no' ? 1 : y.t.tunnel === 'yes' ? -1 : 0);
  const yapilar = [];
  for (const y of yollar) {
    const kop = y.t.bridge && y.t.bridge !== 'no', tun = y.t.tunnel === 'yes'; if (!kop && !tun) continue; const gor = new Set(), kes = [];
    for (let i = 0; i + 3 < y.p.length; i += 2) {
      const ax = y.p[i], az = y.p[i + 1], bx = y.p[i + 2], bz = y.p[i + 3], dx = bx - ax, dz = bz - az;
      for (let gx = Math.floor((Math.min(ax, bx) + 13200) / 25); gx <= Math.floor((Math.max(ax, bx) + 13200) / 25); gx++) for (let gz = Math.floor((Math.min(az, bz) + 12300) / 25); gz <= Math.floor((Math.max(az, bz) + 12300) / 25); gz++) {
        if (gx < 0 || gz < 0 || gx >= G.n || gz >= G.n) continue; const c = gz * G.n + gx;
        for (let q = G.b[c]; q < G.b[c + 1]; q++) {
          const e = G.l[q], [r, ri] = SY[e]; if (r === y || kat(r) === kat(y)) continue; const cx = S[e * 4], cz = S[e * 4 + 1], ex = S[e * 4 + 2] - cx, ez = S[e * 4 + 3] - cz, d = dx * ez - dz * ex; if (Math.abs(d) < 1e-9) continue;
          const s = ((cx - ax) * ez - (cz - az) * ex) / d, t = ((cx - ax) * dz - (cz - az) * dx) / d; if (s <= 1e-4 || s >= 1 - 1e-4 || t < 0 || t > 1 || gor.has(e)) continue; gor.add(e);
          const us = y.us[i / 2] + s * Math.hypot(dx, dz), ur = r.us[ri] + t * Math.hypot(ex, ez); kes.push({ s: us, r, sr: ur });
        }
      }
    }
    if (!kes.length || y.L < 12) { y.kes = []; continue; } // altindan yol gecmeyen kucuk kopruler (dere, park) arazi seviyesinde kalir
    if (kes.every((k) => yaya(k.r)) && y.arac && kop) continue; // yalniz bir patika kesiyor
    y.yapi = tun ? 2 : 1; y.kes = kes; yapilar.push(y);
  }
  // --- dugum komsuluklari (yalniz arac yollari ve yapilar)
  const D = new Map(), dug = (x, z) => { const k = an(x, z); let d = D.get(k); if (!d) D.set(k, d = { x, z, k: [], u: 0, ud: 0, a: 0, ad: 0 }); return d; };
  for (const y of yollar) { if (!y.arac && !y.yapi) continue; const n = y.p.length / 2; y.dg = []; for (let i = 0; i < n; i++) { const d = dug(y.p[i * 2], y.p[i * 2 + 1]); if (y.arac && !y.yapi) d.ar = true; if (y.yapi) d.yp = true; y.dg.push(d); } y.agr = y.mini ? 3 : /^(residential|service|living_street|unclassified|road)/.test(y.c) ? 1.5 : 1; if (!y.yapi) for (let i = 1; i < n; i++) { const L = (y.us[i] - y.us[i - 1]) * y.agr; y.dg[i - 1].k.push([y.dg[i], L]); y.dg[i].k.push([y.dg[i - 1], L]); } }
  // cikmaz sokak havada bitmez: kot farki cikmaz ucuna dogru sifira iner
  for (const y of yollar) { if (!y.dg || y.yapi || !y.arac) continue; y.olu = null; const n = y.dg.length; for (const u of [0, 1]) { const d = y.dg[u ? n - 1 : 0]; if (d.k.length !== 1 || d.yp) continue; let i = u ? n - 2 : 1; while (i > 0 && i < n - 1 && y.dg[i].k.length < 3) i += u ? -1 : 1; (y.olu ??= []).push([u ? y.L : 0, Math.abs(y.us[i] - (u ? y.L : 0))]); } }
  const olu = (y, s) => { let w = 1; for (const [e, l] of y.olu || []) w *= kls(Math.abs(s - e) / Math.max(Math.min(l, 60), 1), 0, 1); return w; };
  const dkot = (d) => pay(d.u, d.ud) + pay(d.a, d.ad);
  const farki = (y, s) => { // rampa yollarinda kot farki
    if (!y.dg) return 0; const [, , i] = nerede(y, s), a = y.dg[i], b = y.dg[i + 1], da = (s - y.us[i]) * y.agr, db = (y.us[i + 1] - s) * y.agr;
    const u = Math.max(pay(a.u, a.ud + da), pay(b.u, b.ud + db)), v = Math.min(pay(a.a, a.ad + da), pay(b.a, b.ad + db)); return (u + v) * (y.olu ? olu(y, s) : 1);
  };
  const kotu = (y, s) => y.ray ? arazi(y, s) : y.yapi && y.pr ? y.pr(s) : arazi(y, s) + farki(y, s); // yuzeyin mutlak kotu
  const profil = (y) => { // yapinin boyuna kesiti: uclari dugum kotunda, gereken yerde kabarir (kopru) ya da daha da iner (tunel)
    const n = y.dg.length, z0 = yuk(y.p[0], y.p[1]) + dkot(y.dg[0]), z1 = yuk(y.p[n * 2 - 2], y.p[n * 2 - 1]) + dkot(y.dg[n - 1]), L = y.L, B = []; const duz = (s) => z0 + (z1 - z0) * s / L;
    for (const k of y.kes) { const g = k.ger - duz(k.s); if (y.yapi === 1 ? g > .02 : g < -.02) B.push([k.s, g]); }
    y.pr = (s) => { let e = 0; for (const [m, g] of B) { const yan = s < m ? m : L - m, w = Math.min(10, yan * .3), f = rampa(1 - (Math.abs(s - m) - w) / Math.max(yan - w, 1)); if (y.yapi === 1 ? g * f > e : g * f < e) e = g * f; } return duz(s) + e; };
  };
  let tur = 0, sap = 9;
  for (; tur < 7 && sap > .04; tur++) {
    sap = 0; const kay = [], kus = [];
    for (const y of yapilar) {
      const n = y.dg.length, t0 = yuk(y.p[0], y.p[1]), t1 = yuk(y.p[n * 2 - 2], y.p[n * 2 - 1]); let U = 0;
      for (const k of y.kes) {
        const ac = y.mini ? ACIK.mini : yaya(y) && y.yapi === 1 ? 5.6 : k.r.ray ? ACIK.ray : yaya(k.r) ? ACIK.yaya : ACIK.yol, zr = kotu(k.r, k.sr), yan = Math.max(0, Math.min(k.s, y.L - k.s) - (y.mini ? 3 : 12)) * (y.mini ? .13 : .045);
        k.ger = y.yapi === 1 ? zr + ac : zr - ac; const g = k.ger - (t0 + (t1 - t0) * k.s / y.L); if (y.yapi === 1) U = Math.max(U, Math.min(g - yan, 7.6)); else U = Math.min(U, Math.max(g + yan, -7.6));
      }
      if (y.yapi === 2) U = Math.min(U, y.L > 400 ? -6.4 : -5.2); // tunel agzinda ustunu ortecek kadar toprak olsun
      sap = Math.max(sap, Math.abs(U - (y.U || 0))); y.U = U; if (!U) continue; (y.yapi === 1 ? kay : kus).push(y);
    }
    // en guclu etkiyi tasiyan yayilma: her dugumde |pay| en buyuk olan kaynak kalir
    for (const d of D.values()) { d.u = d.ud = d.a = d.ad = 0; }
    for (const [L, u, ud, yon] of [[kay, 'u', 'ud', 1], [kus, 'a', 'ad', -1]]) {
      const kuy = []; for (const y of L) for (const d of [y.dg[0], y.dg[y.dg.length - 1]]) if (!(d.ar && yaya(y)) && Math.abs(y.U) > Math.abs(pay(d[u], d[ud]))) { d[u] = y.U; d[ud] = 0; kuy.push(d); }
      while (kuy.length) { let m = 0; for (let i = 1; i < kuy.length; i++) if (Math.abs(pay(kuy[i][u], kuy[i][ud])) > Math.abs(pay(kuy[m][u], kuy[m][ud]))) m = i; const d = kuy[m]; kuy[m] = kuy[kuy.length - 1]; kuy.pop(); const v = Math.abs(pay(d[u], d[ud])); if (v < .01) continue;
        for (const [e, l] of d.k) if (Math.abs(pay(d[u], d[ud] + l)) > Math.abs(pay(e[u], e[ud])) + 1e-6) { e[u] = d[u]; e[ud] = d[ud] + l; kuy.push(e); } }
    }
    for (const y of yapilar) profil(y);
  }
  // --- yaya kopru ve gecitlerinin uclarindaki merdivenler, patikalar: haritadaki yol boyunca zemine iner (egim en cok .62-.8)
  const YD = new Map(); for (const y of yollar) if (yaya(y) && !y.yapi && y.p.length >= 4) for (const i of [0, y.p.length - 2]) { const k = an(y.p[i], y.p[i + 1]); if (!YD.has(k)) YD.set(k, []); YD.get(k).push([y, i ? 1 : 0]); }
  // kosede tabliye dugumu merdivenin yari eni kadar gecer (uza), merdiven de tabliyenin kenarina dek duz gider (sah: sahanlik)
  const ucYon = (y, u) => { const n = y.p.length, a = u ? n - 2 : 0, b = u ? n - 4 : 2, dx = y.p[a] - y.p[b], dz = y.p[a + 1] - y.p[b + 1], l = Math.hypot(dx, dz) || 1; return [dx / l, dz / l]; };
  let mr = 0; const indir = (x, z, K, gelen, gu, der) => { for (const [r, ucu] of (YD.get(an(x, z)) || []).filter(([r]) => r !== gelen)) {
    const g = ucYon(gelen, gu), v = ucYon(r, ucu), kose = g[0] * v[0] + g[1] * v[1] > -.57, sh = kose ? Math.min(gelen.h + .1, r.L * .4) : 0, u = ucu ? 0 : r.p.length - 2, o = (YD.get(an(r.p[u], r.p[u + 1])) || []).filter(([q]) => q !== r), M = r.L - sh; let b = r.c === 'steps' ? M : Math.min(M, Math.abs(K) / .10), kal = 0; if (b < .5) continue;
    if (Math.abs(K) / b > .62 && o.length && der < 3) { kal = Math.sign(K) * Math.max(0, Math.abs(K) - .62 * M); b = M; } if (Math.abs(K - kal) / b > .2) r.merd = true; const T0 = yuk(x, z), s1 = sh + b, T1 = arazi(r, ucu ? r.L - s1 : s1), dik = Math.abs(K - kal) / b > .2;
    (r.mk ??= []).push({ ucu, sh, b, K, kal, H0: dik ? T0 + K : null, H1: T1 + kal }); r.kotlu = true; mr++; r.sah[ucu] = sh; r.ekS.push(ucu ? r.L - sh : sh); if (kose) { gelen.uza[gu] = Math.max(gelen.uza[gu], r.h + .16); gelen.ekS.push(gu ? gelen.L - r.h : r.h); } if (Math.abs(kal) > .05) indir(r.p[u], r.p[u + 1], kal, r, 1 - ucu, der + 1); } };
  for (const y of yapilar) if (yaya(y)) for (const [d, u] of [[y.dg[0], 0], [y.dg[y.dg.length - 1], 1]]) { const K = dkot(d); if (Math.abs(K) > .3) indir(d.x, d.z, K, y, u, 0); }
  // --- sonuc
  let rL = 0, kL = 0, tL = 0;
  for (const y of yollar) {
    if (y.yapi) { y.kot = (s) => y.pr(s) - arazi(y, s); y.mutlak = y.pr; if (y.yapi === 1) kL += y.L; else tL += y.L; continue; }
    if (y.mk) { y.kot = (s) => { let e = 0; for (const m of y.mk) { const q = m.ucu ? y.L - s : s; if (q > m.sh + m.b + .01) continue; const t = kls((q - m.sh) / m.b, 0, 1), v = m.H0 === null ? m.K + (m.kal - m.K) * t : m.H0 + (m.H1 - m.H0) * t - arazi(y, s); if (Math.abs(v) > Math.abs(e)) e = v; } return e; }; y.mutlak = (s) => arazi(y, s) + y.kot(s); continue; }
    y.kotlu = !!y.dg && y.arac && y.dg.some((d) => Math.abs(d.u) + Math.abs(d.a) > 0 && Math.abs(dkot(d)) > .02); y.kot = y.kotlu ? (s) => farki(y, s) : () => 0; y.mutlak = (s) => arazi(y, s) + y.kot(s); if (y.kotlu) for (let s = 1; s < y.L; s += 2) if (Math.abs(y.kot(s)) > .03) rL += 2;
  }
  // denetim: her kesisimde gercek aralik
  let kotu_ = []; for (const y of yapilar) for (const k of y.kes) { const a = (y.pr(k.s) - kotu(k.r, k.sr)) * (y.yapi === 1 ? 1 : -1), ist = y.mini ? 2.6 : yaya(k.r) ? 3.2 : k.r.ray ? 6 : 4.9; if (a < ist) kotu_.push([y.t.highway, y.yapi, y.t.name || '', Math.round(y.p[0]), Math.round(y.p[1]), k.r.ray ? 'ray' : k.r.t.highway + (k.r.yapi || ''), +a.toFixed(1), +y.U.toFixed(1)]); }
  let cak = []; { const g2 = csr(25, SY.length, (i, K) => { const q = i * 4; K[0] = Math.min(S[q], S[q + 2]); K[1] = Math.min(S[q + 1], S[q + 3]); K[2] = Math.max(S[q], S[q + 2]); K[3] = Math.max(S[q + 1], S[q + 3]); }), gor = new Set();
    for (let e = 0; e < SY.length; e++) { const [y, i] = SY[e]; if (y.ray || !y.kotlu) continue; const ax = S[e * 4], az = S[e * 4 + 1], dx = S[e * 4 + 2] - ax, dz = S[e * 4 + 3] - az; for (let gx = Math.floor((Math.min(ax, ax + dx) + 13200) / 25); gx <= Math.floor((Math.max(ax, ax + dx) + 13200) / 25); gx++) for (let gz = Math.floor((Math.min(az, az + dz) + 12300) / 25); gz <= Math.floor((Math.max(az, az + dz) + 12300) / 25); gz++) { if (gx < 0 || gz < 0 || gx >= g2.n || gz >= g2.n) continue; const c = gz * g2.n + gx; for (let q = g2.b[c]; q < g2.b[c + 1]; q++) { const f = g2.l[q], [r, ri] = SY[f]; if (r === y || r.yapi || yaya(r) || gor.has(e * 1e7 + f)) continue; const cx = S[f * 4], cz = S[f * 4 + 1], ex = S[f * 4 + 2] - cx, ez = S[f * 4 + 3] - cz, d = dx * ez - dz * ex; if (Math.abs(d) < 1e-9) continue; const s = ((cx - ax) * ez - (cz - az) * ex) / d, t = ((cx - ax) * dz - (cz - az) * dx) / d; if (s <= .002 || s >= .998 || t <= .002 || t >= .998) continue; gor.add(e * 1e7 + f); const u1 = y.us[i] + s * Math.hypot(dx, dz), k = y.kot(u1), k2 = r.ray ? 0 : r.kot(r.us[ri] + t * Math.hypot(ex, ez)); if (Math.abs(k - k2) > .4) cak.push([y.c, r.ray ? 'ray' : r.c, Math.round(ax + dx * s), Math.round(az + dz * s), +k.toFixed(1), +k2.toFixed(1)]); } } } }
  if (cak.length) { console.log('    rampayi dugumsuz kesen yol:', cak.length); for (const c of cak.slice(0, 20)) console.log('      ', JSON.stringify(c)); }
  log(`kot: yapi ${yapilar.length} (kopru ${(kL / 1000).toFixed(1)} km, tunel ${(tL / 1000).toFixed(1)} km), rampa ${(rL / 1000).toFixed(1)} km, ${tur} tur, son degisim ${sap.toFixed(2)} m, merdiven ve patika ${mr}, dar aralik ${kotu_.length}`);
  for (const k of kotu_.slice(0, 40)) console.log('   ', JSON.stringify(k));
  return { yapilar, nerede, arazi };
}
