# Kurtulus Camii (1892'de kilise olarak yapildi): fotograflardan olculmus gercek bicim (cami_olc.py -> veri/cami_olcu.json).
#   python -I -X utf8 araclar/9_cami.py <veri> <oyun/veri>
# Cikis: cami.bin + cami.json; veri/cami_alan.json (4_sehir.mjs bu binanin duvarini cizmez, carpismasini bu cizgiden alir). veri/yuk5.i16 icinde avlu duzlenir (asli: veri/cami_ham.npy)
# Yerel eksen: u batidan doguya, v guneye, y yukari (0 = bati kapisinin onundeki zemin)
import sys, os, json, math, time; sys.path.insert(0, 'araclar')
from kale_ag import *
V, O = sys.argv[1:3]; t0 = time.time(); dz = lambda *a: np.array(a, float)
A, WA, WS, UE, WL, UF, UL, WE = 6.18, 8.85, 13.34, 26.06, 17.69, 37.82, 42.39, 8.72      # bati kolu, govde, alcak bolum, dogu ucu
K1, K2, SR, S0, W, PC = 11.05, 15.25, .2985, 1.40, 1.05, .29                             # iki silme, tas sirasi, sira baslangici, ayak eni ve cikintisi
YAW = math.radians(-9.85); E1, E2 = dz(math.cos(YAW), math.sin(YAW)), dz(-math.sin(YAW), math.cos(YAW)); ORG, Y0 = dz(-703.66, 688.23), 17.35; dun = lambda u, v: ORG + E1 * u + E2 * v
AK, KARA, BAZALT, KREM = (1.10, 1.12, 1.17), (.165, .175, .205), (.215, .235, .295), (1., 1., 1.); CAM, TASDIP = (.055, .06, .075), (.66, .585, .47)
BZ2, BZ3 = (.246, .246, .234), (.290, .290, .276)      # kaide panolari: derzsiz tek parca bazalt
T, YK = Ag(), Ag(); T.kir = .20; YK.kir = 0; C = []


def dort(P, renk=KREM, n=None, ao=1., kat='cami', U=None, ag=T, **o):
    """dortgen/cokgen; n verilmezse koselerden bulunur (n: disari bakan yaklasik yon)"""
    P = [np.asarray(p, float) for p in P]; k = np.cross(P[1] - P[0], P[-1] - P[0]); k = k / (np.linalg.norm(k) + 1e-9)
    if n is not None and np.ndim(n) == 1 and k @ np.asarray(n, float) < 0: k = -k
    if U is None: X = dz(1, 0, 0) if abs(k[1]) > .95 else np.cross(dz(0, 1, 0), k); X = X / np.linalg.norm(X); U = [(p @ X / OLCEK, (-p[1] if abs(k[1]) <= .95 else p[2]) / OLCEK) for p in P]
    ag.ekle(P, k if n is None or np.ndim(n) == 1 else n, U, kat, renk, ao, **o)


def u3(p, y): return dz(p[0], y, p[1])
def yon(a, b): d = dz(*b) - dz(*a); L = np.hypot(*d); d = d / L; return d, dz(-d[1], d[0]), L
def kutu3(c, d, boy, renk, kat='cami', ag=T, **o): ag.kutu(c, boy, X=(d[0], 0, d[1]), kat=kat, renk=renk, alt=True, **o)


def supur(P, profil, renk, kapali=True, kat='cami', **o_):
    """profil [(y, cikinti)] cizgi boyunca suruklenir; renk(j, k): j profil adimi, k kenar"""
    P = [tuple(p) for p in P]; F = [[tuple(q) for q in kaydir(P, o, kapali)] for _, o in profil]; m = len(P); u = 0.
    for k in range(m if kapali else m - 1):
        d, n, L = yon(P[k], P[(k + 1) % m])
        for j in range(len(profil) - 1):
            (y0, o0), (y1, o1) = profil[j], profil[j + 1]; nn = dz(n[0] * (y1 - y0), -(o1 - o0), n[1] * (y1 - y0)); nn /= np.linalg.norm(nn) + 1e-9; h = [(j, k, y0), (j, k + 1, y0), (j + 1, k + 1, y1), (j + 1, k, y1)]
            T.ekle([u3(F[a][b % m], y) for a, b, y in h], nn, [((u + (L if b > k else 0)) / OLCEK, -(y + (o0 if a == j else o1)) / OLCEK) for a, b, y in h], kat, renk(j, k), .72 if nn[1] < -.5 else 1., **o_)
        u += L
    if not kapali:                                    # uclar
        for k, s in ((0, -1), (m - 1, 1)): d, _, _ = yon(P[k - (k > 0)], P[k + (k == 0)]); dort([u3(P[k], profil[0][0])] + [u3(f[k], y) for f, (y, _) in zip(F, profil)] + [u3(P[k], profil[-1][0])], renk(0, 0), (d[0] * s, 0, d[1] * s))


def cevre(V_, ara={}, w=W, p=PC, kapi=(), m=.14, duz=()):
    """ayaklarin cikintilariyla yapi cizgisi. ara: {kenar: [(merkez, en)]}; kapi: {(kenar, s)}: o araliklarda cizgi kesilir. m: kose ayaginin centigi (kose() ile ayni); duz: ayaksiz dis koseler. -> [(noktalar, ayak mi)]"""
    n_ = len(V_); K = []; dis = []
    for i in range(n_): d0 = yon(V_[i - 1], V_[i])[0]; d1 = yon(V_[i], V_[(i + 1) % n_])[0]; dis.append(d0[0] * d1[1] - d0[1] * d1[0] < 0 and i not in duz)
    L_ = [[]]
    for i in range(n_):
        a, b = V_[i], V_[(i + 1) % n_]; d, n, L = yon(a, b); a = dz(*a); e = []
        if dis[i]: g0, q, _ = yon(V_[i - 1], V_[i]); e += [a - g0 * .10 + q * p, a - g0 * .10 + q * m, a + (q + n) * m, a + d * .10 + n * m, a + d * .10 + n * p, a + d * w + n * p, a + d * w]
        else: e.append(a)
        for s, g in sorted([(s, g) for s, g in ara.get(i, ())] + [(s, 0) for k, s in kapi if k == i]):
            if g: e += [a + d * (s - g / 2), a + d * (s - g / 2) + n * p, a + d * (s + g / 2) + n * p, a + d * (s + g / 2)]
            else: e.append(a + d * (s - 1.42)); L_[-1] += e; L_.append([]); e = [a + d * (s + 1.42)]
        if dis[(i + 1) % n_]: e += [a + d * (L - w), a + d * (L - w) + n * p]
        L_[-1] += e
    if len(L_) > 1: L_[0] = L_.pop() + L_[0]
    return L_, dis


def serit(P, y0, y1, ilk=0, kapali=False):
    """siyah-beyaz tas siralari: P plan cizgisi, sira sira"""
    k = 0; y = y0
    while y < y1 - .03:
        ye = min(y + SR, y1); r = KARA if (k + ilk) % 2 == 0 else AK; u = 0.
        for a, b in zip(P, P[1:] + (P[:1] if kapali else [])): d, n, L = yon(a, b); T.ekle([u3(a, y), u3(b, y), u3(b, ye), u3(a, ye)], (n[0], 0, n[1]), [(u / OLCEK, -y / OLCEK), ((u + L) / OLCEK, -y / OLCEK), ((u + L) / OLCEK, -ye / OLCEK), (u / OLCEK, -ye / OLCEK)], 'cami', r, [1 - .25 * max(0, 1 - max(0, q) / 1.5) for q in (y, y, ye, ye)], metal=.10); u += L
        y = ye; k += 1


def kose(c, d0, d1, y0, y1, ilk=0, w=W, p=PC, m=.14):     # kademeli kose ayagi (fotograftaki dort seritli kose)
    c = dz(*c); n0, n1 = dz(-d0[1], d0[0]), dz(-d1[1], d1[0]); serit([c - d0 * w, c - d0 * w + n0 * p, c - d0 * .10 + n0 * p, c - d0 * .10 + n0 * m, c + n1 * m + n0 * m, c + d1 * .10 + n1 * m, c + d1 * .10 + n1 * p, c + d1 * w + n1 * p, c + d1 * w], y0, y1, ilk)


def halka(c, d, n, r0, r1, on, arka, renk, seg=20, a0=0., a1=2 * math.pi, renkler=None):
    """duvardaki yuvarlak cerceve ya da kemer taslari; c 3B merkez, on/arka: duvardan cikinti"""
    N3, D3 = dz(n[0], 0, n[1]), dz(d[0], 0, d[1]); f = lambda r, a, o: c + D3 * r * math.cos(a) + dz(0, r * math.sin(a), 0) + N3 * o; aa = np.linspace(a0, a1, seg + 1)
    for i, (a, b) in enumerate(zip(aa, aa[1:])):
        q = renkler[i * len(renkler) // seg] if renkler else renk; m = (a + b) / 2; di = D3 * math.cos(m) + dz(0, math.sin(m), 0); dort([f(r0, a, on), f(r1, a, on), f(r1, b, on), f(r0, b, on)], q, N3)
        if .004 < on - arka <= .03: dort([f(r0, a, on), f(r0, b, on), f(r0, b, arka), f(r0, a, arka)], q, -di, .6)      # ince kemer tasi: yalniz ic yani
        if on - arka > .03: dort([f(r1, a, on), f(r1, a, arka), f(r1, b, arka), f(r1, b, on)], q, di, .9); dort([f(r0, a, on), f(r0, b, on), f(r0, b, arka), f(r0, a, arka)], q, -di, .6)


def daire(c, d, n, r, renk, o=.012, seg=20): T.ekle([c + dz(d[0], 0, d[1]) * r * math.cos(a) + dz(n[0], 0, n[1]) * o + dz(0, r * math.sin(a), 0) for a in np.linspace(0, 2 * math.pi, seg, endpoint=False)], (n[0], 0, n[1]), [(0, 0)] * seg, DUZ, renk, puruz=.35, isik=0.)
def tel(a, b, r, renk=(.13, .13, .14), seg=4): YK.boru(a, b, r, renk, seg, puruz=.6, metal=.5)


def goz(a, d, n, s, tip, gen=1.33, oy=False):
    """bir pencere/kapi gozu: disa acilan nis, altta kemerli buyuk pencere, ustte ikiz pencere ve gul. tip: pencere, kapi, mihrap, kor (orulu), korust; oy: bati cephesinin oymali sovesi"""
    c = dz(*a) + d * s; N3, D3 = dz(n[0], 0, n[1]), dz(d[0], 0, d[1]); kapi = tip in ('kapi', 'anakapi'); yb = .5 if kapi else 1.5; R1, R2, de, ys = 1.36, max(.98, gen / 2 + .30), .45, 8.5; q = np.sin(np.linspace(-np.pi / 2, np.pi / 2, 17)); f = lambda x, y, o=0.: u3(c, y) + D3 * x - N3 * o
    ko = lambda R, y0: [(-R, y0)] + [(R * v, ys + R * math.sqrt(max(0, 1 - v * v))) for v in q] + [(R, y0)]; I, J = ko(R1, yb), ko(R2, yb + (.02 if kapi else .12)); ra = [(-1, 0)] + [(v, math.sqrt(max(0, 1 - v * v))) for v in q] + [(1, 0)]; sm = [(lambda w: w / np.linalg.norm(w))(-(D3 * x + dz(0, y, 0)) * de + N3 * (R1 - R2)) for x, y in ra]; u = 0.
    for i in range(len(I) - 1):
        L = math.hypot(I[i + 1][0] - I[i][0], I[i + 1][1] - I[i][1]); T.ekle([f(*I[i]), f(*I[i + 1]), f(*J[i + 1], de), f(*J[i], de)], np.array([sm[i], sm[i + 1], sm[i + 1], sm[i]]), [(u / OLCEK, 0), ((u + L) / OLCEK, 0), ((u + L) / OLCEK, .09), (u / OLCEK, .09)] if 0 < i < len(I) - 2 else [((x if o == 0 else x * .6) / OLCEK, -y / OLCEK) for (x, y), o in ((I[i], 0), (I[i + 1], 0), (J[i + 1], 1), (J[i], 1))], 'cami', (1.03, 1.03, 1.03), [1, 1, .86, .86]); u += L
    dort([f(*I[0]), f(*I[-1]), f(*J[-1], de), f(*J[0], de)], AK, dz(0, 1, 0) + N3 * .3)
    s0 = R2 + .06; ok = tip in ('korust', 'kor'); H = [] if tip == 'mihrap' else [dict(s=s0, g=gen, alt=yb if kapi else 1.65, boy=5.95 - (yb if kapi else 1.65), kemer='yuvarlak', dilim=17, derin=.24, dip=TASDIP if tip == 'kor' else CAM, renk=(.72, .70, .66))]
    H += [dict(s=s0 + e, g=.64, alt=7., boy=1.85, kemer='yuvarlak', dilim=9, derin=.10 if ok else .2, dip=TASDIP if ok else CAM, renk=(.74, .72, .68)) for e in (-.47, .47)]; b0, b1 = c - d * s0 - n * de, c + d * s0 - n * de; T.duvar(b0, b1, yb, yb, ys + R2 + .06, ys + R2 + .06, 'cami', s, (1., 1., 1.), H, adim=9, yer=(0, 0))
    e = de - .012; g2 = gen / 2; blok = lambda x0, x1, y0, y1, r, o=e: dort([f(x0, y0, o), f(x1, y0, o), f(x1, y1, o), f(x0, y1, o)], r, N3, .95, metal=.08)
    if tip != 'mihrap':
        y = yb if kapi else 1.65; ye = 5.95 - g2; m = round((ye - y) / SR); h = (ye - y) / m
        for k in range(m):
            for i in (-1, 1): blok(*sorted((i * g2, i * (g2 + .27))), y + k * h, y + k * h + h, KARA if (m - k) % 2 == 0 and not oy else AK)
            if oy: [kutu3(f(i * (g2 + .135), y + (k + .5) * h, e - .02), d, (.17, .17, .05), (.96, .95, .95)) for i in (-1, 1)]; [halka(f(i * (g2 + .135), y + (k + .5) * h, e - .02), d, n, .02, .06, .05, .0, AK, 6) for i in (-1, 1)]
        halka(f(0, ye, de), d, n, g2, g2 + .27, .012, -.002, AK, 18, 0, math.pi, [KARA] + [AK] * 7 + [KARA] if not oy else None)
    for k in range(5):
        r = KARA if k % 2 == 0 and not oy else AK
        for x0, x1 in ((-.98, -.79), (-.15, .15), (.79, .98)): blok(x0, x1, 7 + k * .306, 7.306 + k * .306, r)
    yan = lambda x, i, y0, y1: dort([f(x, y0, e), f(x, y0, de + .002), f(x, y1, de + .002), f(x, y1, e)], (.72, .70, .66), D3 * i, .8)      # taslar duvardan 1,2 cm onde durur: goze bakan yanlari
    for x, i in ((-.79, 1), (-.15, -1), (.15, 1), (.79, -1)): yan(x, i, 7., 8.53)
    if tip != 'mihrap': yan(-g2, 1, yb if kapi else 1.65, 5.95 - g2); yan(g2, -1, yb if kapi else 1.65, 5.95 - g2)
    for x in (-.47, .47): halka(f(x, 8.53, de), d, n, .32, .47, .014, -.002, AK, 10, 0, math.pi, [KARA, AK, KARA, AK, KARA] if not oy else None)
    daire(f(0, 9.2, de), d, n, .15, CAM, .02, 12); halka(f(0, 9.2, de), d, n, .15, .23, .03, .0, KARA, 12)
    kutu3(f(0, 6.90, de - .06), d, (2 * R2 - .06, .12, .16), AK); kutu3(f(0, 6.55, de - .015), d, (1.62, .46, .05), AK); kutu3(f(0, 6.55, de - .03), d, (1.36, .28, .05), KREM); kutu3(f(0, 6.12, de - .05), d, (.30, .40, .16), AK)
    if not kapi and tip != 'mihrap': kutu3(f(0, 1.60, de - .03), d, (gen + .7, .14, .12), AK)
    if tip == 'mihrap': kutu3(f(0, 3.65, .21), d, (1.5, 4.4, .5), (1.02, 1.0, .97)); kutu3(f(0, 5.92, .19), d, (1.72, .15, .60), AK); return
    # parmaklik, dogramalar (yakindan gorunur)
    y = 3.55 if kapi else 1.65; ye = 5.95 - g2; g_ = de + .05
    for x in np.linspace(-g2 + .08, g2 - .08, 8 if gen < 1.5 else 10): tel(f(x, y, g_), f(x, ye, g_), .013)
    for v in np.linspace(y + .05, ye, 3 if kapi else 5): tel(f(-g2, v, g_), f(g2, v, g_), .016)
    for r in (.26, .52): ac = np.linspace(0, math.pi, 9); [tel(f(r * math.cos(p) * g2 / .665, ye + r * math.sin(p) * g2 / .665, g_), f(r * math.cos(t) * g2 / .665, ye + r * math.sin(t) * g2 / .665, g_), .011) for p, t in zip(ac, ac[1:])]
    for p in np.linspace(.25, math.pi - .25, 7): tel(f(.12 * math.cos(p), ye + .12 * math.sin(p), g_), f(.97 * g2 * math.cos(p), ye + .97 * g2 * math.sin(p), g_), .010); m_ = f(.76 * g2 * math.cos(p), ye + .76 * g2 * math.sin(p), g_); [tel(m_ + D3 * .07 * math.cos(z), m_ + dz(0, .07, 0) * 1 + D3 * .07 * math.cos(z + 1.5), .008) for z in (0., 1.6)]
    if not ok:
        for x in (-.47, .47): [tel(f(x + e_, 7.02, de + .04), f(x + e_, 8.72, de + .04), .010) for e_ in (-.16, 0, .16)]; [tel(f(x - .31, v, de + .04), f(x + .31, v, de + .04), .010) for v in (7.3, 7.65, 8., 8.35)]
    kah = (.185, .135, .098)
    if tip != 'kor': [YK.kutu(f(x, (y + ye) / 2, de + .17), (.07, ye - y, .05), X=D3, renk=kah, alt=True, puruz=.6) for x in (-g2 + .04, 0, g2 - .04)]; [YK.kutu(f(0, v, de + .17), (gen, .07, .06), X=D3, renk=kah, alt=True, puruz=.6) for v in (y + .04, (y + ye) / 2, ye)]
    if kapi:
        kp = (.170, .115, .078); kutu3(f(0, 3.50, de + .10), d, (gen, .14, .2), kah, DUZ, puruz=.5)
        for i in (-1, 1):
            kutu3(f(i * g2 / 2, 1.97, de + .16), d, (g2 - .015, 2.94, .07), kp, DUZ, puruz=.5)
            for k in range(5): [kutu3(f(i * (g2 / 2 + z * g2 * .22), .82 + k * .58, de + .115), d, (g2 * .33, .44, .03), (.212, .142, .092), DUZ, puruz=.45) for z in (-1, 1)]
            kutu3(f(i * .07, 1.55, de + .09), d, (.03, .22, .05), (.62, .52, .30), DUZ, puruz=.3, metal=.8)
        for k in range(3): y = .5 - k * .17; kutu3(f(0, (y - 1.2) / 2, -(.30 + .36 * (k + 1)) / 2 + .2), d, (2.95 + .5 * k, y + 1.2, .30 + .36 * (k + 1) + .4), BAZALT)


def yuvarlak(c, d, n, y=12.64, r=.42, kor=False, anahtar=True):
    c = u3(c, y); daire(c, d, n, r, TASDIP if kor else CAM); halka(c, d, n, r, r * 1.55, .10, .0, AK)
    if anahtar: kutu3(c + dz(0, r * 1.55 + .42, 0) + dz(n[0], 0, n[1]) * .05, d, (.26, .92, .16), AK)


# ============================================================ govde
EGIM = .017; zem = lambda u: -.02 - EGIM * min(max(u, -20), 60)      # avlu doguya hafifce iner
ALT = [(0, -WA), (0, WA), (A, WA), (A, WS), (UE, WS), (UE, WL), (UF, WL), (UF, WE), (UL, WE), (UL, -WE), (UF, -WE), (UF, -WL), (UE, -WL), (UE, -WS), (A, -WS), (A, -WA)]
UST = [(0, -WA), (0, WA), (A, WA), (A, WS), (UF, WS), (UF, WE), (UL, WE), (UL, -WE), (UF, -WE), (UF, -WS), (A, -WS), (A, -WA)]
D_, E_ = 12.85, 26.59                                   # alinligin iki yanindaki ayaklar
GOZ = {0: [(WA - 4.25, 'pencere'), (WA, 'anakapi'), (WA + 4.25, 'pencere')], 1: [(3.6, 'pencere')], 2: [(1.72, 'korust')], 3: [(9.72 - A, 'kapi'), (15.64 - A, 'pencere'), (19.72 - A, 'mihrap'), (23.81 - A, 'pencere')], 4: [(1.72, 'pencere')], 5: [(3.89, 'kapi'), (7.87, 'kor')], 6: [(2.80, 'kor'), (6.94, 'kor')], 7: [(2.10, 'pencere')], 8: [(WE - 4.2, 'pencere'), (WE, 'pencere'), (WE + 4.2, 'pencere')]}
for i, j in ((15, 1), (14, 2), (13, 3), (12, 4), (11, 5), (10, 6), (9, 7)): L = yon(ALT[i], ALT[(i + 1) % 16])[2]; GOZ[i] = [(L - s, 'pencere' if (i == 13 and t == 'kapi') else 'korust' if t == 'mihrap' else t) for s, t in GOZ[j]]
u = 0.
for i in range(16):
    a, b = ALT[i], ALT[(i + 1) % 16]; d, n, L = yon(a, b); g_ = GOZ[i]; T.duvar(a, b, -1.2, -1.2, 10.45, 10.45, 'cami', u, KREM, [dict(s=s, g=2.72, alt=.5 if 'kapi' in t else 1.5, boy=9.86 - (.5 if 'kapi' in t else 1.5), kemer='yuvarlak', dilim=17, derin=.002, acik=True) for s, t in g_], adim=6, yer=(0, 0)); u += L
    for s, t in g_: goz(a, d, n, s, t, 1.55 if i == 0 else 1.33, i == 0)
KAPI = [(i, s) for i in GOZ for s, t in GOZ[i] if 'kapi' in t]; ARA = {3: [(D_ - A, 1.22)], 13: [(UE - D_, 1.22)]}
Lk, dis = cevre(ALT, ARA, kapi=KAPI); alt_r = lambda j, k: AK if j > 1 else (.93, .91, .88)
for P in Lk: supur(P, [(-1.2, .22), (1.02, .22), (1.08, .30), (1.20, .32), (1.30, .30), (1.42, .02)], alt_r, False, metal=.62)
for i in range(16):
    if not dis[i]: continue
    d0, d1 = yon(ALT[i - 1], ALT[i])[0], yon(ALT[i], ALT[(i + 1) % 16])[0]; kose(ALT[i], d0, d1, S0, 10.40); c = dz(*ALT[i]); n0, n1 = dz(-d0[1], d0[0]), dz(-d1[1], d1[0])
    q = [c - d0 * (W + .02) + n0 * PC, c - d0 * .10 + n0 * PC, c - d0 * .10 + n0 * .14, c + (n0 + n1) * .14, c + d1 * .10 + n1 * .14, c + d1 * .10 + n1 * PC, c + d1 * (W + .02) + n1 * PC]; q = [dz(*v) for v in kaydir(q, .232, False)]
    for q0, q1 in zip(q, q[1:]):                          # kaidede bazalt; iki genis yuzde cerceveli pano
        d, n, L = yon(q0, q1); f = lambda x, y, o=.0: u3(q0 + d * x + n * o, y); y0 = zem(c[0]) + .16; h = .87 - y0; dort([f(0, y0), f(L, y0), f(L, 1.0), f(0, 1.0)], BZ2, (n[0], 0, n[1]), kat=DUZ, puruz=.62, isik=.8)
        if L > .8: [kutu3(f(x, y, .008), d, b, BZ3, DUZ, puruz=.6) for x, y, b in ((L / 2, .87, (L - .26, .05, .05)), (L / 2, y0 + .15, (L - .26, .05, .05)), (.155, y0 + .075 + h / 2, (.05, h - .15, .05)), (L - .155, y0 + .075 + h / 2, (.05, h - .15, .05)))]
for i, L_ in ARA.items():
    a = dz(*ALT[i]); d, n, _ = yon(ALT[i], ALT[i + 1])
    for s, g in L_: q = [a + d * (s - g / 2), a + d * (s - g / 2) + n * PC, a + d * (s + g / 2) + n * PC, a + d * (s + g / 2)]; serit(q, S0, 10.40); f = lambda x, y, o=.0: u3(a + d * (s + x) + n * (PC + .234 + o), y); y0 = zem((a + d * s)[0]) + .16; dort([f(-g / 2, y0), f(g / 2, y0), f(g / 2, 1.), f(-g / 2, 1.)], BZ2, (n[0], 0, n[1]), kat=DUZ, puruz=.62, isik=.8)
SIL1 = [(10.36, .0), (10.42, .07), (10.56, .09), (10.66, .20), (10.80, .24), (10.93, .42), (11.05, .43), (11.16, .0)]; ay = lambda P: [math.hypot(P[(k + 1) % len(P)][0] - P[k][0], P[(k + 1) % len(P)][1] - P[k][1]) < 1.45 for k in range(len(P))]
def sil_renk(P, koyu): a = ay(P); return lambda j, k: (.19, .188, .195) if koyu and j > 2 and a[k % len(a)] else (.70, .67, .62) if j > 5 else (.97, .94, .88) if j > 3 else (1.02, .99, .94)
P = cevre(ALT, ARA)[0][0]; supur(P, SIL1, sil_renk(P, True))
# ust kat
AU = {4 - 1: [(D_ - A, 1.22), (E_ - A, 1.22)], 9: [(UF - E_, 1.22), (UF - D_, 1.22)]}; YV = {0: [WA - 4.25, WA, WA + 4.25], 1: [3.47], 2: [1.77], 3: [9.64 - A, 15.64 - A, 19.72 - A, 23.81 - A], 4: [WS - 10.5], 5: [1.81], 6: [WE - 4.2, WE, WE + 4.2]}
for i, j in ((11, 1), (10, 2), (9, 3), (8, 4), (7, 5)): L = yon(UST[i], UST[(i + 1) % 12])[2]; YV[i] = [L - s for s in YV[j]]
DUZ_K = (4, 9); _, du = cevre(UST, AU, duz=DUZ_K)
for i in range(12):
    a, b = UST[i], UST[(i + 1) % 12]; d, n, L = yon(a, b); T.duvar(a, b, 10.9, 10.9, 14.6, 14.6, 'cami', i * 3.7, KREM, adim=6)
    for s in YV[i]: yuvarlak(dz(*a) + d * s, d, n, kor=i in (4, 5, 7, 8))
    if du[i]: kose(a, yon(UST[i - 1], a)[0], d, 11.12, 14.50, 1)
    if i in DUZ_K: g0 = yon(UST[i - 1], a)[0]; [kutu3(u3(dz(*a) + e_ * .28, 12.72), e_, (.70, 3.5, .14), KREM) for e_ in (-g0, d)]; [kutu3(u3(dz(*a) + e_ * .28, 14.30), e_, (.80, .22, .24), AK) for e_ in (-g0, d)]
    kutu3(u3(dz(*a) + d * L / 2, 13.84), d, (L, .10, .15), (.98, .95, .90)); kutu3(u3(dz(*a) + d * L / 2, 13.76), d, (L, .06, .08), (.95, .92, .87))      # pencerelerin ustundeki ince silme
    for s, g in AU.get(i, ()): serit([dz(*a) + d * (s - g / 2), dz(*a) + d * (s - g / 2) + n * PC, dz(*a) + d * (s + g / 2) + n * PC, dz(*a) + d * (s + g / 2)], 11.12, 14.50, 1)
KAPAK = lambda P, o, y: T.tepe(kaydir(P, o, True), y, 'cami', (.50, .49, .47)); SIL2 = [(14.42, .0), (14.50, .09), (14.66, .11), (14.78, .24), (14.90, .28), (15.02, .52), (15.12, .56), (15.18, .66), (15.26, .67)]; P = cevre(UST, AU, duz=DUZ_K)[0][0]; supur(P, SIL2, sil_renk(P, False)); KAPAK(P, .655, 15.235)
log = lambda *a: print(f'{time.time()-t0:5.1f} s', *a, flush=True); log('govde', T.n)

# ============================================================ alinliklar ve catilar
TP = 19.45; s1, s2, U0 = (TP - K2) / (WA + .67), (TP - K2) / 7.87, 19.72
def alinlik(c, d, n, yari, dis_, disli):
    """c: duvarin ortasi, d duvar yonu, n disari; yari: silmenin ucuna kadar yari en"""
    N3, D3 = dz(n[0], 0, n[1]), dz(d[0], 0, d[1]); f = lambda x, y, o=0.: u3(c, y) + D3 * x + N3 * o; h = TP - K2; dort([f(-yari + .5, K2 - .02), f(yari - .5, K2 - .02), f(0, TP - .30)], KREM, N3)
    for i in (-1, 1):
        a, b = f(i * yari, K2), f(0, TP); e = b - a; L = np.linalg.norm(e); e /= L; Y = np.cross(N3, e) * (1 if np.cross(N3, e)[1] > 0 else -1); m = (a + b) / 2
        for y, o, k, r in ((-.09, .66, .18, (.97, .94, .88)), (-.26, .50, .16, (1.02, .99, .94)), (-.42, .22, .16, (.98, .95, .9))): T.kutu(m + Y * y + N3 * (o / 2 - .1) - e * (abs(y) * .5), (L - abs(y) * 1.1 + .06, k, o + .2), X=e, Y=Y, kat='cami', renk=r, alt=True)
        T.kutu(m + Y * .03 + N3 * (.67 / 2 - .22), (L + .05, .05, 1.16), X=e, Y=Y, renk=(.50, .53, .57), alt=True, puruz=.55, metal=.3)
        if disli:
            for k in range(int(L / .36)): p = a + e * (.4 + k * .36); T.kutu(p - Y * .42 + N3 * .36, (.17, .16, .30), X=e, Y=Y, kat='cami', renk=KARA if k % 2 else AK, alt=True)
    if disli:
        for k in range(int(2 * yari / .36) - 1): kutu3(f(-yari + .4 + k * .36, 14.92, .42), d, (.17, .17, .24), KARA if k % 2 else AK)
alinlik((0, 0), dz(0, 1), dz(-1, 0), WA + .67, 0, True); alinlik((UL, 0), dz(0, -1), dz(1, 0), WE + .67, 0, False); alinlik((U0, WS), dz(1, 0), dz(0, 1), 7.87, 0, False); alinlik((U0, -WS), dz(-1, 0), dz(0, -1), 7.87, 0, False)
yuvarlak((0, 0), dz(0, 1), dz(-1, 0), 17.0, .30, anahtar=False); kutu3(u3((U0, WS), 17.2) + dz(0, 0, .01), dz(1, 0), (.85, .24, .03), (.42, .40, .38))


def kirp(P, f):
    S = []; m = len(P); v = [f[0] * p[0] + f[1] * p[1] + f[2] for p in P]
    for i in range(m):
        j = (i + 1) % m
        if v[i] >= 0: S.append(P[i])
        if (v[i] >= 0) != (v[j] >= 0): t = v[i] / (v[i] - v[j]); S.append((P[i][0] + (P[j][0] - P[i][0]) * t, P[i][1] + (P[j][1] - P[i][1]) * t))
    return S if len(S) > 2 and abs(alan2(S)) > 1e-3 else []


def cati(alan_, prim, renk, tur=255):
    fark = lambda a, b: (a[0] - b[0], a[1] - b[1], a[2] - b[2])
    for i, pr in enumerate(prim):
        for p in pr:
            Q = alan_
            for q in pr:
                if q is not p and Q: Q = kirp(Q, fark(q, p))
            L = [Q] if Q else []
            for j, p2 in enumerate(prim):
                if j == i: continue
                Y_ = []
                for R in L:
                    for q in p2:
                        e = fark(p, (q[0], q[1], q[2] + (1e-4 if j < i else -1e-4))); k = kirp(R, e); Y_ += [k] if k else []; R = kirp(R, (-e[0], -e[1], -e[2]))
                        if not R: break
                L = Y_
            nn = dz(-p[0], 1, -p[1]); nn /= np.linalg.norm(nn); X = np.cross(dz(0, 1, 0), nn); X = X / np.linalg.norm(X) if np.linalg.norm(X) > 1e-6 else dz(1, 0, 0); Y = np.cross(nn, X)
            for R in L: q = [dz(a, p[0] * a + p[1] * b + p[2], b) for a, b in R]; C.append((q, nn, [(w @ X, w @ Y) for w in q], renk, tur if abs(nn[1]) < .999 else 128))
KIR = (.56, .72, 1.0); e = .67; kare = lambda a, b, c: [(a, -c), (a, c), (b, c), (b, -c)]; r1 = [(0, -s1, TP), (0, s1, TP)]; r2 = [(-s2, 0, TP + s2 * U0), (s2, 0, TP - s2 * U0)]; k_ = .42; VR = 11.; YR = K2 + k_ * (WS + e - VR); r3 = [[(0, -i * k_, K2 + k_ * (WS + e)), (0, i * k_, YR - k_ * VR), (k_, 0, K2 - k_ * (A - e))] for i in (-1, 1)]      # kose bolumleri: kendi kucuk mahyasi olan cati
cati(kare(-e, A - e, WA + e), [r1], KIR); cati(kare(A - e, UF + e, WS + e), [r1, r2, *r3], KIR); s4 = (TP - K2) / (WE + e); cati(kare(UF + e, UL + e, WE + e), [[(0, -s4, TP), (0, s4, TP)]], KIR); o_ = .43; k_ = .42
for i in (-1, 1): al = [(UE - o_, i * WS), (UF + o_, i * WS), (UF + o_, i * (WL + o_)), (UE - o_, i * (WL + o_))]; cati(al, [[(k_, 0, K1 - k_ * (UE - o_)), (-k_, 0, K1 + k_ * (UF + o_)), (0, -i * k_, K1 + k_ * (WL + o_))]], KIR)
MH = (.56, .47, .42); KU2 = (.33, .36, .40)
for a, b, y in (((-e, 0), (12.2, 0), TP), ((28.2, 0), (UL + e, 0), TP), ((U0, WS + e), (U0, 8.1), TP), ((U0, -WS - e), (U0, -8.1), TP), *[((A - e + (WS + e - VR), i * VR), (13.9, i * VR), YR) for i in (-1, 1)], *[((25.5, i * VR), (UF + e, i * VR), YR) for i in (-1, 1)]): T.boru(u3(a, y + .02), u3(b, y + .02), .12, MH, 8, uc=True, puruz=.85)      # mahya kiremitleri
def kursun(a, b, ic, k, y, en=.46):                      # sacak boyunca kursun serit
    a, b, ic = dz(*a), dz(*b), dz(*ic); q = [u3(a, y + .03), u3(b, y + .03), u3(b + ic * en, y + .03 + k * en), u3(a + ic * en, y + .03 + k * en)]; T.ekle(q, dz(-ic[0] * k, 1, -ic[1] * k) / math.hypot(1, k), [(0, 0)] * 4, DUZ, KU2, puruz=.55, metal=.3); dort([u3(a, y - .04), u3(b, y - .04), u3(b, y + .03), u3(a, y + .03)], KU2, (-ic[0], 0, -ic[1]), kat=DUZ, puruz=.55, metal=.3)
for i in (-1, 1):
    kursun((-e, i * (WA + e)), (A - e, i * (WA + e)), (0, -i), s1, K2); kursun((UF + e, i * (WE + e)), (UL + e, i * (WE + e)), (0, -i), s4, K2); kursun((A - e, i * (WA + e)), (A - e, i * (WS + e)), (1, 0), k_, K2)
    for u0, u1 in ((A - e, U0 - 7.87), (U0 + 7.87, UF + e)): kursun((u0, i * (WS + e)), (u1, i * (WS + e)), (0, -i), k_, K2)
    x0, x1, z0, z1 = UE - o_, UF + o_, i * (WS + .02), i * (WL + o_); kursun((x0, z0), (x0, z1), (1, 0), k_, K1, .36); kursun((x1, z0), (x1, z1), (-1, 0), k_, K1, .36); kursun((x0, z1), (x1, z1), (0, -i), k_, K1, .36)
    f = lambda v, y: u3((UF + .02, i * v), y); vv = (TP - YR + k_ * VR) / (s1 + k_); dort([f(8.6, K2 - .1), f(WS + .55, K2 - .1), f(WS + .55, K2 + .05), f(VR, YR - .06), f(vv, TP - s1 * vv - .02), f(8.6, K2 + .1)], KREM, (1, 0, 0))      # kose catisinin dogu yani
    t = WL + o_ - WS; [T.boru(u3((x, z1), K1 + .06), u3((x + q * t, z0), K1 + k_ * t + .06), .10, MH, 6, uc=True, puruz=.85) for x, q in ((x0, 1), (x1, -1))]; T.boru(u3((x0 + t, z0), K1 + k_ * t + .05), u3((x1 - t, z0), K1 + k_ * t + .05), .10, MH, 6, uc=True, puruz=.85)
log('catilar', len(C))


# ============================================================ kasnak, kubbe, minare, kule
def koni(c, r0, y0, r1, y1, seg=32, renk=KREM, kat='cami', ao=(1., 1.), ofs=0., **o):
    a = np.linspace(0, 2 * np.pi, seg + 1) + ofs; g = math.atan2(r0 - r1, y1 - y0) if y1 != y0 else (math.pi / 2 if r0 > r1 else -math.pi / 2)
    for p, q in zip(a, a[1:]): f = lambda t, r, y: dz(c[0] + r * math.cos(t), y, c[1] + r * math.sin(t)); n = lambda t: dz(math.cos(t) * math.cos(g), math.sin(g), math.sin(t) * math.cos(g)); T.ekle([f(p, r0, y0), f(q, r0, y0), f(q, r1, y1), f(p, r1, y1)], np.array([n(p), n(q), n(q), n(p)]), [(p * max(r0, r1) / OLCEK, -y0 / OLCEK), (q * max(r0, r1) / OLCEK, -y0 / OLCEK), (q * max(r0, r1) / OLCEK, -y1 / OLCEK), (p * max(r0, r1) / OLCEK, -y1 / OLCEK)], kat, renk, [ao[0], ao[0], ao[1], ao[1]], **o)
def silme(c, pr, seg=32, renk=KREM, **o): [koni(c, a, y, b, z, seg, renk, **o) for (y, a), (z, b) in zip(pr, pr[1:])]
def yivli(c, r, y0, r1, y1, n=24, der=.09, renk=KREM):
    a = np.linspace(0, 2 * np.pi, 2 * n + 1)
    for k in range(2 * n):
        o0, o1 = (0, der) if k % 2 == 0 else (der, 0); f = lambda t, q, y, o: dz(c[0] + (q - o * q / max(r, r1)) * math.cos(t), y, c[1] + (q - o * q / max(r, r1)) * math.sin(t)); P = [f(a[k], r, y0, o0), f(a[k + 1], r, y0, o1), f(a[k + 1], r1, y1, o1), f(a[k], r1, y1, o0)]; m = (a[k] + a[k + 1]) / 2
        w = [1 if o == 0 else .55 for o in (o0, o1, o1, o0)]; dort(P, renk, dz(math.cos(m), .02, math.sin(m)), w, U=[(a[k] * r / OLCEK, -y0 / OLCEK), (a[k + 1] * r / OLCEK, -y0 / OLCEK), (a[k + 1] * r / OLCEK, -y1 / OLCEK), (a[k] * r / OLCEK, -y1 / OLCEK)])
KB, RK = (20.2, 0.), 7.35; kr = lambda t, r=RK: (KB[0] + r * math.cos(t), KB[1] + r * math.sin(t))
for k in range(36):                                     # kasnak: 12 goz, her gozde kemerli pencere, aralarda ikiz sutunlar
    p, q = kr(-2 * math.pi * k / 36), kr(-2 * math.pi * (k + 1) / 36); d, n, L = yon(p, q); T.duvar(p, q, 15., 15., 21., 21., 'cami', k * L, KREM, [dict(s=L / 2, g=.98, alt=17.7, boy=2.7, kemer='yuvarlak', dilim=11, derin=.3, dip=CAM)] if k % 3 == 1 else [], adim=9)
    if k % 3 == 1: halka(u3((dz(*p) + dz(*q)) / 2, 19.91), d, n, .49, .64, .07, .0, AK, 10, 0, math.pi)
KH, KT = 8.05, 17.55; [T.duvar(p, q, 15., 15., KT, KT, 'cami', 0, (.90, .88, .85), adim=6) for p, q in zip(*(lambda K: (K, K[1:] + K[:1]))([(KB[0] - KH, -KH), (KB[0] - KH, KH), (KB[0] + KH, KH), (KB[0] + KH, -KH)]))]; T.tepe([(KB[0] - KH, -KH), (KB[0] - KH, KH), (KB[0] + KH, KH), (KB[0] + KH, -KH)], KT, 'cami', (.62, .62, .63))      # kasnagin kare tabani
for k in range(12):
    t = -2 * math.pi * (k * 3) / 36
    for e_ in (-.035, .035): c = kr(t + e_, RK + .16); silme(c, [(16.9, .24), (17.25, .24), (17.3, .17), (20.3, .15), (20.35, .19), (20.65, .24), (20.72, .24), (20.72, .0)], 8, AK)
    c = kr(t, RK + .30); silme(c, [(21.6, .30), (22.45, .30), (22.5, .38), (22.62, .38), (22.85, .10), (22.9, .0)], 10, AK)
silme(KB, [(20.70, RK), (20.8, RK + .28), (21.0, RK + .30), (21.2, RK + .52), (21.45, RK + .70), (21.62, RK + .70), (21.72, RK + .1)], 72, (1., .97, .92)); silme(KB, [(21.6, RK + .1), (22.5, RK + .1), (22.55, RK + .28), (22.72, RK + .28), (22.72, 7.44)], 72, KREM)
for k in range(24): t = 2 * math.pi * (k + .5) / 24; c = kr(t, RK + .1); n = dz(math.cos(t), math.sin(t)); daire(u3(c, 22.08), dz(-n[1], n[0]), n, .22, CAM, .03, 12); halka(u3(c, 22.08), dz(-n[1], n[0]), n, .22, .31, .05, .0, AK, 12)
RB, KU = 7.5, (.41, .43, .44); a = np.linspace(0, math.pi / 2, 15)
for p, q in zip(a, a[1:]): m = 72; koni(KB, RB * math.cos(p), 22.7 + RB * .98 * math.sin(p), RB * math.cos(q), 22.7 + RB * .98 * math.sin(q), m, KU, DUZ, puruz=.48, metal=.35, isik=.7)
for k in range(36):
    t = 2 * math.pi * k / 36; f = lambda s: dz(KB[0] + (RB + .015) * math.cos(s) * math.cos(t), 22.7 + (RB * .98 + .015) * math.sin(s), KB[1] + (RB + .015) * math.cos(s) * math.sin(t))
    for p, q in zip(a[:-2], a[1:-1]): T.boru(f(p), f(q), .035, (.33, .35, .37), 4, puruz=.5, metal=.35)
def alem(c, y, b=1.): silme(c, [(y, .10 * b), (y + .25 * b, .05 * b), (y + .32 * b, .16 * b), (y + .55 * b, .16 * b), (y + .62 * b, .04 * b), (y + .80 * b, .11 * b), (y + .98 * b, .11 * b), (y + 1.05 * b, .03 * b), (y + 1.8 * b, .0)], 10, (.55, .47, .30), kat=DUZ, puruz=.35, metal=.85)
alem(KB, 22.7 + RB * .98 - .05, 1.5); log('kubbe', T.n)
def serefe(c, r, y, seg=24):                             # serefe korkulugu
    koni(c, r, y, r, y + .22, seg, AK); koni(c, r, y + .22, r - .14, y + .22, seg, AK)
    for k in range(seg * 2): t = 2 * math.pi * k / (seg * 2); kutu3(dz(c[0] + (r - .07) * math.cos(t), y + .62, c[1] + (r - .07) * math.sin(t)), dz(-math.sin(t), math.cos(t)), (.10 if k % 4 else .2, .82, .10), AK)
    silme(c, [(y + 1.0, r - .15), (y + 1.0, r + .03), (y + 1.18, r + .03), (y + 1.18, r - .17), (y + 1.0, r - .17)], seg, AK)
M = (9.88, 11.38 - 0.35); silme(M, [(14.8, 1.45), (15.9, 1.45), (16.1, 1.30), (16.1, 1.0)], 24, AK)
for y0, y1, r0, r1 in ((16.1, 18.5, 1.24, 1.22), (18.7, 22.4, 1.21, 1.18), (22.6, 26.0, 1.17, 1.14)): yivli(M, r0, y0, r1, y1); silme(M, [(y1, r1 - .2), (y1, r1 - .02), (y1 + .04, r1 + .08), (y1 + .16, r1 + .08), (y1 + .2, r1 - .02), (y1 + .2, r1 - .2)], 24, AK)
silme(M, [(26.2, 1.13), (26.9, 1.13), (26.95, 1.22), (27.1, 1.22), (27.1, .95)], 24, AK); [daire(dz(M[0], 26.55, M[1]) + dz(math.cos(t), 0, math.sin(t)) * 1.13, dz(-math.sin(t), math.cos(t)), dz(math.cos(t), math.sin(t)), .13, (.42, .39, .35), .012, 8) for t in np.linspace(0, 2 * math.pi, 18, endpoint=False)]; yivli(M, 1.13, 27.1, 1.16, 28.1)
for k in range(4):                                       # mukarnasli serefe alti
    r0, y = 1.20 + k * .17, 28.1 + k * .50; koni(M, r0, y, r0 + .17, y + .5, 24, KREM, ao=(.62, .85))
    for j in range(16): t = 2 * math.pi * (j + .5 * (k % 2)) / 16; kutu3(dz(M[0] + (r0 + .10) * math.cos(t), y + .27, M[1] + (r0 + .10) * math.sin(t)), dz(-math.sin(t), math.cos(t)), (.24 + .03 * k, .44, .22), AK)
silme(M, [(30.1, 1.86), (30.15, 1.98), (30.32, 1.98), (30.32, .9)], 24, AK); serefe(M, 1.92, 30.32); yivli(M, .98, 30.3, .95, 34.0, 20, .07); silme(M, [(34.0, .8), (34.0, .94), (34.05, 1.02), (34.9, 1.02), (34.95, 1.14), (35.12, 1.14), (35.12, .9)], 20, AK); yivli(M, 1.10, 35.12, .05, 41.0, 16, .10, (1.0, .97, .92)); alem(M, 40.9, .8)
kutu3(dz(M[0] - .93, 31.4, M[1]), dz(0, 1), (.62, 1.9, .16), (.16, .11, .08), DUZ)
# eski can kulesi (kuzeybati): cizgili dort kose govde, ustunde korkuluk ve kisa ikinci serefesiz minare
Q = (9.75, -10.75); yk = 1.55; sq = lambda h: [(Q[0] - h, Q[1] - h), (Q[0] - h, Q[1] + h), (Q[0] + h, Q[1] + h), (Q[0] + h, Q[1] - h)]; serit(sq(yk), 14.8, 23.6, 0, True)
for i in range(4):
    a, b = sq(yk)[i], sq(yk)[(i + 1) % 4]; d, n, L = yon(a, b); c = (dz(*a) + dz(*b)) / 2; f = lambda x, y, o=.02: u3(c + d * x + n * o, y); q = [(-.62, 17.6)] + [(.62 * math.sin(t), 21.4 + .62 * math.cos(t)) for t in np.linspace(-math.pi / 2, math.pi / 2, 13)] + [(.62, 17.6)]
    dort([f(*v) for v in q], (.86, .84, .80), (n[0], 0, n[1]), .8); halka(f(0, 21.4, 0), d, n, .62, .82, .07, .0, AK, 12, 0, math.pi); [kutu3(f(x, 19.5, .03), d, (.2, 3.8, .1), AK) for x in (-.72, .72)]; halka(f(0, 16.6, 0), d, n, .32, .46, .06, .0, AK, 14); daire(f(0, 16.6, 0), d, n, .32, (.5, .47, .42), .015, 14)
supur(sq(yk), [(23.6, .0), (23.7, .12), (23.95, .15), (24.1, .32), (24.35, .36), (24.5, .60), (24.72, .62), (24.74, -1.4)], lambda j, k: (.98, .95, .9))
for i in range(4):
    a, b = sq(yk + .45)[i], sq(yk + .45)[(i + 1) % 4]; d, n, L = yon(a, b); kutu3(u3((dz(*a) + dz(*b)) / 2, 25.72), d, (L + .2, .16, .22), AK); kutu3(u3((dz(*a) + dz(*b)) / 2, 24.80), d, (L + .2, .14, .2), AK); [kutu3(u3(dz(*a) + d * s, 25.25), d, (.11, .8, .11), AK) for s in np.linspace(.25, L - .25, 14)]; kutu3(u3(a, 25.3), d, (.3, 1.15, .3), AK)
silme(Q, [(24.7, 1.0), (25.3, 1.0), (25.35, .92), (25.35, .75)], 20, AK); yivli(Q, .92, 25.35, .88, 31.3, 20, .07); silme(Q, [(31.3, .7), (31.3, .87), (31.35, .96), (32.3, .96), (32.35, 1.08), (32.5, 1.08), (32.5, .85)], 20, AK); yivli(Q, 1.04, 32.5, .05, 38.6, 16, .10, (1.0, .97, .92)); alem(Q, 38.5, .8); log('minare', T.n)

# ============================================================ bati cephesi: ikiz yarim sutunlar
d, n = dz(0, 1), dz(-1, 0)
for v in (-WA + 1.65, -2.125, 2.125, WA - 1.65):
    f = lambda x, y, o=0.: u3(dz(0, v) + d * x + n * o, y); kutu3(f(0, .1, .18), d, (1.0, 2.5, .5), AK); kutu3(f(0, 1.40, .20), d, (1.14, .16, .62), AK); kutu3(f(0, .45, .44), d, (.66, 1.1, .03), (.93, .91, .88))
    for y0, y1 in ((1.48, 5.55), (6.75, 9.75)):
        for x in (-.24, .24): c = dz(0, v + x) + n * .20; silme(c, [(y0, .24), (y0 + .14, .24), (y0 + .2, .18)], 10, AK); yivli(c, .165, y0 + .2, .15, y1 - .4, 8, .025, AK); silme(c, [(y1 - .4, .16), (y1 - .34, .19), (y1 - .28, .16), (y1 - .05, .27), (y1, .27)], 10, AK)
        kutu3(f(0, y1 + .10, .20), d, (1.06, .20, .56), AK)
    kutu3(f(0, 6.15, .17), d, (.86, .80, .44), AK); kutu3(f(0, 6.62, .20), d, (1.12, .18, .60), AK); kutu3(f(0, 6.15, .40), d, (.55, .5, .04), (.90, .87, .82)); kutu3(f(0, 10.15, .20), d, (1.0, .42, .5), AK)
for v in (-4.25, 4.25): f = lambda x, y, o=0.: u3(dz(0, v) + d * x + n * o, y); [kutu3(f(x, y, .235), d, b, AK) for x, y, b in ((0, .95, (2.1, .08, .1)), (0, -.0, (2.1, .08, .1)), (-1.02, .47, (.08, .95, .1)), (1.02, .47, (.08, .95, .1)))]; [kutu3(f(.27 * math.cos(t), .47 + .27 * math.sin(t), .24), d * math.cos(t) + 0, (.02, .02, .04), KREM) for t in ()]; halka(f(0, .47, .225), d, n, .10, .36, .035, .0, (.93, .91, .88), 24)

# ============================================================ cevre: hepsi fotograflarda gorunen parcalar
S2 = Ag(); S2.kir = .35; ENGEL, AGAC = [], []; dk = lambda c, d, a, b: [tuple(dz(*c) + dz(*d) * x + dz(-d[1], d[0]) * y) for x, y in ((-a, -b), (-a, b), (a, b), (a, -b))]
def engel(P, kapali=True): ENGEL.extend([[*dun(*a), *dun(*b)] for a, b in zip(P, P[1:] + (P[:1] if kapali else []))])
# --- batidaki tas bina (foto 08 ve 01: dogu duvari, cati terasi, demir korkuluk)
YB, YH = [(-20.5, -7.0), (-20.9, 17.85), (-6.86, 18.25), (-6.1, -7.4)], 7.3
for i in range(4):
    a, b = YB[i], YB[(i + 1) % 4]; d, n, L = yon(a, b); H = []
    if i == 2: H = [dict(s=1.7 + 3.05 * k, g=1.12, alt=.85, boy=3.0, kemer='yuvarlak', dilim=13, derin=.32, dip=CAM, renk=(.70, .68, .64)) for k in range(8)] + [dict(s=s, g=.40, alt=4.35, boy=1.42, derin=.30, dip=CAM, renk=(.66, .64, .60)) for s in (3.2, 9.3, 15.4, 21.5)]
    S2.duvar(a, b, -1.4, -1.4, YH, YH, 'cami', i * 5.3, (.97, .96, .97), H, adim=4, yer=(0, 0), isik=.22); f = lambda x, y, o=0.: u3(dz(*a) + d * x + n * o, y); S2.kutu(f(L / 2, YH + .07, -.12), (L + .16, .16, .46), X=(d[0], 0, d[1]), kat='cami', renk=(.86, .84, .80), alt=True, isik=.22); dort([f(0, YH - .3, -.35), f(L, YH - .3, -.35), f(L, YH, -.35), f(0, YH, -.35)], (.8, .78, .75), (-n[0], 0, -n[1]), ag=S2)
    for h in H:                                          # pencere demirleri
        for x in np.linspace(-h['g'] / 2 + .12, h['g'] / 2 - .12, 5 if h['g'] > 1 else 2): tel(f(h['s'] + x, h['alt'], -.06), f(h['s'] + x, h['alt'] + h['boy'] - (.12 if h['g'] < 1 else .56 - math.sqrt(max(0, .3136 - x * x))), -.06), .012)
        for y in np.arange(h['alt'] + .3, h['alt'] + h['boy'] - .3, .45): tel(f(h['s'] - h['g'] / 2, y, -.06), f(h['s'] + h['g'] / 2, y, -.06), .012)
    m = round(L / 1.7)
    for k in range(m): tel(f(k * L / m, YH + .14, -.10), f(k * L / m, YH + 1.24, -.10), .024); x0, x1 = k * L / m, (k + 1) * L / m; [tel(f(x0, YH + y, -.10), f(x1, YH + y, -.10), .014) for y in (.26, .98, 1.10)]; [tel(f(x0 + (x1 - x0) * q / 9, YH + .26, -.10), f(x0 + (x1 - x0) * q / 9, YH + .98, -.10), .008) for q in range(1, 9)]
    if i == 2: [(S2.kutu(f(s, YH - .42, .28), (.24, .22, .75), X=(d[0], 0, d[1]), kat='cami', renk=(.8, .78, .74), alt=True), tel(f(s, YH - .5, .60), f(s, YH - 1.35, .60), .014)) for s in (4., 10.2, 16.3, 22.4)]      # corten taslari ve zincirleri
dort([u3(p, YH - .3) for p in YB], (.20, .205, .225), (0, 1, 0), ag=S2)
# --- onun kuzeyindeki eski moloz tas yapi (foto 08'de geçidin sonunda, foto 01'de solda)
MB = [(-14., -21.6), (-14., -10.8), (-6.6, -10.6), (-5.4, -11.7), (-4.9, -21.6)]
for a, b in zip(MB, MB[1:] + MB[:1]): S2.duvar(a, b, -1.4, -1.4, 6.0, 6.0, 'karma', a[0], (.92, .87, .80), adim=3, yer=(0, 0), isik=.15); d, n, L = yon(a, b); S2.kutu(u3((dz(*a) + dz(*b)) / 2 - n * .12, 6.06), (L + .1, .22, .5), X=(d[0], 0, d[1]), kat='karma', renk=(.95, .90, .84), alt=True, isik=.15)
S2.tepe(MB, 5.9, 'cakil', (.55, .56, .58), isik=.1)
# --- sadirvan (foto 01): sekiz sutun, kiremit cati, mermer hazne
SC, MR = (35.0, 22.2), (1.22, 1.24, 1.27); y0 = zem(SC[0]); kq = lambda r, k: (SC[0] + r * math.cos((k + .5) * math.pi / 4), SC[1] + r * math.sin((k + .5) * math.pi / 4)); okt = lambda r: [kq(r, -k) for k in range(8)]
for r, ya, yb, q in ((3.0, -.5, .14, (.60, .61, .64)), (1.42, .14, .42, MR), (1.22, .42, 1.22, MR), (.80, 1.22, 1.62, MR)):
    P = okt(r); [dort([u3(a, y0 + ya), u3(b, y0 + ya), u3(b, y0 + yb), u3(a, y0 + yb)], q, dz(yon(a, b)[1][0], 0, yon(a, b)[1][1])) for a, b in zip(P, P[1:] + P[:1])]; dort([u3(p, y0 + yb) for p in P], q, (0, 1, 0))
for k in range(8):
    c = kq(2.55, k); silme(c, [(y0 + .14, .21), (y0 + .30, .21), (y0 + .36, .145), (y0 + 2.34, .125), (y0 + 2.40, .16), (y0 + 2.56, .23), (y0 + 2.66, .23)], 12, MR); a, b = kq(3.32, k), kq(3.32, k + 1); tp = u3(SC, y0 + 3.78); q = [u3(b, y0 + 2.84), u3(a, y0 + 2.84), tp]; nn = np.cross(q[1] - q[0], q[2] - q[0]); nn *= np.sign(nn[1]) / np.linalg.norm(nn); X = np.cross(dz(0, 1, 0), nn); X /= np.linalg.norm(X); Y = np.cross(nn, X); C.append((q, nn, [(w @ X, w @ Y) for w in q], KIR, 255))
    d, n, L = yon(b, a); c = (dz(*a) + dz(*b)) / 2; n = n * np.sign(n @ (c - dz(*SC))); kutu3(u3(c - n * .02, y0 + 2.74), d, (L + .02, .22, .05), (.60, .64, .68), DUZ, puruz=.6); T.ekle([u3(a, y0 + 2.66), u3(b, y0 + 2.66), u3(SC, y0 + 2.66)], (0, -1, 0), [(0, 0)] * 3, DUZ, (.72, .70, .66), puruz=.8); T.boru(u3(a, y0 + 2.86), tp + dz(0, .03, 0), .055, (.80, .74, .70), 6, uc=True, puruz=.9)
    m = dz(math.cos((k + 1) * math.pi / 4), math.sin((k + 1) * math.pi / 4)); kutu3(u3(dz(*SC) + m * 1.16, y0 + .98), dz(-m[1], m[0]), (.05, .05, .16), (.62, .60, .55), DUZ, puruz=.25, metal=.9); kutu3(u3(dz(*SC) + m * 1.95, y0 + .32), dz(-m[1], m[0]), (.36, .36, .36), MR)
engel(okt(2.72))
# --- dogudaki bahce duvari ve demir parmakligi (foto 01)
a, b = (46.2, -6.), (46.2, 21.4); d, n, L = yon(a, b); f = lambda x, y, o=0.: u3(dz(*a) + d * x + n * o, zem(46.2) + y); kutu3(f(L / 2, .0), d, (L, 1.2, .36), (.82, .80, .76)); kutu3(f(L / 2, .64), d, (L + .06, .10, .46), AK); engel([a, b], False)
for k in range(17): kutu3(f(k * L / 16, 1.22), d, (.07, 1.1, .07), (.10, .10, .11), DUZ, ag=YK, puruz=.6, metal=.4)
[tel(f(0, y), f(L, y), .018) for y in (.82, 1.62)]; [tel(f(x, .7), f(x, 1.74), .009) for x in np.arange(.14, L, .14)]
# --- banklar (foto 08, 09, 01), lamba direkleri, agaclar
for u, v, a in ((-6.05, 11.2, 0), (-5.92, 6.4, 0), (-5.80, 2.2, 0), (-.95, 4.2, 180), (-2.4, -9.6, 90), (39.0, -11.4, 0), (36.2, -18.75, -90), (17.5, 14.25, 90)):
    n = dz(math.cos(math.radians(a)), math.sin(math.radians(a))); d = dz(-n[1], n[0]); h0 = zem(u); f = lambda x, y, o=0.: u3(dz(u, v) + d * x + n * o, h0 + y); TH = (.66, .43, .20); DM = (.07, .07, .08)
    for o, y in ((-.16, .45), (-.03, .455), (.10, .455), (.23, .45)): YK.kutu(f(0, y, o), (1.5, .035, .11), X=(d[0], 0, d[1]), renk=TH, puruz=.55)
    for o, y in ((-.25, .62), (-.285, .75), (-.32, .88)): YK.kutu(f(0, y, o), (1.5, .11, .035), X=(d[0], 0, d[1]), renk=TH, puruz=.55)
    for x in (-.70, .70): ac = np.linspace(0, math.pi, 9); p = [f(x, 0, .30)] + [f(x, .42 + .24 * math.sin(t), .02 + .28 * math.cos(t)) for t in ac] + [f(x, 0, -.26)]; [YK.boru(q, r, .024, DM, 6, uc=True, puruz=.5, metal=.5) for q, r in zip(p, p[1:])]; YK.boru(f(x, .42, -.25), f(x, .95, -.35), .022, DM, 6, uc=True, puruz=.5, metal=.5); YK.boru(f(x, .42, .28), f(x, .42, -.25), .018, DM, 5, puruz=.5, metal=.5)
    engel(dk((u, v), d, .78, .36))
for u, v, h, k in ((-6.15, 20.4, 4.9, 3), (-.4, -11.2, 4.4, 1), (43.6, 24.2, 4.6, 2)):
    h0 = zem(u); BY = (.80, .79, .72); T.boru(dz(u, h0 - .3, v), dz(u, h0 + h, v), .055, BY, 10, puruz=.5); T.boru(dz(u, h0 - .1, v), dz(u, h0 + .7, v), .085, BY, 10, puruz=.5); engel(dk((u, v), (1, 0), .12, .12))
    for q in range(k): t = 2.1 * q + .4; g = dz(math.cos(t), math.sin(t)); c = dz(u, h0 + h - .25 - .45 * q, v); T.boru(c, c + dz(g[0] * .30, .05, g[1] * .30), .03, BY, 6, puruz=.5); T.boru(c + dz(g[0] * .22, .02, g[1] * .22), c + dz(g[0] * .42, -.06, g[1] * .42), .07, BY, 12, r1=.105, puruz=.45); daire(c + dz(g[0] * .425, -.06, g[1] * .425), dz(-g[1], g[0]), g, .09, (.95, .93, .85), .0, 12)
for u, v, tur, boy in ((20.9, 19.7, 'agac', 9.0), (30.6, 21.4, 'agac', 7.5), (25.3, -21.2, 'agac', 7.2), (29.2, -23.6, 'selvi', 9.6), (1.2, -16.8, 'selvi', 10.5), (43.2, 18.2, 'agac', 6.4)): AGAC.append([*dun(u, v).round(2).tolist(), tur, boy, round(Y0 + zem(u), 2)]); engel(dk((u, v), (1, 0), .20, .20))
log('cevre', T.n, S2.n, YK.n, len(ENGEL))

# ============================================================ dunyaya tasi, yaz
def dunyaya(P): return np.column_stack([ORG[0] + E1[0] * P[:, 0] + E2[0] * P[:, 2], P[:, 1] + Y0, ORG[1] + E1[1] * P[:, 0] + E2[1] * P[:, 2]])
def don(N): return np.column_stack([E1[0] * N[:, 0] + E2[0] * N[:, 2], N[:, 1], E1[1] * N[:, 0] + E2[1] * N[:, 2]])
B, yer, o = [], {}, 0
def yaz(ad, a, t):
    global o; b = np.ascontiguousarray(a).astype(t).tobytes(); b += bytes(-len(b) % 4); yer[ad] = [o, len(b)]; B.append(b); o += len(b)
KO = OLCEK / (18 * SR)                                   # bu yapida bir sira 29.85 cm
OL2 = 1.55                                                # yan binanin taslari daha iri
def dizi2(g, h):                                          # iki agi birlestirir, ikincinin tas olcegi buyuk
    a, b = g.dizi(), h.dizi(); b = list(b); b[2] = b[2] / OL2; b[5] = b[5] + len(a[0]); return [np.concatenate(q) for q in zip(a, b)]
for q, nn, *_ in C:                                      # sacaklarin alti ve kiremidin kalinligi
    T.ekle([v - nn * .07 for v in q], -nn, [(0, 0)] * len(q), DUZ, (.30, .25, .21), .75, puruz=.9); m_ = sum(q) / len(q)
    for v, w in zip(q, q[1:] + q[:1]):
        k_ = np.cross(nn, w - v)
        if np.linalg.norm(k_) > 1e-3: k_ = k_ / np.linalg.norm(k_); dort([v, w, w - nn * .07, v - nn * .07], (.46, .27, .19), k_ * (1 if k_ @ ((v + w) / 2 - m_) > 0 else -1), .8, DUZ, puruz=.9)
for ad, g in (('tas', dizi2(T, S2)), ('yakin', YK.dizi())):
    P, N, U, Cc, K, I = g; U = U.copy(); m = K[:, 0] == KAT['cami']; U[m] = U[m] * KO + [0, S0 / (18 * SR)]; [yaz(f'{ad}_{k}', v, t) for k, v, t in (('p', dunyaya(P), '<f4'), ('n', don(N), '<f4'), ('u', U, '<f4'), ('c', Cc, 'u1'), ('k', K, 'u1'), ('t', I, '<i4'))]
P, N, U, Cc, I = [], [], [], [], []
for q, nn, uv, r, tur in C:
    b = sum(len(x) for x in P); q = np.array(q); w = np.cross(q[1] - q[0], q[2] - q[0]); s = [(0, i, i + 1) if w @ nn < 0 else (0, i + 1, i) for i in range(1, len(q) - 1)]; P.append(q); N.append(np.tile(nn, (len(q), 1))); U.append(uv); Cc.append(np.tile([*(np.array(r) * 255).clip(0, 255), tur], (len(q), 1))); I += [(a + b, c + b, e + b) for a, c, e in s]
[yaz(f'cati_{k}', v, t) for k, v, t in (('p', dunyaya(np.concatenate(P)), '<f4'), ('n', don(np.concatenate(N)), '<f4'), ('u', np.concatenate(U), '<f4'), ('c', np.concatenate(Cc), 'u1'), ('t', np.array(I), '<i4'))]
open(f'{O}/cami.bin', 'wb').write(b''.join(B)); mr = dun(20, 0); json.dump(dict(yer=yer, merkez=mr.round(2).tolist(), agac=AGAC, avlu=[*dun(19.9, -.4).round(3).tolist(), E1[0], E1[1], 26.3, 30.6]), open(f'{O}/cami.json', 'w'))
DIS = [p for P_ in [ALT] for p in P_]; DW = [dun(*p).round(3).tolist() for p in kaydir(DIS, .30)]
# --- avlu: gercekte duz; 30 m'lik yukseklik verisi binanin altinda 5 m egim gosteriyor. Bina cevresi duzlenir, 45 m'de araziye karisir
R_, UX, UZ = 75, -13200, -12300; ci, cj = int((mr[0] - UX) / 5), int((mr[1] - UZ) / 5); n5 = 4801; Y5 = np.memmap(f'{V}/yuk5.i16', '<i2', 'r+', shape=(n5, n5)); dl = np.s_[cj - R_ // 5 - 1:cj + R_ // 5 + 2, ci - R_ // 5 - 1:ci + R_ // 5 + 2]; hf = f'{V}/cami_ham.npy'
if not os.path.exists(hf): np.save(hf, np.array(Y5[dl]))
ham = np.load(hf) / 50.; gz, gx = np.mgrid[dl]; gx, gz = gx * 5 + UX, gz * 5 + UZ; ui, vi = ((gx - ORG[0]) * E1[0] + (gz - ORG[1]) * E1[1]), ((gx - ORG[0]) * E2[0] + (gz - ORG[1]) * E2[1]); D5 = np.hypot(np.maximum(np.maximum(-ui, ui - UL), 0), np.maximum(np.abs(vi) - WL, 0)); w = 1 - np.clip((D5 - 7) / 40, 0, 1); w = w * w * (3 - 2 * w); y = ham * (1 - w) + (Y0 - .02 - EGIM * ui.clip(-20, 60)) * w; Y5[dl] = np.round(y * 50).astype('<i2'); Y5.flush()
json.dump(dict(yol=11374, r=[v for p in DW for v in p], merkez=mr.round(2).tolist(), alan=[v for p in DW for v in p], meydan=[v for q in ((-6.4, -31.), (-6.4, 30.2), (46.2, 30.2), (46.2, -31.)) for v in dun(*q).round(3).tolist()], ek=[dict(t={'building': 'yes', 'building:levels': '2'}, r=[v for p in YB for v in dun(*p).round(3).tolist()], h=YH), dict(t={'building': 'yes', 'building:levels': '2'}, r=[v for p in MB for v in dun(*p).round(3).tolist()], h=6.)], engel=[[round(v, 3) for v in q] for q in ENGEL]), open(f'{V}/cami_alan.json', 'w')); log(f'yazildi {o/1e6:.1f} MB, tas {T.n} + {YK.n} nokta, {sum(len(t) for t in T.T) + sum(len(t) for t in YK.T)} ucgen, cati {len(I)} ucgen; avlu en cok {np.abs(y - ham).max():.1f} m degisti')
