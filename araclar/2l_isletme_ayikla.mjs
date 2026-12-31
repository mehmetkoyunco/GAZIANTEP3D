// Overture Maps isletme kayitlarini (veri/overture.json) suzer: sokaga bakan dukkanlari secer, konumlarini adreslerindeki sokakla dogrular, tekrarlari ve haritada zaten olanlari atar.
//   node araclar/2l_isletme_ayikla.mjs veri oyun/veri
// Cikti: veri/nokta_ek.json [{x, z, i: [tabela adlari, en, on], n: sanayi sitesindeyse tabelasi, d}] (yerine konacak dukkanlar; d 1: adresi dogrulandi, s: adresindeki sokak), veri/karisim.json [[x, z, tabela adi, agirlik, sanayi tabelasi]] (sokagin is kolu karisimi, tahmini dukkanlar buradan secilir)
import fs from 'node:fs'; import path from 'node:path'; import { isTuru, sanayiTuru, nr, anahtar, TIP } from './isletme_tur.mjs';
const [V, OV] = process.argv.slice(2), rd = (n, T) => { const b = fs.readFileSync(path.join(V, n)); return new T(b.buffer.slice(b.byteOffset, b.byteOffset + b.length)); }, js = (p) => JSON.parse(fs.readFileSync(p, 'utf8'));
const dug = rd('dugum.f32', Float32Array), ref = rd('yol_ref.i32', Int32Array), bas = rd('yol_bas.i32', Int32Array), etk = rd('yol_etiket.i32', Int32Array), et = js(path.join(V, 'etiket.json')), O = js(path.join(V, 'overture.json')), N = js(path.join(V, 'nokta.json')), Y = js(path.join(OV, 'yerler.json'));
// ---------- haritadaki sokak adlari
const UN = /\b(sht|sehit|dr|prof|av|muh|gen|alb|bnb|yzb|ogretmen|pasa)\b ?/g;
const K = new Map(), ILK = new Map();
for (let w = 0; w < etk.length; w++) { const t = et[etk[w]]; if (!t.highway || !t.name) continue; const id = anahtar(t.name); if (!id) continue; if (!K.has(id)) { const [k, q] = id.split('|'); K.set(id, { k, t: q, s: [] }); } for (let i = bas[w]; i + 1 < bas[w + 1]; i++) { const a = ref[i] * 2, b = ref[i + 1] * 2; K.get(id).s.push([dug[a], dug[a + 1], dug[b], dug[b + 1]]); } }
for (const [id, v] of K) { const f = v.k[0] === '#' ? v.k : v.k.split(' ')[0]; (ILK.get(f) || ILK.set(f, []).get(f)).push(id); }
const segU = (x, z, s) => { const dx = s[2] - s[0], dz = s[3] - s[1], t = Math.max(0, Math.min(1, ((x - s[0]) * dx + (z - s[1]) * dz) / (dx * dx + dz * dz || 1))); return Math.hypot(x - s[0] - dx * t, z - s[1] - dz * t); };
const eslesen = (a) => { // adreste gecen, haritada da adi olan sokaklar
  const R = new Set(), W = a.split(' ');
  for (let i = 0; i < W.length; i++) {
    const w = W[i];
    if (/^\d+$/.test(w)) for (const id of ILK.get('#' + (+w)) || []) { const v = K.get(id), son = W.slice(i + 1, i + 4).join(' '), tip = son.match(/^(?:(?:nolu|no lu|noldu|nulu|numarali|lu) ?)?(c|s|b)(?:addesi|adde|ad|d|okagi|okak|ok|k|ulvari|ulvar|ulv|ul|lv|l)\b/); if (+w >= 1000 ? (!/^(mah|ada|parsel|sehitkamil|sahinbey|gaziantep)/.test(son) && w !== '27000' && W[i - 1] !== 'no') : tip && (v.t === '' || tip[1] === v.t)) R.add(id); }
    else for (const id of ILK.get(w) || []) { const v = K.get(id), k = v.k.split(' '); let u = true; for (let e = 1; e < k.length; e++) if (W[i + e] !== k[e]) { u = false; break; } if (!u) continue; const son = W[i + k.length] || ''; if (new RegExp(`^${TIP}$`).test(son) || (k.length > 1 && !/^(mah|mahalle|mahallesi|mh|sitesi|apt|apartmani)$/.test(son) && v.k.length > 9)) R.add(id); }
  } return R;
};
const sokaklar = (a) => { // haritada adi olmayan sokaklar icin: adresin kendi sokak adi (ayni sokagi yazan kayitlar birbirini dogrular)
  const R = new Set(); for (const m of a.matchAll(new RegExp(`(?:^| )0*(\\d{2,6}) ?(?:nolu|no lu|noldu|numarali)? ?(${TIP})\\b`, 'g'))) R.add('#' + m[1] + '|' + m[2][0]);
  for (const m of a.matchAll(new RegExp(`((?:[a-z]+ ){1,5})(${TIP})\\b`, 'g'))) { const s = m[1].replace(/^.*\b(mah|mahalle|mahallesi|mh|osb|bolgesi)\b/, '').replace(UN, '').trim().split(' ').slice(-3).join(' '); if (s.length > 3 && !/^(no|nolu|kat|apt|sitesi)$/.test(s)) R.add(s + '|' + m[2][0]); } return R;
};
const mah = new Map(Y.mahalle.map((m) => [nr(m[0]).replace(/ mahallesi$/, ''), [m[1], m[2]]]));
// ---------- her kaydin konumu ne kadar guvenilir
const yig = new Map(), SK = new Map(), uz = (a, b) => Math.hypot(a.x - b.x, a.z - b.z); for (const y of O) { const a = y.x + ',' + y.z; yig.set(a, (yig.get(a) || 0) + 1); }
for (const y of O) {
  const a = nr(y.adres); y.yig = yig.get(y.x + ',' + y.z); y.sd = 1e5; y.i = isTuru(y); y.sn = sanayiTuru(y); y.n = nr(y.ad); y.kay = 0; if (!a) { y.sk = 'adressiz'; continue; }
  const R = eslesen(a); for (const id of R) for (const s of K.get(id).s) { const d = segU(y.x, y.z, s); if (d < y.sd) { y.sd = d; y.so = id; } } y.sk = !R.size ? 'sokaksiz' : y.sd < 45 ? 'yakin' : y.sd < 150 ? 'orta' : y.sd < 600 ? 'uzakca' : 'uzak';
  y.ss = [...sokaklar(a)]; if (y.yig < 4) for (const s of y.ss) (SK.get(s) || SK.set(s, []).get(s)).push(y);
  const m = a.match(/(?:^| )((?:[a-z0-9]+ ){1,3})(?:mah|mh|mahalle|mahallesi)\b/); if (m) { const W = m[1].trim().split(' '); for (let i = 0; i < W.length; i++) { const q = mah.get(W.slice(i).join(' ')); if (q) { y.md = Math.hypot(q[0] - y.x, q[1] - y.z); break; } } }
}
for (const y of O) { y.uy = 0; for (const s of y.ss || []) { const L = SK.get(s) || [], D = L.filter((o) => o !== y && o.n !== y.n).map((o) => uz(o, y)); const y1 = D.filter((d) => d < 300).length; if (y1 > 1) y.uy = 1; else if (D.length > 4 && Math.min(...D) > 800 && !y.uy) y.uy = -1; } }
const dogru = (y) => y.yig < 4 && (y.sk === 'yakin' || (y.uy > 0 && y.sk !== 'uzak' && y.sk !== 'uzakca')), yanlis = (y) => y.yig >= 4 || (!dogru(y) && (y.sk === 'uzak' || y.sk === 'uzakca' || y.uy < 0 || y.md > 3000));
// ---------- olcum: haritada ayni adla kayitli isletmelere uzaklik
{
  const AD = new Map(), ns = new Map(), E = []; for (const y of O) (AD.get(y.n) || AD.set(y.n, []).get(y.n)).push(y); for (const n of N) { const a = nr(n.t.name); ns.set(a, (ns.get(a) || 0) + 1); }
  for (const n of N) { const a = nr(n.t.name); if (a.split(' ').length < 2 || ns.get(a) > 1 || !(n.t.amenity || n.t.shop || n.t.tourism || n.t.office)) continue; const L = AD.get(a); if (L && L.length === 1) E.push([uz(L[0], n), L[0]]); }
  const oz = (L) => { const d = L.map((e) => e[0]).sort((a, b) => a - b); return d.length ? `${d.length} kayit, ortanca ${Math.round(d[d.length >> 1])} m, 40 m icinde %${Math.round(100 * d.filter((v) => v < 40).length / d.length)}, 100 m icinde %${Math.round(100 * d.filter((v) => v < 100).length / d.length)}` : '-'; };
  console.log('haritadaki ayni adli isletmeye uzaklik | dogrulanan:', oz(E.filter((e) => dogru(e[1]))), '| bilinmeyen:', oz(E.filter((e) => !dogru(e[1]) && !yanlis(e[1]))), '| celiskili:', oz(E.filter((e) => yanlis(e[1]))));
}
// ---------- secim
const sec = O.filter((y) => (y.i || y.sn) && !/closed/.test(y.durum || '') && !yanlis(y) && !/\bavm\b(?!$)|alisveris merkezi|sanko ?park|prime ?mall|forum|\bm1\b|bedesten/.test(nr(y.adres) + ' . ' + y.n) && !(/\bavm$/.test(nr(y.adres))) && (dogru(y) ? y.guven >= .45 : y.guven >= (y.sk === 'adressiz' ? .74 : y.sk === 'orta' ? .7 : .62)));
sec.sort((a, b) => (dogru(b) - dogru(a)) || b.guven - a.guven);
// tekrarlar: 150 m icinde adi benzeyen kayit; haritada zaten olanlar: 45 m icinde ayni is kolu ya da 200 m icinde benzer ad
const GEN = new Set('gaziantep antep cafe kafe restaurant restoran market kuafor eczanesi eczane bankasi ve and the usta ltd sti san tic as subesi sube oto emlak guzellik salonu merkezi erkek kuaforu sigorta giyim magazasi evi mobilya hali insaat gayrimenkul coffee doner kebap kebab lahmacun pide baklava tatli gida elektronik iletisim telefon tekstil ticaret'.split(' '));
const sozu = (a) => { const W = a.split(' ').filter((w) => w.length > 1 && !GEN.has(w)); return new Set(W.length ? W : a.split(' ')); }, benzer = (a, b) => { let o = 0; for (const w of a) if (b.has(w)) o++; else if (w.length > 4) for (const q of b) if (q.length > 4 && (q.startsWith(w) || w.startsWith(q))) { o++; break; } return o / Math.min(a.size, b.size); };
const H = 200, G = new Map(), kare = (x, z) => Math.floor(x / H) * 100003 + Math.floor(z / H), cev = (M, x, z) => { const L = []; for (let i = -1; i < 2; i++) for (let j = -1; j < 2; j++) for (const o of M.get(kare(x + i * H, z + j * H)) || []) L.push(o); return L; }, ekle = (M, o) => { const k = kare(o.x, o.z); (M.get(k) || M.set(k, []).get(k)).push(o); };
const GR = [/ECZANE/, /BANKA$/, /BANKAMATİK/, /SÜPERMARKET|MARKET|BAKKAL/, /KAFE|COFFEE|KAHVE/, /RESTORAN|LOKANTA|KEBAP|DÖNER|LAHMACUN|PİDE|OCAKBAŞI|DÜRÜM|BURGER|PİZZA|ÇORBA|CİĞER/, /PASTANE|TATLI|FIRIN|MAMUL/, /OTEL/, /KUAFÖR|BERBER/], grup = (a) => { const i = GR.findIndex((r) => r.test(a)); return i < 0 ? a : i; };
const M = new Map(); for (const n of N) { const t = n.t; if (!(t.amenity || t.shop || t.tourism || t.office || t.leisure || t.craft)) continue; const y = { ad: t.name || '', tur2: { pharmacy: 'pharmacy', bank: 'bank', atm: 'atm', cafe: 'cafe', restaurant: 'restaurant', fast_food: 'fast_food_restaurant' }[t.amenity] || { supermarket: 'supermarket', convenience: 'convenience_store', bakery: 'bakery', pastry: 'dessert_shop', clothes: 'clothing_store', hairdresser: 'hair_salon' }[t.shop] || (t.tourism === 'hotel' ? 'hotel' : '') }; ekle(M, { x: n.x, z: n.z, w: sozu(nr(t.name || '')), g: y.tur2 ? grup((isTuru({ ad: '', ...y, n: '' }) || isTuru({ ad: 'xx', tur2: y.tur2 }) || [['?']])[0][0]) : '?', bos: !t.name }); }
let tek = 0, osm = 0; const S = [];
for (const y of sec) {
  y.w = sozu(y.n); y.g = y.i ? grup(y.i[0][0]) : y.sn;
  if (cev(M, y.x, y.z).some((o) => (o.g === y.g && uz(o, y) < (y.g === 2 ? 25 : 45)) || (!o.bos && uz(o, y) < 200 && benzer(o.w, y.w) >= .75))) { osm++; continue; }
  if (cev(G, y.x, y.z).some((o) => uz(o, y) < 150 && benzer(o.w, y.w) >= .7)) { tek++; continue; } ekle(G, y); S.push(y); y.secili = 1;
}
const once = O.filter((y) => y.i).length, dg = S.filter(dogru).length; console.log(`kayit ${O.length}, sokaga bakan dukkan turu ${once}, konumu guvenilir ${sec.length}, tekrar ${tek}, haritada zaten var ${osm} -> ${S.length} yeni dukkan (${dg} adresi dogrulandi, %${Math.round(100 * dg / S.length)})`);
const r1 = (v) => Math.round(v * 10) / 10; fs.writeFileSync(path.join(V, 'nokta_ek.json'), JSON.stringify(S.map((y) => ({ x: r1(y.x), z: r1(y.z), ...(y.i ? { i: y.i } : {}), ...(y.sn ? { n: y.sn } : {}), d: dogru(y) ? 1 : 0, ...(y.sk === 'yakin' ? { s: y.so } : {}) }))));
// sokagin karisimi: konumu celismeyen butun dukkan kayitlari (dusuk guvenliler yarim agirlikla)
const KR = O.filter((y) => (y.i || y.sn) && !yanlis(y) && y.guven >= .3).map((y) => [r1(y.x), r1(y.z), y.i ? y.i[0][Math.abs(Math.floor(y.x * 7.3) * 31 + Math.floor(y.z * 5.1) * 17) % y.i[0].length] : '', dogru(y) && y.guven > .5 ? 2 : 1, y.sn || '']); fs.writeFileSync(path.join(V, 'karisim.json'), JSON.stringify(KR)); console.log('karisim', KR.length);
for (const [ad, x, z, r] of [['universite karsisi', -5640, 3400, 700], ['kampus carsisi', -6220, 3500, 90], ['Ibrahimli', -4200, -300, 900], ['Karatas', -6600, 6100, 900], ['Gaziler', 60, 560, 300]]) console.log(ad, S.filter((y) => Math.hypot(y.x - x, y.z - z) < r).length, '/ dogrulanan', S.filter((y) => dogru(y) && Math.hypot(y.x - x, y.z - z) < r).length);
if (process.env.AY) fs.writeFileSync(process.env.AY, JSON.stringify(O));
