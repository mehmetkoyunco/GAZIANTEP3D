# Yaprak surgunleri (4x4 goz), yaprak egimleri ve agac kabugu; hepsi sifirdan cizilir.
#   python 2f_yaprak.py <doku klasoru>
# gozler: 0-1 dut/cinar, 2-3 disbudak, 4-5 akasya, 6-7 kizilcam, 8-9 servi, 10 cicekli zakkum, 11 zakkum, 12 dut kumesi, 13 disbudak kumesi, 14 cam kumesi, 15 akasya kumesi
import sys
import numpy as np
import cv2
from PIL import Image

OUT = sys.argv[1]; S, H = 1024, 512


class Tuval:
    def __init__(s): s.c = np.zeros((S, S, 3), np.float32); s.n = np.zeros((S, S, 2), np.float32); s.a = np.zeros((S, S, 1), np.float32)

    def maske(s, p):
        p = np.asarray(p, np.float32); x0, y0 = np.maximum(np.floor(p.min(0)).astype(int) - 2, 0); x1, y1 = np.minimum(np.ceil(p.max(0)).astype(int) + 3, S)
        if x1 <= x0 or y1 <= y0: return None, None
        m = np.zeros((y1 - y0, x1 - x0), np.uint8); cv2.fillPoly(m, [np.round((p - [x0, y0]) * 16).astype(np.int32)], 255, cv2.LINE_AA, 4)
        return (slice(y0, y1), slice(x0, x1)), m.astype(np.float32)[..., None] / 255

    def cok(s, p, renk, nr=(0, 0)):
        b, m = s.maske(p)
        if b is None: return
        s.c[b] += (np.float32(renk) - s.c[b]) * m; s.n[b] += (np.float32(nr) - s.n[b]) * m; s.a[b] = np.maximum(s.a[b], m)

    def golge(s, p, k):
        b, m = s.maske(p)
        if b is not None: s.c[b] *= 1 - k * m


yon = lambda b: np.array([np.cos(b), np.sin(b)])
PRO = {'yurek': lambda t: np.sin(np.pi * t ** .60) ** .88, 'mizrak': lambda t: np.sin(np.pi * t ** .80) ** 1.15, 'oval': lambda t: np.sin(np.pi * t ** .92) ** .72}


def yaprak(t, p, b, L, en, renk, rng, pro='yurek', dis=0.0, damar=0, golge=.34):
    u, v = yon(b), yon(b + np.pi / 2); q = np.linspace(0, 1, 14 if L > 60 else 8); w = PRO[pro](q) * L * en * .5
    if dis: w = w * (1 + dis * ((np.arange(len(q)) % 2) - .5))
    e = rng.normal(0, .10); o = np.asarray(p) + np.outer(q * L, u) + np.outer(e * L * q * q, v); a, c = o + np.outer(w, v), o - np.outer(w, v); nr = np.clip(rng.normal(0, .30, 2), -.6, .6); renk = np.float32(renk)
    if golge: t.golge(np.concatenate([a, c[::-1]]) + [L * .05, L * .10], golge)
    t.cok(np.concatenate([a, o[::-1]]), renk * 1.07, nr + v * .32); t.cok(np.concatenate([c, o[::-1]]), renk * .90, nr - v * .32)
    for k in range(damar):
        f = .16 + .60 * k / max(damar - 1, 1); i = f * (len(q) - 1); j = int(i); x = o[j] + (o[min(j + 1, len(o) - 1)] - o[j]) * (i - j); ww = np.interp(f + .1, q, w) * .86
        for s_ in (1, -1): y = x + v * s_ * ww + u * ww * .75; d = (y - x) / (np.linalg.norm(y - x) + 1e-6); z = np.array([-d[1], d[0]]) * .9; t.cok([x + z, y, x - z], renk * (1.20 if s_ > 0 else 1.05) + 5, nr)
    z = np.outer((1 - q * .85) * max(L * .013, .8), v); t.cok(np.concatenate([o + z, (o - z)[::-1]]), renk * 1.22 + 10, nr)


def cizgi(t, p, r0, r1, renk):
    p = np.asarray(p, np.float32); d = np.gradient(p, axis=0); d /= np.linalg.norm(d, axis=1)[:, None] + 1e-6; z = np.column_stack([-d[:, 1], d[:, 0]]) * np.linspace(r0, r1, len(p))[:, None]
    t.cok(np.concatenate([p + z, p[::-1] * 0 + p[::-1]]), np.float32(renk) * 1.12); t.cok(np.concatenate([p, (p - z)[::-1]]), np.float32(renk) * .80)


def egri(p, q, buk, n=14): f = np.linspace(0, 1, n)[:, None]; p, q = np.asarray(p, float), np.asarray(q, float); d = q - p; return p + d * f + np.array([-d[1], d[0]]) * buk * 4 * f * (1 - f)


def iskelet(rng, n, en, bas=.14):
    """ana surgun ve sirayla iki yana cikan yan surgunler: [(noktalar, kalinlik)]"""
    a = egri((S * .5, S * .995), (S * (.5 + rng.normal(0, .04)), S * .19), rng.normal(0, .05), 24); L = [(a, 7.0)]
    for k in range(n):
        f = bas + (.93 - bas) * k / (n - 1); i = min(int(f * 23), 22); p = a[i]; d = a[i + 1] - a[i]; b = np.arctan2(d[1], d[0]); s = 1 if k % 2 else -1; ac = np.radians(64 - 30 * f + rng.normal(0, 5)); r = S * en * np.sin(np.pi * (f * .72 + .17)) ** .8 * rng.uniform(.82, 1.08)
        L.append((egri(p, p + yon(b + s * ac) * r, -s * .07 + rng.normal(0, .03), 16), 4.2))
    return L


def renkler(rng, tab, n):
    """arkadaki koyu yapraklardan ondeki parlaklara"""
    k = np.linspace(0, 1, n); h = np.float32(tab)[rng.choice(len(tab), n, p=[.52, .28, .20][:len(tab)])]; return h * (.50 + .58 * k ** .8 * rng.uniform(.88, 1.12, n))[:, None]


def genis(seed, tab):  # dut / cinar: iri, disli, yurek yaprak
    rng = np.random.default_rng(seed); t = Tuval(); I = iskelet(rng, 13, .37); Y = []
    for p, r in I: cizgi(t, p, r, 1.6, (92, 78, 56))
    for q, (p, r) in enumerate(I):
        u = np.linalg.norm(np.diff(p, axis=0), axis=1).sum(); n = max(3, int(u / (46 if q else 52)))
        for k in range(n + 1):
            f = (.10 if q else .22) + (1 - (.10 if q else .22)) * k / n; i = min(int(f * (len(p) - 1)), len(p) - 2); d = p[i + 1] - p[i]; b = np.arctan2(d[1], d[0]); s = 1 if (k + q) % 2 else -1; son = k == n; Y.append((p[i] + d * (f * (len(p) - 1) - i), b + (rng.normal(0, .25) if son else s * rng.uniform(.75, 1.25)), rng.uniform(80, 118) * (1 - .18 * f)))
    for i, c in zip(rng.permutation(len(Y)), renkler(rng, tab, len(Y))):
        p, b, L = Y[i]; g = yon(b + rng.normal(0, .3)) * L * .22; cizgi(t, [p, p + g * .5, p + g], 1.6, 1.1, c * 1.1); yaprak(t, p + g, b, L, rng.uniform(.66, .84), c, rng, 'yurek', .07, 4)
    return t


def tuylu(seed, tab, dal, aks, cift, L0, en, pro):  # disbudak / akasya: karsilikli yaprakciklar
    rng = np.random.default_rng(seed); t = Tuval(); I = iskelet(rng, dal, .25); Y = []
    for p, r in I: cizgi(t, p, r * .85, 1.4, (104, 94, 70))
    for q, (p, r) in enumerate(I):
        u = np.linalg.norm(np.diff(p, axis=0), axis=1).sum(); n = max(2, int(u / 92))
        for k in range(n + 1): f = .18 + .82 * k / n; i = min(int(f * (len(p) - 1)), len(p) - 2); d = p[i + 1] - p[i]; b = np.arctan2(d[1], d[0]); s = 1 if (k + q) % 2 else -1; Y.append((p[i] + d * (f * (len(p) - 1) - i), b + (rng.normal(0, .3) if k == n else s * rng.uniform(.6, 1.15)), aks * rng.uniform(.8, 1.15)))
    for i, c in zip(rng.permutation(len(Y)), renkler(rng, tab, len(Y))):
        p, b, A = Y[i]; o = egri(p, p + yon(b) * A, rng.normal(0, .07), cift + 2); cizgi(t, o, 1.6, .9, c * 1.15)
        for k in range(1, cift + 1):
            d = o[min(k + 1, len(o) - 1)] - o[k - 1]; e = np.arctan2(d[1], d[0])
            for s in (1, -1): yaprak(t, o[k], e + s * rng.uniform(.85, 1.15), L0 * rng.uniform(.85, 1.1) * (1 - .25 * abs(k / cift - .5)), en, c * rng.uniform(.90, 1.10), rng, pro, 0, 0, .22)
        d = o[-1] - o[-2]; yaprak(t, o[-1], np.arctan2(d[1], d[0]), L0, en, c, rng, pro, 0, 0, .22)
    return t


def igne(seed, tab):  # kizilcam: uzun ikili igneler
    rng = np.random.default_rng(seed); t = Tuval(); I = iskelet(rng, 11, .34, .10); Y = []
    for p, r in I: cizgi(t, p, r * 1.2, 2.2, (96, 76, 56))
    for q, (p, r) in enumerate(I):
        u = np.linalg.norm(np.diff(p, axis=0), axis=1).sum(); n = int(u / 3.4)
        for k in range(n):
            f = (.34 if q == 0 else .22) + (1 - (.34 if q == 0 else .22)) * k / n; i = min(int(f * (len(p) - 1)), len(p) - 2); d = p[i + 1] - p[i]; b = np.arctan2(d[1], d[0]); Y.append((p[i] + d * (f * (len(p) - 1) - i), b + rng.choice([-1, 1]) * abs(rng.normal(.55, .30)) * (1.15 - .6 * f), rng.uniform(84, 132)))
    for i, c in zip(rng.permutation(len(Y)), renkler(rng, tab, len(Y))):
        p, b, L = Y[i]; u, v = yon(b), yon(b + np.pi / 2); e = rng.normal(0, .05); o = np.asarray(p) + np.outer(np.linspace(0, L, 5), u) + np.outer(e * L * np.linspace(0, 1, 5) ** 2, v); z = np.outer(np.array([1.5, 1.7, 1.6, 1.2, .3]), v); t.cok(np.concatenate([o + z, (o - z)[::-1]]), c, np.clip(rng.normal(0, .35, 2), -.7, .7))
    return t


def pul(seed, tab):  # servi: tuy gibi ince pullu surgunler
    rng = np.random.default_rng(seed); t = Tuval(); Y = []
    for k in range(13):
        x = S * (.5 + .30 * (k / 12 - .5) * 2 * rng.uniform(.7, 1)); a = egri((S * .5 + (x - S * .5) * .35, S * .99), (x, S * (.10 + .30 * abs(k / 12 - .5) * 2 + rng.uniform(0, .12))), rng.normal(0, .04), 30); Y.append((rng.random() * .5, a, 6.0))
        for i in range(5, 28): d = a[i + 1] - a[i]; b = np.arctan2(d[1], d[0]); r = 92 * (1 - .55 * i / 28) * rng.uniform(.7, 1.15); s = 1 if i % 2 else -1; Y.append((.2 + rng.random(), egri(a[i], a[i] + yon(b + s * rng.uniform(.45, .75)) * r, s * -.06, 9), 5.2))
    Y.sort(key=lambda q: q[0]); C = renkler(rng, tab, len(Y))
    for (z, p, r), c in zip(Y, C):
        nr = np.clip(rng.normal(0, .3, 2), -.6, .6)
        for i in range(1, len(p)):
            d = p[i] - p[i - 1]; b = np.arctan2(d[1], d[0])
            for s in (1, -1): q = p[i] + yon(b + s * .62) * r * 3.1; w = yon(b + s * .62 + np.pi / 2) * r * .72; t.cok([p[i] - w, p[i] + (q - p[i]) * .6 - w * .9, q, p[i] + (q - p[i]) * .6 + w * .9, p[i] + w], c * rng.uniform(.88, 1.14), nr)
        cizgi(t, p, r * .55, 1.5, c * 1.12)
    return t


def zakkum(seed, tab, cicek):
    rng = np.random.default_rng(seed); t = Tuval(); Y, U = [], []
    for k in range(9):
        f = k / 8 - .5; a = egri((S * (.5 + f * .22), S * .995), (S * (.5 + f * .78), S * (.16 + .22 * abs(f) * 2 + rng.uniform(0, .10))), -f * .10, 22); cizgi(t, a, 5.5, 2.4, (112, 106, 78)); U.append(a[-1])
        for i in range(4, 22, 2):
            d = a[min(i + 1, 21)] - a[i - 1]; b = np.arctan2(d[1], d[0])
            for s in (-1, 1, 0) if i > 18 else (-1, 1): Y.append((a[i], b + s * rng.uniform(.45, .85) + rng.normal(0, .1), rng.uniform(112, 168)))
    for i, c in zip(rng.permutation(len(Y)), renkler(rng, tab, len(Y))): p, b, L = Y[i]; yaprak(t, p, b, L, rng.uniform(.15, .20), c, rng, 'mizrak', 0, 0, .30)
    if cicek:
        for p in U:
            for _ in range(rng.integers(6, 11)):
                q = p + rng.normal(0, 30, 2) + [0, 14]; r = rng.uniform(15, 21); c = np.float32([(214, 92, 128), (228, 132, 160), (204, 74, 112)][rng.integers(3)]) * rng.uniform(.85, 1.05); a0 = rng.random() * 6.28; t.golge([q + yon(k * .785) * r * 1.4 + [3, 7] for k in range(8)], .3)
                for k in range(5): yaprak(t, q, a0 + k * 1.2566, r * 1.35, .95, c * rng.uniform(.92, 1.08), rng, 'oval', 0, 0, 0)
                t.cok([q + yon(k * .785) * r * .22 for k in range(8)], (240, 214, 150))
    return t


def kume(seed, T, n=22, olcek=.52):  # orta uzaklik icin surgunlerden kume
    rng = np.random.default_rng(seed); t = Tuval()
    for k in range(n):
        f = k / (n - 1); b = rng.random() * 6.283; s = T[k % len(T)]; b = k * 2.4 + rng.normal(0, .3); o = olcek * rng.uniform(.84, 1.04) * (1.0 - .42 * max(f - .55, 0) / .45); bas = np.array([S / 2, S / 2]) - yon(b) * S * o * (.10 + .34 * f) + rng.normal(0, S * .03, 2); a = b + np.pi / 2; ca, sa = np.cos(a), np.sin(a)
        M = np.float32([[o * ca, -o * sa, 0], [o * sa, o * ca, 0]]); M[:, 2] = bas - M[:, :2] @ np.array([S * .5, S * .98]); w = lambda g: cv2.warpAffine(g, M, (S, S), flags=cv2.INTER_AREA if o < .5 else cv2.INTER_LINEAR)
        m = w(s.a)[..., None]; g = cv2.warpAffine(s.a, M + np.float32([[0, 0, 10], [0, 0, 20]]), (S, S))[..., None]; t.c *= 1 - .45 * cv2.GaussianBlur(g, (0, 0), 6)[..., None]; c = w(s.c * s.a) / np.maximum(m, .05); nr = w(s.n * s.a) / np.maximum(m, .05); nr = np.dstack([nr[..., 0] * ca - nr[..., 1] * sa, nr[..., 0] * sa + nr[..., 1] * ca]) + yon(b) * .25
        t.c += (c * (.62 + .46 * f) - t.c) * m; t.n += (nr - t.n) * m; t.a = np.maximum(t.a, m)
    return t


def bitir(t):
    a = cv2.resize(t.a, (H, H), interpolation=cv2.INTER_AREA)[..., None]; c = cv2.resize(t.c * t.a, (H, H), interpolation=cv2.INTER_AREA) / np.maximum(a, 1e-3); n = cv2.resize(t.n * t.a, (H, H), interpolation=cv2.INTER_AREA) / np.maximum(a, 1e-3)
    for g in (c, n):  # saydam yerlere komsu renk yayilir
        w = (a > .5).astype(np.float32); y = np.zeros_like(g); yw = np.zeros_like(a)
        for s in (2, 6, 20, 80): z = cv2.GaussianBlur(w, (0, 0), s)[..., None]; k = (yw < .5) & (z > .02); y = np.where(k, cv2.GaussianBlur(g * w, (0, 0), s) / np.maximum(z, 1e-4), y); yw = np.where(k, 1, yw)
        g[:] = np.where(a > .5, g, np.where(yw > 0, y, (g * w).sum((0, 1)) / max(w.sum(), 1)))
    b = 6; a[:b] = a[-0 or H:] if False else 0; a[:, :b] = 0; a[:, -b:] = 0; a[-1:] = 0
    return np.dstack([c, a * 255]).clip(0, 255), np.dstack([n[..., 0] * .5 + .5, -n[..., 1] * .5 + .5, np.sqrt(np.clip(1 - (n ** 2).sum(-1), .05, 1)) * .5 + .5]).clip(0, 1) * 255


DUT, DIS, AKA, CAM, SER, ZAK = [(76, 104, 42), (98, 122, 52), (58, 84, 38)], [(80, 104, 48), (100, 122, 58), (62, 86, 42)], [(100, 126, 54), (124, 146, 66), (78, 104, 46)], [(70, 92, 50), (92, 108, 60), (52, 74, 42)], [(48, 66, 36), (62, 78, 42), (38, 54, 32)], [(74, 98, 52), (94, 116, 62), (58, 82, 44)]
G = [genis(1, DUT), genis(2, DUT), tuylu(3, DIS, 7, 200, 5, 84, .36, 'mizrak'), tuylu(4, DIS, 7, 200, 5, 84, .36, 'mizrak'), tuylu(5, AKA, 9, 168, 8, 42, .54, 'oval'), tuylu(6, AKA, 9, 168, 8, 42, .54, 'oval'), igne(7, CAM), igne(8, CAM), pul(9, SER), pul(10, SER), zakkum(11, ZAK, True), zakkum(12, ZAK, False)]
G += [kume(13, G[0:2]), kume(14, G[2:4]), kume(15, G[6:8]), kume(16, G[4:6])]
at, an = np.zeros((H * 4, H * 4, 4), np.uint8), np.zeros((H * 4, H * 4, 3), np.uint8)
for i, t in enumerate(G):
    q = (slice(i // 4 * H, i // 4 * H + H), slice(i % 4 * H, i % 4 * H + H)); c, n = bitir(t); at[q], an[q] = c.astype(np.uint8), n.astype(np.uint8); print(i, 'doluluk %.2f' % (c[..., 3] > 100).mean())
Image.fromarray(at, 'RGBA').save(f'{OUT}/yaprak.png', compress_level=4); Image.fromarray(an, 'RGB').save(f'{OUT}/yaprak_n.png', compress_level=4)

# --- agac kabugu: boyuna catlaklar (1 m x 1 m, her yone doseli); alfa: yukseklik
N = 1024; rng = np.random.default_rng(5); fy, fx = np.abs(np.fft.fftfreq(N)[:, None] * N), np.fft.rfftfreq(N)[None] * N


def gur(beta, ex, ey, lo, seed):
    f = np.hypot(fx * ex, fy * ey); f[0, 0] = 1; A = f ** -beta; A[f < lo] = 0; A[0, 0] = 0; r = np.fft.irfft2(np.fft.rfft2(np.random.default_rng(seed).standard_normal((N, N))) * A, s=(N, N)); return ((r - r.mean()) / r.std()).astype(np.float32)


yy, xx = np.mgrid[0:N, 0:N].astype(np.float32); kx = gur(1.6, 1, 1, 1, 1) * 14; kay = lambda g: cv2.remap(g, (xx + kx) % N, yy, cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP)
c1, c2 = kay(gur(1.5, 1, 4.5, 9, 2)), kay(gur(1.3, 1, 3.2, 26, 3)); h = np.clip(np.abs(c1) * 1.15, 0, 1) ** .55 * .75 + np.clip(np.abs(c2), 0, 1) ** .6 * .25; h += gur(.9, 1, 1, 40, 4) * .035; h = np.clip(h, 0, 1); b = gur(1.7, 1, 1.5, 2, 6)
r = np.float32([42, 34, 27]) + (np.float32([150, 138, 122]) - np.float32([42, 34, 27])) * (h ** 1.15)[..., None]; r *= (1 + .10 * b + .05 * gur(.6, 1, 1, 60, 7))[..., None]; k = np.clip((gur(1.8, 1, 1, 2, 8) - .9) * 1.4, 0, 1)[..., None]; r = r * (1 - k * .5) + np.float32([132, 138, 108]) * k * .5 * (.6 + .6 * h[..., None])
Image.fromarray(np.dstack([r.clip(0, 255), h * 255]).astype(np.uint8), 'RGBA').save(f'{OUT}/kabuk.png', compress_level=4)
dx, dy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 5, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 5; l = np.sqrt(dx * dx + dy * dy + 1); Image.fromarray((np.dstack([-dx / l, dy / l, 1 / l]) * 127.5 + 127.5).astype(np.uint8), 'RGB').save(f'{OUT}/kabuk_n.png', compress_level=4)
