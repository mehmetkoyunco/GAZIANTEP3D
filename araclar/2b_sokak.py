# Sokak yuzeyleri: asfalt, kaldirim taslari, bazalt karo, arnavut kaldirimi, tugla, siva. Renkler acik lisansli Antep fotograflarindan olculdu
# (indirilen/foto_sokak: 009 ve 086 asfalt, 095 kirmizi parke, 036 ve 145 bazalt karo, 147 arnavut kaldirimi, 007 tugla duvar); desenler burada uretilir.
#   python 2b_sokak.py <cikis klasoru> [ad,ad..]
import sys, os
import numpy as np
import cv2
from PIL import Image
OUT = sys.argv[1]; SEC = sys.argv[2].split(',') if len(sys.argv) > 2 else None
N = 1024
cv2.setNumThreads(2)


def gur(beta, lo=1, hi=None, seed=0, n=N, ax=1.0, ay=1.0):              # kenarlari uyan gurultu, ortalama 0 sapma 1
    r = np.random.default_rng(seed); F = np.fft.rfft2(r.standard_normal((n, n)).astype(np.float32))
    f = np.hypot(np.fft.rfftfreq(n)[None, :] * n * ax, np.fft.fftfreq(n)[:, None] * n * ay); f[0, 0] = 1; A = f ** (-beta); A[f < lo] = 0
    if hi: A[f > hi] = 0
    A[0, 0] = 0; v = np.fft.irfft2(F * A, s=(n, n)).astype(np.float32); return (v - v.mean()) / (v.std() + 1e-9)


def s01(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def bul(a, s): return cv2.GaussianBlur(np.pad(a, [(32, 32), (32, 32)] + [(0, 0)] * (a.ndim - 2), 'wrap').astype(np.float32), (0, 0), s)[32:-32, 32:-32]
def renk(*c): return np.array(c, np.float32)[None, None, :]


def hucre(nokta, n=N):                                                  # sarmal voronoi: her karenin tas numarasi, tasin ortasina ve sinirina uzaklik (piksel)
    P = 48; S = np.ones((n + 2 * P, n + 2 * P), np.uint8); no = {}
    q = np.floor(nokta).astype(int) % n; L = np.zeros(S.shape, np.int32)
    for dy in (-n, 0, n):
        for dx in (-n, 0, n):
            x, y = q[:, 0] + dx + P, q[:, 1] + dy + P; k = (x >= 0) & (y >= 0) & (x < n + 2 * P) & (y < n + 2 * P); S[y[k], x[k]] = 0; L[y[k], x[k]] = np.nonzero(k)[0] + 1
    d, l = cv2.distanceTransformWithLabels(S, cv2.DIST_L2, cv2.DIST_MASK_PRECISE, labelType=cv2.DIST_LABEL_PIXEL)
    m = np.zeros(l.max() + 1, np.int32); m[l[S == 0]] = L[S == 0]; i = m[l] - 1
    k = np.zeros(i.shape, np.uint8); k[:, 1:] |= i[:, 1:] != i[:, :-1]; k[1:] |= i[1:] != i[:-1]; e = cv2.distanceTransform(1 - k, cv2.DIST_L2, cv2.DIST_MASK_PRECISE)
    o = slice(P, P + n); return i[o, o], d[o, o], e[o, o]


def serp(aralik, seed, n=N):                                            # birbirine cok yaklasmayan rastgele noktalar (titrek izgara)
    r = np.random.default_rng(seed); k = int(round(n / aralik)); a = n / k; y, x = np.mgrid[0:k, 0:k]; return np.column_stack([((x + .5 * (y % 2) + r.uniform(.08, .92, x.shape)) * a).ravel() % n, ((y + r.uniform(.08, .92, x.shape)) * a).ravel() % n])


def yaz(ad, rgb, h, guc, puruz, ao=None):                               # h: metre cinsinden kabartma degil, goreli; guc: egim carpani
    if ao is not None: rgb = rgb * ao[..., None]
    a = np.dstack([np.clip(rgb, 0, 255), np.clip(np.broadcast_to(puruz, h.shape), 0, 1) * 255]).astype(np.uint8); Image.fromarray(a, 'RGBA').save(f'{OUT}/{ad}.png', compress_level=4)
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * guc; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * guc; l = np.sqrt(dx * dx + dy * dy + 1)
    b = np.dstack([-dx / l * .5 + .5, dy / l * .5 + .5, 1 / l * .5 + .5]); Image.fromarray((np.clip(b, 0, 1) * 255).astype(np.uint8), 'RGB').save(f'{OUT}/{ad}_n.png', compress_level=4); print(ad, 'ortalama renk', rgb.reshape(-1, 3).mean(0).round(), flush=True)


def istenen(ad): return SEC is None or ad in SEC


if istenen('asfalt'):                                                   # 2 m: asinmis asfalt; acik kirma taslar, aralarinda koyu bitum
    r = np.random.default_rng(5); q1, d1, e1 = hucre(serp(7.2, 1)); q2, d2, e2 = hucre(serp(3.4, 2)); k1, k2 = q1.max() + 1, q2.max() + 1
    var = r.random(k1) < .62; boy = r.uniform(1.6, 3.6, k1); yuks = r.uniform(.35, 1, k1)                # taslarin bir kismi yuzeyde
    m1 = np.where(var[q1], np.clip((np.minimum(e1 - .7, boy[q1] - d1 + .8)) / 1.1, 0, 1), 0); m2 = np.where((r.random(k2) < .55)[q2], np.clip((e2 - .5) / .8, 0, 1), 0) * (1 - m1)
    t1 = np.array([[150, 146, 138], [128, 126, 122], [171, 165, 153], [104, 104, 106], [142, 130, 116], [186, 182, 172]], np.float32)[r.choice(6, k1, p=[.3, .27, .14, .14, .1, .05])] * r.uniform(.86, 1.12, (k1, 1)).astype(np.float32)
    t2 = np.array([[118, 116, 111], [98, 97, 95], [136, 131, 123]], np.float32)[r.integers(0, 3, k2)] * r.uniform(.85, 1.12, (k2, 1)).astype(np.float32)
    b = renk(82, 81, 80) * (1 + .10 * gur(0, 60, None, 3)[..., None] * .6 + .05 * gur(1, 2, 60, 4)[..., None])
    c = b * (1 - m1 - m2)[..., None] + t1[q1] * m1[..., None] + t2[q2] * m2[..., None]; toz = s01(-.4, 1.6, gur(1.2, 1, 40, 6)); c = c * (1 - .16 * toz[..., None]) + renk(140, 133, 120) * .16 * toz[..., None]
    c *= 1 + .05 * gur(1.1, 1, 30, 7)[..., None]
    h = m1 * yuks[q1] * np.sqrt(np.clip(1 - (d1 / 6) ** 2, 0, 1)) * 1.0 + m2 * .45 + .10 * gur(0, 80, None, 8); h = bul(h, .55)
    ao = .80 + .20 * s01(-.1, .55, h - bul(h, 3) + .2); yaz('asfalt', bul(c, .35), h, .62, .92 - .16 * m1 * yuks[q1], ao)


def dizi(rows, bw, tile, kay, seed, derz, pah, titre=0.0):              # duzenli siralar: tas no, kenar uzakligi (m), tasin ici koordinat
    y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N * tile; rh = tile / rows; nb = int(round(tile / bw)); bw = tile / nb
    x = x + titre * gur(1.5, 2, 24, seed + 90); y = y + titre * gur(1.5, 2, 24, seed + 91)
    r = np.floor(y / rh); xx = x / bw + kay * (r % 2 if kay != .3333 else r % 3); i = np.floor(xx); u, v = (xx - i) * bw, y - r * rh; no = ((r % rows) * nb + i % nb).astype(int); d = np.minimum(np.minimum(u, bw - u), np.minimum(v, rh - v)); return no, d, u / bw, v / rh, rows * nb


def tas_kapla(ad, no, d, k, tonlar, olas, derz, pah, derzrenk, seed, guc, benek=.05, leke=.07, puruz=.86, egik=.25, oyuk=None):
    r = np.random.default_rng(seed); t = np.array(tonlar, np.float32)[r.choice(len(tonlar), k, p=olas)] * r.normal(1, .055, (k, 1)).clip(.82, 1.2).astype(np.float32); p = np.clip((d - derz) / pah, 0, 1); p = np.sqrt(np.clip(1 - (1 - p) ** 2, 0, 1)); ic = np.clip((d - derz * .6) / (derz * .8 + 1e-6), 0, 1)
    g = gur(0, 90, None, seed + 1); g2 = gur(.9, 8, 200, seed + 2); l = gur(1.5, 1, 40, seed + 3); c = t[no] * (1 + benek * g + leke * .5 * g2 + leke * l)[..., None]
    asin = s01(.0, 1, 1 - np.clip((d - derz) / (pah * 1.6), 0, 1)) * (.5 + .5 * s01(-.5, 1, g2)); c = c * (1 + .13 * asin)[..., None]                # kenarlari acilmis
    dz = renk(*derzrenk) * (1 + .12 * g + .16 * gur(1, 4, 120, seed + 4))[..., None]; c = dz * (1 - ic)[..., None] + c * ic[..., None]
    h = p * 1.0 + .035 * g * ic + .06 * g2 * ic + (r.normal(0, egik * .5, k).astype(np.float32))[no] * ic
    if oyuk is not None: h = h - oyuk; c = c * (1 - .25 * np.clip(oyuk * 2.2, 0, 1))[..., None]
    h = bul(h, .7); ao = .62 + .38 * s01(-.05, .5, p); yaz(ad, c, h, guc, puruz + .06 * (1 - ic), ao)


if istenen('parke'):                                                    # 2 m: 20 x 10 cm beton parke, solgun kirmizi ve arada gri sira
    no, d, u, v, k = dizi(20, .2, 2.0, .5, 11, .003, .008, .0008); tas_kapla('parke', no, d, k, [[150, 104, 93], [143, 96, 86], [157, 113, 101], [136, 99, 92], [147, 118, 108]], [.34, .26, .2, .12, .08], .0030, .009, [112, 104, 93], 12, 2.4)
if istenen('karo'):                                                     # 1.6 m: 40 cm kum yuzlu gri karo
    no, d, u, v, k = dizi(4, .4, 1.6, 0, 21, .003, .006, .0006); b = np.clip(gur(0, 150, 460, 24) - 1.1, 0, 1); tas_kapla('karo', no, d, k, [[151, 147, 139], [144, 140, 133], [158, 153, 143], [138, 135, 130]], [.4, .3, .2, .1], .0032, .007, [104, 98, 88], 22, 2.2, .075, .08)
if istenen('kilit'):                                                    # 1.8 m: kilitli (zikzak) parke, gri
    tile = 1.8; y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N * tile; bw, bh = .225, .1125; zz = lambda s, p, a: a * (np.abs(((s / p) % 1) * 2 - 1) * 2 - 1)
    ya = y + np.clip(zz(x, bw / 2, .021), -.011, .011); r = np.floor(ya / bh); xa = x + bw * .5 * (r % 2) + np.clip(zz(ya, bh, .018), -.009, .009); i = np.floor(xa / bw); vv = ya - r * bh; uu = xa - i * bw
    d = np.minimum(np.minimum(uu, bw - uu), np.minimum(vv, bh - vv)); nb, nr = 8, 16; no = ((r % nr) * nb + i % nb).astype(int); tas_kapla('kilit', no, d, nb * nr, [[142, 139, 133], [134, 131, 126], [150, 146, 138], [127, 126, 123]], [.4, .3, .18, .12], .0028, .009, [96, 90, 81], 32, 2.4)
if istenen('bazalt'):                                                   # 2.4 m: 60 x 30 cm koyu bazalt karo, tarakli yuz
    no, d, u, v, k = dizi(8, .6, 2.4, .3333, 41, .003, .004, .0008); tr = gur(.4, 40, 300, 44, ax=.12, ay=1.0) * .05; tas_kapla('bazalt', no, d, k, [[92, 93, 96], [84, 86, 90], [101, 101, 102], [77, 79, 84], [110, 107, 103]], [.33, .27, .2, .12, .08], .0034, .005, [116, 109, 98], 42, 1.6, .05, .10, .74, .16, tr * .6)
if istenen('arnavut'):                                                  # 2 m: yonulmus kup taslar, 9-12 cm
    r = np.random.default_rng(51); n = 19; a = N / n; y, x = np.mgrid[0:n, 0:n]; p = np.column_stack([((x + .5 * (y % 2) + r.uniform(-.17, .17, x.shape)) * a).ravel() % N, ((y + .5 + r.uniform(-.13, .13, x.shape)) * a).ravel() % N]); no, dd, e = hucre(p); e = e + 1.3 * gur(1.2, 6, 90, 53)
    d = e / N * 2.0; tas_kapla('arnavut', no, d, n * n, [[118, 116, 113], [104, 104, 105], [132, 128, 121], [92, 93, 96], [126, 117, 106]], [.32, .28, .18, .12, .10], .0065, .024, [118, 108, 94], 52, 3.4, .06, .10, .80, .30)
if istenen('tugla'):                                                    # 2 m: yatay delikli tugla dolgu (19 x 19 cm yuz, yivli), siva bulasmis derz
    no, d, u, v, k = dizi(10, .2, 2.0, .5, 61, .008, .004, .0016); yiv = np.clip(np.sin(v * np.pi * 2 * 6) * 1.6 - .5, 0, 1) * .28
    tas_kapla('tugla', no, d, k, [[176, 108, 82], [166, 98, 74], [184, 122, 95], [155, 92, 72], [190, 136, 108]], [.34, .26, .2, .12, .08], .0085, .004, [163, 156, 145], 62, 2.0, .05, .11, .90, .35, yiv)
if istenen('tas_duvar'):                                                # 2.4 m: eski Antep evi: yonulmus keymik tasi, 30 cm siralar, kenarlari yenmis, yer yer kararmis
    r = np.random.default_rng(101); tile, sira = 2.4, 8; y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N * tile; x = x + .0045 * gur(1.2, 3, 60, 102); y = y + .0045 * gur(1.2, 3, 60, 103); rh = tile / sira
    sn = np.floor(y / rh).astype(int); vv = y - sn * rh; sn %= sira; no = np.zeros((N, N), int); d = np.full((N, N), 9., np.float32); t = 0
    for q in range(sira):                                               # her sirada degisen boyda taslar
        w = []
        while sum(w) < tile - .28: w.append(r.uniform(.30, .72))
        w = np.array(w) * tile / sum(w); c = np.concatenate([[0], np.cumsum(w)]) + r.uniform(0, .5); m = sn == q; xx = (x[m] - c[0]) % tile + c[0]; i = np.clip(np.searchsorted(c, xx, 'right') - 1, 0, len(w) - 1); no[m] = t + i; d[m] = np.minimum(np.minimum(xx - c[i], c[i + 1] - xx), np.minimum(vv[m], rh - vv[m])); t += len(w)
    g, g1, g2, g3 = gur(0, 120, None, 104), gur(.9, 5, 160, 105), gur(1.5, 1, 22, 106), gur(1.1, 2, 60, 107); d = d + .0035 * g1 + .003 * .5 * gur(.6, 30, 200, 108)
    ton = np.array([[207, 190, 160], [198, 181, 152], [214, 199, 172], [186, 173, 150], [172, 162, 145], [202, 178, 140]], np.float32)[r.choice(6, t, p=[.28, .24, .16, .14, .08, .10])] * r.normal(1, .045, (t, 1)).clip(.86, 1.12).astype(np.float32)
    derz, pah = .0065, .016; p = np.clip((d - derz) / pah, 0, 1); p = np.sqrt(np.clip(1 - (1 - p) ** 2, 0, 1)); ic = np.clip((d - derz * .5) / derz, 0, 1); gz = np.zeros((N, N), np.float32)
    for _ in range(2600): a, b, q = r.integers(0, N), r.integers(0, N), r.integers(1, 4); cv2.ellipse(gz, (int(a), int(b)), (int(q), int(max(1, q * r.uniform(.4, 1)))), float(r.uniform(0, 180)), 0, 360, float(r.uniform(.3, 1)), -1, cv2.LINE_AA)
    gz = bul(gz, .8) * s01(-.6, 1.0, g3); kara = s01(.35, 1.9, g2 + .5 * g3)                                                   # yosun ve is karartisi
    c = ton[no] * (1 + .035 * g + .055 * g1 + .05 * g2)[..., None]; c = c * (1 - .30 * gz)[..., None]; c = c * (1 - .42 * kara[..., None]) + renk(112, 108, 99) * .42 * kara[..., None]
    c = (renk(170, 158, 137) * (1 + .10 * g + .08 * g1)[..., None]) * (1 - ic)[..., None] + c * ic[..., None]; h = p + .05 * g * ic + .16 * g1 * ic - .55 * gz + r.normal(0, .16, t).astype(np.float32)[no] * ic; h = bul(h, .8)
    yaz('tas_duvar', c, h, 2.3, .93, .60 + .40 * s01(-.05, .55, p))
if istenen('siva'):                                                     # 2.4 m: rulo dokulu dis cephe boyasi (renk carpani: beyaza yakin)
    g, g1, g2 = gur(.2, 60, 330, 71), gur(1.0, 6, 120, 72), gur(1.6, 1, 20, 73); h = bul(s01(-.6, 1.6, g), .9) * .55 + .10 * g1; c = renk(228, 227, 225) * (1 + .010 * g + .012 * g1 + .018 * g2)[..., None]; yaz('siva', c, h, 1.1, .90)
if istenen('beton'):                                                    # 3 m: yipranmis beton; gozenek, kilcal catlak, su izi
    g, g1, g2 = gur(0, 120, None, 81), gur(.9, 4, 200, 82), gur(1.7, 1, 30, 83); q, dd, e = hucre(serp(230, 84)); cat = s01(1.6, .4, e + 2.2 * gur(1.1, 6, 120, 85)) * s01(.1, .9, gur(1.4, 1, 14, 86)); gz = np.zeros((N, N), np.float32); r = np.random.default_rng(87)
    for _ in range(1500): x, y, b = r.integers(0, N), r.integers(0, N), r.integers(1, 4); cv2.circle(gz, (int(x), int(y)), int(b), float(r.uniform(.3, 1)), -1, cv2.LINE_AA)
    c = renk(158, 153, 144) * (1 + .035 * g + .045 * g1 + .075 * g2)[..., None]; c = c * (1 - .42 * cat - .22 * bul(gz, .7))[..., None]; h = .5 + .06 * g + .10 * g1 - .9 * cat - .5 * gz; yaz('beton', c, bul(h, .7), 1.1, .90)
