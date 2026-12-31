// Yollarin gercek en kesiti: serit eni x serit sayisi + banket (emniyet seridi).
// Serit sayisi haritada yaziyorsa odur; yazmiyorsa bolunmus yolun iki govdesi arasindaki gercek uzakliktan (haritadaki eksenler) hesaplanir.
// Cevre yolu (O-54) olcusu: govdeler arasi 19,2-19,5 m = 3 x 3,75 m serit + 3,00 m dis banket + 1,00 m ic banket + 4 m orta refuj.
// y.bk: banket turu. Ayni tablo kopru.gdshader'de de var; yerdeki ve koprudeki cizgiler ust uste gelsin diye ikisi birlikte degismeli.
const kls = (v, a, b) => v < a ? a : v > b ? b : v;
export const BANKET = [[.3, .3, 3.3], [1.0, 3.0, 3.75], [.6, 2.0, 3.5], [.75, 1.75, 3.75]]; // tek yon: sol, sag, serit eni
export const BANKET2 = [.3, 2.0, 1.25, .8];                                                    // iki yon: her kenarda
const EN2 = [3.3, 3.5, 3.4, 3.2];

/// Yolun iki kenarinda serit disinda kalan pay (m): [sol, sag]. Yol bina ya da komsu yol yuzunden daraldiysa once banket daralir
export function banket(y) {
  const k = y.bk || 0; if (!k) return [.3, .3];
  if (!y.tek) { const v = Math.max(.3, kls(y.h - EN2[k], .3, BANKET2[k])); return [v, v]; }
  const [l, s, w] = BANKET[k], f = kls((y.h * 2 - (y.sr || 1) * w) / (l + s), .12, 1); return [Math.max(.3, l * f), Math.max(.3, s * f)];
}

export function enKesit(yollar, binalar, { tohum, log }) {
  // kaba yerlesim yogunlugu: 90 m'lik karede bina sayisi ve alani
  const K = 90, S = new Map(), an = (a, b) => a * 100003 + b;
  for (const b of binalar) { const k = an(Math.floor(b.x / K), Math.floor(b.z / K)), v = S.get(k) || S.set(k, [0, 0]).get(k); v[0]++; v[1] += b.S; }
  const yogun = (x, z) => { const i = Math.floor(x / K), j = Math.floor(z / K); let n = 0, a = 0; for (let u = -1; u <= 1; u++) for (let v = -1; v <= 1; v++) { const s = S.get(an(i + u, j + v)); if (s) { n += s[0]; a += s[1]; } } return Math.max(n / 40, a / 14000); }; // 1: dolu mahalle
  // bolunmus yollar: karsi yone giden govdeye uzaklik
  const Y = yollar.filter((y) => y.ana && y.tek && !y.gobek && !y.c.endsWith('_link')), G = new Map(), H = 30, gn = (x, z) => an(Math.floor(x / H), Math.floor(z / H));
  Y.forEach((y, n) => { const p = y.p; for (let i = 0; i + 3 < p.length; i += 2) { const m = Math.max(1, Math.ceil(Math.hypot(p[i + 2] - p[i], p[i + 3] - p[i + 1]) / 12)), g = new Set(); for (let q = 0; q <= m; q++) g.add(gn(p[i] + (p[i + 2] - p[i]) * q / m, p[i + 1] + (p[i + 3] - p[i + 1]) * q / m)); for (const k of g) { const l = G.get(k); if (l) l.push(n, i); else G.set(k, [n, i]); } } });
  const orta = (d, f) => d.length ? d.slice().sort((a, b) => a - b)[Math.min(d.length - 1, Math.floor(d.length * f))] : undefined, GR = new Map();
  for (const y of yollar) {
    const p = y.p, k = []; let L = 0; for (let i = 0; i + 1 < p.length; i += 2) k.push(yogun(p[i], p[i + 1])); y.yg = orta(k, .5) ?? 0;
    if (!y.ana || !y.tek || y.gobek || y.c.endsWith('_link')) continue; const d = []; let n = 0;
    for (let i = 0; i + 3 < p.length; i += 2) { const dx = p[i + 2] - p[i], dz = p[i + 3] - p[i + 1], l = Math.hypot(dx, dz); if (l < 1) continue; L += l; const ux = dx / l, uz = dz / l, m = Math.max(1, Math.round(l / 20));
      for (let q = 0; q < m; q++) { const x = p[i] + dx * (q + .5) / m, z = p[i + 1] + dz * (q + .5) / m; let e = 40; n++; for (let a = -1; a <= 1; a++) for (let b = -1; b <= 1; b++) { const g = G.get(gn(x + a * H, z + b * H)); if (g) for (let j = 0; j < g.length; j += 2) { const o = Y[g[j]]; if (o === y) continue; const r = o.p, c = g[j + 1], ex = r[c + 2] - r[c], ez = r[c + 3] - r[c + 1], h = Math.hypot(ex, ez) || 1; if ((ex * ux + ez * uz) / h > -.96) continue; const t = ((x - r[c]) * ex + (z - r[c + 1]) * ez) / h / h; if (t < 0 || t > 1) continue; e = Math.min(e, Math.hypot(r[c] + ex * t - x, r[c + 1] + ez * t - z)); } } if (e < 32) d.push(e); } }
    y.ara = d.length > n * .4 ? orta(d, .25) : undefined; const ad = (y.t.ref || '') + '|' + (y.ad || ''), g = y.c + '|' + (ad === '|' ? 'w' + y.w : ad), v = GR.get(g) || GR.set(g, { d: [], yg: [], L: 0 }).get(g); y.gr = v; v.L += L; if (y.ara !== undefined) for (const e of d) v.d.push(e); for (const e of k) v.yg.push(e);
  }
  for (const v of GR.values()) { v.D = v.d.length > 3 ? orta(v.d, .5) : undefined; v.Y = orta(v.yg, .5) ?? 0; }
  const say = {}; let once = 0, sonra = 0; const ref0 = [0, 0, 0, 0], ref1 = [0, 0, 0, 0], refSay = (T, y, h) => { let L = 0; for (let i = 0; i + 3 < y.p.length; i += 2) L += Math.hypot(y.p[i + 2] - y.p[i], y.p[i + 3] - y.p[i + 1]); const a = y.ara - h * 2; T[a < .2 ? 0 : a < .9 ? 1 : a < 1.55 ? 2 : 3] += L / 1000; };
  for (const y of yollar) {
    if (y.gobek || y.sabitEn) continue; const c = y.c, D = y.gr?.D, sr = y.sr, eski = y.h; let g = 0, n = sr, bk = 0; const kir = (y.gr ? y.gr.Y : y.yg) < .30;
    if (c === 'motorway' && y.tek) { n = sr || (D && D < 17.5 ? 2 : 3); g = n * 3.75 + 4; bk = 1; }
    else if (c === 'motorway_link' || (c === 'trunk_link' && kir)) { if (y.tek) { n = sr || 1; g = n * 3.75 + 2.5; bk = 3; } else { g = 9.3; bk = 2; n = 0; } }
    else if (c === 'trunk') { if (y.tek) { n = sr || (D !== undefined && D >= (kir ? 15.4 : 13.4) ? 3 : 2); if (kir) { g = n * 3.5 + 2.6; bk = 2; } else g = n * 3.4 + .8; } else if (kir) { g = 11; bk = 1; } }
    else if (c === 'primary') { if (y.tek) { n = sr || (D !== undefined && D >= 13 ? 3 : 2); if (kir && D !== undefined && D >= n * 3.5 + 4.4) { g = n * 3.5 + 2.6; bk = 2; } else g = n * 3.3 + .8; } else if (kir) { g = Math.max(9.5, sr * 3.4 + 2.5); bk = 2; } }
    else if (c === 'secondary' || c === 'tertiary') { if (y.tek) { if (!sr && !kir && D !== undefined && D >= 11.6 && tohum(y.ad || y.w) >= .5) g = 9.4; } else if (kir) { bk = c === 'secondary' ? 2 : 3; } } // genis bolunmus caddede sagda park seridi
    if (y.ara !== undefined) refSay(ref0, y, y.h); if (!g && !bk && !(y.ara !== undefined && y.ara - y.h * 2 < 1.6)) continue; let h = g ? g / 2 : y.h;
    if (y.ara !== undefined) { // karsi govdeye binmesin, arada en az 1,6 m orta refuj kalsin. Haritadaki eksenler 1 m kadar oynar: govdeler en cok ,8'er m acilir (govdeAyir), kalani seritlerden kisilir (en dar 2,65 m)
      const m = n || sr || 2, az = m > 1 ? m * 2.65 / 2 + .15 : 2.3; h = Math.max(Math.min(h, c === 'motorway' ? (y.ara - 1.8) / 2 : y.ara / 2), Math.min(h, eski, az)); }
    if (g && y.tek && /^(motorway|trunk|primary)/.test(c)) y.sr = n; y.h = h; if (bk) y.bk = bk;
    let L = 0; for (let i = 0; i + 3 < y.p.length; i += 2) L += Math.hypot(y.p[i + 2] - y.p[i], y.p[i + 3] - y.p[i + 1]); const a = `${c}${y.tek ? '' : ' iki yon'} ${bk ? 'banketli' : 'sehir ici'} ${y.tek ? (n || '-') + ' serit' : ''}`; const v = say[a] ??= [0, 0]; v[0] += L; v[1] += L * h * 2; once += L * eski * 2; sonra += L * h * 2;
  }
  // iki yonlu yolun ucunda kisa bir boy ikiye ayrilan govdeler (alt gecit agzi, kavsak kolu): her biri o yolun yarisi kadardir
  const NK = new Map(), nk = (x, z) => Math.round(x * 100) * 1e8 + Math.round(z * 100); for (const y of yollar) if (y.ana && !y.gobek) for (const i of [0, y.p.length - 2]) { const k = nk(y.p[i], y.p[i + 1]); (NK.get(k) || NK.set(k, []).get(k)).push(y); }
  let yari = 0; for (const L of NK.values()) { const o = L.find((y) => !y.tek && !y.sabitEn), T = L.filter((y) => y.tek && !y.sabitEn && !y.c.endsWith('_link')); if (!o || T.length !== 2 || L.length !== 3) continue; for (const y of T) { let l = 0; for (let i = 0; i + 3 < y.p.length; i += 2) l += Math.hypot(y.p[i + 2] - y.p[i], y.p[i + 3] - y.p[i + 1]); const h = Math.max(2.4, o.h / 2); if (l > 160 || y.t.lanes || h >= y.h) continue; y.h = h; y.sr = Math.max(1, Math.floor((o.h - .3) / 2.9)); yari++; } }
  if (process.env.DBGEN) { const [X, Z, R] = process.env.DBGEN.split(',').map(Number); for (const y of yollar) if (y.arac) { let m = 1e9; for (let i = 0; i + 3 < y.p.length; i += 2) { const dx = y.p[i + 2] - y.p[i], dz = y.p[i + 3] - y.p[i + 1], t = kls(((X - y.p[i]) * dx + (Z - y.p[i + 1]) * dz) / (dx * dx + dz * dz || 1), 0, 1); m = Math.min(m, Math.hypot(y.p[i] + dx * t - X, y.p[i + 1] + dz * t - Z)); } if (m < R) console.log('en', 'w' + y.w, y.c, y.tek ? 'tek' : 'cift', y.ad, 'serit', y.sr, 'etiket', y.t.lanes, 'ara', y.ara?.toFixed(1), 'h', y.h.toFixed(2), 'uzak', m.toFixed(1)); } }
  for (const y of yollar) { if (y.ara !== undefined && !y.sabitEn) refSay(ref1, y, y.h); delete y.gr; delete y.yg; } const yz = (T) => T.map((v) => v.toFixed(1)).join(' / ');
  log(`orta refuj eni (km; <0,2 / <0,9 / <1,55 / genis): once ${yz(ref0)}, sonra ${yz(ref1)}`);
  log(`ikiye ayrilan kisa govde: ${yari}`); log('en kesit: ' + Object.entries(say).sort((a, b) => b[1][0] - a[1][0]).map(([k, v]) => `${k.trim()} ${(v[0] / 1000).toFixed(1)} km ort. ${(v[1] / v[0]).toFixed(1)} m`).join('; '));
}

/// Bolunmus yolun iki govdesi haritada tek noktaya dogru yaklasarak cizilir; gercekte orta refuj bitene kadar tam eninde yan yana gider.
/// Eksenler govdeler birbirine binmeyecek kadar kendi sagina acilir. Birlesme noktasi, gobekler ve yan sokak baglantilari yerinde kalir
const REFUJ = 1.6; // en dar orta refuj: iki kenar tasi ve arasinda bir sira cim
export function govdeAyir(yollar, kvL, { log }) {
  const key = (x, z) => Math.round(x * 100) * 1e8 + Math.round(z * 100), H = 24, gn = (x, z) => Math.floor(x / H) * 100003 + Math.floor(z / H), kat = (y) => (y.t.layer || 0) + '|' + (y.t.tunnel || '');
  const Y = yollar.filter((y) => y.ana && y.tek && y.arac && !y.gobek && !y.mini && !y.sabitEn && y.t.tunnel !== 'yes'), G = new Map(), SB = new Set(); for (const y of yollar) if (y.gobek || y.sabitEn || y.t.tunnel === 'yes') for (let i = 0; i < y.p.length; i += 2) SB.add(key(y.p[i], y.p[i + 1]));
  Y.forEach((y, n) => { const p = y.p; for (let i = 0; i + 3 < p.length; i += 2) { const m = Math.max(1, Math.ceil(Math.hypot(p[i + 2] - p[i], p[i + 3] - p[i + 1]) / 10)), g = new Set(); for (let q = 0; q <= m; q++) g.add(gn(p[i] + (p[i + 2] - p[i]) * q / m, p[i + 1] + (p[i + 3] - p[i + 1]) * q / m)); for (const k of g) { const l = G.get(k); if (l) l.push(n, i); else G.set(k, [n, i]); } } });
  const kar = (y, x, z, ux, uz) => { let e = null, m = 22; for (let a = -1; a <= 1; a++) for (let b = -1; b <= 1; b++) { const g = G.get(gn(x + a * H, z + b * H)); if (g) for (let j = 0; j < g.length; j += 2) { const o = Y[g[j]]; if (o === y || kat(o) !== kat(y)) continue; const r = o.p, c = g[j + 1], ex = r[c + 2] - r[c], ez = r[c + 3] - r[c + 1], h = Math.hypot(ex, ez) || 1; if ((ex * ux + ez * uz) / h > -.9) continue; const t = ((x - r[c]) * ex + (z - r[c + 1]) * ez) / h / h; if (t < -.02 || t > 1.02) continue; const fx = r[c] + ex * t - x, fz = r[c + 1] + ez * t - z, d = Math.hypot(fx, fz); if (d < m) { m = d; e = { d, yan: -fx * uz + fz * ux, o }; } } } return e; };
  const gerek = (y, x, z, ux, uz) => { const q = kar(y, x, z, ux, uz); return !q || (q.d > .4 && q.yan > 0) ? -99 : y.h + q.o.h + REFUJ - q.d; };
  const X = [], Z = [], AS = [], DN = new Map(), dug = (x, z, a) => { const k = key(x, z); let i = DN.get(k); if (i === undefined) { i = X.length; if (a) DN.set(k, i); X.push(x); Z.push(z); AS.push(a); } return i; }, S = [], F = [], kom = [];
  for (const y of Y) { const p = y.p; let var_ = false; for (let i = 0; i + 3 < p.length && !var_; i += 2) { const dx = p[i + 2] - p[i], dz = p[i + 3] - p[i + 1], l = Math.hypot(dx, dz), n = Math.max(1, Math.ceil(l / 5)); if (l < .1) continue; for (let q = 0; q <= n && !var_; q++) var_ = gerek(y, p[i] + dx * q / n, p[i + 1] + dz * q / n, dx / l, dz / l) > .3; } if (var_) S.push(y); }
  const L = S.map((y) => { const p = y.p, o = [dug(p[0], p[1], 1)]; for (let i = 0; i + 3 < p.length; i += 2) { const dx = p[i + 2] - p[i], dz = p[i + 3] - p[i + 1], l = Math.hypot(dx, dz), n = Math.ceil(l / 5); let yk = false; if (l > .1) for (let q = 0; q <= n && !yk; q++) yk = gerek(y, p[i] + dx * q / n, p[i + 1] + dz * q / n, dx / l, dz / l) > -3; if (yk) for (let q = 1; q < n; q++) o.push(dug(p[i] + dx * q / n, p[i + 1] + dz * q / n, 0)); const d = dug(p[i + 2], p[i + 3], 1); if (d !== o[o.length - 1]) o.push(d); } return o; });
  const N = X.length; for (let i = 0; i < N; i++) { F.push(null); kom.push([]); } const sabit = new Uint8Array(N); for (let i = 0; i < N; i++) if (AS[i] && SB.has(key(X[i], Z[i]))) sabit[i] = 1;
  L.forEach((o, yi) => { const y = S[yi]; for (let i = 1; i < o.length; i++) { const w = 5 / Math.max(5, Math.hypot(X[o[i]] - X[o[i - 1]], Z[o[i]] - Z[o[i - 1]])); kom[o[i]].push([o[i - 1], w]); kom[o[i - 1]].push([o[i], w]); }
    o.forEach((d, i) => { const a = o[Math.max(0, i - 1)], b = o[Math.min(o.length - 1, i + 1)], h = Math.hypot(X[b] - X[a], Z[b] - Z[a]) || 1, ux = (X[b] - X[a]) / h, uz = (Z[b] - Z[a]) / h, m = Math.min(gerek(y, X[d], Z[d], ux, uz) / 2, 4.2); if (m <= .02) return; const f = F[d]; if (f && f[0] * -uz + f[1] * ux < .5) sabit[d] = 1; else if (!f || f[2] < m) F[d] = [-uz, ux, m]; }); });
  // birlesme noktasina son 10 m'de inilir
  const SG = new Map(); for (let i = 0; i < N; i++) if (sabit[i]) { const k = gn(X[i], Z[i]), l = SG.get(k); if (l) l.push(i); else SG.set(k, [i]); }
  for (let i = 0; i < N; i++) { const f = F[i]; if (!f) continue; let m = 10; for (let a = -1; a <= 1; a++) for (let b = -1; b <= 1; b++) for (const j of SG.get(gn(X[i] + a * H, Z[i] + b * H)) || []) m = Math.min(m, Math.hypot(X[j] - X[i], Z[j] - Z[i])); const t = m / 10; f[2] *= t * t * (3 - 2 * t); }
  let U = new Float64Array(N), W = new Float64Array(N); for (let t = 0; t < 140; t++) { const u2 = new Float64Array(N), w2 = new Float64Array(N); for (let i = 0; i < N; i++) { if (sabit[i]) continue; let sw = .03, su = 0, sv = 0; for (const [k, w] of kom[i]) { sw += w; su += U[k] * w; sv += W[k] * w; } let u = su / sw, v = sv / sw; const f = F[i]; if (f) { const e = f[2] - (u * f[0] + v * f[1]); if (e > 0) { u += f[0] * e * .9; v += f[1] * e * .9; } } u2[i] = u; w2[i] = v; } U = u2; W = w2; }
  let say = 0, enk = 0, top = 0; for (let i = 0; i < N; i++) { const m = Math.hypot(U[i], W[i]); if (m > .05) { say++; top += m; } enk = Math.max(enk, m); }
  const is = new Set(S); for (const y of yollar) { if (is.has(y)) continue; for (let i = 0; i < y.p.length; i += 2) { const d = DN.get(key(y.p[i], y.p[i + 1])); if (d !== undefined) { y.p[i] += U[d]; y.p[i + 1] += W[d]; } } }
  for (let i = 0; i < kvL.length; i += 2) { const d = DN.get(key(kvL[i], kvL[i + 1])); if (d !== undefined) { kvL[i] += U[d]; kvL[i + 1] += W[d]; } }
  L.forEach((o, yi) => { const px = (d) => X[d] + U[d], pz = (d) => Z[d] + W[d], p = [px(o[0]), pz(o[0])]; let a = 0; for (let i = 1; i < o.length; i++) { if (i < o.length - 1 && !AS[o[i]]) { const ax = px(o[a]), az = pz(o[a]), bx = px(o[i + 1]), bz = pz(o[i + 1]), h = Math.hypot(bx - ax, bz - az) || 1; let s = 0; for (let k = a + 1; k <= i; k++) s = Math.max(s, Math.abs((px(o[k]) - ax) * (bz - az) - (pz(o[k]) - az) * (bx - ax)) / h); if (s < .04) continue; } p.push(px(o[i]), pz(o[i])); a = i; } S[yi].p = p; });
  if (process.env.YALNIZ === 'en') { // son durum: iki govde arasinda kalan bosluk kac km'de ne kadar
    G.clear(); Y.forEach((y, n) => { const p = y.p; for (let i = 0; i + 3 < p.length; i += 2) { const m = Math.max(1, Math.ceil(Math.hypot(p[i + 2] - p[i], p[i + 3] - p[i + 1]) / 10)), g = new Set(); for (let q = 0; q <= m; q++) g.add(gn(p[i] + (p[i + 2] - p[i]) * q / m, p[i + 1] + (p[i + 3] - p[i + 1]) * q / m)); for (const k of g) { const l = G.get(k); if (l) l.push(n, i); else G.set(k, [n, i]); } } });
    const T = [0, 0, 0, 0, 0], KT = new Map(); for (const y of Y) { const p = y.p; for (let i = 0; i + 3 < p.length; i += 2) { const dx = p[i + 2] - p[i], dz = p[i + 3] - p[i + 1], l = Math.hypot(dx, dz), n = Math.max(1, Math.round(l / 10)); if (l < .1) continue; for (let q = 0; q < n; q++) { const x = p[i] + dx * (q + .5) / n, z = p[i + 1] + dz * (q + .5) / n, e = kar(y, x, z, dx / l, dz / l); if (!e) continue; const a = e.d - y.h - e.o.h, c = a < .2 ? 0 : a < .9 ? 1 : a < 1.4 ? 2 : a < 3 ? 3 : 4; T[c] += l / n / 1000; if (c < 2) { const k = `${y.ad || 'adsiz'} ${Math.round(x / 200) * 200},${Math.round(z / 200) * 200}`; KT.set(k, (KT.get(k) || 0) + l / n); } } } }
    log(`iki govde arasi son durum (km; <0,2 / <0,9 / <1,4 / <3 / genis): ${T.map((v) => v.toFixed(1)).join(' / ')}`); log('dar kalanlar: ' + [...KT].sort((a, b) => b[1] - a[1]).slice(0, 14).map(([k, v]) => `${k}: ${v.toFixed(0)} m`).join('; ')); }
  log(`bolunmus yol govdeleri: ${S.length} yol, ${sabit.reduce((a, b) => a + b, 0)} birlesme noktasi, acilan ${say} nokta, ortalama ${(top / Math.max(1, say)).toFixed(2)} m, en cok ${enk.toFixed(2)} m`);
}
