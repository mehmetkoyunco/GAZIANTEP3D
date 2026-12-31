# Tramvay hattinin dokulari (sifirdan cizilir; renkler ve olculer Wikimedia Commons'taki Gaziantep tramvay fotograflarindan):
#   yapaycim 1.5 m, kirtas 2 m, perontas 1.98 m (33 cm karo), uyari .8 m (sari hissedilebilir yuzey) + _n kabartmalari
#   tram_pano.png: durak adlari, yon levhalari, isikli yazilar, bayrak ve ilan panolari. tram_pano.json: hangi kare ne
#   python 20a_tram_doku.py <veri/tram.json> <oyun/doku> <oyun/veri>
import sys, json, importlib.util, os
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont, ImageFilter
TJ, OUT, VER = sys.argv[1:4]; N = 1024
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '2_doku.py'), encoding='utf8').read(); src = src[src.index('def noise('):src.index('# --- asfalt')]; exec(src)      # gurultu, normal, save islevleri
y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N; kap = lambda g, s: cv2.GaussianBlur(np.pad(g, 32, mode='wrap'), (0, 0), s)[32:-32, 32:-32]

# --- yapay cim: kisa, dik, parlak yesil plastik tutamlar
rng = np.random.default_rng(301); g = np.zeros((N, N, 3), np.float32) + col(44, 74, 18); hh = np.zeros((N, N), np.float32)
for kat in range(5):
    im, hi = Image.fromarray(g.astype(np.uint8)), Image.fromarray(hh); d, dh = ImageDraw.Draw(im), ImageDraw.Draw(hi)
    for _ in range(15000):
        px, py = rng.random(2) * N; a = rng.normal(1.2, .75); L = rng.uniform(5, 15); qx, qy = px + np.cos(a) * L, py + np.sin(a) * L; k = .50 + kat * .125 + rng.random() * .26; q = rng.random()
        c = (104, 158, 40) if q < .6 else (128, 178, 54) if q < .88 else (158, 176, 88); f = tuple(int(min(255, v * k)) for v in c)
        for ox in {0, N if min(px, qx) < 0 else -N if max(px, qx) > N else 0}:
            for oy in {0, N if min(py, qy) < 0 else -N if max(py, qy) > N else 0}: d.line((px + ox, py + oy, qx + ox, qy + oy), fill=f, width=2); dh.line((px + ox, py + oy, qx + ox, qy + oy), fill=float(kat + rng.random()), width=2)
    g, hh = np.asarray(im, np.float32), np.asarray(hi, np.float32).copy()
save('yapaycim', g + (noise(1.4, 1, 12, 302) * 5)[..., None], kap(hh, .8), .50, .80)

# --- kirmizi parke: 20 x 10 cm, solmus; arasi kum, yer yer ot
X, Y = x * 2, y * 2; r = np.floor(Y / .1).astype(int); xs = (X + (r % 2) * .1) % 2; c = np.floor(xs / .2).astype(int); w1 = noise(1.0, 20, 300, 303)
d = np.minimum(np.minimum(xs % .2, .2 - xs % .2), np.minimum(Y % .1, .1 - Y % .1)) + w1 * .0009; p = np.clip((d - .0035) / .010, 0, 1); t = np.random.default_rng(304).random((20, 10, 4)).astype(np.float32)[r % 20, c % 10]
PAL = np.array([[172, 112, 92], [190, 134, 112], [158, 98, 80], [198, 156, 134], [180, 124, 98], [206, 172, 150]], np.float32); b = PAL[(t[..., 0] * 6).astype(int) % 6] * (.90 + t[..., 1:2] * .18)
n1, n2, n3 = noise(.5, 40, 420, 305), noise(1.4, 1, 24, 306), noise(1.2, 3, 60, 307); as_ = np.clip(n3 * .5 + .15, 0, .75)[..., None]; b = b * (1 - as_ * .5) + col(202, 186, 164) * as_ * .5
kum = col(176, 158, 130) * (.80 + .10 * n1[..., None] * .6); ot = np.clip(n2 - 1.0, 0, 1)[..., None]; kum = kum * (1 - ot) + col(92, 116, 44) * ot; rgb = kum * (1 - p[..., None]) + b * p[..., None] + (n1 * 5 + n2 * 5)[..., None]
save('kirtas', rgb, p * 2.6 + n1 * .30 + t[..., 2] * .7 * p, .55, .88)

# --- peron karosu: 33 cm, acik gri (rengi golgelendirici verir), yuzu puturlu
T6 = 6; u, v = (x * T6) % 1 * .33, (y * T6) % 1 * .33; r, c = np.floor(y * T6).astype(int) % 6, np.floor(x * T6).astype(int) % 6; d = np.minimum(np.minimum(u, .33 - u), np.minimum(v, .33 - v)); p = np.clip((d - .0022) / .0035, 0, 1); t = np.random.default_rng(308).random((6, 6, 3)).astype(np.float32)[r, c]
n1, n2, n3 = noise(.4, 80, 480, 309), noise(1.4, 1, 20, 310), np.clip(noise(1.1, 4, 80, 311) - 1.2, 0, 1.5); v_ = 214 * (.93 + .09 * t[..., 0]) + n1 * 4 + n2 * 5 - n3 * 12
save('perontas', np.dstack([v_, v_ * .995, v_ * .985]) * (.52 + .48 * p[..., None]), p * 1.6 + n1 * .20 + t[..., 1] * .25 * p, .5, .62 + n2 * .03 + (1 - p) * .25)

# --- sari hissedilebilir yuzey: 40 cm karo, kabarik ovaller
U, W = x * .8, y * .8; tu, tw = U % .4, W % .4; k = np.minimum(np.minimum(tu, .4 - tu), np.minimum(tw, .4 - tw)); dz = np.clip((k - .0015) / .003, 0, 1); st = np.floor(tu / .1333); cu = (tu % .1333) - .06665; cw = ((tw + (st % 2) * .1) % .2) - .1
ov = np.hypot(cu, np.maximum(np.abs(cw) - .036, 0)); h = np.clip((.040 - ov) / .012, 0, 1); h = h * h * (3 - 2 * h); n1, n2, n3 = noise(.5, 40, 420, 312), noise(1.4, 1, 20, 313), np.clip(noise(.9, 6, 120, 314) - .9, 0, 1.6)
t = np.random.default_rng(315).random((2, 2)).astype(np.float32)[np.floor(W / .4).astype(int) % 2, np.floor(U / .4).astype(int) % 2][..., None]; ken = np.clip(1 - np.abs(ov - .040) / .006, 0, 1); b = col(232, 172, 38) * (.93 + .10 * t) * (1 + .05 * h[..., None]) - (ken * 34 + n3 * 26)[..., None] * col(1, .95, .6)
save('uyari', (b + (n1 * 4 + n2 * 6)[..., None]) * (.55 + .45 * dz[..., None]), h * 7 + dz * 1.0 + n1 * .15, .55, .55 + n3 * .12)

# --- yazilar ve panolar
J = json.load(open(TJ, encoding='utf8')); ADLAR = sorted({q['ad'] for q in J['PER']}); BUY = lambda s: s.replace('i', 'İ').replace('ı', 'I').upper()
SONLAR = ['Gar', 'İbn-i Sina', 'Adliye', 'Burç Kavşağı']; F = lambda ad, b: ImageFont.truetype(f'C:/Windows/Fonts/{ad}', b)
A = Image.new('RGB', (2048, 2048), (0, 0, 0)); D = ImageDraw.Draw(A); K = {'serit': {}, 'pano': {}}; n = 0
def serit(ad, yazi, font='arialbd.ttf', b=46, nokta=False, ara=2):                       # 512 x 64: siyah ustune beyaz; rengi golgelendirici verir
    global n; X0, Y0 = n % 4 * 512, n // 4 * 64; im = Image.new('L', (512, 64), 0); d = ImageDraw.Draw(im); f = F(font, b)
    en = lambda f: sum(d.textlength(c, f) + ara for c in yazi) - ara
    while en(f) > 492: b -= 1; f = F(font, b)
    px = 256 - en(f) / 2
    for c in yazi: d.text((px, 33), c, 255, f, 'lm'); px += d.textlength(c, f) + ara
    if nokta:                                                                            # isikli tabela: noktalara bolunur
        a = np.asarray(im.resize((128, 16), Image.BOX), np.float32); a = np.where(a > 96, 255, 14); yy, xx = np.mgrid[0:64, 0:512]; r = np.hypot(xx % 4 - 1.5, yy % 4 - 1.5); im = Image.fromarray((a[yy // 4, xx // 4] * np.clip(2.3 - r, 0, 1)).astype(np.uint8))
    A.paste(Image.merge('RGB', (im, im, im)), (X0, Y0)); K['serit'][ad] = n; n += 1
for s in ADLAR: serit('ad:' + s, BUY(s))
for s in SONLAR: serit('yon:' + s, BUY(s) + ' YÖNÜ', b=44)
for s in SONLAR: serit('led:' + s, BUY(s), 'arialbd.ttf', 60, True, 3)
for h, s, dk in [('T1', 'GAR', 3), ('T1', 'İBN-İ SİNA', 2), ('T2', 'ADLİYE', 5), ('T3', 'BURÇ', 4)]: serit(f'sure:{h} {s}', f'{h} {s} {dk} DK', 'arialbd.ttf', 58, True, 3)
serit('dikkat', 'DİKKAT TRAMVAY', b=50); serit('girme', 'RAYLARA GİRMEK YASAKTIR', b=40)
HX, HY = n % 4 * 512, n // 4 * 64                                                        # hiz levhalari: 64 x 64'luk sekiz kare
for i, h in enumerate((20, 30, 40, 50, 10, 15, 25, 35)): D.text((HX + i * 64 + 32, HY + 33), str(h), (255, 255, 255), F('arialbd.ttf', 50), 'mm')
K['serit']['hiz'] = n; n += 1
print('serit', n); assert n <= 48
PW, PH, pn = 340, 640, 0
def pano(ad, ciz):
    global pn; im = Image.new('RGB', (PW * 2, PH * 2)); ciz(im, ImageDraw.Draw(im)); A.paste(im.resize((PW, PH), Image.LANCZOS), (pn % 6 * PW, 768 + pn // 6 * PH)); K['pano'][ad] = pn; pn += 1
def orta(d, y, s, f, r=(255, 255, 255), x=PW): d.text((x, y), s, r, f, 'mm')
def ay_yildiz(im, cx, cy, G, aci=90):                                                    # Turk bayragi yasasindaki olculer: G bayragin eni
    s = Image.new('L', (int(G * 1.5),) * 2, 0); d = ImageDraw.Draw(s); m = G * .55; R, r_ = G / 4, G / 5; d.ellipse((m - R, m - R, m + R, m + R), fill=255); q = m + G * .0625; d.ellipse((q - r_, m - r_, q + r_, m + r_), fill=0); yx = m - R + G * (1 / 2 - .0) * .0 + G * (1 / 3) + G * .125 + G * .02; P = []
    for i in range(10): a = np.pi + i * np.pi / 5; rr = G / 8 * (1 if i % 2 == 0 else .382); P.append((yx + rr * np.cos(a), m + rr * np.sin(a)))
    d.polygon(P, fill=255); s = s.rotate(-aci, Image.BICUBIC, center=(m, m)); im.paste((255, 255, 255), (int(cx - m), int(cy - m)), s)
def bayrak(im, d):
    a = np.zeros((PH * 2, PW * 2, 3), np.float32) + (206, 14, 24); yy, xx = np.mgrid[0:PH * 2, 0:PW * 2]; a *= (1 + .07 * np.sin(xx / 46 + np.sin(yy / 210) * 1.3) + .05 * np.sin(yy / 95 + xx / 160))[..., None]; im.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8))); ay_yildiz(im, PW, PH * .78, PW * 1.55)
def bayrak100(im, d): bayrak(im, d); orta(d, PH * 1.76, '100. YIL', F('arialbd.ttf', 92)); orta(d, PH * 1.87, '1923 - 2023', F('arial.ttf', 44))
def fistik(im, d):
    for y in range(PH * 2): k = y / PH / 2; d.line((0, y, PW * 2, y), fill=(int(24 + 60 * k), int(84 + 70 * k), int(40 + 10 * k)))
    q = np.random.default_rng(5)
    for _ in range(70):
        cx, cy, a = q.uniform(0, PW * 2), q.uniform(PH * .95, PH * 1.75), q.uniform(0, 180); s = Image.new('RGBA', (150, 150)); e = ImageDraw.Draw(s); e.ellipse((14, 38, 136, 112), fill=(222, 196, 150)); e.ellipse((14, 38, 136, 112), outline=(150, 118, 78), width=4); e.pieslice((30, 48, 134, 102), -38, 38, fill=(122, 158, 52)); s = s.rotate(a); im.paste(s, (int(cx - 75), int(cy - 75)), s)
    orta(d, 170, 'ANTEP', F('arialbd.ttf', 150)); orta(d, 330, 'FISTIĞI', F('arialbd.ttf', 142), (214, 236, 130)); orta(d, 470, 'yeşil altın', F('segoeuii.ttf', 74)); orta(d, PH * 1.88, 'Bahçeden sofraya', F('arialbd.ttf', 58))
def baklava(im, d):
    d.rectangle((0, 0, PW * 2, PH * 2), fill=(112, 28, 30)); q = np.random.default_rng(8)
    for i in range(-2, 9):
        for j in range(0, 7):
            cx, cy = i * 120 + (j % 2) * 60, PH * .82 + j * 92; d.polygon([(cx, cy - 86), (cx + 57, cy), (cx, cy + 86), (cx - 57, cy)], fill=tuple(int(v * q.uniform(.9, 1.06)) for v in (222, 158, 62)), outline=(142, 84, 26)); d.polygon([(cx, cy - 52), (cx + 33, cy), (cx, cy + 52), (cx - 33, cy)], fill=tuple(int(v * q.uniform(.9, 1.08)) for v in (112, 146, 46)))
    d.rectangle((0, 0, PW * 2, PH * .62), fill=(112, 28, 30)); orta(d, 160, 'BAKLAVA', F('arialbd.ttf', 122), (250, 214, 120)); orta(d, 290, "Antep'in tatlısı", F('segoeuii.ttf', 76)); d.rectangle((0, PH * 1.80, PW * 2, PH * 2), fill=(112, 28, 30)); orta(d, PH * 1.90, 'Kırk kat yufka, bir tepsi emek', F('arialbd.ttf', 40), (250, 226, 170))
def bakir(im, d):
    d.rectangle((0, 0, PW * 2, PH * 2), fill=(236, 226, 206)); cx, cy = PW, PH * 1.06
    for r in range(270, 0, -3): k = r / 270; h = .5 + .5 * np.cos(k * 9); d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(int(150 + 80 * h), int(78 + 58 * h), int(44 + 40 * h)))
    for a in range(24):
        for r in (110, 170, 226): X, Y_ = cx + r * np.cos(a * np.pi / 12), cy + r * np.sin(a * np.pi / 12); d.ellipse((X - 14, Y_ - 14, X + 14, Y_ + 14), fill=(110, 54, 30))
    orta(d, 150, 'BAKIRCILAR', F('arialbd.ttf', 98), (120, 52, 30)); orta(d, 262, 'ÇARŞISI', F('arialbd.ttf', 110), (120, 52, 30)); orta(d, PH * 1.70, 'Çekiç sesini', F('segoeuii.ttf', 74), (90, 60, 40)); orta(d, PH * 1.84, 'duymaya gelin', F('segoeuii.ttf', 74), (90, 60, 40))
def harita(im, d):                                                                       # gercek hattan cizilen semasi
    d.rectangle((0, 0, PW * 2, PH * 2), fill=(246, 246, 243)); d.rectangle((0, 0, PW * 2, 150), fill=(24, 74, 52)); orta(d, 78, 'TRAMVAY HATLARI', F('arialbd.ttf', 62)); P = [np.array(r['p']).reshape(-1, 2)[::10] for r in J['ROTA']]; H = np.concatenate(P); lo, hi = H.min(0), H.max(0); k = min(560 / (hi[0] - lo[0]), 900 / (hi[1] - lo[1])); o = np.array([PW, PH * 1.12]) - (lo + hi) / 2 * k
    for i, c, kay in ((0, (208, 32, 40), 0), (2, (36, 146, 72), 9), (4, (30, 96, 190), -9)): d.line([tuple(q * k + o + kay) for q in P[i]], fill=c, width=13, joint='curve')
    f = F('arial.ttf', 24); Q = {}                                                        # yazilar birbirinin ustune binmesin: once sag, sonra sol, sonra asagi yukari
    for q in J['PER']: Q.setdefault(q['ad'], np.array(J['ana'][q['iz']]['p']).reshape(-1, 2)[(q['i0'] + q['i1']) // 2] * k + o)
    dol = [(p[0] - 12, p[1] - 12, p[0] + 12, p[1] + 12) for p in Q.values()]
    for ad, p in sorted(Q.items(), key=lambda q: q[1][1]):
        w = d.textlength(ad, f); en = None
        for dy in (0, 20, -20, 36, -36, 54, -54, 74, -74):
            for x in (p[0] + 18, p[0] - 18 - w):
                r = (x - 3, p[1] + dy - 13, x + w + 3, p[1] + dy + 13); c = sum(max(0, min(r[2], t[2]) - max(r[0], t[0])) * max(0, min(r[3], t[3]) - max(r[1], t[1])) for t in dol) + max(0, r[2] - PW * 2 + 8) * 40 + max(0, 8 - r[0]) * 40 + abs(dy) * .5
                if en is None or c < en[0]: en = (c, x, dy, r)
        _, x, dy, r = en; dol.append(r); 
        if dy: d.line((p[0], p[1], x - 4 if x > p[0] else x + w + 4, p[1] + dy), fill=(120, 120, 120), width=2)
        d.ellipse((p[0] - 9, p[1] - 9, p[0] + 9, p[1] + 9), fill=(255, 255, 255), outline=(30, 30, 30), width=4); d.text((x, p[1] + dy), ad, (40, 40, 40), f, 'lm')
def uyari(im, d):
    d.rectangle((0, 0, PW * 2, PH * 2), fill=(244, 244, 240)); d.rectangle((14, 14, PW * 2 - 14, PH * 2 - 14), outline=(196, 26, 30), width=12); cx, cy = PW, 260; d.polygon([(cx, cy - 170), (cx + 196, cy + 150), (cx - 196, cy + 150)], fill=(204, 28, 32)); d.polygon([(cx, cy - 104), (cx + 134, cy + 114), (cx - 134, cy + 114)], fill=(255, 255, 255)); orta(d, cy + 44, '!', F('arialbd.ttf', 170), (20, 20, 20))
    for i, (s, b, r) in enumerate([('LÜTFEN', 104, (204, 28, 32)), ('DİKKAT', 104, (204, 28, 32)), ('RAYLI SİSTEM', 74, (30, 30, 30)), ('HATTINA GİRMEK', 64, (30, 30, 30)), ('TEHLİKELİ VE', 74, (30, 30, 30)), ('YASAKTIR', 96, (204, 28, 32))]): orta(d, 520 + i * 122, s, F('arialbd.ttf', b), r)
def tarife(im, d):
    d.rectangle((0, 0, PW * 2, PH * 2), fill=(250, 250, 248)); d.rectangle((0, 0, PW * 2, 130), fill=(24, 74, 52)); orta(d, 66, 'SEFER SAATLERİ', F('arialbd.ttf', 60)); f = F('arial.ttf', 34)
    for j in range(17): d.text((44, 190 + j * 62), f'{6 + j:02d}', (190, 30, 34), F('arialbd.ttf', 40)); [d.text((140 + i * 88, 194 + j * 62), f'{(j * 3 + i * 10) % 60:02d}', (40, 40, 40), f) for i in range(6)]
def cam_ic(im, d):                                                                       # bilet gisesi camindan gorunen ic
    d.rectangle((0, 0, PW * 2, PH * 2), fill=(196, 206, 204)); d.rectangle((0, 0, PW * 2, PH * .9), fill=(120, 136, 138)); d.rectangle((60, 90, PW * 2 - 60, PH * .8), fill=(74, 88, 92)); d.rectangle((110, PH * .45, 360, PH * .8), fill=(40, 44, 48)); d.rectangle((126, PH * .47, 344, PH * .68), fill=(110, 170, 220)); orta(d, PH * 1.2, 'BİLGİ', F('arialbd.ttf', 90), (24, 74, 52))
for ad, c in (('bayrak', bayrak), ('bayrak100', bayrak100), ('fistik', fistik), ('baklava', baklava), ('bakir', bakir), ('harita', harita), ('uyari', uyari), ('tarife', tarife), ('gise', cam_ic)): pano(ad, c)
A.save(f'{OUT}/tram_pano.png', compress_level=4); K['adlar'] = ADLAR; K['sonlar'] = SONLAR; json.dump(K, open(f'{VER}/tram_pano.json', 'w', encoding='utf8'), ensure_ascii=False)
