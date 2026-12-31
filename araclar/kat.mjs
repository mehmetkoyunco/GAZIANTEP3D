// Kat sayisi haritada yazmayan binalar icin tahmin: kati yazili ~600 binadan bicimi, cevresi ve yeri en cok benzeyen 7 tanesinin ortancasi.
// Denendi (goruntu/_kat2.py, 800 m'lik mahalleler sirayla disarida birakilarak): bilinen binalarin %81'inde en cok 2 kat sasiyor. Uydu yukseklik modelinde (30 m) kat bilgisi yok.
const AG = { S: 1, pr: .24, n: .7, cov: 1, say: 1, es: .3, bit: .3, do: .3, ks: .3, r: 1, z: .42, yo: .1 }, G = 60, CEV = 230;
export function katKur(B, { UX, UZ, UB, doe, log, anaNokta }) {
  const t0 = Date.now(), N = Math.ceil(UB / G), kls = (v, a, b) => v < a ? a : v > b ? b : v, g = (x, z) => kls(Math.floor((z - UZ) / G), 0, N - 1) * N + kls(Math.floor((x - UX) / G), 0, N - 1);
  const dol = new Float32Array(N * N), say = new Float32Array(N * N), kar = Array.from({ length: N * N }, () => []), yk = Array.from({ length: N * N }, () => []), kose = new Map(), kn = (x, z) => Math.round(x * 5) * 1e6 + Math.round(z * 5);
  B.forEach((b, i) => { const c = g(b.x, b.z); dol[c] += b.S; say[c]++; kar[c].push(i); let P = 0; const r = b.r; for (let q = 0; q < r.length; q += 2) { const j = (q + 2) % r.length; P += Math.hypot(r[j] - r[q], r[j + 1] - r[q + 1]); const k = kn(r[q], r[q + 1]); kose.set(k, (kose.get(k) || 0) + 1); } b.cv = P; });
  for (let i = 0; i < anaNokta.length; i += 2) yk[g(anaNokta[i], anaNokta[i + 1])].push(i);
  const kom = (x, z, r, f) => { const i = Math.floor((x - UX) / G), j = Math.floor((z - UZ) / G); for (let q = -r; q <= r; q++) for (let p = -r; p <= r; p++) { const u = i + p, v = j + q; if (u >= 0 && v >= 0 && u < N && v < N) f(v * N + u); } };
  const ad = Object.keys(AG), M = ad.length, F = new Float32Array(B.length * M), ata = Int32Array.from(B, (_, i) => i), kok = (i) => { while (ata[i] !== i) i = ata[i] = ata[ata[i]]; return i; };
  B.forEach((b, i) => {
    let c = 0, s = 0, es = 0, yo = 130, bs = 0, bt = 0, bit = 0; const n = b.r.length / 2; for (let q = 0; q < b.r.length; q += 2) if (kose.get(kn(b.r[q], b.r[q + 1])) > 1) bit++;
    kom(b.x, b.z, 1, (q) => { c += dol[q]; s += say[q]; for (const e of yk[q]) yo = Math.min(yo, Math.hypot(anaNokta[e] - b.x, anaNokta[e + 1] - b.z)); });
    kom(b.x, b.z, 4, (q) => { for (const e of kar[q]) { const a = B[e]; if (a.S < 90 && b.S < 90) continue; const dx = a.x - b.x, dz = a.z - b.z; if (dx * dx + dz * dz > CEV * CEV || a === b) continue; if (Math.abs(a.S / b.S - 1) < .05 && Math.abs(a.cv / b.cv - 1) < .03 && Math.abs(a.r.length - b.r.length) < 6) { es++; if (b.S > 190 && b.S < 2600 && dx * dx + dz * dz < 14400 && Math.abs(a.S / b.S - 1) < .025 && Math.abs(a.cv / b.cv - 1) < .015) { const u = kok(i), v = kok(e); if (u !== v) ata[v] = u; } } if (a.S > 90) { bs += a.S; bt++; } } });
    const o = doe(b.r), v = { S: Math.log(b.S), pr: b.cv / Math.sqrt(b.S), n: Math.log(n), cov: c / (9 * G * G), say: Math.log(s + .5), es: Math.log(es + 1), bit: bit / n, do: o ? b.S / (o.a * o.b) : .8, ks: Math.log((bt ? bs / bt : b.S) + 20), r: Math.hypot(b.x, b.z) / 1000, z: b.z / 1000, yo: Math.log(yo + 10) };
    b.es = es; b.cov = v.cov; b.bit = v.bit; b.dolu = v.do; for (let q = 0; q < M; q++) F[i * M + q] = v[ad[q]];
  });
  const O = []; B.forEach((b, i) => { let k = parseInt(b.t['building:levels']); if (!(k > 0 && k < 40)) k = parseFloat(b.t.height) > 2 ? Math.round(parseFloat(b.t.height) / 3.1) : 0; if (k > 0 && k < 40 && b.S > 45) O.push([i, Math.log(k)]); });
  const mu = new Float64Array(M), sd = new Float64Array(M); for (const [i] of O) for (let q = 0; q < M; q++) mu[q] += F[i * M + q] / O.length; for (const [i] of O) for (let q = 0; q < M; q++) sd[q] += (F[i * M + q] - mu[q]) ** 2 / O.length;
  for (let q = 0; q < M; q++) sd[q] = AG[ad[q]] / (Math.sqrt(sd[q]) || 1); for (let i = 0; i < B.length; i++) for (let q = 0; q < M; q++) F[i * M + q] = (F[i * M + q] - mu[q]) * sd[q];
  const nO = O.length, X = new Float32Array(nO * M), Y = Float32Array.from(O, (o) => o[1]), K = 7, eD = new Float64Array(K), eY = new Float64Array(K); O.forEach(([i], j) => { for (let q = 0; q < M; q++) X[j * M + q] = F[i * M + q]; });
  const sab = new Set(O.map((o) => o[0]));
  B.forEach((b, i) => {
    if (sab.has(i)) { b.kt = 0; return; } eD.fill(1e9); let en = 1e9; const f = i * M;
    for (let j = 0; j < nO; j++) { let d = 0; const o = j * M; for (let q = 0; q < M && d < en; q++) { const e = F[f + q] - X[o + q]; d += e * e; } if (d >= en) continue; let p = K - 1; while (p > 0 && eD[p - 1] > d) { eD[p] = eD[p - 1]; eY[p] = eY[p - 1]; p--; } eD[p] = d; eY[p] = Y[j]; en = eD[K - 1]; }
    b.kt = Math.exp([...eY].sort((a, c) => a - c)[K >> 1]);
  });
  // birbirinin esi bloklar ayni sitenindir: katlari bir
  const kum = new Map(); B.forEach((b, i) => { if (b.S <= 190) return; const k = kok(i); if (!kum.has(k)) kum.set(k, []); kum.get(k).push(b); }); let nk = 0;
  for (const [k, L] of kum) { if (L.length < 3) continue; nk++; let s = 0, n = 0; const bil = L.map((b) => parseInt(b.t['building:levels'])).filter((v) => v > 0 && v < 40).sort((a, b) => a - b); for (const b of L) if (b.kt) { s += Math.log(b.kt); n++; } const v = bil.length ? bil[bil.length >> 1] : Math.exp(s / Math.max(n, 1)); for (const b of L) { b.kume = k + 1; b.kumeN = L.length; if (b.kt) b.kt = v; } }
  log?.(`kat tahmini: ogrenilen bina ${nO}, es blok kumesi ${nk}, ${((Date.now() - t0) / 1000).toFixed(1)} sn`);
}
