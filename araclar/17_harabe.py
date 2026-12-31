# Yikik han (adi bilinmiyor): Hamdi Kutlar Caddesi'nin arkasindaki genis avlu; foto_sokak/100-107, foto_han/harabe/01-03
def tumsek(K, nx, ny, H, kat='toprak_', renk=(1, 1, 1), dy=.0):
    """dort koseli (plan) alanda moloz ya da toprak yigini: H(u, v) arazinin ustundeki yukseklik; u: K0->K1, v: K0->K3"""
    K = [dz(*k[:2]) for k in K]; U, W = np.meshgrid(np.linspace(0, 1, nx), np.linspace(0, 1, ny)); p = (1 - U)[..., None] * (1 - W)[..., None] * K[0] + U[..., None] * (1 - W)[..., None] * K[1] + U[..., None] * W[..., None] * K[2] + (1 - U)[..., None] * W[..., None] * K[3]
    y = yer(p[..., 0], p[..., 1]) + H(U, W) + dy; P3 = np.dstack([p[..., 0], y, p[..., 1]]); a, b = np.gradient(P3, axis=1), np.gradient(P3, axis=0); N = np.cross(a, b); N *= np.sign(N[..., 1:2] + 1e-9); N /= np.linalg.norm(N, axis=2, keepdims=True); m = nx * ny; i = (np.arange(ny - 1)[:, None] * nx + np.arange(nx - 1)[None]).ravel(); T = np.concatenate([np.stack([i, i + 1, i + nx + 1], 1), np.stack([i, i + nx + 1, i + nx], 1)]); q = P3.reshape(-1, 3); c = np.cross(q[T[:, 1]] - q[T[:, 0]], q[T[:, 2]] - q[T[:, 0]]); T[c[:, 1] > 0] = T[c[:, 1] > 0][:, [0, 2, 1]]
    g = G.T; C = np.zeros((m, 4), np.float32); C[:, :3] = np.asarray(renk) * .8; C[:, 3] = 1; g.P.append(q); g.N.append(N.reshape(-1, 3).astype(np.float32)); g.U.append((q[:, [0, 2]] / OLCEK).astype(np.float32)); g.C.append(C); g.K.append(np.tile(np.array([KAT[kat], 255, 40, 0], np.uint8), (m, 1))); g.T.append(T + g.n); g.n += m
    return lambda u, v: P3[int(round(v * (ny - 1))), int(round(u * (nx - 1)))]


def harabe():
    SIL.append(83428); R = np.random.default_rng(44); M0 = dz(217., 402.6); d, n, _ = yon(M0, (236.6, 418.9)); Lf, DR = 28.5, 8.6; F = lambda s, o=0.: M0 + d * s + n * o             # s: soldan saga (avludan bakinca), o: avluya dogru
    y = round(yk(F(13, 1.2)) + .05, 2); y1 = y + 4.8; TS, RT = 'inceoglu', (1.16, 1.05, .87); KR = (.50, .47, .45); PS = (.34, .22, .16); KH = (.40, .31, .25); duzle([F(-.5, .2), F(Lf + .3, .2), F(Lf + .3, 3.8), F(-.5, 3.8)], y - .05)
    pen = lambda s, g=.85, h=1.85, a=.55, **k: ac(s, g, y + a, h, 'cam', 'yuvarlak', **{**dict(de=.34, demir=True, demir_renk=PS, cer=KH, cam=(.07, .07, .07), sove=.15), **k})
    O = [pen(2.2, .8, 1.6, .8), pen(3.75, .8, 1.6, .8), ac(6.05, 2.7, y, 4.35, 'kepenk', 'yuvarlak', de=.5, sove=.30, cer=(.50, .48, .45), goz_=(4, 1), kanat=3), pen(8.55), pen(10.35, .92), ac(12.05, .95, y, 2.35, 'kapi', 'yuvarlak', de=.28, sove=.15, cer=(.34, .46, .58), goz_=(1, 2)), pen(13.95, 1.0, 1.9, .5, cer=(.50, .24, .16)), ac(16.8, 3.0, y, 4.35, 'kepenk', 'yuvarlak', de=.5, sove=.30, cer=(.60, .60, .60), goz_=(1, 9), kanat=2),
         ac(19.4, 1.35, y, 3.55, 'nis', 'yuvarlak', de=2.3, sove=.22), ac(21.75, 2.4, y, 4.1, 'kapi', 'yuvarlak', de=.45, sove=.28, cer=(.52, .33, .24), goz_=(2, 3), kanat=3, camli=1), ac(23.95, .9, y, 2.3, 'kapi', 'yuvarlak', de=.28, sove=.15, cer=(.46, .47, .47), goz_=(1, 2)), pen(25.35, .8, 1.7, .6), ac(26.9, .95, y + .1, 2.0, 'nis', 'yuvarlak', de=.7, ic=(.30, .27, .24))] + [ac(s, .36, y + 3.72, .40, 'cam', None, de=.25, demir=True, demir_renk=PS, cer=KH) for s in (9.45, 14.4, 25.9)]
    cephe(F(0), F(Lf), y - 1.0, y1, TS, O, RT, metal=.75); kusakli(F(0), d, n, .02, Lf - .05, y + .28, y + 2.32, .34, delik=[(o['s'], o['g'] / 2 + .17, o['y'], o['y'] + o['h'] + .15, o['kb'] + .1 if o['kb'] else 0, 'yuvarlak') for o in O if o['y'] < y + 2.2], on=.012, renkler=((.46, .45, .46, 'pursefa'), (1.10, .99, .82, TS)))
    for i in range(9): kutu(u3(F(19.4 - .52 + .13 * i, -.55 - .20 * i), y + .10 + .22 * i), d, (1.2, .22 * (1 if i else 1.2), .30), (.92, .84, .70), TS)                         # yikik merdiven
    for s, g in ((6.05, 2.7), (16.8, 3.0), (21.75, 2.4)): [tel(u3(F(s + math.cos(t) * g * .49 * q, -.32), y + 4.35 - g / 2 + math.sin(t) * g * .49 * q), u3(F(s + math.cos(t) * g * .15, -.32), y + 4.35 - g / 2 + math.sin(t) * g * .15), .014, PS, 4) for t in np.linspace(.15, 2.99, 9) for q in (1,)]; [tel(u3(F(s + x, -.33), y + 4.35 - g / 2 + v), u3(F(s - x, -.33), y + 4.35 - g / 2 + v), .012, PS, 4) for v, x in ((.35, g * .46), (.75, g * .38))]
    # ---- ust kat: solda beton briketle orulmus ek, ortada kiremitli bolum, sagda catisi cokmus duvar
    w2 = lambda s, g=.9, h=2.0, a=.95, tip='cam', **k: ac(s, g, y1 + a, h, tip, 'yuvarlak', **{**dict(de=.34, sove=.15, demir=tip == 'cam', demir_renk=PS, cer=KH, cam=(.08, .08, .08)), **k}); BT = (.66, .63, .57); t1, t2 = y + 8.0, y + 8.05
    cephe(F(0, .22), F(5.75, .22), y1 + .02, t1, 'beton', [ac(.95, 1.0, y1 + 1.0, 1.25, 'cam', None, de=.14, cer=(1.1, 1.1, 1.06), kanat=2), ac(3.0, 1.15, y1 + .9, 1.35, 'nis', None, de=.3, ic=(.12, .11, .10)), ac(4.8, .85, y1 + .9, 1.35, 'cam', None, de=.14, cer=(.50, .40, .32), kanat=1)], BT, metal=.8); dort([u3(F(5.75, .22), y1), u3(F(5.75, 0), y1), u3(F(5.75, 0), t1), u3(F(5.75, .22), t1)], BT, u3(d, 0), 'beton', metal=.8); dort([u3(F(0, .22), y1 + .02), u3(F(5.75, .22), y1 + .02), u3(F(5.75, 0), y1 + .02), u3(F(0, 0), y1 + .02)], BT, (0, -1, 0), 'beton')
    for v in np.arange(.4, 3.1, .4): kutu(u3(F(2.87, .222), y1 + v), d, (5.72, .018, .006), (.44, .42, .38), DUZ, G.Y, puruz=1.)
    cephe(F(5.75), F(17.9), y1, t2, TS, [w2(7.0, .8, 2.2, .75, 'nis', ic=(.13, .12, .11)), w2(8.6, tip='nis', de=.10, ic=(1.0, .92, .78)), w2(10.15, cer=(.46, .27, .19), tip='kapi', goz_=(1, 5)), w2(11.7), w2(13.2), w2(14.75, cer=(.46, .27, .19), tip='kapi', goz_=(1, 5)), w2(16.45, cam=(.42, .36, .16))], RT, metal=.75)
    kutu(u3(F(23.1, .16), y1 - .04), d, (10.7, .13, .38), (.42, .37, .32), 'inceoglu'); kutu(u3(F(11.8, .05), t2 - .05), d, (12.2, .10, .14), (.60, .50, .40), 'ahsap', boyuna=True)
    KL = .55
    for s0, s1, ust, GZ in ((17.9, 21.45, y + 8.35, [(19.15, .85, 2.0, .9), (20.65, .85, 2.0, .9)]), (21.45, 23.2, y + 8.3, [(22.3, 1.25, 3.0, .15)]), (23.2, 25.3, y + 7.15, [(24.2, .85, 1.7, .5)]), (25.3, 27.6, y + 6.1, [(26.3, .7, .8, .3)])):
        A_ = [ac(s - s0, g, y1 + a, h, 'bos', 'yuvarlak', de=KL, sove=.14) for s, g, h, a in GZ]; cephe(F(s0), F(s1), y1, ust, TS, A_, RT, metal=.75); cephe(F(s1, -KL), F(s0, -KL), y1, ust, TS, [dict(o, s=s1 - s0 - o['s'], de=.02, sove=.0) for o in A_], tuple(.9 * v for v in RT), metal=.6); dort([u3(F(s0), ust), u3(F(s1), ust), u3(F(s1, -KL), ust), u3(F(s0, -KL), ust)], RT, (0, 1, 0), TS); dort([u3(F(s1), y1), u3(F(s1, -KL), y1), u3(F(s1, -KL), ust), u3(F(s1), ust)], RT, u3(d, 0), TS)
        x = s0
        while x < s1 - .25:                               # kirik duvar ustu: dusmemis tek tuk taslar
            w = R.uniform(.28, .55); h = R.uniform(.18, .34)
            if R.random() < .72: a_ = R.normal(0, .08); q = d * math.cos(a_) + n * math.sin(a_); kutu(u3(F(x + w / 2, -KL / 2 + R.normal(0, .03)), ust + h / 2 - .02), q, (w, h, R.uniform(.38, .54)), tuple(R.uniform(.85, 1.1) * v for v in RT), TS)
            if R.random() < .3: kutu(u3(F(x + w / 2, -KL / 2), ust + h + .10), d, (w * .7, .22, .34), RT, TS)
            x += w + .02
    # ---- govde: cadde yuzunde ayakkabici ve hediyelik dukkanlari (foto harabe/03)
    a, b = F(Lf, -DR), F(0, -DR); d_, n_, L_ = yon(a, b); S = bolum(L_, 3.3, .6)[0]; DO, DI = cephe_dukkan(a, b, S, y + 5.4, [5, 5, 8, 10, 14, 9], np.random.default_rng(12), g=2.5, h=2.45, de=2.7, on=1.0, kapali=.1); kr_ = lambda s: s > L_ - 17.9
    cephe(a, a + d_ * (L_ - 17.9), min(yk(a), yk(b)) - 1.2, y + 5.4, TS, [o for o in DO if o['s'] < L_ - 17.9], RT, metal=.6); c = a + d_ * (L_ - 17.9); cephe(c, b, yk(c) - 1.2, t2, TS, [dict(o, s=o['s'] - (L_ - 17.9)) for o in DO if o['s'] >= L_ - 17.9] + [ac(s, .95, y + 5.9, 1.6, 'cam', 'yuvarlak', de=.3, demir=True, demir_renk=PS, cer=KH, sove=.15) for s in bolum(17.9, 2.4, .6)[0]], RT, metal=.6); [dukkan(c_, dd, nn, g_, w_, y_, h_, de_, t_, R, ac_, on=on_, tab=lv_, ust=u_) for c_, dd, nn, g_, w_, y_, h_, de_, t_, ac_, on_, lv_, u_ in DI]
    cephe(F(17.9, 0), F(17.9, -DR), y1, t2, TS, (), RT, metal=.7); cephe(F(0, -DR), F(0, 0), y - 1, t2, TS, (), RT, metal=.7); cephe(F(Lf, 0), F(Lf, -DR), y - 1.2, y + 5.4, TS, (), RT, metal=.7); dort([u3(F(17.9, -KL), y1 + .55), u3(F(Lf, -KL), y1 + .55), u3(F(Lf, -DR), y1 + .55), u3(F(17.9, -DR), y1 + .55)], (.62, .58, .52), (0, 1, 0), 'toprak_')
    kirma([F(0, 0), F(17.9, 0), F(17.9, -DR), F(0, -DR)], t2, .30, .34, KIREMIT[2], sac=(.55, .42, .33))
    # ---- cadde ile avlu arasinda tas soveli demir kapi (foto harabe/03)
    G0 = dz(247.0, 415.6); gd = d; gy = round(yk(G0) + .03, 2); JB = (1.08, 1.0, .86)
    for q in (-1, 1): c = G0 + gd * q * 2.0; kutu(u3(c, gy + 1.65), gd, (.52, 3.6, .62), JB, 'pursefa'); kutu(u3(c, gy + 3.52), gd, (.70, .22, .80), JB, 'pursefa'); engel_kutu(c, gd, .55, .65)
    for q in (-1, 1):
        c = G0 + gd * q * 1.68 + n * .85; kutu(u3(c, gy + 1.45), n, (1.62, 2.8, .06), (.20, .20, .21), DUZ, puruz=.55, metal=.4)
        for v in (.55, 1.45, 2.35):
            kutu(u3(c - gd * q * .035, gy + v), n, (1.5, .05, .02), (.13, .13, .135), DUZ, G.Y, puruz=.5, metal=.4); [tel(u3(c - gd * q * .04 + n * .16 * math.cos(t), gy + v + .30 + .16 * math.sin(t)), u3(c - gd * q * .04, gy + v + .30), .022, (.34, .33, .32), 4, r1=.010) for t in np.linspace(0, 5.5, 8)]
    kutu(u3((F(Lf, -DR) + G0 - gd * 2.25) / 2, gy + 1.4), gd, (float(np.hypot(*(F(Lf, -DR) - G0 + gd * 2.25))) + .1, 3.4, .45), RT, TS, metal=.6); e0, e1 = G0 + gd * 2.25, dz(249.6, 417.5); d3, _, l3 = yon(e0, e1); kutu(u3((e0 + e1) / 2, gy + 1.2), d3, (l3 + .1, 3.0, .45), RT, TS, metal=.6)
    # ---- moloz yamaci ve yikik guneydogu duvari
    gur = lambda u, v, k: .5 * np.sin(u * 7.1 * k + 1.3 * np.sin(v * 5.3 * k)) + .5 * np.cos(v * 8.7 * k + 1.7 * np.sin(u * 6.1 * k)); ys_ = lambda t: t * t * (3 - 2 * t); W0, W1 = dz(256.8, 434.2), dz(240.6, 459.0); wd, wn, LW = yon(W0, W1)
    M1 = [(250.0, 418.6), (262.6, 427.8), W0, (247.3, 427.0)]; h1 = lambda u, v: 4.3 * ys_(np.clip(u * 1.15, 0, 1)) * (.82 + .18 * gur(u, v, 1.)) * (.55 + .45 * np.clip(np.minimum(v, 1 - v) * 5 + .35, 0, 1)) + .16 * gur(u, v, 3.7) * np.clip(u * 6, 0, 1); f1 = tumsek(M1, 26, 26, h1, 'toprak_', (1.18, 1.02, .82))
    W = lambda s, o=0.: W0 + wd * s + wn * o; M2 = [W(-1, 6.2), W(LW, 6.2), W(LW, 0), W(-1, 0)]; h2 = lambda u, v: 2.5 * ys_(np.clip(v * 1.1, 0, 1)) * (.80 + .20 * gur(u * 2.4, v, 1.)) + .13 * gur(u * 2.2, v, 3.3) * np.clip(v * 5, 0, 1); f2 = tumsek(M2, 48, 14, h2, 'toprak_', (1.12, .96, .76))
    for f, m, lo in ((f1, 170, .12), (f2, 110, .05)):
        for _ in range(m):
            u, v = R.uniform(.02, .98), R.uniform(.03, .95); p = f(u, v); b_ = R.uniform(.16, .52) * (1.25 if R.random() < .2 else 1); a_ = R.uniform(0, 6.28); e_ = R.uniform(-.35, .35); X_ = dz(math.cos(a_) * math.cos(e_), math.sin(e_), math.sin(a_) * math.cos(e_)); Y_ = np.cross(X_, dz(R.uniform(-.3, .3), .2, 1)); Y_ = Y_ / np.linalg.norm(Y_) * (1 if Y_[1] > 0 else -1); kutu(p + dz(0, b_ * .16, 0), tuple(X_), (b_, b_ * R.uniform(.4, .75), b_ * R.uniform(.5, .9)), tuple(R.uniform(.80, 1.15) * v_ for v_ in ((1.05, .97, .84) if R.random() < .8 else (.62, .60, .58))), TS if R.random() < .5 else 'pursefa', Y=tuple(Y_))
    P0 = f1(.07, .72); [kutu(u3(P0[[0, 2]] + dz(R.normal(0, .75), R.normal(0, .75)), P0[1] + .16 + .24 * (k // 16)), (math.cos(k), math.sin(k)), (R.uniform(.3, .5), R.uniform(.22, .32), R.uniform(.25, .4)), tuple(R.uniform(.95, 1.2) * v_ for v_ in (1.05, 1.0, .90)), 'pursefa') for k in range(40)]                         # ayiklanip istiflenmis taslar
    yw = round(yk(W(LW / 2)), 2); TL = [(0, 6.0, 7.3), (6.0, 12.5, 7.9), (12.5, 20., 8.1), (20., 25.5, 7.7), (25.5, LW, 6.6)]
    for s0, s1, h in TL:
        ust = yw + h; m = max(1, int((s1 - s0) / 2.15)); A_ = [ac((s1 - s0) * (i + .5) / m, .92, yw + 5.35, min(1.75, h - 5.35 - .3), 'bos', 'yuvarlak' if (i + int(s0)) % 3 else None, de=.5, sove=.12) for i in range(m)]; al = [ac((s1 - s0) * (i + .5) / m, 1.25, yw + 2.75, .52, 'nis', None, de=.8, ic=(.16, .14, .12)) for i in range(m)]
        cephe(W(s0), W(s1), yw - 1, ust, TS, A_ + al, RT, metal=.8); cephe(W(s1, -.5), W(s0, -.5), yw - 1, ust, TS, [dict(o, s=s1 - s0 - o['s'], de=.02, sove=.0) for o in A_], RT, metal=.7); dort([u3(W(s0), ust), u3(W(s1), ust), u3(W(s1, -.5), ust), u3(W(s0, -.5), ust)], RT, (0, 1, 0), TS); [dort([u3(W(s_), yw), u3(W(s_, -.5), yw), u3(W(s_, -.5), ust), u3(W(s_), ust)], RT, u3(wd * q, 0), TS) for s_, q in ((s0, -1), (s1, 1))]
        x = s0
        while x < s1 - .3:
            w = R.uniform(.3, .6); h_ = R.uniform(.18, .36)
            if R.random() < .66: kutu(u3(W(x + w / 2, -.25), ust + h_ / 2 - .02), wd, (w, h_, R.uniform(.34, .5)), tuple(R.uniform(.85, 1.1) * v for v in RT), TS)
            x += w + .02
    kutu(u3(W(LW / 2, .10), yw + 4.95), wd, (LW - 1.5, .14, .30), (.50, .44, .38), TS)
    # ---- avlu: cakilli toprak zemin, arabalar, otlar
    YD = [F(-.8, 0), F(Lf, 0), dz(247.3, 427.0), W0, W1, dz(221.8, 466.0), dz(205.4, 453.2), dz(198.6, 436.6), dz(214.4, 406.6)]; zemin(YD, 'k_cakil', (.60, .585, .57), h=.9, dy=.03, yon_=d); MEYDAN.append(YD); ZEMIN.append(YD); zemin([F(Lf, -DR + .3), G0 - gd * 2.2, e1, dz(250.0, 418.6), dz(247.3, 427.0), F(Lf, .2)], 'k_cakil', (.60, .585, .57), h=.8, dy=.03, yon_=d); MEYDAN.append([F(Lf, -DR + .3), G0 - gd * 2.2, e1, dz(250.0, 418.6), dz(247.3, 427.0), F(Lf, .2)]); ZEMIN.append(MEYDAN[-1])
    for s in (1.6, 4.4, 7.2, 12.8, 15.6): park(F(s, 7.5), -n if s != 7.2 else n)
    for s in (2.8, 5.6, 14., 19.6, 22.4): park(F(s, 17.4), n if s != 14. else -n, *((5,) if s == 5.6 else (2,) if s == 19.6 else ()))
    for s in (5., 7.9, 13.8): park(F(s, 28.5), d)
    for s, o, b_ in ((1.0, 1.0, 1.5), (3.2, .8, 1.1), (27.6, .7, 1.2), (14.9, .6, .8)): koy('cali', u3(F(s, o), yk(F(s, o))), n, b_); engel_kutu(F(s, o), d, b_, b_ * .8)
    for f, m in ((f1, 12), (f2, 20)):
        for i in range(m): p = f(R.uniform(.03, .95), R.uniform(.03, .85)); koy('cali' if i % 4 == 0 else 'otlar', p, (R.normal(), R.normal()), R.uniform(.7, 1.3), (1, 1, 1) if i % 4 else (1.1, .95, .6))
    for i in range(26): p = F(R.uniform(0, Lf), R.uniform(.25, .8)); koy('otlar', u3(p, yk(p) + .02), (R.normal(), R.normal()), R.uniform(.5, 1.0))
    for i in range(7): kutu(u3(F(13.6 + .10 * i, 1.5 + .16 * i), y + .10 + .05 * (i % 3)), tuple(u3(d * math.cos(.12 * (i - 3)) + n * math.sin(.12 * (i - 3)), .02 * (i % 2))), (R.uniform(3.2, 4.6), .07, .12), (.92, .90, .86), 'ahsap', boyuna=True)                          # yigilmis kalaslar
    engel_kutu(F(14., 2.0), d, 4.6, 1.5); AGAC.append((213.2, 411.4, 0, 1.05)); AGAC.append((206.2, 449.8, 5, .95))
    blok([F(0, 0), F(Lf, 0), F(Lf, -DR), F(0, -DR)], 5.2); engel([M1[0], M1[3], W0], False); engel([W(-1, 5.6), W(LW, 5.6), W(LW, -.5)], False); v0 = D_[rf[bs[4960]:bs[4961]]]; v0 = v0[np.argmin(np.hypot(*(v0 - [248.5, 406.5]).T))]
    yeni_yol('Yıkık Han', [G0 - n * 2.6, G0, F(Lf + 2.7, 2.8), F(20, 12.4), F(10.4, 13.)], 3.0, bag=v0); return dict(y=y, F=F)
HEP['harabe'] = harabe
