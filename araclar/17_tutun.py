# Tutun Hani (foto/tutun, foto_han/tutun) ve Pursefa Hani (foto/pursefa, foto_han/pursefa)
def dukkanlar(I, R): [dukkan(c, d, n, g, w, y, h, de, t, R, acik, on=on, tab=lev, ust=ust) for c, d, n, g, w, y, h, de, t, acik, on, lev, ust in I]
def avlu_duvar(a, b, y, y1, kat, adim, renk, R, atla=(), sus=(), kap=(1.05, 2.25), pen=(.95, 1.5), cer=KOYU, alt=.4, faz=0, **o):
    """avluya bakan tek katli yuz: sirayla kapi ve pencere; sus: aralara asilacaklar"""
    d, n, L = yon(a, b); S, w = bolum(L, adim, .6); O = []
    for i, s in enumerate(S):
        if any(u < s < v for u, v in atla): continue
        O.append(ac(s, kap[0], y + .02, kap[1], 'kapi', 'basik', cer=cer, de=.28, sove=.0, goz_=(1, 3)) if (i + faz) % 2 else ac(s, pen[0], y + .85, pen[1], 'cam', 'basik', cer=cer, de=.28, demir=True))
        if sus and w > 2. and s + w / 2 < L - .5 and not any(u < s + w / 2 < v for u, v in atla):
            c = dz(*a[:2]) + d * (s + w / 2) + n * .04; k = sus[int(R.integers(len(sus)))]
            if k in ('kilim_a', 'kilim_b'): koy(k, u3(c, y + 2.35), n, (.72, .92, 1.))
            elif k == 'tepsi': koy('tepsi', u3(c, y + 2.1), n, .34, BK[int(R.integers(4))])
            elif k == 'fener': koy('fener', u3(c, y + 2.55), n, 1.); lamba(u3(c + n * .5, y + 2.35), 7, 1)
            elif k == 'dizi': koy('dizi_biber', u3(c, y + 2.6), n, .9)
    cephe(a, b, y - alt, y1, kat, O + o.get('ek', []), renk)


def tutun():
    SIL.append(10023); R = np.random.default_rng(41); O4 = [dz(*p) for p in ((367.3, 479.3), (326.6, 461.0), (316.2, 498.2), (355.4, 512.7))]; P = [dz(*p) for p in ((367.3, 479.3), (326.6, 461.0), (322.3, 479.1), (316.2, 498.2), (355.4, 512.7), (363.5, 490.9))]; K = 'pursefa'; RN = (1.04, 1.03, 1.02)
    d, n, L = yon(P[3], P[4]); s = 20.1; p0 = P[3] + d * s; y, UST = tutun_kot(); I4 = [dz(*p) for p in kaydir(np.array(O4), -8.9)]; di, ni, Li = yon(I4[3], I4[2]); t = (p0 - I4[3]) @ di; p1 = I4[3] + di * t; duzle(I4, y); duzle([p0 - d * 2, p0 + d * 2, p1 - di * 2, p1 + di * 2], y)
    BAH_ = [3, 3, 4, 0, 8, 11, 13]; I = []
    def g(i, dd, nn, LL, a, b):
        if i == 3:
            S = [q for k in range(9) for q in (s - 3.62 - 3.12 * k, s + 3.62 + 3.12 * k) if 1.7 < q < LL - 1.5]; O, J_ = cephe_dukkan(a, b, S, UST, BAH_, R, g=2.45, h=2.55, on=.85, tek={0: (3, False)}); I.extend(J_); return O + [ac(s, 3.0, y - .05, 4.0, 'bos', 'sivri', 1.75, de=.8, sove=.46, renkler=[(1.6, 1.6, 1.65, 'bazalt'), (1.05, 1.03, 1.0, 'pursefa')], on=.03)] + [ac(S[0], 1.9, yk(a + dd * S[0]) + 2.92, 1.25, 'cam', 'sivri', demir=True, demir_ara=.15, de=.22, sove=.16)]
        if i == 1 or i == 2: S = np.arange(1.9, LL - 1.4, 3.12); O, J_ = cephe_dukkan(a, b, S, UST, [0, 0, 5, 8, 9, 10], R, g=2.45, h=2.5, on=.85); I.extend(J_); return O
        if i in (4, 5): S = np.arange(1.9, LL - 1.4, 3.12); O, J_ = cephe_dukkan(a, b, S, UST, [3, 6, 14, 0, 9], R, g=2.45, h=2.5, on=.8); I.extend(J_); return O
        return [ac(q, .7, max(yk(a + dd * q) + .9, y + 3.2), .8, 'cam', 'basik', demir=True) for q in bolum(LL, 4.2)[0]]
    dis_duvar(P, UST, K, g, RN); dukkanlar(I, R); f = lambda x, v, o=0.: u3(p0 + d * x + n * o, v)
    ex, ey = kemer_egri(3.0, 1.75, 'sivri', 17); al = 2.62; w_ = float(np.interp(al - 3.95, ey[:9], np.abs(ex[:9]))); T_ = [(-w_, al)] + [(x, 3.95 + v) for x, v in zip(ex, ey) if 3.95 + v > al] + [(w_, al)]
    dort([f(x * .995, y + v, -.27) for x, v in T_], (.93, .56, .40), u3(n, 0), 'dovme', puruz=.35, metal=.9); tabela(f(0, y + 2.98, -.24), d, n, 2.15, .50, 19, (.95, .56, .38)); kutu(f(0, y + 2.60, -.30), d, (2.96, .12, .20), KOYU, 'ahsap', boyuna=True); [pano(f(q * 1.32, y, -.75), (-n * q)[:2] * -1 if q > 0 else n * -1, d * -q, 1.35, 2.75, KOYU, (2, 4)) for q in (-1, 1)]
    for q in (-1, 1): koy('fener', f(q * 2.35, y + 3.0), n, 1.1); lamba(f(q * 2.35, y + 2.8, .5), 9, 1)
    gecit(p0 - n * .75, d, 1.7, p1, di, 1.7, y, 2.35, 1.35, K, tip='sivri', gz0=[ac(3.2, 1., .02, 2.2, 'kapi', 'yuvarlak', de=.2, cer=KOYU)], gz1=[ac(3.4, 1.4, .8, 1.35, 'nis', 'yuvarlak', de=.35)], renk=RN, lamb=2); arka_alin(p0 - n * .802, d, -n, y, 1.7, 2.35, 1.35, 'sivri', 3.0, 2.2, 1.75, 'sivri', K, RN); arka_alin(p1 - ni * .502, di, -ni, y, 1.7, 2.35, 1.35, 'sivri', 3.1, 2.2, 1.5, 'sivri', K, RN)
    # avlu yuzleri
    for i in range(4):
        a, b = I4[(i + 1) % 4], I4[i]; ek = []; atl = ()
        if i == 2: a, b = I4[3], I4[2]; ek = [ac(t, 3.1, y - .05, 3.75, 'bos', 'sivri', 1.5, de=.5, sove=.34, renkler=[(1.6, 1.6, 1.65, 'bazalt'), (1.05, 1.03, 1.0, 'pursefa')])]; atl = ((t - 2.4, t + 2.4),)
        avlu_duvar(a, b, y, UST, K, 2.55, RN, R, atl, ('kilim_a', 'kilim_b', 'tepsi', 'fener', 'dizi', 'fener'), ek=ek, faz=i % 2)
    avlulu_cati(O4, I4, UST, .36, 1.35, KIREMIT[2], payanda=2.6)
    # doseme: koyu karo, beyaz tas seritler; ortada parmaklikli sedirler ve kara cadir
    zemin(I4, 'doseme', (.92, .96, 1.04), kot=y + .015, h=.8, yon_=d); seritler(I4, d, 2.15, .46, y + .021, 'mermer', (1.0, .98, .93), ilk=.9); c = sum(I4) / 4; e = dz(-d[1], d[0]); W, Lz = 8.2, 5.4; q4 = [c + d * (W / 2 * i) + e * (Lz / 2 * j) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; cadir(c, d, W + 2.6, Lz + 2.6, y + 2.95, y + 4.75)
    for i, (a, b) in enumerate(zip(q4, q4[1:] + q4[:1])):
        dd, nn, LL = yon(a, b); m = 0.
        for u, v in (((0, LL),) if i != 0 else ((0, LL / 2 - .7), (LL / 2 + .7, LL))): korkuluk(a + dd * u, a + dd * v, y, 'ahsap', (.95, .62, .42), .85); kutu(u3(a + dd * (u + v) / 2, y + .22), dd, (v - u, .44, .05), (.95, .62, .42), 'ahsap', boyuna=True)
    dort([u3(p, y + .16) for p in q4], (1.1, 1.05, 1.05), (0, 1, 0), 'kilim1'); engel(q4, True)
    for i in range(3):
        for j in (-1, 1): p = c + d * (i - 1) * 2.6 + e * j * 1.55; koy('masa', u3(p, y + .16), e, (1.3, .75, 1.3)); koy('sedir', u3(p + e * j * .72, y + .16), e * -j, (1.3, .75, .9))
    def masa4(p, yo, iki=True):
        koy('yemekmasa', u3(p, y + .02), yo); o = dz(-yo[1], yo[0])
        for i in (-1, 1):
            for j in (-1, 1): koy('sandalye', u3(p + o * i * .32 + yo * j * (.62 + R.uniform(0, .12)), y + .02), yo * -j + o * R.normal(0, .08), 1.)
    for i in range(4):
        for j in (-1, 1): masa4(c + d * (i - 1.5) * 2.35 + e * j * (Lz / 2 + 1.25), e)
    for j in (-1, 1): engel_kutu(c + e * j * (Lz / 2 + 1.25), d, 9.0, 1.9); masa4(c + d * j * (W / 2 + 1.3), d); engel_kutu(c + d * j * (W / 2 + 1.3), d, 1.9, 1.5)
    for i in range(4):
        a, b = I4[(i + 1) % 4], I4[i]; dd, nn, LL = yon(a, b)
        for q in np.arange(2.2, LL - 2., 3.3):
            if i == 2 and abs((LL - q) - (Li - t)) < 0: continue
            p = a + dd * q + nn * .55
            if np.hypot(*(p - p1)) < 3.6: continue
            koy('sedir', u3(p, y + .02), nn, (1.15, 1, 1)); koy('yemekmasa', u3(p + nn * .85, y + .02), nn, (1., 1., .9)); [koy('sandalye', u3(p + nn * 1.6 + dd * k * .34, y + .02), nn * -1, 1.) for k in (-1, 1)]; engel_kutu(p + nn * .65, dd, 1.9, 2.3)
        for q in np.arange(1.5, LL, 5.2): p = a + dd * q + nn * .75; koy('vantilator', u3(p + nn * .1, UST - .55), nn, .9)
    for q, w_ in ((0, .9), (1, .9), (3, .9)): p = I4[q] + (c - I4[q]) / np.hypot(*(c - I4[q])) * 1.2; koy('gugum', u3(p, y + .02), (1, 0), 3.0, KARARMIS); koy('saksi', u3(p + d * .8, y + .02), (1, 0), 1.2)
    a0, b0 = p0 - d * 1.7, p0 + d * 1.7; q0, q1 = p1 - di * 1.7, p1 + di * 1.7                      # a0: bati yani
    if (q0 - p1) @ d > 0: q0, q1 = q1, q0
    blok([P[3], a0, q0, I4[2], I4[1], I4[0], P[0], P[1], P[2]], 5.2); blok([b0, P[4], P[5], P[0], I4[0], I4[3], q1], 5.2); MEYDAN.append(I4); yeni_yol('Tütün Hanı', [(335, 507.3), p0, p1, p1 + ni * 2.], 2.8); return dict(p0=p0, y=y, c=c, I=I4, d=d)
HEP['tutun'] = tutun


def pursefa():
    SIL.extend([51797, 99086, 53895]); R = np.random.default_rng(51); K = 'pursefa'; W0, E0, NE, NW = dz(397.3, 546.1), dz(421.2, 553.8), dz(430.8, 523.9), dz(402.8, 528.9); d, n, L = yon(W0, E0); s = 15.6; p0 = W0 + d * s; y = round(min(yk(p0 + n * .8), yk(W0 + d * 13 + n * .8)) + .03, 2); aSW, aSE, aNE, aNW = dz(402.8, 528.9), dz(417.3, 533.5), dz(421.5, 521.1), dz(406.9, 516.3); AV = [aSW, aSE, aNE, aNW]; duzle(AV, y); duzle([p0 - d * 2.4 - dz(-d[1], d[0]) * 0, p0 + d * 2.4, aSW + yon(aSW, aSE)[0] * 14.5, aSW + yon(aSW, aSE)[0] * 9.7], y)
    KZ = [dz(423.9, 511.1), dz(423.0, 498.0), dz(409.0, 496.0), dz(406.8, 513.4)]; UST = y + 10.3; ka, kb_ = y + 3.85, y + 7.1; TASI = (1.0, .99, .97); SER = [(1.65, 1.65, 1.7, 'bazalt'), (1.05, 1.03, 1.0, 'pursefa')]
    pen = lambda q, v, g=.95, h=1.75, **o: ac(q, g, v, h, 'cam', 'yuvarlak', de=.30, demir=True, sove=.17, cer=(.55, .42, .33), **o); I = []
    def gg(i, dd, nn, LL, a, b):
        if i == 0:
            S = [2.1, 5.1, 8.1, 11.1, 20.6, 23.3]; O, J_ = cephe_dukkan(a, b, S, UST, [4, 11, 3, 8, 14, 7], R, g=2.45, h=2.6, on=.85, kapali=.05); I.extend(J_); q = [2.2, 5.9, 9.6, 13.3, 17.9, 21.6]; return O + [ac(s, 3.4, y - .05, 4.65, 'bos', 'sivri', 2.05, de=.9, sove=.95, renkler=SER, on=.035)] + [pen(v, ka + (1.5 if abs(v - s) < 2.6 else .75), h=1.75 if abs(v - s) > 2.6 else 1.2) for v in q] + [pen(v, kb_ + .55) for v in q]
        return [pen(v, max(ka + .8, yk(a + dd * v) + 1.3)) for v in bolum(LL, 3.6)[0] if yk(a + dd * v) + 1.3 < kb_ - 1.8] + [pen(v, kb_ + .55) for v in bolum(LL, 3.6)[0]]
    P = [W0, E0, NE, aNE, KZ[0], KZ[1], KZ[2], KZ[3], aNW, aSW]; dis_duvar(P, UST, K, gg, TASI, silme=[(-.40, .12), (-6.75, .07)]); dukkanlar(I, R); f = lambda x, v, o=0.: u3(p0 + d * x + n * o, v)
    # kapi: yelpaze kemerden yatay koyu-acik kusaklara gecis (foto pursefa/01), demir ayna, kitabe
    for k in range(13):
        v = y + .02 + k * .40; r = SER[k % 2]
        for q in (-1, 1):
            xi = 2.70 if v < y + 2.6 else 2.70 + (v - y - 2.6) * .0; x0, x1 = sorted((q * xi, q * 4.0))
            if v > y + 2.55: dx = max(0., 2.05 ** 2 - (v + .2 - y - 2.55) ** 2); x0, x1 = sorted((q * max(1.02 * (math.sqrt(dx) * .86 + 1.0), .9), q * 4.0))
            kutu(u3(p0 + d * (x0 + x1) / 2 + n * .006, v + .20), d, (x1 - x0, .40, .035), r[:3], r[3])
    kutu(f(0, y + 5.35, .04), d, (1.7, .55, .08), AK_T, 'mermer'); tabela(f(0, y + 5.35, .10), d, n, 1.5, .42, 20, (.90, .86, .80)); kutu(f(0, y + 2.75, -.45), d, (3.4, .14, .14), KOYU, 'ahsap', boyuna=True)
    for i in range(1, 12): a_ = math.pi * i / 12; tel(f(0, y + 2.85, -.45), f(1.62 * math.cos(a_), y + 2.85 + 1.62 * math.sin(a_), -.45), .013, (.10, .10, .11), 4)
    for r_ in (.55, 1.05, 1.5): egri([f(r_ * math.cos(v), y + 2.85 + r_ * math.sin(v), -.45) for v in np.linspace(0, math.pi, 13)], .012, (.10, .10, .11), 4)
    [pano(f(q * 1.62, y, -.95), n * -q if q > 0 else n, d * -q, 1.55, 2.68, KOYU, (2, 4)) for q in (-1, 1)]; [koy('fener', f(q * 4.3, y + 3.1), n, 1.2) for q in (-1, 1)]; [lamba(f(q * 4.3, y + 2.9, .5), 11, 1) for q in (-1, 1)]
    # kapinin solundaki dukkanlarin kiremitli sundurmasi
    for u, v in ((.3, s - 4.15), (s + 4.15, L - .2)): a, b = W0 + d * u, W0 + d * v; Q = [u3(a + n * .02, y + 3.62), u3(b + n * .02, y + 3.62), u3(b + n * 1.5, y + 3.05), u3(a + n * 1.5, y + 3.05)]; kiremit(Q, (0, 1, 0), d, KIREMIT[1]); dort([q - dz(0, .09, 0) for q in Q], (.86, .66, .5), (0, -1, 0), 'lambri'); dort([Q[2], Q[3], Q[3] - dz(0, .12, 0), Q[2] - dz(0, .12, 0)], (.86, .66, .5), u3(n, 0), 'ahsap'); tel(Q[3] + u3(n * .07, -.04), Q[2] + u3(n * .07, -.04), .06, (.40, .41, .42), 8, G.T, .45, .4); m = max(1, round((v - u) / 2.9)); [kutu(u3(a + d * (v - u) * i / m + n * .72, y + 2.98), tuple(u3(n, 0) * .80 + dz(0, .60, 0)), (1.55, .08, .08), (.86, .66, .5), 'ahsap', G.Y, Y=tuple(u3(n, 0) * -.6 + dz(0, .8, 0)), boyuna=True) for i in range(m + 1)]
    # besik tonozlu salon, avluya sivri kemerle acilir
    da, na, La = yon(aSW, aSE); ta = 12.1; p1 = aSW + da * ta; dn = -(p1 - p0) / np.hypot(*(p1 - p0)); gz = [ac(q, 1.05, .02, 2.3, 'kapi', 'yuvarlak', de=.24, cer=KAH, sove=.18) if i % 2 else ac(q, 1.5, .75, 1.6, 'cam', 'yuvarlak', de=.24, cer=KAH, sove=.18) for i, q in enumerate((2.6, 5.8, 9.0, 12.2, 14.8))]; a0, b0, b1, a1 = gecit(p0 - n * .9, d, 2.35, p1, da, 2.35, y, 2.75, 2.05, K, gz0=gz, gz1=gz, renk=TASI, doseme_='mermer', drenk=(1, .98, .94), kaburga=(.2, .4, .6, .8), lamb=5, guc=4.6); arka_alin(p0 - n * .902, d, -n, y, 2.35, 2.75, 2.05, 'yuvarlak', 3.4, 2.55, 2.05, 'sivri', K, TASI); arka_alin(p1 + na * .602, da, na, y, 2.35, 2.75, 2.05, 'yuvarlak', 4.5, 2.3, 2.3, 'sivri', K, TASI)
    for q in (.30, .55, .80): p = p0 + (p1 - p0) * q; w_ = dz(-dn[1], dn[0]); [koy('sedir', u3(p + w_ * j * 1.95, y + .02), w_ * -j, .95) for j in (-1, 1)]
    # avlu: guney yuzu, dogu revaki, kuzey camli kemerler, bati
    duz_ = lambda q, v, g=.95, h=1.6: ac(q, g, v, h, 'cam', 'yuvarlak', de=.28, sove=.16, demir=True, cer=(.55, .42, .33)); cephe(aSE, aSW, y - .4, UST, K, [ac(La - ta, 4.5, y - .05, 4.65, 'bos', 'sivri', 2.3, de=.6, sove=.40, renkler=[(1.04, 1.02, 1.0)])] + [duz_(La - q, v) for q in np.arange(1.2, 9.4, 1.72) for v in (y + 1.0, ka + .75, kb_ + .55)] + [duz_(La - q, kb_ + .55) for q in (11.4, 13.0)], TASI)
    KR = (.80, .56, .42)
    for v, h, kr in ((y, 3.85, None), (ka, 3.25, 'demir')): revak(aNE, aSE, v + .02, h, 3, K, 2.6, 3.35, 'sivri', arka='kapi', renk=TASI, cam=True, sove=.22, renkler=[(1.04, 1.02, 1.0)], cer=KR); v > y and [korkuluk(ara(aNE, aSE, i / 3) + d * 0, ara(aNE, aSE, (i + 1) / 3), v + .02, 'demir') for i in range(3)]
    cephe(aNE, aSE, kb_, UST, K, [duz_(q, kb_ + .55, 1.05) for q in (1.5, 3.4, 5.6, 7.5, 9.7, 11.6)], TASI)
    for v, h in ((y, 3.85), (ka, 3.25)): revak(aNW, aNE, v + .02, h, 4, K, 2.6, 2.95, 'yuvarlak', renk=TASI, cam=True, sove=.22, renkler=[(1.04, 1.02, 1.0)], cer=KR)
    korkuluk(aNW + da * .2 - dz(*na) * -.25, aNE - da * .2 - dz(*na) * -.25, ka + .05, 'demir'); cephe(aNW, aNE, kb_, UST, K, [duz_(q, kb_ + .55, 1.05) for q in (1.9, 5.7, 9.5, 13.3)], TASI)
    LW = np.hypot(*(aSW - aNW)); cephe(aSW, aNW, y - .4, UST, K, [ac(LW * .5, 1.35, y + .75, 2.5, 'kapi', 'yuvarlak', cer=KAH, sove=.28, renkler=SER, de=.45)] + [duz_(q, y + 1.) for q in (1.8, 4., LW - 4., LW - 1.8)] + [duz_(q, v) for q in (1.8, 4.6, LW - 4.6, LW - 1.8) for v in (ka + .75, kb_ + .55)], TASI); dw, nw, _ = yon(aSW, aNW); [kutu(u3(aSW + dw * LW * .5 + nw * (.30 + .28 * i), y + .09 + .19 * (3 - i) / 1.), dw, (1.9 + .5 * i, .20 + .38 * (3 - i), .28), (1.0, .98, .94), 'mermer') for i in range(4)]
    # catilar
    kirma([W0, E0, aSE + (E0 - W0) / L * 5.0, aSW - (E0 - W0) / L * .5], UST, .40, .6, KIREMIT[1]); kirma([E0, NE, aNE + (aNE - aSE) / 13.1 * .1, dz(411.3, 550.6)], UST, .40, .6, KIREMIT[1]); kirma([dz(423.6, 512.), KZ[1], KZ[2], aNW], UST, .40, .6, KIREMIT[1]); dort([u3(p, UST - .05) for p in (aNW, aNE, KZ[0], dz(419.7, 512.0), KZ[3])], (.62, .60, .57), (0, 1, 0), 'k_cakil')
    # avlu dosemesi: krem mermer, siyah-pembe-siyah kusak; ortada sekiz kose havuz, zincirli babalar
    zemin(AV, 'mermer', (1.0, .97, .90), kot=y + .015, h=.8, yon_=da); c = sum(AV) / 4 + dz(-.6, 0)
    for o, w_, r, kt_ in ((1.1, .16, (.95, .95, 1.), 'bazalt'), (1.32, .34, (1.0, .74, .66), 'mermer'), (1.72, .16, (.95, .95, 1.), 'bazalt')):
        A, B = kaydir(np.array(AV), o), kaydir(np.array(AV), o + w_)
        A, B = (A, B) if alan2(AV) > 0 else (kaydir(np.array(AV), -o), kaydir(np.array(AV), -o - w_)); [dort([u3(A[i], y + .021), u3(A[(i + 1) % 4], y + .021), u3(B[(i + 1) % 4], y + .021), u3(B[i], y + .021)], r, (0, 1, 0), kt_) for i in range(4)]
    havuz_p(c, y, 1.5, da); koy('saksi', u3(aNW + (c - aNW) * .13, y + .02), da, 1.5); koy('saksi', u3(aNE + (c - aNE) * .13, y + .02), da, 1.5); koy('saksi', u3(aSW + (c - aSW) * .13, y + .02), da, 1.4)
    for i, (u, v) in enumerate(((.80, .25), (.84, .72), (.18, .22), (.16, .80))): p = ara(ara(aSW, aSE, u), ara(aNW, aNE, u), v); koy('masa', u3(p, y + .02), da, (1.2, 1.1, 1.2)); [koy('tabure', u3(p + dz(math.cos(q), math.sin(q)) * .62, y + .02), (math.cos(q), math.sin(q)), 1.) for q in (.3, 1.9, 3.5, 5.1)]; engel_kutu(p, da, 1.3, 1.3)
    A_ = [W0, a0, a1, aSW, aNW, KZ[3], KZ[2], KZ[1], KZ[0], NE, aNE]; blok([W0, a0, a1, aSW], 10.3); blok([b0, E0, NE, aNE, aSE, b1], 10.3); blok([aNW, aNE, KZ[0], KZ[1], KZ[2], KZ[3]], 10.3); EK_duvar(aSW, aNW); MEYDAN.append(AV); yeni_yol('Pürsefa Hanı', [(409.5, 555.2), p0, p1, p1 + (c - p1) * .4], 4.0); return dict(p0=p0, y=y, c=c, n=n)
def EK_duvar(a, b): d, n, L = yon(a, b); blok([a, b, b - n * .5, a - n * .5], 6.)
def havuz_p(c, y, r, d, kose=8, fiskiye=True, zincir=True):
    """tas havuz: kenarinda oturma tasi, icinde su, cevresinde zincirli babalar"""
    a = np.arange(kose) * 2 * math.pi / kose + math.pi / kose + math.atan2(d[1], d[0]); q = lambda r_, i, v: u3(c + dz(math.cos(a[i % kose]), math.sin(a[i % kose])) * r_, v)
    for i in range(kose):
        m = u3(dz(math.cos((a[i] + a[i] + 2 * math.pi / kose) / 2), math.sin((a[i] + a[i] + 2 * math.pi / kose) / 2)), 0); R_ = (1.05, 1.02, .96); dort([q(r, i, y), q(r, i + 1, y), q(r, i + 1, y + .50), q(r, i, y + .50)], R_, m, 'pursefa'); dort([q(r + .08, i, y + .58), q(r + .08, i + 1, y + .58), q(r - .28, i + 1, y + .58), q(r - .28, i, y + .58)], R_, (0, 1, 0), 'mermer'); dort([q(r + .08, i, y + .58), q(r + .08, i + 1, y + .58), q(r + .08, i + 1, y + .48), q(r + .08, i, y + .48)], R_, m, 'mermer'); dort([q(r - .28, i, y + .58), q(r - .28, i + 1, y + .58), q(r - .28, i + 1, y + .2), q(r - .28, i, y + .2)], R_, -m, 'pursefa'); dort([q(0, i, y + .42), q(r - .28, i, y + .42), q(r - .28, i + 1, y + .42)], (.10, .22, .22), (0, 1, 0), DUZ, ozel=CAMLI, puruz=.05)
        if zincir: p, w = q(r + .75, i, y), q(r + .75, i + 1, y); kutu(p + dz(0, .30, 0), (1, 0), (.14, .60, .14), AK_T, 'pursefa', G.Y); egri([p + (w - p) * t + dz(0, .52 - .16 * math.sin(math.pi * t), 0) for t in np.linspace(0, 1, 6)], .012, (.16, .16, .17), 4)
    if fiskiye: kutu(u3(c, y + .55), (1, 0), (.34, .5, .34), AK_T, 'mermer'); kutu(u3(c, y + .84), (1, 0), (.75, .10, .75), AK_T, 'mermer')
    engel([q(r + .12, i, y)[[0, 2]] for i in range(kose)], True)
HEP['pursefa'] = pursefa
