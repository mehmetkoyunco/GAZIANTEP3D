// Hanlarin ve carsinin icindeki isik: her nokta icin gorunen gokyuzu, hep yanan lambalar, gece lambalari, gunesten dolayli gelen isik (gunesli yerden seken, isik geciren ortuden suzulen).
//   node araclar/18_han_isik.mjs <veri> [is sayisi]      veri/han_isik.bin -> veri/han_isik.u8 (ornek basina 4 bayt, karekok olcekli; 2. ve 3. bayt: 4 birim = 255)
import fs from 'node:fs'; import { Worker, isMainThread, workerData, parentPort } from 'node:worker_threads';
const ISIN = 24, SON = +(process.env.ISIK || 80), t0 = Date.now(), sn = () => ((Date.now() - t0) / 1000).toFixed(1) + ' sn';
function ac(H, SB) { let o = 0; const al = (T, n) => { const a = new T(SB, o, n); o += n * T.BYTES_PER_ELEMENT; return a; }; const { ucgen: nt, ornek: no, lamba: nl } = H; return { nt, no, nl, P: al(Float32Array, nt * 9), N: al(Float32Array, nt * 3), Y: al(Float32Array, nt), S: al(Float32Array, no * 3), Sn: al(Float32Array, no * 3), L: al(Float32Array, nl * 5), Tr: al(Uint8Array, nt) }; }
if (isMainThread) {
  const [V, IS = '3'] = process.argv.slice(2), B = fs.readFileSync(`${V}/han_isik.bin`), hb = B.readInt32LE(0), H = JSON.parse(B.subarray(4, 4 + hb)), SB = new SharedArrayBuffer(B.length - 4 - hb); new Uint8Array(SB).set(B.subarray(4 + hb)); const { nt, no, nl, P, Y } = ac(H, SB), pay = (T, n) => new T(new SharedArrayBuffer(n * T.BYTES_PER_ELEMENT));
  // kutu agaci: yuzey alani olcutu, 12 kova
  const idx = pay(Uint32Array, nt); for (let i = 0; i < nt; i++) idx[i] = i; const cx = new Float32Array(nt * 3); for (let i = 0; i < nt; i++) for (let k = 0; k < 3; k++) cx[i * 3 + k] = (P[i * 9 + k] + P[i * 9 + 3 + k] + P[i * 9 + 6 + k]) / 3;
  const mx = nt * 2 + 8, nk = pay(Float32Array, mx * 6), ni = pay(Int32Array, mx * 2); let nn = 1; const yig = [[0, 0, nt]], bos = () => [1e9, 1e9, 1e9, -1e9, -1e9, -1e9], al2 = (u) => { const x = u[3] - u[0], y = u[4] - u[1], z = u[5] - u[2]; return x < 0 ? 0 : x * y + y * z + z * x; };
  while (yig.length) {
    const [n, a, b] = yig.pop(), k = bos(), c = bos(); for (let q = a; q < b; q++) { const i = idx[q]; for (let e = 0; e < 3; e++) { for (let v = 0; v < 9; v += 3) { const w = P[i * 9 + v + e]; if (w < k[e]) k[e] = w; if (w > k[e + 3]) k[e + 3] = w; } const w = cx[i * 3 + e]; if (w < c[e]) c[e] = w; if (w > c[e + 3]) c[e + 3] = w; } }
    for (let e = 0; e < 3; e++) { nk[n * 6 + e] = k[e] - 1e-4; nk[n * 6 + 3 + e] = k[e + 3] + 1e-4; } const m = b - a; if (m <= 4) { ni[n * 2] = -a - 1; ni[n * 2 + 1] = m; continue; }
    let e = 0; for (let q = 1; q < 3; q++) if (c[q + 3] - c[q] > c[e + 3] - c[e]) e = q; const d = c[e + 3] - c[e]; let o = a;
    if (d > 1e-6) {
      const K = 12, say = new Int32Array(K), bk = Array.from({ length: K }, bos), kv = (i) => Math.min(K - 1, Math.floor((cx[i * 3 + e] - c[e]) / d * K)), kat = (u, w) => { for (let v = 0; v < 3; v++) { if (w[v] < u[v]) u[v] = w[v]; if (w[v + 3] > u[v + 3]) u[v + 3] = w[v + 3]; } };
      for (let q = a; q < b; q++) { const i = idx[q], j = kv(i), u = bk[j]; say[j]++; for (let v = 0; v < 9; v++) { const w = P[i * 9 + v], z = v % 3; if (w < u[z]) u[z] = w; if (w > u[z + 3]) u[z + 3] = w; } }
      const sag = new Float64Array(K); let u = bos(), s = 0; for (let q = K - 1; q > 0; q--) { kat(u, bk[q]); s += say[q]; sag[q] = s ? al2(u) * s : 0; } u = bos(); s = 0; let en = 1e30, ek = 1; for (let q = 0; q < K - 1; q++) { kat(u, bk[q]); s += say[q]; const f = (s ? al2(u) * s : 0) + sag[q + 1]; if (s && s < m && f < en) { en = f; ek = q + 1; } }
      for (let q = a; q < b; q++) { const t = idx[q]; if (kv(t) < ek) { idx[q] = idx[o]; idx[o++] = t; } }
    }
    if (o === a || o === b) o = (a + b) >> 1; const l = nn; nn += 2; ni[n * 2] = l; ni[n * 2 + 1] = 0; yig.push([l, a, o], [l + 1, o, b]);
  }
  const vur = pay(Int32Array, nt * ISIN), D = pay(Float32Array, nt * 4), E = pay(Float32Array, nt * 4), son = pay(Uint8Array, no * 4), say = pay(Int32Array, 2); console.log(`agac ${nn} dugum, ${sn()}`);
  const W = Array.from({ length: +IS }, () => new Worker(new URL(import.meta.url), { workerData: { H, SB, idx, nk, ni, vur, D, E, son, say } })), adim = async (is) => { say[0] = 0; await Promise.all(W.map((w) => new Promise((r, h) => { w.once('message', r); w.once('error', h); w.postMessage(is); }))); };
  await adim('ucgen'); console.log(`dogrudan isik ${sn()}`); let A = Float32Array.from(D), C = new Float32Array(nt * 4);
  for (let k = 0; k < 4; k++) { for (let i = 0; i < nt; i++) for (let c = 0; c < 4; c++) { let s = 0; for (let q = 0; q < ISIN; q++) { const h = vur[i * ISIN + q]; if (h >= 0) s += A[h * 4 + c] * Y[h]; } C[i * 4 + c] = D[i * 4 + c] + s / ISIN; } [A, C] = [C, A]; }
  { // nereden ne gorunur: her goz karesi (5 m) icin gorunen esya hucreleri ve insanlar -> veri/han_gor.bin (gecerli mi + bit dizileri)
    const Q = fs.readFileSync(`${V}/han_hedef.bin`), qb = Q.readInt32LE(0), QH = JSON.parse(Q.subarray(4, 4 + qb)), QS = new SharedArrayBuffer(Q.length - 4 - qb); new Uint8Array(QS).set(Q.subarray(4 + qb)); const ne = QH.kare.reduce((a, k) => a + k[2] * k[3], 0), rb = (QH.hucre + QH.kisi + 7) >> 3, cik = pay(Uint8Array, ne * (1 + rb));
    await adim({ is: 'gor', QH, QS, cik, ne, rb }); fs.writeFileSync(`${V}/han_gor.bin`, cik); console.log(`gorunurluk: ${ne} goz karesi, ${QH.hucre} hucre, ${QH.kisi} insan, ${sn()}`); if (process.env.YALNIZ === 'gor') process.exit(0);
  }
  { // her 0.5 m'de en ustteki yuzeyin kotu (cam ortuler de sayilir): kar ve yagmur catinin, tonozun, tentenin altina girmez -> veri/han_ust.f32
    const zk = JSON.parse(fs.readFileSync(`${V}/han_ham.json`)).zemin, W0 = Math.max(...zk.map((k) => k.W)), H1 = zk.reduce((a, k) => Math.max(a, k.H0 + k.H), 0), ust = pay(Float32Array, W0 * H1).fill(-1e3);
    await adim({ is: 'ust', zk, W0, H1, ust }); fs.writeFileSync(`${V}/han_ust.f32`, ust); console.log(`en ust yuzey: ${W0} x ${H1}, ${sn()}`); if (process.env.YALNIZ === 'ust') process.exit(0);
  }
  E.set(A); await adim('ornek'); fs.writeFileSync(`${V}/han_isik.u8`, son); const ort = [0, 0, 0, 0]; for (let i = 0; i < no * 4; i++) ort[i & 3] += son[i]; console.log(`bitti: ${nt} ucgen, ${no} ornek, ${nl} lamba; ortalama ${ort.map((v) => (v / no).toFixed(0))}; ${sn()}`); for (const w of W) w.terminate();
} else {
  const { H, SB, idx, nk, ni, vur, D, E, son, say } = workerData, { nt, no, nl, P, N, Y, S, Sn, L, Tr } = ac(H, SB), yig = new Int32Array(96), yu = new Float32Array(96); let tP = 1, gec = 1, tG = 1e9;
  // isin: en yakin vurus (ucgen no) ya da -1; isik geciren ortuler gecilir, gec'te iz birakir
  function isin(ox, oy, oz, dx, dy, dz, en, golge) {
    const ix = 1 / (dx || 1e-12), iy = 1 / (dy || 1e-12), iz = 1 / (dz || 1e-12); let sp = 0, h = -1, n = 0; gec = 0; let gt = 1e9;
    for (;;) {
      const l = ni[n * 2];
      if (l >= 0) { // iki cocuk: yakin olan once
        let k = l * 6, x0 = (nk[k] - ox) * ix, x1 = (nk[k + 3] - ox) * ix, y0 = (nk[k + 1] - oy) * iy, y1 = (nk[k + 4] - oy) * iy, z0 = (nk[k + 2] - oz) * iz, z1 = (nk[k + 5] - oz) * iz, w; if (x0 > x1) { w = x0; x0 = x1; x1 = w; } if (y0 > y1) { w = y0; y0 = y1; y1 = w; } if (z0 > z1) { w = z0; z0 = z1; z1 = w; }
        let a = x0 > y0 ? x0 : y0; if (z0 > a) a = z0; if (a < 0) a = 0; let b = x1 < y1 ? x1 : y1; if (z1 < b) b = z1; if (en < b) b = en; const v0 = a <= b, a0 = a;
        k += 6; x0 = (nk[k] - ox) * ix; x1 = (nk[k + 3] - ox) * ix; y0 = (nk[k + 1] - oy) * iy; y1 = (nk[k + 4] - oy) * iy; z0 = (nk[k + 2] - oz) * iz; z1 = (nk[k + 5] - oz) * iz; if (x0 > x1) { w = x0; x0 = x1; x1 = w; } if (y0 > y1) { w = y0; y0 = y1; y1 = w; } if (z0 > z1) { w = z0; z0 = z1; z1 = w; }
        a = x0 > y0 ? x0 : y0; if (z0 > a) a = z0; if (a < 0) a = 0; b = x1 < y1 ? x1 : y1; if (z1 < b) b = z1; if (en < b) b = en;
        if (v0) { if (a <= b) { if (a0 <= a) { yu[sp] = a; yig[sp++] = l + 1; n = l; } else { yu[sp] = a0; yig[sp++] = l; n = l + 1; } } else n = l; continue; } if (a <= b) { n = l + 1; continue; }
        do { if (!sp) { tP = en; gec = gt < en ? 1 : 0; tG = gt; return h; } n = yig[--sp]; } while (yu[sp] > en); continue;
      }
      for (let q = -l - 1, s = q + ni[n * 2 + 1]; q < s; q++) {
        const i = idx[q], p = i * 9, ax = P[p], ay = P[p + 1], az = P[p + 2], e1 = P[p + 3] - ax, e2 = P[p + 4] - ay, e3 = P[p + 5] - az, f1 = P[p + 6] - ax, f2 = P[p + 7] - ay, f3 = P[p + 8] - az, px = dy * f3 - dz * f2, py = dz * f1 - dx * f3, pz = dx * f2 - dy * f1, det = e1 * px + e2 * py + e3 * pz; if (det > -1e-10 && det < 1e-10) continue; const iv = 1 / det, tx = ox - ax, ty = oy - ay, tz = oz - az, u = (tx * px + ty * py + tz * pz) * iv; if (u < -1e-5 || u > 1.00001) continue; const qx = ty * e3 - tz * e2, qy = tz * e1 - tx * e3, qz = tx * e2 - ty * e1, v = (dx * qx + dy * qy + dz * qz) * iv; if (v < -1e-5 || u + v > 1.00001) continue; const t = (f1 * qx + f2 * qy + f3 * qz) * iv; if (t < 1e-3 || t > en) continue;
        if (Tr[i]) { if (t < gt) gt = t; continue; } if (golge) return i; en = t; h = i;
      }
      do { if (!sp) { tP = en; gec = gt < en ? 1 : 0; tG = gt; return h; } n = yig[--sp]; } while (yu[sp] > en);
    }
  }
  const r01 = (i, q) => { let h = Math.imul(i ^ 0x9e3779b9, 0x85ebca6b) ^ Math.imul(q + 77, 0xc2b2ae35); h ^= h >>> 15; h = Math.imul(h, 0x27d4eb2f); h ^= h >>> 13; return (h >>> 0) / 4294967296; };
  // kosinus dagilimli yon demeti (altin oran, nokta basina dondurulmus)
  function yon(nx, ny, nz, q, n, d1, d2, o) { const u = (q + d1) / n, f = (q * .61803398875 + d2) * 6.28318530718, r = Math.sqrt(u), z = Math.sqrt(1 - u), x = r * Math.cos(f), y = r * Math.sin(f), s = nz >= 0 ? 1 : -1, a = -1 / (s + nz), b = nx * ny * a; o[0] = x * (1 + s * nx * nx * a) + y * b + z * nx; o[1] = x * s * b + y * (s + ny * ny * a) + z * ny; o[2] = -x * s * nx - y * ny + z * nz; }
  function lamba(x, y, z, nx, ny, nz, o) { o[0] = o[1] = 0; for (let k = 0; k < nl; k++) { const j = k * 5, dx = L[j] - x, dy = L[j + 1] - y, dz = L[j + 2] - z, m = dx * dx + dy * dy + dz * dz; if (m > 100) continue; const l = Math.sqrt(m), c = (dx * nx + dy * ny + dz * nz) / l; if (c <= .01) continue; const s = Math.max(0, 1 - m / 100), g = L[j + 3] * c * s * s / (m + .25) / 3.14159; if (g < .002) continue; if (isin(x, y, z, dx / l, dy / l, dz / l, l - .16, true) >= 0) continue; o[L[j + 4] > .5 ? 1 : 0] += g; } }
  const o = [0, 0, 0], g = [0, 0];
  function gorunur({ QH, QS, cik, ne, rb }) {
    const nm = QH.mal, nh = QH.hucre, nk = QH.kisi, hi = new Int32Array(QS, 0, nm), hm = new Float32Array(QS, nm * 4, nh * 5), kp = new Float32Array(QS, nm * 4 + nh * 20, nk * 3), yk = new Float32Array(QS, nm * 4 + nh * 20 + nk * 12), bas = new Int32Array(nh + 1), sira = new Int32Array(nm), NG = 48, G = new Float32Array(NG * 3);
    for (let i = 0; i < nm; i++) bas[hi[i] + 1]++; for (let i = 0; i < nh; i++) bas[i + 1] += bas[i]; { const o = bas.slice(); for (let i = 0; i < nm; i++) sira[o[hi[i]]++] = QH.izM + i; }
    const acikmi = (j, x, y, z) => { const a = G[j * 3], b = G[j * 3 + 1], c = G[j * 3 + 2], dx = x - a, dy = y - b, dz = z - c, l = Math.hypot(dx, dy, dz) || 1e-6; return isin(a, b, c, dx / l, dy / l, dz / l, l - .12, true) < 0; }, YN = [[0, 1, 0], [1, 0, 0], [-1, 0, 0], [0, 0, 1], [0, 0, -1]];
    for (;;) {
      const a = Atomics.add(say, 0, 16); if (a >= ne) return;
      for (let e = a; e < Math.min(ne, a + 16); e++) {
        let k = 0, t = e, yo = 0; while (t >= QH.kare[k][2] * QH.kare[k][3]) { t -= QH.kare[k][2] * QH.kare[k][3]; yo += (QH.kare[k][2] + 1) * (QH.kare[k][3] + 1); k++; } const [x0, z0, w] = QH.kare[k], i = t % w, j = (t - i) / w, q = yo + j * (w + 1) + i, X = x0 + i * 5, Z = z0 + j * 5; let n = 0;
        for (let d = 0; d < NG * 2 && n < NG; d++) { // gozun yeri: kare icinde rastgele, yerden 0.9 - 4.4 m
          const u = r01(e, d * 3 + 11), v = r01(e, d * 3 + 12), y0 = yk[q] * (1 - u) * (1 - v) + yk[q + 1] * u * (1 - v) + yk[q + w + 1] * (1 - u) * v + yk[q + w + 2] * u * v, x = X + u * 5, y = y0 + .9 + 3.5 * r01(e, d * 3 + 13), z = Z + v * 5; let ic = 0;
          for (const [p, r, s] of YN) { const h = isin(x, y, z, p, r, s, 60, false); if (h >= 0 && p * N[h * 3] + r * N[h * 3 + 1] + s * N[h * 3 + 2] > .05) ic++; } if (ic > 2) continue; G[n * 3] = x; G[n * 3 + 1] = y; G[n * 3 + 2] = z; n++; }
        if (n < 3) continue; cik[e] = 1; const o = ne + e * rb, ox = X + 2.5, oz = Z + 2.5;
        for (let h = 0; h < nh; h++) { const p = h * 5, u = Math.hypot(hm[p] - ox, hm[p + 2] - oz); if (u > hm[p + 4] + hm[p + 3] + 4) continue; const b = bas[h], m = bas[h + 1] - b; for (let d = 0; d < NG; d++) { const s = sira[b + Math.floor(r01(e * 7 + h, d + 500) * m)] * 3; if (acikmi(d % n, S[s], S[s + 1] + .04, S[s + 2])) { cik[o + (h >> 3)] |= 128 >> (h & 7); break; } } }
        for (let h = 0; h < nk; h++) { const p = h * 3; if (Math.hypot(kp[p] - ox, kp[p + 2] - oz) > 114) continue; for (let d = 0; d < NG; d++) if (acikmi(d % n, kp[p] + (r01(h, d) - .5) * .5, kp[p + 1] - (d % 3) * .42, kp[p + 2] + (r01(h, d + 99) - .5) * .5)) { const b = nh + h; cik[o + (b >> 3)] |= 128 >> (b & 7); break; } }
      }
    }
  }
  function enust({ zk, W0, H1, ust }) {
    for (;;) {
      const j = Atomics.add(say, 0, 1); if (j >= H1) return; const k = zk.find((q) => j >= q.H0 && j < q.H0 + q.H); if (!k) continue;
      for (let i = 0; i < k.W; i++) { const h = isin(k.lo[0] + (i + .5) * .5, 90, k.lo[1] + (j - k.H0 + .5) * .5, 0, -1, 0, 400, false), t = Math.min(h < 0 ? 1e9 : tP, tG); if (t < 400) ust[j * W0 + i] = 90 - t; }
    }
  }
  parentPort.on('message', (is) => {
    if (is.is === 'gor') { gorunur(is); parentPort.postMessage(1); return; }
    if (is.is === 'ust') { enust(is); parentPort.postMessage(1); return; }
    for (;;) {
      const a = Atomics.add(say, 0, 512), n = is === 'ucgen' ? nt : no; if (a >= n) break;
      for (let i = a, b = Math.min(n, a + 512); i < b; i++) {
        if (is === 'ucgen') {
          const p = i * 9, nx = N[i * 3], ny = N[i * 3 + 1], nz = N[i * 3 + 2], x = (P[p] + P[p + 3] + P[p + 6]) / 3 + nx * .02, y = (P[p + 1] + P[p + 4] + P[p + 7]) / 3 + ny * .02, z = (P[p + 2] + P[p + 5] + P[p + 8]) / 3 + nz * .02, d1 = r01(i, 1), d2 = r01(i, 2); let gk = 0, or = 0;
          if (Tr[i]) { for (let q = 0; q < ISIN; q++) vur[i * ISIN + q] = -1; continue; }
          for (let q = 0; q < ISIN; q++) { yon(nx, ny, nz, q, ISIN, d1, d2, o); const h = isin(x, y, z, o[0], o[1], o[2], 400, false); vur[i * ISIN + q] = h; if (h < 0 && o[1] > -.02) { if (gec) or++; else gk++; } }
          lamba(x, y, z, nx, ny, nz, g); D[i * 4] = gk / ISIN; D[i * 4 + 1] = g[0]; D[i * 4 + 2] = g[1]; D[i * 4 + 3] = or / ISIN * .30 + gk / ISIN * (ny > .5 ? .70 : ny > -.2 ? .24 : 0); /* gunesin vurdugu pay */
        } else {
          const j = i * 3, x = S[j], y = S[j + 1], z = S[j + 2], nx = Sn[j], ny = Sn[j + 1], nz = Sn[j + 2], d1 = r01(i, 3), d2 = r01(i, 4); let a0 = 0, a1 = 0, a2 = 0, a3 = 0, ic = 0;
          for (let q = 0; q < SON; q++) {
            yon(nx, ny, nz, q, SON, d1, d2, o); const h = isin(x, y, z, o[0], o[1], o[2], 400, false); if (h < 0) { if (o[1] > -.02) { if (gec) a3 += .30; else a0++; } continue; }
            if (o[0] * N[h * 3] + o[1] * N[h * 3 + 1] + o[2] * N[h * 3 + 2] > .05) { ic++; continue; } const e = h * 4, r = Y[h]; a0 += E[e] * r; a1 += E[e + 1] * r; a2 += E[e + 2] * r; a3 += E[e + 3] * r;
          }
          if (ic > SON * .30) { son[i * 4 + 3] = 1; son[i * 4] = son[i * 4 + 1] = son[i * 4 + 2] = 0; continue; } /* tasin, topragin icinde: komsularindan doldurulur (19_han_yaz.py) */ const m = SON - ic; lamba(x, y, z, nx, ny, nz, g); a0 /= m; a1 = a1 / m + g[0]; a2 = a2 / m + g[1]; a1 /= 1 + .18 * a1; a2 /= 1 + .55 * a2; /* fenerin dibi bembeyaz yanmasin */ a3 /= m; son[i * 4] = Math.min(255, Math.sqrt(Math.min(1, a0)) * 255 + .5); son[i * 4 + 1] = Math.min(255, Math.sqrt(a1 / 4) * 255 + .5); son[i * 4 + 2] = Math.min(255, Math.sqrt(a2 / 4) * 255 + .5); { const v = Math.min(255, Math.sqrt(Math.min(1, a3)) * 255 + .5); son[i * 4 + 3] = v < 2 ? 0 : v; }
        }
      }
    }
    parentPort.postMessage(1);
  });
}
