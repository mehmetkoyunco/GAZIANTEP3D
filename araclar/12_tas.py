# Wikimedia fotograflarindan Kale'nin gercek tas, toprak ve kaya dokulari (kaynaklar: indirilen/foto/KAYNAKLAR.txt).
#   python -I -X utf8 araclar/12_tas.py <cikis klasoru> [onizleme klasoru]
# Cikis: kale_renk.png (4x4 karo, her karo 1024; alfa = purtukluluk) ve kale_kabart.png (normal x, y; b = yukseklik)
import os, sys, time; sys.path.insert(0, 'araclar')
from duzle import *
from tas_ortak import *
CIK = sys.argv[1]; ON = sys.argv[2] if len(sys.argv) > 2 else None; N = 1024; t0 = time.time(); K = {}
SIRA = ['galeri', 'burc', 'duvar', 'karma', 'yamac', 'kaya', 'toprak', 'kuru_ot', 'b_on', 'a_on', 'a_yan', 't1_on', 'cakil', 'tahta', 't1_yan', 'cami']


def dort(foto, p, en, boy, ppm, pay=0.):
    q = np.array([[pay, pay], [pay + en, pay], [pay + en, pay + boy], [pay, pay + boy]], np.float32) * ppm
    return cv2.warpPerspective(oku(foto), cv2.getPerspectiveTransform(np.array(p, np.float32), q), (int((en + 2 * pay) * ppm), int((boy + 2 * pay) * ppm)), flags=cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REPLICATE).astype(np.float32)


def cami():                      # Kurtulus Camii'nin krem rengi kesme tasi (foto 05, cami_tas.py). Sira 29.85 cm; 18 sira = 5.373 m
    from cami_tas import orgu
    d, z, _, S = orgu(N); g = gri(d * 150); z = bulanik(z, 1.1); h = (g - bulanik(g, 4)) * (1 - np.clip(z * 1.5, 0, 1)); h = h / h.std() * .75 - z * 3.; koy('cami', renk(d * 150, (209, 198, 176), 1.35, 1.), (h - h.mean()) / h.std(), .26, .86)


def alan(b, *p):
    w = np.zeros(b, np.uint8); cv2.fillPoly(w, [np.array(p, np.int32)], 1); return w > 0


def renk(im, hedef, doyma=1., kontrast=1.):
    """ortalama rengi hedefe tasir, tas tas farklari korur"""
    o = im.reshape(-1, 3).mean(0); r = (im / o - 1) * kontrast + 1; g = gri(r)[..., None]; r = g + (r - g) * doyma; return np.clip(r * np.array(hedef, np.float32), 0, 255)


def koy(ad, im, h, guc, purtuk=.9, isik=None, soldur=0.):
    """im: N x N renk, h: kabartma (sapma 1), isik: fotograftaki isigin yonu; soldur: golgenin renkten alinacak payi"""
    n = normal(h, guc)
    if soldur and isik: s = n[..., 0] * isik[0] + n[..., 1] * isik[1]; s = s / (s.std() + 1e-6); g = gri(im); g0 = bulanik(g, 40); k = (((g / g0 - 1) * s).mean()); im = im / np.maximum(1 + soldur * k * s, .4)[..., None]
    K[ad] = (np.clip(im, 0, 255), np.broadcast_to(np.float32(purtuk), im.shape[:2]), n, (h - h.min()) / (h.max() - h.min())); print(f'{ad:8s} {time.time()-t0:5.1f} s', flush=True)


if len(sys.argv) > 3 and sys.argv[3] == 'cami':          # yalniz bu katman yenilenir
    cami(); c, p, n, h = K['cami']; oku_ = lambda a: cv2.imdecode(np.fromfile(f'{CIK}/{a}.png', np.uint8), cv2.IMREAD_UNCHANGED); R, Z = oku_('kale_renk'), oku_('kale_kabart'); w = np.s_[3 * N:, 3 * N:]
    R[w] = np.dstack([c[..., ::-1], p * 255]).clip(0, 255); Z[w] = np.dstack([h * 255, (n[..., 1] * .5 + .5) * 255, (n[..., 0] * .5 + .5) * 255]).clip(0, 255)
    for a, q in (('kale_renk', R), ('kale_kabart', Z)): cv2.imencode('.png', q, [cv2.IMWRITE_PNG_COMPRESSION, 4])[1].tofile(f'{CIK}/{a}.png')
    print('yalniz cami', R.shape, Z.shape, round(time.time() - t0, 1), 's'); sys.exit()


# --- burc: kabartmali eski kesme tas (B burcu, foto 38)
b = dort('kale/38', [(353, 575), (1582, 635), (1617, 1890), (348, 1890)], 7.13, 7.7, 140, .2); m = np.ones(b.shape[:2], bool); m[:52] = 0; m[:, :46] = 0; m[:, 1012:] = 0
for x0, y0, x1, y1 in ((398, 130, 648, 730), (75, 0, 300, 262), (690, 95, 905, 262), (180, 470, 275, 585), (780, 480, 880, 592), (488, 950, 585, 1134), (450, 20, 565, 104), (610, 1040, 1054, 1134), (230, 1110, 300, 1134)): m[y0:y1, x0:x1] = 0
b = isik_duz(b, m, 90); A38 = sira_bul(b, m, 53, 'kaba', .04); S = seritler(b, m, *A38, 57); d = sirali_doku(S, 18, N, 38); h = golgeden_yukseklik(gri(d), .5, .86); BURC = d
koy('burc', renk(d, (198, 186, 168), 1.25, .92), h, .62, .93, (.5, .86), .45)

# --- yeni duvar ve karisik onarim duvari (foto 44, sag ve sol duvar)
im = oku('kale/44'); k = Kamera(im.shape, 70 / 35.9 * 2880, [(521.4, 875.8, 321.6, 2004.9), (1284, 641.6, 1213.5, 1854), (1523.6, 974.7, 1499.7, 1786.4)])
z1 = lambda *p: [1480 + .4889 * v if i % 2 == 0 else 900 + .4889 * v for i, v in enumerate(p)]; z3 = lambda *p: [.5333 * v if i % 2 == 0 else 1220 + .5333 * v for i, v in enumerate(p)]
h2, _ = k.yon([z1(90, 238, 835, 140), z1(62, 1510, 850, 1462), z1(75, 655, 900, 560)]); p = yerini_bul(k, h2, 34.4, 1521, 973); q = yerini_bul(k, h2, 34.4, 1510, 1794); s, _ = duzlem(im, k, h2, 34.4, p[0] - .3, p[0] + 4, q[1] - .3, p[1] + .6, 140); s = s.astype(np.float32)
ms = alan(s.shape[:2], (50, 95), (505, 88), (478, 1190), (52, 1212)); As = sira_bul(s, ms, 56, 'duz', .03); s = isik_duz(s, ms, 120); S1 = seritler(s, ms, *As, 57)
h4, _ = k.yon([z3(0, 385, 860, 40), z3(20, 1640, 560, 1545), z3(0, 1000, 740, 715)]); p = yerini_bul(k, h4, 26.3, 440, 1250); q = yerini_bul(k, h4, 26.3, 300, 2090); o = yerini_bul(k, h4, 26.3, 5, 1430); l, _ = duzlem(im, k, h4, 26.3, o[0] - .2, p[0] + .6, q[1] - .3, p[1] + .6, 130); l = l.astype(np.float32)
ml = alan(l.shape[:2], (28, 108), (655, 86), (632, 1100), (275, 1112)); ml[415:650, 538:572] = 0; a, bb, L = sira_bul(l, ml, 52, 'duz', .03); l = isik_duz(l, ml, 120); l *= (s[ms].mean(0) / l[ml].mean(0)); ust = [y for y in L if y < 640]; alt = [y for y in L if y > 600]
S2 = seritler(l, ml, a, bb, ust, 57); S3 = seritler(l, ml, a, bb, alt, 57); iy = [i for i, y in enumerate(As[2]) if y > 860][0]; S4 = seritler(s, ms, As[0], As[1], As[2][iy:], 57)
d = sirali_doku(S1[:iy] + S2[3:9], 18, N, 44); DUV = d; h = golgeden_yukseklik(gri(d), .25, .97, .02, 6); koy('duvar', renk(d, (214, 197, 172), 1.0, 1.05), h, .38, .9, (.25, .97), .3)
d = sirali_doku(S3 + S4 + S2[-3:], 18, N, 45); h = golgeden_yukseklik(gri(d), .25, .97, .02, 6); koy('karma', renk(d, (206, 189, 163), 1.0, 1.1), h, .42, .92, (.25, .97), .3)

# --- sokak hizasindaki kusak duvari (foto 42)
im = oku('kale/42'); k = Kamera(im.shape, 20 / 35.9 * 1920, [(1591, 909.5, 1604.7, 1037.8), (986, 707, 982.6, 1058)]); hh, _ = k.yon([(990, 746, 1880, 712), (990, 935, 1852, 985)]); o = yerini_bul(k, hh, 6.55, 960, 900); u = yerini_bul(k, hh, 6.55, 1915, 900)
g, _ = duzlem(im, k, hh, 6.55, o[0], u[0], -1.8, 1.4, 160); g = g.astype(np.float32); w = g.shape[1] / 747; m = alan(g.shape[:2], *[(x * w, (y - 570) * w) for x, y in ((30, 616), (744, 618), (722, 1010), (30, 1003))]); m[int((792 - 570) * w):int((905 - 570) * w), int(544 * w):int(578 * w)] = 0
A = sira_bul(g, m, 50, 'kaba', .02); g = isik_duz(g, m, 100); d = sirali_doku(seritler(g, m, *A, 49), 21, N, 42); h = golgeden_yukseklik(gri(d), .35, .94, .012, 4); koy('galeri', renk(d, (206, 184, 160), .9, 1.05), h, .55, .92, (.35, .94), .4)

# --- yamac kaplamasi: duz kesme levhalar; renk ve paslari foto 44'teki yamactan
d = sirali_doku(S1[1:] + S2[3:8], 18, N, 46); r = np.random.default_rng(3); leke = bulanik(np.tile(r.random((64, 64)).astype(np.float32), (1, 1)), .1); leke = cv2.resize(np.pad(leke, 2, mode='wrap'), (N + 64, N + 64), interpolation=cv2.INTER_CUBIC)[32:-32, 32:-32]; leke = np.clip((bulanik(leke, 5) - .8) * 6, 0, 1)
d = renk(d, (218, 197, 172), .9, 1.15); g = gri(d) / 197; d = d * (1 - leke[..., None] * np.clip(1.25 - g, 0, .5)[..., None] * np.array([.35, .8, 1.25])); h = golgeden_yukseklik(gri(d), .25, .97, .02, 6); koy('yamac', d, h, .4, .9)


# --- zemin duzlemi: kamera 1.65 m yukseklikte
def zemin(foto, f, ufuk, x0, x1, z0, z1, ppm):
    im = oku(foto); cx, cy = im.shape[1] / 2, im.shape[0] / 2; p = math.atan((cy - ufuk) / f); X, Z = np.meshgrid(np.arange(int((x1 - x0) * ppm)) / ppm + x0, z1 - np.arange(int((z1 - z0) * ppm)) / ppm); H = 1.65
    d = Z * math.cos(p) + H * math.sin(p); u = cx + f * X / d; v = cy + f * (H * math.cos(p) - Z * math.sin(p)) / d; return cv2.remap(im, u.astype(np.float32), v.astype(np.float32), cv2.INTER_CUBIC).astype(np.float32), (u > 2) & (u < im.shape[1] - 3) & (v > 2) & (v < im.shape[0] - 3)


g, m = zemin('kale/10', 1497, 392, -2.4, 2.4, 2.75, 6.2, 190); g = isik_duz(g, m, 90, .25); d = yorgan(g, m, N, 176, 48, 10); h = golgeden_yukseklik(gri(d), .5, .6, .05, 8); koy('kuru_ot', renk(d, (162, 142, 108), 1.15, 1.), h, .5, .97)
im = oku('kale/44')[2200:2580, 0:700].astype(np.float32); im = cv2.resize(im, (1000, 900), interpolation=cv2.INTER_CUBIC); m = alan(im.shape[:2], (0, 330), (0, 899), (330, 780), (760, 600), (999, 500), (999, 60), (640, 130), (330, 230)); im = isik_duz(im, m, 90, .25); d = yorgan(im, m, N, 176, 48, 11); h = golgeden_yukseklik(gri(d), .4, .8, .04, 6); koy('toprak', renk(d, (158, 128, 102), 1., .95), h, .6, .97)
im = oku('kale/44')[2150:2330, 200:1000].astype(np.float32); im = cv2.resize(im, (1200, 420), interpolation=cv2.INTER_CUBIC); m = alan(im.shape[:2], (0, 180), (0, 330), (500, 240), (1199, 150), (1199, 20), (600, 60)); im = isik_duz(im, m, 70, .25); d = yorgan(im, m, N, 96, 32, 12, 120); h = golgeden_yukseklik(gri(d), .4, .8, .04, 6); koy('cakil', renk(d, (184, 166, 142), 1., .95), h, .6, .97)
im = oku('kale/33')[660:1180, 960:1860].astype(np.float32); im = cv2.resize(im, (1260, 728), interpolation=cv2.INTER_CUBIC); m = np.ones(im.shape[:2], bool); im = isik_duz(im, m, 130, .4); d = yorgan(im, m, N, 336, 80, 13); h = golgeden_yukseklik(gri(d), .1, .95, .03, 4); koy('kaya', renk(d, (178, 158, 128), 1.1, 1.05), h, .8, .95)

# --- burclarin gercek yuzleri: her biri kendi karosuna oturur
def yuz(ad, im, hedef, isik, guc=.42, soldur=.35, gokyuzu=True):
    im = cv2.resize(np.clip(im, 0, 255).astype(np.uint8), (N, N), interpolation=cv2.INTER_CUBIC); f = im.astype(np.float32); gok = cv2.dilate(((f[..., 2] > f[..., 0] * 1.18) & (f[..., 2] > 60) & gokyuzu).astype(np.uint8), np.ones((7, 7)))      # arkada gorunen gokyuzu
    ic = gok.copy(); ic[:90] = 0; ic[:, :60] = 0; ic[:, -60:] = 0; im[ic > 0] = (34, 31, 28); im = cv2.inpaint(im, gok - ic, 5, cv2.INPAINT_TELEA); im = im.astype(np.float32); m = gri(im) > 60; im = isik_duz(im, m, 260, .35); o = np.median(im[m], 0); im = np.clip(((im / o - 1) * np.where(im < o, .92, .7) + 1) * np.array(hedef, np.float32), 0, 236)
    g = np.maximum(gri(im), 70); h = golgeden_yukseklik(g, *isik, .02, 5) if isik else (lambda v: v / v.std())(np.clip(g - bulanik(g, 26), -40, 40)); koy(ad, im, h, guc, .93, isik or None, soldur if isik else 0)


# B: ust kismi 38'den (yakin), alt siralari 44'ten
b = dort('kale/38', [(353, 575), (1582, 635), (1617, 1890), (348, 1890)], 7.13, 7.7, 140, .2); a = dort('kale/44', [(521, 873), (1289, 640), (1206, 1872), (311, 2026)], 7.13, 11.4, 110, .3)
im = oku('kale/44'); k = Kamera(im.shape, 70 / 35.9 * 2880, [(521.4, 875.8, 321.6, 2004.9), (1284, 641.6, 1213.5, 1854), (1523.6, 974.7, 1499.7, 1786.4)]); z2 = lambda *p: [280 + 1.0407 * v if i % 2 == 0 else 600 + 1.0407 * v for i, v in enumerate(p)]
hb, _ = k.yon([z2(232, 265, 960, 40), z2(110, 1180, 885, 1010), z2(165, 755, 925, 600)]); a, _ = duzlem(im, k, hb, 29.1, -21.04 - 1.2, -13.91 + .6, 21.46 - 1.6, 33.36 + .5, 110)
yatik = lambda y: A38[0] + A38[1] * y; duz = lambda x, y: (x, (y - x * A38[0]) / (1 + x * A38[1])); Yd, Xd = np.mgrid[0:b.shape[0], 0:b.shape[1]].astype(np.float32); b = cv2.remap(b, Xd, (Yd + Xd * yatik(Yd)).astype(np.float32), cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REPLICATE)      # siralar tam yatay olsun
Hm, _ = cv2.findHomography(np.array([(133, 80), (917, 52), (450, 688), (613, 685), (505, 395), (593, 393), (597, 628), (292, 520), (762, 512), (513, 915), (133, 1195), (905, 1195)], np.float32), np.array([duz(*p) for p in ((36, 33), (1027, 32), (423, 716), (636, 716), (462, 377), (574, 377), (576, 640), (228, 525), (829, 538), (518, 965))] + [(36, 1342), (1027, 1342)], np.float32), 0)
W, H = 1054, 33 + 1500; a = cv2.warpPerspective(a, Hm, (W, H), flags=cv2.INTER_LANCZOS4).astype(np.float32); B = np.zeros((H, W, 3), np.float32); B[:len(b)] = b[:H]; f = np.zeros((H, W), np.float32); f[:1020] = 1; f[1000:, 600:] = 0; f[985:, 480:560] = 0; f = bulanik(f, 9)[..., None]
ort = slice(740, 1000); o1, o2 = B[ort, 60:1000].reshape(-1, 3), a[ort, 60:1000].reshape(-1, 3); a = (a - o2.mean(0)) / o2.std(0) * o1.std(0) + o1.mean(0); B = B * f + a * (1 - f); yuz('b_on', B[33:33 + 1500, 36:1026], (198, 186, 168), (.5, .86))
# A ve T1'in guney yuzu: foto 50
im = oku('kale/50'); T = lambda *p: [100 + .52727 * v if i % 2 == 0 else 440 + .52727 * v for i, v in enumerate(p)]; Az = lambda *p: [1000 + .58182 * v if i % 2 == 0 else 190 + .58182 * v for i, v in enumerate(p)]
k = Kamera(im.shape, 105 / 35.9 * 1920, [T(597, 55, 523, 1360), T(996, 375, 962, 1225), Az(523, 42, 519, 1370), Az(858, 68, 887, 1150), Az(98, 330, 75, 1310)])
def yuz50(aci, x0, x1, u, boy):
    h = math.cos(math.radians(aci)) * k.sag + math.sin(math.radians(aci)) * k.ileri; a0, b0 = yerini_bul(k, h, 100, *x0); a1, b1 = yerini_bul(k, h, 100, *x1); t = yerini_bul(k, h, 100, *u)[1]; return duzlem(im, k, h, 100, a0, a1, t - boy, t, 100)[0]
yuz('a_on', yuz50(10.3, Az(524, 700), Az(868, 700), Az(690, 56), 15.05), (198, 186, 168), (-.6, .7)); yuz('a_yan', yuz50(-24.8, Az(200, 700), Az(521, 700), Az(360, 72), 15.65), (198, 186, 168), (-.7, .7))
r = yuz50(32.7, T(562, 700), T(1010, 700), T(800, 112), 1.); print('T1 guney', r.shape); hh = math.cos(math.radians(32.7)) * k.sag + math.sin(math.radians(32.7)) * k.ileri; u0, u1 = [yerini_bul(k, hh, 100, *T(*p)) for p in ((597, 55), (523, 1360))]; yuz('t1_yan', yuz50(32.7, T(562, 700), T(976, 700), T(800, 112), (u0[1] - u1[1]) * .86), (198, 186, 168), (-.8, .5))
yuz('t1_on', dort('kale/39', [(1196, 768), (1455, 556), (1450, 1622), (1187, 1750)], 8.47, 11., 110), (198, 186, 168), None, .3, gokyuzu=False)

# --- yuruyus yolunun ahsap doseme tahtalari (cizim): 2 m, 14 tahta
r = np.random.default_rng(5); y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N; t = np.floor(y * 14).astype(int); u = (y * 14) % 1; p = np.clip(np.minimum(u, 1 - u) / .05, 0, 1); g = cv2.GaussianBlur(np.tile(r.standard_normal((N, 64)).astype(np.float32), (1, 1)), (0, 0), sigmaX=6, sigmaY=.8); g = cv2.resize(np.hstack([g, g[:, ::-1]]), (N, N)); g /= g.std(); c = (np.array((122, 96, 74)) * (.82 + r.random((14, 1)) * .36))[t % 14]
koy('tahta', (c + g[..., None] * 9) * (.3 + .7 * p[..., None]), p * 3 + g * .3, .6, .85)

cami()
R = np.zeros((4 * N, 4 * N, 4), np.uint8); Z = np.full((4 * N, 4 * N, 3), 128, np.uint8)
for ad, (c, p, n, h) in K.items():
    i = SIRA.index(ad); y, x = i // 4 * N, i % 4 * N; R[y:y + N, x:x + N, :3] = c; R[y:y + N, x:x + N, 3] = p * 255; Z[y:y + N, x:x + N, 0] = (n[..., 0] * .5 + .5) * 255; Z[y:y + N, x:x + N, 1] = (n[..., 1] * .5 + .5) * 255; Z[y:y + N, x:x + N, 2] = h * 255
for ad, a in (('kale_renk', R), ('kale_kabart', Z)):
    cv2.imencode('.png', a[..., [2, 1, 0, 3]] if a.shape[2] == 4 else a[..., ::-1], [cv2.IMWRITE_PNG_COMPRESSION, 4])[1].tofile(f'{CIK}/{ad}.png')
    if not os.path.exists(f'{CIK}/{ad}.png.import'): open(f'{CIK}/{ad}.png.import', 'w').write('[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=true\ncompress/lossy_quality=0.7\ncompress/hdr_compression=1\ncompress/channel_pack=0\nmipmaps/generate=true\nmipmaps/limit=-1\nslices/horizontal=4\nslices/vertical=4\n')
if ON: cv2.imencode('.jpg', cv2.resize(R[..., 2::-1], (2048, 2048), interpolation=cv2.INTER_AREA))[1].tofile(ON + '/tas1.jpg'); cv2.imencode('.jpg', cv2.resize(Z[..., ::-1], (2048, 2048), interpolation=cv2.INTER_AREA))[1].tofile(ON + '/tas2.jpg')
print('toplam', round(time.time() - t0, 1), 's')
