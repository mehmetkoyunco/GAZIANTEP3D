// Haritadaki resmi mahalle sinirlari (boundary=administrative, admin_level=8): ad ve cokgen(ler). Kullanan: 4_sehir.mjs, goruntu/_mah.mjs
import fs from 'node:fs'; import path from 'node:path';
export function mahalleler(V) {
  const rd = (n, T) => { const b = fs.readFileSync(path.join(V, n)); return new T(b.buffer.slice(b.byteOffset, b.byteOffset + b.length)); };
  const dug = rd('dugum.f32', Float32Array), ref = rd('yol_ref.i32', Int32Array), bas = rd('yol_bas.i32', Int32Array), il = JSON.parse(fs.readFileSync(path.join(V, 'iliski.json'), 'utf8')), S = [];
  for (const r of il) {
    const t = r.t || {}; if (t.boundary !== 'administrative' || t.admin_level !== '8' || !t.name) continue;
    let K = r.m.filter(([w, k]) => w >= 0 && k !== 'inner').map(([w]) => Array.from(ref.subarray(bas[w], bas[w + 1]))).filter((k) => k.length > 1); const H = [];
    while (K.length) { // uc uca ekle; parca eksikse (harita kenarinda) en yakin ucla surer
      const h = K.shift().slice(); for (;;) { const e = h[h.length - 1]; if (e === h[0] && h.length > 3) break; let i = K.findIndex((k) => k[0] === e || k[k.length - 1] === e); if (i < 0) { let m = 260; K.forEach((k, q) => { for (const u of [k[0], k[k.length - 1]]) { const d = Math.hypot(dug[u * 2] - dug[e * 2], dug[u * 2 + 1] - dug[e * 2 + 1]); if (d < m) { m = d; i = q; } } }); }
        if (i < 0) break; const k = K.splice(i, 1)[0], ters = k[0] === e ? false : k[k.length - 1] === e ? true : Math.hypot(dug[k[0] * 2] - dug[e * 2], dug[k[0] * 2 + 1] - dug[e * 2 + 1]) > Math.hypot(dug[k[k.length - 1] * 2] - dug[e * 2], dug[k[k.length - 1] * 2 + 1] - dug[e * 2 + 1]); h.push(...(ters ? k.reverse() : k).slice(k[0] === e || k[k.length - 1] === e ? 1 : 0)); }
      H.push(h); }
    const P = H.filter((h) => h.length > 3).map((h) => { const p = []; for (const n of h) p.push(dug[n * 2], dug[n * 2 + 1]); return p; }); if (!P.length) continue;
    let x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9, A = 0; for (const p of P) for (let i = 0, n = p.length; i < n; i += 2) { const j = (i + 2) % n; A += p[i] * p[j + 1] - p[j] * p[i + 1]; x0 = Math.min(x0, p[i]); x1 = Math.max(x1, p[i]); z0 = Math.min(z0, p[i + 1]); z1 = Math.max(z1, p[i + 1]); }
    S.push({ ad: t.name.replace(/ Mahal+l?esi$/, ''), p: P, k: [x0, z0, x1, z1], A: Math.abs(A) / 2, eksik: r.eksik || 0 });
  }
  return S;
}
export const icte = (P, x, z) => { let c = false; for (const p of P) for (let i = 0, n = p.length, j = n - 2; i < n; j = i, i += 2) if ((p[i + 1] > z) !== (p[j + 1] > z) && x < (p[j] - p[i]) * (z - p[i + 1]) / (p[j + 1] - p[i + 1]) + p[i]) c = !c; return c; };
