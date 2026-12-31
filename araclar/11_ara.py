# Wikimedia Commons'ta Gaziantep'in kategori agacini ve konumlu fotograflarini tarar; ticari kullanima izinli olanlarin listesini cikarir.
#   python -I -X utf8 araclar/11_ara.py veri/foto_kent.json
import sys, json, time, re, urllib.request, urllib.parse, urllib.error
UA = {'User-Agent': 'photo-reference-fetch/1.0'}; API = 'https://commons.wikimedia.org/w/api.php'
SON = [0.0]
class Dolu(Exception): pass
def api(**p): # sunucunun istedigi kadar bekler, saniyede birden sik sormaz
    p.update(format='json', formatversion='2'); d = API + '?' + urllib.parse.urlencode(p)
    for k in range(8):
        time.sleep(max(0, SON[0] + 1.1 - time.time())); SON[0] = time.time()
        try:
            r = json.loads(urllib.request.urlopen(urllib.request.Request(d, headers=UA) if len(d) < 7000 else urllib.request.Request(API, urllib.parse.urlencode(p).encode(), UA), timeout=60).read())
            if 'error' in r: print('hata', str(r['error'])[:120], flush=True); time.sleep(5); continue
            return r
        except urllib.error.HTTPError as e: w = int(e.headers.get('Retry-After') or 20); print('bekle', e.code, w, flush=True); time.sleep(min(w + 1, 90))
        except Exception as e: print(repr(e)[:100], flush=True); time.sleep(6)
    raise Dolu('api yanit vermedi')
def hepsi(ad, **p): # devamli liste
    o = []; c = {}
    while True:
        r = api(action='query', **p, **c); o += r.get('query', {}).get(ad, [])
        if 'continue' not in r: return o
        c = r['continue']
gor, dosya, sira = set(), {}, [('Category:' + k, 0, k) for k in ('Gaziantep', 'Iconova', 'Sahinbey Millet Mosque', 'Gaziantep University', 'Forum Gaziantep', 'Gaziantep Stadium', 'Waterfall Park')]
ATLA = re.compile(r'Demonstrations|People|Souvenir|Gül FM|flags|Society|Markets|people of|births|deaths|people from|Mosaics|mosaic|Zeugma|Doliche|Carchemish|Karkam|Zincirli|Yesemek|Tilmen|Coins|Maps|maps|Cuisine|food|Baklava|earthquake|Earthquake|Nizip|İslahiye|Araban|Yavuzeli|Nurdağı|politic|Politic|football|F\.K|FK|basketball|Tram\)|Tram$|trams|Trams|Airport|airport|History|history|siege|Siege|Battle|logos|Logos|Coats|Videos|audio|Politicians|Rum Kale|Rumkale|Halfeti|Birecik|Museum of Archaeology|sculpt|Sculpt|statues|Artefacts', re.I)
t0 = time.time()
while sira:
    k, d, yol = sira.pop(0)
    if k in gor: continue
    gor.add(k)
    if len(gor) % 25 == 0: print(len(gor), len(sira), len(dosya), yol[-70:], f'{time.time() - t0:.0f} sn', flush=True)
    for m in hepsi('categorymembers', list='categorymembers', cmtitle=k, cmtype='subcat|file', cmlimit='500'):
        if m['ns'] == 14:
            if d < 4 and not ATLA.search(m['title'][9:]): sira.append((m['title'], d + 1, yol + '/' + m['title'][9:]))
        elif re.search(r'\.(jpe?g|png)$', m['title'], re.I): dosya.setdefault(m['title'], yol)
print('kategori', len(gor), 'dosya', len(dosya), f'{time.time() - t0:.0f} sn', flush=True)
json.dump(dosya, open(sys.argv[1] + '.ham', 'w', encoding='utf-8'), ensure_ascii=False) # aramalar aksarsa adlar kaybolmasin
n0 = len(dosya) # konumlu fotograflar
for la in (36.99, 37.03, 37.06, 37.09, 37.13):
    for lo in (37.27, 37.32, 37.36, 37.40, 37.45):
        try:
            for g in api(action='query', list='geosearch', gscoord=f'{la}|{lo}', gsradius='4000', gslimit='500', gsnamespace='6').get('query', {}).get('geosearch', []): dosya.setdefault(g['title'], 'konum')
        except Dolu: print('konum aramasi atlandi', la, lo, flush=True)
print('konumlu eklenen', len(dosya) - n0, flush=True)
ad, cik = list(dosya), []
for i in range(0, len(ad), 50):
    r = api(action='query', titles='|'.join(ad[i:i + 50]), prop='imageinfo|coordinates', iiprop='url|extmetadata|size|mime', iiurlwidth='1920', iiextmetadatafilter='LicenseShortName|Artist|DateTimeOriginal|ImageDescription|License', colimit='500')
    for p in r['query']['pages']:
        if not p.get('imageinfo'): continue
        g = p['imageinfo'][0]; e = {a: re.sub(r'<[^>]+>', '', str(b.get('value', ''))).strip() for a, b in g.get('extmetadata', {}).items()}
        L = e.get('LicenseShortName', ''); co = (p.get('coordinates') or [{}])[0]
        cik.append({'baslik': p['title'][5:], 'yol': dosya.get(p['title'], ''), 'izin': L, 'cizer': e.get('Artist', '')[:80], 'tarih': e.get('DateTimeOriginal', '')[:20], 'acik': e.get('ImageDescription', '')[:200], 'en': g['width'], 'boy': g['height'], 'indir': g.get('thumburl') or g['url'], 'asil': g['url'], 'sayfa': g['descriptionurl'], 'la': co.get('lat'), 'lo': co.get('lon')})
iyi = [c for c in cik if re.match(r'(CC BY|CC0|Public domain|PD|CC-BY)', c['izin']) and 'NC' not in c['izin'] and 'ND' not in c['izin']]
json.dump(iyi, open(sys.argv[1], 'w', encoding='utf-8'), ensure_ascii=False)
print('bilgisi alinan', len(cik), 'izinli', len(iyi), f'{time.time() - t0:.0f} sn')
