// Fotograflari olan parklarin ozel duzeni (indirilen/foto_kent: masal, kocak, selale). Modeller araclar/kent_park.mjs'de.
// GENISLIK: haritada genisligi yazmayan yolun fotograftan olculen yari eni. PARK_YOL: haritada cizilmemis ic yollar; Kamil Ocak Millet Bahcesi'nin ana yolu
// iki binanin arasindaki aciklikla kuzeydeki tac kapinin dogrultusundan bulundu, oteki yollarin yeri tahminidir.
export const GENISLIK = { 214854: 4.0, 9568: 1.75 }; // Masal Parki'nin desenli yolu; Selale Park'in kemerden gecen giris yolu
export const KOCAK = { O: [-512.3, -206.2], d: [-.427, .904] }; // ana yolun basi (tac kapi) ve yonu
const Q = (t, y = 0) => [+(KOCAK.O[0] + KOCAK.d[0] * t + KOCAK.d[1] * y).toFixed(2), +(KOCAK.O[1] + KOCAK.d[1] * t - KOCAK.d[0] * y).toFixed(2)]; // t: kapidan uzaklik, y: doguya
export const kocakYer = Q;
export const HAVUZ = [-523, -88]; // tahmini yer
export const PARK_YOL = [
  { ad: '', g: 10, p: [Q(2), Q(60), Q(120), Q(180), Q(203)].flat() }, // tepe agacli ana yol
  { ad: '', g: 24, p: [Q(203), Q(209)].flat() }, // giris meydani
  { ad: '', g: 4.4, p: [...Q(60, 4), -520, -131, -498, -112, -478, -99, -455, -90] }, // sarmasik kemerli yol
  { ad: '', g: 3.6, p: [...Q(150, 4), -547, -60, -520, -51, -490, -50, -463, -62] },
  { ad: '', g: 5.2, p: [Q(-32), Q(-20), Q(0), Q(4)].flat() }, // tac kapidan gecis
  { ad: '', g: 4.6, p: [...Q(-8), -497, -210.2, -470, -199.6] }, { ad: '', g: 10, p: [-470, -199.6, -441, -188, -424, -183] }, // carsi sokagi
  { ad: '', g: 3.6, p: [-498, -112, -496, -84, -490, -50] },
  { ad: '', g: 3.6, p: [...Q(118, -4), -592, -90, -618, -74, -633, -63.5] },
];
const boylam = (p) => { const s = [0]; for (let i = 2; i < p.length; i += 2) s.push(s[s.length - 1] + Math.hypot(p[i] - p[i - 2], p[i + 1] - p[i - 1])); return s; };
const yurut = (p, ilk, ara, f) => { const s = boylam(p); let g = ilk, k = 0; for (let i = 0; i + 3 < p.length; i += 2) { const L = s[i / 2 + 1] - s[i / 2]; for (; g <= s[i / 2 + 1]; g += ara) { const t = (g - s[i / 2]) / (L || 1); f(p[i] + (p[i + 2] - p[i]) * t, p[i + 1] + (p[i + 3] - p[i + 1]) * t, (p[i + 2] - p[i]) / (L || 1), (p[i + 3] - p[i + 1]) / (L || 1), k++, g); } } };
const SELALE_KAPI = [-6137.5, 4435.2], CAM = /^(Şelale Park|Çamlık|Koru Park|Burç)/;
export const camli = (ad) => CAM.test(ad);
export const OZEL_PARK = [
  { ad: '', bos: [[-2239, 209, 13], [-2252, 241, 13], [-2218, 237, 11], [-2296, 239, 9]], f({ yol, kon, isaret, dolu, yolD, duvarD, yonAci, serit, R }) { // Masal Parki
    const y = yol(214854); if (!y) return; serit.push([y.p, y.h * 2 + .1, 8]); yurut(y.p, 7, 10.6, (x, z, tx, tz, k) => { for (const e of [-1, 1]) for (let q = 0; q < 6; q++) { const u = (q + 1 >> 1) * (q & 1 ? 1.1 : -1.1) + e * 1.4, o = (y.h + 1.35 + R() * .5) * e, px = x + tx * u - tz * o, pz = z + tz * u + tx * o; if (yolD(px, pz, y.i) < .35 || duvarD(px, pz) < 1.5 || dolu(px, pz, .45)) continue; const b = .86 + R() * .30; kon('palmiye', px, pz, R() * 6.28, [b, b * (.92 + R() * .2), b]); isaret(px, pz, 1.0); break; } });
  } },
  { ad: 'Gaziantep Hayvanat Bahçesi', bos: [[-8081.9, 3149.1, 8], [-8076.4, 3156.4, 9], [-8068.2, 3160.7, 8], [-8069.3, 3148, 7], [-8084.6, 3159.9, 8], [-8075.6, 3166.3, 8], [-8067.6, 3131.6, 5.5], [-8063, 3141, 5]] },
  { ad: 'Şahinler Vadisi Parkı', bos: [[-4487.2, 4887.9, 33], [-4512, 4873, 10]] },
  { ad: 'Şelale Park', bos: [[...SELALE_KAPI, 9], [-6129.5, 4423, 8.5], [-6123, 4413, 8], [-6309, 4587, 9], [-6315, 4578, 9], [-6322, 4570, 7]], f({ kon, isaret, R }) { for (const [x, z] of [[-6305.2, 4581.4], [-6316, 4588.6]]) { const b = .98 + R() * .12; kon('palmiye', x, z, R() * 6.28, [b, b, b]); isaret(x, z, 1.2); } } }, // lokantanin iki yanindaki palmiyeler (selale01)
  { ad: 'Kamil Ocak Millet Bahçesi', bos: [[...HAVUZ, 17], [...Q(205), 20], [...Q(1), 8]], f({ kon, isaret, dolu, yolD, yonAci, R, agac, serit }) {
    const d = KOCAK.d, a = yonAci(d[0], d[1]); serit.push([[...Q(191.5), ...Q(221)], 24.1, 10], [[...Q(0), ...Q(203)], 10.1, 9]);
    for (let t = 40, k = 0; t < 192; t += 10.6, k++) for (const e of [-1, 1]) { const p = Q(t, e * 6.6); if (yolD(...p) < 1.0) continue; const b = .94 + R() * .10; kon('superagac', ...p, a + (e > 0 ? 0 : Math.PI), [b, b, b], (k * 2 + (e > 0 ? 1 : 0)) % 3 ? [.13, .22, .09] : [.045, .05, .05]); isaret(...p, 1.7);
      const m = Q(t + 5.3, e * 6.9); if (yolD(...m) > 1.0) { agac(...m, 2, .56, R); isaret(...m, .9); } for (let q = 1.5; q < 10.6; q += 1.75) if (Math.abs(q - 5.3) > .9) { const c = Q(t + q, e * 5.65); if (yolD(...c) > .15) { const s = .62 + R() * .32; kon('top', ...c, R() * 6.28, [s, s * .9, s], [.24 + R() * .1, .33 + R() * .08, .13]); isaret(...c, .5); } } }
    yurut(PARK_YOL[2].p, 7, 8.5, (x, z, tx, tz) => { kon('sarmasik', x, z, yonAci(tx, tz)); for (const e of [-1, 1]) isaret(x - tz * 3.0 * e, z + tx * 3.0 * e, .9); });
  } },
];
