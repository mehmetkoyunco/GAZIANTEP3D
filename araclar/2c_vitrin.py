# Dukkan vitrinleri ve tabelalar. Carsi vitrinlerindeki mallar acik lisansli Antep fotograflarindan (indirilen/foto_sokak; cekenler LISANSLAR.txt'de), otekiler cizim.
#   python 2c_vitrin.py <foto klasoru> <cikis klasoru>
import sys, os, json
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
FO, OUT = sys.argv[1:3]
W, H, S = 640, 512, 2                                                   # bir vitrin: 3.2 x 2.56 m
w, h = W * S, H * S
r = np.random.default_rng(3)
RG = lambda *c: tuple(int(max(0, min(255, v))) for v in c)
kar = lambda a, b, t: RG(*[x + (y - x) * t for x, y in zip(a, b)])
def foto(n, a, b, c, d): im = Image.open(f'{FO}/{n:03d}.jpg').convert('RGB'); x, y = im.size; return im.crop((int(a * x), int(b * y), int(c * x), int(d * y)))


def oda(duvar=(196, 188, 172), zemin=(120, 104, 86), tavan=(226, 222, 214), isik=6):  # derinligi olan bos dukkan
    im = Image.new('RGB', (w, h), duvar); d = ImageDraw.Draw(im); a, b, c, e = w * .13, h * .13, w * .87, h * .80
    d.polygon([(0, 0), (w, 0), (c, b), (a, b)], fill=tavan); d.polygon([(0, h), (w, h), (c, e), (a, e)], fill=zemin); d.polygon([(0, 0), (a, b), (a, e), (0, h)], fill=kar(duvar, (60, 50, 40), .28)); d.polygon([(w, 0), (c, b), (c, e), (w, h)], fill=kar(duvar, (60, 50, 40), .36))
    for i in range(isik): x = w * (.2 + .6 * (i % 3) / 2); y = h * (.035 + .055 * (i // 3)); k = 1 - .35 * (i // 3); d.rounded_rectangle((x - 70 * k, y - 9 * k, x + 70 * k, y + 9 * k), 6, fill=(255, 252, 240))
    return im, d


def raf(d, x0, y0, x1, y1, sira, mal, tahta=(120, 92, 62), arka=(70, 60, 50)):
    d.rectangle((x0, y0, x1, y1), fill=arka); hh = (y1 - y0) / sira
    for q in range(sira):
        yb = y0 + hh * (q + 1); mal(d, x0 + 6, yb - hh + 6, x1 - 6, yb - 9); d.rectangle((x0, yb - 9, x1, yb), fill=tahta); d.rectangle((x0, yb - 9, x1, yb - 7), fill=kar(tahta, (255, 240, 220), .45)); d.rectangle((x0, yb, x1, yb + 7), fill=kar(arka, (0, 0, 0), .45))
    for x in (x0, x1 - 8): d.rectangle((x, y0, x + 8, y1), fill=kar(tahta, (40, 30, 20), .3))


def kutular(pal, gmin=16, gmax=46, dol=.85, etiket=True):
    def f(d, x0, y0, x1, y1):
        x = x0
        while x < x1 - max(16, gmin):
            g = min(max(16, r.uniform(gmin, gmax)), x1 - x); n = r.integers(1, 5) if g < 40 else 1; hh = (y1 - y0) * r.uniform(.62, dol); c = pal[r.integers(len(pal))]
            for _ in range(n):
                if x + g > x1: break
                k = r.uniform(.82, 1.12); cc = RG(*[v * k for v in c]); d.rectangle((x, y1 - hh, x + g - 2, y1), fill=cc); d.rectangle((x, y1 - hh, x + 2, y1), fill=kar(cc, (255, 255, 255), .35)); d.rectangle((x + g - 5, y1 - hh, x + g - 2, y1), fill=kar(cc, (0, 0, 0), .35))
                if etiket: e = pal[r.integers(len(pal))]; d.rectangle((x + 3, y1 - hh * .72, x + g - 6, y1 - hh * .40), fill=kar(e, (255, 255, 255), .55)); d.rectangle((x + 5, y1 - hh * .62, x + g - 9, y1 - hh * .55), fill=kar(c, (0, 0, 0), .4))
                x += g
            x += r.uniform(0, 5)
    return f


def siseler(pal):
    def f(d, x0, y0, x1, y1):
        x = x0
        while x < x1 - 20:
            g = r.uniform(17, 26); hh = (y1 - y0) * r.uniform(.72, .95); c = pal[r.integers(len(pal))]; d.rounded_rectangle((x, y1 - hh * .72, x + g, y1), 5, fill=c); d.rectangle((x + g * .33, y1 - hh, x + g * .67, y1 - hh * .7), fill=kar(c, (0, 0, 0), .2)); d.rectangle((x + 1, y1 - hh * .5, x + g - 1, y1 - hh * .22), fill=(236, 230, 214)); d.line((x + 4, y1 - hh * .68, x + 4, y1 - 4), fill=kar(c, (255, 255, 255), .55), width=2); x += g + 3
    return f


def parca(im, ph, x0, y0, x1, y1, ton=1.0, cev=False): # fotograf parcasini yerlestir
    q = ph.resize((max(1, int(x1 - x0)), max(1, int(y1 - y0))), Image.LANCZOS); q = q.transpose(Image.FLIP_LEFT_RIGHT) if cev else q
    if ton != 1: q = Image.fromarray(np.clip(np.asarray(q).astype(np.float32) * ton, 0, 255).astype(np.uint8))
    im.paste(q, (int(x0), int(y0)))


def carsi(fl, tahta=(96, 58, 32), duvar=(150, 120, 88)):              # eski carsi dukkani: onde tezgah, arkada raflar; hepsi gercek fotograf
    im, d = oda(duvar, (92, 74, 58), (120, 96, 70), 3); n = len(fl); k = 0
    for q in range(3):                                                # arka raflar: kucuk ve karanlik
        y = h * (.14 + .155 * q)
        for i in range(6): x = w * (.13 + .1233 * i); parca(im, fl[(i + q * 2) % n], x, y, x + w * .1213, y + h * .143, .50 + .06 * q, (i + q) % 2 == 1)
        d.rectangle((w * .13, y + h * .143, w * .87, y + h * .155), fill=tahta)
    for i in range(3):                                                # on tezgah
        x = w * (i / 3); parca(im, fl[(i * 2 + 1) % n], x, h * .57, x + w / 3 - 8, h * .97, 1.05, i == 1); d.rectangle((x + w / 3 - 8, h * .55, x + w / 3, h), fill=tahta)
    d.rectangle((0, h * .555, w, h * .572), fill=kar(tahta, (255, 220, 180), .25)); d.rectangle((0, h * .965, w, h), fill=kar(tahta, (0, 0, 0), .3)); return im


def aski(d, x0, y0, x1, y1, pal):                                     # askida giysi
    d.line((x0, y0, x1, y0), fill=(190, 190, 192), width=6); x = x0 + 8
    while x < x1 - 30:
        g = r.uniform(24, 40); c = pal[r.integers(len(pal))]; b = (y1 - y0) * r.uniform(.72, 1.0); d.polygon([(x + g * .3, y0 + 8), (x + g * .7, y0 + 8), (x + g, y0 + 30), (x + g * .96, y0 + b), (x + g * .04, y0 + b), (x, y0 + 30)], fill=c)
        for q in range(3): u = x + g * r.uniform(.12, .88); d.line((u, y0 + 34, u + r.uniform(-3, 3), y0 + b - 2), fill=kar(c, (0, 0, 0) if q else (255, 255, 255), .28), width=3)
        x += g * .82


def egri(P, n=9):                                                        # noktalardan gecen yumusak kapali cizgi
    P = np.array(P, float); A, B, C, D = np.roll(P, 1, 0), P, np.roll(P, -1, 0), np.roll(P, -2, 0); t = np.linspace(0, 1, n, endpoint=False)[None, :, None]; A, B, C, D = (q[:, None] for q in (A, B, C, D))
    return [tuple(q) for q in (.5 * (2 * B + (C - A) * t + (2 * A - 5 * B + 4 * C - D) * t ** 2 + (3 * B - A - 3 * C + D) * t ** 3)).reshape(-1, 2)]


def yuvarlak(d, P, f, k=.42):                                           # iki yani koyulan (yuvarlak gorunen) dolu bicim
    P = egri(P); X, Y = zip(*P); x0, y0, x1, y1 = int(min(X)) - 1, int(min(Y)) - 1, int(max(X)) + 2, int(max(Y)) + 2; m = Image.new('L', (x1 - x0, y1 - y0)); ImageDraw.Draw(m).polygon([(a - x0, b - y0) for a, b in P], fill=255)
    u = np.linspace(-1, 1, x1 - x0); t = 1 - k * np.clip(np.abs(u - .0) ** 2.2 * .8 + (u + .35).clip(0) * .35, 0, 1) + .10 * np.exp(-((u + .30) / .22) ** 2); kat = np.clip(np.array(f)[None, None] * t[None, :, None], 0, 255).astype(np.uint8).repeat(y1 - y0, 0); d._image.paste(Image.fromarray(kat), (x0, y0), m)


def manken(d, x, y, b, c, kadin=True):                                  # giydirilmis vitrin mankeni: kadin elbiseli, erkek gomlek ve pantolonlu
    ten = (216, 200, 184); q = lambda L, f: yuvarlak(d, [(x + a * b, y - e * b) for a, e in L], f); g = lambda f, t: kar(f, (0, 0, 0), t); gr = (150, 150, 152); pa = (44, 48, 60)
    d.ellipse((x - b * .13, y - b * .012, x + b * .13, y + b * .012), fill=(96, 96, 98)); d.rectangle((x - b * .006, y - b * .4, x + b * .006, y), fill=gr)
    if kadin:
        for s in (-1, 1): q([(s * .062, .46), (s * .068, .27), (s * .050, .10), (s * .056, .022), (s * .024, .022), (s * .022, .10), (s * .016, .27), (s * .010, .46)], ten if s > 0 else g(ten, .10))
        for s in (-1, 1): q([(s * .098, .815), (s * .135, .70), (s * .128, .56), (s * .120, .455), (s * .098, .455), (s * .098, .56), (s * .092, .68)], g(ten, .06 if s > 0 else .16))
        q([(-.105, .825), (-.04, .845), (.04, .845), (.105, .825), (.098, .74), (.072, .64), (.094, .54), (.128, .28), (.04, .262), (-.04, .270), (-.128, .28), (-.094, .54), (-.072, .64), (-.098, .74)], c); [d.line((x + a * b * .55, y - b * .60, x + a * b, y - b * .285), fill=g(c, .24), width=3) for a in (-.075, -.03, .02, .07)]; d.rectangle((x - b * .072, y - b * .652, x + b * .072, y - b * .632), fill=g(c, .45))
    else:
        for s in (-1, 1): q([(s * .088, .50), (s * .086, .28), (s * .078, .045), (s * .026, .045), (s * .018, .28), (s * .002, .47), (s * .002, .50)], pa if s > 0 else g(pa, .25)); d.ellipse((x + s * b * .054 - b * .034, y - b * .045, x + s * b * .054 + b * .034, y - b * .004), fill=(40, 28, 22))
        for s in (-1, 1): q([(s * .115, .82), (s * .160, .70), (s * .158, .56), (s * .150, .475), (s * .118, .475), (s * .114, .56), (s * .100, .69)], g(c, .10 if s < 0 else .28)); d.ellipse((x + s * b * .134 - b * .018, y - b * .478, x + s * b * .134 + b * .018, y - b * .420), fill=ten)
        q([(-.125, .825), (-.045, .848), (.045, .848), (.125, .825), (.108, .70), (.100, .56), (.102, .455), (0, .448), (-.102, .455), (-.100, .56), (-.108, .70)], c); d.line((x, y - b * .835, x, y - b * .455), fill=g(c, .38), width=4); d.polygon([(x - b * .038, y - b * .850), (x + b * .038, y - b * .850), (x, y - b * .80)], fill=ten)
    q([(-.024, .90), (.024, .90), (.026, .845), (-.026, .845)], g(ten, .14)); d.ellipse((x - b * .044, y - b, x + b * .044, y - b * .875), fill=ten); d.chord((x - b * .044, y - b, x + b * .044, y - b * .875), -70, 70, fill=g(ten, .12))


def masa(d, x, y, k, ort=(236, 232, 224), iskemle=(94, 58, 34)):
    for s in (-1, 1): d.rectangle((x + s * 105 * k - 26 * k, y - 105 * k, x + s * 105 * k + 26 * k, y - 34 * k), outline=iskemle, width=int(8 * k)); d.rectangle((x + s * 105 * k - 28 * k, y - 36 * k, x + s * 105 * k + 28 * k, y - 24 * k), fill=iskemle); [d.line((x + s * 105 * k + e * 22 * k, y - 26 * k, x + s * 105 * k + e * 24 * k, y + 28 * k), fill=iskemle, width=int(7 * k)) for e in (-1, 1)]
    d.rectangle((x - 8 * k, y - 50 * k, x + 8 * k, y + 28 * k), fill=(70, 66, 62)); d.polygon([(x - 88 * k, y - 60 * k), (x + 88 * k, y - 60 * k), (x + 100 * k, y - 44 * k), (x - 100 * k, y - 44 * k)], fill=ort); d.rectangle((x - 100 * k, y - 44 * k, x + 100 * k, y - 36 * k), fill=kar(ort, (0, 0, 0), .35)); d.rectangle((x - 12 * k, y - 82 * k, x - 2 * k, y - 56 * k), fill=(196, 40, 34)); d.rectangle((x + 4 * k, y - 78 * k, x + 13 * k, y - 56 * k), fill=(240, 240, 236))


GIDA = [(206, 42, 38), (240, 190, 40), (34, 98, 170), (46, 132, 66), (238, 236, 228), (226, 110, 34), (120, 60, 130), (90, 60, 40)]; ILAC = [(240, 242, 244), (226, 236, 242), (70, 130, 190), (244, 244, 240), (86, 168, 140), (214, 80, 80)]; KUM = [(40, 46, 66), (150, 34, 44), (222, 214, 200), (66, 88, 72), (190, 150, 110), (96, 100, 108), (206, 170, 60), (120, 70, 90), (230, 230, 232), (30, 30, 32)]
bak, cez, fis, lok, yem, sed, bah, sab, bic, bkl, sar, kas = [foto(*q) for q in [(218, 0, .22, 1, .82), (219, 0, .2, 1, .95), (223, 0, .22, 1, .95), (224, 0, .15, 1, .85), (213, .3, .08, 1, .85), (216, 0, .25, 1, .9), (212, 0, .05, 1, .9), (211, 0, .28, 1, .92), (145, .56, .42, 1, .98), (221, 0, .5, .74, 1), (18, .3, .08, .95, .62), (214, 0, .05, 1, 1)]]
V = [carsi([bak, cez, bak]), carsi([fis, bah, lok, fis, bah]), carsi([bkl, lok, bkl], (150, 118, 80), (206, 188, 160)), carsi([yem, sar, yem]), carsi([sed, bak, sed, kas]), carsi([sab, bah, sab, lok]), carsi([bic, bak, bic], (70, 60, 52)), carsi([sar, yem, kas])]
im, d = oda(); raf(d, w * .13, h * .13, w * .87, h * .78, 6, kutular(GIDA, 14, 34)); raf(d, 0, h * .62, w * .42, h * .98, 3, kutular(GIDA, 22, 44), (170, 170, 168), (110, 104, 96)); raf(d, w * .56, h * .62, w, h * .98, 3, siseler([(40, 90, 50), (120, 60, 24), (210, 60, 40), (240, 170, 40), (60, 120, 190)]), (170, 170, 168), (110, 104, 96)); V.append(im)   # 8 market
im, d = oda((176, 170, 150)); raf(d, w * .13, h * .13, w * .87, h * .5, 3, kutular(GIDA, 18, 40))                                                                    # 9 manav
for q in range(3):
    for i in range(6):
        x, y = w * i / 6, h * (.50 + .16 * q); c = [(226, 60, 40), (240, 150, 36), (90, 140, 50), (240, 210, 70), (120, 40, 80), (60, 110, 44), (216, 190, 130), (180, 36, 40)][r.integers(8)]; d.rectangle((x + 3, y + 10, x + w / 6 - 3, y + h * .16), fill=(126, 92, 56))
        for _ in range(150): a, b, k = x + r.uniform(16, w / 6 - 16), y + 14 + r.uniform(0, h * .09), r.uniform(9, 15); u = r.uniform(.72, 1.15); cc = RG(*[v * u for v in c]); d.ellipse((a - k, b - k, a + k, b + k), fill=cc); d.ellipse((a - k * .55, b - k * .7, a - k * .05, b - k * .2), fill=kar(cc, (255, 255, 255), .45))
        d.rectangle((x + 3, y + h * .125, x + w / 6 - 3, y + h * .16), fill=(150, 112, 70)); d.rectangle((x + 40, y - 14, x + 100, y + 18), fill=(250, 246, 220))
V.append(im)
im, d = oda((222, 218, 210), (166, 140, 110)); aski(d, w * .14, h * .18, w * .86, h * .48, KUM); aski(d, w * .02, h * .52, w * .30, h * .86, KUM); aski(d, w * .70, h * .52, w * .98, h * .86, KUM); [manken(d, w * x, h * .965, h * .60, KUM[k], e) for x, k, e in ((.38, 1, True), (.515, 5, False), (.65, 4, True))]; V.append(im)   # 10 giyim
im, d = oda((236, 240, 240), (196, 200, 200), (248, 250, 250)); raf(d, w * .13, h * .13, w * .87, h * .66, 7, kutular(ILAC, 12, 26, .8), (230, 234, 236), (206, 214, 218)); d.rectangle((w * .08, h * .66, w * .92, h * .93), fill=(238, 242, 244)); d.rectangle((w * .08, h * .66, w * .92, h * .68), fill=(120, 190, 160)); raf(d, 0, h * .30, w * .10, h * .9, 6, kutular(ILAC, 12, 22), (230, 234, 236), (206, 214, 218)); V.append(im)   # 11 eczane
def lokanta(duv, ort, n, tab):
    im, d = oda(duv, (134, 104, 78), (230, 220, 200)); d.rectangle((w * .16, h * .30, w * .50, h * .60), fill=(196, 198, 200)); d.rectangle((w * .16, h * .30, w * .50, h * .42), fill=(90, 70, 54)); [d.ellipse((w * (.18 + .05 * i), h * .43, w * (.22 + .05 * i), h * .49), fill=[(196, 90, 40), (150, 60, 30), (226, 170, 60), (110, 140, 60)][i % 4]) for i in range(6)]
    for i in range(3): x = w * (.58 + .10 * i); d.rectangle((x, h * .22, x + w * .075, h * .22 + h * .12), fill=tab, outline=(60, 40, 26), width=6)
    for x, y, k in [(.30, .80, 1.0), (.68, .78, 1.0), (.18, .96, 1.35), (.52, .97, 1.35), (.86, .96, 1.35)][:n]: masa(d, w * x, h * y, k, ort)
    return im
V.append(lokanta((226, 206, 170), (240, 238, 232), 5, (170, 120, 70))); V.append(lokanta((148, 112, 78), (176, 60, 50), 5, (206, 190, 150)))                  # 12 lokanta, 13 kahve
im, d = oda((210, 216, 224), (150, 152, 156)); raf(d, w * .13, h * .13, w * .87, h * .62, 5, kutular([(30, 32, 36), (240, 240, 242), (60, 110, 190), (200, 40, 40), (90, 94, 100)], 26, 60, .8), (236, 238, 240), (120, 130, 146)); d.rectangle((w * .06, h * .66, w * .94, h * .95), fill=(226, 230, 234)); d.rectangle((w * .08, h * .68, w * .92, h * .80), fill=(70, 90, 116)); [d.rounded_rectangle((w * (.10 + .058 * i), h * .70, w * (.135 + .058 * i), h * .785), 5, fill=[(18, 20, 24), (236, 238, 240), (40, 80, 150)][i % 3]) for i in range(14)]; V.append(im)   # 14 telefon, elektrik
im, d = oda((206, 194, 176), (150, 116, 84)); [d.polygon([(w * x, h * .13), (w * (x + .10), h * .13), (w * (x + .09), h * .62), (w * (x + .01), h * .62)], fill=c) for x, c in ((.15, (150, 60, 60)), (.27, (214, 200, 176)), (.39, (90, 110, 120)), (.51, (196, 160, 90)), (.63, (230, 226, 216)), (.75, (110, 90, 120)))]
for x, y, k, c in ((.30, .84, 1.0, (120, 110, 100)), (.72, .92, 1.25, (150, 70, 60))): a, b = w * x, h * y; d.rounded_rectangle((a - 250 * k, b - 170 * k, a + 250 * k, b - 60 * k), 26, fill=c); d.rounded_rectangle((a - 270 * k, b - 110 * k, a + 270 * k, b), 22, fill=kar(c, (255, 255, 255), .16)); [d.rounded_rectangle((a - 200 * k + 140 * k * i, b - 150 * k, a - 90 * k + 140 * k * i, b - 70 * k), 14, fill=kar(c, (250, 230, 190), .55)) for i in range(3)]
V.append(im)                                                                                                                                                  # 15 mobilya, perde
im, d = oda((232, 214, 180), (150, 124, 96)); raf(d, w * .13, h * .13, w * .87, h * .55, 4, kutular([(206, 150, 80), (190, 126, 62), (222, 176, 108), (168, 104, 50)], 34, 70, .7, False), (176, 128, 76), (120, 84, 50)); parca(im, bkl, w * .04, h * .62, w * .34, h * .92); parca(im, lok, w * .36, h * .62, w * .66, h * .92); parca(im, bkl, w * .68, h * .62, w * .97, h * .92, 1, True); d.rectangle((0, h * .92, w, h), fill=(226, 222, 214)); d.rectangle((0, h * .60, w, h * .62), fill=(200, 204, 206)); V.append(im)   # 16 firin, pastane
im, d = oda((230, 228, 222), (120, 116, 112)); [d.rectangle((w * (.18 + .17 * i), h * .22, w * (.31 + .17 * i), h * .40), fill=[(150, 180, 200), (200, 190, 160), (170, 190, 170), (210, 180, 170)][i], outline=(250, 250, 250), width=8) for i in range(4)]; d.rectangle((w * .22, h * .66, w * .70, h * .69), fill=(126, 88, 56)); d.rectangle((w * .24, h * .69, w * .68, h * .90), fill=(104, 72, 46)); d.rectangle((w * .40, h * .53, w * .52, h * .65), fill=(24, 26, 30)); d.rounded_rectangle((w * .74, h * .58, w * .90, h * .92), 18, fill=(50, 54, 60)); [d.ellipse((x - 34, y - 20, x + 34, y + 20), fill=(50 + int(r.uniform(0, 40)), 110, 54)) for x, y in zip(w * .07 + r.uniform(-60, 60, 26), h * .60 + r.uniform(-110, 90, 26))]; d.rectangle((w * .035, h * .74, w * .105, h * .90), fill=(168, 96, 62)); V.append(im)   # 17 ofis
im, d = oda((70, 20, 30), (60, 40, 36), (240, 226, 190))                                                                                                     # 18 kuyumcu
for q in range(5):
    y = h * (.16 + .16 * q); d.rectangle((w * .02, y, w * .98, y + h * .14), fill=(96 - q * 4, 20, 34)); d.rectangle((w * .02, y + h * .14, w * .98, y + h * .155), fill=(206, 176, 110))
    for i in range(17): x = w * (.045 + .057 * i); k = r.uniform(.8, 1.1); d.ellipse((x - 22 * k, y + 10, x + 22 * k, y + h * .12), outline=(244, 200, 90), width=int(r.integers(3, 9))); d.ellipse((x - 5, y + h * .10, x + 5, y + h * .125), fill=(255, 236, 170))
V.append(im)
im, d = oda((186, 182, 172), (110, 106, 100)); raf(d, w * .13, h * .13, w * .87, h * .60, 5, kutular([(90, 94, 98), (180, 60, 40), (220, 180, 50), (50, 80, 120), (200, 200, 196), (60, 110, 70)], 18, 44), (140, 142, 144), (84, 80, 74)); [(d.ellipse((w * (.10 + .16 * i) - 78, h * .78 - 78, w * (.10 + .16 * i) + 78, h * .78 + 78), fill=(28, 28, 30)), d.ellipse((w * (.10 + .16 * i) - 44, h * .78 - 44, w * (.10 + .16 * i) + 44, h * .78 + 44), fill=(150, 152, 156)), d.ellipse((w * (.10 + .16 * i) - 16, h * .78 - 16, w * (.10 + .16 * i) + 16, h * .78 + 16), fill=(60, 60, 62))) for i in range(6)]; V.append(im)   # 19 nalbur, lastik
# vitrin.png: 4 x 2 fotografli carsi dukkani (960 x 768) + altta cama yapisan 16 afis (240 x 340)
CW, CH, AY = 960, 768, 340; A = np.zeros((CH * 2 + AY, CW * 4, 3), np.uint8); yy, xx = np.mgrid[0:CH, 0:CW].astype(np.float32); kr = (.62 + .38 * np.clip(1.15 - ((xx / CW - .5) / .62) ** 2 - ((yy / CH - .42) / .80) ** 2, 0, 1))[..., None]
for i, im in enumerate(V[:8]): y, x = (i // 4) * CH, (i % 4) * CW; A[y:y + CH, x:x + CW] = np.clip(np.asarray(im.filter(ImageFilter.GaussianBlur(.7)).resize((CW, CH), Image.LANCZOS)).astype(np.float32) * kr, 0, 255)
AF = [('% 50', 'İNDİRİM', (206, 20, 28)), ('YENİ', 'SEZON', (30, 34, 44)), ('2 AL', '1 ÖDE', (240, 180, 20)), ('AÇIK', '08.00 - 22.00', (24, 110, 60)), ('PAKET', 'SERVİS', (226, 90, 20)), ('KART', 'GEÇERLİDİR', (30, 80, 170)), ('FİYAT', 'LİSTESİ', (250, 248, 238)), ('TAZE', 'GÜNLÜK', (90, 160, 50)), ('SATILIK', 'KİRALIK', (250, 220, 40)), ('ELEMAN', 'ARANIYOR', (250, 250, 250)), ('BU HAFTA', 'KAMPANYA', (190, 30, 110)), ('PEŞİN', 'FİYATINA TAKSİT', (16, 120, 140)), ('HOŞ', 'GELDİNİZ', (120, 60, 30)), ('ÇEKİLİŞ', 'BAŞLADI', (110, 40, 140)), ('ANTEP', 'FISTIĞI', (70, 120, 40)), ('ÜCRETSİZ', 'KEŞİF', (20, 60, 120))]
rr = np.random.default_rng(77)
for i, (u, a, c) in enumerate(AF):
    im = Image.new('RGB', (480, 680), c); d = ImageDraw.Draw(im); koyu = sum(c) < 470; ya = (255, 255, 255) if koyu else (26, 28, 36); vg = (255, 224, 90) if koyu else (200, 24, 30)
    for y in range(680): d.line((0, y, 480, y), fill=kar(c, (255, 255, 255) if y < 340 else (0, 0, 0), abs(y / 680 - .5) * .32))
    t = i % 4
    if t == 0: d.ellipse((30, 60, 450, 480), fill=kar(c, (0, 0, 0), .25))
    elif t == 1: d.polygon([(0, 420), (480, 300), (480, 680), (0, 680)], fill=kar(c, (255, 255, 255) if koyu else (0, 0, 0), .16))
    elif t == 2: d.rectangle((20, 20, 459, 659), outline=ya, width=8)
    else: d.rectangle((0, 0, 480, 110), fill=vg); d.rectangle((0, 600, 480, 680), fill=vg)
    def y_(m, y, gen, b, f, n):
        while b > 12:
            q = ImageFont.truetype(f'C:/Windows/Fonts/{n}.ttf', b); k = d.textbbox((0, 0), m, font=q)
            if k[2] - k[0] <= gen: break
            b -= 4
        d.text((240 - (k[0] + k[2]) / 2, y - (k[1] + k[3]) / 2), m, font=q, fill=f)
    y_(u, 220, 400, 170, vg if t != 3 else ya, 'impact'); y_(a, 370, 410, 110, ya, 'arialbd')
    if i in (6, 9): [(d.rectangle((60, 440 + 26 * k, 60 + rr.uniform(140, 230), 450 + 26 * k), fill=kar(ya, c, .3)), d.rectangle((350, 440 + 26 * k, 420, 450 + 26 * k), fill=vg)) for k in range(7)]
    else: [d.rectangle((240 - g, 470 + 30 * k, 240 + g, 480 + 30 * k), fill=kar(ya, c, .35)) for k, g in enumerate(rr.uniform(60, 150, 4))]
    A[CH * 2:, i * 240:(i + 1) * 240] = np.asarray(im.resize((240, AY), Image.LANCZOS))
Image.fromarray(A).save(f'{OUT}/vitrin.png', compress_level=4)
# dukkan.png: 2g_dukkan.gd'nin 3B kurup cizdigi modern dukkanlar ve atolyeler: 28 tur (vitrin no 8-35) x 5 aci, 20 x 7 hucre (760 x 608); alfa: camdan uzaklik / 3.2 m
DK = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'veri', 'dukkan'); CW, CH = 760, 608; A = np.zeros((CH * 7, CW * 20, 4), np.uint8); A[..., 3] = 255
for i in range(140):
    f = f'{DK}/{8 + i // 5}_{i % 5}'; y, x = i // 20 * CH, i % 20 * CW
    A[y:y + CH, x:x + CW, :3] = np.asarray(Image.open(f + '.jpg').convert('RGB').resize((CW, CH), Image.LANCZOS)); A[y:y + CH, x:x + CW, 3] = np.maximum(np.asarray(Image.open(f + '_d.png').convert('L').resize((CW, CH), Image.NEAREST)), 1)
Image.fromarray(A).save(f'{OUT}/dukkan.png', compress_level=3)

# --- tabelalar: 4 sutun x 24 sira, her biri 512 x 85. Ad = vitrin no
AD = '''BAKIRCI=0|BAKIR EL SANATLARI=0|KUTNU KUMAŞ=7|HALI KİLİM=7|YEMENİCİ=3|TERLİKÇİ=3|DERİ ÇANTA=3|SARAÇ=7|SEDEF İŞLERİ=4|HEDİYELİK EŞYA=4|GÜMÜŞ=4|BAHARATÇI=1|KURUYEMİŞ=1|FISTIK PAZARI=1|ANTEP FISTIĞI=1|SALÇA NAR EKŞİSİ=1|KURU PATLICAN=1|AKTAR SABUNCU=5|BIÇAKÇI=6|ANAHTARCI=6|HIRDAVAT=6|ANTEP BAKLAVASI=2|KATMERCİ=2|KÜNEFE=2|TATLICI=2|ŞEKERCİ=2|KUYUMCU=18|SARRAF=18|MENENGİÇ KAHVESİ=13|KAHVEHANE=13|ÇAY OCAĞI=13|TERZİ=10
MARKET=8|BAKKAL=8|ŞARKÜTERİ=8|BÜFE=8|TEKEL SU=8|MANAV=9|MEYVE SUYU=9|GİYİM=10|TUHAFİYE=10|KUMAŞÇI=10|GELİNLİK=10|SPOR GİYİM=10|ECZANE=11|KOZMETİK=22|OPTİK=22|KEBAP SALONU=12|BEYRAN SALONU=12|LAHMACUN PİDE=12|CİĞERCİ=12|DÖNER=12|LOKANTA=12|ÇORBACI=12|NOHUT DÜRÜM=12|YUVALAMA EVİ=12|PİDECİ=12|KAHVALTI SALONU=12|KIRAATHANE=13|CAFE=13|TELEFON TAMİR=14|BİLGİSAYAR=23|ELEKTRİK=23|BEYAZ EŞYA=23
FOTOĞRAF=14|SAAT TAMİR=14|MOBİLYA=15|PERDE=15|ÇEYİZ=24|ZÜCCACİYE=24|HALI YIKAMA=15|EKMEK FIRINI=16|PASTANE=16|SİMİTÇİ=16|DONDURMA=16|UNLU MAMULLER=16|EMLAK=17|SİGORTA=17|DİŞ HEKİMİ=17|AVUKATLIK=17|MUHASEBE=17|VETERİNER=17|MATBAA=17|BERBER=20|KUAFÖR=20|SÜRÜCÜ KURSU=17|KIRTASİYE=21|OYUNCAK=21|NALBUR=19|LASTİKÇİ=19|BİSİKLETÇİ=19|OTO YEDEK PARÇA=19|OTO ELEKTRİK=19|CAM AYNA=19|SU TESİSATI=19|BOYA BADANA=19'''.replace('\n', '|').split('|')
assert len(AD) == 96, len(AD); ALT = ['Toptan & Perakende', 'Hizmetinizde', 'Kalite ve güven', '1987\'den beri', 'Merkez Şube', 'Gaziantep', 'Usta elinden', 'Uygun fiyat', 'Paket servis', 'Açık']
PAL = [((186, 24, 30), (255, 255, 255)), ((240, 190, 28), (150, 18, 20)), ((18, 84, 52), (255, 236, 160)), ((22, 62, 132), (255, 255, 255)), ((244, 243, 238), (176, 22, 28)), ((26, 27, 30), (246, 204, 84)), ((92, 50, 26), (252, 230, 184)), ((12, 118, 134), (255, 255, 255)), ((244, 243, 238), (22, 66, 140)), ((212, 92, 24), (255, 255, 255)), ((104, 18, 42), (246, 222, 170)), ((244, 243, 238), (18, 100, 60)), ((40, 44, 50), (255, 255, 255)), ((60, 64, 70), (240, 120, 40))]; AHS = [((86, 50, 28), (250, 226, 176)), ((112, 70, 38), (255, 240, 206)), ((70, 40, 24), (232, 196, 120)), ((30, 28, 26), (232, 196, 120)), ((60, 74, 58), (244, 230, 190))]
FN = [f for f in ('arialbd', 'impact', 'georgiab', 'trebucbd', 'verdanab', 'timesbd', 'seguisb', 'ariblk', 'framd', 'cambriab', 'constanb', 'bahnschrift') if os.path.exists(f'C:/Windows/Fonts/{f}.ttf')]; r = np.random.default_rng(50); at = Image.new('RGB', (2048, 2048), (60, 60, 60)); tw, th = 1024, 170; ks = []
for i, a in enumerate(AD):
    ad, k = a.split('='); ks.append(int(k)); eski = i < 32 and r.random() < .7; bg, fg = (AHS if eski else PAL)[r.integers(len(AHS if eski else PAL))]; im = Image.new('RGB', (tw, th), bg); d = ImageDraw.Draw(im)
    for y in range(th): d.line((0, y, tw, y), fill=kar(bg, (255, 255, 255) if y < th * .5 else (0, 0, 0), abs(y / th - .5) * (.22 if not eski else .30)))
    if eski:
        for _ in range(60): y = r.integers(0, th); d.line((0, y, tw, y + r.integers(-4, 5)), fill=kar(bg, (0, 0, 0), r.uniform(.05, .22)), width=int(r.integers(1, 3)))
    st = r.integers(6); x0, x1 = 26, tw - 26; al = r.random() < .45
    if st == 1: d.rectangle((9, 9, tw - 10, th - 10), outline=fg, width=5)
    elif st == 2: d.rectangle((0, th - 20, tw, th), fill=fg)
    elif st in (3, 4): x0 = 176; d.rectangle((0, 0, 150, th), fill=fg); d.ellipse((30, 40, 120, 130), fill=bg); d.ellipse((46, 56, 104, 114), outline=fg, width=6)
    elif st == 5: d.rectangle((0, 0, tw, 12), fill=fg); d.rectangle((0, th - 12, tw, th), fill=fg)
    fs = 124; fn = f'C:/Windows/Fonts/{FN[r.integers(len(FN))]}.ttf'
    while True:
        f = ImageFont.truetype(fn, fs); b = d.textbbox((0, 0), ad, font=f)
        if b[2] - b[0] < x1 - x0 and b[3] - b[1] < th - (78 if al else 50): break
        fs -= 3
    x = x0 + (x1 - x0 - (b[2] - b[0])) / 2 - b[0]; y = (th - (34 if al else 0) - (b[3] - b[1])) / 2 - b[1]; d.text((x + 4, y + 5), ad, font=f, fill=kar(bg, (0, 0, 0), .5)); d.text((x, y), ad, font=f, fill=fg)
    if al: g = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 29); s = ALT[r.integers(len(ALT))]; q = d.textlength(s, font=g); d.text((x0 + (x1 - x0 - q) / 2, th - 46), s, font=g, fill=kar(fg, bg, .15))
    d.rectangle((0, 0, tw - 1, th - 1), outline=kar(bg, (0, 0, 0), .45), width=5); at.paste(im.resize((512, 85), Image.LANCZOS), ((i % 4) * 512, (i // 4) * 85))
at.save(f'{OUT}/tabela.png', compress_level=4); json.dump(ks, open(f'{OUT}/tabela.json', 'w')); print('vitrin', len(V), 'tabela', len(AD))
