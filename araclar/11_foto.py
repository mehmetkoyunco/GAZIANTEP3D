# Wikimedia Commons'tan secilmis, ticari kullanima izinli fotograflari indirir (yapilari aslina yakin modellemek icin kaynak).
#   python -I araclar/11_foto.py veri/foto_liste.json indirilen/foto
# Cekenler ve izinler: indirilen/foto/KAYNAKLAR.txt. Yarida kalirsa kaldigi yerden surer.
import sys, os, json, time, threading, urllib.request, urllib.error
L, C = json.load(open(sys.argv[1], encoding='utf-8')), sys.argv[2]
UA, t0, kilit, say = {'User-Agent': 'photo-reference-fetch/1.0 (python-urllib)'}, time.time(), threading.Lock(), [0, 0, 0]
sira = iter([x for x in L if not os.path.exists(f"{C}/{x['dosya']}")])


ARA = float(os.environ.get('ARA', '.8')) # iki istek arasi (sn); sunucu yavaslamamizi isterse ARA=4 TEK=1


def isci():
    while True:
        with kilit: x = next(sira, None)
        if x is None: return
        p = f"{C}/{x['dosya']}"; os.makedirs(os.path.dirname(p), exist_ok=True)
        for d in range(5):
            w = 6
            try:
                b = urllib.request.urlopen(urllib.request.Request(x['indir'], headers=UA), timeout=60).read()
                if b[:3] != b'\xff\xd8\xff' and b[:4] != b'\x89PNG': raise ValueError('resim degil')
                open(p + '.yarim', 'wb').write(b); os.replace(p + '.yarim', p)
                with kilit: say[0] += 1; say[1] += len(b)
                break
            except urllib.error.HTTPError as e: w = int(e.headers.get('Retry-After') or 15); n = str(e)
            except Exception as e: n = str(e)
            time.sleep(min(max(w, 6) + 2, 180))
        else:
            with kilit: say[2] += 1
            print('alinamadi:', x['dosya'], n, flush=True)
        with kilit:
            if say[0] % 20 == 0: print(f'{say[0]} fotograf, {say[1] / 1e6:.0f} MB, {time.time() - t0:.0f} sn', flush=True)
        time.sleep(ARA)


T = [threading.Thread(target=isci) for _ in range(1 if os.environ.get('TEK') else 2)]
[t.start() for t in T]; [t.join() for t in T]
with open(f'{C}/KAYNAKLAR.txt', 'w', encoding='utf-8') as f:
    f.write('Bu klasordeki fotograflar Wikimedia Commons\'tan alindi. Her birinin cekeni ve izni:\n\n')
    for x in L: f.write(f"{x['dosya']}\n  {x['baslik']}\n  Ceken: {x['ceken']}  |  Izin: {x['izin']} {x['izin_url']}\n  {x['sayfa']}\n\n")
print(f'bitti: {say[0]} indirildi, {say[1] / 1e6:.0f} MB, alinamayan {say[2]}, {time.time() - t0:.0f} sn')
