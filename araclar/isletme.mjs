// Dukkanlar: OpenStreetMap'te kayitli gercek isletmeler kendi yerine oturur, kalan dukkanlar semtin carsisina uyan is kollariyla dolar (tahmin).
// Tabelada gercek isletme ya da marka adi yazmaz, yalniz is kolu yazar. Baska bir kayit listesi gelirse ayni bicimde ({x, z, t}) veri/nokta_ek.json olarak eklenir.
import fs from 'node:fs'; import path from 'node:path'; import { anahtar } from './isletme_tur.mjs';
const oku = (f, ad = 'AD') => fs.readFileSync(new URL(f, import.meta.url), 'utf8').match(new RegExp(`^${ad} = '''([\\s\\S]*?)'''`, 'm'))[1].replace(/\r?\n/g, '|').split('|');
export const NO = {}, IC = [];                                             // tabela adi -> no, tabela no -> dukkanin ici (dukkan.png turu, 8-27)
oku('2c_vitrin.py').forEach((s, i) => { const [a, k] = s.split('='); NO[a] = i; IC[i] = +k; });
const IC3 = [25, 25, 25, 25, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 12, 12, 12, 12, 12, 26, 27, 27, 27, 27, 21, 21, 17, 17, 17, 23, 23, 17, 17, 17, 17, 20, 8, 8, 16, 10, 17, 9, 10, 8, 22, 20, 9, 8];
oku('2j_isletme_tabela.py').forEach((a, i) => { NO[a] = 144 + i; IC[144 + i] = IC3[i]; });
const IC4 = [17, 19, 8, 19, 14, 17, 10, 23, 19, 10, 17, 11, 21, 19, 12, 19, 17, 15, 23, 10, 10, 15, 16, 18, 22, 8, 24, 24, 24, 15, 25, 15, 12, 23, 16, 8, 17, 22, 10, 17, 10, 19, 15, 26, 16, 19, 17, 8];
oku('2j_isletme_tabela.py', 'AD4').forEach((a, i) => { NO[a] = 192 + i; IC[192 + i] = IC4[i]; });
export const NOS = {}; oku('2h_sanayi_tabela.py').forEach((a, i) => { NOS[a] = 96 + i; });   // sanayi sitelerinin tabelalari (96-143)
// sanayi tabelasinin altindaki acik kapidan gorunen atolye (dukkan.png turu 28-34): oto tamir, lastik, parca raflari, tezgahlar, demir ve sac, ahsap, dikim ve koli
for (const [t, s] of Object.entries({ 28: 'OTO TAMİR|OTO ELEKTRİK|KAPORTA BOYA|MOTOR YENİLEME|EGZOZ|ROT BALANS|OTO DÖŞEME|OTO CAM|FREN BALATA|ŞANZIMAN TAMİRİ|RADYATÖR|OTO KLİMA|LPG MONTAJ|OTO KURTARMA|TRAKTÖR SERVİSİ|TIR SERVİSİ', 29: 'LASTİK JANT', 30: 'OTO YEDEK PARÇA|AKÜ SATIŞ SERVİS|RULMAN KAYIŞ|CIVATA SOMUN|TAKIM HIRDAVAT|KAMYON PARÇALARI|HİDROLİK PNÖMATİK', 31: 'REKTEFİYE|TORNA FREZE|CNC İŞLEME|KALIP İMALATI|DÖKÜM|MAKİNA İMALATI|TEKSTİL MAKİNALARI|PLASTİK ENJEKSİYON|BOBİNAJ|ELEKTRİK MOTORU|SOĞUTMA', 32: 'KAYNAK ATÖLYESİ|DEMİR DOĞRAMA|ALÜMİNYUM DOĞRAMA|PVC DOĞRAMA|SAC LEVHA|HURDA METAL|DORSE İMALATI', 33: 'MOBİLYA İMALATI|KERESTE|MARANGOZ', 34: 'İPLİK|AYAKKABI İMALATI|AMBALAJ' })) for (const a of s.split('|')) { if (!(a in NOS)) throw new Error('sanayi tabelasi yok: ' + a); IC[NOS[a]] = +t; }
// sokak tabelasi olan ama sanayi sitesinde camekan degil acik kapili atolye ya da depo isteyen isler
const SAN = []; for (const [t, s] of Object.entries({ 28: 'OTO TAMİR|OTO ELEKTRİK|ROT BALANS', 29: 'LASTİKÇİ', 30: 'OTO YEDEK PARÇA|AKÜ|MOTOSİKLET|BİSİKLETÇİ|NALBUR|HIRDAVAT|ANAHTARCI|SU TESİSATI|ELEKTRİK|KOMBİ & KLİMA|BOYA BADANA', 32: 'PVC PENCERE|ÇELİK KAPI|REKLAM TABELA', 33: 'MUTFAK & DOLAP', 34: 'NAKLİYAT|KARGO|TOPTAN GIDA|HALI YIKAMA|HALI KİLİM|KUTNU KUMAŞ|KUMAŞÇI|MATBAA', 35: 'OTO YIKAMA' })) for (const a of s.split('|')) { if (!(a in NO)) throw new Error('tabela yok: ' + a); SAN[NO[a]] = +t; }
const CARSI = [24, 8, 16, 10, 24, 8, 19, 15];         // eski carsi vitrinlerinin (0-7) sanayi sitesindeki karsiligi: zuccaciye, market, pastane, giyim, zuccaciye, market, nalbur, mobilya
export const sanIc = (no) => SAN[no] ?? (IC[no] < 8 ? CARSI[IC[no]] : IC[no]);   // sanayi sitesindeki dukkanin ici: 8-27 camekan, 28-35 acik kapi
export const camekan = (no) => (no < 96 || no > 143) && !SAN[no];   // sanayi sitesinde kepenk degil camekan isteyen dukkan: lokanta, market, banka...
/// Atolye duvarindaki kayitli isletmeler, her biri kendi kapi araliginda: [{ q, no }]
export function sanayiKapi(b, ki, bay, nb) { const L = []; for (const s of b.isS || []) { if (s.q !== ki) continue; const q0 = Math.max(0, Math.min(nb - 1, Math.floor(s.u / bay))), q = [0, 1, -1, 2, -2].map((e) => q0 + e).find((e) => e >= 0 && e < nb && !L.some((o) => o.q === e)); if (q !== undefined) L.push({ q, no: s.no, g: 1 }); } return L; }
export const OFIS = /^(ofis[1-4]|yurt)$/, OFB = 3.4, SANAYI = /^(atl|fab|depo)/;                     // zemin kati dukkan olabilen is hani ve oteller, dukkan araligi; sanayi binalari
const IK = { 8: 9, 9: 8, 10: 22, 11: 22, 12: 25, 13: 12, 15: 24, 16: 25, 17: 17, 21: 17, 22: 10, 24: 15, 25: 13, 26: 25, 27: 17 };   // genis dukkanin ikinci camekani: yan yana ayni resim olmasin
const KAFE = ['KAFE', 'COFFEE', 'KAHVE EVİ', 'KAFE & BİSTRO'], n_ = (a) => { if (!(a in NO)) throw new Error('tabela yok: ' + a); return NO[a]; };

/// OSM etiketi -> [tabela adlari, dukkanin eni (m), onundeki esya]; null: dukkan degil
function tur(t) {
  const n = `${t.name || ''} ${t.cuisine || ''} ${t.brand || ''}`.toLocaleLowerCase('tr').replace(/i̇/g, 'i'), v = (r) => r.test(n);
  if (t.disused || t.abandoned || t.shop === 'vacant') return null;
  switch (t.amenity) {
    case 'pharmacy': return [['ECZANE'], 4.4, 'eczane'];
    case 'cafe': return v(/çay|kıraat|kahvehane|menengiç/) ? [['KIRAATHANE'], 6.4, 'cay'] : [KAFE, 6.6, 'kafe'];
    case 'bar': return [['KAFE & BİSTRO'], 6.4, 'kafe'];
    case 'fast_food': return [v(/burger/) ? ['BURGER'] : v(/pizza/) ? ['PİZZA'] : v(/tantuni/) ? ['TANTUNİ'] : v(/midye|seafood/) ? ['MİDYE DOLMA'] : v(/tavuk|chicken/) ? ['TAVUK DÖNER'] : v(/döner|kebap|kebab/) ? ['DÖNER'] : ['ÇİĞ KÖFTE', 'DÜRÜM', 'TOST & SANDVİÇ'], 6, 'bufe'];
    case 'food_court': case 'restaurant': return [v(/pizza/) ? ['PİZZA'] : v(/ocakba/) ? ['OCAKBAŞI'] : v(/ciğer/) ? ['CİĞERCİ'] : v(/lahmacun/) ? ['LAHMACUN'] : v(/pide/) ? ['PİDECİ'] : v(/ev yemek|hanım|sofra/) ? ['EV YEMEKLERİ'] : v(/kahvaltı|breakfast/) ? ['KAHVALTI EVİ'] : v(/döner/) ? ['DÖNER'] : v(/beyran|çorba/) ? ['BEYRAN SALONU'] : v(/kebap|kebab|et lokanta/) ? ['KEBAP SALONU'] : v(/kafe|cafe/) ? ['KAFE & BİSTRO'] : ['RESTORAN', 'LOKANTA', 'RESTORAN'], 7.4, 'lokanta'];
    case 'bank': return [['BANKA'], 8, 'banka'];
    case 'atm': return [['BANKAMATİK'], 3, 'banka'];
    case 'bureau_de_change': return [['DÖVİZ BÜROSU'], 3.4, ''];
    case 'post_office': return [['POSTANE'], 7, 'pano'];
    case 'clinic': return v(/aile|sağlık oca|saglık oca|ana.?çocuk|ana cocuk|dispanser|toplum/) ? null : [['TIP MERKEZİ'], 9, ''];   // aile sagligi merkezleri ayri devlet binasidir
    case 'dentist': return [['DİŞ KLİNİĞİ'], 4, ''];
    case 'veterinary': return [['VETERİNER'], 4, ''];
    case 'internet_cafe': return [['İNTERNET KAFE'], 5, ''];
    case 'language_school': return [['DİL KURSU'], 5, 'pano'];
    case 'driving_school': return [['SÜRÜCÜ KURSU'], 4, ''];
  }
  if (t.tourism === 'hotel' || t.tourism === 'guest_house') return [['OTEL'], 7, ''];
  if (t.leisure === 'fitness_centre') return [['SPOR SALONU'], 8, 'pano'];
  if (t.healthcare === 'laboratory') return [['TIP MERKEZİ'], 5, ''];
  if (t.office) return { estate_agent: [['EMLAK'], 4, ''], insurance: [['SİGORTA'], 3.6, ''], lawyer: [['AVUKATLIK'], 3.4, ''], it: [['BİLGİSAYAR'], 4, ''], travel_agent: [['TURİZM ACENTESİ'], 4, ''] }[t.office] || null;
  if (t.craft) return { electronics_repair: [['TELEFON TAMİR'], 3.6, ''], electrician: [['ELEKTRİK'], 3.6, ''], handicraft: [['BAKIR EL SANATLARI'], 3.4, ''], caterer: [['EV YEMEKLERİ'], 5, ''], tailor: [['TUHAFİYE'], 3.4, ''] }[t.craft] || null;
  return { supermarket: [['SÜPERMARKET'], 12, 'market'], convenience: [['BAKKAL', 'MARKET'], 4, 'market'], grocery: [['MARKET', 'BAKKAL'], 5, 'market'], greengrocer: [['MANAV'], 5, 'manav'], farm: [['MANAV'], 5, 'manav'], bakery: [['EKMEK FIRINI', 'UNLU MAMULLER'], 5, ''], pastry: [['PASTANE', 'TATLI & BAKLAVA'], 6.4, 'pasta'],
    confectionery: [['TATLI & BAKLAVA'], 5.4, 'pasta'], nuts: [['KURUYEMİŞ'], 4, 'market'], butcher: [['KASAP'], 4.4, ''], clothes: [['GİYİM'], 6.4, 'giyim'], shoes: [['AYAKKABI'], 6, 'giyim'], jewelry: [['KUYUMCU'], 4, ''], optician: [['GÖZLÜK'], 4.4, ''], cosmetics: [['KOZMETİK'], 5, ''], beauty: [['GÜZELLİK SALONU'], 5, ''], hairdresser: [v(/bayan|kadın|kuaför/) ? ['KUAFÖR'] : ['ERKEK KUAFÖRÜ', 'BERBER'], 4, ''],
    mobile_phone: [['TELEFON TAMİR'], 4, ''], electronics: [['BEYAZ EŞYA'], 6, ''], furniture: [['MOBİLYA'], 9, ''], books: [['KİTABEVİ'], 5, 'pano'], stationery: [['KIRTASİYE'], 4.4, 'pano'], copyshop: [['FOTOKOPİ'], 4, 'pano'], travel_agency: [['TURİZM ACENTESİ'], 4, ''], ticket: [['TURİZM ACENTESİ'], 3.6, ''], florist: [['ÇİÇEKÇİ'], 4, 'manav'], pet: [['PETSHOP'], 4, ''], gift: [['OYUNCAK'], 4.4, ''],
    houseware: [['ZÜCCACİYE'], 6, ''], doityourself: [['NALBUR'], 5, ''], hardware: [['NALBUR'], 5, ''], car_repair: [['OTO ELEKTRİK'], 5, ''], tyres: [['LASTİKÇİ'], 5, ''], car_parts: [['OTO YEDEK PARÇA'], 5, ''], bicycle: [['BİSİKLETÇİ'], 4.4, ''], department_store: [['GİYİM', 'ZÜCCACİYE'], 12, ''], interior_decoration: [['PERDE'], 5, ''], sports: [['SPOR GİYİM'], 6, ''], laundry: [['KURU TEMİZLEME'], 3.6, ''],
    dry_cleaning: [['KURU TEMİZLEME'], 3.6, ''], photo: [['FOTOĞRAF'], 3.6, ''], beverages: [['TEKEL SU'], 4, 'market'], lighting: [['ELEKTRİK'], 5, ''], flooring: [['HALI YIKAMA'], 5, ''], chemist: [['KOZMETİK'], 5, ''], health_food: [['KURUYEMİŞ'], 4, ''], antiques: [['BAKIR EL SANATLARI'], 4, ''] }[t.shop] || null;
}

// Semtin carsisi: kayitsiz dukkanlarin is kolu dagilimi (tahmin). Eczane, banka ve postane yoktur: onlarin hepsi haritadaki kayittan gelir
const agir = (s) => { const L = s.split('|').map((q) => { const [a, w] = q.split('='); return [n_(a), +w]; }), T = L.reduce((q, l) => q + l[1], 0); return (r) => { r *= T; for (const [no, w] of L) if ((r -= w) < 0) return no; return L[0][0]; }; };
const SEMT = {
  mahalle: agir('MARKET=6|BAKKAL=8|KASAP=4|MANAV=5|EKMEK FIRINI=5|UNLU MAMULLER=2|PASTANE=2|BERBER=4|ERKEK KUAFÖRÜ=4|KUAFÖR=5|EMLAK=6|KIRTASİYE=3|ÇİĞ KÖFTE=4|TEKEL SU=3|CAFE=2|KAFE=2|LOKANTA=3|DÖNER=3|LAHMACUN PİDE=3|LAHMACUN=2|NOHUT DÜRÜM=1|BEYRAN SALONU=1|PERDE=3|NALBUR=3|TELEFON TAMİR=3|VETERİNER=1|DİŞ KLİNİĞİ=1.5|GÜZELLİK SALONU=2|KIRAATHANE=3|KURU TEMİZLEME=2|HALI YIKAMA=1|ELEKTRİK=2|SU TESİSATI=2|TUHAFİYE=2|GİYİM=2|ZÜCCACİYE=2|OYUNCAK=1|SİGORTA=1|MUHASEBE=2|BEYAZ EŞYA=1|MOBİLYA=2|KURUYEMİŞ=2|BÜFE=2|CAM AYNA=1|BİSİKLETÇİ=.7|LASTİKÇİ=.6|OTO YEDEK PARÇA=.6|OTO ELEKTRİK=.5|BOYA BADANA=1'),
  cadde: agir('KAFE=4|COFFEE=4|KAHVE EVİ=2|KAFE & BİSTRO=3|RESTORAN=3|KEBAP SALONU=3|OCAKBAŞI=1|BURGER=2|PİZZA=2|WAFFLE=1|KAHVALTI EVİ=1.5|GÜZELLİK SALONU=4|KUAFÖR=4|ERKEK KUAFÖRÜ=3|EMLAK=6|GİYİM=4|AYAKKABI=2|MOBİLYA=4|PERDE=3|BEYAZ EŞYA=2|GÖZLÜK=2|KOZMETİK=2|SPOR SALONU=1|DİŞ KLİNİĞİ=3|PASTANE=3|TATLI & BAKLAVA=3|MARKET=4|SÜPERMARKET=1|KURUYEMİŞ=2|ÇİÇEKÇİ=2|PETSHOP=1.5|TELEFON TAMİR=2|KIRTASİYE=2|ETÜT MERKEZİ=1|DİL KURSU=1|SİGORTA=2|KURU TEMİZLEME=2|KASAP=2|MANAV=2|ÇİĞ KÖFTE=3|TANTUNİ=2|DÖNER=2|SÜRÜCÜ KURSU=1|TURİZM ACENTESİ=1|ZÜCCACİYE=2|ÇEYİZ=1|EKMEK FIRINI=2|VETERİNER=1'),
  ogrenci: agir('KAFE=8|COFFEE=7|KAFE & BİSTRO=4|KAHVE EVİ=4|BURGER=5|PİZZA=4|ÇİĞ KÖFTE=6|DÜRÜM=5|TANTUNİ=3|TOST & SANDVİÇ=4|WAFFLE=3|KUMPİR=3|TAVUK DÖNER=5|EV YEMEKLERİ=5|MAKARNA & SALATA=2|LAHMACUN=2|KAHVALTI EVİ=2|FOTOKOPİ=6|KİTABEVİ=3|KIRTASİYE=5|DİL KURSU=2|İNTERNET KAFE=3|OYUN KAFE=2|SPOR SALONU=1|MARKET=5|BAKKAL=2|BERBER=2|KUAFÖR=2|ERKEK KUAFÖRÜ=2|TELEFON TAMİR=3|BİLGİSAYAR=2|EMLAK=3|KURU TEMİZLEME=2|KURUYEMİŞ=2|BUZ GİBİ MEYVE SUYU=2|GİYİM=2|GÖZLÜK=1|PASTANE=2|ÖĞRENCİ YURDU=2'),
  carsi: agir('GİYİM=10|AYAKKABI=7|TUHAFİYE=4|KUMAŞÇI=3|GELİNLİK=2|SPOR GİYİM=4|ÇEYİZ=4|ZÜCCACİYE=3|KUYUMCU=5|GÖZLÜK=3|KOZMETİK=4|SAAT TAMİR=2|TELEFON TAMİR=5|DÖNER=3|TATLI & BAKLAVA=4|DONDURMA=2|KURUYEMİŞ=3|LOKANTA=1|KEBAP SALONU=2|LAHMACUN=1|PERDE=2|OYUNCAK=2|KIRTASİYE=2|FOTOĞRAF=1|BÜFE=2|DİŞ HEKİMİ=1|KAFE=1|SİMİTÇİ=1'),
};
export const ON = {}; for (const [k, s] of Object.entries({ kafe: 'KAFE|COFFEE|KAHVE EVİ|KAFE & BİSTRO|CAFE|WAFFLE|NARGİLE KAFE', bufe: 'KOKOREÇ|BURGER|PİZZA|ÇİĞ KÖFTE|DÜRÜM|TANTUNİ|TOST & SANDVİÇ|KUMPİR|TAVUK DÖNER|DÖNER|NOHUT DÜRÜM', lokanta: 'BALIK EVİ|KÖFTECİ|CİĞERCİ|PİDECİ|ÇORBACI|KAHVALTI SALONU|EV YEMEKLERİ|RESTORAN|KEBAP SALONU|OCAKBAŞI|LOKANTA|LAHMACUN|LAHMACUN PİDE|KAHVALTI EVİ|MAKARNA & SALATA|BEYRAN SALONU', cay: 'KIRAATHANE', market: 'MARKET|BAKKAL|BÜFE|TEKEL SU|SÜPERMARKET|TOPTAN GIDA|SÜT ÜRÜNLERİ|SU BAYİİ|ŞARKÜTERİ|KURUYEMİŞ|BAHARATÇI', manav: 'MANAV|ÇİÇEKÇİ|BUZ GİBİ MEYVE SUYU', giyim: 'GİYİM|TUHAFİYE|SPOR GİYİM|ÇOCUK GİYİM|BUTİK|ERKEK GİYİM|KADIN GİYİM|ÇANTA|TESETTÜR GİYİM|İŞ ELBİSELERİ', pasta: 'PASTANE|DONDURMA|ÇİKOLATA|BÖREKÇİ|LOKMA TATLISI', pano: 'FOTOKOPİ|KİTABEVİ|KIRTASİYE' })) for (const a of s.split('|')) ON[n_(a)] = k;

const TZ = new Set('AYAKKABI|OYUNCAK|ZÜCCACİYE|ÇEYİZ|KOZMETİK|KURUYEMİŞ|SAAT TAMİR|KIRTASİYE|HIRDAVAT'.split('|').filter((a) => a in NO).map((a) => NO[a]));   // yaya carsisinda onune tezgah acan is kollari
const UNI = [[-5610, 3330, 560], [-5480, 2960, 430], [-5600, 3760, 330]], GZL = 'Gaziler Caddesi';   // kampus karsisindaki ogrenci sokaklari
/// Binanin carsisi. ana: genis caddeye mi bakiyor
export function semt(b, k) {
  if (b.kcarsi) return 'ogrenci';
  if (k.yol.ad === GZL || (k.yol.c === 'pedestrian' && Math.hypot(b.x - 60, b.z - 560) < 420)) return 'carsi';
  if (UNI.some(([x, z, r]) => Math.hypot(b.x - x, b.z - z) < r)) return 'ogrenci';
  return k.yol.ana && (b.x < -2500 || b.z > 4300) ? 'cadde' : 'mahalle';
}
export const ogrenciPay = (b) => UNI.some(([x, z, r]) => Math.hypot(b.x - x, b.z - z) < r) ? .42 : 0;   // kampus karsisinda ara sokaklarin zemin katlari da dukkandir

// ---------- sokagin gercek karisimi (veri/karisim.json): cevredeki kayitli isletmelerin is kolu ve sikligi. Tahmini dukkanlar turunu buradan secer, dukkan sikligi da buna uyar
const KH = 80, KG = new Map(), kr = (x, z) => Math.floor(x / KH) * 100003 + Math.floor(z / KH), OZEL = new Set('ECZANE|BANKA|BANKAMATİK|POSTANE|NOTER|OTEL|SÜPERMARKET|TIP MERKEZİ|ÖĞRENCİ YURDU'.split('|').map(n_));   // bunlar yalniz kayitli yerinde durur
export const yolAdi = (y) => y.ad || '#' + y.w;
export function karisimKur(V, yolBul) { const f = path.join(V, 'karisim.json'); if (!fs.existsSync(f)) return 0; const L = JSON.parse(fs.readFileSync(f, 'utf8')); for (const [x, z, a, w, s] of L) { const k = kr(x, z), o = { x, z, no: a ? n_(a) : -1, w, sn: s ? NOS[s] : -1, y: yolBul(x, z) }; KG.has(k) ? KG.get(k).push(o) : KG.set(k, [o]); } return L.length; }
function cevre(x, z, r, f) { const n = Math.ceil(r / KH); for (let i = -n; i <= n; i++) for (let j = -n; j <= n; j++) for (const o of KG.get(kr(x + i * KH, z + j * KH)) || []) { const d = Math.hypot(o.x - x, o.z - z); if (d < r) f(o, d); } }
/// Duvarin onunde kac kayitli isletme var: ayni sokakta 90 m icindekiler tam, yan sokaktakiler az sayilir
export function siklik(k) { const y = yolAdi(k.yol); let n = 0; cevre(k.mx, k.mz, 90, (o, d) => { if (o.no >= 0) n += o.y === y ? 1 : d < 45 ? .2 : 0; }); return n; }
/// O siklikta bir duvarin zemin katinda dukkan olma payi. ana: genis cadde
export const dukkanPay = (n, ana) => ana ? (n < .5 ? .16 : Math.min(.95, .28 + .10 * n)) : (n < .5 ? .035 : Math.min(.80, .05 + .05 * n));
function karisim(k) { const L = new Map(), y = yolAdi(k.yol); let T = 0; cevre(k.mx, k.mz, 150, (o, d) => { if (o.no < 0 || OZEL.has(o.no)) return; const w = o.w * (o.y === y ? 3 : 1) * (1 - d / 170); L.set(o.no, (L.get(o.no) || 0) + w); T += w; }); return [L, T]; }

/// Sanayi sitesinde kayitsiz atolyenin tabelasi: cevredeki kayitli atolyelerin karisimindan
export function sanayiNo(x, z, R) { const L = []; let T = 0; cevre(x, z, 170, (o, d) => { if (o.sn < 0) return; const w = o.w * (1 - d / 190); L.push([o.sn, w]); T += w; }); const e = R(); if (e < T / (T + 4)) { let r = e * (T + 4); for (const [no, w] of L) if ((r -= w) < 0) return no; } return 96 + Math.floor(R() * 48); }

/// Kayitlari binalarin duvarlarina oturtur: b.is[duvar] = [{q0, q1, no, on, g}]
export function isletmeKur(B, { V, yok, kenarlar, girisDuvari, girisYeri, icte, segU, icinde, log, uzakYol }) {
  const N = JSON.parse(fs.readFileSync(path.join(V, 'nokta.json'), 'utf8')), ek = path.join(V, 'nokta_ek.json'); if (fs.existsSync(ek)) N.push(...JSON.parse(fs.readFileSync(ek, 'utf8')));
  const H = 40, G = new Map(), KP = new Map(), GS = new Map(), an = (x, z) => Math.floor(x / H) * 100003 + Math.floor(z / H), say = {}, son = {}, var_ = [], G0 = G;
  for (const b of B) { if (b.atla || b.S < 28) continue; const uy = !!b.oz && (b.kcarsi || OFIS.test(b.oz.t)) && !b.oz.yapi && !b.anit && !b.alt && !b.boy, sn = !!b.oz && SANAYI.test(b.oz.t) && !b.oz.yapi && !b.anit && !b.alt, G = sn ? GS : uy ? G0 : b.stil === 3 || b.stil === 4 || b.alt || b.oz || b.boy ? KP : G0; for (let i = Math.floor(b.k[0] / H); i <= Math.floor(b.k[2] / H); i++) for (let j = Math.floor(b.k[1] / H); j <= Math.floor(b.k[3] / H); j++) { const a = i * 100003 + j; G.has(a) ? G.get(a).push(b) : G.set(a, [b]); } }
  const ozT = (b) => b.oz ? 'oz:' + b.oz.t + (b.oz.site ? ':site' : '') : b.alt ? 'alt' : b.boy ? 'boy' : 'stil' + b.stil; let kon = 0, bos = 0, uz = 0, ek_ = 0, icte_ = 0, san = 0; const bayB = (b) => b.oz ? OFB : b.bayH; const yer = [], icL = [], bosL = [];
  for (const p of N) {
    const t = p.i || (p.t ? tur(p.t) : null); if (!(t || p.n) || !icinde(p.x, p.z, 40)) continue; const [ad, en, on] = t || [[p.n], 6, ''], s = Math.abs(Math.floor(p.x * 7.3) * 31 + Math.floor(p.z * 5.1) * 17), no = t ? n_(ad[s % ad.length]) : -1, yeni = !p.t;
    if (!yeni) { if (var_.some((q) => q[2] === ad[0] && Math.hypot(q[0] - p.x, q[1] - p.z) < 11)) continue; var_.push([p.x, p.z, ad[0]]); }
    else { const ic = (KP.get(an(p.x, p.z)) || []).find((b) => icte(b.r, p.x, p.z)); if (ic) { icte_++; icL.push([ad[0], p.x, p.z, ozT(ic)]); continue; } } // AVM, hastane, kampus, fabrika binasinin icindeki isletme sokaga cikarilmaz
    const A = new Set(), D = []; for (let i = -1; i < 2; i++) for (let j = -1; j < 2; j++) for (const b of G.get(an(p.x + i * 28, p.z + j * 28)) || []) A.add(b);
    for (const b of A) {
      if (p.x < b.k[0] - 30 || p.x > b.k[2] + 30 || p.z < b.k[1] - 30 || p.z > b.k[3] + 30) continue; const K = b._k ??= kenarlar(b), ici = icte(b.r, p.x, p.z);
      const on_ = K.some((k) => k.yol && !k.uz && k.L >= 2.6 && !k.kom && !k.dar && !k.icR); // sokaga bitisik cephesi olan binada bahce tarafi en son denenir
      K.forEach((k, q) => { if (k.kom || k.dar || k.icR || k.L < 2.6 || yok(k)) return; const d0 = segU(p.x, p.z, k.ax, k.az, k.bx, k.bz), d = d0 - (ici ? 5 : 0) + (p.s && k.yol ? (anahtar(k.yol.ad || '') === p.s ? -5 : 4) : 0); if (k.yol && !k.uz) { if (d - (k.yol.ana ? 1.5 : 0) < 26) D.push([d - (k.yol.ana ? 1.5 : 0), b, k, q]); } else if (k.L >= 3 && d0 < (ici ? 22 : 14)) D.push([d + (on_ && !b.kcarsi ? 14 : 3), b, k, q]); });
    }
    const DS = []; for (let i = -1; i < 2; i++) for (let j = -1; j < 2; j++) for (const b of GS.get(an(p.x + i * 28, p.z + j * 28)) || []) { if (DS.b === b || p.x < b.k[0] - 24 || p.x > b.k[2] + 24 || p.z < b.k[1] - 24 || p.z > b.k[3] + 24) continue; const K = b._k ??= kenarlar(b), ici = icte(b.r, p.x, p.z); K.forEach((k, q) => { if (k.kom || k.dar || k.icR || k.L < 3.4) return; const d = segU(p.x, p.z, k.ax, k.az, k.bx, k.bz); if (d < (ici ? 60 : 22)) DS.push([(ici ? d * .3 - 6 : d) + (k.yol ? 0 : 9), b, k, q]); }); }
    DS.sort((a, b) => a[0] - b[0]);
    const sanKur = () => { // sanayi sitesi: tabela, atolyenin kapisinin ustune asilir
      for (const [, b, k, q] of DS.slice(0, 10)) { const L = (b.isS ??= []), u0 = Math.max(1.9, Math.min(k.L - 1.9, (p.x - k.ax) * k.nz - (p.z - k.az) * k.nx)); for (const e of [0, 5.6, -5.6, 11.2, -11.2, 16.8, -16.8]) { const u = u0 + e; if (u < 1.8 || u > k.L - 1.8 || L.some((o) => o.q === q && Math.abs(o.u - u) < 5.4)) continue; const sn = p.n && (b.alanT === 'sanayi' || !t); L.push({ q, u, no: sn ? NOS[p.n] : no }); yer.push([sn ? p.n : ad[0], +(k.ax + k.nz * u).toFixed(1), +(k.az - k.nx * u).toFixed(1), +k.nx.toFixed(3), +k.nz.toFixed(3), k.yol?.ad || '', yeni ? 1 + p.d : 0, +Math.hypot(k.ax + k.nz * u - p.x, k.az - k.nx * u - p.z).toFixed(1), 'S']); return true; } } return false;
    };
    const kur = (b, k, q) => { // kaydi bu duvarin bos camekanlarina oturtur
      const nb = Math.max(1, Math.round(k.L / bayB(b))), bay = k.L / nb, gir = girisDuvari(b._k) === q ? girisYeri(b, true, nb) : -1, L = ((b.is ??= {})[q] ??= []), dolu = new Uint8Array(nb); if (gir >= 0) dolu[gir] = 1; for (const o of L) for (let e = o.q0; e < o.q1; e++) dolu[e] = 1;
      const u = ((p.x - k.ax) * k.nz - (p.z - k.az) * k.nx) / bay; let en_ = null;
      for (let n = Math.max(1, Math.round(en / bay)); n >= Math.max(1, Math.round(2.4 / bay)) && !en_; n--) for (let a = 0; a + n <= nb; a++) { let v = true; for (let e = a; e < a + n; e++) if (dolu[e]) { v = false; break; } if (v) { const d = Math.abs(a + n / 2 - u); if (!en_ || d < en_[0]) en_ = [d, a, a + n]; } }
      if (!L.length) delete b.is[q]; if (!en_) return false; (b.is[q] ??= []).push({ q0: en_[1], q1: en_[2], no, on, g: 1 }); { const m = (en_[1] + en_[2]) / 2 * bay; yer.push([ad[0], +(k.ax + k.nz * m).toFixed(1), +(k.az - k.nx * m).toFixed(1), +k.nx.toFixed(3), +k.nz.toFixed(3), k.yol.ad || '', yeni ? 1 + p.d : 0, +Math.hypot(k.ax + k.nz * m - p.x, k.az - k.nx * m - p.z).toFixed(1)]); } return true;
    };
    D.sort((a, b) => a[0] - b[0]); let oldu = false; if (!t) D.length = 0;
    if (DS.length && (!D.length || DS[0][0] < D[0][0] - 1)) { oldu = sanKur(); if (oldu) san++; }
    if (!oldu) for (const [, b, k, q] of D.slice(0, 9)) {
      if (k.yol) { if (kur(b, k, q)) { oldu = true; if (k.uz) uz++; break; } continue; }
      const u = uzakYol(k, b); if (!u) continue; k.yol = u.yol; k.yd = u.yd; k.uz = 1; // on bahceli bina: duvari yola 9 metreden uzak ama onu yola kadar acik
      if (kur(b, k, q)) { (b.uy ??= {})[q] = u; oldu = true; uz++; break; } k.yol = null; k.yd = 0; k.uz = 0;
    }
    if (!oldu && !t) continue; if (oldu) { kon++; if (yeni) ek_++; say[ad[0]] = (say[ad[0]] || 0) + 1; } else { bos++; son[ad[0]] = (son[ad[0]] || 0) + 1; { let e = null; for (let i = -1; i < 2; i++) for (let j = -1; j < 2; j++) for (const b of KP.get(an(p.x + i * 28, p.z + j * 28)) || []) { let m = 99; for (let q = 0; q < b.r.length; q += 2) { const c = (q + 2) % b.r.length; m = Math.min(m, segU(p.x, p.z, b.r[q], b.r[q + 1], b.r[c], b.r[c + 1])); } if (m < 22 && (!e || m < e[0])) e = [m, ozT(b)]; } bosL.push([ad[0], p.x, p.z, D.length, A.size, yeni ? 1 : 0, e ? e[1] : '']); } }
  }
  for (const b of B) if (b._k) delete b._k; fs.writeFileSync(path.join(V, 'c_isletme.json'), JSON.stringify(yer)); fs.writeFileSync(path.join(V, 'c_isletme_ic.json'), JSON.stringify({ ic: icL, bos: bosL }));
  log(`gercek isletme: ${kon} dukkan yerine kondu (${ek_} Overture kaydi, ${uz} on bahceli binada, ${san} sanayi sitesinde), ${bos} kaydin yaninda sokaga bakan bos camekan yok, ${icte_} kayit AVM, hastane, fabrika gibi binalarin icinde`, JSON.stringify(Object.fromEntries(Object.entries(say).sort((a, c) => c[1] - a[1]).slice(0, 24))));
}

/// Duvardaki dukkanlar, soldan saga. Kayitli isletmelerin arasi semtin carsisindan dolar; tek: bu duvarda yalniz kayitli isletme icin dukkan acildi
export function dukkanBol(b, ki, k, nb, bay, gir, R) {
  const L = ((b.is && b.is[ki]) || []).slice(), tek = b.tek && b.tek.includes(ki), dolu = new Uint8Array(nb); for (const o of L) for (let e = o.q0; e < o.q1; e++) dolu[e] = 1; if (gir >= 0 && gir < nb) dolu[gir] = 1;
  if (!(b.carsi && !tek)) { // eski carsinin dukkanlari kendi tabelalariyla kalir
    const SM = SEMT[semt(b, k)], en = Math.max(1, Math.round(2.7 / bay)), [YL, YT] = karisim(k), yp = YT / (YT + 5); let once = -1;
    const S = () => { if (R() < yp) { let r = R() * YT; for (const [no, w] of YL) if ((r -= w) < 0) return no; } return SM(R()); }, ayni = (no) => (no === once || L.some((o) => o.no === no)) && (YL.get(no) || 0) < YT * .3; // kuyumcular, mobilyacilar gibi tek isin toplandigi sokakta ayni is yan yana durur
    for (let q = 0; q < nb;) {
      if (dolu[q]) { q++; continue; } let e = q; while (e < nb && !dolu[e]) e++; let n = Math.max(1, Math.round((R() < .24 ? 6.4 : 3.3) / bay)); if (e - q - n < en) n = Math.min(e - q, n + en); n = Math.min(n, e - q);
      if (n * bay > 1.7 && !(tek && R() < .62)) { let no = S(); for (let d = 0; d < 4 && ayni(no); d++) no = S(); once = no; L.push({ q0: q, q1: q + n, no, on: ON[no] || '', g: 0 }); }
      q += n;
    }
  }
  return L.sort((a, c) => a.q0 - c.q0);
}
const CAD = { [NO['LASTİKÇİ']]: 29, [NO['OTO YIKAMA']]: 28 };   // sokaktaki onu acik dukkanlar (cephe.gdshader: 28 oto yikama, 29 lastikci)
export const icNo = (s, q) => { const a = CAD[s.no] ?? IC[s.no]; return (q - s.q0) & 1 ? IK[a] || a : a; };

const BEZ = [[.62, .12, .10], [.88, .86, .80], [.14, .30, .24], [.20, .28, .42], [.84, .62, .22], [.42, .30, .22]], OTR = [[.86, .84, .78], [.34, .22, .15], [.18, .20, .22], [.70, .20, .16], [.30, .42, .34], [.80, .62, .36]];
/// Dukkanin onundeki masalar, semsiyeler, tezgahlar, askilar. bos(x, z): o noktadan yolun kenarina kalan mesafe
export function dukkanOnu(s, { k, bay, a, tx, tz, y, R, koy, yuk, bos, ust, yaya, eks }) { // eks(x, z): yaya caddesinin eksenine mesafe; ortada en az 3,5 m yuruyus yolu acik kalir
  const w = (s.q1 - s.q0) * bay, u0 = s.q0 * bay, kal = yaya ? 2 : 0, P = (u, d) => [k.ax + tx * u + k.nx * d, k.az + tz * u + k.nz * d];
  const ko = (ad, u, d, yon, pay, r = [1, 1, 1], ol = 1) => { const [x, z] = P(u, d); if (bos(x, z) < pay || Math.abs(yuk(x, z) - y) > .75 || (yaya && d > 1 && eks(x, z) < (ad === 'semsiye' ? 3.1 : ad === 'kmasa' ? 2.65 : 1.75))) return false; koy(ad, x, yuk(x, z) + (yaya ? .02 : 0), z, a + yon, ol, ol, ol, r[0], r[1], r[2], kal); return true; };
  const sec = (L) => L[Math.floor(R() * L.length)], yer = []; for (let q = s.q0; q < s.q1; q++) yer.push(q * bay + Math.max(bay * .66, bay - 1.05));   // kapi her camekanin basindadir
  if (s.on === 'kafe' || s.on === 'lokanta' || s.on === 'bufe') {
    const ot = sec(OTR), bz = sec(BEZ); let n = 0;
    for (const u of yer) if (s.on === 'kafe' || s.g || R() < .5) { if (ko('kmasa', u, .56, (R() - .5) * .06, 1.75, ot)) n++; }
    if (s.on !== 'bufe') for (let d = 2.75; d < 8; d += 2.55) for (let u = u0 + 1.3; u < u0 + w - .9; u += 2.6) { if (R() < .12 || !ko('kmasa', u, d, (R() - .5) * .16, 2.7, ot)) continue; n++; if (s.on === 'kafe' || R() < .5) ko('semsiye', u, d, 0, 2.4, bz); }
    if (R() < (s.on === 'kafe' ? .8 : .55)) ko('apano', u0 + .35 + R() * .3, 1.15, (R() - .5) * .5, 1.5); return n;
  }
  if (s.on === 'cay') for (const u of yer) { ko('tabure', u, .85, R() * 1.5, 1.8, sec(OTR)); if (R() < .6) ko('tabure', u - 1.0, 2.5, R() * 1.5, 2.2, sec(OTR)); }
  else if (s.on === 'manav') for (const u of yer) ko('manavt', u, .05, 0, 2.3);
  else if (s.on === 'market') { if (s.g || R() < .7) ko('dolapb', yer[0], .05, 0, 2.0); if (yer.length > 1 && w > 5 && R() < .7) ko('manavt', yer[1], .05, 0, 2.3); }
  else if (s.on === 'giyim') { for (const u of yer) { const r = R(); if (yaya && r < .60) ko('asma', u, .02, 0, 2.0); else if (r < (yaya ? .85 : .3)) ko('askilik', u, .10, 0, 2.0); } }
  else if (yaya && TZ.has(s.no)) { for (const u of yer) if (R() < .62) ko('tezgah', u, .05, 0, 2.0, sec(BEZ)); }
  else if (s.on === 'pasta') { if (R() < .5) for (const u of yer) ko('kmasa', u, .56, 0, 1.75, sec(OTR)); }
  else if (s.on === 'banka') ko('atm', u0 + w - .60, .0, 0, 1.6, sec([[.10, .28, .56], [.70, .12, .14], [.10, .42, .30], [.86, .46, .10]]));
  else if (s.on === 'pano') { if (R() < .45) ko('apano', u0 + .4, 1.1, (R() - .5) * .5, 1.5); }
  else if (s.on === 'eczane') { const [x, z] = P(u0 + .10, 0); if (ust > 3.1) koy('eczane', x, y + 2.62 + .50, z, a, 1, 1, 1, 1, 1, 1, 2); }
  return 0;
}
