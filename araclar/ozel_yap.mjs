// Ozel yapilarin (b.oz) govdesini orer: duvarlar ozel.gdshader icin ayri yuzeye, cati, sacak, makine, helikopter pisti, besik ve testere catilar cati yuzeyine.
// cati yuzeyinin tipi: 0 beton, 96 cam, 128 duz boya, 160 oluklu sac (u: oluklara dik), 255 kiremit
import { tasarim, TNO2 } from './tasar.mjs'; import { sanayiNo, sanayiKapi, sanIc, camekan, dukkanOnu, ON } from './isletme.mjs';
export function ozelYapKur(K) {
  const { duvar, yuzey, dort, koy, kulak, doe, yuk, icte, segU, kenarlar, binada, gorunmez, kare, bosKare, yonAci, kls, kutu, rng, stat, yolD, adlar } = K, CARS = [39, 45, 66, 63, 43, 69, 144, 148, 60, 87, 39, 46]; // alisveris merkezi tabelalari: ozel.gdshader'daki TR ile ayni sirada (giyim, kozmetik, mobilya, beyaz esya, spor giyim, zuccaciye, kafe, burger, telefon, oyuncak, giyim, optik)
  const GRI = [172, 175, 176], BETON = [198, 194, 186], KOYU = [78, 82, 86];
  const normal = (p) => { const u = [0, 1, 2].map((q) => p[1][q] - p[0][q]), v = [0, 1, 2].map((q) => p[p.length - 1][q] - p[0][q]); let n = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]; const L = Math.hypot(...n) || 1; return n.map((q) => q / L); };
  const yukari = (n) => n[1] < 0 ? n.map((v) => -v) : n;
  function kut3(P, x, z, dx, dz, a, g, y0, y1, renk, tip = 128, alt = false) { // donuk kutu: (dx,dz) boyunca a, enine g
    const nx = -dz, nz = dx, A = (u, v, y) => [x + dx * u + nx * v, y, z + dz * u + nz * v], h = a / 2, w = g / 2;
    dort(P, [A(-h, w, y0), A(h, w, y0), A(h, w, y1), A(-h, w, y1)], null, renk, tip, [nx, 0, nz]); dort(P, [A(-h, -w, y0), A(h, -w, y0), A(h, -w, y1), A(-h, -w, y1)], null, renk, tip, [-nx, 0, -nz]);
    dort(P, [A(h, -w, y0), A(h, w, y0), A(h, w, y1), A(h, -w, y1)], null, renk, tip, [dx, 0, dz]); dort(P, [A(-h, -w, y0), A(-h, w, y0), A(-h, w, y1), A(-h, -w, y1)], null, renk, tip, [-dx, 0, -dz]);
    dort(P, [A(-h, -w, y1), A(h, -w, y1), A(h, w, y1), A(-h, w, y1)], null, renk, tip, [0, 1, 0]); if (alt) dort(P, [A(-h, -w, y0), A(h, -w, y0), A(h, w, y0), A(-h, w, y0)], null, renk, tip, [0, -1, 0]);
  }
  function silindir(P, x, z, r, y0, y1, n, renk, tip = 128, kapak = true) {
    for (let i = 0; i < n; i++) { const a = i / n * 2 * Math.PI, b = (i + 1) / n * 2 * Math.PI, m = (a + b) / 2; dort(P, [[x + Math.cos(a) * r, y0, z + Math.sin(a) * r], [x + Math.cos(b) * r, y0, z + Math.sin(b) * r], [x + Math.cos(b) * r, y1, z + Math.sin(b) * r], [x + Math.cos(a) * r, y1, z + Math.sin(a) * r]], null, renk, tip, [Math.cos(m), 0, Math.sin(m)]); }
    if (kapak) disk(P, x, z, 0, r, y1, n, renk, tip);
  }
  function disk(P, x, z, r0, r1, y, n, renk, tip = 128) { // yatay daire ya da halka
    const pts = [], tri = []; if (r0 <= 0) { pts.push([x, y, z]); for (let i = 0; i < n; i++) { const a = i / n * 2 * Math.PI; pts.push([x + Math.cos(a) * r1, y, z + Math.sin(a) * r1]); tri.push(0, 1 + i, 1 + (i + 1) % n); } }
    else for (let i = 0; i < n; i++) { const a = i / n * 2 * Math.PI; pts.push([x + Math.cos(a) * r0, y, z + Math.sin(a) * r0], [x + Math.cos(a) * r1, y, z + Math.sin(a) * r1]); const j = (i + 1) % n; tri.push(i * 2, i * 2 + 1, j * 2 + 1, i * 2, j * 2 + 1, j * 2); }
    yuzey(P, pts, null, tri, renk, tip, [0, 1, 0]);
  }
  function duzCati(P, b, yc, ust, cr, pr, kal = .28) { // duz cati ve parapetin ust, ic yuzu
    const u = kulak(b.r, b.d); yuzey(P, u.p.map((v) => [v[0], yc, v[1]]), null, u.t, cr, 0, [0, 1, 0]); if (ust - yc < .05) return;
    for (const [h, r] of [b.r, ...b.d].entries()) {
      const m = r.length / 2; if (m > 160) continue; const ic = [];
      for (let i = 0; i < m; i++) { const p = [r[i * 2], r[i * 2 + 1]], a = [r[((i + m - 1) % m) * 2], r[((i + m - 1) % m) * 2 + 1]], c = [r[((i + 1) % m) * 2], r[((i + 1) % m) * 2 + 1]]; let d1 = [p[0] - a[0], p[1] - a[1]], d2 = [c[0] - p[0], c[1] - p[1]]; const l1 = Math.hypot(...d1) || 1, l2 = Math.hypot(...d2) || 1; d1 = [d1[0] / l1, d1[1] / l1]; d2 = [d2[0] / l2, d2[1] / l2]; const nx = -d1[1] - d2[1], nz = d1[0] + d2[0], q = 1 + d1[0] * d2[0] + d1[1] * d2[1], s = q < .25 ? kal * 4 : kal / q; ic.push([p[0] + nx * s, p[1] + nz * s]); }
      for (let i = 0; i < m; i++) { const j = (i + 1) % m, a = [r[i * 2], r[i * 2 + 1]], c = [r[j * 2], r[j * 2 + 1]], ia = ic[i], ib = ic[j], L = Math.hypot(c[0] - a[0], c[1] - a[1]) || 1; dort(P, [[a[0], ust, a[1]], [c[0], ust, c[1]], [ib[0], ust, ib[1]], [ia[0], ust, ia[1]]], null, pr, 128, [0, 1, 0]); dort(P, [[ia[0], ust, ia[1]], [ib[0], ust, ib[1]], [ib[0], yc, ib[1]], [ia[0], yc, ia[1]]], null, pr, 128, [-(c[1] - a[1]) / L, 0, (c[0] - a[0]) / L]); }
    }
  }
  const eksen = (b) => { const o = doe(b.r); return o.a >= o.b ? { x: o.x, z: o.z, dx: o.dx, dz: o.dz, a: o.a, g: o.b } : { x: o.x, z: o.z, dx: -o.dz, dz: o.dx, a: o.b, g: o.a }; };
  function besik(P, b, y, dam, duv, egim = .11, tip = 160) { // besik cati: genisse yan yana birkac acikli; oluklar sirttan sacaga iner
    const o = eksen(b), n = Math.max(1, Math.round(o.g / 26)), w = o.g / n, h = kls(w / 2 * egim * 2, .35, 7), nx = -o.dz, nz = o.dx, s = .35, A = (u, v, Y) => [o.x + o.dx * u + nx * v, Y, o.z + o.dz * u + nz * v], L = o.a / 2 + s;
    for (let i = 0; i < n; i++) {
      const v0 = -o.g / 2 + i * w, v1 = v0 + w, vm = (v0 + v1) / 2, e0 = i ? 0 : s, e1 = i === n - 1 ? s : 0, d = Math.hypot(w / 2, h), f = h / (w / 2);
      for (const [va, dis, ya] of [[v0 - e0, d + e0, y - e0 * f], [v1 + e1, d + e1, y - e1 * f]]) { const p = [A(-L, va, ya), A(L, va, ya), A(L, vm, y + h), A(-L, vm, y + h)]; dort(P, p, [[0, dis], [2 * L, dis], [2 * L, 0], [0, 0]], dam, tip, yukari(normal(p))); }
      for (const e of [-1, 1]) yuzey(P, [A(e * o.a / 2, v0, y - .05), A(e * o.a / 2, v1, y - .05), A(e * o.a / 2, vm, y + h)], [[0, 0], [w, 0], [w / 2, h]], [0, 1, 2], duv, 160, [o.dx * e, 0, o.dz * e]);
      for (const e of [-1, 1]) { const p = [A(e * L, v0 - e0, y - e0 * f), A(e * L, vm, y + h), A(e * L, vm, y + h - .22), A(e * L, v0 - e0, y - e0 * f - .22)], q = [A(e * L, v1 + e1, y - e1 * f), A(e * L, vm, y + h), A(e * L, vm, y + h - .22), A(e * L, v1 + e1, y - e1 * f - .22)]; dort(P, p, null, dam.map((v) => v * .8), 128, [o.dx * e, 0, o.dz * e]); dort(P, q, null, dam.map((v) => v * .8), 128, [o.dx * e, 0, o.dz * e]); }
    }
    for (const [v, e] of [[-o.g / 2 - s, -1], [o.g / 2 + s, 1]]) { const f = h / (w / 2); dort(P, [A(-L, v, y - s * f), A(L, v, y - s * f), A(L, v, y - s * f - .2), A(-L, v, y - s * f - .2)], null, dam.map((q) => q * .8), 128, [nx * e, 0, nz * e]); }
    return h;
  }
  function testere(P, b, y, dam, duv) { // testere disi cati: dik yuzleri cam
    const o = eksen(b), n = Math.max(2, Math.round(o.a / 8)), w = o.a / n, h = 2.6, nx = -o.dz, nz = o.dx, ters = o.dx * 0 + o.dz > 0 ? 1 : -1, A = (u, v, Y) => [o.x + o.dx * u * ters + nx * v, Y, o.z + o.dz * u * ters + nz * v], g = o.g / 2, d = Math.hypot(w, h);
    for (let i = 0; i < n; i++) { const u0 = -o.a / 2 + i * w, u1 = u0 + w, p = [A(u0, -g, y), A(u0, g, y), A(u1, g, y + h), A(u1, -g, y + h)]; dort(P, p, [[0, d], [o.g, d], [o.g, 0], [0, 0]], dam, 160, yukari(normal(p))); dort(P, [A(u1, -g, y + .5), A(u1, g, y + .5), A(u1, g, y + h - .15), A(u1, -g, y + h - .15)], [[0, 0], [o.g, 0], [o.g, h - .6], [0, h - .6]], [120, 140, 146], 96, [o.dx * ters, 0, o.dz * ters]); dort(P, [A(u1, -g, y), A(u1, g, y), A(u1, g, y + .5), A(u1, -g, y + .5)], null, duv, 128, [o.dx * ters, 0, o.dz * ters]); dort(P, [A(u1 + .02, -g, y + h - .15), A(u1 + .02, g, y + h - .15), A(u1 + .02, g, y + h), A(u1 + .02, -g, y + h)], null, duv, 128, [o.dx * ters, 0, o.dz * ters]);
      for (const e of [-1, 1]) yuzey(P, [A(u0, g * e, y - .02), A(u1, g * e, y - .02), A(u1, g * e, y + h)], [[0, 0], [w, 0], [w, h]], [0, 1, 2], duv, 160, [nx * e, 0, nz * e]); }
  }
  function kirma(P, b, y, th) { // dort koseli yapida kiremit kirma cati
    const q = []; for (let i = 0; i < 8; i += 2) q.push([b.r[i], b.r[i + 1]]); const D = (a, c) => Math.hypot(a[0] - c[0], a[1] - c[1]), u0 = D(q[0], q[1]) + D(q[2], q[3]), u1 = D(q[1], q[2]) + D(q[3], q[0]), s = u0 >= u1 ? q : [q[1], q[2], q[3], q[0]], e = s.map(([x, z]) => { const L = Math.hypot(x - b.x, z - b.z) || 1; return [x + (x - b.x) / L * .75, z + (z - b.z) / L * .75]; });
    const m1 = [(e[1][0] + e[2][0]) / 2, (e[1][1] + e[2][1]) / 2], m0 = [(e[3][0] + e[0][0]) / 2, (e[3][1] + e[0][1]) / 2], U = D(m0, m1), G = Math.min(u0, u1) / 2 + .9, k = Math.min(.5, G / 2 / U), h = G / 2 * (.36 + th * .10), A3 = (p, Y) => [p[0], Y, p[1]], r0 = [m0[0] + (m1[0] - m0[0]) * k, m0[1] + (m1[1] - m0[1]) * k], r1 = [m1[0] - (m1[0] - m0[0]) * k, m1[1] - (m1[1] - m0[1]) * k], kr = [255, 246, 238].map((v) => v * (.84 + th * .16));
    const yz = (p) => { const nn = yukari(normal([p[0], p[1], p[2]])), T = [p[1][0] - p[0][0], 0, p[1][2] - p[0][2]], L = Math.hypot(T[0], T[2]) || 1, uv = p.map((v) => { const u = ((v[0] - p[0][0]) * T[0] + (v[2] - p[0][2]) * T[2]) / L, w = Math.hypot(Math.abs(((v[0] - p[0][0]) * T[2] - (v[2] - p[0][2]) * T[0]) / L), v[1] - p[0][1]); return [u, w]; }); if (p.length === 4) dort(P, p, uv, kr, 255, nn); else yuzey(P, p, uv, [0, 1, 2], kr, 255, nn); };
    yz([A3(e[0], y), A3(e[1], y), A3(r1, y + h), A3(r0, y + h)]); yz([A3(e[1], y), A3(e[2], y), A3(r1, y + h)]); yz([A3(e[2], y), A3(e[3], y), A3(r0, y + h), A3(r1, y + h)]); yz([A3(e[3], y), A3(e[0], y), A3(r0, y + h)]);
    for (let i = 0; i < 4; i++) { const a = e[i], c = e[(i + 1) % 4], L = D(a, c) || 1, n = [(c[1] - a[1]) / L, 0, -(c[0] - a[0]) / L]; dort(P, [[a[0], y, a[1]], [c[0], y, c[1]], [c[0], y - .2, c[1]], [a[0], y - .2, a[1]]], null, [226, 220, 208], 128, n); } yuzey(P, e.map((p) => A3([p[0], p[1]], y - .2)), null, [0, 1, 2, 0, 2, 3], [214, 208, 196], 128, [0, -1, 0]);
  }
  function pist(P, x, z, y, r) { silindir(P, x, z, r, y - .55, y, 24, BETON, 128, false); disk(P, x, z, 0, r, y, 24, [92, 100, 104]); disk(P, x, z, r - 1.5, r - 1.0, y + .02, 24, [236, 236, 230]); for (const s of [-1, 1]) dort(P, [[x + s * 1.9 - .4, y + .02, z - 2.9], [x + s * 1.9 + .4, y + .02, z - 2.9], [x + s * 1.9 + .4, y + .02, z + 2.9], [x + s * 1.9 - .4, y + .02, z + 2.9]], null, [240, 240, 236], 128, [0, 1, 0]); dort(P, [[x - 1.6, y + .02, z - .4], [x + 1.6, y + .02, z - .4], [x + 1.6, y + .02, z + .4], [x - 1.6, y + .02, z + .4]], null, [240, 240, 236], 128, [0, 1, 0]); }
  function kubbe(P, x, z, y, r) { const M = 24, N = 8, A = (i, j) => { const t = i / M * 2 * Math.PI, f = j / N * Math.PI / 2; return [x + Math.cos(t) * Math.cos(f) * r, y + Math.sin(f) * r * .92, z + Math.sin(t) * Math.cos(f) * r]; }; silindir(P, x, z, r + .15, y - .9, y, M, BETON, 128, false); for (let i = 0; i < M; i++) for (let j = 0; j < N; j++) { const p = j === N - 1 ? [A(i, j), A(i + 1, j), A(i, N)] : [A(i, j), A(i + 1, j), A(i + 1, j + 1), A(i, j + 1)], nn = yukari(normal(p)); if (p.length === 4) dort(P, p, null, [206, 210, 214], 160, nn); else yuzey(P, p, null, [0, 1, 2], [206, 210, 214], 160, nn); } }
  function sacak(P, k, u, gen, der, y, taban, renk = [226, 226, 222]) { // giris sundurmasi: ince tabliye, yuvarlak kolonlar, dosemesi
    const tx = k.nz, tz = -k.nx, X = (s, d) => [k.ax + tx * (u + s) + k.nx * d, k.az + tz * (u + s) + k.nz * d], [cx, cz] = X(0, der / 2 + .05), n = Math.max(2, Math.round(gen / 5) + 1); kut3(P, cx, cz, tx, tz, gen, der, y, y + .42, renk, 128, true);
    for (let i = 0; i < n; i++) { const [x, z] = X(-gen / 2 + .5 + (gen - 1) * i / (n - 1), der - .55), yz = yuk(x, z); if (y - yz > 1.2 && y - yz < 14) silindir(P, x, z, gen > 12 ? .34 : .2, yz - .3, y, 10, [206, 206, 202], 128, false); }
  }

  return function ozelYap(b, carp) {
    const O = b.oz, t = tasarim(O.t), P = kare(b.x, b.z), Q = (P.oz ??= bosKare()), R = rng(Math.floor(b.x * 11 + b.z * 23)), kenar = kenarlar(b), H = b.ust - b.y0, E = O.ek || {}, egik = O.cati !== 'duz' && O.cati !== 'gece', ub = (egik ? .30 : O.cati === 'gece' ? .16 : .95) + t.ub, bk = Math.round((O.kbg || O.kb) * 100) * 64;
    let gK = -1, gP = -1e9; kenar.forEach((k, i) => { if (k.kom || k.dar || k.icR || k.L < 2.2) return; const d = yolD(k.mx + k.nx * 14, k.mz + k.nz * 14, -1, true), p = Math.min(k.L, 60) - d * 1.2 + (k.yol ? 12 : 0); if (p > gP) { gP = p; gK = i; } });
    let gir = null; kenar.forEach((k, ki) => {
      if (gorunmez(b, k)) { stat.ortak++; return; } const nb = Math.max(1, Math.round(k.L / O.bay)), bay = k.L / nb; const serit = !!b.ozd && b.ozd.includes(ki); let alt = serit ? b.y0 + O.zem : b.mn - .8, kor = !!k.dar, gb = -1, tb = null; // zemin kati dukkan olan duvar: alti normal dukkan cephesiyle orulur (4_sehir.mjs)
      if (k.kom) { const m = k.koms.every((o) => o) ? Math.min(...k.koms.map((o) => o.ust)) : -1e9; if (m > b.y0 + 2.5 && b.ust - m > 2.4) alt = m - 1.2; else kor = true; } // komsusundan yuksekse ustu pencereli
      if (ki === gK && O.tur !== 'gecekondu' && !/^atl|^depo/.test(O.t)) { gb = Math.min(nb >> 1, 240); gir = { k, u: (gb + .5) * bay, ki }; } else if (ki === gK && O.tur === 'gecekondu') gb = Math.min(nb - 1, Math.floor(b.th * nb));
      const kod = O.no + 64 * (gb + 1) + (kor ? 16384 : 0) + (!k.yol && ki !== gK ? 32768 : 0), on = O.on && ki === gK && k.L > 26 ? tasarim(O.on) : null, D = (kd, by, u0, u1) => duvar(Q, k, alt, b.ust, b.y0, H, kd, by + bk, ub, O.zem, O.renk, b.th, u0, u1);
      const TL = !kor && !k.kom ? sanayiKapi(b, ki, bay, nb) : [], vt = new Int32Array(nb); // kapilarin sahipleri: once haritada kayitli isletmeler, aralari cevrenin atolyeleri (tahmin)
      if (O.is && k.yol && !kor && !k.kom && k.L > 3.4) for (let q0 = 0, m = Math.max(1, Math.round(k.L / 11)); q0 < m; q0++) if (R() < (m > 1 ? .55 : .74)) { const q = Math.floor((q0 + .5) * nb / m); if (!TL.some((s) => Math.abs(s.q - q) * bay < 5.6)) TL.push({ q, no: sanayiNo(k.mx, k.mz, R), g: 0 }); }
      if (t.zt === 2 || t.zt === 6) for (const s of TL) if (s.q !== gb && sanIc(s.no) !== undefined) vt[s.q] = sanIc(s.no) - 7; // kapidan gorunen yer: 1-20 dukkan camekani, 21-28 acik atolye (ozel.gdshader)
      const kos = (ayri, f) => { for (let q0 = 0, q = 1; q <= nb; q++) if (q === nb || vt[q] !== vt[q0] || (ayri && ayri(q, q0))) { f(q0, kod + vt[q0] * 131072, q0 * bay, q === nb ? k.L : q * bay); q0 = q; } };
      if (on) { const h = Math.max(2, Math.min(8, Math.round(34 / bay / 2) * 2)), q0 = Math.max(1, (nb - h) >> 1), q1 = Math.min(nb - 1, q0 + h); D(kod - 64 * (gb + 1), bay, 0, q0 * bay); duvar(Q, k, alt, b.ust, b.y0, H, TNO2[O.on] + 64 * (gb * 2 + 1), bay / 2 + Math.round(on.kb * 100) * 64, ub, on.zem, [222, 224, 222], b.th, q0 * bay, q1 * bay); D(kod - 64 * (gb + 1), bay, q1 * bay, k.L); }
      else if (t.zt === 2 && !kor && !k.kom && !serit && !k.icR) { // atolye: yokusta her kapi kendi onundeki kaldirima iner, ust kat duz kalir
        const X = (u) => k.ax + (k.bx - k.ax) * u / k.L, Z = (u) => k.az + (k.bz - k.az) * u / k.L, zy = b.y0 + O.zem; tb = [];
        for (let q = 0; q < nb; q++) { let g = -1e9; for (const e of [.12, .5, .88]) g = Math.max(g, yuk(X((q + e) * bay) + k.nx * .5, Z((q + e) * bay) + k.nz * .5)); tb.push(Math.min(g + .07, zy - 3.3)); }
        for (let q = 1; q < nb; q++) if (tb[q] !== tb[q - 1] && Math.abs(tb[q] - tb[q - 1]) < .10 && tb[q] <= tb[q - 1]) tb[q] = tb[q - 1]; // cok az egimde kapilar ayni hizada
        if (b.ust > zy + .05) duvar(Q, k, zy, b.ust, b.y0, H, kod, bay + bk, ub, O.zem, O.renk, b.th);
        kos((q, q0) => Math.abs(tb[q] - tb[q0]) > .005, (q, kd, u0, u1) => duvar(Q, k, alt, zy, tb[q], b.ust - tb[q], kd, bay + bk, ub, zy - tb[q], O.renk, b.th, u0, u1));
      } else kos(null, (q, kd, u0, u1) => D(kd, bay, u0, u1));
      for (const s of TL) { // tabela atolyenin kapisinin, lokanta ve market gibi dukkanin camekaninin ustune asilir
        const cam = vt[s.q] > 0 && camekan(s.no), gy = Math.min(bay * .5 - .22, 2.3), u = kls((s.q + .5) * bay, 1.3, k.L - 1.3), en = cam ? Math.min(gy * 2 + .1, k.L * .94) : Math.min(Math.max(bay * (.72 + R() * .24), 2.3), k.L * .94, 5.4), by = Math.min(.92, Math.max(.46, en / 6.02)), ta = tb ? tb[s.q] : b.y0, y = ta + (cam ? 2.66 : Math.min(b.y0 + O.zem - ta - .55, 4.4)) + .05, x = k.ax + k.nz * u, z = k.az - k.nx * u;
        if (y + by < b.ust - .1 && y > yuk(x + k.nx, z + k.nz) + 2.3) koy('tabela', x, y, z, yonAci(k.nx, k.nz), en, by, .10, s.no, R(), 0, R() * .3);
        if (cam && s.g) { const n = Math.max(1, Math.round(gy / 1.15)), u0 = (s.q + .5) * bay - gy; dukkanOnu({ q0: 0, q1: n, no: s.no, on: ON[s.no] || '', g: 1 }, { k: { ...k, ax: k.ax + k.nz * u0, az: k.az - k.nx * u0 }, bay: gy * 2 / n, a: yonAci(k.nx, k.nz), tx: k.nz, tz: -k.nx, y: ta, R: rng(Math.floor(Math.abs(k.mx * 13 + k.mz * 29)) + s.q * 101), koy, yuk, ust: b.ust - ta, yaya: false, bos: (X, Z) => binada(X, Z, b) ? 0 : yolD(X, Z, -1, true), eks: () => 99 }); }
      }
      if (t.n > 31 && !kor && !k.kom && k.L > 3.4 && b.y0 + O.zem < b.ust) { // alisveris merkezi: her 3 m'lik dukkanin ustunde tabelasi (kaldirima vuran isigi 4_sehir.mjs yazar)
        const c0 = Math.round(b.th * 255) % 12, px = bay / 2 - .14, en = Math.min(px - .22, 2.8);
        for (let c = 0; c < nb * 2; c++) { if (c >> 1 === gb) continue; const u = ((c >> 1) + .5) * bay + (c & 1 ? 1 : -1) * px / 2, x = k.ax + (k.bx - k.ax) * u / k.L, z = k.az + (k.bz - k.az) * u / k.L, y = b.y0 + 2.58; if (y > yuk(x + k.nx, z + k.nz) + 1.9) koy('tabela', x, y, z, yonAci(k.nx, k.nz), en, en / 6.02, .10, CARS[(c * 5 + c0) % 12], R(), 0, .3 + R() * .7); }
      }
      if (O.pazar && !kor && !k.kom) for (let u = 2.4; u < k.L - 2; u += 3.4) { // semt pazari: acik yanlarin onunde sebze ve esya tezgahlari
        if (R() < .34) continue; const A = (d) => [k.ax + (k.bx - k.ax) * u / k.L + k.nx * d, k.az + (k.bz - k.az) * u / k.L + k.nz * d], [x, z] = A(1.5), y = yuk(x, z), c = [[.80, .16, .12], [.90, .88, .82], [.16, .36, .60], [.90, .66, .16], [.16, .44, .26]][Math.floor(R() * 5)]; if (yolD(x, z, -1, true) < 2.4 || Math.abs(y - b.y0) > 1.6 || binada(...A(3), b)) continue;
        koy(R() < .78 ? 'manavt' : 'tezgah', x, y, z, yonAci(k.nx, k.nz), 1, 1, 1, 1, 1, 1, 0); if (R() < .45) { const [X, Z] = A(2.1); koy('semsiye', X, yuk(X, Z), Z, yonAci(k.nx, k.nz), 1, 1, 1, ...c, 0); }
      }
      stat.duvar++; if (!b.alt) carp.push(k.ax, k.az, k.bx, k.bz);
    });
    if (O.adi && gir && gir.k.L > 5) { const k = gir.k, n = O.adi.length, bo = kls(.80 * Math.min(k.L, 34) / (n * .74), .34, H > 9 ? 1.05 : .72), m = Math.min(k.L / 2, Math.max(n * bo * .38 + .5, gir.u)), y = b.ust - (egik ? .62 : .80) + (bo > .8 ? -.1 : 0); adlar.push([O.adi, +(k.ax + k.nz * m + k.nx * .05).toFixed(2), +y.toFixed(2), +(k.az - k.nx * m + k.nz * .05).toFixed(2), +k.nx.toFixed(3), +k.nz.toFixed(3), +bo.toFixed(2), { hastane: 0, okul: 1, uni: 2, kamu: 3, kultur: 3, spor: 2 }[O.tur] ?? 3]); }
    // cati
    const cr = O.renkCati || [[205, 202, 196], [190, 186, 178], [214, 210, 202]][Math.floor(R() * 3)], pr = O.renk.map((v) => v * .94), sac = O.dam || [172, 176, 178]; let yc = b.ust - .85;
    if (gir && E.bayrak && (O.cati === 'besik' || O.cati === 'testere' || O.cati === 'kirma')) bayrak(P, gir, b);
    if (O.cati === 'besik') { besik(P, b, b.ust - .02, sac, O.renk, O.egim); return; }
    if (O.cati === 'testere') { testere(P, b, b.ust - .02, sac, O.renk); return; }
    if (O.cati === 'kirma') { kirma(P, b, b.ust, b.th); if (gir) sacak(P, gir.k, gir.u, 4.6, 2.2, b.y0 + 3.0, b.y0); return; }
    if (O.cati === 'gece') { gece(P, b, kenar, R); return; }
    duzCati(P, b, yc, b.ust, cr, pr);
    const kb = kutu(b.r), kon = [], dene = (pay, n = 22) => { for (let q = 0; q < n; q++) { const x = kb[0] + R() * (kb[2] - kb[0]), z = kb[1] + R() * (kb[3] - kb[1]); if (!icte(b.r, x, z) || b.d.some((h) => icte(h, x, z))) continue; let m = 99; for (const r of [b.r, ...b.d]) for (let i = 0; i < r.length; i += 2) { const j = (i + 2) % r.length; m = Math.min(m, segU(x, z, r[i], r[i + 1], r[j], r[j + 1])); if (m < pay) break; } if (m < pay || kon.some((v) => Math.hypot(v[0] - x, v[1] - z) < pay + v[2]) || ustBina(b, x, z, pay)) continue; kon.push([x, z, pay]); return [x, z]; } return null; };
    const e = eksen(b); let p;
    if (E.helikopter && (p = merkez(b, e))) { pist(P, p[0], p[1], b.ust + 1.1, 9.5); kon.push([p[0], p[1], 11]); }
    if (E.isiklik) isiklik(P, b, e, yc, kon); if (E.kubbe && (p = merkez(b, e))) { kubbe(P, p[0], p[1], b.ust - .3, E.kubbe); kon.push([p[0], p[1], E.kubbe + 1]); }
    if ((b.S > 260 || O.site) && O.kat > 1 && (p = dene(3.6))) { kut3(P, p[0], p[1], e.dx, e.dz, 5.2, 4.2, yc, b.ust + 2.1, pr); kut3(P, p[0], p[1], e.dx, e.dz, 5.7, 4.7, b.ust + 2.1, b.ust + 2.3, BETON); } // asansor ve merdiven kulesi
    const mk = E.makine ? Math.min(26, Math.round(b.S / 700 * E.makine) + 2) : 0; for (let q = 0; q < mk; q++) if ((p = dene(3.2, 8))) { const a = 2.2 + R() * 3.4, g = 1.8 + R() * .9, h = 1.3 + R() * 1.1; kut3(P, p[0], p[1], e.dx, e.dz, a, g, yc + .25, yc + .25 + h, GRI); if (R() < .6) kut3(P, p[0] + e.dx * a * .2, p[1] + e.dz * a * .2, e.dx, e.dz, a * .5, g * .7, yc + .25 + h, yc + .45 + h, KOYU); }
    if (gir) { const w = E.sacak || (O.site ? 3.2 : b.S > 500 ? 5 : 0); if (w && !(b.ozd && b.ozd.includes(gir.ki))) sacak(P, gir.k, gir.u, Math.min(w, gir.k.L - .6), w > 12 ? 7 : w > 5 ? 4 : 2, b.y0 + Math.min(O.zem - .25, w > 12 ? 4.6 : 3.3), b.y0); if (E.bayrak) bayrak(P, gir, b); }
    if (O.kule) O.kule === 1 && tac(P, b, O);
  };
  function ustBina(b, x, z, pay) { for (const [a, c] of [[0, 0], [pay, 0], [-pay, 0], [0, pay], [0, -pay]]) { const o = binada(x + a, z + c, b); if (o && o.ust > b.ust) return true; } return false; } // ustune oturan kulenin yerine makine konmaz
  function merkez(b, e) { for (const s of [0, .12, -.12, .25, -.25]) { const x = e.x + e.dx * e.a * s, z = e.z + e.dz * e.a * s; if (icte(b.r, x, z)) return [x, z]; } return icte(b.r, b.x, b.z) ? [b.x, b.z] : null; }
  function isiklik(P, b, e, yc, kon) { // orta avlunun ustunde cam tonoz
    const L = e.a * .46, w = Math.min(9, e.g * .16), h = 2.6, N = 6, nx = -e.dz, nz = e.dx, A = (u, a) => [e.x + e.dx * u + nx * Math.cos(a) * w, yc + .6 + Math.sin(a) * h, e.z + e.dz * u + nz * Math.cos(a) * w]; if (![-.5, 0, .5].every((s) => icte(b.r, e.x + e.dx * L * s, e.z + e.dz * L * s))) return;
    for (let i = 0; i < N; i++) { const a = i / N * Math.PI, c = (i + 1) / N * Math.PI, p = [A(-L / 2, a), A(L / 2, a), A(L / 2, c), A(-L / 2, c)]; dort(P, p, [[0, i], [L, i], [L, i + 1], [0, i + 1]], [120, 150, 162], 96, yukari(normal(p))); } for (const s of [-1, 1]) { const q = []; for (let i = 0; i <= N; i++) q.push(A(s * L / 2, i / N * Math.PI)); yuzey(P, q, null, Array.from({ length: N - 1 }, (_, i) => [0, i + 1, i + 2]).flat(), [120, 150, 162], 96, [e.dx * s, 0, e.dz * s]); kut3(P, e.x + nx * w * s, e.z + nz * w * s, e.dx, e.dz, L, .5, yc, yc + .7, BETON); }
    for (let s = -.5; s <= .5; s += .125) kon.push([e.x + e.dx * L * s, e.z + e.dz * L * s, w + 1]);
  }
  function bayrak(P, g, b) { const k = g.k, tx = k.nz, tz = -k.nx, x = k.ax + tx * (g.u + 9) + k.nx * 7, z = k.az + tz * (g.u + 9) + k.nz * 7, y = yuk(x, z), h = 12; if (binada(x, z)) return; silindir(P, x, z, .07, y - .2, y + h, 6, [214, 214, 210]); const w = 3.0, c = 2.0, A = (u, v) => [x + tx * (u * w + .08), y + h - .15 - v * c + Math.sin(u * 5) * .06, z + tz * (u * w + .08) + Math.sin(u * 6) * .10];
    for (let i = 0; i < 5; i++) { const p = [A(i / 5, 1), A((i + 1) / 5, 1), A((i + 1) / 5, 0), A(i / 5, 0)]; dort(P, p, null, [200, 24, 32], 128, [k.nx, .1, k.nz]); }
    for (const s of [-1, 1]) { const o = .015 * s, C = (u, v) => { const q = A(u, v); return [q[0] + k.nx * o, q[1], q[2] + k.nz * o]; }, ay = [], T = []; for (let i = 0; i <= 10; i++) { const a = (.18 + .64 * i / 10) * 2 * Math.PI; ay.push(C(.33 + Math.cos(a) * .167, .5 + Math.sin(a) * .25), C(.363 + Math.cos(a) * .133, .5 + Math.sin(a) * .20)); if (i) T.push(i * 2 - 2, i * 2 - 1, i * 2 + 1, i * 2 - 2, i * 2 + 1, i * 2); } yuzey(P, ay, null, T, [240, 240, 238], 128, [k.nx * s, 0, k.nz * s]); const yl = [C(.53, .5)]; for (let i = 0; i < 10; i++) { const a = Math.PI + i * Math.PI / 5, r = i & 1 ? .048 : .125; yl.push(C(.53 + Math.cos(a) * r * .667, .5 + Math.sin(a) * r)); } yuzey(P, yl, null, Array.from({ length: 10 }, (_, i) => [0, 1 + i, 1 + (i + 1) % 10]).flat(), [240, 240, 238], 128, [k.nx * s, 0, k.nz * s]); } }
  function tac(P, b, O) { const e = eksen(b); kut3(P, e.x, e.z, e.dx, e.dz, e.a * .5, e.g * .5, b.ust - .9, b.ust + (O.tac || 5), O.renk.map((v) => v * .96)); }
  function gece(P, b, kenar, R) { // gecekondu catisi: tasan beton tabla, filizler, su deposu, baca, canak
    const ust = b.ust, yc = ust - .02, n = b.r.length / 2; if (R() < .22 && n === 4 && b.S < 120) { besik(P, b, ust - .02, [[128, 74, 58], [150, 152, 150], [116, 108, 98]][Math.floor(R() * 3)], b.oz.renk, .20); return; }
    const dis = []; for (let i = 0; i < n; i++) { const p = [b.r[i * 2], b.r[i * 2 + 1]], L = Math.hypot(p[0] - b.x, p[1] - b.z) || 1; dis.push([p[0] + (p[0] - b.x) / L * .28, p[1] + (p[1] - b.z) / L * .28]); }
    const u = kulak(b.r, []), cr = [[186, 180, 170], [200, 196, 188], [172, 164, 152]][Math.floor(R() * 3)]; yuzey(P, u.p.map((v) => { let j = 0, m = 1e9; for (let i = 0; i < n; i++) { const d = Math.hypot(b.r[i * 2] - v[0], b.r[i * 2 + 1] - v[1]); if (d < m) { m = d; j = i; } } return [dis[j][0], yc, dis[j][1]]; }), null, u.t, cr, 0, [0, 1, 0]);
    for (let i = 0; i < n; i++) { const a = dis[i], c = dis[(i + 1) % n], L = Math.hypot(c[0] - a[0], c[1] - a[1]) || 1, nn = [(c[1] - a[1]) / L, 0, -(c[0] - a[0]) / L]; dort(P, [[a[0], yc, a[1]], [c[0], yc, c[1]], [c[0], yc - .17, c[1]], [a[0], yc - .17, a[1]]], null, [178, 172, 162], 128, nn); dort(P, [[a[0], yc - .17, a[1]], [c[0], yc - .17, c[1]], [b.r[((i + 1) % n) * 2], yc - .17, b.r[((i + 1) % n) * 2 + 1]], [b.r[i * 2], yc - .17, b.r[i * 2 + 1]]], null, [150, 144, 134], 128, [0, -1, 0]); }
    if (R() < .42 && n <= 8) for (let i = 0; i < n; i++) { const L = Math.hypot(b.r[i * 2] - b.x, b.r[i * 2 + 1] - b.z) || 1, x = b.r[i * 2] - (b.r[i * 2] - b.x) / L * .3, z = b.r[i * 2 + 1] - (b.r[i * 2 + 1] - b.z) / L * .3; for (let q = 0; q < 3; q++) { const X = x + (q & 1) * .16, Z = z + (q >> 1) * .16, h = .5 + R() * .5; for (const [c, s] of [[1, 0], [0, 1]]) dort(P, [[X - c * .012, yc, Z - s * .012], [X + c * .012, yc, Z + s * .012], [X + c * .012, yc + h, Z + s * .012], [X - c * .012, yc + h, Z - s * .012]], null, [112, 66, 44], 128, [s, 0, c]); } }
    const yer = () => { const k = kutu(b.r); for (let q = 0; q < 10; q++) { const x = k[0] + R() * (k[2] - k[0]), z = k[1] + R() * (k[3] - k[1]); let m = 9; if (!icte(b.r, x, z)) continue; for (let i = 0; i < n * 2; i += 2) { const j = (i + 2) % (n * 2); m = Math.min(m, segU(x, z, b.r[i], b.r[i + 1], b.r[j], b.r[j + 1])); } if (m > .9) return [x, z]; } return null; }; let p;
    if (R() < .62 && (p = yer())) koy('gunes', p[0], yc, p[1], (R() - .5) * .25, 1, 1, 1, R(), 0, 0, 0); if (R() < .55 && (p = yer())) koy('canak', p[0], yc, p[1], (R() - .5) * .7, 1, 1, 1, R(), 0, 0, 0);
    if (R() < .40 && (p = yer())) silindir(P, p[0], p[1], .52, yc, yc + 1.15, 10, R() < .5 ? [58, 104, 168] : [214, 214, 208]); if (R() < .6 && (p = yer())) kut3(P, p[0], p[1], 1, 0, .42, .42, yc, yc + 1.1, [156, 120, 96]);
  }
}
