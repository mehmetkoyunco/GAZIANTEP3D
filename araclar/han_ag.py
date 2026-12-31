# Hanlar ve Bakircilar Carsisi icin yapi parcalari: gozlu cephe, kemer, tonoz, sacak, kiremit cati, dukkan gozu, doseme. Dunya eksenleri: x dogu, z guney, y yukari.
import math
import numpy as np
from kale_ag import *
from han_kat import *
KAT.update({k: v + 32 for k, v in list(KAT.items())}); KAT.update({'toprak_': KAT['toprak'], 'k_cakil': KAT['cakil']}); KAT.update(HKAT); KAT['beton'] = 254      # 0-31: han dokulari, 32-47: kale dokulari, 254: perdahli beton ve siva, 255: duz renk
dz = lambda *a: np.array(a, float)
def u3(p, y): return dz(p[0], y, p[1])
def yon(a, b): d = dz(*b[:2]) - dz(*a[:2]); L = float(np.hypot(*d)); d = d / L; return d, dz(-d[1], d[0]), L
def ara(a, b, t): return dz(*a) + (dz(*b) - dz(*a)) * t
# isaretler (CUSTOM0.w): 0 olagan, 1 hep yanan ampul, 2 gece yanan ampul, 3 isik geciren ortu, 4 kumas, 5 yazi, 6 cam
AMPUL, GECE, SEFFAF, KUMAS, YAZILI, CAMLI, CAMGEC = [k / 255 for k in (1, 2, 3, 4, 5, 6, 7)]          # CAMGEC: isik hesabinda gun isigini geciren cam


# ---------------------------------------------------------------- hizli ekleme (binlerce kucuk parca icin; sonuc kale_ag.Ag ile ayni)
_IK = {}
class Hizli(Ag):
    def ham_(s, P, N, U, C, k, T): s.P.append(P); s.N.append(N); s.U.append(U); s.C.append(C); s.K.append(np.tile(k, (len(P), 1))); s.T.append(T + s.n); s.n += len(P)
    def oz_(s, kat, puruz, metal, isik): metal = s.kir if metal == 0 and kat != DUZ else metal; return np.array([KAT.get(kat, kat), round(puruz * 255), round(metal * 255), round(isik * 255)], np.uint8)
    def ekle(s, P, n, U, kat, renk=(1, 1, 1), ao=1., puruz=1., metal=0., isik=1.):
        P = np.asarray(P, np.float32); m = len(P); n = np.asarray(n, np.float32); N = np.tile(n, (m, 1)) if n.ndim == 1 else n; q = n.tolist() if n.ndim == 1 else n.mean(0).tolist(); L = P.tolist(); a, b, c = L[0]; x = y = z = 0.
        for i in range(1, m - 1): d, e, f = L[i][0] - a, L[i][1] - b, L[i][2] - c; g, h, j = L[i + 1][0] - a, L[i + 1][1] - b, L[i + 1][2] - c; x += e * j - f * h; y += f * g - d * j; z += d * h - e * g
        t = x * q[0] + y * q[1] + z * q[2] > 0; T = _IK.get((m, t))
        if T is None: T = _IK[(m, t)] = np.array([(0, i + 1, i) if t else (0, i, i + 1) for i in range(1, m - 1)])
        k = 1 if kat == DUZ else .8; C = np.empty((m, 4), np.float32); C[:, 0], C[:, 1], C[:, 2] = renk[0] * k, renk[1] * k, renk[2] * k; C[:, 3] = ao; s.ham_(P, N, np.asarray(U, np.float32), C, s.oz_(kat, puruz, metal, isik), T)
    def kutu(s, m, boy, X=(1, 0, 0), kat=DUZ, renk=(1, 1, 1), Y=(0, 1, 0), alt=True, ao=1., puruz=1., metal=0., isik=1., boyuna=False):
        cr = lambda a, b: (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]); nr = lambda a: (lambda l: (a[0] / l, a[1] / l, a[2] / l))(math.sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2])); X = nr([float(v) for v in X]); Y = [float(v) for v in Y]; Z = nr(cr(X, Y)); N, M = nr(cr(Z, X)), nr(cr(Y, Z)); w, h, d = (float(v) / 2 for v in boy); X, Y, Z, N, M, m = (np.array(v, float) for v in (X, Y, Z, N, M, m))
        n = np.stack([Z, -Z, M, -M, N, -N]); p = np.stack([X, -X, -Z, Z, X, X]); q = np.stack([Y, Y, Y, Y, -Z, Z]); bp = np.array([w, w, d, d, w, w])[:, None] * _S[0]; bq = np.array([h, h, h, h, d, d])[:, None] * _S[1]; o = np.stack([Z * d, Z * -d, X * w, X * -w, Y * h, Y * -h])
        P = (m + o)[:, None] + p[:, None] * bp[..., None] + q[:, None] * bq[..., None]; U = np.stack([(p @ m)[:, None] + bp, -((q @ m)[:, None] + bq)], -1) / OLCEK
        if boyuna: U = U[..., ::-1]
        k = 1 if kat == DUZ else .8; C = np.empty((24, 4), np.float32); C[:, 0], C[:, 1], C[:, 2] = renk[0] * k, renk[1] * k, renk[2] * k; C[:, 3] = ao; s.ham_(P.reshape(24, 3).astype(np.float32), np.repeat(n, 4, 0).astype(np.float32), U.reshape(24, 2).astype(np.float32), C, s.oz_(kat, puruz, metal, isik), _KT)
    def boru(s, a, b, r, renk, seg=6, r1=None, uc=False, puruz=1., metal=0., isik=1.):
        a, b = np.asarray(a, float), np.asarray(b, float); e = b - a; l = math.sqrt(e @ e)
        if l < 1e-6: return
        e = e / l; X = np.array([-e[2], 0, e[0]]) if abs(e[1]) < .9 else np.array([0, e[2], -e[1]]); X = X / math.sqrt(X @ X); Y = np.array([e[1] * X[2] - e[2] * X[1], e[2] * X[0] - e[0] * X[2], e[0] * X[1] - e[1] * X[0]]); r1 = r if r1 is None else r1; t = np.arange(seg + 1) * 2 * np.pi / seg; D = X * np.cos(t)[:, None] + Y * np.sin(t)[:, None]; T = _IK.get(('b', seg))
        if T is None: i = np.arange(seg); T = np.concatenate([np.stack([i, i + 1, i + seg + 1], -1), np.stack([i + 1, i + seg + 2, i + seg + 1], -1)]); P0 = np.concatenate([D, D + e]); w = np.cross(P0[1] - P0[0], P0[seg + 1] - P0[0]) @ D[0]; T = T[:, [0, 2, 1]] if w > 0 else T; _IK[('b', seg)] = T
        C = np.empty((2 * seg + 2, 4), np.float32); C[:, 0], C[:, 1], C[:, 2] = renk[:3]; C[:, 3] = 1; s.ham_(np.concatenate([a + D * r, b + D * r1]).astype(np.float32), np.concatenate([D, D]).astype(np.float32), np.zeros((2 * seg + 2, 2), np.float32), C, s.oz_(DUZ, puruz, metal, isik), T)
        if uc: [s.ekle(q + D[:-1] * k, n, [(0, 0)] * seg, DUZ, renk, puruz=puruz, metal=metal, isik=isik) for q, n, k in ((a, -e, r), (b, e, r1))]
_S = (np.array([-1., 1, 1, -1]), np.array([-1., -1, 1, 1])); _KT = np.concatenate([np.array([(0, 2, 1), (0, 3, 2)]) + 4 * i for i in range(6)])
def icte(P, x, z):
    r = False; j = len(P) - 1
    for i in range(len(P)):
        a, b = P[i], P[j]
        if (a[1] > z) != (b[1] > z) and x < (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1]) + a[0]: r = not r
        j = i
    return r


class Yapi:
    """T: ana ag, Y: yakindan gorunen ince isler, C: kiremit yuzeyleri, L: lambalar [x, y, z, guc, tur], TV: tavanlar (cokgen, y), E: carpisma parcalari, M: esya"""
    def __init__(s): s.T, s.Y, s.C, s.L, s.TV, s.E, s.M = Hizli(), Hizli(), [], [], [], [], []; s.T.kir = .25; s.Y.kir = .1; s.ZP = []


G = Yapi()
def _cr(a, b): a0, a1, a2 = a.tolist(); b0, b1, b2 = b.tolist(); return np.array([a1 * b2 - a2 * b1, a2 * b0 - a0 * b2, a0 * b1 - a1 * b0])
def dort(P, renk=(1, 1, 1), n=None, kat=DUZ, U=None, ag=None, ozel=0., ao=1., **o):
    """cokgen; n: bakmasi gereken yaklasik yon"""
    P = [np.asarray(p, float) for p in P]; k = _cr(P[1] - P[0], P[2] - P[0]); m = math.sqrt(k @ k)
    if m < 1e-9 and len(P) > 3: k = _cr(P[2] - P[0], P[3] - P[0]); m = math.sqrt(k @ k)
    if m < 1e-9: return
    k = k / m
    if n is not None and k @ np.asarray(n, float) < 0: k = -k
    if U is None:
        X = dz(1, 0, 0) if abs(k[1]) > .95 else dz(k[2], 0, -k[0]); X = X / math.sqrt(X @ X); Yy = _cr(k, X); U = [(p @ X / OLCEK, -(p @ Yy) / OLCEK) for p in P]
    (ag or G.T).ekle(P, k, U, kat, renk, ao, isik=ozel, **o)
def kutu(c, d, boy, renk, kat=DUZ, ag=None, ozel=0., Y=(0, 1, 0), boyuna=False, **o):
    """c merkez, d en yonu (plan ya da 3B), boy (en, yuk, derin). boyuna: ahsap damari en boyunca"""
    (ag or G.T).kutu(c, boy, X=(d[0], 0, d[1]) if len(d) == 2 else d, kat=kat, renk=renk, Y=Y, isik=ozel, boyuna=boyuna, **o)
def tel(a, b, r, renk=(.10, .10, .11), seg=5, ag=None, puruz=.5, metal=.6, ozel=0., r1=None, uc=False): (ag or G.Y).boru(a, b, r, renk, seg, r1=r1, uc=uc, puruz=puruz, metal=metal, isik=ozel)
def egri(P, r, renk, seg=5, **o): [tel(p, q, r, renk, seg, **o) for p, q in zip(P, P[1:])]


# ---------------------------------------------------------------- kemer
def kemer_egri(g, kb, tip, m=17):
    """kemer ic egrisi: x -g/2..g/2, y tepeye gore (0 tepe, -kb uzengi)"""
    q = np.sin(np.linspace(-np.pi / 2, np.pi / 2, m)) if tip != 'sivri' else np.r_[-np.cos(np.linspace(0, np.pi / 2, m // 2 + 1)), np.cos(np.linspace(np.pi / 2, 0, m // 2 + 1))[1:]]
    y = (np.maximum(0, 1 - np.abs(q) ** 1.6) ** .62 if tip == 'sivri' else np.sqrt(np.maximum(0, 1 - q * q))); return q * g / 2, -kb * (1 - y)
def ac(s, g, y, h, tip='cam', kemer=None, kb=None, de=.32, sove=.0, renkler=None, **e):
    """duvarda goz: s merkez, g en, y alt kot, h boy. tip: cam, kapi, kepenk, bos, nis. kemer: None, yuvarlak, basik, sivri. sove: tas cerceve eni"""
    kb = kb if kb is not None else 0 if not kemer else g / 2 if kemer == 'yuvarlak' else g * .62 if kemer == 'sivri' else g * .16
    return dict(s=s, g=g, y=y, h=h, tip=tip, kemer=kemer, kb=kb, de=de, sove=sove, renkler=renkler, **e)


def cephe(a, b, y0, y1, kat, O=(), renk=(1, 1, 1), ag=None, u0=0., adim=3.2, ickat=None, **ek):
    """a'dan b'ye duvar, dis yuz sagda. y0, y1: sayi ya da (a'daki, b'deki)"""
    y0 = y0 if np.ndim(y0) else (y0, y0); y1 = y1 if np.ndim(y1) else (y1, y1); g = ag or G.T; D = []; d, n, L = yon(a, b)
    for o in O:
        e = dict(s=o['s'], g=o['g'], alt=o['y'], boy=o['h'], derin=o['de'], acik=True, renk=o.get('ic', tuple(.92 * c for c in renk)), kat=ickat or kat)
        if o['kemer']: e.update(kemer='sivri' if o['kemer'] == 'sivri' else 'yuvarlak', kemer_boy=o['kb'], **({} if o['kemer'] == 'sivri' else {'dilim': 17 if o['g'] > 1.2 else 11}))
        D.append(e)
    g.duvar(a, b, y0[0], y0[1], y1[0], y1[1], kat, u0, renk, D, adim=adim, ust_uste=True, **ek)
    for o in O: goz(dz(*a[:2]) + d * o['s'], d, n, o, kat, renk)


def sove_tas(c, d, n, o, w, on=.025, kat='pursefa', renkler=((1, 1, 1),), boy=.30, yan=True, ag=None, dip=None):
    """gozun cevresindeki kemer ve sove taslari; renkler sirayla doner"""
    D3, N3 = dz(d[0], 0, d[1]), dz(n[0], 0, n[1]); f = lambda x, y, q=0.: u3(c, y) + D3 * x + N3 * q; g, tp = o['g'] / 2, o['y'] + o['h']; k = len(renkler); kt_ = lambda r: r[3] if len(r) > 3 else kat; y0 = o['y'] if dip is None else dip
    if o['kemer']:
        m = max(7, int(round(o['g'] * (2.2 if o['kemer'] != 'basik' else 1.4) / .24)) | 1); x, y = kemer_egri(o['g'], o['kb'], o['kemer'], 6 * m + 1); s = np.r_[0, np.cumsum(np.hypot(np.diff(x), np.diff(y)))]; t = np.linspace(0, s[-1], 2 * m + 1); X, Yv = np.interp(t, s, x), np.interp(t, s, y) + tp
        tx, ty = np.gradient(X), np.gradient(Yv); l = np.hypot(tx, ty); nx, ny = -ty / l, tx / l
        if o['kemer'] != 'basik': nx[0], ny[0], nx[-1], ny[-1] = -1, 0, 1, 0
        for i in range(m):
            r_ = renkler[(i + (k > 1) * (m // 2) % 2) % k]; r, kk = r_[:3], kt_(r_)
            for j in (2 * i, 2 * i + 1):
                P = [(X[j], Yv[j]), (X[j + 1], Yv[j + 1]), (X[j + 1] + nx[j + 1] * w, Yv[j + 1] + ny[j + 1] * w), (X[j] + nx[j] * w, Yv[j] + ny[j] * w)]; dort([f(*p, on) for p in P], r, N3, kk, ag=ag); dort([f(*P[0], on), f(*P[1], on), f(*P[1], -.01), f(*P[0], -.01)], r, dz(0, -1, 0), kk, ag=ag); dort([f(*P[3], on), f(*P[2], on), f(*P[2], -.01), f(*P[3], -.01)], r, dz(0, 1, 0), kk, ag=ag)
        yu = tp - o['kb']
    else: yu = tp; kk = kt_(renkler[0]); renkler = [tuple(renkler[0][:3])] + list(renkler[1:]); dort([f(-g - w, tp, on), f(g + w, tp, on), f(g + w, tp + w, on), f(-g - w, tp + w, on)], renkler[0], N3, kk, ag=ag); dort([f(-g - w, tp + w, on), f(g + w, tp + w, on), f(g + w, tp + w, -.01), f(-g - w, tp + w, -.01)], renkler[0], (0, 1, 0), kk, ag=ag); dort([f(-g, tp, on), f(g, tp, on), f(g, tp, -.01), f(-g, tp, -.01)], renkler[0], (0, -1, 0), kk, ag=ag)
    if yan and yu - y0 > .1:
        m = max(1, round((yu - y0) / boy)); h = (yu - y0) / m
        for i in range(m):
            r_ = renkler[(m - 1 - i + 1) % k]; r, kk = r_[:3], kt_(r_); e = w * (1.25 if i % 2 else .95) if k == 1 else w
            for q in (-1, 1): x0, x1 = sorted((q * g, q * (g + e))); ya, yb = y0 + i * h, y0 + i * h + h; dort([f(x0, ya, on), f(x1, ya, on), f(x1, yb, on), f(x0, yb, on)], r, N3, kk, ag=ag); dort([f(q * g, ya, on), f(q * g, yb, on), f(q * g, yb, -.01), f(q * g, ya, -.01)], r, -D3 * q, kk, ag=ag); dort([f(q * (g + e), ya, on), f(q * (g + e), yb, on), f(q * (g + e), yb, -.01), f(q * (g + e), ya, -.01)], r, D3 * q, kk, ag=ag)


KAH, KOYU, YESIL = (.86, .66, .50), (.64, .50, .40), (.46, .62, .53)
def pano(c, d, n, w, h, renk, goz_=(1, 3), kal=.045, kat='ahsap', ag=None, cam=None):
    """c: alt orta nokta (3B). Tablali kapi/kepenk kanadi; cam: ustteki kac sira camli"""
    D3, N3 = dz(d[0], 0, d[1]), dz(n[0], 0, n[1]); ag = ag or G.Y; f = lambda x, y, q=0.: c + D3 * x + dz(0, y, 0) + N3 * q; kutu(f(0, h / 2), d, (w, h, kal), tuple(.86 * v for v in renk), kat, ag); sx, sy = goz_; b = .075; o = kal / 2 + .012
    for i in range(sx + 1): x = -w / 2 + b / 2 + i * (w - b) / sx; kutu(f(x, h / 2, o), d, (b, h, .024), renk, kat, ag)
    for j in range(sy + 1): y = b / 2 + j * (h - b) / sy; kutu(f(0, y, o), d, (w, b * (1.7 if j == 0 else 1), .024), renk, kat, ag, boyuna=True)
    for i in range(sx):
        for j in range(sy):
            x, y = -w / 2 + b / 2 + (i + .5) * (w - b) / sx, b / 2 + (j + .5) * (h - b) / sy; e, k = (w - b) / sx - b - .05, (h - b) / sy - b - .05
            if e > .05 and k > .05:
                if cam and j >= sy - cam: dort([f(x - e / 2 - .02, y - k / 2 - .02, kal / 2 + .004), f(x + e / 2 + .02, y - k / 2 - .02, kal / 2 + .004), f(x + e / 2 + .02, y + k / 2 + .02, kal / 2 + .004), f(x - e / 2 - .02, y + k / 2 + .02, kal / 2 + .004)], (.09, .10, .11), N3, DUZ, ag=ag, ozel=CAMLI, puruz=.08)
                else: kutu(f(x, y, kal / 2 + .004), d, (e, k, .012), tuple(1.08 * v for v in renk), kat, ag)


def goz(c, d, n, o, kat, renk):
    """acilan gozun icini doldurur: dograma, cam, demir, kapi"""
    D3, N3 = dz(d[0], 0, d[1]), dz(n[0], 0, n[1]); f = lambda x, y, q=0.: u3(c, y) + D3 * x - N3 * q; g, y, h, kb, tip, de = o['g'], o['y'], o['h'], o['kb'], o['tip'], o['de']; w = g / 2; ys = y + h - kb; cr = o.get('cer', KAH)
    if o['sove']: sove_tas(c, d, n, o, o['sove'], o.get('on', .02), o.get('sk', kat), o['renkler'] or (tuple(1.04 * v for v in renk),))
    if tip in ('cam', 'nis'):
        kutu(f(0, y - .05, -.02 + de * .25), d, (g + .16, .10, de * .5 + .12), tuple(.96 * v for v in renk), o.get('sk', kat))
    ex, ey = kemer_egri(g, kb, o['kemer'], 13) if o['kemer'] else (np.array([-w, w]), np.array([0., 0.])); q = de - .02; ust = [f(x, y + h + v, q) for x, v in zip(ex, ey)]; taban = [f(-w, y, q)] + ust + [f(w, y, q)]
    if tip == 'nis': dort(taban, renk, N3, kat); return
    if tip == 'bos': return
    if tip == 'cam':
        dort(taban, o.get('cam', (.17, .18, .18)), N3, DUZ, ozel=CAMLI, puruz=.07); b = .06; k = o.get('kanat', 2 if g > .8 else 1)
        for i in range(k + 1): x = -w + b / 2 + i * (g - b) / k; kutu(f(x, (y + ys) / 2, q - .03), d, (b, ys - y, .06), cr, 'ahsap', G.Y)
        for v in [y + b / 2, ys] + ([y + (ys - y) * .62] if ys - y > 1.1 else []): kutu(f(0, v, q - .03), d, (g, b, .055), cr, 'ahsap', G.Y, boyuna=True)
        if o['kemer']:
            for x0, x1, v0, v1 in zip(ex, ex[1:], ey, ey[1:]): dort([f(x0, y + h + v0, q - .05), f(x1, y + h + v1, q - .05), f(x1 * .90, y + h + v1 - b * (1 if kb > .3 else .7), q - .05), f(x0 * .90, y + h + v0 - b * (1 if kb > .3 else .7), q - .05)], cr, N3, 'ahsap', ag=G.Y)
            if kb > .35: [kutu(f(0, ys + kb * .45, q - .03), d, (.05, kb * .9, .05), cr, 'ahsap', G.Y)]
    elif tip in ('kapi', 'kepenk'):
        dort(taban, (.06, .05, .045), N3, DUZ); k = o.get('kanat', 2 if g > 1.0 else 1); e = g / k
        for i in range(k): pano(f(-w + e * (i + .5), y + .01, q - .04), d, n, e - .015, ys - y - .01, cr, o.get('goz_', (1, 3)), ag=G.Y, cam=o.get('camli'))
        if kb > .12: dort([f(x * .985, y + h + v - .01, q - .05) for x, v in zip(ex, ey)], (.07, .08, .09) if o.get('ustcam', True) else cr, N3, DUZ if o.get('ustcam', True) else 'ahsap', ag=G.Y, puruz=.1, ozel=CAMLI if o.get('ustcam', True) else 0.); kutu(f(0, ys, q - .05), d, (g, .08, .08), cr, 'ahsap', G.Y, boyuna=True)
    if o.get('demir'):
        r = .011; z = o.get('demir_q', .05); dm = o.get('demir_renk', (.09, .085, .08)); dmm = .05 if dm[0] > .3 else .5; nx = max(2, round(g / .15)); ny = max(2, round(h / o.get('demir_ara', .32)))
        for i in range(1, nx): x = -w + i * g / nx; yt = y + h + float(np.interp(x, ex, ey)); tel(f(x, y, z), f(x, yt, z), r, dm, 4, metal=dmm)
        for j in range(1, ny + 1):
            v = y + j * h / (ny + 1); xe = w if v <= ys else float(np.interp(v - y - h, ey[len(ey) // 2:][::-1], ex[len(ex) // 2:][::-1])); tel(f(-xe, v, z), f(xe, v, z), r * 1.15, dm, 4, metal=dmm)


# ---------------------------------------------------------------- tonoz, kemerli gecit, doseme, tavan
def tonoz(a0, a1, b0, b1, ys, kb, tip='yuvarlak', kat='pursefa', renk=(1, 1, 1), m=16, adim=1.6, kaburga=None, uclar=(False, False)):
    """a0->a1 sol, b0->b1 sag uzengi cizgisi (plan); ys: uzengi kotu (bas, son); ici gorunur"""
    ys = ys if np.ndim(ys) else (ys, ys); q, y = kemer_egri(2., 1., tip, m + 1); q = (q + 1) / 2; y = (y + 1) * kb; s = np.r_[0, np.cumsum(np.hypot(np.diff(q) * np.hypot(*(dz(*b0) - dz(*a0))), np.diff(y)))]; L = np.hypot(*(ara(a1, b1, .5) - ara(a0, b0, .5))); k = max(1, round(L / adim))
    f = lambda t, i: u3(ara(ara(a0, a1, t), ara(b0, b1, t), q[i]), ys[0] + (ys[1] - ys[0]) * t + y[i])
    for j in range(k):
        t0, t1 = j / k, (j + 1) / k; o = ara(ara(a0, a1, (t0 + t1) / 2), ara(b0, b1, (t0 + t1) / 2), .5)
        for i in range(m): P = [f(t0, i), f(t0, i + 1), f(t1, i + 1), f(t1, i)]; c = sum(P) / 4; dort(P, renk, u3(o, ys[0] - .5) - c, kat, U=[(t0 * L / OLCEK, s[i] / OLCEK), (t0 * L / OLCEK, s[i + 1] / OLCEK), (t1 * L / OLCEK, s[i + 1] / OLCEK), (t1 * L / OLCEK, s[i] / OLCEK)])
    for t in kaburga or ():                          # takviye kemeri: tonozdan asagi cikinti
        e = .30 / L; g0, g1 = max(0, t - e), min(1, t + e); h = lambda tt, i, r: (lambda p, w: p + (w - p) * r)(f(tt, i), u3(ara(ara(a0, a1, tt), ara(b0, b1, tt), .5), ys[0] + (ys[1] - ys[0]) * tt + kb * .15))
        for i in range(m):
            c = u3(ara(ara(a0, a1, t), ara(b0, b1, t), .5), ys[0]); P = [h(g0, i, .055), h(g0, i + 1, .055), h(g1, i + 1, .055), h(g1, i, .055)]; dort(P, tuple(1.05 * v for v in renk), c - sum(P) / 4, kat, U=[(0, s[i] / OLCEK), (0, s[i + 1] / OLCEK), (.6 / OLCEK, s[i + 1] / OLCEK), (.6 / OLCEK, s[i] / OLCEK)])
            for tt, sg in ((g0, -1), (g1, 1)): ya = u3(ara(ara(a0, a1, 1), ara(b0, b1, 1), .5) - ara(ara(a0, a1, 0), ara(b0, b1, 0), .5), 0) * sg; dort([f(tt, i), f(tt, i + 1), h(tt, i + 1, .055), h(tt, i, .055)], renk, ya, kat)


YER = {}
def yer_kur(Y5, x0, z0): YER.update(Y=Y5, x0=x0, z0=z0)
def yer(x, z): return ornek(YER['Y'], YER['x0'], YER['z0'], 5., x, z)
def yk(p): return float(globals()['yer'](p[0], p[1]))
def zemin(P, kat, renk=(1, 1, 1), h=.7, dy=.02, delik=(), U=None, kot=None, yon_=None, ag=None, **o):
    """arazinin ustune oturan doseme; yon_: desenin yonu (plan birim vektoru)"""
    h = h if kot is not None else 5. / max(1, round(5. / h))                  # araziyi izleyen doseme 5 m'lik karelere tam oturur: iki yuzey kosut, arazi hicbir yerden tasmaz
    P = np.asarray(P, float); ag is None and G.ZP.append((P, [np.asarray(q, float) for q in delik])); x0, z0 = np.floor(P.min(0) / h - 1) * h; nx, nz = (np.ceil((P.max(0) - [x0, z0]) / h) + 2).astype(int); X, Z = np.meshgrid(x0 + np.arange(nx) * h, z0 + np.arange(nz) * h); Yg = yer(X, Z) + dy if kot is None else np.full(X.shape, float(kot)); p, t, *_ = bolge_ag([P] + [np.asarray(q, float) for q in delik], Yg, x0, z0, h)
    if not len(t): return
    d = dz(*(yon_ if yon_ is not None else (1, 0))); g = ag or G.T; U = np.column_stack([p[:, 0] * d[0] + p[:, 2] * d[1], -p[:, 0] * d[1] + p[:, 2] * d[0]]) / OLCEK; m = len(p); C = np.zeros((m, 4), np.float32); C[:, :3] = np.asarray(renk) * .8; C[:, 3] = 1; g.P.append(p); g.N.append(np.tile(np.float32([0, 1, 0]), (m, 1))); g.U.append(U.astype(np.float32)); g.C.append(C); g.K.append(np.tile(np.array([KAT[kat], 255, round(o.get('kir', .2) * 255), 0], np.uint8), (m, 1))); g.T.append(t + g.n); g.n += m
def tavan(P, y, kat='lambri', renk=(.55, .38, .27), ag=None, h=1.6):
    """duz tavan, alttan gorunur"""
    P = [tuple(p) for p in P]
    for t in ucgenle(P): dort([u3(P[i], y) for i in t], renk, (0, -1, 0), kat, ag=ag)
def ortu(P, y, isik=.22): G.TV.append(([list(map(float, p[:2])) for p in P], float(y), True, isik))      # kamera ve yagmur icin: bu alanin ustu kapali


# ---------------------------------------------------------------- cati ve sacak
KIREMIT = [(.80, .62, .52), (.86, .66, .54), (.74, .60, .52), (.82, .58, .46)]
def kiremit(P, n, ax, renk=KIREMIT[0], tur=255):
    """cati duzlemi (3B cokgen); ax: sacak boyunca plan yonu. Doku: u sacak boyunca, v egim boyunca"""
    P = [np.asarray(p, float) for p in P]; k = np.cross(P[1] - P[0], P[2] - P[0]); l = np.linalg.norm(k)
    if l < 1e-6: return
    k = k / l; k = k if k @ np.asarray(n, float) > 0 else -k; X = dz(ax[0], 0, ax[1]); X = X / np.linalg.norm(X); X = X if X[0] + X[2] * 1e-3 > 0 else -X; V = np.cross(k, X); V = V if V[1] > 0 else -V; G.C.append((P, k, [(p @ X, p @ V) for p in P], renk, tur))
def egim_cati(P, ys, dis, eg, ic, renk, alt=True, sac_renk=(.86, .66, .50), payanda=0., oluk=True, tepe_kat=None, kenar=None, uc=.0, ustkapa=True):
    """P: disi sagda cokgen, ys: duvar ustu kotlari. dis: sacak, ic: ice dogru egimin plan boyu. kenar: {no: sacak} ozel sacaklar"""
    n = len(P); K = dict(kenar or {}); P = [dz(*p[:2]) for p in P]
    def kay(m):                                      # her kenar kendi uzakligina kayar, koseler kesisir
        R = []
        for i in range(n):
            a, b, c = P[i - 1], P[i], P[(i + 1) % n]; d0, n0, _ = yon(a, b); d1, n1, _ = yon(b, c); m0, m1 = m((i - 1) % n), m(i); q = d0[0] * d1[1] - d0[1] * d1[0]
            R.append(b + n0 * (m0 + m1) / 2 if abs(q) < .05 else b + _kes(d0, n0, m0, d1, n1, m1))
        return R
    D = kay(lambda i: K.get(i, dis)); c = ic
    for _ in range(12):
        I = kay(lambda i: -c); ok = all((I[(i + 1) % n] - I[i]) @ (P[(i + 1) % n] - P[i]) > 0 for i in range(n)) and alan2(I) * alan2(P) > 0
        if ok: break
        c *= .8
    for i in range(n):
        j = (i + 1) % n; d, nn, L = yon(P[i], P[j]); e = K.get(i, dis); q = [u3(D[i], ys[i] - e * eg), u3(D[j], ys[j] - e * eg), u3(I[j], ys[j] + c * eg), u3(I[i], ys[i] + c * eg)]; kiremit(q, (0, 1, 0), d, renk)
        if alt and e > .06:
            k = .10; w = [v - dz(0, k, 0) for v in q]; dort([w[0], w[1], u3(P[j], ys[j] - k), u3(P[i], ys[i] - k)], sac_renk, (0, -1, 0), 'lambri', U=[((v[0] * nn[0] + v[2] * nn[1]) * 0 + ((v[0] * d[0] + v[2] * d[1])) / OLCEK, (v[0] * nn[0] + v[2] * nn[1]) / OLCEK) for v in (w[0], w[1], u3(P[j], 0), u3(P[i], 0))]); dort([q[0] + dz(0, .02, 0), q[1] + dz(0, .02, 0), w[1] - dz(0, .06, 0), w[0] - dz(0, .06, 0)], sac_renk, u3(nn, 0), 'ahsap')
            if oluk: a, b = [u3(D[v] + nn * .07, ys[v] - e * eg - .04) for v in (i, j)]; tel(a, b, .065, (.42, .43, .44), 8, G.T, .45, .7)
            if payanda and e > .6 and L > 1.2:
                m = max(1, round(L / payanda))
                for t in np.linspace(.35 / L, 1 - .35 / L, m + 1): y = ys[i] + (ys[j] - ys[i]) * t; a = ara(P[i], P[j], t); [G.Y.boru(u3(a + nn * .03, y - .95), u3(a + nn * (e - .18), y - (e - .18) * eg - .14), .035, sac_renk, 4, puruz=.8)]; kutu(u3(a + nn * e * .5, y - e * eg * .5 - .15), (nn[0], -eg, nn[1]), (e - .08, .08, .07), sac_renk, 'ahsap', G.Y, boyuna=True)
    if ustkapa:
        for t in ucgenle(I): q = [u3(I[i], ys[i] + c * eg) for i in t]; kiremit(q, (0, 1, 0), (1, 0), tepe_kat or renk, 255 if tepe_kat is None else 128)
    return D, I, c
def kirma(Q, y, eg=.40, s=.5, renk=KIREMIT[0], sac=(.80, .62, .48), payanda=0., gizli=(), kalkan=(), kkat='kurkcu', krenk=(1, 1, 1), kes=None, serit=None, bosluk=None):
    """Q: disi sagda dortgen, 0. ve 2. kenar uzun (sacakli). y: sacak kotu (sayi ya da kose basina). gizli: sacak alti ve oluk konmayacak kenarlar; kalkan: ucgen duvarla biten uc kenarlar (1, 3). donus: mahya uclari"""
    Q = [dz(*p[:2]) for p in Q]; K = [yon(Q[i], Q[(i + 1) % 4]) for i in range(4)]; Y = lambda p: float(y) if np.ndim(y) == 0 else y(p) if callable(y) else None
    if not kalkan and K[0][2] + K[2][2] < .98 * (K[1][2] + K[3][2]):              # kisa kenardan baslanmis: mahya capraz kurulur, cati duvarlarin disina tasar
        print(f'  kirma: kenar sirasi cevrildi {Q[0].round(1)} {[round(float(k[2]), 1) for k in K]}'); g_ = lambda D_: {(k - 1) % 4: v for k, v in D_.items()} if D_ else D_
        Q, K, gizli, kes, bosluk, serit = Q[1:] + Q[:1], K[1:] + K[:1], tuple((k - 1) % 4 for k in gizli), g_(kes), g_(bosluk), g_(serit)
    def tepe_(e): A = np.array([[*K[i][1], 1.] for i in (0, 2, e)]); return np.linalg.solve(A, np.array([Q[i] @ K[i][1] for i in (0, 2, e)]))
    r1, r2 = tepe_(3), tepe_(1); R = {3: r1, 1: r2}; uc = {}
    for e in (1, 3):
        if e in kalkan: q, w = Q[e], Q[(e + 1) % 4]; o = (q + w) / 2; t = (Q[0] - o) @ K[0][1]; t2 = (Q[2] - o) @ K[2][1]; m = o + K[e][0] * ((t - t2) / 2 / (K[0][1] @ K[e][0]) if abs(K[0][1] @ K[e][0]) > .3 else 0); uc[e] = np.r_[m, (Q[0] - m) @ K[0][1]]
    m1, m2 = uc.get(3, R[3]), uc.get(1, R[1]); D = [Q[i] + _kes(K[i - 1][0], K[i - 1][1], 0. if (i - 1) % 4 in kalkan else s, K[i][0], K[i][1], 0. if i in kalkan else s) for i in range(4)]; ust = lambda m: u3(m[:2], Y(m[:2]) + m[2] * eg); alt = lambda i: u3(D[i], Y(Q[i]) - s * eg); k = .11
    for i in range(4):
        d, n, L = K[i]; j = (i + 1) % 4; a, b = alt(i), alt(j)
        if i in kalkan:                                    # serit: {kenar: adim}: bitisik alcak govdenin catisina kadar inen dar alinlik (0: hic cizilmez)
            c = ust(m1 if i == 3 else m2) - dz(0, .02, 0); qi, qj = u3(Q[i], Y(Q[i]) - .02), u3(Q[j], Y(Q[j]) - .02)
            if not serit or i not in serit: dort([qi, qj, c], krenk, u3(n, 0), kkat)
            elif serit[i]: e = dz(0, serit[i] + .12, 0); dort([qi, c, c - e, qi - e], krenk, u3(n, 0), kkat); dort([c, qj, qj - e, c - e], krenk, u3(n, 0), kkat)
            continue
        P = [a, b] + ([ust(m2), ust(m1)] if i == 0 else [ust(m1), ust(m2)] if i == 2 else [ust(m2)] if i == 1 else [ust(m1)])
        kt_ = (kes or {}).get(i); bo = (bosluk or {}).get(i)    # bosluk: {kenar: (bas, son)}: tac kapinin oldugu yerde sacak kesilir
        if bo:
            kk = [(Q[i] + d * bo[0], -d), (Q[i] + d * bo[1], d)]; A0, B0 = u3(Q[i], Y(Q[i])), u3(Q[j], Y(Q[j])); par = [[A0, B0] + P[2:]] + [_kesp([a, b, B0, A0], *q) for q in kk]
            for q in par:
                q = _kesp(q, *kt_) if kt_ and len(q) > 2 else q
                if len(q) > 2: kiremit(q, (0, 1, 0), d, renk)
        else:
            P = _kesp(P, *kt_) if kt_ else P
            if len(P) < 3: continue
            kiremit(P, (0, 1, 0), d, renk)
        if i in gizli: continue
        w0 = [a - dz(0, k, 0), b - dz(0, k, 0), u3(Q[j], Y(Q[j]) - k), u3(Q[i], Y(Q[i]) - k)]; a0_, b0_ = a, b
        for q in (kk if bo else [None]):
          w, a, b = w0, a0_, b0_
          for kq in (q, kt_):
            if kq: w = _kesp(w, *kq) if len(w) > 2 else w; e_ = _kesp([a, b], *kq); a, b = (e_ + e_)[:2] if len(e_) > 1 else (a, a); w = w if len(w) > 2 else [a, a, a]
          dort(w, sac, (0, -1, 0), 'lambri', U=[((v[0] * d[0] + v[2] * d[1]) / OLCEK, (v[0] * n[0] + v[2] * n[1]) / OLCEK) for v in w]); dort([a + dz(0, .02, 0), b + dz(0, .02, 0), b - dz(0, .05 + k, 0), a - dz(0, .05 + k, 0)], sac, u3(n, 0), 'ahsap'); tel(a + u3(n * .07, -.03), b + u3(n * .07, -.03), .07, (.40, .41, .42), 8, G.T, .45, .5)
        if payanda:
            c = max(1, round(L / payanda))
            for t in np.linspace(.4 / L, 1 - .4 / L, c + 1):
                p = ara(Q[i], Q[j], t); yy = Y(p)
                if kt_ and (p - dz(*kt_[0])) @ dz(*kt_[1]) < 0: continue
                if bo and bo[0] - .1 < t * L < bo[1] + .1: continue
                kutu(u3(p + n * s * .48, yy - s * .5), tuple(u3(n, 0) * .72 + dz(0, .69, 0)), (s * 1.25, .08, .08), sac, 'ahsap', G.Y, Y=tuple(u3(n, 0) * -.69 + dz(0, .72, 0)), boyuna=True)
    a, b = ust(m1), ust(m2); e_ = _kesp([a, b], *next(iter(kes.values()))) if kes else [a, b]; a, b = e_[:2] if len(e_) > 1 else (a, a)
    if np.linalg.norm(a - b) > .3: tel(a + dz(0, .02, 0), b + dz(0, .02, 0), .10, (.58, .30, .22), 7, G.T, .85, 0.)
    return a, b
def _kesp(P, p, n):                                     # cokgenin (3B) plandaki yarim duzlemde kalan parcasi: (x - p) . n >= 0
    p, n = dz(*p[:2]), dz(*n[:2]); q = [float((dz(v[0], v[2]) - p) @ n) for v in P]; R = []; m = len(P)
    for i in range(m if m > 2 else 1):
        j = (i + 1) % m
        if q[i] >= 0: R.append(P[i])
        if q[i] * q[j] < 0: R.append(P[i] + (P[j] - P[i]) * (q[i] / (q[i] - q[j])))
    if m == 2 and q[1] >= 0: R.append(P[1])
    return R
def _kes(d0, n0, m0, d1, n1, m1):                       # iki kaydirilmis dogrunun kesisimi (koseye gore)
    A = np.array([n0, n1]); b = np.array([m0, m1]); v = np.linalg.solve(A, b); l = np.hypot(*v); mx = 2.6 * max(abs(m0), abs(m1), .01); return v if l < mx else v * mx / l
def disi(P): return [dz(*p) for p in yonlu(P)]              # disi sagda sirala
def ici(P): return disi(P)[::-1]                             # avlu: ici sagda
def engel(P, kapali=False): G.E.extend([*map(float, a[:2]), *map(float, b[:2])] for a, b in zip(P, P[1:] + (P[:1] if kapali else [])))


# ---------------------------------------------------------------- tabela
from PIL import ImageFont, Image, ImageDraw
_fs = ['C:/Windows/Fonts/georgiab.ttf', 'C:/Windows/Fonts/timesbd.ttf', 'C:/Windows/Fonts/arialbd.ttf', 'C:/Windows/Fonts/trebucbd.ttf']
def yazi_en(i): return ImageFont.truetype(_fs[i % 4], 50).getlength(YAZI[i]) / 1024      # satir genisligine orani
def tabela(c, d, n, w, h, i, zemin_=(.34, .20, .13), ag=None, kal=.04, cer=(.55, .38, .24)):
    """c merkez (3B); i: YAZI sirasi. Yazi rengi golgelendiricide altin/krem"""
    D3, N3 = dz(d[0], 0, d[1]), dz(n[0], 0, n[1]); ag = ag or G.Y; kutu(c - N3 * kal / 2, d, (w, h, kal), zemin_, 'ahsap', ag, boyuna=True); r = yazi_en(i) + .02; hs = min(h * .80, (w * .92) / (16 * r)); W = w / (16 * hs) if hs else 1; u0, u1 = .5 - W / 2, .5 + W / 2; vv = (h - hs) / 2; s = (i % 16) / 16
    P = [c + D3 * x + dz(0, y, 0) + N3 * .003 for x, y in ((-w / 2 + .03, -hs / 2), (w / 2 - .03, -hs / 2), (w / 2 - .03, hs / 2), (-w / 2 + .03, hs / 2))]; e = .03 / (16 * hs); dort(P, zemin_, N3, 'yazi1' if i < 16 else 'yazi2', U=[(u / OLCEK, v / OLCEK) for u, v in ((u0 + e, s + .0615), (u1 - e, s + .0615), (u1 - e, s + .001), (u0 + e, s + .001))], ag=ag, ozel=YAZILI)
    for x, y, a, b in ((0, h / 2, w, .035), (0, -h / 2, w, .035), (w / 2, 0, .035, h), (-w / 2, 0, .035, h)): kutu(c + D3 * x + dz(0, y, 0) + N3 * .006, d, (a, b, .03), cer, 'ahsap', ag)
