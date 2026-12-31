# Bayazhan (1909): iki sokak cephesi, mermer balkonlu kapi, avlu ve galeri fotograflardan (foto_han/bayazhan/09-12)
KOYU_D = (.36, .27, .21); GRB = (.40, .43, .50); AKK = [(*GRB, 'pursefa'), (1.16, 1.14, 1.08, 'pursefa')]
def kose_tasi(p, d, n, y0, y1, faz=0, h=.32, kisa=.48, uzun=.95, on=.024):
    """kosede bir kisa bir uzun bazalt taslar; d: koseden duvar boyunca, n: gorunen yuz"""
    k = max(1, round((y1 - y0) / h)); h = (y1 - y0) / k; f = lambda x, v, o=on: u3(dz(*p[:2]) + d * x + n * o, v)
    for i in range(k): w = uzun if (i + faz) % 2 == 0 else kisa; a, b = y0 + h * i, y0 + h * (i + 1); r = tuple(v * (.92 + .16 * ((i * 7) % 5) / 4) for v in GRB); dort([f(-on, a), f(w, a), f(w, b), f(-on, b)], r, u3(n, 0), 'pursefa'); dort([f(w, a), f(w, b), f(w, b, 0), f(w, a, 0)], r, u3(d, 0), 'pursefa'); dort([f(-on, b), f(w, b), f(w, b, 0), f(-on, b, 0)], r, (0, 1, 0), 'pursefa')


def demir_balkon(c, d, n, w, de, y, tas=(1.12, 1.10, 1.03)):
    """kara demir kirisli tas doseme, ince dik cubuklu kivrimli korkuluk"""
    c, d, n = dz(*c[:2]), dz(*d), dz(*n); f = lambda x, q, v: u3(c + d * x + n * q, y + v); D_ = (.055, .055, .06)
    kutu(f(0, de / 2, -.07), d, (w, .14, de), tas, 'pursefa'); kutu(f(0, de / 2 + .05, -.02), d, (w + .10, .06, de + .10), tas, 'pursefa')
    for x in (-w * .40, 0, w * .40): kutu(f(x, de * .46, -.22), n, (de * .92, .16, .09), D_, DUZ, puruz=.5, metal=.4)
    for q in (de * .30, de * .86): kutu(f(0, q, -.21), d, (w * .90, .14, .08), D_, DUZ, puruz=.5, metal=.4)
    P_ = [(-w / 2 + .05, .03), (-w / 2 + .05, de - .05), (w / 2 - .05, de - .05), (w / 2 - .05, .03)]
    for (x0, q0), (x1, q1) in zip(P_, P_[1:]):
        L = math.hypot(x1 - x0, q1 - q0); m = max(2, round(L / .115)); g_ = lambda t, v: f(x0 + (x1 - x0) * t, q0 + (q1 - q0) * t, v)
        for v, r, a_ in ((1.0, .022, G.T), (.86, .010, G.Y), (.12, .014, G.Y)): tel(g_(0, v), g_(1, v), r, D_, 5, a_)
        for i in range(1, m): tel(g_(i / m, .12), g_(i / m, 1.0 if i % 2 else .86), .0085, D_, 4)
        for i in range(0, m - 1, 2): egri([g_((i + 1 + .42 * math.cos(t)) / m, .30 + .07 * math.sin(t)) for t in np.linspace(0, 6.0, 7)], .006, D_, 3)
    for x, q in P_: tel(f(x, q, 0), f(x, q, 1.08), .026, D_, 6, G.T); tel(f(x, q, 1.08), f(x, q, 1.16), .034, D_, 6, r1=.010)


def tas_balkon(c, d, n, w, de, y, tas=(1.16, 1.14, 1.07)):
    """kabartma konsollu mermer balkon, torna babali korkuluk"""
    c, d, n = dz(*c[:2]), dz(*d), dz(*n); f = lambda x, q, v: u3(c + d * x + n * q, y + v)
    for v, h, o in ((-.05, .10, .07), (-.15, .10, .02), (-.24, .08, -.03)): kutu(f(0, (de + o) / 2, v), d, (w + 2 * o, h, de + o), tas, 'pursefa')
    for i in range(int(w / .16)): kutu(f(-w / 2 + .08 + .16 * i, de - .02, -.32), d, (.08, .09, .07), tas, 'pursefa', G.Y)
    for s in (-1, 1):
        for k in range(6): t = k / 5; q = .20 + (de - .32) * math.sin((1 - t) * math.pi / 2) ** .8; kutu(f(s * (w / 2 - .26), q / 2, -.36 - .20 * k), d, (.34 - .03 * k, .21, q), tas, 'pursefa'); tel(f(s * (w / 2 - .26) - .15, q, -.36 - .20 * k), f(s * (w / 2 - .26) + .15, q, -.36 - .20 * k), .07, tuple(.72 * v for v in tas), 8, G.Y, .9, 0.)
    for x in (-w * .16, w * .16): kutu(f(x, de * .45, -.34), n, (de * .9, .13, .10), (.055, .055, .06), DUZ, puruz=.5, metal=.4)
    pr = [(0, .050), (.05, .050), (.10, .030), (.26, .058), (.40, .026), (.52, .046), (.58, .046)]; ye = [(x, de - .10) for x in np.linspace(-w / 2 + .28, w / 2 - .28, int(w / .21))] + [(s * (w / 2 - .10), q) for s in (-1, 1) for q in np.linspace(.16, de - .32, max(2, int(de / .24)))]
    for x, q in ye: [tel(f(x, q, .10 + a), f(x, q, .10 + b), r0, tuple(.76 * v for v in tas), 8, G.Y, .9, 0., r1=r1) for (a, r0), (b, r1) in zip(pr, pr[1:])]
    for v, h in ((.05, .10), (.74, .13)): kutu(f(0, de - .10, v), d, (w, h, .20), tas, 'pursefa'); [kutu(f(s * (w / 2 - .10), de / 2, v), d, (.20, h, de), tas, 'pursefa') for s in (-1, 1)]
    for s in (-1, 1): kutu(f(s * (w / 2 - .10), de - .10, .42), d, (.24, .84, .24), tas, 'pursefa')


def vitray(c, d, n, ys, r, h1, de=.22, halka=(.16, .42, .62, .78, .97), m=11, renkler=((.95, .62, .10), (.10, .22, .62), (.80, .10, .08), (.95, .86, .45), (.08, .42, .30))):
    """kemer aynasinda isinsal renkli camlar ve kursun kayitlar"""
    f = lambda q, t, o=0.: u3(dz(*c[:2]) + d * (r * q * math.cos(t)) - n * (de - o), ys + h1 * q * math.sin(t)); T_ = np.linspace(0, math.pi, m + 1)
    for j, (a, b) in enumerate(zip(halka, halka[1:])):
        for i in range(m): dort([f(a, T_[i]), f(b, T_[i]), f(b, T_[i + 1]), f(a, T_[i + 1])], renkler[(i * (1 + j % 2) + j * 2) % len(renkler)] if j % 2 == 0 else renkler[(3 + (i + j) % 2 * (j // 2)) % len(renkler)], u3(n, 0), DUZ, ozel=SEFFAF, puruz=.2)
    for t in T_: tel(f(halka[0], t, .02), f(1., t, .02), .016, (.10, .07, .05), 4, G.T)
    for q in halka: [tel(f(q, a, .02), f(q, b, .02), .013, (.10, .07, .05), 4, G.T) for a, b in zip(T_, T_[1:])]


def isik_direk(p, y, h=.95): tel(u3(p, y), u3(p, y + h * .72), .062, (.48, .48, .49), 10, G.T, .35, .6); tel(u3(p, y + h * .72), u3(p, y + h * .90), .060, (1., .95, .84), 10, G.T, .3, 0., GECE); tel(u3(p, y + h * .90), u3(p, y + h), .064, (.48, .48, .49), 10, G.T, .35, .6, uc=True); [tel(u3(p, y + h * v), u3(p, y + h * v + .012), .066, (.40, .40, .41), 10, G.Y, .35, .6) for v in (.765, .81, .855)]; lamba(u3(p, y + h * .8), 3.2, 1)


def bayazhan():
    SIL.extend([21740, 21741, -6306719]); O0 = dz(-1137.1, 522.4); LE, LS = 47.81, 69.08; e, s_ = dz(46.6, -10.7) / LE, dz(15.6, 67.3) / LS; P = lambda u, v: O0 + e * u + s_ * v; O = [P(0, 0), P(0, LS), P(LE, LS), P(LE, 0)]; YK, RN, SV = 'pursefa', (1.10, 1.08, 1.02), (1.18, 1.16, 1.10); UC = LE / 2
    p0 = P(UC, 0); y = round(yk(P(UC, -1.2)) + .06, 2); y1, UST = y + 4.75, y + 8.8; U0, U1, V0, V1 = 10.9, 36.9, 15.4, 41.3; AV = [P(U0, V1), P(U0, V0), P(U1, V0), P(U1, V1)]; duzle([P(U0, V1), P(U0, V0), P(U1, V0), P(U1, V1)], y); duzle([P(UC - 2, .5), P(UC + 2, .5), P(UC + 2, V0), P(UC - 2, V0)], y); q0 = kesis(p0, -s_, (-1133.4, 505.6), dz(-1110.9 + 1133.4, 500.1 - 505.6)); NOKTA.append((4262, 14, round(float(q0[0]), 2), round(float(q0[1]), 2)))
    kem = lambda s, g, h, kb=None: ac(s, g, y - .02, h, 'cam', 'sivri', kb or g * .56, de=.42, sove=.38, sk='pursefa', renkler=AKK, on=.03, cer=KOYU_D, kanat=4, cam=(.13, .14, .15)); ust = lambda s, g=1.0, a=.55, h=2.15: ac(s, g, y1 + a, h, 'cam', 'yuvarlak', de=.30, sove=.17, cer=KOYU_D, on=.03, renkler=[SV]); kpe = lambda s, g=1.12: ust(s, g, .04, 2.85)
    dem = lambda s, g=.95, a=.55, h=2.55, yy=None: ac(s, g, (yy or y) + a, h, 'cam', 'yuvarlak', de=.32, demir=True, cer=KOYU_D); kare = lambda s, v=3.78: ac(s, .42, y + v, .56, 'cam', None, de=.3, demir=True, cer=KOYU_D)
    # ---- dis duvarlar
    def g(i, dd, nn, LL, a, b):
        yy = lambda q: yk(a + dd * q + nn * .4)
        if i == 3: return [ac(UC, 3.6, y - .05, 4.35, 'bos', 'yuvarlak', 1.75, de=.55, sove=.45, sk='pursefa', renkler=AKK, on=.04), ac(UC, 3.3, y1 + .06, 3.85, 'cam', 'sivri', 1.75, de=.34, cer=KOYU_D, kanat=4, sove=.24, renkler=[SV], cam=(.14, .15, .16))] + [o for q in (-1, 1) for o in (kem(UC + q * 4.85, 2.1, 3.75), kem(UC + q * 7.5, 2.1, 3.75), ac(UC + q * 9.75, .82, y + .75, 1.75, 'nis', 'yuvarlak', de=.30, sove=.22, sk='pursefa', renkler=AKK), kare(UC + q * 9.75, 3.2), kem(UC + q * 12.05, 2.8, 3.8), kem(UC + q * 16.25, 3.0, 3.9), kem(UC + q * 20.8, 3.4, 4.05), ust(UC + q * 4.35, .9), kpe(UC + q * 6.15), ust(UC + q * 7.95, .9), ust(UC + q * 9.75, .8, .9, 1.7), kpe(UC + q * 12.05), kpe(UC + q * 16.3), kpe(UC + q * 18.6), kpe(UC + q * 20.9))]
        if i in (0, 2):
            sv = (lambda v: v) if i == 0 else (lambda v: LS - v); G_ = [dem(sv(v), yy=max(y, yy(sv(v)) - .35)) for v in (2.1, 4.7, 7.5, 9.6, 12.2, 14.2)] + [kare(sv(v), 3.86) for v in (1.9, 4.6, 7.2, 9.5, 12.2)] + [ust(sv(v), 1.0, .35, 2.8) for v in (2.2, 4.3, 12.8, 14.6)] + [ac(sv(v), 1.62, y1 + .05, 3.75, 'cam', 'yuvarlak', .81, de=.32, sove=.20, renkler=[SV], cer=KOYU_D, kanat=2, on=.03) for v in (7.65, 9.55)]
            return G_ + [ust(sv(v), .95, .75, 1.95) for v in np.arange(17.8, LS - 1.2, 3.3)] + [dem(sv(v), .9, .9, 1.7, yy(sv(v))) for v in np.arange(18.6, 38, 4.4) if yy(sv(v)) + 3.2 < y1 - .3]
        return [ust(q, .95, .85, 1.95) for q in bolum(LL, 3.4, 1.4)[0] if abs(q - LL / 2) > 2] + [ac(LL / 2, 2.2, max(yy(LL / 2) + .05, y1 - .4), 2.9, 'kapi', 'yuvarlak', de=.36, sove=.35, sk='pursefa', renkler=AKK, cer=KOYU_D, kanat=2, goz_=(1, 4))]
    dis_duvar(O, UST, YK, g, RN, silme=[(-.40, .10), (-.22, .20)]); n, d = -s_, -e; f = lambda x, v, o=0.: u3(p0 + e * x + n * o, v)
    for a, b, k in ((O[3], O[0], 1), (O[0], P(0, V0), 1), (P(LE, V0), O[3], 1)): d_, n_, L_ = yon(a, b); kutu(u3(ara(a, b, .5) + n_ * .06, y1 - .14), d_, (L_ + .2, .20, .20), SV, 'pursefa'); kutu(u3(ara(a, b, .5) + n_ * .03, y1 - .30), d_, (L_ + .1, .12, .12), SV, 'pursefa'); kutu(u3(ara(a, b, .5) + n_ * .03, y1 + .32), d_, (L_ + .1, .07, .10), SV, 'pursefa')
    for p, d1, n1, d2_, n2 in ((O[0], e, n, s_, -e), (O[3], -e, n, s_, e)): kose_tasi(p, d1, n1, y - .6, y1 - .36, 0); kose_tasi(p, d2_, n2, y - .6, y1 - .36, 1)
    for q in (-1, 1):
        demir_balkon(P(UC + q * 18.6, 0), e, n, 7.0, 1.25, y1); demir_balkon(P(UC + q * 12.05, 0), e, n, 3.3, 1.05, y1); demir_balkon(P(UC + q * 6.15, 0), e, n, 3.5, 1.05, y1); demir_balkon(P(0 if q < 0 else LE, 8.6), s_, e * q, 4.8, 1.25, y1)
        for x in (3.35, 8.85, 14.25, 23.4): tel(f(q * x, y + .1, .10), f(q * x, UST - .25, .10), .055, (.62, .63, .64), 9, G.T, .4, .4); kutu(f(q * x, UST - .22, .12), e, (.24, .24, .22), (.62, .63, .64), DUZ, puruz=.4, metal=.4)
        tel(f(q * 2.55, y + 1.15, .13), f(q * 2.55, y + 2.55, .13), .13, (.84, .82, .76), 12, G.T, .8, 0.); [kutu(f(q * 2.55, v, .12), e, (w_, h_, w_ * .9), SV, 'pursefa') for v, w_, h_ in ((y + 1.07, .36, .16), (y + .5, .42, 1.0), (y + 2.63, .34, .16), (y + 2.80, .42, .18))]; koy('fener', f(q * 3.0, y + 3.35, .03), n, 1.15); lamba(f(q * 3.0, y + 3.1, .6), 9, 1)
    tas_balkon(p0, e, n, 5.4, 1.35, y1); vitray(p0, e, n, y1 + 2.15, 1.60, 1.70, de=.28); tabela(f(-2.96, y + 1.75, .05), d, n, .50, .17, 27, (.14, .10, .08))
    # kapinin kemer aynasi: dovme demir kafes; kanatlar iceri acik
    for i in range(13): t = math.pi * i / 12; tel(f(.35 * math.cos(t), y + 2.62 + .35 * math.sin(t), -.40), f(1.74 * math.cos(t), y + 2.62 + 1.66 * math.sin(t), -.40), .013, (.05, .05, .055), 4, G.T)
    for r_ in (.35, .80, 1.25, 1.70): [tel(f(r_ * math.cos(a), y + 2.62 + r_ * .96 * math.sin(a), -.40), f(r_ * math.cos(b), y + 2.62 + r_ * .96 * math.sin(b), -.40), .013, (.05, .05, .055), 4, G.T) for a, b in zip(np.linspace(0, math.pi, 15), np.linspace(0, math.pi, 15)[1:])]
    kutu(f(0, y + 2.56, -.40), e, (3.56, .14, .10), (.06, .06, .065), DUZ, puruz=.5, metal=.4)
    for q in (-1, 1): kutu(f(q * 1.72, y + 1.27, -1.35), n, (1.70, 2.44, .07), (.075, .075, .08), DUZ, puruz=.5, metal=.35); [kutu(f(q * 1.675, y + v, -1.35), n, (1.40, .86, .02), (.10, .10, .105), DUZ, G.Y, puruz=.5, metal=.35) for v in (.65, 1.85)]; egri([f(q * 1.65, y + 1.27 + .17 * math.sin(t), -1.95 + .05 * math.cos(t * 2)) for t in np.linspace(-1.5, 1.5, 8)], .016, (.03, .03, .03), 5)
    # ---- gecit: ahsap kirisli duz tavan, yanda demirli pencereler (foto 11)
    W2, HT = 1.95, 4.75; pa, pb = P(UC, .55), P(UC, V0 - .4)
    for q in (-1, 1):
        a, b = (pb - e * W2, pa - e * W2) if q < 0 else (pa + e * W2, pb + e * W2); L_ = float(np.hypot(*(b - a))); m = (lambda t: t) if q > 0 else (lambda t: L_ - t); cephe(a, b, y - .3, y + HT, 'beton', [dem(m(t), .85, .85, 1.9) for t in (3.2, 5.0, 9.4, 11.4)] + [ac(m(7.2), 1.05, y + .02, 2.4, 'kapi', 'yuvarlak', de=.24, cer=KOYU_D)], (1.12, 1.05, .90)); [(kutu(u3(P(UC + q * (W2 - .05), t), y + 2.55), s_, (.14, .30, .10), (1., .86, .62), DUZ, ozel=AMPUL, puruz=.3), lamba(u3(P(UC + q * (W2 - .45), t), y + 2.6), 3.4, 0)) for t in (4.6, 8.6, 12.6)]
    tavan([pa - e * W2, pa + e * W2, pb + e * W2, pb - e * W2], y + HT, 'lambri', (.92, .80, .64)); [kutu(u3(P(UC, t), y + HT - .10), e, (2 * W2, .20, .14), (.86, .72, .56), 'ahsap', boyuna=True) for t in np.arange(1.2, V0 - .6, 1.05)]; ortu([pa - e * W2, pa + e * W2, pb + e * W2, pb - e * W2], y + HT - .1); zemin([P(UC - W2, .1), P(UC + W2, .1), P(UC + W2, V0), P(UC - W2, V0)], 'bazalt', (1.18, 1.18, 1.2), h=.6, kot=y + .02, yon_=e)
    cephe(P(UC + W2 + .05, V0 - .43), P(UC - W2 - .05, V0 - .43), y - .1, y + HT + .1, 'beton', [ac(W2 + .05, 3.9, y - .05, 4.6, 'bos', 'sivri', 2.0, de=.02)], (1.12, 1.05, .90))
    cephe(pa - e * 2.0, pa + e * 2.0, y + 4.2, y + HT + .1, 'beton', (), (1.12, 1.05, .90))
    # ---- avlu yuzleri
    a, b = AV[1], AV[2]; L_ = U1 - U0; c = L_ / 2                                  # kuzey: kemerli gecit, renkli camli buyuk pencere, ucgen alinlik
    cephe(a, b, y - .4, UST, YK, [ac(c, 3.9, y - .05, 4.6, 'bos', 'sivri', 2.0, de=.42, sove=.0), ac(c, 3.4, y1 + .45, 3.45, 'cam', 'sivri', 1.75, de=.32, cer=KOYU_D, kanat=4, sove=.2, renkler=[SV], cam=(.14, .15, .16))] + [o for q in (-1, 1) for o in (dem(c + q * 4.5, 1.05), dem(c + q * 6.8, 1.05), ac(c + q * 9.1, 1.05, y + .03, 2.4, 'kapi', 'yuvarlak', de=.28, cer=KOYU_D), dem(c + q * 11.3, 1.05), ust(c + q * 5.0, 1.0, .75, 2.0), ust(c + q * 7.6, 1.0, .75, 2.0), ust(c + q * 10.4, 1.0, .75, 2.0))], RN, metal=.35); pc = P(UC, V0); vitray(pc, e, s_, y1 + 2.45, 1.62, 1.70, de=.26)
    for q in (-1, 1): kose_tasi(pc + e * q * 1.95, e * q, s_, y - .1, y + 2.95, 0 if q > 0 else 1, kisa=.42, uzun=.85); kose_tasi(pc + e * q * 1.95, -s_, -e * q, y - .1, y + 2.95, 1 if q > 0 else 0, kisa=.25, uzun=.40); tel(u3(pc + e * q * 3.35 + s_ * .09, y + .1), u3(pc + e * q * 3.35 + s_ * .09, UST - .2), .055, (.62, .63, .64), 9, G.T, .4, .4)
    for a, b in ((AV[0], AV[1]), (AV[2], AV[3])):                          # bati, dogu: sekiz kemerli galeri (foto 10)
        d_, n_, L_ = yon(a, b); w = L_ / 8; cephe(a, b, y - .4, y1, YK, [o for j in range(8) for o in (ac(w * (j + .27), 1.05, y + .03, 2.4, 'kapi', 'yuvarlak', de=.28, cer=KOYU_D, ustcam=False), dem(w * (j + .74), .98, .55, 1.95), ac(w * (j + .5), .44, y + 3.45, .56, 'cam', None, de=.26, demir=True, cer=KOYU_D))], RN, metal=.35)
        revak(a, b, y1, UST - y1, 8, YK, 2.35, 2.55, 'yuvarlak', kork=None, renk=RN, cer=KOYU_D, kiris=False, taban='doseme', icyuz=True)
        for j in range(8): q = dz(*a) + d_ * w * (j + .5) - n_ * .16; demir_kork([u3(q - d_ * 1.28, y1 + .03), u3(q + d_ * 1.28, y1 + .03)], h=.92, renk=(.12, .08, .065), adim=.17, cubuk=2, r=.013)
        for j in (0, 3, 6): q = dz(*a) + d_ * (w * j + .10) + n_ * .09; tel(u3(q, y + .1), u3(q, UST - .15), .055, (.62, .63, .64), 9, G.T, .4, .4)
        kutu(u3(ara(a, b, .5) + n_ * .05, y1 - .02), d_, (L_, .15, .14), SV, 'pursefa')
    a, b = AV[3], AV[0]; d_, n_, L_ = yon(a, b); S5 = ((2.3, 2.7, 3.8), (7.1, 3.7, 4.5), (13.0, 4.5, 5.1), (18.9, 3.7, 4.5), (23.7, 2.7, 3.8)); cephe(a, b, y - .4, UST, YK, [ac(s, g_, y, min(h_, y1 - y - .1) if abs(s - 13) > 1 else h_, 'cam', 'sivri', g_ * .52, de=.40, cer=KOYU_D, kanat=4, sove=.26, renkler=[SV], cam=(.13, .14, .15)) for s, g_, h_ in S5] + [ust(s, 1.0, .75, 2.0) for s in (3.0, 7.1, 18.9, 23.0)], RN, metal=.35)
    for s, g_, h_ in S5: [kose_tasi(dz(*a) + d_ * (s + q * g_ / 2), d_ * q, n_, y - .1, y + min(h_, 4.6) - g_ * .52, 0 if q > 0 else 1, kisa=.34, uzun=.62) for q in (-1, 1)]
    vitray(dz(*a) + d_ * 13.0, d_, n_, y + 2.95, 2.1, 2.0, de=.34, m=13); [kutu(u3(ara(p, q, .5) + yon(p, q)[1] * .05, y1 - .02), yon(p, q)[0], (L_ / 2 - 3.6, .15, .14), SV, 'pursefa') for p, q in ((P(U1, V1), P(UC + 3.4, V1)), (P(UC - 3.4, V1), P(U0, V1)))]
    # ---- avlu dosemesi: koyu tas, acik serit capraz ve ortada kare; isikli kisa direkler
    zemin(AV, 'beton', (.155, .157, .165), h=.6, kot=y + .015, yon_=e); C = P(UC, (V0 + V1) / 2); ak_ = (.42, .41, .39); serit = lambda A_, B_, w, v=.022: (lambda d_, n_, L_: [dort([u3(A_ + d_ * L_ * i / 8 - n_ * w / 2, y + v), u3(A_ + d_ * L_ * (i + 1) / 8 - n_ * w / 2, y + v), u3(A_ + d_ * L_ * (i + 1) / 8 + n_ * w / 2, y + v), u3(A_ + d_ * L_ * i / 8 + n_ * w / 2, y + v)], ak_, (0, 1, 0), 'beton', U=None) for i in range(8)])(*yon(A_, B_))
    for q in AV: serit(q + (C - q) * .10, q + (C - q) * .82, 1.15)
    for i in range(4): q, w = AV[i], AV[(i + 1) % 4]; serit(ara(q, w, .5) + (C - ara(q, w, .5)) * .52, ara(w, AV[(i + 2) % 4], .5) + (C - ara(w, AV[(i + 2) % 4], .5)) * .52, 1.0, .026)
    dort([u3(C + e * a_ + s_ * b_, y + .024) for a_, b_ in ((-2.6, 0), (0, -2.6), (2.6, 0), (0, 2.6))], ak_, (0, 1, 0), 'beton'); dort([u3(C + e * a_ + s_ * b_, y + .028) for a_, b_ in ((-1.2, -1.2), (1.2, -1.2), (1.2, 1.2), (-1.2, 1.2))], (.24, .24, .25), (0, 1, 0), 'beton')
    for u, v in [(q * 4.2, r_ * 4.2) for q in (-1, 1) for r_ in (-1, 1)] + [(q * 9.4, r_ * 9.4) for q in (-1, 1) for r_ in (-1, 1)] + [(q * 9.4, 0) for q in (-1, 1)]: isik_direk(C + e * u + s_ * v, y + .02); engel_kutu(C + e * u + s_ * v, e, .25, .25)
    for u, v in ((-11.2, -11.6), (11.2, -11.6), (-11.6, 11.4), (11.6, 11.4)): koy('saksi', u3(C + e * u + s_ * v, y + .02), (u, v), 1.7)
    for u, v in ((-6.4, 7.6), (6.4, 7.6)): koy('bank', u3(C + e * u + s_ * v, y + .02), -s_, 1.1); engel_kutu(C + e * u + s_ * v, e, 1.7, .6)
    # ---- cati: ana kiremit catilar, cephelerde ucgen alinlikli cikintilar
    r, k_ = KIREMIT[2], dict(sac=(.95, .92, .88), kkat=YK, krenk=RN); R4 = lambda u0, v0, u1, v1: [P(u0, v1), P(u1, v1), P(u1, v0), P(u0, v0)]; R5 = lambda u0, v0, u1, v1: [P(u0, v0), P(u0, v1), P(u1, v1), P(u1, v0)]                                    # R4: mahya dogu-bati, R5: kuzey-guney
    kirma(R4(0, 0, LE, V0), UST, .34, .45, r, **k_); kirma(R5(0, V0 - 7, U0, V1 + 7), UST, .34, .45, r, gizli=(1, 3), **k_); kirma(R5(U1, V0 - 7, LE, V1 + 7), UST, .34, .45, r, gizli=(1, 3), **k_); kirma(R4(0, V1, LE, 55.2), UST, .34, .45, r, **k_); kirma(R4(0, 55.2, LE, LS), UST, .34, .45, r, **k_)
    for u in (UC - 23.9 + .02, UC + 14.3): kirma(R5(u, 0, u + 9.55, 9), UST, .46, .30, r, gizli=(1,), kalkan=(3,), **k_)
    kirma(R5(UC - 3.4, 0, UC + 3.4, 7.8), UST, .50, .30, r, gizli=(1,), kalkan=(3,), **k_); kirma(R5(UC - 3.4, 7.6, UC + 3.4, V0), UST, .50, .30, r, gizli=(3,), kalkan=(1,), **k_); kirma([P(0, 12.3), P(7, 12.3), P(7, 5.0), P(0, 5.0)], UST, .46, .30, r, gizli=(1,), kalkan=(3,), **k_); kirma([P(LE - 7, 12.3), P(LE, 12.3), P(LE, 5.0), P(LE - 7, 5.0)], UST, .46, .30, r, gizli=(3,), kalkan=(1,), **k_)
    W3 = W2 + .02; blok([P(0, 0), P(0, V1), P(U0, V1), P(U0, V0), P(UC - W3, V0), P(UC - W3, 0)], UST - y); blok([P(UC + W3, 0), P(UC + W3, V0), P(U1, V0), P(U1, V1), P(LE, V1), P(LE, 0)], UST - y); blok([P(0, V1), P(0, LS), P(LE, LS), P(LE, V1)], 6., UST); MEYDAN.append(AV)
    yeni_yol('Bayazhan', [P(UC, -1.8), P(UC, V0), C - s_ * 5.6, C + e * 5.2 + s_ * .4], 3.4, bag=q0); return dict(y=y, P=P, C=C)
HEP['bayazhan'] = bayazhan
