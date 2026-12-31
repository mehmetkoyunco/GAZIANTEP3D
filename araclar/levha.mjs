// Otokorkuluk, otoyol cikis levhalari, sokak adi levhalari ve trafik levhalari. Hepsi haritadaki gercek kayitlardan:
// kavsak adlari ve numaralari (motorway_junction), hiz sinirlari (maxspeed), yol ver ve dur noktalari, tek yonlu sokaklar, donel kavsaklar, yaya gecidi noktalari, sokak adlari.
// Trafik levhasi turleri (levha.png, 4 x 4 kare): 0 girilmez, 1 tek yon, 2 yol ver, 3 dur, 4 donel kavsak, 5 yaya gecidi, 6-14 hiz siniri 20 30 40 50 70 80 90 110 130, 15 kirmizi isik denetimi
export const HIZ = [20, 30, 40, 50, 70, 80, 90, 110, 130];
const kls = (v, a, b) => v < a ? a : v > b ? b : v;

/// Kasisler: belediyenin kaydinda sokak adi ve sayisi var, sokak icindeki yeri yok. Haritada adi yazan sokaklara esit aralikla dizilir; y.kasis: yol boyunca metre
export function kasisKur(yollar, L, { nokta, sade, kavsakD, icinde, tramD, log }) {
  const AD = new Map(), MH = new Map(); for (const y of yollar) if (y.arac && y.ad && !/^(motorway|trunk)/.test(y.c) && y.tas !== 2 && !y.gobek && !y.mini) { const a = sade(y.ad); (AD.get(a) || AD.set(a, []).get(a)).push(y); }
  for (const n of nokta) if (/^(suburb|neighbourhood|quarter|village|town)$/.test(n.t.place || '') && n.t.name) { const a = sade(n.t.name); (MH.get(a) || MH.set(a, []).get(a)).push(n); }
  let n = 0, sk = 0, top = 0; for (const k of L) { top += k.n; const M = MH.get(k.mah), Y = M && (AD.get(k.ad) || []).filter((y) => M.some((m) => Math.hypot(y.p[0] - m.x, y.p[1] - m.z) < 2200)); if (!Y?.length) continue; const T = Y.reduce((a, y) => a + y.us[y.us.length - 1], 0), m = Math.min(k.n, Math.max(1, Math.floor(T / 45))); let v = 0;
    for (let i = 0; i < m; i++) { let t = (i + .5) * T / m, y = Y[0]; for (y of Y) { const l = y.us[y.us.length - 1]; if (t <= l) break; t -= l; } const l = y.us[y.us.length - 1];
      for (const d of [0, 6, -6, 12, -12, 19, -19, 27, -27]) { const u = t + d; if (u < 12 || u > l - 12 || (y.kasis || []).some((q) => Math.abs(q - u) < 24)) continue; let j = 0; while (j < y.us.length - 2 && y.us[j + 1] < u) j++; if (y.yz && y.yz[j]) continue; const w = (u - y.us[j]) / Math.max(y.us[j + 1] - y.us[j], 1e-6), x = y.p[j * 2] + (y.p[j * 2 + 2] - y.p[j * 2]) * w, z = y.p[j * 2 + 1] + (y.p[j * 2 + 3] - y.p[j * 2 + 1]) * w; if (!icinde(x, z, 30) || kavsakD(x, z) < 18 || tramD(x, z) < y.h + 2) continue; (y.kasis ??= []).push(u); v++; break; } } if (v) { n += v; sk++; } }
  for (const y of yollar) y.kasis?.sort((a, b) => a - b); log(`kasis: kayitta ${top}, adi haritada olan sokaklara ${n} (${sk} sokak)`);
}
/// Yol kenari otoparklari (parkomat): serit, haritadaki yolun soylenen yanina park seridi acar; yol gerekirse genisler
export function parkYeri(yollar, L, log) {
  let n = 0; for (const s of L) { const a = s.p[0], b = s.p[s.p.length - 1], mx = (a[0] + b[0]) / 2, mz = (a[1] + b[1]) / 2, l = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1, ux = (b[0] - a[0]) / l, uz = (b[1] - a[1]) / l, yn = { G: [0, 1], K: [0, -1], D: [1, 0], B: [-1, 0] }[(s.yon || '')[0]] || [0, 0]; let en = null, m = 26;
    for (const y of yollar) { if (!y.arac || y.c === 'service' || /^(motorway|trunk)/.test(y.c) || y.gobek) continue; const p = y.p; for (let i = 0; i + 3 < p.length; i += 2) { const dx = p[i + 2] - p[i], dz = p[i + 3] - p[i + 1], g = Math.hypot(dx, dz); if (g < .5 || Math.abs(dx * ux + dz * uz) / g < .88) continue; const t = kls(((mx - p[i]) * dx + (mz - p[i + 1]) * dz) / g / g, 0, 1), d = Math.hypot(p[i] + dx * t - mx, p[i + 1] + dz * t - mz); if (d < m) { m = d; const e = (-dz * yn[0] + dx * yn[1]) / g; en = { y, e: e >= 0 ? 1 : 0 }; } } }
    if (!en) continue; const y = en.y; y.parkZ ??= [false, false]; y.parkZ[y.tek && !en.e ? 0 : en.e] = true; const sr = y.sr || (y.tek ? 2 : 2); if (!y.sabitEn) y.h = Math.max(y.h, Math.min(sr * 2.9 + .6 + 2.02 * (y.parkZ[0] + y.parkZ[1]), 15) / 2); n++; }
  log(`yol kenari otoparki: ${n} / ${L.length}`);
}
// durak adinda gecen ticari marka oyuna yazilmaz, yerine caddenin adi konur
const MARKA = /C[İI]TROEN|RENAULT|\bFORD\b|\bOPEL\b|TOYOTA|MERCEDES|\bBMW\b|HONDA|HYUNDA|\bF[İI]AT\b|TOFA[ŞS]|M[İI]GROS|CARREFOUR|K[İI]PA|\bREAL\b|A ?101|\bB[İI]M\b|\bŞOK\b|SHELL|\bBP\b|OPET|PETROL|TOTAL|LUKO[İI]L|AYTEM[İI]Z|METRO MARKET|METRO AVM|ISUZU|ALPET|SANKOPARK|FORUM AVM|\bM1\b|PR[İI]MEMALL|MER[İI]NOS SATI|KO[ÇC]TA[ŞS]|BAUHAUS|TEKNOSA|BURGER|KOTON|WA[İI]K[İI]K|DEDEMAN|H[İI]LTON|NOVOTEL|HOL[İI]DAY|BANKASI|\bBANK\b/i;

export function levhaKur({ yollar, nokta, seritler, yuk, yolD, duvarD, icinde, koy, yonAci, bahceD, hed, TNO, log, rng, agEkle, agYakin, yapida, tramD, kavsakD, gecitY, BEL, IS, otoda = () => false }) {
  const YAZI = [], say = { korkuluk: 0, cikis: 0, sokak: 0, levha: 0, durak: 0, dlevha: 0, kasis: 0, kamera: 0 }, no = new Map(yollar.map((y, i) => [y, i])), iz = new Map();
  // yol boyunca yer: s metredeki nokta ve koselerde yumusayan yon. sag = (-tz, tx)
  const izle = (y) => {
    let v = iz.get(y); if (v) return v; const p = y.p, n = p.length / 2, s = [0], d = []; for (let i = 1; i < n; i++) s.push(s[i - 1] + Math.hypot(p[i * 2] - p[i * 2 - 2], p[i * 2 + 1] - p[i * 2 - 1]));
    const yon = (i) => { const l = s[i + 1] - s[i] || 1; return [(p[i * 2 + 2] - p[i * 2]) / l, (p[i * 2 + 3] - p[i * 2 + 1]) / l]; }; for (let i = 0; i < n; i++) { const a = yon(Math.max(0, i - 1)), b = yon(Math.min(n - 2, i)), x = a[0] + b[0], z = a[1] + b[1], l = Math.hypot(x, z) || 1; d.push([x / l, z / l]); }
    v = { L: s[n - 1], s, al(u) { let i = 0; while (i < n - 2 && s[i + 1] < u) i++; const t = kls((u - s[i]) / (s[i + 1] - s[i] || 1), 0, 1), x = d[i][0] + (d[i + 1][0] - d[i][0]) * t, z = d[i][1] + (d[i + 1][1] - d[i][1]) * t, l = Math.hypot(x, z) || 1; return { x: p[i * 2] + (p[i * 2 + 2] - p[i * 2]) * t, z: p[i * 2 + 1] + (p[i * 2 + 3] - p[i * 2 + 1]) * t, tx: x / l, tz: z / l, yz: y.yz ? y.yz[i] : 0 }; } }; iz.set(y, v); return v;
  };
  const enb = (s) => [...s].reduce((a, c) => a + (/[İIıil.,:' ]/.test(c) ? .42 : /[MWŞĞmw]/.test(c) ? 1.12 : c === c.toLocaleUpperCase('tr') && /\p{L}/u.test(c) ? .95 : .79), 0), sigdir = (s, en, ust) => Math.min(ust, en / enb(s)); // yazinin sigacagi harf boyu
  const yaz = (m, x, y, z, nx, nz, boy, renk = 4) => YAZI.push([m, +x.toFixed(2), +y.toFixed(2), +z.toFixed(2), +nx.toFixed(3), +nz.toFixed(3), +boy.toFixed(3), renk]);

  // --- celik otokorkuluk: otoyolun iki yani, baglanti kolunun sagi. 4 m'lik parcalar kiris boyunca egilir, dikmeler dik kalir
  const R0 = rng(4051);
  for (const y of yollar) {
    if (!/^motorway/.test(y.c) || y.p.length < 4) continue; const T = izle(y), m = Math.max(1, Math.round(T.L / 4)); if (T.L < 6) continue;
    for (const e of y.c === 'motorway' ? [-1, 1] : [1]) {
      const o = (y.h + (e < 0 ? .45 : .60)) * e; let a = null;
      for (let k = 0; k <= m; k++) {
        const q = T.al(T.L * k / m), b = { x: q.x - q.tz * o, z: q.z + q.tx * o, yz: q.yz };
        if (a && !a.yz && !b.yz) { const x = (a.x + b.x) / 2, z = (a.z + b.z) / 2; if (icinde(x, z, 30) && yolD(x, z, no.get(y)) > .35 && yolD(b.x, b.z, no.get(y)) > .35 && duvarD(x, z) > .3) {
          const [A, B] = e < 0 ? [a, b] : [b, a], dx = B.x - A.x, dz = B.z - A.z, l = Math.hypot(dx, dz) || 1, y0 = yuk(A.x, A.z), y1 = yuk(B.x, B.z); // kirisin yuzu yola bakar
          hed.ek(TNO.otokor, dx / 4, 0, -dz / l, x, (y1 - y0) / 4, 1, 0, (y0 + y1) / 2, dz / 4, 0, dx / l, z, 1, 1, 1, R0()); bahceD.ek(a.x, a.z, b.x, b.z); say.korkuluk++; } }
        a = b;
      }
    }
  }

  // --- otoyol cikis levhalari: 1000 m, 500 m once ve cikista. Ad ve numara haritadaki kavsak dugumunden
  const biten = new Map(), an = (x, z) => Math.round(x * 10) + '|' + Math.round(z * 10), son = (y) => an(y.p[y.p.length - 2], y.p[y.p.length - 1]); for (const y of yollar) if (y.c === 'motorway') biten.set(son(y), y);
  const cikis = new Set(); for (const n of nokta) {
    if (n.t.highway !== 'motorway_junction' || !n.t.name) continue; const K = yollar.find((y) => y.arac && y.c !== 'motorway' && Math.hypot(y.p[0] - n.x, y.p[1] - n.z) < .4); if (!K) continue;
    let M = null, sM = 0; for (const y of yollar) if (y.c === 'motorway') { const T = izle(y); for (let i = 1; i < y.p.length / 2; i++) if (Math.hypot(y.p[i * 2] - n.x, y.p[i * 2 + 1] - n.z) < .4) { M = y; sM = T.s[i]; } } if (!M) continue;
    const ad = n.t.name.replace('Karatas', 'Karataş').replace(/^D400/, 'D-400'), ref = (n.t.ref || '').replace(/^K-?/, 'K-');
    for (const [geri, alt] of [[1000, '1000 m'], [500, '500 m'], [25, 'ÇIKIŞ']]) {
      let y = M, s = sM - geri; for (let q = 0; s < 0 && q < 12; q++) { const o = biten.get(an(y.p[0], y.p[1])); if (!o || o === y) break; y = o; s += izle(o).L; } if (s < 0) continue;
      for (let d = 0; d <= 160 && s - d > 0; d += 10) {
        const q = izle(y).al(s - d), pay = y.h + 1.7, x = q.x - q.tz * pay, z = q.z + q.tx * pay, k = Math.round(x / 40) + ',' + Math.round(z / 40); if (q.yz || !icinde(x, z, 30) || yolD(x, z, no.get(y)) < .5) continue; if (cikis.has(k)) break; cikis.add(k);
        const g = yuk(x, z), n0 = [-q.tx, -q.tz], X = [-q.tz, q.tx], at = (lx, ly) => [x + X[0] * lx + n0[0] * .075, g + ly, z + X[1] * lx + n0[1] * .075]; koy('otlevha', x, g, z, yonAci(...n0), 1, 1, 1, 1, 1, 1, .5); agEkle(x, z);
        let SA = [ad]; if (ad.length > 13 && ad.includes(' ')) { let en = 99; for (let i = 1; i < ad.length; i++) if (ad[i] === ' ' && Math.abs(i - ad.length / 2) < en) { en = Math.abs(i - ad.length / 2); SA = [ad.slice(0, i), ad.slice(i + 1)]; } } const hb = Math.min(...SA.map((s) => sigdir(s, 4.75, SA.length > 1 ? .40 : .50))); SA.forEach((s, i) => yaz(s, ...at(-6.6, SA.length > 1 ? 7.86 - i * .60 : 7.55), ...n0, hb)); yaz(alt, ...at(-7.5, 6.46), ...n0, .40); yaz(ref ? 'ÇIKIŞ ' + ref : 'ÇIKIŞ', ...at(-5.1, 8.68), ...n0, sigdir(ref ? 'ÇIKIŞ ' + ref : 'ÇIKIŞ', 1.95, .30)); say.cikis++; break;
      }
    }
  }

  // kavsagin kosesi 3,4 m yaricapla yuvarlanir (5_zemin.py): orasi haritadaki yolun disinda ama asfalttir, direk konmaz
  const asfalt = (x, z) => { if (otoda(x, z)) return true; if (kavsakD(x, z) > 13.6 || yolD(x, z) >= 3.4) return false; for (const r of [3.3, 2.4, 1.4]) for (let i = 0; i < 20; i++) if (yolD(x + Math.cos(i * Math.PI / 10) * r, z + Math.sin(i * Math.PI / 10) * r) >= 3.4) return false; return true; };
  // --- trafik levhalari: dirsek yola gore sagda, yuzu gelene bakar
  const kon = (y, s, e, tur, geri = false, pay = .55) => { // e: 1 yolun sagi, -1 solu; geri: ters yonden gelene bakar
    const q = izle(y).al(s), n0 = geri ? [q.tx, q.tz] : [-q.tx, -q.tz]; if (q.yz) return false;
    for (const [ds, dk] of [[0, 0], [1.5, 0], [-1.5, 0], [0, .5], [3, 0], [0, 1], [3, .8], [-3, 0], [4.5, 0], [-4.5, 0], [6.5, 0], [-6.5, 0], [9, 0], [-9, 0]]) { const r = izle(y).al(kls(s + ds, 0, izle(y).L)), o = (y.h + pay + dk) * e, x = r.x - r.tz * o, z = r.z + r.tx * o; if (!icinde(x, z, 30) || duvarD(x, z) < .3 || yolD(x, z, no.get(y)) < .25 || agYakin(x, z, .8) || yapida(x, z, .2) || tramD(x, z) < .5 || asfalt(x, z)) continue; const b = pay > 1 ? 1.35 : 1; if (tur === 'edskam') koy(tur, x, yuk(x, z), z, yonAci(...n0), 1, 1, 1, 1, 1, 1, .5); else koy('tlevha', x, yuk(x, z), z, yonAci(...n0), b, b, b, tur / 16 + .03, 1, 1, 0); agEkle(x, z); say.levha++; return true; } return false; };
  const kk = new Map(); for (const y of yollar) if (y.arac && y.c !== 'service') { let a = 1e9, b = 1e9, c = -1e9, d = -1e9; for (let i = 0; i < y.p.length; i += 2) { a = Math.min(a, y.p[i]); c = Math.max(c, y.p[i]); b = Math.min(b, y.p[i + 1]); d = Math.max(d, y.p[i + 1]); } kk.set(y, [a, b, c, d]); }
  const enYakin = (x, z, m, sec = null) => { let en = m, r = null; for (const [y, k] of kk) { if (x < k[0] - en || z < k[1] - en || x > k[2] + en || z > k[3] + en || (sec && !sec(y))) continue; const p = y.p, T = izle(y); for (let i = 0; i + 3 < p.length; i += 2) { const dx = p[i + 2] - p[i], dz = p[i + 3] - p[i + 1], L = dx * dx + dz * dz || 1, t = kls(((x - p[i]) * dx + (z - p[i + 1]) * dz) / L, 0, 1), d = Math.hypot(p[i] + dx * t - x, p[i + 1] + dz * t - z); if (d < en) { en = d; r = { y, s: T.s[i / 2] + Math.sqrt(L) * t }; } } } return r; };
  for (const n of nokta) {
    const t = n.t.highway; if (!['give_way', 'stop', 'crossing', 'speed_camera'].includes(t) || !icinde(n.x, n.z, 30)) continue; const r = enYakin(n.x, n.z, 14); if (!r) continue; const ters = n.t.direction === 'backward' && !r.y.tek;
    if (t === 'give_way' || t === 'stop') kon(r.y, r.s, ters ? -1 : 1, t === 'stop' ? 3 : 2, ters);
    else if (t === 'crossing') { kon(r.y, Math.max(0, r.s - 4), 1, 5); if (r.y.tek) { if (r.y.h > 3.3) kon(r.y, Math.max(0, r.s - 4), -1, 5); } else kon(r.y, r.s + 4, -1, 5, true); }
    else { const h = HIZ.indexOf(+n.t.maxspeed); if (h >= 0) kon(r.y, Math.max(0, r.s - 40), 1, 6 + h, false, 1.1); kon(r.y, Math.max(0, r.s - 20), 1, 15, false, 1.1); }
  }
  // hiz siniri: deger degistigi yerde, gidis yonunde
  const onceki = new Map(); for (const y of yollar) if (y.arac) { const k = son(y); (onceki.get(k) || onceki.set(k, []).get(k)).push(y); }
  for (const y of yollar) {
    const h = HIZ.indexOf(+y.t.maxspeed); if (h < 0 || !y.arac) continue; const T = izle(y); if (T.L < 45) continue; const g = onceki.get(an(y.p[0], y.p[1])) || []; if (g.some((o) => o.t.maxspeed === y.t.maxspeed)) continue;
    kon(y, Math.min(30, T.L * .4), 1, 6 + h, false, /^(motorway|trunk)/.test(y.c) ? 1.2 : .55); if (!y.tek) kon(y, T.L - Math.min(30, T.L * .4), -1, 6 + h, true);
  }
  // tek yonlu mahalle sokaklari: girisinde "tek yon", cikisinda karsidan gelene "girilmez". Donel kavsak girisleri: "yol ver" ve "ada etrafinda donunuz"
  const DU = new Map(); for (const y of yollar) if (y.arac && y.c !== 'service') for (let i = 0; i < y.p.length; i += 2) { const k = an(y.p[i], y.p[i + 1]); (DU.get(k) || DU.set(k, []).get(k)).push([y, i / 2]); }
  for (const y of yollar) {
    if (!y.arac || y.gobek || y.c === 'service' || y.mini) continue; const T = izle(y), n = y.p.length / 2;
    for (const u of [0, 1]) {
      const L = (DU.get(an(y.p[u ? (n - 1) * 2 : 0], y.p[u ? (n - 1) * 2 + 1 : 1])) || []).filter(([o]) => o !== y); if (!L.length) continue; const pay = Math.max(...L.map(([o]) => o.h)) + 2.6; if (T.L < pay * 2 + 6) continue;
      if (L.some(([o]) => o.gobek)) { if (!u && y.tek) continue; kon(y, u ? T.L - pay - .5 : pay + .5, u ? 1 : -1, 2, !u); kon(y, u ? T.L - pay - 3.2 : pay + 3.2, u ? 1 : -1, 4, !u); continue; }
      if (!y.tek || !/^(residential|unclassified|living_street|tertiary|secondary)$/.test(y.c) || (L.length === 1 && L[0][0].tek && (L[0][1] === 0 || L[0][1] === L[0][0].p.length / 2 - 1))) continue; // ayni sokagin devami
      if (L.every(([o]) => o.tek && o.ad === y.ad && y.ad)) continue; if (u) kon(y, T.L - pay, 1, 0, true); else kon(y, pay, 1, 1);
    }
  }

  // --- sokak adi levhalari: adi haritada yazan yolun kavsak kosesinde, direkte; her levha kendi sokagina paralel, iki yuzu yazili
  const kose = new Set(), kis = (s) => s.replace(/\bMareşal\b/, 'Mrş.').replace(/\bProf\. ?Dr\. ?/, 'Prof.Dr.').replace(/\bNolu\b/, 'Nolu').trim();
  for (const [, L0] of DU) {
    const L = L0.filter(([y]) => !y.gobek && !/^motorway/.test(y.c) && !y.mini); if (L.length < 2) continue; const [y0, i0] = L[0], x0 = y0.p[i0 * 2], z0 = y0.p[i0 * 2 + 1]; if (!icinde(x0, z0, 30)) continue;
    const Y = []; for (const [y, i] of L) { const n = y.p.length / 2; for (const j of [i - 1, i + 1]) if (j >= 0 && j < n) { const dx = y.p[j * 2] - x0, dz = y.p[j * 2 + 1] - z0, l = Math.hypot(dx, dz) || 1; Y.push({ y, v: [dx / l, dz / l], l }); } }
    const A = Y.filter((q) => q.y.ad); if (!A.length) continue; const ka = Math.round(x0 / 30) + ',' + Math.round(z0 / 30); if (kose.has(ka)) continue;
    let en = null; for (const a of A) for (const b of Y) { const c = a.v[0] * b.v[0] + a.v[1] * b.v[1]; if (a === b || Math.abs(c) > .75 || (b.y.ad && b.y.ad === a.y.ad)) continue; const p = (b.y.ad ? 2 : 0) + (a.y.ana ? 1 : 0) - Math.abs(c); if (!en || p > en.p) en = { a, b, p, c }; } if (!en) continue;
    const { a, b, c } = en, si = Math.sqrt(1 - c * c); let yer = null;
    for (const ek of [.10, .45, .95, 1.6, 2.4]) { for (const [e, f] of [[1, 1], [1, -1], [-1, 1], [-1, -1]]) { const kp = Math.max(.6, 3.4 - 3.28 * Math.sqrt((1 - c * e * f) / 2)) + ek /* kose 3,4 m yaricapla yuvarlak: direk kaldirimda kalsin */, pa = (b.y.h + kp) / si, pb = (a.y.h + kp) / si, x = x0 + a.v[0] * pa * e + b.v[0] * pb * f, z = z0 + a.v[1] * pa * e + b.v[1] * pb * f; if (duvarD(x, z) < .35 || yolD(x, z) < .3 || agYakin(x, z, .9) || yapida(x, z, .2) || tramD(x, z) < .5 || asfalt(x, z)) continue; yer = [x, z]; break; } if (yer) break; } if (!yer) continue; kose.add(ka);
    const [x, z] = yer, g = yuk(x, z); koy('sdirek', x, g, z, 0, 1, 1, 1, 1, 1, 1, 0); agEkle(x, z); let kat = 0;
    for (const q of [a, b]) { if (!q.y.ad) continue; const ad = kis(q.y.ad), boy = sigdir(ad, .97, .125), y1 = g + 2.72 - kat * .29, nx = -q.v[1], nz = q.v[0]; const X = x + q.v[0] * .57, Z = z + q.v[1] * .57; koy('slevha', X, y1, Z, yonAci(nx, nz), 1, 1, 1, 1, 1, 1, 0); for (const s of [1, -1]) yaz(ad, X + nx * .021 * s, y1, Z + nz * .021 * s, nx * s, nz * s, boy); kat++; } say.sokak++;
  }
  // --- otobus duraklari: yeri ve adi belediyenin listesinden (2.000'den cok). Yer varsa kapali durak, yoksa direkli levha; hangisinin kapali oldugu listede yazmaz
  const dYol = (y) => !/^motorway/.test(y.c) && !y.gobek && !y.mini && y.h > 2.2 && y.tas !== 2;
  for (const s of BEL.durak) {
    const r = enYakin(s.x, s.z, 34, dYol); if (!r) continue; const y = r.y, T = izle(y), q0 = T.al(r.s), yn = -(s.x - q0.x) * q0.tz + (s.z - q0.z) * q0.tx, e = y.tek || yn >= 0 ? 1 : -1; let ok = false;
    const ad = (MARKA.test(s.ad) ? y.ad || '' : s.ad).toLocaleUpperCase('tr').replace(/\s+\d$/, '').replace(/\.\d$/, '.').slice(0, 46) || 'DURAK ' + s.id;
    if (y.ana || y.h > 3.3) for (const ds of [0, 3, -3, 6, -6, 10, -10, 14, -14]) { const u = r.s + ds; if (u < 6 || u > T.L - 6) continue; const p = T.al(u); if (p.yz) continue; const o = (y.h + 1.36) * e, x = p.x - p.tz * o, z = p.z + p.tx * o; if (!icinde(x, z, 30) || kavsakD(p.x, p.z) < 11 || gecitY(p.x, p.z, 4) || agYakin(x, z, 2.2)) continue; let bos = true; for (const g of [-1.95, 0, 1.95]) for (const d of [-.78, .82]) { const X = x + p.tx * g - p.tz * e * d, Z = z + p.tz * g + p.tx * e * d; if (duvarD(X, Z) < .35 || yolD(X, Z, no.get(y), true) < .4 || yapida(X, Z, .3) || tramD(X, Z) < .6) { bos = false; break; } } if (!bos) continue;
      const n0 = [p.tz * e, -p.tx * e], g = yuk(x, z) + .12; koy('durak', x, g, z, yonAci(...n0), 1, 1, 1, 1, 1, 1, .5); for (const k of [-1.5, 0, 1.5]) agEkle(x + p.tx * k, z + p.tz * k); const b = [-n0[0] * .62, -n0[1] * .62]; bahceD.ek(x + b[0] - p.tx * 1.9, z + b[1] - p.tz * 1.9, x + b[0] + p.tx * 1.9, z + b[1] + p.tz * 1.9); yaz(ad, x + n0[0] * .83, g + 2.47, z + n0[1] * .83, ...n0, sigdir(ad, 3.7, .16)); say.durak++; ok = true; break; }
    if (!ok) for (const [ds, dk] of [[0, 0], [2, 0], [-2, 0], [0, .5], [5, 0], [-5, 0], [0, 1]]) { const p = T.al(kls(r.s + ds, 0, T.L)), o = (y.h + .55 + dk) * e, x = p.x - p.tz * o, z = p.z + p.tx * o; if (p.yz || !icinde(x, z, 30) || duvarD(x, z) < .34 || yolD(x, z, no.get(y), true) < .25 || agYakin(x, z, .8) || yapida(x, z, .2) || tramD(x, z) < .4 || asfalt(x, z)) continue; const n0 = [-p.tx * e, -p.tz * e], g = yuk(x, z); koy('dlevha', x, g, z, yonAci(...n0), 1, 1, 1, 1, 1, 1, .5); agEkle(x, z); yaz(ad, x + n0[0] * .046, g + 2.02, z + n0[1] * .046, ...n0, sigdir(ad, .52, .06)); say.dlevha++; break; }
  }

  // --- kasisler: yolu bastan basa kesen 1 m'lik parcalar; yerleri bisikletin sarsintisi icin de yazilir
  const KAS = []; for (const y of yollar) for (const u of y.kasis || []) { const p = izle(y).al(u), w = y.h * 2 - .3, m = Math.max(2, Math.round(w)), k = w / m; for (let i = 0; i < m; i++) { const o = -w / 2 + (i + .5) * k, x = p.x - p.tz * o, z = p.z + p.tx * o; hed.ek(TNO.kasis, p.tz * k, 0, p.tx, x, yuk(x + p.tz * k / 2, z - p.tx * k / 2) - yuk(x - p.tz * k / 2, z + p.tx * k / 2), 1, yuk(x + p.tx / 2, z + p.tz / 2) - yuk(x - p.tx / 2, z - p.tz / 2), yuk(x, z), -p.tx * k, 0, p.tz, z, 1, 1, 1, .5); } /* parca yolun egimine yatar */ KAS.push(p.x, p.z, p.tx, p.tz, w / 2); say.kasis++; }

  // --- kirmizi isik kameralari ve ortalama hiz noktalari (belediyenin haritasi)
  for (const k of BEL.kamera) { let s = null, m = 95; for (const q of IS) { const d = Math.hypot(q.x - k.x, q.z - k.z); if (d < m && !q.orta) { m = d; s = q; } } if (!s) continue; const gor = new Set(); for (const q of [...s.yak].sort((a, b) => b.r - a.r)) { if (gor.size > 1 || gor.has(q.g)) continue; gor.add(q.g); const y = q.b.y, us = y.us[q.u ? q.b.i1 : q.b.i0], yn = q.u ? -1 : 1, L = q.b.L; if (kon(y, us + yn * Math.min((q.b.dur[q.u] || 8) + 16, L * .8), q.u ? 1 : -1, 'edskam', !q.u, .75)) say.kamera++; if (L > 60) kon(y, us + yn * Math.min(58, L * .9), q.u ? 1 : -1, 15, !q.u); } }
  for (const k of BEL.hiz) { const r = enYakin(k.x, k.z, 45, (y) => y.ana && !y.gobek); if (r && kon(r.y, r.s, 1, 'edskam', false, .8)) say.kamera++; }

  // --- GaziBis bisiklet istasyonlari (yeri, adi, yuva sayisi gercek) ve bisiklet bakim noktalari
  const bos = (x, z, tx, tz, w, d) => { for (let a = -w / 2; a <= w / 2 + .01; a += Math.max(w / 6, .4)) for (const b of [-d / 2, 0, d / 2]) { const X = x + tx * a - tz * b, Z = z + tz * a + tx * b; if (!icinde(X, Z, 30) || duvarD(X, Z) < .5 || yolD(X, Z, -1, true) < .35 || yapida(X, Z, .3) || tramD(X, Z) < .6 || agYakin(X, Z, .85)) return false; } return true; };
  const ara = (x, z, tx, tz, w, d) => { for (let r = 0; r <= 22; r += 2) for (let a = 0; a < (r ? 12 : 1); a++) { const X = x + Math.cos(a * Math.PI / 6) * r, Z = z + Math.sin(a * Math.PI / 6) * r; if (bos(X, Z, tx, tz, w, d)) return [X, Z]; } return null; }, R1 = rng(515); let gz = 0, tm = 0;
  for (const s of BEL.gazibis) { const r = enYakin(s.x, s.z, 70, dYol), q = r ? izle(r.y).al(r.s) : { tx: 1, tz: 0, x: s.x, z: s.z - 1 }, yn = Math.sign((s.x - q.x) * -q.tz + (s.z - q.z) * q.tx) || 1; for (const sira of [1, 2]) { const m = Math.ceil(s.sayi / sira), w = m * .62 + 1.6, d = sira > 1 ? 4 : 2; const p = ara(s.x, s.z, q.tx, q.tz, w, d); if (!p) continue; const n0 = [q.tz * yn, -q.tx * yn];
      for (let t = 0; t < sira; t++) for (let i = 0; i < m; i++) { const a = (i - (m - 1) / 2) * .62, g = sira > 1 ? (t ? -1 : 1) : 0, x = p[0] + q.tx * a + n0[0] * g * .95, z = p[1] + q.tz * a + n0[1] * g * .95, ac = yonAci(n0[0] * (g < 0 ? -1 : 1), n0[1] * (g < 0 ? -1 : 1)); koy('gbdok', x, yuk(x, z) + .13, z, ac, 1, 1, 1, 1, 1, 1, .5); if (R1() < .62) koy('gbbis', x, yuk(x, z) + .15, z, ac, 1, 1, 1, 1, 1, 1, R1()); }
      const x = p[0] + q.tx * (w / 2 - .35), z = p[1] + q.tz * (w / 2 - .35), g = yuk(x, z) + .13; koy('gbkule', x, g, z, yonAci(...n0), 1, 1, 1, 1, 1, 1, .5); yaz('GaziBis', x + n0[0] * .115, g + 2.02, z + n0[1] * .115, ...n0, sigdir('GaziBis', .50, .125)); for (let a = -w / 2; a < w / 2; a += 1.5) agEkle(p[0] + q.tx * a, p[1] + q.tz * a); bahceD.ek(p[0] - q.tx * w / 2, p[1] - q.tz * w / 2, p[0] + q.tx * w / 2, p[1] + q.tz * w / 2); gz++; break; } }
  for (const s of BEL.onarim) { const r = enYakin(s.x, s.z, 70, dYol), q = r ? izle(r.y).al(r.s) : { tx: 1, tz: 0, x: s.x, z: s.z - 1 }, yn = Math.sign((s.x - q.x) * -q.tz + (s.z - q.z) * q.tx) || 1, p = ara(s.x, s.z, q.tx, q.tz, 1.6, 1.2); if (!p) continue; const n0 = [q.tz * yn, -q.tx * yn], g = yuk(p[0], p[1]) + .13; koy('btamir', p[0], g, p[1], yonAci(...n0), 1, 1, 1, 1, 1, 1, .5); agEkle(p[0], p[1]); yaz('BİSİKLET', p[0] + n0[0] * .125, g + 1.50, p[1] + n0[1] * .125, ...n0, .052); yaz('TAMİR', p[0] + n0[0] * .125, g + 1.42, p[1] + n0[1] * .125, ...n0, .052); tm++; }
  log(`durak: kapali ${say.durak}, direkli ${say.dlevha} / ${BEL.durak.length}; kasis ${say.kasis}; kamera ${say.kamera}; GaziBis ${gz} / ${BEL.gazibis.length}; bisiklet tamir ${tm} / ${BEL.onarim.length}`);
  log(`otokorkuluk ${(say.korkuluk * 4 / 1000).toFixed(1)} km, cikis levhasi ${say.cikis}, sokak adi diregi ${say.sokak}, trafik levhasi ${say.levha}, yazi ${YAZI.length}`);
  return { YAZI, KAS };
}
