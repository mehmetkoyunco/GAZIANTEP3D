# Tramvay araclarinin kaplamasi (olculer Gaziantep'teki araclarin fotograflarindan; reklam giydirmeleri uydurma, gercek marka yok).
#   python -I -X utf8 20b_tram_arac.py <oyun/doku>   ->  tram_arac.png  4096 x 4096, metrede 160 piksel
# alfa: 255 boya, 128 lastik ve siyah plastik, 0 cam. Yazi alanlarinda alfa yazinin ortusudur.
# satir 0: uc govdeli arac (TFS): uc parca 12.55 m, orta 3.4 m, on yuz 2.4 m
# satir 1-6: korkuklu arac (Duwag) giydirmeleri: uc parca 10.2 m, orta 7.3 m, on yuz 2.4 m, yazilar 896 px;  satir 7: ortak yazilar
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
OUT = sys.argv[1]; S, SS, SH = 160, 2, 512; K = S * SS; TEPE = 3.32
F = lambda ad, b: ImageFont.truetype(f'C:/Windows/Fonts/{ad}', b)
KREM, TUR, SIYAH, LAS, CAM = (226, 219, 200, 255), (214, 98, 26, 255), (15, 16, 18, 128), (20, 20, 22, 128), (18, 22, 26, 0)
A = Image.new('RGBA', (4096, 4096), (0, 0, 0, 0)); R = np.random.default_rng(27)

def kucult(im, b): return Image.merge('RGBA', [k.resize(b, Image.LANCZOS) for k in im.split()])      # kanallar ayri: alfasi 0 olan camin rengi bozulmasin

class T:                                                                                 # metre ile cizilen yuz: z burundan geriye, y raydan yukari
    def __init__(s, boy, renk): s.boy = boy; s.im = Image.new('RGBA', (int(boy * K), SH * SS), renk); s.d = ImageDraw.Draw(s.im)
    def p(s, z, y): return (z * K, (TEPE - y) * K)
    def kutu(s, z0, y0, z1, y1, c, r=0.0):
        a, b = s.p(z0, y1), s.p(z1, y0); s.d.rounded_rectangle((*a, b[0] - 1, b[1] - 1), r * K, fill=c) if r else s.d.rectangle((*a, b[0] - 1, b[1] - 1), fill=c)
    def cerceve(s, z0, y0, z1, y1, c=(70, 66, 58, 255), r=.05, w=.010): s.d.rounded_rectangle((*s.p(z0, y1), *s.p(z1, y0)), r * K, outline=c, width=max(1, int(w * K)))
    def cizgi(s, z0, y0, z1, y1, c=(74, 70, 62, 255), w=.010): s.d.line((*s.p(z0, y0), *s.p(z1, y1)), fill=c, width=max(1, int(w * K)))
    def cok(s, P, c): s.d.polygon([s.p(*q) for q in P], fill=c)
    def cam(s, z0, y0, z1, y1, r=.10, ust=0.0, w=.035, dis=None):                        # lastik cerceveli pencere; ust: acilan ust kanadin yuksekligi
        if dis: s.kutu(z0 - .02, y0 - .02, z1 + .02, y1 + .02, dis, r + .02)
        s.kutu(z0, y0, z1, y1, LAS, r); s.kutu(z0 + w, y0 + w, z1 - w, y1 - w, CAM, max(r - w, .01))
        if ust: s.kutu(z0 + .01, y1 - ust - .045, z1 - .01, y1 - ust, (150, 152, 150, 255)); s.kutu(z0 + .01, y1 - ust - .028, z1 - .01, y1 - ust - .017, LAS); s.kutu(z0 + w, y1 - .072, z1 - w, y1 - .058, (140, 142, 140, 255))
    def kir(s, g=1.0):                                                                    # yagmur izi, etekte toz
        a = np.asarray(s.im, np.float32).copy(); h, w = a.shape[:2]; n = Image.fromarray((R.random((h // 48 + 2, w // 9 + 2)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC); n = np.asarray(n, np.float32) / 255; m = Image.fromarray((R.random((h // 90 + 2, w // 90 + 2)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC); m = np.asarray(m, np.float32) / 255
        y = TEPE - np.arange(h)[:, None] / K; et = np.clip((1.15 - y) / 1.0, 0, 1) ** 1.6; k = 1 - g * (.022 * n + .035 * m + .15 * et * (.6 + .4 * n)); boya = a[..., 3:] / 255; a[..., :3] = a[..., :3] * (1 - boya * (1 - k[..., None])) + boya * g * et[..., None] * np.array([92, 78, 60], np.float32) * .10; s.im = Image.fromarray(a.clip(0, 255).astype(np.uint8), 'RGBA'); s.d = ImageDraw.Draw(s.im)
    def yaz(s, x, y): A.paste(kucult(s.im, (s.im.width // SS, SH)), (x, y))

def kapi(t, z0, z1, y0, y1, c0, c1, r=.13):                                              # iki kanatli kapi: her kanatta uzun yuvarlak kose cam
    t.cerceve(z0, y0, z1, y1, r=.04); o = (z0 + z1) / 2
    for a, b in ((z0, o), (o, z1)): e = (b - a) * .15; t.cam(a + e, c0, b - e, c1, r)
    t.kutu(o - .022, y0, o + .022, y1, LAS)

# ---------- TFS uc parcasi
t = T(12.55, KREM); t.kutu(0, 2.945, 12.55, TEPE, (222, 215, 197, 255)); t.kutu(0, .74, 12.55, .885, TUR); t.kutu(0, .12, 12.55, .735, (219, 211, 191, 255)); t.cizgi(0, .737, 12.55, .737, (120, 80, 50, 255), .006)
for z in np.arange(1.95, 12.4, .115): t.kutu(z, 3.128, z + .085, 3.150, (26, 26, 26, 255))                              # cati altindaki hava yarigi
t.cizgi(1.8, 3.118, 12.55, 3.118, (120, 114, 100, 255), .008); t.cizgi(5.75, 2.935, 12.45, 2.935, (110, 104, 92, 255), .012); t.kutu(5.75, 2.905, 12.45, 2.925, (52, 50, 46, 255))
for z in (5.75, 7.25, 8.75, 9.95, 11.2, 12.45): t.cizgi(z, 2.93, z, TEPE, (96, 90, 80, 255), .012)
for z in np.arange(8.82, 9.9, .28):
    for y in (2.965, 3.045): t.kutu(z, y, z + .25, y + .068, (58, 60, 62, 255)); [t.cizgi(z + .01, y + k, z + .24, y + k, (120, 122, 122, 255), .004) for k in (.017, .034, .051)]
t.cizgi(1.80, .20, 1.80, 3.2, (60, 56, 50, 255), .016); t.cerceve(2.02, .97, 2.60, 2.90, r=.10); t.cam(2.12, 1.66, 2.50, 2.82, .13)                             # surucu kapisi ve dar cam
t.kutu(2.42, 1.00, 2.52, 1.16, (196, 74, 24, 255)); t.kutu(1.52, .99, 1.72, 1.17, (120, 44, 20, 255)); t.kutu(1.55, 1.02, 1.69, 1.14, (230, 96, 30, 255))
t.cerceve(1.28, 2.38, 1.72, 2.96, r=.05, w=.014); t.kutu(1.30, 2.40, 1.52, 2.66, KREM); t.cizgi(1.50, 2.40, 1.50, 2.70, (70, 66, 58, 255), .014); t.cizgi(1.29, 2.70, 1.50, 2.70, (70, 66, 58, 255), .014)
t.cok([(0, 3.02), (.62, 3.02), (1.02, 2.86), (1.27, 2.70), (1.30, 1.46), (1.18, 1.34), (.42, .93), (0, .93)], SIYAH); t.kutu(.54, 1.34, 1.30, 2.80, SIYAH, .14); t.kutu(.60, 1.40, 1.24, 2.74, CAM, .12)           # on camin yana donen yuzu, surucunun yan cami
t.cam(3.00, 1.66, 5.60, 2.87, .12, .30); t.cam(7.72, 1.19, 10.34, 2.42, .12, .28); kapi(t, 5.86, 7.52, .30, 2.57, .98, 2.42); kapi(t, 10.52, 12.18, .30, 2.57, .98, 2.42)
for z0, z1 in ((2.55, 5.75),): t.kutu(z0, .12, z1, .70, (52, 50, 47, 255)); t.cok([(z0 + .16, .13), (z0 + .16, .55), (z0 + .32, .66), (z1 - .75, .66), (z1 - .75, .13)], (200, 193, 176, 255)); t.cizgi(z0 + .9, .13, z0 + .9, .66, (120, 114, 100, 255)); t.kutu(z0 + 1.35, .20, z0 + 1.55, .30, (92, 88, 80, 255), .02)
for z in (9.0,): t.cizgi(z, .14, z, .74, (110, 104, 92, 255))
t.cizgi(5.8, .335, 12.55, .335, (96, 92, 84, 255), .008); t.kir(); t.yaz(0, 0)
# ---------- TFS orta parca
t = T(3.4, KREM); t.kutu(0, 2.945, 3.4, TEPE, (222, 215, 197, 255)); t.kutu(0, .74, 3.4, .885, TUR); t.kutu(0, .12, 3.4, .735, (219, 211, 191, 255)); t.cizgi(0, .737, 3.4, .737, (120, 80, 50, 255), .006)
t.kutu(0, 2.905, 3.4, 2.925, (52, 50, 46, 255)); [t.kutu(z, 3.128, z + .085, 3.150, (26, 26, 26, 255)) for z in np.arange(.1, 3.25, .115)]; t.cizgi(1.70, .74, 1.70, TEPE, (96, 90, 80, 255), .012); t.cizgi(0, 3.118, 3.4, 3.118, (120, 114, 100, 255), .008)
t.cam(.42, 1.25, 1.42, 2.46, .15); t.cam(1.98, 1.25, 2.98, 2.46, .15); t.kutu(.30, .12, 3.10, .70, (52, 50, 47, 255)); t.cok([(.42, .13), (.42, .55), (.56, .66), (2.84, .66), (2.98, .55), (2.98, .13)], (204, 197, 180, 255))
for z in (1.15, 1.42, 1.98, 2.25): t.kutu(z - .055, .34, z + .055, .52, (70, 68, 62, 255), .03)
t.kir(); t.yaz(2008, 0)
# ---------- TFS on yuz: x -1.2 .. 1.2
t = T(2.4, KREM); m = 1.2; t.kutu(0, .74, 2.4, .885, TUR); t.kutu(0, .12, 2.4, .735, (206, 199, 182, 255)); t.cizgi(0, .737, 2.4, .737, (120, 80, 50, 255), .006)
t.cok([(m - 1.2, 3.02), (m - .95, 3.06), (m + .95, 3.06), (m + 1.2, 3.02), (m + 1.2, .93), (m - 1.2, .93)], SIYAH)
t.kutu(m - 1.02, 1.36, m + 1.02, 3.00, (10, 11, 12, 128), .17); t.kutu(m - .99, 1.39, m + .99, 2.97, CAM, .15)
t.kutu(m - .84, 2.70, m + .84, 2.94, (4, 4, 5, 0), .02)                                                           # yon tabelasi
for e in (-1, 1): t.d.ellipse((*t.p(m + e * .80 - .17, 1.13), *t.p(m + e * .80 + .17, .93)), fill=(30, 30, 32, 128)); t.kutu(m + e * .82 - .14, .37, m + e * .82 + .14, .50, (34, 34, 34, 255), .06)
t.kutu(m - .07, .40, m + .07, .54, (40, 40, 40, 255), .05); t.cizgi(m - .55, .60, m + .55, .60, (150, 142, 124, 255), .008); t.kutu(m - .12, 3.10, m + .12, 3.16, (44, 46, 48, 128), .03); t.kir(.6); t.yaz(2552, 0)

# ---------- Duwag: ayni govde, alti giydirme
def oval(d, cx, cy, a, b, c, ac=0):
    P = [(cx + a * np.cos(q) * np.cos(ac) - b * np.sin(q) * np.sin(ac), cy + a * np.cos(q) * np.sin(ac) + b * np.sin(q) * np.cos(ac)) for q in np.linspace(0, 2 * np.pi, 28)]; d.polygon(P, fill=c)
def ayyil(d, cx, cy, r, c, z):                                                            # hilal ve yildiz (sag bakar)
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=c); q = r * .80; d.ellipse((cx + r * .25 - q, cy - q, cx + r * .25 + q, cy + q), fill=z); P = []
    for i in range(10): a = np.pi + i * np.pi / 5; rr = r * .5 * (1 if i % 2 == 0 else .382); P.append((cx + r * 1.02 + rr * np.cos(a), cy + rr * np.sin(a)))
    d.polygon(P, fill=c)
def susle(t, tur, faz):                                                                   # giydirme deseni: govde boyunca, iki yone de bakinca ayni
    d, W, H = t.d, t.im.width, t.im.height; r = np.random.default_rng(100 + tur * 7 + faz)
    if tur == 0:                                                                          # 100. yil: kirmizi, capraz seritler
        for i in range(-2, 40): x = i * .62 * K; d.polygon([(x, H), (x + .16 * K, H), (x + 1.5 * K, 0), (x + 1.34 * K, 0)], fill=(186, 18, 27, 255))
        t.kutu(0, 2.72, t.boy, 2.95, (150, 12, 20, 255))
    elif tur == 1:                                                                        # fistik: yesil zemin, fistiklar
        for i in range(H): k = i / H; d.line((0, i, W, i), fill=(int(150 - 74 * k), int(186 - 44 * k), int(72 - 14 * k), 255))
        for i in range(int(t.boy * 9)): x, y, a, b = r.random() * W, H * (.52 + .46 * r.random()), r.random() * 3.1, r.uniform(.075, .13) * K; oval(d, x, y, b * 1.45, b, (214, 190, 146, 255), a); oval(d, x + b * .22, y - b * .12, b * 1.12, b * .62, (126, 160, 58, 255), a); oval(d, x + b * .3, y - b * .22, b * .85, b * .36, (156, 186, 80, 255), a)
        t.kutu(0, 2.72, t.boy, 2.95, (44, 92, 40, 255))
    elif tur == 2:                                                                        # baklava: altin sarisi, esnek dilimler
        d.rectangle((0, 0, W, H), fill=(240, 190, 30, 255)); a, b = .30 * K, .19 * K
        for j in range(-1, 9):
            for i in range(-1, int(W / a) + 2):
                cx, cy = i * a + (j % 2) * a / 2, H - j * b / 2 + b * .2; q = 1 - j / 9; d.polygon([(cx - a * .46, cy), (cx, cy - b * .46), (cx + a * .46, cy), (cx, cy + b * .46)], fill=(int(226 - 40 * q), int(150 - 34 * q), int(44 - 14 * q), 255)); d.ellipse((cx - a * .10, cy - b * .10, cx + a * .10, cy + b * .10), fill=(112, 146, 52, 255))
        t.kutu(0, 2.72, t.boy, 2.95, (176, 92, 16, 255))
    elif tur == 3:                                                                        # bakir: dovme izleri
        d.rectangle((0, 0, W, H), fill=(170, 88, 48, 255))
        for i in range(int(t.boy * 150)): x, y, q = r.random() * W, r.random() * H, r.uniform(.03, .055) * K; c = r.integers(-16, 22); d.ellipse((x - q, y - q, x + q, y + q), fill=(178 + c, 94 + c // 2, 54 + c // 2, 255)); d.arc((x - q, y - q, x + q, y + q), 200, 320, fill=(214, 134, 88, 255), width=2)
        t.kutu(0, 2.72, t.boy, 2.95, (84, 38, 20, 255)); t.kutu(0, .90, t.boy, .93, (226, 170, 110, 255)); t.kutu(0, 1.40, t.boy, 1.43, (226, 170, 110, 255))
    elif tur == 4:                                                                        # belediye rengi: krem, turuncu kusak
        d.rectangle((0, 0, W, H), fill=KREM); t.kutu(0, .82, t.boy, 1.06, TUR); t.kutu(0, 2.72, t.boy, 2.80, TUR)
    else:                                                                                 # mozaik: mavi zemin, geometrik bant
        q = .040 * K; n0 = [(28, 86, 142), (36, 104, 160), (22, 72, 122), (48, 120, 172)]
        for j in range(int(H / q) + 1):
            for i in range(int(W / q) + 1): d.rectangle((i * q, j * q, i * q + q - 2, j * q + q - 2), fill=(*[int(v * r.uniform(.92, 1.08)) for v in n0[r.integers(4)]], 255))
        for y0 in (.86, 1.38):
            for i in range(int(t.boy / .32) + 1):
                for px, py in ((0, 0), (1, 0), (2, 0), (3, 0), (4, 0), (4, 1), (4, 2), (3, 2), (2, 2), (2, 1), (6, 0), (7, 0), (5, 2), (6, 2), (0, 2), (0, 1)): z = i * .32 + px * .04; t.kutu(z, y0 + py * .04, z + .037, y0 + py * .04 + .037, (222, 196, 142, 255))
        t.kutu(0, 2.72, t.boy, 2.95, (18, 48, 84, 255))
def duwag(tur, satir):
    on = [(196, 20, 30, 255), (120, 162, 60, 255), (240, 190, 30, 255), (170, 88, 48, 255), KREM, (30, 88, 146, 255)][tur]
    t = T(10.2, on); susle(t, tur, 0); t.kutu(0, 2.95, 10.2, TEPE, (62, 64, 66, 255)); t.cizgi(0, 2.95, 10.2, 2.95, (30, 30, 30, 255), .012); t.kutu(0, .12, 10.2, .40, (44, 44, 45, 255)); t.cizgi(0, .40, 10.2, .40, (24, 24, 24, 255), .010)
    t.cok([(0, 2.95), (.55, 2.95), (.16, 1.42), (0, 1.42)], SIYAH); t.cok([(.42, 1.36), (.88, 2.78), (1.62, 2.78), (1.62, 1.36)], LAS); t.cok([(.49, 1.40), (.915, 2.735), (1.58, 2.735), (1.58, 1.40)], CAM)                                                                 # surucunun yamuk yan cami
    t.cerceve(1.82, .42, 2.54, 2.66, r=.03); t.cam(1.92, 1.02, 2.44, 2.52, .07)
    for z in (2.72, 3.86, 5.00): t.cam(z, 1.50, z + 1.06, 2.54, .09, .24)
    kapi(t, 6.32, 7.92, .42, 2.66, 1.02, 2.52, .07); [t.cizgi(z, .44, z, 2.64, (24, 24, 24, 255), .012) for z in (6.72, 7.52)]; t.cam(8.22, 1.50, 9.52, 2.54, .09, .24); t.cizgi(9.98, .40, 9.98, 2.95, (40, 40, 40, 255), .012); t.kir(.8); t.yaz(0, satir * SH)
    t = T(7.3, on); susle(t, tur, 1); t.kutu(0, 2.95, 7.3, TEPE, (62, 64, 66, 255)); t.cizgi(0, 2.95, 7.3, 2.95, (30, 30, 30, 255), .012); t.kutu(0, .12, 7.3, .40, (44, 44, 45, 255)); t.cizgi(0, .40, 7.3, .40, (24, 24, 24, 255), .010)
    for z in (.42, 2.06, 3.70, 5.34): t.cam(z, 1.50, z + 1.54, 2.54, .09, .24)
    t.kir(.8); t.yaz(1632, satir * SH)
    t = T(2.4, on); m = 1.2; t.kutu(0, .92, 2.4, 1.42, KREM); t.kutu(0, .90, 2.4, 1.03, TUR); t.kutu(0, 1.03, 2.4, 1.045, (90, 50, 24, 255)); t.kutu(0, .12, 2.4, .90, (112, 114, 116, 255)); t.kutu(0, 2.93, 2.4, TEPE, (26, 27, 29, 128))
    t.cok([(m - .86, 2.95), (m + .86, 2.95), (m + .80, 1.42), (m - .80, 1.42)], SIYAH); t.cok([(m - .82, 2.90), (m + .82, 2.90), (m + .765, 1.47), (m - .765, 1.47)], CAM); t.cok([(0, 2.95), (m - .90, 2.95), (m - .84, 1.42), (0, 1.42)], on); t.cok([(2.4, 2.95), (m + .90, 2.95), (m + .84, 1.42), (2.4, 1.42)], on); t.kutu(m - .78, 2.63, m + .78, 2.86, (4, 4, 5, 0), .02)
    t.kutu(m - .10, .955, m + .10, 1.0, (24, 60, 140, 255), .02); t.kutu(m - .34, .955, m - .28, 1.0, (150, 30, 20, 255)); t.kutu(m + .28, .955, m + .34, 1.0, (150, 30, 20, 255)); t.kir(.5); t.yaz(2800, satir * SH)
for i in range(6): duwag(i, i + 1)

# ---------- yazilar: beyaz ya da renkli, alfa ortu. her giydirmede ustte 896 x 256 buyuk, altta 896 x 256 kucuk
def yazi(im, x, y, s, font, b, c, enb=None):
    d = ImageDraw.Draw(im); f = F(font, b)
    while enb and d.textlength(s, f) > enb: b -= 2; f = F(font, b)
    d.text((x, y), s, c, f, 'mm')
def levha(ciz, x, y, w=896, h=256):
    im = Image.new('RGBA', (w * 2, h * 2), (0, 0, 0, 0)); ciz(im); q = np.asarray(im).copy(); r = q[..., 3] > 0; q[~r, :3] = q[r][:, :3].mean(0) if r.any() else 0; A.paste(kucult(Image.fromarray(q), (w, h)), (x, y))
B = (250, 250, 248, 255)
def y0(im): ay = Image.new('RGBA', im.size, (0, 0, 0, 0)); ayyil(ImageDraw.Draw(ay), 230, 256, 185, B, (0, 0, 0, 0)); im.alpha_composite(ay); yazi(im, 1160, 262, '100. YIL', 'ariblk.ttf', 330, B, 1190)
def y0b(im): yazi(im, 896, 170, 'CUMHURİYETİMİZİN', 'arialbd.ttf', 170, B, 1700); yazi(im, 896, 360, '100. YILI KUTLU OLSUN', 'arialbd.ttf', 170, B, 1700)
def cift(a, b, r1, r2, f1='ariblk.ttf', f2='ariali.ttf'): return (lambda im: yazi(im, 896, 256, a, f1, 330, r1, 1740)), (lambda im: (yazi(im, 896, 190, a, f1, 210, r1, 1500), yazi(im, 896, 390, b, f2, 130, r2, 1600)))
YAZ = [(y0, y0b), cift('ANTEP FISTIĞI', 'Kabuğu kırık, tadı dillerde', B, (250, 246, 210, 255)), cift('BAKLAVA', 'Kırk kat yufka, bir avuç fıstık', (120, 34, 14, 255), (120, 34, 14, 255)), cift('BAKIRCILAR ÇARŞISI', 'Çekiç sesini takip et', (255, 226, 178, 255), (255, 226, 178, 255), 'georgiab.ttf', 'georgiai.ttf'), cift('GAZİANTEP', 'Büyükşehir Belediyesi', (92, 90, 86, 255), (92, 90, 86, 255), 'georgiab.ttf', 'georgia.ttf'), cift('MOZAİKLER ŞEHRİ', 'Fırat kıyısından bugüne', (244, 222, 170, 255), (244, 222, 170, 255), 'georgiab.ttf', 'georgiai.ttf')]
for i, (a, b) in enumerate(YAZ): levha(a, 3200, (i + 1) * SH); levha(b, 3200, (i + 1) * SH + 256)
def logo(c): return lambda im: (yazi(im, 256, 74, 'BÜYÜKŞEHİR', 'georgiab.ttf', 58, c), yazi(im, 256, 160, 'GAZİANTEP', 'georgia.ttf', 104, c, 500))
levha(logo((96, 92, 86, 255)), 0, 3584, 256, 128); levha(logo((236, 236, 232, 255)), 256, 3584, 256, 128)
for i in range(10): levha(lambda im, i=i: yazi(im, 64, 66, str(i), 'arialbd.ttf', 118, B), 512 + i * 64, 3584, 64, 64)
for i, s in enumerate('GM'): levha(lambda im, s=s: yazi(im, 64, 66, s, 'arialbd.ttf', 112, B), 1152 + i * 64, 3584, 64, 64)
A.save(f'{OUT}/tram_arac.png', compress_level=6); print('tram_arac.png', A.size)
