# Inceoglu (Budeyri, Elbeyli) Hani: handaki levhanin olcekli plani (foto_han/inceoglu/10), cephe ve avlu fotograflari (foto_han/inceoglu/01-11, foto/inceoglu/01-04)
def kusakli(c, d, n, x0, x1, y0, y1, adim=.36, delik=(), on=.022, renkler=None, faz=0, yanlar=(True, True)):
    """ak-kara tas siralari; delik: (orta x, yarim en, alt, tepe, kemer boyu, tip): goze gelen yer bos kalir"""
    k = max(1, round((y1 - y0) / adim)); h = (y1 - y0) / k; f = lambda x, v, o=on: u3(c + d * x + n * o, v); R_ = renkler or ((*KARA_T, 'bazalt'), (*AK_T, 'pursefa'))
    for i in range(k):
        ya, yb = y0 + i * h, y0 + (i + 1) * h; A = [(x0, x1)]; r = R_[(i + faz) % 2]
        for cx, w, alt, tepe, kb, tip in delik:
            if yb <= alt or ya >= tepe: continue
            t = tepe - kb; ww = w if ya <= t or kb <= 0 else w * _ters((ya - t) / kb, tip); A = [p for l, s in A for p in ((l, min(s, cx - ww)), (max(l, cx + ww), s)) if p[1] - p[0] > .02]
        for l, s in A: dort([f(l, ya), f(s, ya), f(s, yb), f(l, yb)], r[:3], u3(n, 0), r[3])
        for x, q in ((x0, -1), (x1, 1)):
            if yanlar[(q + 1) // 2]: dort([f(x, ya), f(x, yb), f(x, yb, 0), f(x, ya, 0)], r[:3], u3(d, 0) * q, r[3])


def cumba(a, b, s, w, de, y, h, k, pen=(.72, 1.62), alt=.62, etek=.85, renk=(.86, .84, .82), cer=(.62, .64, .68), kat='k_cakil', cati=(.50, .49, .47)):
    """cepheden tasan ahsap cikma: onunde k pencere, alti kavisli, sacagi oyma konsollu. s: a'dan uzaklik, y: doseme kotu"""
    d, n, L = yon(a, b); c = dz(*a[:2]) + d * s; f = lambda x, v, q: u3(c + d * x + n * q, v); w2 = w / 2; g = (w - .24) / k; pn = lambda q, e: ac(q, e, y + alt, pen[1], 'cam', None, de=.12, demir=True, cer=cer, sove=.07, on=.03, renkler=[(.80, .83, .88, 'tahta')])
    cephe(c - d * w2 + n * de, c + d * w2 + n * de, y, y + h, kat, [pn(.12 + g * (i + .5), pen[0]) for i in range(k)], renk); e = min(.56, de - .36)
    for u, v in ((c - d * w2, c - d * w2 + n * de), (c + d * w2 + n * de, c + d * w2)): cephe(u, v, y, y + h, kat, [pn(de / 2, e)] if e > .25 else [], renk)
    T_ = [(de * (1 - math.sin(t)), y - etek * (1 - math.cos(t))) for t in np.linspace(0, math.pi / 2, 7)]
    for (q0, v0), (q1, v1) in zip(T_, T_[1:]):
        dort([f(-w2, v0, q0), f(w2, v0, q0), f(w2, v1, q1), f(-w2, v1, q1)], tuple(.9 * v for v in renk), f(0, y - etek - .4, de + .4) - f(0, (v0 + v1) / 2, (q0 + q1) / 2), kat, metal=.5); [dort([f(x * w2, v0, q0), f(x * w2, v1, q1), f(x * w2, y, 0)], tuple(.85 * v for v in renk), u3(d, 0) * x, kat) for x in (-1, 1)]
    for v, o, kk in ((y - .02, .05, .12), (y + alt - .16, .035, .07), (y + alt + pen[1] + .14, .035, .07), (y + h - .02, .07, .10)): kutu(f(0, v, de / 2), d, (w + 2 * o, kk, de + 2 * o - .02), (.82, .85, .90), 'tahta', boyuna=True)
    m = 2 * k; oy = .30                                       # sacak ve konsollar
    for i in range(m + 1): x = -w2 + w * i / m; [kutu(f(x, y + h - q, de + r), d, (.13, u, z), (.74, .77, .82), 'tahta', G.Y) for q, r, u, z in ((.05, .13, .14, .26), (.17, .09, .12, .18), (.28, .05, .12, .10))]
    for q in (-1, 1):
        for t in (.30, .75): [kutu(f(q * (w2 + r), y + h - p_, de * t), n, (.13, u, z), (.74, .77, .82), 'tahta', G.Y) for p_, r, u, z in ((.05, .13, .14, .26), (.17, .09, .12, .18), (.28, .05, .12, .10))]
    kutu(f(0, y + h + .06, (de + oy) / 2), d, (w + 2 * oy, .10, de + oy), (.78, .81, .86), 'tahta', boyuna=True); A_, B_, C_, D_ = f(-w2 - oy, y + h + .11, de + oy), f(w2 + oy, y + h + .11, de + oy), f(w2 + oy - .2, y + h + .44, 0), f(-w2 - oy + .2, y + h + .44, 0); dort([A_, B_, C_, D_], cati, (0, 1, 0), 'sac', puruz=.8); dort([A_, D_, f(-w2 - oy, y + h + .11, 0)], cati, u3(-d, .3), 'sac'); dort([B_, C_, f(w2 + oy, y + h + .11, 0)], cati, u3(d, .3), 'sac')


def kemer_ara(p, q, ax, en, yt, ys, h1, y0, kat, renk=(1, 1, 1), tip='yuvarlak', on=.13, m=8):
    """revakta ayaktan duvara atlayan enine kemer: ustu tavana kadar dolu"""
    p, q, ax = dz(*p[:2]), dz(*q[:2]), dz(*ax); W = float(np.hypot(*(q - p))); e = (q - p) / W; c = (p + q) / 2; w = W / 2 - on; f = lambda x, v, s: u3(c + e * x + ax * s * en / 2, v); X = [(-w * math.cos(math.pi * i / m), ys + h1 * _yay(math.cos(math.pi * i / m), tip)) for i in range(m + 1)]
    for (x0, v0), (x1, v1) in zip(X, X[1:]): [dort([f(x0, v0, s), f(x1, v1, s), f(x1, yt, s), f(x0, yt, s)], renk, u3(ax * s, 0), kat) for s in (-1, 1)]; dort([f(x0, v0, -1), f(x1, v1, -1), f(x1, v1, 1), f(x0, v0, 1)], renk, f(0, ys - .2, 0) - f(x0, v0, 0), kat)
    for s in (-1, 1): [dort([f(s * w, y0, z), f(s * W / 2, y0, z), f(s * W / 2, yt, z), f(s * w, yt, z)], renk, u3(ax * z, 0), kat) for z in (-1, 1)]; dort([f(s * w, y0, -1), f(s * w, y0, 1), f(s * w, ys, 1), f(s * w, ys, -1)], renk, u3(e * -s, 0), kat)


def sadirvan(c, y, d, a=1.35, b=1.0, h=.82):
    """oval tas sadirvan: ortada iki kucuk canakli ayak (foto inceoglu/01, 04)"""
    d = dz(*d); n = dz(-d[1], d[0]); m = 28; T_ = [2 * math.pi * i / m for i in range(m)]; f = lambda i, r, v, o=0.: u3(c + d * (math.cos(T_[i % m]) * (a * r + o)) + n * (math.sin(T_[i % m]) * (b * r + o)), y + v); R_ = (1.10, 1.06, .98)
    for i in range(m):
        o = u3(dz(math.cos(T_[i] + math.pi / m) * d[0] + math.sin(T_[i] + math.pi / m) * n[0], math.cos(T_[i] + math.pi / m) * d[1] + math.sin(T_[i] + math.pi / m) * n[1]), 0)
        for (r0, o0, v0), (r1, o1, v1), k in (((1, .06, 0), (1, .06, .12), 1), ((1, .06, .12), (1, 0, .18), .9), ((1, 0, .18), (1, 0, h - .16), 1), ((1, 0, h - .16), (1, .07, h - .10), .95), ((1, .07, h - .10), (1, .07, h), 1.05)): dort([f(i, r0, v0, o0), f(i + 1, r0, v0, o0), f(i + 1, r1, v1, o1), f(i, r1, v1, o1)], tuple(k * v for v in R_), o + dz(0, .2, 0), 'pursefa')
        dort([f(i, 1, h, .07), f(i + 1, 1, h, .07), f(i + 1, 1, h, -.16), f(i, 1, h, -.16)], R_, (0, 1, 0), 'mermer'); dort([f(i, 1, h, -.16), f(i + 1, 1, h, -.16), f(i + 1, 1, .15, -.16), f(i, 1, .15, -.16)], tuple(.8 * v for v in R_), -o, 'pursefa'); dort([f(i, 1, h - .22, -.16), f(i + 1, 1, h - .22, -.16), f(0, 0, h - .22)], (.09, .17, .16), (0, 1, 0), DUZ, ozel=CAMLI, puruz=.06)
    tel(u3(c, y + .2), u3(c, y + 1.52), .10, (.80, .77, .70), 10, G.T, .8, 0., r1=.075)
    for v, r in ((1.06, .42), (1.52, .27)): tel(u3(c, y + v - .10), u3(c, y + v), .07, (.80, .77, .70), 14, G.T, .8, 0., r1=r); tel(u3(c, y + v), u3(c, y + v + .05), r, (.82, .79, .72), 14, G.T, .8, 0.); tel(u3(c, y + v + .045), u3(c, y + v + .05), r - .04, (.12, .20, .19), 14, G.T, .1, 0., uc=True)
    engel([f(i, 1, 0, .14)[[0, 2]] for i in range(0, m, 2)], True)
def fici(c, y, r=.29, h=.88, renk=(.06, .20, .55), ag=None):
    """mavi plastik bidon"""
    for v0, v1, r0, r1 in ((0, .06, r * .92, r), (.06, h * .33, r, r), (h * .33, h * .36, r * 1.05, r * 1.05), (h * .36, h * .66, r, r), (h * .66, h * .69, r * 1.05, r * 1.05), (h * .69, h * .94, r, r), (h * .94, h, r, r * .90)): tel(u3(c, y + v0), u3(c, y + v1), r0, renk, 14, ag or G.T, .45, 0., r1=r1, uc=v1 == h)


def inceoglu():
    SIL.append(60417); R = np.random.default_rng(81); K = 'inceoglu'; YK = 'kurkcu'; NE = dz(132.5, 70.2); d = dz(6.8, 49.6) / math.hypot(6.8, 49.6); e = dz(d[1], -d[0]); P = lambda u, v: NE + e * (u - 29.) + d * v; VB = 43.2; O = [P(0, 0), P(0, VB), P(29, VB), P(29, 0)]
    EK.append(dict(t={'building': 'yes', 'building:levels': '2'}, r=[138.37, 113.05, 125.2, 114.85, 126.4, 123.8, 123.2, 124.3, 123.8, 128.5, 141.8, 126.1, 140.9, 119.6, 139.3, 119.8], sehir=1)); KAYDIR.append((391, 104.4, 123.9))      # hanin guneyindeki komsu bina haritadaki gibi kalir; kavsak hanin onune tasmasin
    VC, HW = 40.7, 1.75; p0 = P(0, VC); q0 = kesis(p0, -e, (104.4, 123.9), dz(93.1 - 104.4, 58.8 - 123.9)); NOKTA.append((4862, 0, round(float(q0[0]), 2), round(float(q0[1]), 2))); y = round(yk(P(-1.2, VC)) + .06, 2); UST = y + 10.; y1 = y + 3.25; U0, U1, V0, V1 = 6.6, 20.5, 19.5, 35.
    AV = [P(U0, V1), P(U0, V0), P(U1, V0), P(U1, V1)]; duzle(AV, y); duzle([P(.6, 39.6), P(.6, 41.8), P(5.6, 41.8), P(5.6, 33.4), P(3.2, 33.4), P(3.2, 39.6)], y); RN = (1, 1, 1); CR = (.52, .42, .34)
    # ---- bati cephesi: 12 dukkan, ak-kara tasli kapi, iki cumba, demirli kemerli pencereler, ustte kucuk pencere sirasi
    a, b = O[0], O[1]; yv = lambda v: yk(P(-.6, v)); S = [1.65, 4.75, 7.85, 13.45, 16.5, 19.6, 22.5, 25.4, 28.4, 31.2, 34.0, 36.7]; TK = {0: (13, True), 1: (5, True), 2: (3, True), 3: (13, True), 5: (4, True), 7: (13, True), 10: (3, True), 11: (13, True)}
    KD = [x + z for x, z in zip(*(cephe_dukkan(a, b, S[i:j], UST, [13, 13, 3, 4, 13, 11, 14], np.random.default_rng(83 + i), g=2.35, h=2.5, de=q, on=.95, kapali=0, tek={k - i: v for k, v in TK.items()}) for i, j, q in ((0, 9, 3.0), (9, 12, 2.2))))]      # son ucu gecidin onunde: daha sig
    pc = lambda v, g=.95, q=5.15, h=1.75: ac(v, g, y + q, h, 'cam', 'yuvarlak', .36, de=.34, demir=True, cer=CR); KW = (39.72, 41.68)
    kapi = ac(VC, 3.4, y - .05, 4.65, 'bos', 'yuvarlak', 1.72, de=.75, sove=.92, sk='pursefa', renkler=[(*KARA_T, 'bazalt'), (*AK_T, 'pursefa')], on=.034); kk = [(*KARA_T, 'bazalt'), (*AK_T, 'pursefa')]
    G_ = [kapi] + [ac(v, 1.02, y + 5.75, 1.95, 'cam', 'yuvarlak', .50, de=.36, demir=True, cer=CR, sove=.27, sk='pursefa', renkler=kk, on=.034) for v in KW] + [pc(v, g, q, h) for v, g, q, h in ((1.25, .7, 5.2, 1.5), (3.9, .9, 5.15, 1.7), (11.7, .95, 5.15, 1.75), (15.6, 1.2, 4.95, 1.95), (19.9, .95, 5.15, 1.75), (23.6, .95, 5.15, 1.75), (27.0, .95, 5.15, 1.75), (35.55, .92, 5.15, 1.75), (37.35, .92, 5.15, 1.75))] + [ac(v, .68, y + 8.35, .98, 'cam', None, de=.30, demir=True, cer=CR) for v in np.arange(1.6, 42.6, 2.68)]
    yz = 10.85; G_.append(ac(yz, 1.35, yv(yz) + .06, 2.55, 'kapi', 'yuvarlak', de=.45, cer=(.46, .36, .28), goz_=(1, 3), kanat=2, sove=.30, sk='pursefa', renkler=kk, on=.03))      # sabunhanenin kendi kapisi
    def g(i, dd, nn, LL, aa, bb):
        if i == 0: return G_ + KD[0]
        s_ = bolum(LL, 3.4, 1.2)[0]; ya = max(yk(aa), yk(bb)); return [ac(q, .72, max(y + 8.2, ya + 4.6), 1.05, 'cam', None, de=.3, demir=True, cer=CR) for q in s_] + ([ac(q, .85, y + 5.2, 1.45, 'cam', 'yuvarlak', .30, de=.3, demir=True, cer=CR) for q in s_[::2]] if y + 5.2 > ya + 1.5 else [])
    dis_duvar(O, UST, K, g, RN, silme=[(-.34, .13), (-.18, .22)]); R2 = np.random.default_rng(84)
    for c_, d_, n_, g_, w_, y_, h_, de_, t_, ac_, on_, lv_, u_ in KD[1]: dukkan(c_, d_, n_, g_, w_, y_, h_, de_, t_, R2, ac_, on=on_, tab=lv_, ust=u_)
    n = -e; f = lambda x, v, o=0.: u3(p0 + d * x + n * o, v); dl = [(0, 1.72, y - 1, y + 4.60, 1.72, 'yuvarlak')] + [(v - VC, .52, y + 5.75, y + 7.70, .50, 'yuvarlak') for v in KW]
    kusakli(p0, d, n, -2.62, VB - VC - .02, y - .6, y + 8.12, .363, dl); kutu(f(-.05, y + 8.20, .05), d, (5.3, .17, .16), AK_T, 'pursefa')
    for q in (-1, 1): kutu(f(q * 1.98, y + .30, .10), d, (.52, .74, .22), (1.05, 1.03, .98), 'pursefa'); koy('fener', f(q * 2.2, y + 3.35, .03), n, 1.15); lamba(f(q * 2.2, y + 3.1, .6), 9, 1)
    kutu(f(0, y + 3.24, -.62), d, (3.4, .16, .14), CR, 'ahsap', boyuna=True); [kutu(f(-1.5 + .25 * i, y + 3.9 - .02 * abs(i - 6) ** 1.5, -.62), d, (.035, 1.3 - .035 * abs(i - 6) ** 1.6, .035), (.10, .10, .11), DUZ, G.Y, puruz=.6, metal=.5) for i in range(13)]; [tel(f(-1.6, y + v, -.62), f(1.6, y + v, -.62), .014, (.10, .10, .11), 5) for v in (3.55, 3.85)]
    tabela(f(0, y + 5.36, .06), d, n, 2.9, .38, 23, (.90, .87, .80)); cumba(a, b, 31.5, 5.3, 1.05, y + 4.62, 2.95, 5); cumba(a, b, 8.2, 3.0, .85, y + 4.62, 2.85, 3, pen=(.62, 1.55)); koy('bayrak_g', u3(P(-.88, 8.2), y + 6.6), n, 1.)
    for v0, v1 in ((.3, 9.9), (11.75, 24.0), (24.0, 38.0)): sac_sundurma(P(0, v0), P(0, v1), yv(v0) + 3.52, yv(v1) + 3.52, 2.25, .50, (.40, .17, .16), etek=(.36, .045, .06), adim=2.2)
    for v in (14.5, 38.25): tel(u3(P(-.10, v), yv(v) + .1), u3(P(-.10, v), UST - .25), .06, (.62, .63, .64), 9, G.T, .5, .3)
    q_ = P(-.62, 42.55); fici(q_, yk(q_), .27, .75, (.80, .80, .77)); [tel(u3(q_ + dz(.05 * math.cos(i), .05 * math.sin(i)), yk(q_) + .6), u3(q_ + dz(.24 * math.cos(i * 1.3), .24 * math.sin(i * 1.3)), yk(q_) + 1.75), .013, ((.75, .10, .08), (.70, .56, .36), (.10, .30, .60))[i % 3], 5, metal=0.) for i in range(7)]
    # ---- gecit: kapidan iceri, kuzeye donup avlunun guneybati kosesine (plandaki gibi)
    ys, kb, kn = y + 2.75, 1.75, 1.62; va, vb = VC - HW, VC + HW; ua, ub = 2.6, 6.2; vc, vd = 35.2, 32.55; VO = (vc + vd) / 2; W_ = lambda u, v, *o, y0=y - .3, yt=ys: cephe(u, v, y0, yt, YK, o, RN); kp = lambda s, w=.98: ac(s, w, y + .02, 2.15, 'kapi', 'yuvarlak', de=.24, cer=CR)
    W_(P(.7, va), P(ua, va)); W_(P(ub, vb), P(.7, vb), ac(4.1, 1.1, y + .8, 1.3, 'cam', 'yuvarlak', demir=True, de=.25, cer=CR)); W_(P(ub, va), P(ub, vb), kp(1.75)); W_(P(ua, va), P(ua, vd), ac(1.9, .95, y + .85, 1.35, 'cam', 'yuvarlak', de=.24, demir=True, cer=CR), kp(4.9)); W_(P(ub, vc - .3), P(ub, va), kp(1.0), ac(2.75, 1.0, y + .85, 1.35, 'cam', 'yuvarlak', de=.24, demir=True, cer=CR)); W_(P(ua, vd), P(ub, vd), kp(1.2))
    tonoz(P(.7, va), P(ua, va), P(.7, vb), P(ua, vb), ys, kb, 'yuvarlak', YK, RN); capraz(P(ua, va), P(ub, va), P(ua, vb), P(ub, vb), ys, kb, kn, YK, RN, pay=0., tip='yuvarlak'); alinlik(P(ub, va), P(ub, vb), ys, ys, kb, YK, RN, tip='yuvarlak'); lunet(P(ub, vb), P(ua, vb), ys, kn, 0., YK, RN, False, tip='yuvarlak')
    tonoz(P(ua, va), P(ua, vc), P(ub, va), P(ub, vc), ys, kn, 'yuvarlak', YK, RN); y2, k2, s2 = y + 2.02, 1.1, .95; alinlik(P(ua, vc), P(ub, vc), y - .3, ys, kn, YK, RN, delik=(3.5, y - .05, 3.14, 1.08), de=.02, tip='yuvarlak'); capraz(P(ua, vc), P(ua, vd), P(ub, vc), P(ub, vd), y2, k2, s2, YK, RN, pay=0., tip='yuvarlak'); alinlik(P(ua, vd), P(ub, vd), y2, y2, k2, YK, RN, tip='yuvarlak'); lunet(P(ua, vc), P(ua, vd), y2, s2, 0., YK, RN, False, tip='yuvarlak'); alinlik(P(ub, vd), P(ub, vc), y - .3, y2, s2, YK, RN, delik=(2.3, y - .05, 2.88, .82), de=.05, tip='yuvarlak')      # avluya acilan son goz ustteki galerinin altinda: alcak
    zemin([P(0, va), P(0, vb), P(ub, vb), P(ub, va)], 'bazalt', (1.3, 1.3, 1.3), h=.6, kot=y + .02, yon_=d); zemin([P(ua, vd), P(ua, va), P(ub, va), P(U0, VO + 1.1), P(U0, VO - 1.1), P(ub, vd)], 'bazalt', (1.3, 1.3, 1.3), h=.6, kot=y + .02, yon_=d); ortu([P(0, va), P(0, vb), P(ub, vb), P(ub, va)], y + 3.9); ortu([P(ua, vd), P(ua, va), P(U0, va), P(U0, vd)], y + 3.9)
    LK = [P(2.0, VC), P(4.4, VC), P(4.4, 36.6), P(4.4, 33.9)]
    for q in LK: koy('ampul', u3(q, y + (4.25 if q is not LK[-1] else 3.0)), d); lamba(u3(q, y + (3.5 if q is not LK[-1] else 2.4)), 5.5, 0)
    raf_ = [dict(ad=k, s=s, r=r) for k, s, r in (('kasa', 1., (.8, .6, .45)), ('cuval', .9, (.86, .84, .80)), ('kova', 1.1, (.9, .9, .9)), ('sepet', 1.2, (.8, .65, .45)), ('teneke', 1.1, (.85, .80, .30)), ('cuval', .85, (.55, .33, .20)))]
    for i, (u, v) in enumerate(((5.65, 41.95), (5.1, 42.1), (4.5, 42.15), (3.85, 42.12), (5.85, 41.35), (5.9, 40.0), (5.88, 39.35))): q = raf_[i % 6]; koy(q['ad'], u3(P(u, v), y + .02), (-e if u > 5.5 else -d), q['s'], q['r'])
    engel_kutu(P(4.75, 42.0), e, 2.4, .7)
    # ---- avlu yuzleri: altta demirli kemerli pencereler ve kapilar, ustte dorder kemerli revak, en ustte kucuk kepenkli pencereler
    AK2 = (.90, .90, .88)
    for i in range(4):
        a_, b_ = AV[i], AV[(i + 1) % 4]; d_, n_, L_ = yon(a_, b_); Z, w = bolum(L_, 1.76, .55); G2 = []; bos = {0: (V1 - (vc + vd) / 2, 1.45), 2: (10.0, 1.35)}.get(i)
        for j, s in enumerate(Z):
            if bos and abs(s - bos[0]) < bos[1] + .5: continue
            G2.append(ac(s, .80, y + .95, 1.52, 'cam', 'yuvarlak', de=.22, demir=True, demir_renk=(.72, .72, .70), cer=AK2) if (j + i) % 2 == 0 else ac(s, .88, y + .03, 2.12, 'kapi', 'yuvarlak', de=.26, cer=[(.42, .33, .27), (.80, .76, .62), (.36, .40, .38)][j % 3], goz_=(1, 3)))
        if i == 0: G2.append(ac(V1 - (vc + vd) / 2, 2.25, y - .05, 2.85, 'bos', 'yuvarlak', .82, de=.42, sove=.30))
        if i == 2: G2.append(ac(bos[0], 2.2, y - .05, 3.35, 'kapi', 'yuvarlak', 1.02, de=.70, sove=.30, cer=(.40, .32, .26), kanat=2, goz_=(1, 4)))
        cephe(a_, b_, y - .4, y1, YK, G2, RN, metal=.55); revak(a_, b_, y1, 4.2, 4, YK, 2.4, L_ / 4 - .74, 'yuvarlak', kork=None, arka='kapi', alt=.82, tavan_=DUZ, kiris=False, taban='doseme', cer=(.62, .58, .50), lamb=1, icyuz=True)
        for j in range(5): q = dz(*a_) + d_ * min(max(L_ / 4 * j, .16), L_ - .16); kemer_ara(q - n_ * .5, q - n_ * 2.4, d_, .30, y1 + 4.08, y1 + 2.35, 1.1, y1, YK)
        cephe(a_, b_, y1 + 4.2, UST, YK, [ac(L_ / 4 * (j + .5), .78, y + 8.05, 1.22, 'kepenk' if (j + i) % 2 == 0 else 'cam', None, de=.24, cer=(.34, .27, .22), kanat=2, demir=True) for j in range(4)], RN, metal=.5); kutu(u3(ara(a_, b_, .5) + n_ * .05, y1 + .80), d_, (L_, .13, .16), (1.05, 1.03, 1.0), 'pursefa'); kutu(u3(ara(a_, b_, .5) + n_ * .07, UST - .10), d_, (L_, .18, .20), (1.04, 1.02, .98), 'pursefa')
        for j in (0, 4): q = dz(*a_) + d_ * (.12 if j == 0 else L_ - .12) + n_ * .09; tel(u3(q, y + .08), u3(q, UST - .15), .055, (.66, .67, .68), 8, G.T, .5, .3)
    C = P(13.6, 25.4); sadirvan(C, y + .02, e)
    zemin(AV, 'beton', (.37, .385, .40), h=.6, kot=y + .015, yon_=d); [dort([u3(P(U0, v - .012), y + .021), u3(P(U1, v - .012), y + .021), u3(P(U1, v + .012), y + .021), u3(P(U0, v + .012), y + .021)], (.10, .10, .10), (0, 1, 0), DUZ) for v in np.arange(V0 + 2.6, V1 - 1, 2.6)]; [dort([u3(P(u - .012, V0), y + .021), u3(P(u + .012, V0), y + .021), u3(P(u + .012, V1), y + .021), u3(P(u - .012, V1), y + .021)], (.10, .10, .10), (0, 1, 0), DUZ) for u in np.arange(U0 + 2.8, U1 - 1, 2.8)]
    for u, v, k in ((12.0, 23.7, 1.35), (15.2, 23.9, 1.1), (11.7, 26.9, 1.2), (15.6, 26.6, 1.3), (12.8, 22.9, .9), (14.3, 22.8, .9), (7.2, 20.1, 1.2), (19.9, 34.4, 1.2)): koy('saksi', u3(P(u, v), y + .02), (1, u), k)
    sac_sundurma(P(U0, 25.6), P(U0, 20.2), y + 3.0, y + 3.0, 2.1, .5, (.62, .64, .65), adim=2.2); sac_sundurma(P(U1, 20.0), P(U1, 26.4), y + 3.0, y + 3.0, 2.2, .5, (.62, .64, .65), adim=2.2)
    for i in range(9): fici(P(7.0 + .05 * (i % 2), 31.9 - .62 * i), y + .015, .28, .86, (.05, .17, .50) if i % 4 else (.62, .07, .06))
    engel_kutu(P(7.0, 29.4), d, 5.6, .6)
    for i in range(10): koy('kasa' if i % 3 else 'sandik', u3(P(7.15 + .55 * (i % 3), 21.0 + 1.15 * (i // 3)), y + .02 + (.32 if i > 6 else 0)), e, 1.15, (.78, .60, .42))
    engel_kutu(P(7.7, 22.4), d, 4.0, 1.6)
    for u, v in ((19.0, 21.4), (19.0, 24.2)): koy('masa', u3(P(u, v), y + .02), e, 1.05); [koy('sandalye', u3(P(u + .85 * math.cos(q), v + .85 * math.sin(q)), y + .02), -(e * math.cos(q) + d * math.sin(q))) for q in (.3, 1.9, 3.4, 5.0)]; koy('caytakim', u3(P(u, v), y + .78), e); engel_kutu(P(u, v), e, 1.6, 1.5)
    koy('elarabasi', u3(P(9.6, 32.6), y + .02), e - d * .4); lamba(u3(P(13.5, 34.2), y + 3.4), 11, 1); lamba(u3(P(13.5, 20.3), y + 3.4), 11, 1); [koy('fener', u3(P(13.5, v), y + 3.6), d * s, 1.2) for v, s in ((34.97, -1), (19.53, 1))]
    # ---- cati
    r = KIREMIT[1]; kirma([P(0, 19.5), P(29, 19.5), P(29, 0), P(0, 0)], UST, .28, .34, r, sac=(.95, .92, .88)); [kirma(q, UST, .36, .34, r, sac=(.95, .92, .88), gizli=h_) for q, h_ in (([P(0, 13), P(0, VB), P(U0, VB), P(U0, 13)], (3,)), ([P(U1, 13), P(U1, VB), P(29, VB), P(29, 13)], (3,)), ([P(0, VB), P(29, VB), P(29, V1), P(0, V1)], (1, 3)))]
    blok([P(0, 0), P(0, va), P(ua, va), P(ua, vd), P(U0, vd), P(U0, V0), P(29, V0), P(29, 0)], UST - y); blok([P(U1, V0), P(U1, V1), P(ub, V1), P(ub, vb), P(0, vb), P(0, VB), P(29, VB), P(29, V0)], UST - y); MEYDAN.append(AV)
    yeni_yol('Büdeyri Hanı', [P(-1.7, VC), P(4.3, VC), P(4.4, VO), P(8.4, VO), P(10.6, 30.4), P(13.4, 29.4)], 3.0, bag=q0); BIL_ = dict(y=y, P=P); return BIL_
HEP['inceoglu'] = inceoglu
