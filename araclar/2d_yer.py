# Yere cizilenler: rogar kapaklari, yagmur izgarasi, seritteki oklar, YAVAS yazisi, yag ve su lekeleri -> yer.png (4x4 kare, her biri 256 piksel)
#   python 2d_yer.py <cikis klasoru>
import sys
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont
OUT = sys.argv[1]; K = 1024; S = K // 4; PAY = 7
r = np.random.default_rng(11)


def gur(n, beta, lo, hi, seed):
    q = np.random.default_rng(seed); F = np.fft.rfft2(q.standard_normal((n, n))); f = np.hypot(np.fft.rfftfreq(n)[None] * n, np.fft.fftfreq(n)[:, None] * n); f[0, 0] = 1; A = f ** -beta; A[(f < lo) | (f > hi)] = 0
    v = np.fft.irfft2(F * A, s=(n, n)); return (v / v.std()).astype(np.float32)


y, x = np.mgrid[0:S, 0:S].astype(np.float32); u, v = (x + .5) / S * 2 - 1, (y + .5) / S * 2 - 1; d = np.hypot(u, v); G1, G2 = gur(S, 1, 2, 60, 1), gur(S, .4, 20, 120, 2)
s01 = lambda a, b, t: np.clip((t - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((t - a) / (b - a), 0, 1))
def yazi(m, met, yer, boy, aci=0, font='bahnschrift.ttf'):
    f = ImageFont.truetype(f'C:/Windows/Fonts/{font}', boy); im = Image.new('L', (S, S)); d_ = ImageDraw.Draw(im); d_.text(yer, met, 255, f, anchor='mm'); return np.maximum(m, np.asarray(im, np.float32) / 255)


def isikli(h, taban):                                                   # kabartmaya sol ustten hafif isik
    h = cv2.GaussianBlur(h, (0, 0), .9); gx, gy = cv2.Sobel(h, cv2.CV_32F, 1, 0) / 8, cv2.Sobel(h, cv2.CV_32F, 0, 1) / 8; return np.clip(taban * (1 + (gx * .9 + gy * 1.1) * 2.2 + (h - .5) * .30), 0, 255)


def kapak(yuvarlak, met, seed):
    g = gur(S, 1, 2, 50, seed); r0 = d if yuvarlak else np.maximum(np.abs(u), np.abs(v)) * 1.02
    des = ((np.abs(np.sin(u * 15 + v * 15)) > .62) ^ (np.abs(np.sin(u * 15 - v * 15)) > .62)).astype(np.float32) if yuvarlak else ((np.sin(u * 26) * np.sin(v * 26)) > .25).astype(np.float32)
    bant = (np.abs(v) < .21) & (np.abs(u) < .62); h = des * (r0 < .60) * ~bant; h = np.maximum(h, ((r0 > .64) & (r0 < .70)).astype(np.float32)); h = np.maximum(h, yazi(np.zeros((S, S), np.float32), met, (S / 2, S / 2 + 2), 46 if len(met) < 7 else 27) * .95)
    dem = isikli(h, 92 + 9 * g); pas = s01(.3, 1.6, g)[..., None] * .30; c = dem[..., None] * np.float32([1.0, .97, .93]); c = c * (1 - pas) + np.float32([112, 82, 58]) * pas
    bos = s01(.73, .745, r0) * s01(.785, .77, r0); cer = s01(.775, .79, r0); bet = (138 + 12 * G2 + 10 * G1)[..., None] * np.float32([1.0, .98, .94]); c = c * (1 - cer[..., None]) + bet * cer[..., None]; c *= 1 - .82 * bos[..., None]
    a = s01(.985, .93 - .02, r0 + .018 * G1); return c, a


H = {}
H[0] = kapak(True, 'GASKİ', 3); H[1] = kapak(True, 'KANAL', 4); H[15] = kapak(False, 'ELEKTRİK', 5)
# yagmur izgarasi
ce = np.maximum(np.abs(u), np.abs(v)); ck = (np.abs(((v + 1) * 5.5) % 1 - .5) < .27) & (np.abs(u) < .66) & (np.abs(v) < .84) & (np.abs(u) > .05); c = (98 + 10 * G1)[..., None] * np.float32([1, .96, .9]); c = np.where(ck[..., None], np.float32([12, 11, 10]), c)
kn = cv2.GaussianBlur(ck.astype(np.float32), (0, 0), 2); gy = cv2.Sobel(kn, cv2.CV_32F, 0, 1); c = np.clip(c * (1 + np.where(ck, 0, gy)[..., None] * .22), 0, 255); cr = s01(.84, .86, np.abs(u))[..., None]; c = c * (1 - cr) + (132 + 12 * G2)[..., None] * cr
H[2] = (c, s01(.99, .955, ce + .008 * G1))
# boya: kenarlari asinmis, icinde tas aralari gorunen termoplastik
def boya(m, seed):
    g = gur(S, .7, 6, 110, seed); m = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 1.0); a = np.clip((m - .5) * 5 + .5, 0, 1) * (1 - .85 * s01(.7, 1.5, g)); return np.full((S, S, 3), 214, np.float32) * np.float32([1, .985, .94]) + 6 * g[..., None], a


def cok(*P):
    im = Image.new('L', (S * 4, S * 4)); d_ = ImageDraw.Draw(im)
    for p in P: d_.polygon([((a + 1) / 2 * S * 4, (b + 1) / 2 * S * 4) for a, b in p], 255)
    return np.asarray(im.resize((S, S), Image.BOX), np.float32) / 255


im = Image.new('L', (900, 300)); ImageDraw.Draw(im).text((450, 168), 'YAVAŞ', 255, ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 230), anchor='mm'); q = np.asarray(im); k = np.nonzero(q.any(0))[0], np.nonzero(q.any(1))[0]; q = Image.fromarray(q[k[1][0]:k[1][-1] + 1, k[0][0]:k[0][-1] + 1]).resize((S - 24, S - 20), Image.LANCZOS)
m = np.zeros((S, S), np.float32); m[10:S - 10, 12:S - 12] = np.asarray(q, np.float32) / 255; H[3] = boya(m, 20)
duz = [[(-.13, .96), (.13, .96), (.13, -.25), (-.13, -.25)], [(-.46, -.25), (.46, -.25), (0, -.96)]]; sag = [[(.10, .42), (.10, .20), (.50, -.10), (.50, .12)], [(.44, -.36), (.44, .36), (.96, -.06)]]
H[4] = boya(cok(*duz), 21); H[7] = boya(cok(*duz, *sag), 22); H[9] = boya(cok(*duz, *[[(-a, b) for a, b in p] for p in sag]), 23)
# 11 yalniz sola, 12 yalniz saga, 13 sola ve saga, 14 her yone
tek = [[(-.26, .96), (0, .96), (0, .06), (-.26, .30)], [(-.26, .30), (0, .06), (.42, -.28), (.42, .02)], [(.36, -.60), (.36, .34), (.96, -.13)]]; ay = lambda L: [[(-a, b) for a, b in p] for p in L]
H[12] = boya(cok(*tek), 24); H[11] = boya(cok(*ay(tek)), 25); H[13] = boya(cok([(-.13, .96), (.13, .96), (.13, .10), (-.13, .10)], *sag, *ay(sag)), 26); H[14] = boya(cok(*duz, *sag, *ay(sag)), 27)
# lekeler: 8 yag, 10 su ve toz, 5 yama dikdortgeni, 6 lastik izi
for no, sd, ren in ((8, 31, (20, 18, 17)), (10, 32, (54, 50, 45))):
    g = gur(S, 1.5, 2, 40, sd); a = s01(.95, .15, d + .20 * g) * (.62 if no == 8 else .42) * (1 - .35 * s01(0, 1.5, gur(S, .6, 10, 90, sd + 5))); H[no] = (np.full((S, S, 3), ren, np.float32), a)
a = (np.exp(-((np.abs(u) - .62) / .17) ** 2) * .5) * s01(1, .7, np.abs(v)) * (1 - .5 * s01(-.5, 1, gur(S, .6, 6, 90, 40))); H[6] = (np.full((S, S, 3), (22, 21, 21), np.float32), a)
a = s01(.93, .915, np.maximum(np.abs(u), np.abs(v)) + .006 * G2); kn = s01(.86, .90, np.maximum(np.abs(u), np.abs(v))); H[5] = ((66 + 9 * G2 + 5 * G1)[..., None] * np.float32([1, 1, 1.02]) * (1 - .55 * kn[..., None]), a * .92)
T = np.zeros((K, K, 4), np.uint8)
for no, (c, a) in H.items():
    kn = np.minimum(np.minimum(x, S - 1 - x), np.minimum(y, S - 1 - y)); a = np.where(kn < PAY - 4, 0, a); ort = (c * a[..., None]).sum((0, 1)) / max(a.sum(), 1); c = np.where(a[..., None] > .02, c, ort); j, i = divmod(no, 4)
    T[j * S:j * S + S, i * S:i * S + S] = np.dstack([np.clip(c, 0, 255), np.clip(a, 0, 1) * 255]).astype(np.uint8)
Image.fromarray(T, 'RGBA').save(f'{OUT}/yer.png', compress_level=6); print('yer.png', T.shape)
zem = Image.new('RGBA', (K, K), (92, 91, 88, 255)); zem.alpha_composite(Image.fromarray(T, 'RGBA')); zem.convert('RGB').save(f'{OUT}/../../goruntu/_yer.jpg', quality=90)
