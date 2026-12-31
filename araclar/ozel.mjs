// Hangi bina ne: haritadaki alanlara (okul, universite, hastane, sanayi, site...) ve binanin bicimine gore tur; adi bilinen yapilar icin tek tek kayit.
// Sonuc: b.oz = { t: tasarim, kat, kb, zem, boy, ub, renk, cati, ek } ya da yok (siradan ev, dukkan, tas ev: eski kurallar)
import { TNO2, tasarim } from './tasar.mjs';
import { YAPI } from './yapilar.mjs';
const AL = [ // [sart, tur, oncelik]
  [(t) => t.amenity === 'hospital' || t.healthcare === 'hospital' || t.building === 'hospital', 'hastane', 9], [(t) => /^(school|kindergarten)$/.test(t.amenity) || t.landuse === 'education', 'okul', 8], [(t) => /^(university|college|research_institute)$/.test(t.amenity), 'uni', 7],
  [(t) => t.landuse === 'governmental' || t.amenity === 'townhall' || t.amenity === 'courthouse' || t.amenity === 'police', 'kamu', 7], [(t) => t.landuse === 'military' || t.military || t.amenity === 'prison', 'asker', 6], [(t) => t.man_made === 'works' || t.power === 'plant', 'sanayi', 5],
  [(t) => t.landuse === 'industrial', 'sanayi', 4], [(t) => /^(commercial|retail)$/.test(t.landuse), 'ticaret', 4], [(t) => t.landuse === 'residential' && t.name, 'site', 3], [(t) => t.landuse === 'cemetery', 'mezar', 5]];
const BT = { school: 'okul', kindergarten: 'okul', 'high school': 'okul', university: 'uni', college: 'uni', hospital: 'hastane', clinic: 'hastane', industrial: 'sanayi', manufacture: 'sanayi', warehouse: 'sanayi', commercial: 'ticaret', office: 'ticaret', hotel: 'otel', dormitory: 'yurt', public: 'kamu', civic: 'kamu', government: 'kamu', police: 'kamu', train_station: 'kamu', sports_hall: 'spor', sports_centre: 'spor' };
const tur1 = (t) => (t.amenity === 'marketplace' ? 'pazar' : t.amenity === 'fire_station' ? 'itfaiye' : /\bavm\b|al[ıi][şs]veri[şs] merkezi/i.test(t.name || '') ? 'avm' : null) || BT[t.building] || (/^(townhall|courthouse|police|fire_station|post_office)$/.test(t.amenity) || t.office === 'government' ? 'kamu' : t.amenity === 'hospital' || t.amenity === 'clinic' ? 'hastane' : t.amenity === 'school' ? 'okul' : t.amenity === 'university' ? 'uni' : t.shop === 'mall' ? 'avm' : t.tourism === 'hotel' ? 'otel' : t.leisure === 'sports_centre' || t.leisure === 'sports_hall' ? 'spor' : t.amenity === 'library' || t.amenity === 'theatre' || t.amenity === 'arts_centre' || t.amenity === 'community_centre' ? 'kultur' : t.man_made === 'works' ? 'sanayi' : null);

// Gecekondu ve kendi yapisi evlerin yogun oldugu mahalleler (merkez x, z, yaricap): Sehitkamil ve Sahinbey'in dogusundaki, guneyindeki eski yerlesimler
const GECE = [[1428, -200, 620], [-327, -1214, 380], [1538, 2798, 480], [597, 2256, 420], [3042, 1621, 520], [1448, 1620, 360], [2674, 2839, 480], [1893, 2352, 420], [1224, 2278, 380], [834, 2816, 420], [2281, 2667, 420], [2714, 2279, 420], [63, 3196, 420], [46, 2330, 480], [-514, 2899, 420], [3454, 2214, 480], [-102, -1773, 420], [700, -1406, 380], [816, -2139, 380], [2433, 307, 420], [2022, 299, 380], [2054, -751, 420], [2475, -255, 380], [3504, -860, 420], [-1147, 1569, 320], [-1417, 1310, 320], [4531, 1781, 460], [4725, 2574, 460], [539, 1833, 320], [2007, 1908, 320], [2261, 1732, 320], [915, 1792, 300], [-1232, 2040, 320], [-774, 1911, 320]];

const KREM = [[238, 228, 204], [232, 220, 190], [242, 236, 222], [236, 214, 176], [226, 206, 172], [240, 230, 212]], OKR = [[240, 226, 186], [238, 214, 160], [236, 232, 220], [230, 210, 184], [226, 224, 214]], TASK = [[226, 214, 190], [218, 204, 178], [232, 224, 206], [206, 192, 168]], METAL = [[214, 216, 214], [200, 204, 206], [226, 226, 220], [186, 196, 204], [150, 172, 190], [204, 194, 172], [118, 146, 172], [168, 176, 170]], BETON = [[200, 196, 186], [190, 186, 176], [208, 204, 196]];
const SITER = [[238, 230, 214], [232, 220, 198], [240, 236, 226], [226, 212, 190], [220, 214, 204], [236, 222, 200], [214, 206, 194]], DAM = [[170, 172, 172], [142, 150, 156], [186, 178, 166], [150, 70, 56], [98, 116, 134], [196, 196, 190]];

const KCARSI = [[-6215, 3503, 64]];
// binanin uzerine yazilacak kurum adi: yalniz kamu kurumlari; ozel isletme ve marka adi yazilmaz
export function kurumAdi(ad, tur) {
  if (/yerle[şs]ke|kamp[üu]s|lojman|otopark|\bwc\b|b?lok$|blok |leyman|arsa|kantin|trafo|depo|cafe|restoran|d[üu]ğ[üu]n|market|havuz|s[üu]r[üu]c[üu]/i.test(ad)) return null;
  if (/[öo]zel|kolej|sanko|medical|hatem|g[öo]zde|d[üu]ztepe ya|defa|liv |amerikan|konuko|kre[şs]|onkoloji merkezi|final|bah[çc]e[şs]ehir|do[ğg]a |gvd|vakf[ıi]/i.test(ad)) return tur === 'hastane' ? 'HASTANE' : null;
  const s = ad.replace(/^\(.*?\)\s*/, '').replace(/\s*\(.*?\)/g, '').replace(/\bIlk/g, 'İlk').replace(/Eminiyet/g, 'Emniyet').replace(/\bIl\b/g, 'İl').replace(/Saglık|Saglik/g, 'Sağlık').replace(/Universite/g, 'Üniversite').replace(/Egitim/g, 'Eğitim').replace(/Müh\./g, 'Mühendisliği').replace(/\s+/g, ' ').trim().toLocaleUpperCase('tr');
  return s.length < 4 || s.length > 64 ? null : s;
}

export function ozelKur(B, sekil, { alan, icte, kutu, orta, csr, rng, kls, kent, doe, log, eskiMi }) {
  // alanlar
  const L = []; for (const s of sekil) { if (!s.r || s.r.length < 6) continue; for (const [f, tur, on] of AL) if (f(s.t) && !(s.t.building && s.t.building !== 'no' && tur !== 'hastane')) { const S = Math.abs(alan(s.r)); if (S > 300) L.push({ r: s.r, tur, on, S, k: kutu(s.r), ad: s.t.name || '', kuc: /k[uü][cç][uü]k|k[üu]sget|esnaf|ayakkab|oto |galeri|sitesi|gatem|[öo]rnek/i.test(s.t.name || '') }); break; } }
  const g = csr(120, L.length, (i, K) => { const k = L[i].k; K[0] = k[0]; K[1] = k[1]; K[2] = k[2]; K[3] = k[3]; });
  const alanda = (x, z) => { let en = null; const c = g.al(x, z); if (c >= 0) for (let q = g.b[c]; q < g.b[c + 1]; q++) { const a = L[g.l[q]]; if (x < a.k[0] || x > a.k[2] || z < a.k[1] || z > a.k[3] || (en && (a.on < en.on || (a.on === en.on && a.S > en.S)))) continue; if (icte(a.r, x, z)) en = a; } return en; };
  const say = {}, sec = (a, u) => a[Math.min(a.length - 1, Math.floor(u * a.length))], isim = new Map();
  for (const y of YAPI) { let en = null, m = 1e9; for (const b of B) { const d = Math.hypot(b.x - y.x, b.z - y.z); if (d < 90 && (!y.S || b.S > y.S) && d - Math.sqrt(b.S) * .1 < m && (d < 14 || (y.S && d < 60) || icte(b.r, y.x, y.z))) { m = d - Math.sqrt(b.S) * .1; en = b; } } if (en) isim.set(en, y); else log(`bulunamadi: ${y.ad} (${y.x}, ${y.z})`); }
  const SIRA = siralar(B, (b) => !b.anit && b.S > 20 && b.S < 2600 && b.bit > .12 && (tur1(b.t) === 'sanayi' || (!tur1(b.t) && alanda(b.x, b.z)?.tur === 'sanayi'))), ATS = [['atl1', .30], ['atl2', .44], ['atl4', .53], ['atl5', .64], ['atl6', .72], ['atl7', .77], ['atl3', 1]], ATR = [...KREM, ...BETON, [230, 232, 232], [212, 218, 222], [218, 222, 208], [226, 212, 196], [206, 210, 214]];
  for (const b of B) {
    if (b.anit) continue; const y = isim.get(b), R = rng(Math.floor((b.toh ? b.toh[0] : b.x) * 13 + (b.toh ? b.toh[1] : b.z) * 29) ^ 0x51ED), u1 = R(), u2 = R(), u3 = R(), u4 = R(), a = alanda(b.x, b.z), T = tur1(b.t), S = b.S, cami = b.t.building === 'mosque' || b.t.amenity === 'place_of_worship';
    b.alanT = a?.tur || null; if (cami && !y) continue;
    let tur = y?.tur || (a && a.on >= 7 && T !== 'avm' ? a.tur : T) || a?.tur || null, o = null; const e = parseInt(b.t['building:levels']) > 0 ? parseInt(b.t['building:levels']) : 0, lv = e || Math.round(b.kt || 0), kreK = sec(KREM, u2), blok = sR(b, rng);
    if (!y && b.t.amenity !== 'toilets' && ((tur === 'uni' && S < 300 && KCARSI.some(([x, z, r]) => Math.hypot(b.x - x, b.z - z) < r)) || (T === null && a && /^(uni|hastane)$/.test(a.tur) && S < 600 && ((b.t.shop && b.t.shop !== 'mall') || /^(cafe|restaurant|fast_food|bank|pharmacy|food_court|ice_cream)$/.test(b.t.amenity || ''))))) { b.kcarsi = 1; tur = 'uni'; } // kampus carsisinin kucuk yapilari: kafe, lokanta, banka (zemin katinda camekan acilir)
    if (!tur && T === null && b.t.building === 'roof') continue;
    if (tur === 'okul') { const k = e || (S > 1400 ? 3 : S > 380 ? (u1 < .45 ? 4 : 3) : S > 150 ? 2 : 1); o = { t: S < 150 ? 'kamu2' : 'okul' + (1 + Math.floor((a ? rng(Math.floor(a.S))() : u3) * 5)), kat: k, renk: sec(OKR, a ? rng(Math.floor(a.S) + 5)() : u2), cati: 'kirma' }; if (o.t === 'okul5') o.renk = sec(TASK, u2); }
    else if (tur === 'uni') o = { t: S < 200 ? 'kamu2' : sec(['uni1', 'uni2', 'uni4', 'uni3', 'uni1'], u1), kat: e || (S > 350 ? (u3 < .6 ? 3 : 4) : S > 160 ? 2 : 1), renk: sec(u1 < .2 || u1 > .8 ? TASK : KREM, u2), cati: S < 900 && u4 < .4 ? 'kirma' : 'duz', ...(b.kcarsi ? { zem: 4.2 } : {}) };
    else if (tur === 'hastane') o = { t: S > 4000 ? 'hast1' : S > 260 ? (u1 < .55 ? 'hast2' : 'hast1') : 'kamu2', kat: e || (S > 6000 ? 5 : S > 900 ? 6 : S > 400 ? 4 : S > 160 ? 2 : 1), renk: u1 < .55 ? kreK : [234, 236, 234], ek: S > 1500 ? { makine: 1 } : null };
    else if (tur === 'pazar') o = { t: 'pazar', kat: 1, boy: S > 3000 ? 8.8 : 7.6, renk: [226, 226, 220], cati: 'duz', ek: { isiklik: 1 }, pazar: true }; // kapali semt pazari: yanlari acik genis salon
    else if (tur === 'itfaiye') o = { t: 'itfaiye', kat: e || (S > 300 ? 2 : 1), renk: [230, 226, 216], cati: 'duz', ek: { bayrak: 1 } };
    else if (tur === 'kamu') o = { t: S > 500 ? sec(['kamu1', 'kamu2', 'kamu3', 'kamu4'], u1) : 'kamu2', kat: e || (S > 1200 ? 5 : S > 400 ? 4 : S > 160 ? 2 : 1), renk: sec(TASK, u2), ek: S > 800 ? { makine: 1 } : null };
    else if (tur === 'avm') o = { t: sec(['avm1', 'avm2', 'avm3'], u1), kat: 1, boy: S > 3000 ? 17 : S > 900 ? 12 : 7, renk: sec([[222, 220, 214], [206, 198, 184], [190, 194, 196]], u2), ek: { makine: 1 } };
    else if (tur === 'ticaret' && S > 220) o = S > 2500 && !e ? { t: 'fab4', kat: 2, renk: sec(METAL, u2), cati: 'duz' } : { t: sec(['ofis1', 'ofis3', 'ofis2', 'ofis4'], u1), kat: e || Math.max(3, Math.min(lv, 9)), renk: sec([[214, 214, 210], [186, 190, 192], [222, 214, 198]], u2), ek: { makine: 1 } };
    else if (tur === 'otel') o = { t: sec(['ofis3', 'yurt', 'ofis1'], u1), kat: e || Math.max(5, lv), renk: sec(TASK, u2), ek: { makine: 1 } };
    else if (tur === 'yurt') o = { t: 'yurt', kat: e || 5, renk: sec(KREM, u2) };
    else if (tur === 'spor') o = { t: 'spor', kat: 1, boy: S > 1500 ? 14 : 9, renk: sec(METAL, u2), cati: 'besik' };
    else if (tur === 'kultur' && S > 260) o = { t: sec(['kamu3', 'kamu1', 'uni1'], u1), kat: e || (S > 700 ? 3 : 2), renk: sec(TASK, u2) };
    else if (tur === 'asker' && S > 90) o = { t: 'asker', kat: e || (S > 350 ? 3 : 1), renk: sec([[222, 212, 184], [206, 200, 172], [226, 218, 200]], u2), cati: 'kirma' };
    else if (!tur && T === null && e < 4 && S > 1900 && b.cov < .62 && !eskiMi(b) && (b.kt >= 3.6 || kent(b.x, b.z) > .72)) { const k = e || 2, tt = sec(['avm2', 'fab4', 'ofis3', 'avm1', 'fab4'], u1); o = { t: tt, kat: k, ...(tt[0] === 'a' ? { boy: 1.2 + 4.6 * k } : {}), renk: sec([[222, 214, 198], [214, 214, 210], [206, 198, 184], [196, 200, 202]], u2), cati: 'duz', ek: { makine: 1 } }; } // apartmanlarin arasindaki adsiz buyuk yapi: magaza, market, dugun salonu. Fabrika degil
    else if (tur === 'sanayi' || (!tur && !e && S > 2300 && b.cov < .62 && !eskiMi(b))) { // fabrika, depo, atolye
      const kuc = a?.kuc || (b.bit > .3 && S < 1600);
      const sr = SIRA.get(b); if (sr && S > 34) { const h = rng(sr[0] * 7919 + 17), q = [h(), h(), h(), h(), h(), h()], k = e || Math.max(1, Math.min(2, (q[1] < .42 ? 1 : 2) + (u1 < .07 ? 1 : u1 > .95 ? -1 : 0))), t = u3 < .86 ? ATS.find((v) => q[0] <= v[1])[0] : ATS.find((v) => u4 <= v[1])[0]; o = { t, kat: k, zem: k === 1 ? 4.9 + q[2] * 1.3 : 4.3 + q[2] * .5, renk: u2 < .45 ? sec(ATR, q[3]) : sec(ATR, (u2 - .45) / .55), cati: q[4] < .40 && sr[1] > .8 && b.dolu > .88 ? 'besik' : 'duz', is: 1 }; }
      else if (S < 40) o = null; else if (S < 150) o = { t: 'atl3', kat: 1, zem: 3.4, renk: sec(KREM, u2), cati: 'duz' };
      else if (S < 1100 || (kuc && S < 2600) || ((b.kay || 0) >= 3 && b.kay > S / 2600)) { const k = e || (u1 < .55 ? 1 : 2); o = { is: 1, t: sec(['atl1', 'atl3', 'atl2', 'atl1', 'atl5', 'atl4'], u3), kat: k, zem: k === 1 ? 5.4 + u4 : 4.4, renk: sec(u3 < .33 ? KREM : BETON, u2), cati: u4 < .45 && b.dolu > .88 ? 'besik' : 'duz' }; }
      else { const w = u1; o = { t: w < .46 ? 'fab1' : w < .72 ? 'fab2' : w < .84 ? 'fab3' : 'depo', kat: 1, boy: (S > 6000 ? 10.5 : 8.4) + u3 * 2.4, renk: w < .46 || w >= .84 ? sec(METAL, u2) : sec(BETON, u2), cati: b.dolu > .84 ? (w >= .72 && w < .84 && u4 < .55 ? 'testere' : 'besik') : 'duz', on: S > 2200 && u4 < .7 ? 'fab4' : null, dam: sec(DAM, rng(Math.floor(S * 7))()) }; }
    } else if (S > 170 && S < 1900 && !eskiMi(b) && (tur === 'site' || b.t.building === 'apartments' || (b.kumeN >= 3 && b.cov < .30 && b.bit < .26 && S > 210)) && lv >= 5 && !(b.anaYol && S < 700)) { // siteler: es bloklar ayni cephe, ayni renk
      const k = Math.max(5, Math.min(lv, 22)); o = { t: sec(['site1', 'site2', 'site3', 'site4'], blok[0]), kat: k, renk: sec(SITER, blok[1]), site: true, ek: { blok: 1 }, bl: blok };
    } else if (!tur && S > 24 && S < 175 && !e && lv <= 3 && !eskiMi(b)) { // gecekondu: kucuk, plansiz, sik
      let m = 0; for (const [x, z, r] of GECE) m = Math.max(m, 1 - Math.hypot(b.x - x, b.z - z) / r); const p = kls(m * 2.2, 0, 1) * kls((b.cov - .16) * 6, 0, 1) * (S > 130 ? .45 : .8);
      if (u1 < p && !b.kay) { const k = Math.min(2, S > 60 && u3 < .42 ? 2 : 1); o = { t: sec(['gec1', 'gec2', 'gec4', 'gec3', 'gec1'], u4), kat: k, renk: sec([[222, 220, 210], [206, 214, 214], [232, 226, 206], [198, 206, 190], [226, 206, 188], [188, 200, 210]], u2), cati: 'gece', gece: true }; if (o.t === 'gec4') o.renk = sec([[176, 170, 158], [188, 182, 168], [168, 160, 148]], u2); }
    }
    if (y && o) o.bl = null;
    if (y) o = { ...(o || { t: 'kamu2', kat: 3, renk: sec(TASK, u2) }), ...y, yapi: 1, ek: { ...(o?.ek || {}), ...(y.ek || {}) } };
    if (!o || TNO2[o.t] === undefined) { if (o) throw new Error('tasarim yok: ' + o.t); continue; }
    const t = tasarim(o.t); o.no = TNO2[o.t]; o.zem ??= t.zem; o.kb ??= t.kb; o.bay ??= t.bay; o.ub ??= 0; o.tur = o.gece ? 'gecekondu' : o.site ? 'site' : tur || 'sanayi'; o.cati ??= 'duz'; o.f = .95 + u4 * .06; o.renk = o.renk.map((v) => Math.min(255, v * (o.site || y ? 1 : o.f)));
    if (o.boy) o.kat = Math.max(1, Math.round((o.boy - o.zem) / o.kb) + 1); if (o.ek?.yazi) o.adi = o.ek.yazi; else if (b.t.name && T && /^(okul|uni|hastane|kamu|kultur|spor)$/.test(tur)) o.adi = kurumAdi(b.t.name, tur); if (a && a.ad && /^(okul|uni|hastane|kamu)$/.test(a.tur) && !o.adi && S > (a.enS || 90)) { a.enS = S; a.enB = b; } b.oz = o; say[o.tur] = (say[o.tur] || 0) + 1;
  }
  for (const a of L) if (a.enB?.oz && !a.enB.oz.adi) { const o = a.enB.oz; o.adi = kurumAdi(a.ad, a.tur); if (a.tur === 'okul' || a.tur === 'kamu') o.ek = { ...(o.ek || {}), bayrak: 1 }; } // alanin adi en buyuk binasina yazilir
  log('ozel yapilar', JSON.stringify(say), 'adiyla', isim.size, 'kaydindan atolye blogu', B.filter((b) => b.oz?.is && b.S >= 1100 && b.kay >= 3).length);
}
// bitisik bina siralari: koseleri 0,9 m'den yakin olanlar ayni sirada. bina -> [sira no, dikdortgenlik ortalamasi]
function siralar(B, sec) {
  const L = B.filter(sec), at = L.map((_, i) => i), kok = (i) => { while (at[i] !== i) i = at[i] = at[at[i]]; return i; }, H = new Map(), an = (x, z) => x * 73856093 ^ z * 19349663;
  L.forEach((b, i) => { const r = b.r, n = r.length / 2; for (let q = 0; q < n; q++) { const x0 = r[q * 2], z0 = r[q * 2 + 1], x1 = r[(q + 1) % n * 2], z1 = r[(q + 1) % n * 2 + 1], m = Math.max(1, Math.ceil(Math.hypot(x1 - x0, z1 - z0) / 1.2)); for (let e = 0; e < m; e++) { const x = x0 + (x1 - x0) * e / m, z = z0 + (z1 - z0) * e / m, a = Math.floor(x / .9), c = Math.floor(z / .9); for (let da = -1; da <= 1; da++) for (let dc = -1; dc <= 1; dc++) { const v = H.get(an(a + da, c + dc)); if (v !== undefined && v !== i) at[kok(i)] = kok(v); } H.set(an(a, c), i); } } });
  const T = new Map(); L.forEach((b, i) => { const k = kok(i), t = T.get(k) || T.set(k, { n: 0, d: 0, no: Math.floor(Math.abs(L[k].x * 3 + L[k].z * 7)) }).get(k); t.n++; t.d += b.dolu > .88 ? 1 : 0; }); const son = new Map(); L.forEach((b, i) => { const t = T.get(kok(i)); if (t.n > 1) son.set(b, [t.no, t.d / t.n]); }); return son;
}
function sR(b, rng) { const q = rng((b.kume || Math.floor(b.x / 170) * 9176 + Math.floor(b.z / 170)) * 7 + 3); return [q(), q(), q(), q()]; }
