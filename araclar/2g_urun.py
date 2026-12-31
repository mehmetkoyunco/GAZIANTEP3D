# Dukkan iclerinin 3B kurulumunda kullanilan etiketler: 128 px'lik ambalaj yuzleri + acik lisansli Antep fotograflarindan 512 px'lik tepsiler. Marka adi yok, yalniz cins adlari.
#   python 2g_urun.py <foto klasoru> <cikis.png>
import sys, re, os, numpy as np
from PIL import Image, ImageDraw, ImageFont
FO, OUT = sys.argv[1:3]; r = np.random.default_rng(11); K = 256
A = Image.new('RGB', (2048, 3072), (128, 128, 128)); RG = lambda *c: tuple(int(max(0, min(255, v))) for v in c); kar = lambda a, b, t: RG(*[x + (y - x) * t for x, y in zip(a, b)])
fn = lambda ad, b: ImageFont.truetype(f'C:/Windows/Fonts/{ad}.ttf', b)
FNT = ['arialbd', 'impact', 'trebucbd', 'verdanab', 'ariblk', 'georgiab']
def yaz(d, s, x, y, gen, boy, renk, f=None):
    f = f or FNT[r.integers(len(FNT))]; b = boy
    while b > 9:
        q = fn(f, b); k = d.textbbox((0, 0), s, font=q)
        if k[2] - k[0] <= gen: break
        b -= 2
    d.text((x - (k[0] + k[2]) / 2, y - (k[1] + k[3]) / 2), s, font=q, fill=renk)
def satir(d, x0, y0, x1, n, renk, h=6, a=12):
    for i in range(n): d.rectangle((x0, y0 + i * a, x0 + (x1 - x0) * r.uniform(.55, 1), y0 + i * a + h), fill=renk)
def bos(c):
    im = Image.new('RGB', (K, K), c); d = ImageDraw.Draw(im)
    for y in range(K): d.line((0, y, K, y), fill=kar(c, (255, 255, 255) if y < K / 2 else (0, 0, 0), abs(y / K - .5) * .30))
    return im, d
HC = []
CAN = [(206, 32, 36), (240, 178, 20), (24, 92, 176), (30, 128, 60), (232, 100, 24), (112, 44, 130), (236, 232, 220), (16, 140, 150), (150, 24, 60), (90, 54, 30)]
for i in range(48):                                                      # 0-47 gida, temizlik
    s = 'ÇAY ŞEKER MAKARNA BİSKÜVİ UN TUZ KAHVE PİRİNÇ SALÇA CİPS GOFRET SÜT DETERJAN SABUN BULGUR MERCİMEK NOHUT KRAKER ÇİKOLATA KAKAO REÇEL BAL ZEYTİN TURŞU YUMUŞATICI PEÇETE ŞAMPUAN SAKIZ LOKUM HELVA İRMİK NİŞASTA'.split()[i % 32]
    c = CAN[r.integers(len(CAN))]; e = CAN[r.integers(len(CAN))]; im, d = bos(c); koyu = sum(c) < 420; ya = (255, 255, 255) if koyu else (30, 30, 40); t = r.integers(4)
    if t == 0: d.ellipse((20, 40, K - 20, 136), fill=(255, 255, 255)); yaz(d, s, K / 2, 88, K - 70, 58, kar(e, (0, 0, 0), .3))
    elif t == 1: d.rectangle((0, 44, K, 124), fill=e if e != c else (255, 255, 255)); yaz(d, s, K / 2, 84, K - 30, 60, (255, 255, 255) if sum(e) < 480 and e != c else (30, 30, 40))
    elif t == 2: d.polygon([(0, 30), (K, 70), (K, 150), (0, 110)], fill=(250, 226, 80)); yaz(d, s, K / 2, 90, K - 30, 54, (150, 16, 20))
    else: yaz(d, s, K / 2, 76, K - 26, 62, ya)
    for _ in range(9): x, y, k = r.uniform(40, K - 40), r.uniform(160, 226), r.uniform(12, 30); d.ellipse((x - k, y - k * .8, x + k, y + k * .8), fill=kar(e, (255, 230, 170), r.uniform(.2, .7)), outline=kar(e, (0, 0, 0), .4), width=2)
    d.rectangle((14, 232, 70, 246), fill=ya); d.rectangle((K - 60, 8, K - 10, 26), fill=(255, 240, 90)); HC.append(im)
for i in range(24):                                                      # 48-71 ilac
    c = [(246, 248, 250), (236, 244, 250), (250, 250, 244)][i % 3]; e = [(30, 104, 176), (20, 142, 120), (204, 50, 60), (240, 140, 30), (90, 70, 160), (60, 150, 210)][r.integers(6)]; im, d = bos(c); t = r.integers(3)
    if t == 0: d.rectangle((0, 170, K, 220), fill=e); d.rectangle((0, 226, K, 236), fill=kar(e, (255, 255, 255), .5))
    elif t == 1: d.polygon([(0, 256), (K, 140), (K, 256)], fill=e); d.polygon([(0, 256), (K, 180), (K, 256)], fill=kar(e, (0, 0, 0), .2))
    else: d.rectangle((0, 0, 46, K), fill=e)
    yaz(d, ['TABLET', 'ŞURUP', 'KREM', 'VİTAMİN', 'DAMLA', 'MERHEM', 'KAPSÜL', 'SPREY'][i % 8], K / 2 + 16, 74, K - 90, 50, kar(e, (0, 0, 0), .35)); satir(d, 66, 112, 200, 3, (130, 138, 150)); HC.append(im)
for i in range(16):                                                      # 72-87 telefon aksesuari
    c = [(24, 26, 30), (240, 240, 242), (20, 70, 150), (230, 60, 50)][i % 4]; im, d = bos(c); q = (236, 236, 240) if sum(c) < 400 else (40, 44, 50); yaz(d, ['ŞARJ', 'KILIF', 'KULAKLIK', 'KABLO', 'BATARYA', 'EKRAN CAMI', 'HOPARLÖR', 'TUTUCU'][i % 8], K / 2, 34, K - 40, 38, q)
    if i % 3 == 0: d.rounded_rectangle((84, 66, 172, 226), 14, fill=(200, 204, 210), outline=(90, 94, 100), width=5)
    elif i % 3 == 1: d.arc((66, 80, 190, 204), 180, 360, fill=q, width=12); d.rounded_rectangle((54, 140, 88, 204), 10, fill=(210, 60, 60)); d.rounded_rectangle((168, 140, 202, 204), 10, fill=(210, 60, 60))
    else: [d.arc((60 + 8 * k, 80 + 8 * k, 196 - 8 * k, 216 - 8 * k), 0, 360, fill=kar(q, c, .1 * k), width=5) for k in range(5)]
    HC.append(im)
for i in range(12):                                                      # 88-99 nalbur
    c = [(226, 170, 20), (30, 60, 110), (190, 40, 30), (236, 236, 230), (40, 110, 70), (60, 62, 66)][i % 6]; im, d = bos(c); q = (255, 255, 255) if sum(c) < 430 else (30, 30, 34); yaz(d, ['BOYA', 'VİDA', 'AMPUL', 'SİLİKON', 'TUTKAL', 'BANT', 'ÇİVİ', 'MATKAP', 'KİLİT', 'MUSLUK', 'FİŞ', 'ASTAR'][i], K / 2, 80, K - 30, 66, q); d.rectangle((0, 130, K, 142), fill=q); satir(d, 30, 160, K - 30, 5, kar(q, c, .35)); HC.append(im)
for i in range(8):                                                       # 100-107 klasor sirti
    c = [(34, 40, 60), (130, 30, 36), (30, 90, 70), (40, 80, 140), (70, 72, 76), (200, 150, 40), (90, 50, 90), (24, 24, 26)][i]; im, d = bos(c); d.rectangle((60, 40, 196, 130), fill=(246, 246, 240)); yaz(d, str(2016 + i), K / 2, 84, 110, 44, (40, 40, 50)); d.ellipse((100, 176, 156, 232), fill=(180, 182, 186)); d.ellipse((112, 188, 144, 220), fill=(30, 30, 32)); HC.append(im)
for i in range(4): im, d = bos((252, 248, 226)); d.rectangle((6, 6, K - 7, K - 7), outline=(200, 30, 30), width=10); yaz(d, ['40', '25', '65', '90'][i], K / 2, 104, 200, 150, (200, 24, 24), 'impact'); yaz(d, 'TL / kg', K / 2, 208, 180, 50, (40, 40, 40), 'arialbd'); HC.append(im)
for i in range(4):                                                       # 112-115 cerceveli belge
    im, d = bos((248, 244, 232)); d.rectangle((14, 14, K - 15, K - 15), outline=(170, 140, 70), width=6); yaz(d, ['DİPLOMA', 'BELGE', 'RUHSAT', 'SERTİFİKA'][i], K / 2, 62, 190, 40, (60, 50, 40), 'georgiab'); satir(d, 44, 100, 212, 6, (150, 146, 136), 5, 15); d.ellipse((168, 190, 214, 236), fill=(190, 40, 40)); HC.append(im)
im, d = bos((206, 20, 28)); yaz(d, 'E', K / 2, K / 2, 200, 230, (255, 255, 255), 'arialbd'); HC.append(im)               # 116 eczane
for i in range(3):                                                       # 117-119 manzara tablosu
    im, d = bos([(150, 190, 220), (236, 190, 130), (120, 150, 190)][i]); [d.polygon([(x, 200) for x in (-20, K + 20)] + [(K * q + r.uniform(-30, 30), 120 - 40 * np.sin(q * 5 + i) + k * 26) for q in np.linspace(1.1, -.1, 7)], fill=kar([(90, 120, 90), (150, 100, 60), (70, 90, 110)][i], (30, 40, 40), k * .3)) for k in range(3)]; d.rectangle((0, 196, K, K), fill=[(80, 110, 60), (190, 150, 90), (60, 90, 60)][i]); HC.append(im)
for i in range(8):                                                       # 120-127 ekranlar ve panolar
    im, d = bos([(16, 40, 90), (60, 20, 80), (10, 90, 110), (20, 22, 26), (200, 60, 30), (24, 120, 70), (12, 16, 24), (30, 70, 40)][i])
    if i < 6: [d.ellipse((x - k, y - k, x + k, y + k), fill=RG(*(r.uniform(40, 255, 3)))) for x, y, k in r.uniform((0, 0, 40), (K, K, 110), (5, 3))]; im = im.resize((9, 9), Image.LANCZOS).resize((K, K), Image.BICUBIC); d = ImageDraw.Draw(im); yaz(d, ['5G', 'YENİ', 'TAKSİT', '% 20', 'KAMPANYA', 'İNDİRİM'][i], K / 2, 90, 210, 90, (255, 255, 255), 'arialbd')
    elif i == 6: d.rectangle((0, 0, K, 26), fill=(40, 70, 130)); d.rectangle((0, 26, 60, K), fill=(226, 230, 236)); d.rectangle((60, 26, K, K), fill=(250, 250, 252)); satir(d, 74, 44, 236, 12, (150, 160, 176), 7, 17)
    else: d.rectangle((0, 0, K, K), fill=(46, 130, 54)); [d.line(q, fill=(230, 240, 230), width=4) for q in ((0, 40, K, 40), (128, 40, 128, K))]; d.ellipse((88, 108, 168, 188), outline=(230, 240, 230), width=4); [d.ellipse((x, y, x + 9, y + 16), fill=c) for x, y, c in [(r.uniform(10, 240), r.uniform(50, 230), [(230, 30, 30), (250, 250, 250)][k % 2]) for k in range(16)]]
    HC.append(im)
assert len(HC) == 128, len(HC)
for i, im in enumerate(HC): A.paste(im.resize((128, 128), Image.LANCZOS), (i % 16 * 128, i // 16 * 128))
def foto(n, a, b, c, d): im = Image.open(f'{FO}/{n:03d}.jpg').convert('RGB'); x, y = im.size; return im.crop((int(a * x), int(b * y), int(c * x), int(d * y)))
s = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '2c_vitrin.py'), encoding='utf8').read(); exec(re.search(r'^bak, cez.*$', s, re.M).group(0))
for i, q in enumerate([bkl, lok, fis, bah, kas, sar, cez, sab]): k = min(q.size); q = q.crop(((q.size[0] - k) // 2, (q.size[1] - k) // 2, (q.size[0] + k) // 2, (q.size[1] + k) // 2)); A.paste(q.resize((512, 512), Image.LANCZOS), (i % 4 * 512, 1024 + i // 4 * 512))
EK = []                                                                  # 136 ve sonrasi: kitap, oyuncak, kozmetik, ekran, berber, defter
for i in range(32):                                                      # 136-167 kitap kapagi
    c = RG(*(np.array(CAN[r.integers(len(CAN))]) * r.uniform(.55, 1.05))); im, d = bos(c); ya = (255, 252, 240) if sum(c) < 430 else (30, 30, 40); t = r.integers(3)
    yaz(d, 'ROMAN|ŞİİR|MATEMATİK|TARİH|MASALLAR|SÖZLÜK|ATLAS|FEN BİLGİSİ|TÜRKÇE|ÖYKÜLER|İNGİLİZCE|COĞRAFYA|BİLMECE|HAYVANLAR|YEMEK|UZAY'.split('|')[i % 16], K / 2, 60, K - 40, 54, ya, ['georgiab', 'arialbd', 'trebucbd'][t])
    if t == 0: d.rectangle((18, 18, K - 19, K - 19), outline=ya, width=5); d.ellipse((78, 104, 178, 204), fill=kar(c, (255, 230, 160), .6))
    elif t == 1: [d.polygon([(r.uniform(20, 236), r.uniform(110, 240)) for _ in range(3)], fill=RG(*r.uniform(60, 250, 3))) for _ in range(5)]
    else: d.rectangle((0, 110, K, 200), fill=kar(c, (0, 0, 0), .35)); satir(d, 40, 214, 210, 2, ya, 6, 14)
    EK.append(im)
for i in range(16):                                                      # 168-183 oyuncak kutusu
    c = [(250, 200, 30), (240, 60, 80), (40, 160, 230), (120, 200, 60), (250, 130, 30), (190, 90, 210)][i % 6]; im, d = bos(c); d.rounded_rectangle((20, 92, K - 20, K - 18), 22, fill=(255, 255, 255)); yaz(d, ['YAPBOZ', 'ARABA', 'BEBEK', 'TREN', 'ROBOT', 'BLOK', 'HAMUR', 'KAMYON'][i % 8], K / 2, 48, K - 40, 62, (255, 255, 255), 'ariblk')
    for _ in range(7): x, y, k = r.uniform(56, 200), r.uniform(124, 214), r.uniform(12, 26); q = RG(*r.uniform(40, 250, 3)); (d.rectangle if i % 2 else d.ellipse)((x - k, y - k, x + k, y + k), fill=q, outline=kar(q, (0, 0, 0), .4), width=3)
    EK.append(im)
for i in range(16):                                                      # 184-199 kozmetik
    c = [(250, 226, 230), (246, 246, 246), (40, 34, 44), (236, 214, 180), (222, 200, 236)][i % 5]; e = [(196, 60, 110), (200, 160, 80), (90, 60, 140), (60, 130, 130)][i % 4]; im, d = bos(c); d.rectangle((26, 26, K - 27, K - 27), outline=e, width=5); yaz(d, ['PARFÜM', 'RUJ', 'KREM', 'LOSYON', 'OJE', 'MASKE', 'SERUM', 'PUDRA'][i % 8], K / 2, 96, K - 80, 50, e if sum(c) > 300 else (236, 214, 160), 'georgiab'); d.ellipse((104, 140, 152, 188), fill=e); satir(d, 76, 204, 180, 2, kar(c, e, .5), 5, 12); EK.append(im)
for i in range(8):                                                       # 200-207 televizyon goruntusu
    im = Image.new('RGB', (K, K)); d = ImageDraw.Draw(im); g = [(20, 60, 150), (230, 120, 40), (30, 120, 90), (110, 40, 130), (20, 90, 160), (200, 60, 50), (60, 130, 40), (30, 50, 110)][i]; [d.line((0, y, K, y), fill=kar(g, (255, 236, 200), (1 - abs(y - 130) / 130) * .8)) for y in range(K)]
    for k in range(4): d.polygon([(0, K)] + [(K * q, 150 + k * 26 - 34 * np.sin(q * (5 + i % 3) + k * 1.7 + i)) for q in np.linspace(0, 1, 40)] + [(K, K)], fill=kar(g, (10, 16, 20), .25 + .2 * k))
    d.ellipse((170, 60, 206, 96), fill=(255, 246, 214)); EK.append(im)
for i in range(4):                                                       # 208-211 berber panosu
    im, d = bos([(24, 26, 34), (240, 238, 232), (150, 26, 34), (30, 60, 90)][i]); q = (240, 214, 150) if i != 1 else (40, 40, 46)
    if i < 2: yaz(d, 'FİYATLAR', K / 2, 34, 220, 44, q, 'georgiab'); [(yaz(d, a, 84, 82 + 34 * k, 130, 26, q, 'arialbd'), yaz(d, b, 206, 82 + 34 * k, 70, 26, q, 'arialbd')) for k, (a, b) in enumerate([('SAÇ', '250'), ('SAKAL', '150'), ('FÖN', '120'), ('ÇOCUK', '200'), ('BAKIM', '300')])]
    else: # makas ve tarak simgesi
        q = (244, 240, 232); [d.line((128 - 66 * a, 60, 128 + 46 * a, 186), fill=q, width=13) for a in (-1, 1)]; [d.ellipse((128 + a * 54 - 26, 176, 128 + a * 54 + 26, 228), outline=q, width=11) for a in (-1, 1)]; d.ellipse((120, 114, 136, 130), fill=(60, 60, 66)); yaz(d, ['KUAFÖR', 'BERBER'][i - 2], K / 2, 32, 200, 44, q, 'georgiab')
    EK.append(im)
for i in range(12):                                                      # 212-223 defter ve kalem kutusu
    c = [(40, 90, 170), (220, 60, 60), (250, 190, 40), (60, 150, 90), (240, 130, 170), (90, 70, 150)][i % 6]; im, d = bos(c); d.rectangle((50, 66, 206, 130), fill=(255, 255, 250)); yaz(d, ['DEFTER', 'KALEM', 'A4 KAĞIT', 'BOYA', 'SİLGİ', 'DOSYA'][i % 6], K / 2, 98, 140, 40, (40, 40, 60), 'arialbd'); [d.line((30, 160 + 18 * k, 226, 160 + 18 * k), fill=kar(c, (255, 255, 255), .4), width=4) for k in range(5)]; EK.append(im)
for i in range(4): im, d = bos((252, 250, 240)); d.rectangle((6, 6, K - 7, K - 7), outline=(20, 70, 150), width=9); yaz(d, ['14.999', '8.750', '21.500', '5.990'][i], K / 2, 108, 226, 96, (200, 24, 24), 'impact'); yaz(d, 'TL', K / 2, 204, 120, 60, (30, 40, 60), 'arialbd'); EK.append(im) # 224-227 fiyat
for i, im in enumerate(EK): A.paste(im.resize((128, 128), Image.LANCZOS), (i % 16 * 128, 2048 + i // 16 * 128))
# 300-303: menu panolari (512 x 256), en alttaki iki sira. Fiyat ve ad uydurmadir, marka yoktur
def pano(bg, bas, ur, renk, yemek):
    im = Image.new('RGB', (1024, 512), bg); d = ImageDraw.Draw(im); d.rectangle((8, 8, 1015, 503), outline=kar(bg, renk, .5), width=5); yaz(d, bas, 512, 52, 900, 64, renk, 'georgiab' if bg[0] < 60 else 'ariblk')
    for i, (a, f) in enumerate(ur):
        x, y = 40 + (i % 2) * 490, 120 + (i // 2) * 62; q = fn('trebucbd', 34); d.text((x, y), a, font=q, fill=(244, 240, 228) if sum(bg) < 380 else (40, 30, 30)); w = d.textlength(f, font=q); d.text((x + 440 - w, y), f, font=q, fill=renk); d.line((x + 10 + d.textlength(a, font=q), y + 30, x + 430 - w, y + 30), fill=kar(bg, renk, .35), width=2)
    for i, t in enumerate(yemek):                                        # altta cizim urunler
        cx, cy = 130 + i * 255, 440
        if t == 'fincan': d.ellipse((cx - 70, cy + 20, cx + 70, cy + 50), fill=(236, 232, 224)); d.pieslice((cx - 46, cy - 60, cx + 46, cy + 40), 0, 180, fill=(250, 248, 244)); d.ellipse((cx - 46, cy - 22, cx + 46, cy + 4), fill=(110, 66, 34)); d.arc((cx + 34, cy - 14, cx + 70, cy + 22), -90, 100, fill=(250, 248, 244), width=8)
        elif t == 'bardak': d.polygon([(cx - 36, cy - 62), (cx + 36, cy - 62), (cx + 26, cy + 48), (cx - 26, cy + 48)], fill=(196, 140, 84)); d.rectangle((cx - 40, cy - 72, cx + 40, cy - 58), fill=(246, 244, 240)); d.polygon([(cx - 32, cy - 24), (cx + 32, cy - 24), (cx + 29, cy + 14), (cx - 29, cy + 14)], fill=(96, 58, 34))
        elif t == 'pasta': d.polygon([(cx - 70, cy + 40), (cx + 70, cy + 40), (cx + 70, cy - 26), (cx - 70, cy + 6)], fill=(214, 160, 96)); d.polygon([(cx - 70, cy + 6), (cx + 70, cy - 26), (cx + 70, cy - 44), (cx - 70, cy - 12)], fill=(250, 238, 224)); d.ellipse((cx + 26, cy - 66, cx + 54, cy - 38), fill=(196, 24, 34))
        elif t == 'burger': d.pieslice((cx - 72, cy - 70, cx + 72, cy + 50), 180, 360, fill=(214, 142, 62)); d.rectangle((cx - 76, cy - 10, cx + 76, cy + 4), fill=(96, 160, 56)); d.rectangle((cx - 72, cy + 4, cx + 72, cy + 24), fill=(98, 50, 28)); d.rounded_rectangle((cx - 72, cy + 24, cx + 72, cy + 50), 12, fill=(206, 134, 58)); [d.ellipse((cx + k * 22 - 4, cy - 52 + abs(k) * 7, cx + k * 22 + 4, cy - 46 + abs(k) * 7), fill=(250, 232, 190)) for k in range(-2, 3)]
        elif t == 'patates': d.polygon([(cx - 40, cy - 8), (cx + 40, cy - 8), (cx + 30, cy + 50), (cx - 30, cy + 50)], fill=(200, 28, 30)); [d.rectangle((cx - 36 + k * 11, cy - 62 + (k * 37 % 23), cx - 28 + k * 11, cy - 6), fill=(246, 204, 80)) for k in range(7)]
        elif t == 'pizza': d.ellipse((cx - 66, cy - 66, cx + 66, cy + 54), fill=(206, 140, 66)); d.ellipse((cx - 56, cy - 57, cx + 56, cy + 45), fill=(246, 196, 84)); [d.ellipse((cx + a - 13, cy - 6 + b - 12, cx + a + 13, cy - 6 + b + 12), fill=(186, 40, 30)) for a, b in ((-28, -22), (18, -30), (30, 10), (-8, 14), (-36, 16))]
        elif t == 'durum': d.polygon([(cx - 78, cy + 30), (cx + 50, cy - 60), (cx + 78, cy - 26), (cx - 56, cy + 52)], fill=(226, 190, 136)); d.ellipse((cx + 40, cy - 66, cx + 88, cy - 18), fill=(120, 60, 34)); d.ellipse((cx + 52, cy - 54, cx + 76, cy - 30), fill=(90, 150, 60))
    return im.resize((512, 256), Image.LANCZOS)
for i, im in enumerate([pano((34, 36, 38), 'KAHVELER', [('Türk Kahvesi', '85'), ('Filtre Kahve', '90'), ('Latte', '110'), ('Cappuccino', '110'), ('Mocha', '120'), ('Menengiç', '95'), ('Americano', '100'), ('Sahlep', '105')], (240, 200, 130), ['fincan', 'bardak', 'pasta', 'bardak']),
        pano((28, 52, 44), 'TATLI & SOĞUK', [('Cheesecake', '140'), ('Waffle', '190'), ('Limonata', '80'), ('Soğuk Kahve', '125'), ('Milkshake', '130'), ('Kurabiye', '60'), ('Çay', '30'), ('Tost', '120')], (244, 222, 170), ['pasta', 'bardak', 'fincan', 'pasta']),
        pano((178, 26, 30), 'MENÜLER', [('Burger Menü', '260'), ('Tavuk Menü', '230'), ('Pizza Orta', '280'), ('Dürüm', '160'), ('Patates', '90'), ('Tost', '110'), ('Ayran', '35'), ('Kola', '55')], (255, 214, 70), ['burger', 'patates', 'pizza', 'durum']),
        pano((248, 196, 40), 'ÖĞRENCİ MENÜSÜ', [('Döner + Ayran', '170'), ('Çiğ Köfte', '95'), ('Kumpir', '180'), ('Lahmacun', '80'), ('Makarna', '130'), ('Sandviç', '100')], (170, 20, 24), ['durum', 'patates', 'burger', 'pizza'])]): A.paste(im, (i * 512, 2816))
A.save(OUT); print('etiket', len(HC), len(EK), A.size)
