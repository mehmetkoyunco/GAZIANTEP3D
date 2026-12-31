# Hanlarin ve Bakircilar Carsisi'nin dokulari. Tas, kilim, mermer, kuru biber, fistik: Wikimedia fotograflarindan (indirilen/foto*/KAYNAKLAR.txt); ahsap, bakir oymasi, cuval, hasir, yazilar: cizim.
#   python -I -X utf8 araclar/17_han_doku.py yap <katman ...>            -> veri/han_doku/<katman>.npy
#   python -I -X utf8 araclar/17_han_doku.py topla <oyun/doku> [onizleme.jpg]   -> han_renk.png (rgb + puruz), han_kabart.png (normal xy, yukseklik)
import os, sys, time, math; sys.path.insert(0, 'araclar')
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from tas_ortak import *
from han_kat import HKAT, HSIRA
N = 1024; AR = 'veri/han_doku'; os.makedirs(AR, exist_ok=True); H_, F_, S_ = 'indirilen/foto_han/', 'indirilen/foto/', 'indirilen/foto_sokak/'
def oku(p): return np.asarray(Image.open(p + '.jpg').convert('RGB'))
def kes(im, k): return im[k[1]:k[3], k[0]:k[2]].astype(np.float32)
def boyut(a, w, h): return cv2.resize(a.astype(np.float32), (int(w), int(h)), interpolation=cv2.INTER_AREA if w < a.shape[1] else cv2.INTER_CUBIC)
def dort(im, k, w, h): return cv2.warpPerspective(im, cv2.getPerspectiveTransform(np.float32(k), np.float32([(0, 0), (w, 0), (w, h), (0, h)])), (w, h), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE).astype(np.float32)
def renk(im, hedef, doyma=1., kontrast=1.):
    o = im.reshape(-1, 3).mean(0); r = (im / o - 1) * kontrast + 1; g = gri(r)[..., None]; r = g + (r - g) * doyma; return np.clip(r * np.array(hedef, np.float32), 0, 255)
def bz(a, s):                                  # kenarlari uyan bulaniklik
    p = int(s * 4) + 2; b = np.pad(a.astype(np.float32), [(p, p), (p, p)] + [(0, 0)] * (a.ndim - 2), mode='wrap'); return cv2.GaussianBlur(b, (0, 0), s)[p:-p, p:-p]
def gurultu(r, olc, n=N, en=None):                       # kenarlari uyan yumusak gurultu, sapma 1
    en = en or olc; k = np.fft.fftfreq(n)[:, None] * olc; m = np.fft.rfftfreq(n)[None] * en; f = np.fft.rfft2(r.standard_normal((n, n))) * np.exp(-(k * k + m * m) * 6); a = np.fft.irfft2(f, s=(n, n)); return ((a - a.mean()) / a.std()).astype(np.float32)
def yum(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def koy(ad, c, h, guc, puruz=.9):
    h = (h - h.mean()) / (h.std() + 1e-9); n = normal(h, guc); lo, hi = np.percentile(h, [.5, 99.5]); H = np.clip((h - lo) / (hi - lo), 0, 1)
    a = np.dstack([np.clip(c, 0, 255), np.clip(np.broadcast_to(np.float32(puruz), (N, N)), 0, 1) * 255, (n[..., :2] * .5 + .5) * 255, H * 255]); np.save(f'{AR}/{ad}.npy', (a + .5).clip(0, 255).astype(np.uint8)); print(f'{ad:10s} {time.time() - T0:5.1f} sn  renk {c.reshape(-1, 3).mean(0).round()}', flush=True)


def kare(im, kutular, n, P, O, tohum, olc=1., isik=.25, den=160):      # fotograftaki temiz tas parcalarindan kenarlari uyan n x n yuz
    L = [];
    for k in kutular: s = kes(im, k); s = isik_duz(s, np.ones(s.shape[:2], bool), 50, isik); L.append(boyut(s, s.shape[1] * olc, s.shape[0] * olc) if olc != 1 else s)
    o = np.mean([np.median(s.reshape(-1, 3), 0) for s in L], 0); L = [s * (.6 * o / np.median(s.reshape(-1, 3), 0) + .4) for s in L]; W = max(s.shape[1] for s in L); A = np.zeros((sum(s.shape[0] + 2 for s in L), W, 3), np.float32); M = np.zeros(A.shape[:2], bool); y = 0
    for s in L: A[y:y + s.shape[0], :s.shape[1]] = s; M[y:y + s.shape[0], :s.shape[1]] = True; y += s.shape[0] + 2
    return yorgan(A, M, n, P, O, tohum, den)


def orgu(par, sira, uz, tohum, derz=(2.6, .55, (.62, .56, .50)), kirik=2.2, ton=.05, tonr=.007, yp=None):
    """par: tas yuzleri (float rgb, kenarlari uyan kareler: her tas bir yerinden kesilir); uz: tas boyu araligi (px). -> renk (0-255), yukseklik"""
    r = np.random.default_rng(tohum); C = np.zeros((N, N, 3), np.float32); D = np.zeros((N, N), np.float32); H0 = np.zeros((N, N), np.float32); onceki = []; yp = yp or [1.] * len(par); son = []; yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
    for i in range(sira):
        y0, y1 = round(i * N / sira), round((i + 1) * N / sira); h = y1 - y0
        for _ in range(300):
            L = []
            while sum(L) < N - uz[0] * .6: L.append(r.uniform(*uz))
            L = np.array(L) * N / sum(L); x = (np.cumsum(L) + r.uniform(0, N)) % N
            if all(min(abs(a - b), N - abs(a - b)) > uz[0] * .22 for a in x for b in onceki): break
        onceki = x; x = np.sort(x)
        for a, b in zip(x, np.r_[x[1:], x[0] + N]):
            a, b = int(round(a)), int(round(b)); w = b - a; p = np.array(yp, float)
            for k in son[-3:]: p[k] *= .25
            j = int(r.choice(len(par), p=p / p.sum())); son.append(j); s = par[j]
            s = s[np.ix_((np.arange(h) + int(r.integers(s.shape[0]))) % s.shape[0], (np.arange(w) + int(r.integers(s.shape[1]))) % s.shape[1])]
            if r.random() < .5: s = s[:, ::-1]
            s = s * (1 + r.normal(0, ton)) * (1 + r.normal(0, tonr, 3) * [1, .3, -1.]); ix = np.arange(a, b) % N; C[y0:y1, ix] = s; X = np.arange(w) + .5; Y = (np.arange(h) + .5)[:, None]; D[y0:y1, ix] = np.minimum(np.minimum(X, w - X)[None], np.minimum(Y, h - Y)); H0[y0:y1, ix] = r.normal(0, .5) + (X[None] / w - .5) * r.normal(0, .35) + (Y / h - .5) * r.normal(0, .35)
    g1 = gurultu(r, 26); g2 = gurultu(r, 9); g3 = gurultu(r, 90); d = D + (g1 * .9 + g2 * .7) * kirik * .55; de, der, dr = derz; m = yum(de * .35, de * 1.5, d); kv = yum(0, de * 4., d); g = gri(C); ince = g - bz(g, 9); ince = np.clip(ince / (ince.std() + 1e-6), -3, 3)
    h = m * 2.6 + kv * .9 + H0 * .55 * m + ince * .42 * m + g2 * .10; o = C.reshape(-1, 3).mean(0); dc = np.array(dr) * o * (1 + g1[..., None] * .10); C = C * (.90 + .10 * kv[..., None]) * m[..., None] + dc * (1 - m[..., None]); C = C * (1 + g3[..., None] * .035); return C, h


def ag_ac(im, U, V, w, h, kaynak=1):               # kivrimli kumasi duzler. U: sutun sayisi+1 noktalik satirlar: V[satir] = [(x, y) ...]; her hucre esit boya acilir
    P = np.array(V, np.float32); gy, gx = P.shape[:2]; X = cv2.resize(P[..., 0], (w, h), interpolation=cv2.INTER_LINEAR); yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); u = xx / w * (gx - 1); v = yy / h * (gy - 1); i, j = np.minimum(u.astype(int), gx - 2), np.minimum(v.astype(int), gy - 2); a, b = (u - i)[..., None], (v - j)[..., None]
    q = P[j, i] * (1 - a) * (1 - b) + P[j, i + 1] * a * (1 - b) + P[j + 1, i] * (1 - a) * b + P[j + 1, i + 1] * a * b; return cv2.remap(im, q[..., 0].astype(np.float32), q[..., 1].astype(np.float32), cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE).astype(np.float32)


# ---------------------------------------------------------------- tas
def kurkcu():
    im = oku(H_ + 'kurkcu/05'); D = [kare(im, k, 384, 96, 32, 100 + i, .72) for i, k in enumerate(([(1702, 262, 1918, 440), (1702, 300, 1918, 452)], [(1694, 715, 1918, 880)]))]; B = [kare(im, k, 384, 64, 16, 110 + i, .72) for i, k in enumerate(([(1692, 480, 1796, 682), (1812, 474, 1918, 690)], [(1692, 1132, 1790, 1270), (1806, 1172, 1918, 1276)], [(1692, 928, 1786, 1086), (1812, 962, 1918, 1142)]))]
    P = [s / np.median(s.reshape(-1, 3), 0) * h for s, h in zip(D + B, ([204, 184, 152], [206, 190, 163], [205, 193, 172], [200, 190, 172], [203, 190, 168]))]; c, h = orgu(P, 8, (118, 270), 11, (2.2, .5, (.58, .51, .44)), 2.0, .055, .010, [2., 2.2, .8, .7, .5]); koy('kurkcu', renk(c, (197, 180, 152), 1.05, .82), h, .50, .93)
def pursefa():
    im = oku(F_ + 'pursefa/02'); P = [kare(im, k, 768, 128, 32, 120 + i, 1.15, .2) for i, k in enumerate(([(8, 60, 250, 230), (250, 60, 500, 260), (8, 240, 250, 420)], [(8, 430, 160, 600), (300, 610, 560, 760), (8, 600, 240, 760)]))]
    c, h = orgu(P, 8, (130, 300), 21, (1.7, .5, (.76, .71, .66)), 1.3, .035, .007, [2, 1]); koy('pursefa', renk(c, (214, 199, 178), 1.25, 1.1), h, .34, .90)
def inceoglu():
    im = oku(H_ + 'inceoglu/04'); k = (62, 92, 668, 556); s = kes(im, k); m = np.ones(s.shape[:2], bool)
    for x0, y0, x1, y1 in ((150, 205, 322, 452), (562, 312, 680, 560), (300, 215, 336, 300)): m[max(0, y0 - k[1]):max(0, y1 - k[1]), max(0, x0 - k[0]):max(0, x1 - k[0])] = 0
    s = isik_duz(s, m, 50, .3); z = 1.75; b = cv2.resize(s, None, fx=z, fy=z, interpolation=cv2.INTER_CUBIC); bm = cv2.resize(m.astype(np.uint8), (b.shape[1], b.shape[0]), interpolation=cv2.INTER_NEAREST) > 0; r = np.random.default_rng(4); d = yorgan(b, bm, N, 320, 64, 31, 160); d = d + (gurultu(r, 5)[..., None] * 4 + gurultu(r, 2.4)[..., None] * 4)
    c, h = orgu([d], 16, (70, 210), 32, (1.5, .5, (.78, .74, .69)), 1.8, .035, .006); koy('inceoglu', renk(c, (180, 168, 147), 1.05, .92), h, .42, .95)
def bazalt():
    im = oku(F_ + 'pursefa/02'); P = [kare(im, k, 320, 80, 16, 140 + i, 1.) for i, k in enumerate(([(14, 958, 88, 1048), (106, 958, 262, 1044)], [(14, 1092, 196, 1178)], [(14, 1362, 262, 1442), (100, 1478, 240, 1560)]))]
    c, h = orgu(P, 8, (110, 250), 41, (5.0, .5, (.74, .75, .78)), 2.6, .09, .006); koy('bazalt', renk(c, (76, 76, 78), .6, .8), h, .45, .90)
def mermer():
    im = oku(F_ + 'pursefa/02'); s = dort(im, [(905, 1500), (1275, 1500), (1275, 1905), (870, 1905)], 760, 800); s = isik_duz(s, np.ones(s.shape[:2], bool), 90, .3); d = yorgan(s, np.ones(s.shape[:2], bool), N, 320, 64, 51, 160); P = [np.roll(d, (a, b), (0, 1))[:300, :500] for a in range(0, 900, 300) for b in (0, 500)]
    c, h = orgu(P, 5, (300, 420), 52, (1.2, .5, (.78, .74, .70)), .5, .045, .012); koy('mermer', renk(c, (206, 194, 180), 1.1, 1.0), h, .10, .34)
def tasyuz(r, a, b):                              # asinmis bazalt levha yuzu: ince benek, oyuk, leke
    g = gurultu(r, 2.0) * .06 + gurultu(r, 4.5) * .05 + gurultu(r, 24) * .05 + gurultu(r, 110) * .06; o = gurultu(r, 5.5); q = yum(1.5, 2.4, o); return (np.array(a, np.float32) * (1 + g - .35 * q)[..., None] * (1 + gurultu(r, 60)[..., None] * np.array([.02, 0, -.02]))).astype(np.float32)
def doseme():                                      # carsi yolu: koyu levha taslar (foto carsi/04, han_carsi/12)
    r = np.random.default_rng(6); P = [tasyuz(r, a, 0) for a in ((118, 116, 113), (104, 103, 102), (126, 122, 116))]; c, h = orgu(P, 8, (150, 340), 62, (2.2, .5, (.50, .48, .46)), 2.0, .07, .006); koy('doseme', renk(c, (112, 110, 107), 1., 1.), h, .32, .70 + .08 * gurultu(r, 40).clip(-1.5, 1.5))
def arnavut():                                       # kucuk kesme taslar
    r = np.random.default_rng(7); P = [tasyuz(r, a, 0) for a in ((122, 118, 112), (106, 104, 101), (134, 126, 114))]; c, h = orgu(P, 16, (54, 92), 72, (4.6, .5, (.52, .49, .45)), 4.0, .10, .010); koy('arnavut', renk(c, (116, 112, 106), 1., 1.), h, .70, .76)


# ---------------------------------------------------------------- kumas
def kilim1():                                         # kirmizi, beyaz ve siyah serit (foto kurkcu/08)
    im = dort(oku(H_ + 'kurkcu/08'), [(562, 1968), (1640, 2330), (1640, 2800), (604, 2442)], 2200, 1040); X = [130, 400, 690, 1000]; A = [212, 206, 212, 232]; B = [434, 429, 430, 468]; D = [648, 644, 654, 704]
    k = lambda y0, y1, t: [a + (b - a) * t for a, b in zip(y0, y1)]; V = [[(x, y) for x, y in zip(X, r)] for r in (A, k(A, B, .5), B, k(B, D, .5), D)]; d = ag_ac(im, None, V, 1024 + 96, 512 + 40); d[:, :96] = dikis(d[:, 1024:], d[:, :96]); d = d[:, :1024]; t = d[512:552].transpose(1, 0, 2), d[:40].transpose(1, 0, 2); d[:40] = dikis(*t).transpose(1, 0, 2); d = d[:512]; d = np.vstack([d, d])
    d = isik_duz(d, np.ones((N, N), bool), 90, .35); r = np.random.default_rng(8); g = gri(d); x = np.arange(N); at = np.sin(x * 2 * np.pi / 6.4)[None] * .5 + np.sin(x[:, None] * 2 * np.pi / 4) * .5; koy('kilim1', np.clip(d * 1.12, 0, 255) * (1 + at[..., None] * .05), bz(g, 1.2) / 30 + at * .5 + gurultu(r, 3) * .2, .35, .95)
def kilim2():                                             # renkli boyuna seritler (foto sokak/219)
    im = oku(S_ + '219'); V = [[(498, 2060), (640, 2030), (770, 2005), (872, 1985), (985, 1975), (1068, 1965)], [(512, 2160), (650, 2150), (780, 2140), (870, 2120), (965, 2105), (1040, 2090)], [(524, 2270), (655, 2270), (785, 2265), (858, 2250), (945, 2235), (1008, 2215)], [(530, 2390), (655, 2395), (780, 2392), (848, 2380), (930, 2365), (985, 2345)]]
    d = ag_ac(im, None, V, 1024, 700); r = np.random.default_rng(9); o = np.maximum(cv2.GaussianBlur(gri(d), (0, 0), 60), 8); d = d * (o.mean() / o)[..., None] ** .8; q = 120; a = np.vstack([d[:-q], np.zeros((0, 1024, 3), np.float32)]); a[:q] = dikis(d[-q:].transpose(1, 0, 2), d[:q].transpose(1, 0, 2)).transpose(1, 0, 2); a = boyut(a, 1024, 512); d = np.vstack([a, a])
    d = np.clip(d, 0, 255); g = gri(d); koy('kilim2', np.clip(255 * (d / 255) ** .72 * 1.12, 0, 255), bz(g, 1.4) / 22 + gurultu(r, 3) * .25, .40, .95)


# ---------------------------------------------------------------- mal
def yorgan2(p, k, w, h, P, O, t, ad, hedef=None, guc=.7, puruz=.75, son=None, doy=1., kon=1.):
    im = oku(p); s = dort(im, k, w, h) if len(k) == 4 and np.ndim(k) == 2 else boyut(kes(im, k), w, h); m = np.ones(s.shape[:2], bool); s = isik_duz(s, m, 90, .5); d = yorgan(s, m, N, P, O, t, 220); d = renk(d, hedef or d.reshape(-1, 3).mean(0), doy, kon); g = gri(d); koy(ad, d, bz(g, 1.6) - bz(g, 60) * .7, guc, puruz)
def biber(): yorgan2(H_ + 'carsi/11', (640, 60, 1085, 740), 640, 978, 320, 64, 81, 'biber', None, .9, .6, doy=1.05)
def patlican(): yorgan2(F_ + 'carsi/05', (592, 60, 778, 372), 480, 805, 320, 64, 82, 'patlican', None, .9, .7)
def kabak(): yorgan2(F_ + 'carsi/05', (268, 70, 408, 372), 400, 863, 320, 64, 83, 'kabak', None, .8, .75)
def fistik(): yorgan2(S_ + '223', [(120, 1500), (1480, 1500), (1500, 2420), (60, 2420)], 1000, 760, 320, 64, 84, 'fistik', (178, 158, 118), 1.0, .6, doy=1.15)
def tane():                                               # pul biber, kimyon, sumak... rengi modelden
    r = np.random.default_rng(12); a = gurultu(r, 2.6); b = gurultu(r, 5.); c = gurultu(r, 60); g = 178 * (1 + a * .22 + b * .12 + c * .05); k = (a > 1.5)[..., None] * np.array([34, 30, 22]); koy('tane', g[..., None] * [1, 1, 1] + k, a + b * .7, .75, .85)
def cuval():
    r = np.random.default_rng(13); y, x = np.mgrid[0:N, 0:N].astype(np.float32); n = 64; u, v = x * n / N, y * n / N; ex, ey = gurultu(r, 40) * .18, gurultu(r, 40) * .18; u, v = u + ex, v + ey; iu, iv = np.floor(u), np.floor(v); fu, fv = u - iu - .5, v - iv - .5; ust = (iu + iv) % 2; at = np.where(ust > 0, np.sqrt(np.maximum(0, 1 - (fv * 2.3) ** 2)) * .8 + .2 * np.cos(fu * np.pi), np.sqrt(np.maximum(0, 1 - (fu * 2.3) ** 2)) * .8 + .2 * np.cos(fv * np.pi)); t = gurultu(r, 3, en=22) * .5 + gurultu(r, 22, en=3) * .5
    c = np.array([176, 148, 104]) * (.52 + .52 * at[..., None]) * (1 + t[..., None] * .13 + gurultu(r, 80)[..., None] * .06); koy('cuval', c, at * 2 + t * .4, .8, .97)
def hasir():
    r = np.random.default_rng(14); y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N; n = 16; u, v = x * n, y * n * 2; iu, iv = np.floor(u), np.floor(v); fu, fv = u - iu, v - iv; s = np.where((iu + iv) % 2 > 0, 1, -1); kav = np.sin(fu * np.pi); yuv = np.sqrt(np.maximum(0, 1 - ((fv - .5) * 2.05) ** 2)); h = yuv * (1 + .9 * s * kav); t = gurultu(r, 3, en=60); cu = np.clip(1 - np.abs(fu - .0) / .10, 0, 1) + np.clip(1 - np.abs(fu - 1.) / .10, 0, 1); h = np.maximum(h, cu * 1.1)
    c = np.array([172, 122, 66]) * (.38 + .36 * h[..., None]) * (1 + t[..., None] * .10 + gurultu(r, 30)[..., None] * .06); koy('hasir', c, h * 2 + t * .15, .8, .72)


# ---------------------------------------------------------------- ahsap, sac
def damar(r, k=1.):                                    # boyuna (y) damarli ahsap: 0-1 koyuluk ve kabartma
    y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N; e = gurultu(r, 420) * .018 + gurultu(r, 640, en=130) * .016; q = x + e; hal = np.sin((q * 11 * k + gurultu(r, 700, en=200) * .16) * 2 * np.pi * 2) * .5 + .5; hal = hal ** 2.4; lif = gurultu(r, 420, en=2.2) * .6 + gurultu(r, 160, en=3.4) * .4; goz = (gurultu(r, 46, en=1.6) > 1.75).astype(np.float32); return hal, lif, goz
def ahsap():
    r = np.random.default_rng(15); hal, lif, goz = damar(r); g = gurultu(r, 200); c = np.array([150, 112, 78]) * (1 - .17 * hal[..., None] + lif[..., None] * .085 - goz[..., None] * .26 + g[..., None] * .06); koy('ahsap', c, -hal * .5 + lif * .5 - goz * 1.2, .16, .62 + lif * .05 + goz * .15)
def lambri():
    r = np.random.default_rng(16); c = np.zeros((N, N, 3), np.float32); h = np.zeros((N, N), np.float32); n = 8; D = [damar(np.random.default_rng(160 + i), .9) for i in range(3)]; yy, xx = np.mgrid[0:N, 0:N]
    for i in range(n):
        a, b = i * N // n, (i + 1) * N // n; hal, lif, goz = [np.roll(q, (int(r.integers(N)), int(r.integers(N))), (0, 1))[:, a:b] for q in D[i % 3]]; w = b - a; x = np.arange(w) + .5; k = np.minimum(x, w - x); pah = yum(1.5, 9, k); c[:, a:b] = np.array([150, 112, 78]) * (1 + r.normal(0, .07)) * ((1 - .19 * hal + lif * .085 - goz * .26) * (.28 + .72 * pah[None]))[..., None]; h[:, a:b] = -hal * .5 + lif * .35 - goz * .8 + pah[None] * 7
    koy('lambri', c, h, .55, .66)
def sac():                                              # oluklu sac / cinko: 12 oluk
    r = np.random.default_rng(17); y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N; o = np.sin(x * 12 * 2 * np.pi); ak = np.clip(gurultu(r, 260, en=10) * .6 + gurultu(r, 90) * .5, -2, 3); pas = yum(1.0, 2.4, ak)[..., None]; c = np.array([164, 166, 166]) * (1 + .06 * gurultu(r, 30)[..., None] + .05 * o[..., None]); c = c * (1 - pas) + np.array([126, 84, 56]) * pas; koy('sac', c, o * 3, .7, .48 + .3 * pas[..., 0])


# ---------------------------------------------------------------- bakir
def ciz(n, f, kat=2):                                    # kat kat buyuk cizilip kucultulen maske
    im = Image.new('L', (n * kat, n * kat), 0); f(ImageDraw.Draw(im), n * kat); return np.asarray(im.resize((n, n), Image.LANCZOS), np.float32) / 255
def oyma():                                                 # kazima bezeme kusaklari: ustte dilimler, ortada cicek ve yaprak, altta zincir ve taramalar
    def f(d, n):
        s = n / 1024; w = lambda q: max(1, int(q * s)); T = 8; e = n / T
        def yay_(cx, cy, r, a0, a1, k=5): d.arc([cx - r, cy - r, cx + r, cy + r], a0, a1, fill=255, width=w(k))
        for y in (18, 34, 236, 252, 470, 486, 742, 758, 990, 1006): d.line([(0, y * s), (n, y * s)], fill=255, width=w(5))
        for i in range(-1, T * 8 + 1): x = i * e / 8; d.line([(x, 46 * s), (x + e * .045, 120 * s)], fill=255, width=w(5)); d.ellipse([x + e * .02 - 5 * s, 134 * s, x + e * .02 + 5 * s, 144 * s], fill=255)
        for i in range(-1, T * 2 + 1):
            x = (i + .5) * e / 2; yay_(x, 226 * s, e * .23, 180, 360); yay_(x, 226 * s, e * .15, 180, 360, 4); d.ellipse([x - 7 * s, 196 * s, x + 7 * s, 210 * s], fill=255)
        for i in range(-1, T + 1):                               # cicekli kusak
            x = (i + .5) * e; y = 361 * s
            for k in range(8): a = k * math.pi / 4; px, py = x + math.cos(a) * 34 * s, y + math.sin(a) * 34 * s; d.ellipse([px - 15 * s, py - 15 * s, px + 15 * s, py + 15 * s], outline=255, width=w(4))
            d.ellipse([x - 11 * s, y - 11 * s, x + 11 * s, y + 11 * s], fill=255); x2 = i * e
            for q in (-1, 1): d.polygon([(x2, y + q * 88 * s), (x2 - 17 * s, y + q * 48 * s), (x2, y + q * 10 * s), (x2 + 17 * s, y + q * 48 * s)], outline=255, width=w(4)); d.line([(x2, y + q * 82 * s), (x2, y + q * 18 * s)], fill=255, width=w(3))
        for i in range(-1, T * 2 + 1):                            # yildizli genis kusak
            x = (i + .5) * e / 2; y = 614 * s; r0 = e * .235
            for a in range(0, 360, 60): t = math.radians(a); d.line([(x, y), (x + math.cos(t) * r0, y + math.sin(t) * r0)], fill=255, width=w(4))
            yay_(x, y, r0, 0, 360, 4); yay_(x, y, r0 * .45, 0, 360, 4)
            for q in (-1, 1): yay_(i * e / 2, y + q * 112 * s, e * .16, 0 if q < 0 else 180, 180 if q < 0 else 360, 5); d.ellipse([i * e / 2 - 7 * s, y + q * 84 * s - 7 * s, i * e / 2 + 7 * s, y + q * 84 * s + 7 * s], fill=255)
        for i in range(-1, T * 5 + 1): x = i * e / 5; d.line([(x, 772 * s), (x + e * .1, 812 * s), (x + e * .2, 772 * s)], fill=255, width=w(5)); d.line([(x, 850 * s), (x + e * .1, 812 * s), (x + e * .2, 850 * s)], fill=255, width=w(5))
        for i in range(-1, T * 7 + 1): x = i * e / 7; d.line([(x, 868 * s), (x + 3 * s, 972 * s)], fill=255, width=w(6))
    m = ciz(N, f); r = np.random.default_rng(18); dv = gurultu(r, 26); c = 236 * (1 - .60 * m) * (1 + dv * .03 + gurultu(r, 120) * .05); koy('oyma', c[..., None] * [1, 1, 1], -bz(m, 1.0) * 5 + dv * .45, .55, .24 + .35 * m)
def dovme():                                                  # cekic izleri
    r = np.random.default_rng(19); n = 20; y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N * n; en = np.full((N, N), 9., np.float32); P = r.random((n, n, 2)).astype(np.float32); ix, iy = x.astype(int), y.astype(int)
    for a in (-1, 0, 1):
        for b in (-1, 0, 1): q = P[(iy + b) % n, (ix + a) % n]; en = np.minimum(en, np.hypot(ix + a + q[..., 0] - x, iy + b + q[..., 1] - y))
    c = 232 * (1 + gurultu(r, 70) * .05 - .10 * yum(.35, .8, en)); koy('dovme', c[..., None] * [1, 1, 1], bz(en, 2.), .30, .22 + .05 * gurultu(r, 50).clip(-1, 1))


def cesit():                                                  # sol ust bayrak, sag ust islemeli tepsi, sol alt sofra tepsisi, sag alt gazete kapli paket
    K = 512; C = np.full((N, N, 3), 200., np.float32); Hh = np.zeros((N, N), np.float32); R = np.full((N, N), .6, np.float32); r = np.random.default_rng(20)
    im = Image.new('RGB', (K * 3, K * 2), (227, 10, 23)); d = ImageDraw.Draw(im); g = K * 2; X = .5 * g; Y = g / 2; d.ellipse([X - .25 * g, Y - .25 * g, X + .25 * g, Y + .25 * g], fill=(255, 255, 255)); x2 = X + .0625 * g; d.ellipse([x2 - .2 * g, Y - .2 * g, x2 + .2 * g, Y + .2 * g], fill=(227, 10, 23)); xs = X - .25 * g + g * (.0625 + .4 - .0625) + g / 3 - .0 * g; rs = .125 * g; xs = X + .0625 * g - .2 * g + g / 3 + rs * .0 + .0 * g + .0; xm = X - .1375 * g + g / 3 + rs
    d.polygon([(xm - rs * .0 + (rs if k % 2 == 0 else rs * .381966) * math.cos(math.pi + k * math.pi / 5), Y + (rs if k % 2 == 0 else rs * .381966) * math.sin(math.pi + k * math.pi / 5)) for k in range(10)], fill=(255, 255, 255)); C[:K, :K] = np.asarray(im.resize((K, K), Image.LANCZOS), np.float32)      # 3:2 bayrak kareye sikistirilir
    yy, xx = np.mgrid[0:K, 0:K].astype(np.float32); rr = np.hypot(xx - K / 2 + .5, yy - K / 2 + .5) / (K / 2); t = np.arctan2(yy - K / 2 + .5, xx - K / 2 + .5); cz = lambda q, k=.006: np.exp(-((rr - q) / k) ** 2)
    m = sum(cz(q) for q in (.12, .30, .335, .56, .60, .80, .84, .93)); m = np.maximum(m, (rr < .12) * (np.abs(np.sin(t * 6)) > .80)); m = np.maximum(m, ((rr > .13) & (rr < .30)) * (np.abs(rr - (.155 + .135 * np.abs(np.cos(t * 6)))) < .012)); m = np.maximum(m, ((rr > .335) & (rr < .56)) * (np.abs(np.sin(t * 12 + (rr - .45) * 26)) > .93)); m = np.maximum(m, ((rr > .335) & (rr < .56)) * (np.abs(np.sin(t * 12 - (rr - .45) * 26)) > .93)); m = np.maximum(m, ((rr > .60) & (rr < .80)) * (np.abs(np.hypot((rr - .70) / .085, (((t * 18 / np.pi) % 1) - .5) / .42) - 1) < .16)); m = np.maximum(m, ((rr > .84) & (rr < .93)) * (np.abs(np.sin(t * 60)) > .80)); m = cv2.GaussianBlur(np.clip(m, 0, 1).astype(np.float32), (0, 0), .8)
    C[:K, K:] = (238 * (1 - .62 * m) * (1 + .04 * cv2.resize(gurultu(r, 60), (K, K))))[..., None]; Hh[:K, K:] = -m * 4; R[:K, K:] = .22 + .35 * m
    m = np.clip(sum(cz(q, .008) for q in (.55, .60, .90)) + ((rr > .62) & (rr < .88)) * (np.abs(np.sin(t * 16 + np.sign(np.sin(rr * 150)) * .4)) > .82), 0, 1).astype(np.float32); C[K:, :K] = (226 * (1 - .5 * m) * (1 + .06 * cv2.resize(gurultu(r, 60), (K, K))))[..., None]; Hh[K:, :K] = -m * 4; R[K:, :K] = .30
    C[K:, K:] = np.array([206, 196, 176]) * (1 + .05 * gurultu(r, 40)[:K, :K, None]); koy('cesit', C, Hh, .5, R)


# ---------------------------------------------------------------- yazilar: beyaz yazi maskesi, 16 satir
from han_kat import YAZI
def yazi(no):
    im = Image.new('L', (N * 2, N * 2), 0); d = ImageDraw.Draw(im); fs = ['C:/Windows/Fonts/georgiab.ttf', 'C:/Windows/Fonts/timesbd.ttf', 'C:/Windows/Fonts/arialbd.ttf', 'C:/Windows/Fonts/trebucbd.ttf']
    for i, s in enumerate(YAZI[no * 16:no * 16 + 16]):
        b = 100; f = ImageFont.truetype(fs[i % 4], b)
        while d.textlength(s, font=f) > N * 2 - 60: b -= 4; f = ImageFont.truetype(fs[i % 4], b)
        d.text((N, i * 128 + 64), s, font=f, fill=255, anchor='mm')
    m = np.asarray(im.resize((N, N), Image.LANCZOS), np.float32); koy(f'yazi{no + 1}', np.dstack([m] * 3), bz(m, 1.) / 60, .25, .5)
def yazi1(): yazi(0)
def yazi2(): yazi(1)


# taslar arasindaki renk farkini kisar (fotograftaki duvar uzaktan tek renge yakin gorunur): katman: (guc, bulanik, renk carpani)
YUM = dict(kurkcu=(.62, 34, (1.04, 1.0, .94)), pursefa=(.45, 34, (1.03, 1.0, .95)), inceoglu=(.50, 24, (1.04, 1.0, .93)), doseme=(.30, 40, (1, 1, 1)))
def yumusat(a, g, b, k):
    c = a[..., :3].astype(np.float32); f = np.fft.fftfreq(N); G_ = np.exp(-2 * (np.pi * b) ** 2 * (f[:, None] ** 2 + f[None] ** 2)); L = np.dstack([np.fft.ifft2(np.fft.fft2(c[..., i]) * G_).real for i in range(3)]); a = a.copy(); a[..., :3] = np.clip(c * (c.mean((0, 1)) / np.maximum(L, 8)) ** g * np.array(k), 0, 255); return a


if __name__ == '__main__':
    T0 = time.time()
    if sys.argv[1] == 'yap':
        for ad in sys.argv[2:]: globals()[ad]()
    else:
        O = sys.argv[2]; W, Hs = 8, 4; R = np.full((Hs * N, W * N, 4), 128, np.uint8); Z = np.full((Hs * N, W * N, 3), 128, np.uint8); eks = []
        for ad, i in HKAT.items():
            p = f'{AR}/{ad}.npy'
            if not os.path.exists(p): eks.append(ad); continue
            a = np.load(p); a = yumusat(a, *YUM[ad]) if ad in YUM else a; y, x = i // W * N, i % W * N; R[y:y + N, x:x + N] = a[..., [2, 1, 0, 3]]; Z[y:y + N, x:x + N] = a[..., [6, 5, 4]]
        for ad, a in (('han_renk', R), ('han_kabart', Z)):
            cv2.imencode('.png', a, [cv2.IMWRITE_PNG_COMPRESSION, 3])[1].tofile(f'{O}/{ad}.png'); q = open(f'{O}/{ad.replace("han", "kale")}.png.import', encoding='utf8').read()
            if not os.path.exists(f'{O}/{ad}.png.import'): import re; q = re.sub(r'\[remap\][\s\S]*?\[params\]', '[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n\n[params]', q); q = re.sub(r'slices/horizontal=\d+', 'slices/horizontal=8', q); q = re.sub(r'slices/vertical=\d+', 'slices/vertical=4', q); open(f'{O}/{ad}.png.import', 'w', encoding='utf8').write(q)
        print('toplandi, eksik katman:', eks, round(time.time() - T0, 1), 'sn')
        if len(sys.argv) > 3: Image.fromarray(np.hstack([cv2.resize(R, (2048, 1024), interpolation=cv2.INTER_AREA)[..., 2::-1]])).save(sys.argv[3], quality=90)
