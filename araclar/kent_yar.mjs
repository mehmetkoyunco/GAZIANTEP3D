// Buyuk yapi modellerinin ortak parcalari (KentAg uzerine): kat kat bolgelere ayrilan duvarlar, duz cati, parapet, korkuluk, sundurma, yazi
import { tasarim } from './tasar.mjs'; import { TIP } from './kent_ag.mjs';
export const alanI = (R) => { let s = 0; for (let i = 0; i < R.length; i++) { const p = R[i], q = R[(i + 1) % R.length]; s += p[0] * q[1] - p[1] * q[0]; } return s / 2; };
export const orta = (R) => [R.reduce((s, p) => s + p[0], 0) / R.length, R.reduce((s, p) => s + p[1], 0) / R.length];
export const birim2 = (a, b) => { const L = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1; return [(b[0] - a[0]) / L, (b[1] - a[1]) / L]; };
export const ileri = (p, d, s, n = [0, 0], o = 0) => [p[0] + d[0] * s + n[0] * o, p[1] + d[1] * s + n[1] * o];
export function kulakKes(R) { // basit cokgen -> ucgen dizinleri
  const n = R.length, A = alanI(R) > 0 ? 1 : -1, I = [...Array(n).keys()], T = [], c = (a, b, d) => ((b[0] - a[0]) * (d[1] - a[1]) - (b[1] - a[1]) * (d[0] - a[0])) * A; let tur = 0;
  while (I.length > 3 && tur < 4000) { let bul = false; for (let i = 0; i < I.length; i++) { const p = I[(i + I.length - 1) % I.length], q = I[i], r = I[(i + 1) % I.length]; if (c(R[p], R[q], R[r]) <= 1e-9) continue; let ic = false; for (const k of I) if (k !== p && k !== q && k !== r && c(R[p], R[q], R[k]) >= -1e-9 && c(R[q], R[r], R[k]) >= -1e-9 && c(R[r], R[p], R[k]) >= -1e-9) { ic = true; break; } if (ic) continue; T.push(p, q, r); I.splice(i, 1); bul = true; break; } if (!bul) { I.splice(0, 1); } tur++; }
  if (I.length === 3) T.push(...I); return T;
}
export const otele = (R, d) => { const A = alanI(R) > 0 ? 1 : -1, n = R.length; return R.map((p, i) => { const a = birim2(R[(i + n - 1) % n], p), b = birim2(p, R[(i + 1) % n]), n1 = [a[1] * A, -a[0] * A], n2 = [b[1] * A, -b[0] * A], q = 1 + n1[0] * n2[0] + n1[1] * n2[1], k = q < .3 ? d / .3 : d / q; return [p[0] + (n1[0] + n2[0]) * k, p[1] + (n1[1] + n2[1]) * k]; }); }; // disari +
export const yapici = (Y, g) => { const M = new Yapici(Y, g); M.taban = 1; return M; };
export class Yapici {
  constructor(Y, g0) { this.Y = Y; this.g = g0; }
  // a-b arasi dik yuz; n disari normal [x,z]; o: {t tasarim..} ya da {boya, tip}. y'ler zeminden metre
  yuz(a, b, y0, y1, n, o) {
    if (this.taban && y0 < -.3 && y1 > .5 && o.v === undefined && !o.kor && !o.boya) { this.yuz(a, b, y0, 0, n, { ...o, kor: 1 }); y0 = 0; } // zeminin altina inen kisim kor: kat duzeni zeminden baslar
    const T = [n[1], -n[0]]; if ((b[0] - a[0]) * T[0] + (b[1] - a[1]) * T[1] < 0) [a, b] = [b, a]; const L = Math.hypot(b[0] - a[0], b[1] - a[1]); if (L < .02 || y1 - y0 < .02) return; const g = this.g, P = [[a[0], g + y0, a[1]], [b[0], g + y0, b[1]], [b[0], g + y1, b[1]], [a[0], g + y1, a[1]]], N = [n[0], 0, n[1]];
    if (o.boya) return this.Y.yuz(P, N, o.boya, o.tip ?? 128, [[0, y0], [L, y0], [L, y1], [0, y1]]); const t = tasarim(o.t), ib = o.bay ?? t.bay, k = Math.max(1, Math.round(L / ib)), bay = o.sabit ? ib : L / k, v = o.v ?? 0, h = y1 - y0;
    this.Y.cephe(P, N, [[0, v], [L, v], [L, v + h], [0, v + h]], { zem: o.zem ?? 0, yer: v > 0 || y0 > .5 ? -7.9 : 0, ...o, bay, H: o.H ?? v + h, L, kor: o.kor || L < (o.enaz ?? 2.2) });
  }
  // cokgen govde: Z bolgeler [{y0,y1,...}], k(i,L,n,a,b): null atla | dizi baska bolgeler | undefined ayni
  govde(R, Z, k = null) { const A = alanI(R) > 0 ? 1 : -1; for (let i = 0; i < R.length; i++) { const a = R[i], b = R[(i + 1) % R.length], d = birim2(a, b), n = [d[1] * A, -d[0] * A], L = Math.hypot(b[0] - a[0], b[1] - a[1]); let z = k ? k(i, L, n, a, b) : undefined; if (z === null) continue; for (const q of z || Z) this.yuz(a, b, q.y0, q.y1, n, q); } }
  cati(R, y, renk = [150, 150, 146], tip = TIP.beton) { this.Y.yuz(R.map((p) => [p[0], this.g + y, p[1]]), [0, 1, 0], renk, tip, null, kulakKes(R)); }
  // R'nin ust kenarini saran tasma bant (sacak, korniş)
  bant(R, y0, y1, d, renk, ust = null) { this.tabla(otele(R, d), y0, y1, renk, ust); }
  alt(R, y, renk = [220, 220, 216], tip = 128) { this.Y.yuz(R.map((p) => [p[0], this.g + y, p[1]]), [0, -1, 0], renk, tip, null, kulakKes(R)); }
  parapet(R, yc, y1, renk, kal = .3) { const I = otele(R, -kal), A = alanI(R) > 0 ? 1 : -1, g = this.g; for (let i = 0; i < R.length; i++) { const j = (i + 1) % R.length, d = birim2(R[i], R[j]), n = [-d[1] * A, d[0] * A]; this.Y.yuz([[R[i][0], g + y1, R[i][1]], [R[j][0], g + y1, R[j][1]], [I[j][0], g + y1, I[j][1]], [I[i][0], g + y1, I[i][1]]], [0, 1, 0], renk, 128); this.Y.yuz([[I[i][0], g + yc, I[i][1]], [I[j][0], g + yc, I[j][1]], [I[j][0], g + y1, I[j][1]], [I[i][0], g + y1, I[i][1]]], [n[0], 0, n[1]], renk, 128); } }
  tabla(R, y0, y1, renk, ust = null) { const A = alanI(R) > 0 ? 1 : -1; for (let i = 0; i < R.length; i++) { const j = (i + 1) % R.length, d = birim2(R[i], R[j]); this.yuz(R[i], R[j], y0, y1, [d[1] * A, -d[0] * A], { boya: renk }); } this.cati(R, y1, ust || renk, 128); this.alt(R, y0, renk); } // sundurma, sacak
  kutu(x, z, d, en, gen, y0, y1, renk, tip = 128, alt = 0) { this.Y.kutu(x, z, d[0], d[1], en, gen, this.g + y0, this.g + y1, renk, tip, alt); }
  kolon(x, z, r, y0, y1, renk, n = 12, tip = 128) { this.Y.donel(x, z, [[r, this.g + y0], [r, this.g + y1]], n, renk, tip); }
  cizgi(L, r, renk, n = 4, ek = {}) { this.Y.boru(L.map((p) => [p[0], this.g + p[1], p[2]]), r, n, renk, { kapak: false, ...ek }); }
  yazi(m, x, y, z, n, boy, en, renk, isik = .5, kal = .3, kalin = 0) { (this.Y.yazilar ??= []).push({ ...(kalin ? { b: 1 } : {}), m, x: +x.toFixed(2), y: +(this.g + y).toFixed(2), z: +z.toFixed(2), n: [+n[0].toFixed(4), +n[1].toFixed(4)], boy, en, r: renk, i: isik, k: kal }); }
  daire(x, z, y, n, r, renk, kal = .25, cerceve = null) { const X = [n[1], -n[0]], q = (o, R) => Array.from({ length: 24 }, (_, i) => { const t = i / 24 * 2 * Math.PI; return [x + X[0] * Math.cos(t) * R + n[0] * o, this.g + y + Math.sin(t) * R, z + X[1] * Math.cos(t) * R + n[1] * o]; }); if (cerceve) this.Y.yuz(q(kal - .02, r * 1.12), [n[0], 0, n[1]], cerceve, 128); this.Y.yuz(q(kal, r), [n[0], 0, n[1]], renk, 128); this.Y.yuz(q(-.02, r * 1.12), [-n[0], 0, -n[1]], cerceve || renk, 128); }
}
