# Yem Is Hani (Yemishan): galerili tas yapi, altindan gecen kemerli yol, meydan ve karsidaki uzun ahsap sundurma; foto_han/yem/01-05
HARF = {'Y': ((0, 1, .5, .5), (1, 1, .5, .5), (.5, .5, .5, 0)), 'E': ((0, 0, 0, 1), (0, 1, .85, 1), (0, .52, .7, .52), (0, 0, .85, 0)), 'M': ((0, 0, 0, 1), (0, 1, .5, .32), (.5, .32, 1, 1), (1, 1, 1, 0)), 'İ': ((.5, 0, .5, .76), (.5, 1.0, .5, 1.04)), 'H': ((0, 0, 0, 1), (1, 0, 1, 1), (0, .52, 1, .52)), 'A': ((0, 0, .5, 1), (.5, 1, 1, 0), (.2, .36, .8, .36)), 'N': ((0, 0, 0, 1), (0, 1, 1, 0), (1, 0, 1, 1))}
_s = [(.92, .84), (.72, 1), (.26, 1), (.05, .80), (.22, .58), (.80, .42), (.96, .20), (.74, 0), (.24, 0), (.05, .16)]; HARF['Ş'] = tuple((*a, *b) for a, b in zip(_s, _s[1:])) + ((.5, 0, .52, -.16), (.52, -.16, .36, -.22))
def harfler(metin, c, d, n, h, renk=(.40, .33, .20), kal=.045, en=.12, **o):
    """duvara tutturulmus tek tek kabartma harfler; c: yazinin alt ortasi"""
    D3, N3 = u3(d, 0), u3(n, 0); W = lambda k: h * (.22 if k == 'İ' else .86 if k == 'M' else .66); ar = h * .24; x = -(sum(W(k) + ar for k in metin) - ar) / 2
    for k in metin:
        for x0, y0, x1, y1_ in HARF[k]:
            a, b = dz(x + x0 * W(k), y0 * h), dz(x + x1 * W(k), y1_ * h); v = b - a; l = float(np.hypot(*v)); v = v / l; m = (a + b) / 2; kutu(c + D3 * m[0] + dz(0, m[1], 0) + N3 * (.02 + kal / 2), tuple(D3 * v[0] + dz(0, v[1], 0)), (l + h * en * .9, h * en, kal), renk, DUZ, Y=tuple(-D3 * v[1] + dz(0, v[0], 0)), **o)
        x += W(k) + ar


def ince_kork(a, b, h=.98, renk=(.07, .06, .055), ara_=.14, r=.0085, uc=(True, True)):
    """ince dovme demir korkuluk: a, b tabandaki 3B noktalar (merdivende egik); arada halkali sus"""
    a, b = dz(*a), dz(*b); L = float(np.linalg.norm((b - a)[[0, 2]])); m = max(2, round(L / ara_)); f = lambda t, v: a + (b - a) * t + dz(0, v, 0)
    tel(f(0, h), f(1, h), .020, renk, 6, G.T); tel(f(0, h - .13), f(1, h - .13), .010, renk, 4); tel(f(0, .10), f(1, .10), .012, renk, 4)
    for i in range(m + 1):
        t = i / m; k = i % 4 == 0; tel(f(t, 0 if k else .10), f(t, h if k else h - .13), r * (1.5 if k else 1), renk, 4)
        if i < m and i % 2 == 0: egri([f(t + .5 / m + .36 / m * math.cos(q), h - .065 + .045 * math.sin(q)) for q in np.linspace(0, 6.28, 7)], .006, renk, 3)


def meydan_lamba(p, y, h=4.3):
    """ince direk ustunde ters koni cam baslik"""
    G_ = (.50, .50, .50); tel(u3(p, y), u3(p, y + h), .060, G_, 10, G.T, .4, .5, r1=.040); tel(u3(p, y), u3(p, y + .30), .10, G_, 10, G.T, .4, .5); tel(u3(p, y + h - .05), u3(p, y + h + .42), .06, (.95, .95, .92), 12, G.T, .25, 0., GECE, r1=.30); tel(u3(p, y + h + .42), u3(p, y + h + .46), .32, G_, 12, G.T, .4, .5, uc=True); lamba(u3(p, y + h - .2), 26, 1); engel_kutu(p, (1, 0), .3, .3)


def yelpaze_cam(c, d, n, ys, r, de, dis, ic_, cer):
    """yarim daire aynada alti dilim renkli cam ve ortada tek renk yarim gobek"""
    f = lambda q, t, o=0.: u3(dz(*c[:2]) + d * (r * q * math.cos(t)) - n * (de - o), ys + r * q * math.sin(t)); m = len(dis); k = 2
    for i in range(m):
        for j in range(k): t0, t1 = math.pi * (i + j / k) / m, math.pi * (i + (j + 1) / k) / m; dort([f(.47, t0), f(.97, t0), f(.97, t1), f(.47, t1)], dis[i], u3(n, 0), DUZ, ozel=SEFFAF, puruz=.2); dort([f(.0, t0), f(.47, t0), f(.47, t1)], ic_, u3(n, 0), DUZ, ozel=SEFFAF, puruz=.2)
        t = math.pi * i / m; tel(f(.47, t, .03), f(.98, t, .03), .022, cer, 4, G.T)
    for q in (.47, .97): [tel(f(q, a, .03), f(q, b, .03), .024, cer, 4, G.T) for a, b in zip(np.linspace(0, math.pi, 13), np.linspace(0, math.pi, 13)[1:])]
    tel(f(0, 0, .03), f(.47, math.pi / 2, .03), .018, cer, 4, G.T)


def yem():
    SIL.extend([68828, 69015, 68826]); C = dz(151.8, 788.8); d, n, L = yon(C, (172.1, 768.1)); DE = 9.1; P = lambda s, v: C + d * s - n * v              # s: guneybatidan kuzeydoguya, v: cepheden iceri
    y = round(max(yk(P(q, -1.)) for q in (3, 15, 26)) + .05, 2); y1, UST = y + 4.15, y + 7.45; YK, RN, SV = 'pursefa', (1.08, 1.02, .93), (1.14, 1.08, .99); KD, AH, DM = (.27, .20, .17), (.40, .28, .21), (.07, .06, .055); duzle([P(-1, -1.2), P(L + .4, -1.2), P(L + .4, DE + .8), P(-1, DE + .8)], y - .03)
    ka = dict(de=.7, sove=.46, renkler=[SV], on=.03); kp = 3.05; pen = lambda s, a=.45: ac(s, .85, y + a, .85, 'cam', None, de=.36, cer=KD, kanat=1, demir=True)
    cephe(P(0, 0), P(L, 0), y - 1.2, y1, YK, [ac(kp, 3.5, y - .05, 3.90, 'bos', 'yuvarlak', 1.6, **ka)] + [pen(s) for s in (17.9, 20.8, 23.5)] + [ac(26.7, 1.05, y + .02, 2.0, 'kapi', None, de=.36, cer=KD)], RN, metal=.5)
    cephe(P(L, DE), P(0, DE), y - 1.2, UST, YK, [ac(L - kp, 3.5, y - .05, 3.90, 'bos', 'yuvarlak', 1.6, **ka)] + [ac(s, .92, y1 + .75, 1.6, 'cam', 'yuvarlak', de=.32, cer=KD, demir=True) for s in bolum(L - 1, 3.1, .8)[0]] + [pen(s, 1.5) for s in (3.2, 8.4, 13.6, 18.8)], RN, metal=.5)
    a, b = P(L, 0), P(L, DE); d_, n_, _ = yon(a, b); cephe(a, b, y - 1.2, UST, YK, [ac(s, .72, y1 + .55, 2.0, 'cam', 'yuvarlak', de=.34, cer=KD) for s in (5.3, 7.2)], RN, metal=.5); harfler('YEMİŞHAN', u3(a + d_ * 3.9, y + 3.55), d_, n_, .66, (.40, .34, .22), puruz=.35, metal=.6); cephe(P(0, DE), P(0, 0), y - 1.2, UST, YK, [ac(6.4, .7, y1 + 1.2, 1.2, 'cam', None, de=.3, cer=KD, demir=True)], RN, metal=.5)
    gecit(P(kp, .7), d, 1.75, P(kp, DE - .7), d, 1.75, y, 2.25, 1.6, YK, renk=RN, gz0=[ac(3.9, 1.1, .02, 2.1, 'kapi', 'yuvarlak', de=.3, cer=KD)], doseme_='doseme', drenk=(1.05, 1.03, 1.0), lamb=2, guc=6.)
    # ---- galeri: ahsap direkler, eliböğründeler, demir korkuluk, kapi ve pencere sirasi
    GD = 2.15; k = 15; w = (L - 1.2) / k; ODA = [ac(.6 + w * (i + .5), .92, y1 + .82, 1.55, 'cam', 'yuvarlak', de=.26, cer=KD, kanat=2) if i % 2 == 0 else ac(.6 + w * (i + .5), .98, y1 + .02, 2.38, 'kapi', 'yuvarlak', de=.26, cer=KD, goz_=(1, 3), kanat=1) for i in range(k)]; cephe(P(0, GD), P(L, GD), y1 - .1, UST + .3, YK, ODA, RN, metal=.2)
    dort([u3(P(0, 0), y1 + .012), u3(P(L, 0), y1 + .012), u3(P(L, GD), y1 + .012), u3(P(0, GD), y1 + .012)], (1.05, 1.02, .98), (0, 1, 0), 'doseme'); dort([u3(P(0, -.2), UST - .10), u3(P(L, -.2), UST - .10), u3(P(L, GD), UST - .10), u3(P(0, GD), UST - .10)], (.74, .56, .44), (0, -1, 0), 'lambri'); kutu(u3(P(L / 2, .02), y1 + .0), d, (L, .16, .16), SV, 'pursefa')
    for s, q in ((0, 1), (L, -1)): dort([u3(P(s, 0), y1), u3(P(s, GD), y1), u3(P(s, GD), UST), u3(P(s, 0), UST)], RN, u3(d * q, 0), YK); kutu(u3(P(s + q * .26, .24), (y1 + UST) / 2), d, (.52, UST - y1, .48), RN, YK)
    m = 8; X = [.62 + (L - 1.24) * i / m for i in range(m + 1)]
    for i, s in enumerate(X):
        kutu(u3(P(s, -.10), (y1 - .55 + UST - .16) / 2), d, (.17, UST - .16 - y1 + .55, .17), AH, 'ahsap'); kutu(u3(P(s, -.10), y1 - .58), d, (.21, .08, .21), AH, 'ahsap')
        for q in (-1, 1):
            if 0 <= i + q <= m: t = u3(d * q, 0) * .60 + dz(0, .80, 0); kutu(u3(P(s + q * .33, -.10), UST - .68), tuple(t), (1.02, .11, .10), AH, 'ahsap', Y=tuple(u3(d * q, 0) * -.80 + dz(0, .60, 0)), boyuna=True)
    kutu(u3(P(L / 2, -.10), UST - .18), d, (L, .20, .20), AH, 'ahsap', boyuna=True); [kutu(u3(P(.3 + .72 * i, (GD - 1.0) / 2), UST - .20), n, (GD + 1.0, .13, .10), AH, 'ahsap', G.Y, boyuna=True) for i in range(int((L - .3) / .72) + 1)]
    s0, s1, s2, en = 5.75, 12.45, 15.3, 1.35
    for a_, b_ in zip(X, X[1:]):
        for u, v in ((a_ + .10, min(b_ - .10, s1 + .1)), (max(a_ + .10, s2 - .1), b_ - .10)):
            if v - u > .3: ince_kork(u3(P(u, -.03), y1), u3(P(v, -.03), y1), .95, DM)
    for i in range(0, k, 3): q = .6 + w * (i + 1.0); koy('fener', u3(P(q, GD - .03), y1 + 2.75), n, .9); lamba(u3(P(q, GD - .5), y1 + 2.5), 6, 1)
    # ---- tas merdiven: dolu govde, sahanlik
    ne = 23; ri, tr = (y1 - y) / ne, (s1 - s0) / ne
    for i in range(ne):
        x, t = s0 + tr * i, y + ri * (i + 1); dort([u3(P(x - .02, -en), t), u3(P(x + tr, -en), t), u3(P(x + tr, 0), t), u3(P(x - .02, 0), t)], SV, (0, 1, 0), 'pursefa'); dort([u3(P(x, -en), t - ri), u3(P(x, 0), t - ri), u3(P(x, 0), t), u3(P(x, -en), t)], SV, u3(-d, 0), 'pursefa'); dort([u3(P(x, -en), y - .8), u3(P(x + tr, -en), y - .8), u3(P(x + tr, -en), t), u3(P(x, -en), t)], tuple(.96 * v for v in RN), u3(n, 0), YK, metal=.4)
    dort([u3(P(s1, -en), y1), u3(P(s2, -en), y1), u3(P(s2, 0), y1), u3(P(s1, 0), y1)], SV, (0, 1, 0), 'pursefa'); cephe(P(s1, -en), P(s2, -en), y - .8, y1, YK, [ac(1.9, .8, y + .45, .9, 'cam', None, de=.3, cer=KD, kanat=1)], tuple(.96 * v for v in RN), metal=.4); cephe(P(s2, -en), P(s2, 0), y - .8, y1, YK, (), RN, metal=.4)
    ince_kork(u3(P(s0 + .15, -en + .06), y + ri), u3(P(s1, -en + .06), y1), .95, DM); ince_kork(u3(P(s1, -en + .06), y1), u3(P(s2 - .06, -en + .06), y1), .95, DM); ince_kork(u3(P(s2 - .06, -en + .06), y1), u3(P(s2 - .06, .0), y1), .95, DM); engel_kutu(P((s0 + s2) / 2, -en / 2), d, s2 - s0, en)
    for s in (-.10, L - .12): tel(u3(P(s, -.12), y + .1), u3(P(s, -.12), UST - .5), .055, (.55, .57, .60), 9, G.T, .4, .5); tel(u3(P(s, -.12), UST - .5), u3(P(s, -1.0), UST - .48), .055, (.55, .57, .60), 9, G.T, .4, .5)
    kirma([P(0, 0), P(L, 0), P(L, DE), P(0, DE)], UST, .40, 1.05, KIREMIT[1], sac=(.52, .37, .28))
    # ---- guneybatiya bitisik alcak yapi
    K4 = [P(-11.8, 0), P(-.03, 0), P(-.03, 10.), P(-11.8, 10.)]; yb = y + 5.35; cephe(K4[0], K4[1], y - 1.2, yb, YK, [ac(3.4, 2.3, y, 3.3, 'kapi', 'yuvarlak', de=.4, sove=.32, renkler=[SV], cer=KD, kanat=2, goz_=(1, 4)), ac(7.6, .8, y + 2.0, 1.2, 'cam', 'yuvarlak', de=.3, cer=KD, demir=True), ac(9.9, .8, y + 2.0, 1.2, 'cam', 'yuvarlak', de=.3, cer=KD, demir=True)], RN, metal=.55); [cephe(K4[i], K4[(i + 1) % 4], y - 1.2, yb, YK, [ac(q, .8, y + 2.0, 1.2, 'cam', None, de=.3, cer=KD, demir=True) for q in (2.4, 5.6, 8.8)] if i > 1 else (), RN, metal=.55) for i in (1, 2, 3)]; kirma(K4, yb, .36, .45, KIREMIT[2], gizli=(1,), sac=(.52, .37, .28))
    # ---- karsidaki uzun sundurma: ahsap direkler, egik tavan, renkli camli kemerler
    a, b = dz(194.3, 790.5), dz(159.7, 828.3); e, u_, LS = yon(a, b); Q = lambda s, v: a + e * s - u_ * v; VD, WD = 4.3, 10.; z0 = round(max(yk(Q(q, -.6)) for q in (5, 25, 45)) + .16, 2); duzle([Q(.5, .5), Q(LS - .5, .5), Q(LS - .5, WD), Q(.5, WD)], z0 - .06); kb_ = 12; wb = LS / kb_; CR = (.075, .07, .068); KEM = [(wb * (i + .5), 3.3 if i in (3, 8) else 2.6, 4.15 if i in (3, 8) else 3.6) for i in range(kb_)]
    cephe(Q(0, VD), Q(LS, VD), z0 - 1, z0 + 5.10, YK, [ac(s, g, z0 + .02, h, 'cam', 'yuvarlak', de=.42, cer=CR, kanat=4, sove=.0, cam=(.13, .14, .15)) for s, g, h in KEM], RN, metal=.2); GRB_ = (.40, .43, .50)
    for i, (s, g, h) in enumerate(KEM):
        c = Q(s, VD); r = g / 2; ys = z0 + .02 + h - r; yelpaze_cam(c, e, u_, ys, r - .02, .36, [(.14, .27, .48), (.96, .78, .14), (.72, .15, .10), (.72, .15, .10), (.96, .78, .14), (.14, .27, .48)], (.96, .78, .14), CR); kutu(u3(c - u_ * .37, z0 + .42), e, (g, .80, .05), CR, 'ahsap'); [kutu(u3(c - u_ * .34 + e * (g * (j + .5) / 4 - r), z0 + .42), e, (g / 4 - .16, .58, .02), tuple(1.8 * v for v in CR), 'ahsap', G.Y) for j in range(4)]
        for q in (-1, 1):                                    # ayaklarin alti bazalt
            for j in range(6): x0, x1 = r, r + (.36 if j % 2 else .52); v = z0 + .34 * j; f = lambda x, o=.018: Q(s + q * x, VD) + u_ * o; dort([u3(f(x0), v), u3(f(x1), v), u3(f(x1), v + .335), u3(f(x0), v + .335)], tuple(t * (.85 + .06 * ((i + j) % 5)) for t in GRB_), u3(u_, 0), 'pursefa'); dort([u3(f(x0), v), u3(f(x0), v + .335), u3(f(x0, -.40), v + .335), u3(f(x0, -.40), v)], GRB_, u3(-e * q, 0), 'pursefa')
    s_ = 18; H0, H1 = z0 + 3.62, z0 + 5.02; t = u3(-u_, 0) * VD + dz(0, H1 - H0, 0); l = float(np.linalg.norm(t)); t = t / l; nd = np.cross(t, u3(e, 0)); nd = nd * (-1 if nd[1] > 0 else 1)
    for i in range(s_ + 1): p = Q(min(max(LS * i / s_, .15), LS - .15), .22); kutu(u3(p, (z0 + H0) / 2 + .1), e, (.19, H0 - z0 - .2, .19), AH, 'ahsap'); kutu(u3(p, z0 + .10), e, (.36, .34, .36), SV, 'pursefa'); engel_kutu(p, e, .3, .3); [kutu(u3(p + e * q * .30, H0 - .42), tuple(u3(e * q, 0) * .60 + dz(0, .80, 0)), (.80, .10, .10), AH, 'ahsap', Y=tuple(u3(e * q, 0) * -.80 + dz(0, .60, 0)), boyuna=True) for q in (-1, 1) if 0 <= i + q <= s_]
    kutu(u3(Q(LS / 2, .22), H0 + .02), e, (LS, .22, .20), AH, 'ahsap', boyuna=True); dort([u3(Q(0, -.1), H0 + .16), u3(Q(LS, -.1), H0 + .16), u3(Q(LS, VD), H1 + .14), u3(Q(0, VD), H1 + .14)], (.62, .45, .35), nd, 'lambri', U=[(0, 0), (0, LS / OLCEK), (l / OLCEK, LS / OLCEK), (l / OLCEK, 0)])
    for i in range(int(LS / .82) + 1): kutu(u3(Q(.2 + .82 * i, VD / 2), (H0 + H1) / 2 + .05), tuple(t), (l + .25, .13, .10), AH, 'ahsap', G.Y, Y=tuple(-nd), boyuna=True)
    zemin([Q(0, 0), Q(LS, 0), Q(LS, VD), Q(0, VD)], 'doseme', (1.10, 1.09, 1.08), h=.7, kot=z0, yon_=e); kutu(u3(Q(LS / 2, .06), z0 - .11), e, (LS, .22, .14), SV, 'pursefa', boyuna=True)
    cephe(Q(0, WD), Q(0, VD), z0 - 1, z0 + 5.0, YK, (), RN); cephe(Q(LS, VD), Q(LS, WD), z0 - 1, z0 + 5.0, YK, (), RN); kirma([Q(0, 0), Q(LS, 0), Q(LS, WD), Q(0, WD)], z0 + 3.92, .30, .50, KIREMIT[1], sac=(.52, .37, .28)); ortu([Q(0, 0), Q(LS, 0), Q(LS, VD), Q(0, VD)], H0)
    for i in range(kb_):
        if i in (3, 8): [(tel(u3(p, z0), u3(p, z0 + .10), .20, (.06, .055, .05), 14, G.T, .4, .2, r1=.12), tel(u3(p, z0 + .10), u3(p, z0 + 1.02), .045, (.06, .055, .05), 10, G.T, .4, .2), tel(u3(p, z0 + 1.02), u3(p, z0 + 1.46), .30, (.90, .84, .72), 16, G.T, .9, 0., GECE, r1=.26), lamba(u3(p, z0 + 1.2), 5, 1)) for p in (Q(wb * (i + .5) - 2.05, VD - .55), Q(wb * (i + .5) + 2.05, VD - .55))]; continue
        for q in (-1.05, 1.05): p = Q(wb * (i + .5) + q, 2.95); koy('yemekmasa', u3(p, z0 + .02), u_, .82); [koy('sandalye_k', u3(p + e * v, z0 + .02), -e * np.sign(v), 1.) for v in (-.72, .72)]
        if i % 3 == 1: koy('fener', u3(Q(wb * (i + 1), VD - .03), z0 + 3.1), u_, 1.1); lamba(u3(Q(wb * (i + 1), VD - .5), z0 + 2.9), 8, 1)
    EK.append(dict(t={'building': 'yes', 'building:levels': '2'}, r=[round(float(v), 2) for p in (Q(0, WD), (221.0, 814.8), (207.4, 829.6), (201.4, 824.1), (197.6, 828.2), (195.8, 826.5), (178.5, 845.3), Q(LS, WD)) for v in p], sehir=1))
    # ---- meydan
    PL = [P(-11.8, 0), P(L + 1.5, 0), dz(180.3, 759.6), dz(198.6, 787.0), Q(0, 0), Q(LS, 0), dz(159.3, 822.4), dz(142.3, 805.3)]; zemin(PL, 'doseme', (1.20, 1.18, 1.14), h=.9, dy=.03, yon_=e); MEYDAN.append(PL); ZEMIN.append(PL)
    for s in (17.4, 20.2, 23.0, 25.8): park(P(s, -4.9), -n if s != 20.2 else n)
    for s in (8.2, 11.0): park(P(s, -5.4), -n)
    for s in (9., 11.8, 14.6, 20.2, 23., 28.6, 31.4, 34.2): park(Q(s, -6.4), u_ if round(s) % 3 else -u_)
    for s, v in ((3.4, -13.2), (15.4, -12.6), (28.2, -12.0)): meydan_lamba(P(s, v), yk(P(s, v)))
    for s, v in ((13.6, -12.5), (14.5, -12.5), (25.8, -11.9), (26.7, -11.9), (6.0, -13.1), (L + .6, -4.0), (L + .6, -2.9)): koy('calisandik', u3(P(s, v), yk(P(s, v)) + .02), d, 1.05); engel_kutu(P(s, v), d, 1.0, 1.0)
    for s in (24.8, 28.2): koy('calisandik', u3(P(s, -.75), y + .01), d, .9)
    # ---- carpisma, yollar: caddeden meydana, kemerin altindan arka sokaga
    blok([P(0, 0), P(kp - 1.75, 0), P(kp - 1.75, DE), P(0, DE)], 7.4); blok([P(kp + 1.75, 0), P(L, 0), P(L, DE), P(kp + 1.75, DE)], 7.4); blok(K4, 5.3); blok([Q(0, VD), Q(LS, VD), Q(LS, WD), Q(0, WD)], 5.0)
    c0, c1 = dz(175.2, 742.0), dz(226.7, 819.2); q0 = c0 + (c1 - c0) * .285; NOKTA.append((4482, 0, round(float(q0[0]), 2), round(float(q0[1]), 2))); yeni_yol('Yemişhan', [(184.6, 767.4), (177.6, 776.6), P(15.5, -9.6), P(kp + 1.2, -8.2), P(kp, -4.5), P(kp, -.2), P(kp, DE + 2.4)], 3.0, bag=q0); v0 = D_[rf[bs[4627]]]; yeni_yol('Yemişhan', [(152.0, 763.4), P(kp, DE + 2.4)], 3.0, bag=v0); return dict(y=y, P=P, Q=Q)
HEP['yem'] = yem
