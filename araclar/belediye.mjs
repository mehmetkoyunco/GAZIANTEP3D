// Gaziantep Buyuksehir Belediyesi acik verisi (acikveri.gaziantep.bel.tr, Gaziantep Acik Veri Lisansi: kaynak gosterilerek ticari kullanim serbest).
// indirilen/belediye altindaki dosyalari oyun koordinatina cevirir: isikli kavsaklar, basmali yaya isiklari, yesil dalga, denetim kameralari, otobus duraklari, bisiklet istasyonlari, yol kenari otoparklari, kasisler
import fs from 'node:fs';
import path from 'node:path';

const HARF = { Ç: 'C', Ğ: 'G', İ: 'I', I: 'I', Ö: 'O', Ş: 'S', Ü: 'U', Â: 'A', Î: 'I', Û: 'U' };
/// Karsilastirma icin sade ad: buyuk harf, Turkce harfsiz, "sokak / cadde / nolu" ekleri atilmis
export const sade = (s) => String(s || '').toLocaleUpperCase('tr').replace(/[ÇĞİIÖŞÜÂÎÛ]/g, (c) => HARF[c]).replace(/[^A-Z0-9]+/g, ' ').replace(/\b(NOLU|NO|SOKAK|SOKAGI|SOK|SK|CADDE|CADDESI|CAD|CD|BULVAR|BULVARI|BULV|BLV|YOLU|MAHALLESI|MAHALLE|MAH)\b/g, ' ').replace(/ +/g, ' ').trim();

export function belediye(D, { LAT0, LON0, M_LAT, M_LON }, icinde) {
  const yer = (la, lo) => [(lo - LON0) * M_LON, -(la - LAT0) * M_LAT], var_ = (f) => fs.existsSync(path.join(D, f)), O = { kavsak: [], yaya: [], dalga: [], kamera: [], hiz: [], durak: [], onarim: [], gazibis: [], park: [], kasis: [] };
  const kml = (f) => { if (!var_(f)) return []; const R = []; for (const m of fs.readFileSync(path.join(D, f), 'utf8').matchAll(/<Placemark[\s\S]*?<\/Placemark>/g)) { const ad = ((m[0].match(/<name>([\s\S]*?)<\/name>/) || [])[1] || '').replace(/&amp;/g, '&').replace(/\s+/g, ' ').trim(), c = m[0].match(/<Point>[\s\S]*?<coordinates>([\s\S]*?)<\/coordinates>/); if (!c) continue; const [lo, la] = c[1].trim().split(',').map(Number), [x, z] = yer(la, lo); if (icinde(x, z, 30)) R.push({ ad, x, z }); } return R; };
  const csv = (f) => var_(f) ? fs.readFileSync(path.join(D, f)).toString('utf16le').replace(/^\uFEFF/, '').split(/\r?\n/).slice(1).filter((s) => s.trim()).map((s) => s.split('\t')) : [], js = (f) => var_(f) ? JSON.parse(fs.readFileSync(path.join(D, f), 'utf8')).data : null;
  for (const p of kml('isik_kavsak.kml')) if (!O.kavsak.some((q) => Math.hypot(q.x - p.x, q.z - p.z) < 12)) O.kavsak.push(p); O.yaya = kml('isik_yaya.kml'); O.dalga = kml('yesil_dalga.kml');
  for (const p of kml('kamera.kml')) (/HIZ/.test(p.ad) ? O.hiz : O.kamera).push(p); O.onarim = kml('bisiklet_onarim.kml');
  for (const [id, ad, la, lo] of csv('durak.csv')) { const a = parseFloat((la || '').replace(',', '.')), b = parseFloat((lo || '').replace(',', '.')); if (!(a > 36 && b > 36)) continue; const [x, z] = yer(a, b); if (icinde(x, z, 30)) O.durak.push({ id: +id, ad: (ad || '').replace(/\s+/g, ' ').trim(), x, z }); }
  for (const s of csv('yol_park.csv')) { const g = s.find((q) => /LINESTRING/.test(q)); if (!g) continue; const p = [...g.matchAll(/(3\d\.\d+) (3\d\.\d+)/g)].map((m) => yer(+m[2], +m[1])); if (p.length > 1 && icinde(p[0][0], p[0][1], 30)) O.park.push({ ad: s[0], yer: s[1], yon: s[3], acili: /^A/.test(s[4] || ''), sayi: parseInt(s[5]) || 0, p }); }
  const g = js('gazibis.json'); if (g) for (const f of g.features) { const [x, z] = yer(f.geometry.coordinates[1], f.geometry.coordinates[0]); if (icinde(x, z, 30)) O.gazibis.push({ ad: f.properties.Description.trim(), sayi: f.properties.Slotcount, x, z }); }
  const k = js('kasis.json'); if (k) { const M = new Map(); for (const r of k) { const m = String(r.adres || '').match(/^(.*?) MAH\.\s+(.*?)\s{2,}/); if (!m) continue; const an = sade(m[1]) + '|' + sade(m[2]), v = M.get(an) || { mah: sade(m[1]), ad: sade(m[2]), n: 0 }; v.n += Math.max(1, r.adet || 1); M.set(an, v); } O.kasis = [...M.values()].filter((v) => v.ad); }
  return O;
}
