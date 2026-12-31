// Acik otoparklar: siniri haritadaki amenity=parking alani, ici asfalt, icindeki yollar haritadaki park yollari (parking_aisle).
// Park yerlerinin tek tek yeri haritada yoktur: 2,5 x 5 m'lik gercek olculerle, park yollarinin iki yanina; ic yolu cizilmemis alanda 6 m'lik yol + iki sira duzeniyle dizilir (temsili).
//   alanlar(sekil): [{ r, S, kod, dolu }]   kod: 5_zemin.py'nin doseme kodu (41-44: asfaltin yasi)
//   otoparkKur(...): cizgi [ax, az, bx, bz, genislik], araba, lamba
const EN = 2.5, BOY = 5, YOL = 3; // park yeri, park yolunun yari eni
const alanS = (r) => { let a = 0; for (let i = 0, n = r.length, j = n - 2; i < n; j = i, i += 2) a += r[j] * r[i + 1] - r[i] * r[j + 1]; return Math.abs(a / 2); };

export function otoparkAlan(sekil, temizle, rng, disarida) {
  const L = []; for (const s of sekil) { const t = s.t; if (t.amenity !== 'parking' || (t.building && t.building !== 'no') || /underground|multi|street|roof|carport|garage/.test(t.parking || '') || +t.layer < 0) continue; const r = temizle(s.r, 1); if (!r || alanS(r) < 120 || !disarida(r)) continue; const x = r[0], z = r[1], R = rng(Math.floor(x * 7 + z * 13)), S = alanS(r);
    const stad = Math.hypot(x + 69, z + 6387) < 420, hast = Math.hypot(x - 420, z - 5600) < 520 || Math.hypot(x + 5700, z - 2870) < 330, avm = [[-5637, 1611], [-1941, 372], [1574, -4346], [-209, -391]].some(([a, b]) => Math.hypot(x - a, z - b) < 320); // stadyumun otoparki mac disinda bos, hastane ve alisveris merkezininki dolu
    L.push({ r, S, no: s.w, kod: 41 + Math.floor(R() * 3.99), dolu: stad ? .10 : hast ? .84 : avm ? .70 : /private|permit/.test(t.access || '') ? .42 : .55, toprak: /dirt|unpaved|gravel|ground/.test(t.surface || '') }); }
  const k = L.map(({ r }) => { let a = 1e9, b = 1e9, c = -1e9, d = -1e9; for (let i = 0; i < r.length; i += 2) { a = Math.min(a, r[i]); c = Math.max(c, r[i]); b = Math.min(b, r[i + 1]); d = Math.max(d, r[i + 1]); } return [a, b, c, d]; }); L.forEach((o, i) => o.k = k[i]); return L;
}

export function otoparkKur(OTO, { yollar, icte, yolD, yolNo, duvarD, agYakin, agEkle, yapida, suda, icinde, yuk, koy, yonAci, arabaTur, rng, segU, cizgi, log }) {
  let nYer = 0, nAr = 0, nLa = 0, nCz = 0, nBos = 0; const H = 6, ic = yollar.map((y, i) => [y, i]).filter(([y]) => y.arac && y.c === 'service' && !y.gizli);
  for (const o of OTO) {
    if (o.toprak) continue; const { r, k, S } = o, R = rng(Math.floor(r[0] * 31 + r[1] * 17) + 5), G = new Map(), yer = [], gz = (x, z) => (Math.floor(x / H) + 4096) * 8192 + Math.floor(z / H) + 4096;
    const kenar = (x, z) => { let m = 1e9; for (let i = 0; i < r.length; i += 2) { const j = (i + 2) % r.length; m = Math.min(m, segU(x, z, r[i], r[i + 1], r[j], r[j + 1])); } return m; };
    // bir park yeri: orta, arabanin boyuna yonu u. pay: baska yerle ust uste binmesin
    const kesisir = (a, b) => { for (const [p, q] of [[a, b], [b, a]]) for (const [ux, uz, h] of [[p.ux, p.uz, BOY / 2], [-p.uz, p.ux, EN / 2]]) { const d = Math.abs((q.x - p.x) * ux + (q.z - p.z) * uz), e = Math.abs(q.ux * ux + q.uz * uz) * BOY / 2 + Math.abs(-q.uz * ux + q.ux * uz) * EN / 2; if (d > h + e - .06) return false; } return true; };
    const uygun = (x, z, ux, uz, L = yer, g = G) => {
      if (x < k[0] || z < k[1] || x > k[2] || z > k[3] || !icte(r, x, z)) return false; const wx = -uz, wz = ux;
      for (const [a, b] of [[-1, -1], [1, -1], [1, 1], [-1, 1], [0, -1], [0, 1], [-1, 0], [1, 0], [0, 0]]) { const X = x + ux * a * BOY / 2 + wx * b * EN / 2, Z = z + uz * a * BOY / 2 + wz * b * EN / 2; if (!icte(r, X, Z) || kenar(X, Z) < .12) return false; const d = yolD(X, Z); if (d < .8 || (d < 2.9 && !/^(service|footway|path|cycleway|pedestrian|track)$/.test(yollar[yolNo()].c))) return false; if (duvarD(X, Z) < .45) return false; }
      if (yapida(x, z, 2.6) || suda(x, z) || !icinde(x, z, 30)) return false; const y = { x, z, ux, uz }; for (let i = -1; i <= 1; i++) for (let j = -1; j <= 1; j++) for (const q of g.get(gz(x + i * H, z + j * H)) || []) if (Math.hypot(q.x - x, q.z - z) < 6 && kesisir(q, y)) return false; return true; };
    const ekle = (y, L = yer, g = G) => { L.push(y); const q = gz(y.x, y.z); (g.get(q) || g.set(q, []).get(q)).push(y); };
    // 1) haritadaki ic yollarin iki yani
    for (const [y, yi] of ic) { const P = y.p; let var_ = false; for (let i = 0; i < P.length; i += 2) if (P[i] > k[0] - 30 && P[i] < k[2] + 30 && P[i + 1] > k[1] - 30 && P[i + 1] < k[3] + 30) { var_ = true; break; } if (!var_ && !(P.length === 4)) continue;
      for (let i = 0; i + 3 < P.length; i += 2) { const dx = P[i + 2] - P[i], dz = P[i + 3] - P[i + 1], L = Math.hypot(dx, dz); if (L < 3) continue; const tx = dx / L, tz = dz / L; if (Math.max(P[i], P[i + 2]) < k[0] || Math.min(P[i], P[i + 2]) > k[2] || Math.max(P[i + 1], P[i + 3]) < k[1] || Math.min(P[i + 1], P[i + 3]) > k[3]) continue;
        for (const e of [1, -1]) { let s = EN / 2; while (s < L - .4) { const of = Math.max(YOL, y.h + .85) + BOY / 2, x = P[i] + tx * s - tz * of * e, z = P[i + 1] + tz * s + tx * of * e, ux = -tz * e, uz = tx * e; if (uygun(x, z, ux, uz)) { ekle({ x, z, ux, uz, s: yi * 2 + (e > 0 ? 1 : 0) }); s += EN; } else s += .5; } } } }
    // 2) ic yolu cizilmemis (ya da cok seyrek cizilmis) alan: 16 m'lik duzen, en cok yer veren dogrultu ve kayma
    if (yer.length * 27 < S * .42) {
      const kn = []; for (let i = 0; i < r.length; i += 2) { const j = (i + 2) % r.length, dx = r[j] - r[i], dz = r[j + 1] - r[i + 1], L = Math.hypot(dx, dz); if (L > 8) kn.push([L, dx / L, dz / L]); } kn.sort((a, b) => b[0] - a[0]); const yon = []; for (const [, a, b] of kn.slice(0, 3)) for (const d of [[a, b], [-b, a]]) if (!yon.some((q) => Math.abs(q[0] * d[0] + q[1] * d[1]) > .996)) yon.push(d);
      const mx = (k[0] + k[2]) / 2, mz = (k[1] + k[3]) / 2, yb = Math.hypot(k[2] - k[0], k[3] - k[1]) / 2 + 8, buyuk = S > 1300; let en = null;
      for (const [ex, ez] of yon) for (let f = 0; f < 16; f += S > 9000 ? 4 : 2) { const L = [], g = new Map(G); for (const [q, l] of G) g.set(q, l.slice());
        for (let v = -yb + f; v < yb; v += 16) for (const e of [1, -1]) { const w = v + e * (YOL + BOY / 2); let u = -yb; while (u < yb) { const x = mx + ex * u - ez * w, z = mz + ez * u + ex * w; if (x < k[0] || z < k[1] || x > k[2] || z > k[3]) { u += 1.25; continue; } const y0 = mx - ez * v, y1 = mz + ex * v; // sira ucunda donus yolu; onundeki yol da alanin icinde
              if ((!buyuk || (icte(r, x + ex * 6.6, z + ez * 6.6) && icte(r, x - ex * 6.6, z - ez * 6.6))) && icte(r, y0 + ex * u, y1 + ez * u) && uygun(x, z, -ez * e, ex * e, L, g)) { ekle({ x, z, ux: -ez * e, uz: ex * e, s: 1e6 + Math.round(v * 4 + e) }, L, g); u += EN; } else u += 1.25; } }
        if (!en || L.length > en.length) en = L; }
      if (en && en.length > 3) for (const y of en) ekle(y);
    }
    if (!yer.length) { nBos++; continue; }
    // cizgiler: yan yana iki yerin arasindaki cizgi bir kez
    const CZ = new Set(); for (const y of yer) { const wx = -y.uz, wz = y.ux; for (const e of [-1, 1]) { const x = y.x + wx * e * EN / 2, z = y.z + wz * e * EN / 2; let var_ = false; for (let i = -1; i <= 1 && !var_; i++) for (let j = -1; j <= 1; j++) if (CZ.has((Math.round(x / .4) + i) + ',' + (Math.round(z / .4) + j))) { var_ = true; break; } if (var_) continue; CZ.add(Math.round(x / .4) + ',' + Math.round(z / .4)); cizgi.push([x - y.ux * BOY / 2, z - y.uz * BOY / 2, x + y.ux * BOY / 2, z + y.uz * BOY / 2, .10]); nCz++; } }
    // aydinlatma: arabalarin burun hizasinda, iki yerin arasindaki cizginin ucunda
    const LA = []; for (const y of yer) { const x = y.x + y.ux * (BOY / 2 + .12) - y.uz * EN / 2, z = y.z + y.uz * (BOY / 2 + .12) + y.ux * EN / 2; if (LA.some(([a, b]) => Math.hypot(a - x, b - z) < 27) || agYakin(x, z, 1.2) || duvarD(x, z) < .5 || !icte(r, x, z)) continue; LA.push([x, z]); koy('lamba', x, yuk(x, z), z, yonAci(-y.ux, -y.uz), 1, 1, 1, 1, 1, 1, R()); agEkle(x, z); nLa++; }
    // arabalar: doluluk yer yer degisir, burun iceri ya da disari
    const F = R() * 6.28; for (const y of yer) { nYer++; const p = o.dolu * (1 + .45 * Math.sin(y.x / 17 + F) * Math.cos(y.z / 21 - F)); if (R() > p) continue; if ([-1.5, 0, 1.5].some((e) => agYakin(y.x + y.ux * e, y.z + y.uz * e, 1.15))) continue; const t = R() < .72 ? 1 : -1, x = y.x + y.ux * (R() - .5) * .3 - y.uz * (R() - .5) * .24, z = y.z + y.uz * (R() - .5) * .3 + y.ux * (R() - .5) * .24; koy('araba' + arabaTur(R()), x, yuk(x, z), z, yonAci(y.ux * t, y.uz * t) + (R() - .5) * .05, 1, 1, 1, R(), R(), R(), R()); nAr++; }
  }
  log(`otopark: ${OTO.length} alan (${(OTO.reduce((a, o) => a + o.S, 0) / 1e4).toFixed(1)} hektar), ${nYer} park yeri, ${nAr} araba, ${nLa} lamba, ${nCz} cizgi; yer sigmayan ${nBos}`); return nAr;
}
