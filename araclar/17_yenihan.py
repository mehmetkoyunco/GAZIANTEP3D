# Yeni Han (1557): kapi, avlu, kavisli merdivenler, camli ve acik kemerler fotograflardan (foto_han/yenihan/01, 02, foto/yenihan/01)
KREM, PIR = (1.20, 1.12, .97), (.74, .58, .30)
def demir_kork(P, h=.95, renk=(.07, .12, .27), adim=1.6, cubuk=3, pano=None, r=.024):
    """P: tabandaki 3B noktalar (kirik cizgi). dikme, yatay cubuklar; pano: aralara gerilmis levha rengi"""
    for a, b in zip(P, P[1:]):
        a, b = dz(*a), dz(*b); L = float(np.linalg.norm(b - a)); k = max(1, round(L / adim)); Y_ = dz(0, 1, 0); f = lambda t, v: a + (b - a) * t + Y_ * v; e = b - a; n_ = dz(-e[2], 0, e[0])
        for i in range(k + 1): tel(f(i / k, -.05), f(i / k, h), r, renk, 5, G.T, .5, .4)
        for i in range(cubuk): tel(f(0, h * (1 - i / cubuk)), f(1, h * (1 - i / cubuk)), r * (1. if i == 0 else .7), renk, 5, G.T if i == 0 else G.Y, .5, .4)
        if pano: [dort([f(.03, .10), f(.97, .10), f(.97, h - .08), f(.03, h - .08)], pano, n_ * s, DUZ, puruz=.6) for s in (1, -1)]


def yelpaze(c, d, n, ys, r, rw, h, dt, m, x1, on=.03, R_=None, faz=0):
    """kapi kemerinin iki yaninda yatay gelip kemere dogru kirilan ak-kara tas siralari (foto_han/yenihan/01)"""
    R_ = R_ or ((*KARA_T, 'bazalt'), (*AK_T, 'pursefa')); R1 = r + rw; th = [min(i * dt, math.pi / 2) for i in range(m + 1)]; f = lambda p, s: u3(c + d * p[0] * s + n * on, ys + p[1])
    def nk(i):
        t = th[i]; v = h * t / dt; q = v / math.sin(t) if t > 0 else h / dt
        if q <= R1: e = (math.sqrt(max(0., R1 * R1 - v * v)), v); return e, e, v
        return (q * math.cos(t), v), (R1 * math.cos(t), R1 * math.sin(t)), v
    N = [nk(i) for i in range(m + 1)]
    for i in range(m):
        (b0, e0, v0), (b1, e1, v1) = N[i], N[i + 1]; r_ = R_[(i + faz) % 2]
        for s in (-1, 1):
            dort([f((x1, v0), s), f(b0, s), f(b1, s), f((x1, v1), s)], r_[:3], u3(n, 0), r_[3])
            if e0 != b0 or e1 != b1: dort([f(b0, s), f(e0, s), f(e1, s), f(b1, s)], r_[:3], u3(n, 0), r_[3])
            dort([f((x1, v0), s), f((x1, v1), s), f((x1, v1), s) - u3(n, 0) * on, f((x1, v0), s) - u3(n, 0) * on], r_[:3], u3(d, 0) * s, r_[3])
    return ys + N[-1][2]


def havuz(c, y, d, r=2.15, h=.55, m=8, renk=(1.02, 1., .95)):
    """sekiz kose tas havuz: genis kenar tasi, turkuaz su, ortada kucuk canakli ayak"""
    d = dz(*d); n = dz(-d[1], d[0]); t = [2 * math.pi * (i + .5) / m for i in range(m)]; f = lambda i, q, v: u3(c + d * (math.cos(t[i % m]) * q) + n * (math.sin(t[i % m]) * q), y + v)
    for i in range(m):
        o = (f(i, 1, 0) + f(i + 1, 1, 0)) / 2 - u3(c, y)
        for q0, v0, q1, v1, k in ((r, -.1, r, h - .13, 1.), (r + .07, h - .13, r + .07, h, 1.08)): dort([f(i, q0, v0), f(i + 1, q0, v0), f(i + 1, q1, v1), f(i, q1, v1)], tuple(k * v for v in renk), o, 'kurkcu')
        dort([f(i, r, h - .13), f(i + 1, r, h - .13), f(i + 1, r + .07, h - .13), f(i, r + .07, h - .13)], renk, (0, -1, 0), 'kurkcu'); dort([f(i, r + .07, h), f(i + 1, r + .07, h), f(i + 1, r - .38, h), f(i, r - .38, h)], (1.12, 1.09, 1.02), (0, 1, 0), 'pursefa')
        dort([f(i, r - .38, h), f(i + 1, r - .38, h), f(i + 1, r - .38, .1), f(i, r - .38, .1)], (.42, .72, .70), -o, DUZ, puruz=.3); dort([f(i, r - .38, h - .15), f(i + 1, r - .38, h - .15), u3(c, y + h - .15)], (.13, .42, .41), (0, 1, 0), DUZ, ozel=CAMLI, puruz=.05)
    tel(u3(c, y + .1), u3(c, y + 1.25), .11, (.82, .79, .72), 10, G.T, .8, 0., r1=.08); tel(u3(c, y + .92), u3(c, y + 1.04), .10, (.82, .79, .72), 16, G.T, .8, 0., r1=.46); tel(u3(c, y + 1.04), u3(c, y + 1.10), .46, (.84, .81, .74), 16, G.T, .8, 0.); tel(u3(c, y + 1.09), u3(c, y + 1.105), .42, (.12, .34, .33), 16, G.T, .08, 0., uc=True)
    engel([f(i, r + .1, 0)[[0, 2]] for i in range(m)], True)


def kavisli_merdiven(P, u0, v0, s, a=5.2, b=4.4, en=1.3, y=0., y1=4., m=22, renk=KREM):
    """avluya cikan yarim kule: icinde ust kata cikan ceyrek elips merdiven, altinda bombeli duvar, gecit yaninda duz duvar ve teras. s: +1 guney, -1 kuzey"""
    t = [math.pi / 2 * i / m for i in range(m + 1)]; f = lambda i, e, v: u3(P(u0 + (a - e) * math.cos(t[i]), v0 + s * (b - e) * math.sin(t[i])), v); h = (y1 - y) / m; o_ = u3(P(u0, v0 + s * .5), 0)
    for i in range(m):
        k = y + h * (i + 1); q = (f(i, 0, 0) + f(i + 1, 0, 0)) / 2 - o_; q[1] = 0; mr = (.74, .72, .68)
        dort([f(i, -.04, k), f(i + 1, -.04, k), f(i + 1, en, k), f(i, en, k)], mr, (0, 1, 0), 'beton'); dort([f(i, -.04, k - h), f(i, en, k - h), f(i, en, k), f(i, -.04, k)], (.62, .60, .56), f(i, 0, 0) - f(i + 1, 0, 0), 'beton')
        dort([f(i, -.04, k), f(i + 1, -.04, k), f(i + 1, -.04, k - .34), f(i, -.04, k - .34)], (.80, .77, .70), q, 'beton', metal=.6); dort([f(i, -.04, k - .34), f(i + 1, -.04, k - .34), f(i + 1, .30, k - .34), f(i, .30, k - .34)], (.62, .60, .55), (0, -1, 0), 'beton'); i and dort([f(i, -.04, k - .34), f(i, .30, k - .34), f(i, .30, k - h - .34), f(i, -.04, k - h - .34)], (.62, .60, .55), f(i + 1, 0, 0) - f(i, 0, 0), 'beton')
        dort([f(i, .28, y - .4), f(i + 1, .28, y - .4), f(i + 1, .28, k - .34), f(i, .28, k - .34)], renk, q, 'beton', metal=.6); dort([f(i, en, k), f(i + 1, en, k), f(i + 1, en, y1), f(i, en, y1)], renk, q, 'beton', metal=.4)
    I_ = [f(i, en, y1) for i in range(m + 1)]; dort([u3(P(u0 - .1, v0), y1)] + I_ + [u3(P(u0 - .1, v0 + s * (b - en)), y1)], (.70, .68, .64), (0, 1, 0), 'beton'); w = P(u0, v0 + s) - P(u0, v0); w = w / np.hypot(*w); A_, B_ = P(u0 - .1, v0), P(u0 + a - en, v0)
    cephe(*((A_, B_) if yon(A_, B_)[1] @ w < 0 else (B_, A_)), y - .4, y1, 'beton', (), renk, metal=.6); C_ = P(u0 + a - .28, v0); cephe(*((B_, C_) if yon(B_, C_)[1] @ w < 0 else (C_, B_)), y - .4, y + h * .4, 'beton', (), renk)
    d_, n_, L_ = yon(A_, B_); c = ara(A_, B_, .5) - w * .16
    for v, o, kk in ((y1 - .02, .22, .13), (y1 - .15, .13, .13), (y1 - .28, .05, .13)): kutu(u3(ara(A_, B_, .5) - w * (o / 2 - .12), v), d_, (L_ + .1, kk, o + .24), (.86, .82, .74), 'beton')
    R_ = dict(renk=(.08, .08, .09), pano=(.72, .62, .40), adim=1.1); demir_kork([u3(P(u0, v0) - w * .12, y1 + .05), u3(B_ - w * .12, y1 + .05)], **R_); demir_kork([f(i, en - .06, y1 + .03) for i in range(0, m - 2, 4)], cubuk=2, renk=(.08, .08, .09), adim=1.4); demir_kork([f(i, .06, y + h * (i + .5)) for i in range(0, m + 1, 2)], h=1.0, renk=(.08, .08, .09), pano=(.72, .62, .40), adim=3, cubuk=2)
    engel([P(u0, v0)] + [f(i, .1, 0)[[0, 2]] for i in range(0, m + 1, 3)] + [P(u0, v0 + s * b)], True); return lambda i, v: f(i, .27, v)


def oturma(c, d, y, semsiye=None, k=1.3):
    """karsilikli iki kilimli sedir, arada cay masasi; semsiye rengi"""
    d = dz(*d); d = d / np.hypot(*d); n = dz(-d[1], d[0]); [koy('sedir', u3(c + n * q * 1.0, y), -n * q, 1.12) for q in (-1, 1)]; koy('masa', u3(c + d * .02, y), d, 1.15); semsiye and koy('semsiye', u3(c + d * .98, y), d, k, semsiye); engel_kutu(c, d, 1.9, 2.7)


def yenihan():
    SIL.append(83434); R = np.random.default_rng(91); A, B, C, D_ = dz(138.6, 250.5), dz(173.9, 240.8), dz(185.4, 274.4), dz(150.8, 284.9); O = [A, D_, C, B]; E_, S_ = (B - A + C - D_) / 2, (D_ - A + C - B) / 2; LE, LS = float(np.hypot(*E_)), float(np.hypot(*S_)); P = lambda u, v: A + E_ * (u / LE) + S_ * (v / LS); YK = 'beton'
    VC = LS / 2; U0, U1, V0, V1 = 8.4, 28.4, VC - 9.8, VC + 9.8; p0 = P(0, VC); d, n, _ = yon(A, D_); y = round(yk(p0 + n * .8) + .06, 2); y1, UST = y + 4.1, y + 8.15; AV = [P(U0, V1), P(U0, V0), P(U1, V0), P(U1, V1)]
    duzle([P(U0, V1), P(U0, V0), P(U1 + 1.5, V0), P(U1 + 1.5, V1)], y); duzle([P(.4, VC - 1.8), P(U0, VC - 1.8), P(U0, VC + 1.8), P(.4, VC + 1.8)], y); q0 = kesis(p0, n, (141.5, 288.6), dz(127.9 - 141.5, 262.6 - 288.6)); NOKTA.append((162890, 4, round(float(q0[0]), 2), round(float(q0[1]), 2)))
    # ---- dis duvarlar: batida ak-kara yelpaze tasli kapi
    ys, r, sA = y + 1.95, 2.35, float((p0 - A) @ d); CR = (.50, .40, .32); kk = [(*KARA_T, 'bazalt'), (1.12, .98, .76, 'pursefa')]
    def g(i, dd, nn, LL, a, b):
        if i == 0: S = [sA + s * q for q in (6.1, 9.6, 13.1, 16.4) for s in (-1, 1)]; return [ac(sA, 2 * r, y - .05, ys - y + .05 + r, 'bos', 'yuvarlak', r, de=.5, sove=.52, sk='pursefa', renkler=kk, on=.036)] + [ac(q, .95, y1 + .95, 1.6, 'cam', 'basik', de=.32, demir=True, sove=.17, cer=CR) for q in S] + [ac(q, .85, y + 1.55, 1.25, 'cam', 'basik', de=.32, demir=True, cer=CR) if (k // 2) % 2 == 0 else ac(q, 1.15, yk(a + dd * q + nn * .4) + .08, 2.35, 'kapi', 'basik', de=.32, cer=(.40, .30, .24), goz_=(1, 3), sove=.2) for k, q in enumerate(S)]
        return [ac(q, .92, y1 + .95, 1.5, 'cam', 'basik', de=.30, demir=True, cer=CR) for q in bolum(LL, 3.6, 1.6)[0] if yk(a + dd * q + nn * .3) < y1 + .3] + [ac(q, .75, y + 1.7, 1.0, 'cam', 'basik', de=.30, demir=True, cer=CR) for q in bolum(LL, 5.2, 1.6)[0] if yk(a + dd * q + nn * .3) < y + 1.2]
    dis_duvar(O, UST + .62, 'kurkcu', g, (1, 1, 1), silme=[(-.20, .10)]); X1 = 3.75; kusakli(p0, d, n, -X1, X1, y - .8, ys, .40, [(0, r + .52, y - 2, ys + r + .52, r + .52, 'yuvarlak')], on=.03, faz=0); tp = yelpaze(p0, d, n, ys, r, .52, .40, .1366, 12, X1, faz=(round((ys - y + .8) / .40)) % 2); f = lambda x, v, o=0.: u3(p0 + d * x + n * o, v); kutu(f(0, tp + .08, .05), d, (2 * X1 + .2, .16, .16), AK_T, 'pursefa')
    c_ = f(0, tp - .62, .036); dort([c_ + dz(0, .22, 0), c_ + u3(d, 0) * .16, c_ - dz(0, .22, 0), c_ - u3(d, 0) * .16], KARA_T, u3(n, 0), 'bazalt'); a_, b_ = p0 - d * 2.5 - n * .5, p0 + d * 2.5 - n * .5; cephe(a_, b_, y - .4, ys + r + .1, 'pursefa', [ac(2.5, 3.1, y - .05, 3.45, 'bos', 'yuvarlak', 1.55, de=.35, sove=.38, sk='pursefa', renkler=[(*KARA_T, 'bazalt'), (*AK_T, 'pursefa')], on=.03)], (.98, .95, .90))
    tabela(f(0, ys + r - .44, -.44), d, n, 2.0, .36, 21, (.20, .13, .09)); [(koy('fener', f(q * 3.25, y + 3.3, .04), n, 1.2), lamba(f(q * 3.25, y + 3.0, .6), 10, 1)) for q in (-1, 1)]
    for q in (-1, 1):                                          # iceri acik demir kanatlar
        for i in range(9): tel(f(q * (1.5 + .02 * i), y + .08, -.95 - .17 * i), f(q * (1.5 + .02 * i), y + 2.3, -.95 - .17 * i), .013, (.05, .05, .055), 5)
        [tel(f(q * 1.5, y + v, -.92), f(q * 1.68, y + v, -2.36), .02, (.05, .05, .055), 5) for v in (.12, 1.1, 2.3)]
    kp = lambda s, w=1.0: ac(s, w, .02, 2.15, 'kapi', 'yuvarlak', de=.22, cer=(.42, .32, .25)); PD = 'beton', (.36, .357, .355)
    gecit(p0 - n * .85, d, 1.8, P(U0 - .32, VC), d, 1.8, y, 2.15, 1.55, YK, renk=KREM, gz0=[kp(2.6)], gz1=[kp(4.4), ac(2.0, .95, .9, 1.3, 'cam', 'yuvarlak', de=.24, demir=True)], doseme_=PD[0], drenk=PD[1], kaburga=(.33, .66), lamb=2, guc=6.5); arka_alin(p0 - n * .852, d, -n, y, 1.8, 2.15, 1.55, 'yuvarlak', 3.1, 1.85, 1.55, 'yuvarlak', YK, KREM); arka_alin(P(U0 - .362, VC), d, n, y, 1.8, 2.15, 1.55, 'yuvarlak', 3.35, 1.80, 1.5, 'yuvarlak', YK, KREM)
    # ---- avlu yuzleri
    K8 = [8, 10, 0, 15, 7, 12, 10, 8, 29, 0, 9, 15, 7, 10, 8]; sy = 0
    def kemer_kat(a, b, k, cam_, o1=()):                          # zemin kat: kemerli, camli ya da acik dukkanlar, ustlerinde levha
        nonlocal sy; d_, n_, L_ = yon(a, b); w = L_ / k; G2 = list(o1)
        for j in range(k):
            s = w * (j + .5); c = dz(*a[:2]) + d_ * s; t = K8[sy % 15]; sy += 1
            if j in cam_: G2.append(ac(s, 3.0, y + .03, 3.3, 'cam', 'yuvarlak', 1.25, de=.26, cer=PIR, kanat=4))
            else: G2.append(ac(s, 3.0, y, 3.3, 'bos', 'yuvarlak', 1.25, de=.30, ic=(.95, .93, .9))); dukkan(c, d_, n_, 3.0, 3.3, y + .02, 3.3, 1.7 if a is AV[2] else 2.4, t, R, 'acik', on=.55, tab=False)
            tabela(u3(c + n_ * .05, y + 3.68), d_, n_, 2.7, .44, t, [(.06, .06, .07), (.86, .84, .78), (.30, .07, .07), (.10, .20, .22)][int(R.integers(4))], cer=PIR)
        cephe(a, b, y - .4, y1, YK, G2, KREM, metal=.28); return d_, n_, L_, w
    a, b = AV[2], AV[3]; d_, n_, L_, w = kemer_kat(a, b, 5, (1, 3)); cephe(a, b, y1, UST, YK, [ac(w * (j + .5), 2.95, y1 + .28, 2.95, 'cam', 'yuvarlak', 1.45, de=.22, cer=PIR, kanat=4) for j in range(5)], KREM, metal=.28)
    for a, b, cm in ((AV[3], AV[0], (0, 3)), (AV[1], AV[2], (1, 4))):
        d_, n_, L_, w = kemer_kat(a, b, 5, cm); revak(a, b, y1, UST - y1, 5, YK, 2.3, 3.15, 'yuvarlak', kork=None, renk=KREM, cer=PIR, kiris=False, tavan_='beton', taban='beton', icyuz=True, lamb=1, oda_=lambda s, i: [ac(s, 2.3, y1 + .04, 2.75, 'cam', 'yuvarlak', 1.1, de=.2, cer=PIR, kanat=4)])
        for j in range(5): q = dz(*a) + d_ * (w * (j + .5)) - n_ * .14; demir_kork([u3(q - d_ * 1.6, y1 + .03), u3(q + d_ * 1.6, y1 + .03)], h=.88, renk=(.10, .09, .08), adim=.32, cubuk=2, r=.014)
    a, b = AV[0], AV[1]; d_, n_, L_ = yon(a, b); sv = lambda v: V1 - v; cephe(a, b, y - .4, y1, YK, [ac(sv(VC), 3.35, y - .05, 3.35, 'bos', 'yuvarlak', 1.5, de=.36, sove=.0)] + [ac(sv(VC + s * 8.25), 1.9, y + .03, 2.7, 'cam', 'yuvarlak', .9, de=.24, cer=PIR, kanat=2) for s in (-1, 1)], KREM, metal=.28)
    cephe(a, b, y1, UST, YK, [ac(sv(VC), 2.6, y1 + .5, 2.6, 'cam', 'yuvarlak', 1.3, de=.22, cer=PIR, kanat=4)] + [ac(sv(VC + s * 5.75), 1.15, y1 + .02, 2.55, 'kapi', 'yuvarlak', de=.24, cer=(.40, .30, .24)) for s in (-1, 1)] + [ac(sv(VC + s * q), 1.5, y1 + .7, 2.2, 'cam', 'yuvarlak', de=.22, cer=PIR) for s in (-1, 1) for q in (3.4, 8.3)], KREM, metal=.28)
    dv = [kavisli_merdiven(P, U0, VC + s * 2.0, s, y=y, y1=y1) for s in (1, -1)]
    for i, k in ((7, 'kilim_a'), (12, 'kilim_b'), (16, 'kilim_a')): p = dv[0](i, y + 1.95); q = dv[0](i + 1, 0) - dv[0](i - 1, 0); koy(k, p + u3(dz(-q[2], q[0]) / np.hypot(q[0], q[2]), 0) * (.05 if (dz(-q[2], q[0]) @ (p[[0, 2]] - P(U0, VC + 2))) > 0 else -.05), dz(-q[2], q[0]) * (1 if (dz(-q[2], q[0]) @ (p[[0, 2]] - P(U0, VC + 2))) > 0 else -1), .95)
    for i in range(4):                                        # sacak dosemesi, mavi korkuluk, borular
        a, b = AV[i], AV[(i + 1) % 4]; d_, n_, L_ = yon(a, b); kutu(u3(ara(a, b, .5) + n_ * .24, UST + .02), d_, (L_ - .1, .17, .92), (.88, .85, .78), 'beton'); kutu(u3(ara(a, b, .5) + n_ * .12, UST - .12), d_, (L_, .12, .36), KREM, 'beton'); demir_kork([u3(a + d_ * (-.45) + n_ * .55, UST + .12), u3(b - d_ * (-.45) + n_ * .55, UST + .12)], h=.95, adim=1.75); w = L_ / 5
        for j in ((1, 4) if i else ()): q = dz(*a) + d_ * w * j + n_ * .08; tel(u3(q, y + .1), u3(q, UST - .15), .05, (.80, .77, .70), 8, G.T, .5, 0.)
        i and koy('bayrak_d', u3(dz(*a) + d_ * w * 2 + n_ * .12, y1 + .1), n_, 1.25); i in (1, 3) and [(kutu(u3(dz(*a) + d_ * w * j + n_ * .2, y1 + 1.6), d_, (.82, .56, .28), (.86, .85, .81), DUZ, puruz=.5), kutu(u3(dz(*a) + d_ * w * j + n_ * .345, y1 + 1.6), d_, (.50, .46, .012), (.20, .20, .21), DUZ, G.Y)) for j in (3,)]
    IN = [q + (P(18.4, VC) - q) / np.hypot(*(P(18.4, VC) - q)) * .3 for q in O]                                 # duz beton cati ve korkuluk duvari
    for i in range(4): j = (i + 1) % 4; a, b = O[i], O[j]; v = [AV[1], AV[0], AV[3], AV[2]]; dort([u3(IN[i], UST + .10), u3(IN[j], UST + .10), u3(v[j], UST + .10), u3(v[i], UST + .10)], (.60, .585, .57), (0, 1, 0), 'beton', metal=.8); d_, n_, L_ = yon(a, b); kutu(u3(ara(a, b, .5) - n_ * .165, UST + .36), d_, (L_ - .04, .50, .30), (.92, .88, .80), 'beton')
    for u, v, h in ((4.5, 9, 3.2), (32, 12, 2.6), (31.5, 25, 3.4), (18, 3.6, 2.8)): q = P(u, v); tel(u3(q, UST + .1), u3(q, UST + h), .022, (.45, .45, .46), 5, G.T); [tel(u3(q - d * (.42 - .05 * k), UST + h - .12 * k), u3(q + d * (.42 - .05 * k), UST + h - .12 * k), .009, (.55, .55, .56), 4) for k in range(5)]
    # ---- avlu: cizgili parke, sekiz kose havuz, semsiyeler, kilimli sedirler (foto/yenihan/01)
    zemin([P(U0, V1), P(U0, V0), P(U1, V0), P(U1, V1)], *PD, h=.6, kot=y + .015, yon_=d); seritler([P(U0, V1), P(U0, V0), P(U1, V0), P(U1, V1)], -n, .42, .07, y + .021, 'beton', (.235, .23, .235)); H = P(20.2, VC); a_ = np.linspace(0, 2 * math.pi, 41)
    for r0, r1, k in ((2.75, 2.95, .42), (4.3, 4.62, .50)): [dort([u3(H + dz(math.cos(s), math.sin(s)) * r0, y + .026), u3(H + dz(math.cos(t), math.sin(t)) * r0, y + .026), u3(H + dz(math.cos(t), math.sin(t)) * r1, y + .026), u3(H + dz(math.cos(s), math.sin(s)) * r1, y + .026)], (k * .56, k * .44, k * .41), (0, 1, 0), 'beton') for s, t in zip(a_, a_[1:])]
    havuz(H, y + .015, d); e = -n
    for i in range(8): t = 2 * math.pi * (i + .5) / 8; q = H + d * (math.cos(t) * 2.02) + e * (math.sin(t) * 2.02); i % 3 != 1 and koy('saksi', u3(q, y + .56), (1, i), 1.25 + .2 * (i % 2))
    for i in range(6): koy('gugum', u3(H - e * (2.45 + .05 * (i % 2)) + d * (-.95 + .38 * i), y + .02), -e, 1.25, (.42, .52, .50) if i % 2 else (.62, .44, .30))
    KR, PM, SY, BZ = (.80, .20, .16), (.88, .50, .46), (.17, .18, .17), (.90, .90, .88)
    for u, v, a__, sm in ((17.0, -6.9, 0., KR), (21.0, -7.0, .1, BZ), (25.0, -6.6, -.1, SY), (17.2, 6.9, .05, SY), (21.2, 7.0, -.05, SY), (25.2, 6.6, .1, KR), (25.6, -2.4, 1.55, PM), (25.6, 2.4, 1.6, BZ)): oturma(P(u, VC + v), e * math.cos(a__) + d * math.sin(a__), y + .02, sm)
    for u, v in ((15.6, -3.6), (15.6, 3.6)): q = P(u, VC + v); tel(u3(q, y), u3(q, y + 2.7), .045, (.06, .06, .065), 8, G.T, r1=.035); tel(u3(q, y), u3(q, y + .35), .09, (.06, .06, .065), 8, G.T, r1=.05); tel(u3(q, y + 2.72), u3(q, y + 3.05), .085, (1., .86, .62), 6, G.T, .2, 0., GECE, r1=.13); tel(u3(q, y + 3.05), u3(q, y + 3.22), .16, (.06, .06, .065), 6, G.T, r1=.02); lamba(u3(q, y + 2.75), 14, 1)
    # ---- carpisma, yol
    w_ = 1.8; LV = P(LE, V1); blok([A, P(0, VC - w_), P(U0, VC - w_), P(U0, V0), P(U1, V0), P(U1, V1), LV, B], UST - y + .6); blok([P(0, VC + w_), D_, C, LV, P(U1, V1), P(U0, V1), P(U0, VC + w_)], UST - y + .6); MEYDAN.append(AV)
    yeni_yol('Yeni Han', [P(-1.7, VC), P(U0, VC), P(14.4, VC), P(16.4, VC + 3.2), P(20.2, VC + 4.4)], 3.2, bag=q0); return dict(y=y, P=P)
HEP['yenihan'] = yenihan


# Gumruk Hani: kapi ve tonozlu gecit foto gumruk/01'den, oturum haritadan; avlu yuzleri tahmini (benzer donem hanlari gibi)
def gumruk():
    SIL.append(81643); R = np.random.default_rng(92); YK, RN, BD = 'kurkcu', (.90, .89, .87), (1.08, 1.06, 1.0); O = [dz(*p) for p in ((105.2, 315.8), (119.0, 311.1), (111.9, 290.7), (101.9, 294.1), (97.3, 280.7), (104.9, 278.1), (102.2, 271.2), (91.0, 275.3), (92.9, 280.6), (90.9, 281.7), (97.8, 300.2), (86.3, 304.6), (88.2, 309.6), (101.6, 304.8))]
    a, b = O[6], O[7]; d, n, L = yon(a, b); s0 = 5.75; p0 = a + d * s0; p1 = kesis(p0, -n, O[4], O[5] - O[4]); y = round(yk(p0 + n * .8) + .05, 2); y1, UST = y + 4.15, y + 7.9; AV = [O[3], O[4], O[5], O[2]]; duzle(AV, y); duzle([p0 - d * 1.9 - n * .4, p0 + d * 1.9 - n * .4, p1 + d * 1.9, p1 - d * 1.9], y)
    q0 = kesis(p0, n, (90.29, 273.86), dz(101.7 - 90.29, 266.1 - 273.86)); NOKTA.append((4644, 3, round(float(q0[0]), 2), round(float(q0[1]), 2))); CR, DB = (.52, .46, .36), (.80, .80, .78)
    pc = lambda q, v, w=.95, h=1.55: ac(q, w, v, h, 'cam', 'basik', de=.32, demir=True, demir_renk=DB, cer=CR, sove=.18)
    def g(i, dd, nn, LL, a, b):
        if i == 6: return [ac(s0, 3.75, y - .05, 4.0, 'bos', 'yuvarlak', 1.75, de=.62, sove=.50), pc(1.55, y + 1.35), pc(9.9, y + 1.35)] + [pc(q, y1 + .8, .9, 1.45) for q in (1.7, 4.4, 7.1, 9.9)]
        return [pc(q, y1 + .8, .9, 1.45) for q in bolum(LL, 3.1, .9)[0]] + ([ac(q, 1.1, yk(a + dd * q + nn * .4) + .06, 2.35, 'kapi', 'basik', de=.3, cer=(.34, .42, .36) if k % 4 == 1 else (.42, .32, .25), sove=.2, goz_=(1, 3)) if k % 2 else pc(q, y + 1.3, .9, 1.35) for k, q in enumerate(bolum(LL, 3.1, .9)[0])] if LL > 5 and i in (0, 1, 9) else []) if LL > 3 else []
    dis_duvar(O, UST, YK, g, RN, atla=(2, 3, 4), silme=[(-.36, .12), (-.20, .20)]); f = lambda x, v, o=0.: u3(p0 + d * x + n * o, v)
    kp = lambda s, w=1.0, c=(.40, .50, .44): ac(s, w, .02, 2.2, 'kapi', 'yuvarlak', de=.22, cer=c, goz_=(1, 3)); pn = lambda s: ac(s, .85, .85, 1.45, 'cam', 'yuvarlak', de=.24, demir=True, demir_renk=DB, cer=CR); LG = float(np.hypot(*(p1 - p0)))
    gecit(p0 - n * .7, d, 1.75, p1 + n * .36, d, 1.75, y, 2.35, 1.5, 'beton', renk=BD, gz0=[kp(3.4), pn(1.3)], gz1=[pn(3.0), kp(4.3), pn(5.6)], kaburga=(.33, .66), lamb=2, guc=5.); arka_alin(p0 - n * .622, d, -n, y, 1.75, 2.35, 1.5, 'yuvarlak', 3.75, 2.2, 1.75, 'yuvarlak', 'beton', BD); arka_alin(p1 + n * .362, d, n, y, 1.75, 2.35, 1.5, 'yuvarlak', 3.4, 2.05, 1.5, 'yuvarlak', 'beton', BD)
    # sac kapli kapi kanadi (iceri acik), kucuk kemerli kapisi
    for q in (1, -1):
        A_ = p0 + d * (q * 1.72) - n * .85; e = -n * .98 - d * (q * .12); e = e / np.hypot(*e); m = dz(-e[1], e[0]); m = m if m @ (d * -q) > 0 else -m; h = lambda x, v, o=0.: u3(A_ + e * x + m * o, y + v)
        kutu(h(.85, 1.55), e, (1.7, 3.0, .10), (.17, .16, .15), 'sac', puruz=.8); [tel(h(.05 + .16 * i, v, .056), h(.05 + .16 * i + .012, v, .066), .014, (.24, .23, .21), 5) for i in range(11) for v in (.25, .75, 1.25, 1.75, 2.25, 2.75)]
        kutu(h(.85, .98, .06), e, (.78, 1.62, .03), (.13, .12, .115), 'sac', puruz=.8); [tel(h(.85 + .39 * math.cos(t), 1.79 + .30 * math.sin(t), .075), h(.85 + .39 * math.cos(t + .4), 1.79 + .30 * math.sin(t + .4), .075), .02, (.26, .24, .22), 5) for t in np.arange(0, 3.0, .4)]
    tabela(f(0, y + 4.72, .05), d, n, 2.6, .42, 22); [(koy('fener', f(q * 2.75, y + 3.35, .03), n, 1.15), lamba(f(q * 2.75, y + 3.1, .6), 9, 1)) for q in (-1, 1)]
    # ---- avlu yuzleri: altta zanaat dukkanlari, ustte kemerli galeri
    KS = [7, 5, 6, 15, 1, 9]; ks = 0
    for i, k in ((2, 3), (3, 4)):
        a, b = O[i], O[i + 1]; d_, n_, L_ = yon(a, b); w = L_ / k; G2 = []
        for j in range(k):
            s = w * (j + .5); G2.append(ac(s, 2.45, y, 3.0, 'bos', 'yuvarlak', 1.0, de=.30, ic=(.95, .93, .9), sove=.24)); dukkan(dz(*a) + d_ * s, d_, n_, 2.45, 2.8, y + .02, 3.0, 2.3, KS[ks % 6], R, 'acik', on=.5, tab=False); tabela(u3(dz(*a) + d_ * s + n_ * .05, y + 3.52), d_, n_, 2.1, .36, KS[ks % 6]); ks += 1
        cephe(a, b, y - .4, y1, YK, G2, RN, metal=.5); revak(a, b, y1, UST - y1, k, YK, 2.2, w - .80, 'yuvarlak', kork='ahsap', renk=RN, cer=CR, kiris=False, icyuz=True)
    a, b = O[4], O[5]; d_, n_, L_ = yon(a, b); s1 = float((p1 - a) @ d_); cephe(a, b, y - .4, y1, YK, [ac(s1, 3.4, y - .05, 3.6, 'bos', 'yuvarlak', 1.5, de=.36, sove=.36), ac(5.6, 1.05, y + .03, 2.3, 'kapi', 'yuvarlak', de=.28, cer=(.40, .50, .44), sove=.2)], RN, metal=.5); cephe(a, b, y1, UST, YK, [ac(q, 1.0, y1 + .75, 1.65, 'cam', 'yuvarlak', de=.28, demir=True, demir_renk=DB, cer=CR, sove=.2) for q in (1.6, 4.0, 6.4)], RN, metal=.5)
    for i in (2, 3, 4): a, b = O[i], O[i + 1]; d_, n_, L_ = yon(a, b); kutu(u3(ara(a, b, .5) + n_ * .06, y1 + .02), d_, (L_, .16, .16), AK_T, 'pursefa'); kutu(u3(ara(a, b, .5) + n_ * .06, UST - .12), d_, (L_, .16, .18), AK_T, 'pursefa')
    E0, E1 = O[2], O[5]; d_, n_, L_ = yon(E0, E1); W3 = y + 3.5; G3 = [ac(q, .9, y + 1.2, 1.4, 'bos', 'basik', de=.25, demir=True) for q in (2.2, 5.2)] + [ac(9.6, 2.5, y + .02, 2.9, 'kapi', 'basik', de=.25, cer=(.40, .30, .24), kanat=2, goz_=(1, 4), sove=.26)]      # avluyu sokaktan ayiran duvar
    cephe(E0, E1, y - .9, W3, YK, G3, RN, metal=.5); cephe(E1 - n_ * .5, E0 - n_ * .5, y - .9, W3, YK, [dict(o, s=L_ - o['s']) for o in G3], RN, metal=.5); kutu(u3(ara(E0, E1, .5) - n_ * .25, W3 + .06), d_, (L_, .14, .68), AK_T, 'pursefa')
    zemin(AV, 'bazalt', (1.25, 1.25, 1.27), h=.6, kot=y + .015, yon_=d); c = sum(AV) / 4
    # ---- avlu ve kapi onu esyasi: sebze arabasi, limon ve hiyar kasalari (foto gumruk/01)
    for u, v, a_ in ((3.0, .55, .2),): q = f(u, 0, v + .2)[[0, 2]]; koy('elarabasi', u3(q, yk(q) + .01), d * math.cos(a_) + n * math.sin(a_), 1.); [koy('kasa', u3(q + d * (.36 * i - .36) + n * .02, yk(q) + .74), n, .9, r) for i, r in enumerate(((.95, .16, .10), (.95, .20, .12), (.30, .52, .16)))]
    for i, r in enumerate(((.95, .82, .18), (.30, .55, .16), (.95, .55, .12), (.92, .16, .10))): q = f(3.4 + .56 * i, 0, .42)[[0, 2]]; koy('kasa', u3(q, yk(q) + .30), n, 1.1, r, egim=.25); kutu(u3(q, yk(q) + .15), d, (.46, .30, .36), (.10, .36, .20), DUZ)
    engel_kutu(f(4.2, 0, .5)[[0, 2]], d, 2.6, .8); W_ = lambda s, o: O[3] + (O[4] - O[3]) * s + yon(O[3], O[4])[1] * o
    for s, o in ((.42, 3.4), (.16, 3.2)): q = W_(s, o); koy('masa', u3(q, y + .02), d, 1.05); [koy('tabure', u3(q + dz(math.cos(t), math.sin(t)) * .72, y + .02), (math.cos(t), math.sin(t))) for t in (.4, 2.4, 4.5)]; engel_kutu(q, d, 1.3, 1.3)
    for i in range(5): q = ara(E0, E1, .14 + .115 * i) - n_ * 1.05; koy('saksi', u3(q, y + .02), (1, i), 1.15 + .2 * (i % 2))
    lamba(u3(c, y + 4.4), 15, 1); [koy('fener', u3(W_(s, .03), y1 - .35), yon(O[3], O[4])[1], 1.1) for s in (.25, .75)]; koy('bayrak_g', u3(W_(.5, .05), y1 + .35), yon(O[3], O[4])[1], 1.)
    # ---- cati
    r = KIREMIT[2]; k_ = dict(sac=(.95, .92, .88)); kirma([dz(93.7, 282.2), O[5], O[6], O[7]], UST, .34, .42, r, **k_); kirma([dz(97.8, 300.2), dz(104.3, 297.8), dz(97.3, 277.5), dz(90.3, 279.5)], UST, .34, .42, r, gizli=(0, 2), **k_); kirma([O[0], O[1], O[2], dz(98.0, 295.4)], UST, .34, .42, r, **k_); kirma([O[12], dz(103.0, 304.3), dz(101.2, 299.0), O[11]], UST, .34, .42, r, gizli=(1,), **k_)
    w_ = 1.78; blok([O[6], p0 - d * w_, p1 - d * w_, O[5]], UST - y); blok([p0 + d * w_, O[7], O[8], O[9], O[10], O[11], O[12], O[13], O[0], O[1], O[2], O[3], O[4], p1 + d * w_], UST - y); blok([E0, E1, E1 - n_ * .5, E0 - n_ * .5], 3.4); MEYDAN.append(AV)
    yeni_yol('Gümrük Hanı', [p0 + n * 1.5, p1, p1 + (c - p1) * .55, c], 3.0, bag=q0); return dict(y=y, p0=p0, n=n, d=d, c=c)
HEP['gumruk'] = gumruk
