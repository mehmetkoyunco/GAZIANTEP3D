# Zincirli Bedesten (1718): L bicimli, sivri tonozlu carsi; icinden bisikletle gecilir (foto/bedesten/03; dis yuz ve sokak: foto_han/bedesten/01, 02)
def rozet(c, d, n, r=.10):                                  # demir kapilarda dort yaprakli susleme
    D3, N3 = u3(d, 0), u3(n, 0)
    for a in range(4): t = a * math.pi / 2 + math.pi / 4; o = c + (D3 * math.cos(t) + dz(0, math.sin(t), 0)) * r * .8; egri([o + (D3 * math.cos(q) + dz(0, math.sin(q), 0)) * r * .62 for q in np.linspace(0, 2 * math.pi, 9)], .009, (.12, .12, .13), 4)
def dis_dukkan(a, b, top, R, tur, atla=(), adim=3.3, de=2.0, kapali=.5, pen=True, kat='kurkcu', renk=(1, 1, 1), ek=(), alt=.9):
    """dis yuz: demir kepenkli ve acik kucuk dukkanlar, ustte havalandirma pencereleri"""
    d, n, L = yon(a, b); S = [s for s in bolum(L, adim, .5)[0] if not any(u < s < v for u, v in atla)]; ac_ = [s for s in S if R.random() > kapali]; O, J = cephe_dukkan(a, b, ac_, top, tur, R, g=2.4, h=2.45, de=de, on=.7, kapali=.05); O = list(O) + list(ek); y0 = min(yk(ara(a, b, t)) for t in np.linspace(0, 1, 6)) - alt
    for s in S:
        c = dz(*a[:2]) + d * s; y = max(yk(c + d * x + n * .3) for x in (-1.1, 0, 1.1)) + .05
        if s in ac_ or y + 3. > top: continue
        O.append(ac(s, 2.2, y, 2.45, 'kepenk', None, de=.20, cer=[(.30, .31, .33), (.24, .25, .27), (.36, .33, .30), (.22, .30, .32)][int(R.integers(4))], goz_=(1, 2), kanat=2)); [rozet(u3(c + d * x - n * .10, y + 1.78), d, n) for x in (-.55, .55)]
        if R.random() < .5: sundurma(c, d, n, 2.5, y + 2.85, 1.15, .35, [(.40, .40, .42), (.30, .34, .40), (.52, .48, .40)][int(R.integers(3))], etek=.22)
        for i in range(int(R.integers(0, 3))): p = c + d * R.uniform(-1., 1.) + n * R.uniform(.35, .6); koy(['kasa', 'oklavalar', 'tabure', 'kazan'][int(R.integers(4))], u3(p, yk(p) + .02), n + d * R.normal(0, .5), 1.)
    if pen: O += [ac(s, .5, top - 1.05, .5, 'cam', None, de=.22, demir=True) for s in bolum(L, 6.5)[0] if top - 1.05 > yk(dz(*a[:2]) + d * s) + 3.45]
    cephe(a, b, y0, top, kat, O, renk); dukkanlar(J, R)


def bedesten():
    SIL.append(10014); R = np.random.default_rng(71); K = 'kurkcu'; TS = (1.03, 1.02, .97); hw, US, H1, H2 = 3.3, 3.25, 3.3, 2.2; P = [dz(*p) for p in ((151.2, 352.2), (196.3, 396.1), (180.9, 421.5), (197.4, 436.3), (219.7, 394.5), (190.4, 366.6), (164.8, 341.4))]; A, B = dz(158.0, 346.8), dz(208.1, 395.6); C = dz(189.15, 428.9); d1, n1, L1 = yon(A, B); d2, n2, L2 = yon(B, C); kose = lambda i, j: B + np.linalg.solve(np.array([n1, n2]), dz(i * hw, j * hw)); KNW, KNE, KSE, KSW = kose(-1, 1), kose(-1, -1), kose(1, -1), kose(1, 1)
    yA, yB, yC = 3.95, 2.30, .22; F1 = lambda s: yA + (yB - yA) * min(max(s / (L1 - 4.2), -.12), 1.); F2 = lambda t: yB + (yC - yB) * min(max((t - 3.4) / (L2 - 3.4), 0.), 1.12)
    def taban(x, z):
        p = dz(x, z); s, o, t, q = (p - A) @ d1, (p - A) @ n1, (p - B) @ d2, (p - B) @ n2
        return F2(t) if t > 3.4 and abs(q) < 9.5 else F1(s) + (max(0., -o - 3.4) * .11 if s > L1 - 9 else 0.)
    e2 = yon(P[2], P[3])[0]; m2 = -yon(P[2], P[3])[1]; aN, aS = A + d1 * 1.3 - n1 * hw, A + d1 * 1.3 + n1 * hw; cW, cE = kesis(KSW, d2, P[2] + m2 * 1.3, e2), kesis(KSE, d2, P[2] + m2 * 1.3, e2)
    for q in ([aN, KNW, KSW, aS], [KNW, KNE, KSE, KSW], [KSW, KSE, cE, cW]): duzle(q, taban)
    M1, M2 = 14, 7; N, S = [ara(aN, KNW, j / M1) for j in range(M1 + 1)], [ara(aS, KSW, j / M1) for j in range(M1 + 1)]; W, E = [ara(KSW, cW, j / M2) for j in range(M2 + 1)], [ara(KSE, cE, j / M2) for j in range(M2 + 1)]; Y1 = [F1(((a + b) / 2 - A) @ d1) for a, b in zip(N, S)]; Y2 = [F2(((a + b) / 2 - B) @ d2) for a, b in zip(W, E)]
    # tonozlar, kaburgalar, avizeler, bayraklar
    def govde(X, Z, Y, ax, nx):
        for j in range(len(X) - 1):
            capraz(X[j], X[j + 1], Z[j], Z[j + 1], (Y[j] + US, Y[j + 1] + US), H1, H2, K, TS, pay=.09); c = (X[j] + X[j + 1] + Z[j] + Z[j + 1]) / 4; y = (Y[j] + Y[j + 1]) / 2 + US + H1; ortu([X[j], X[j + 1], Z[j + 1], Z[j]], y - .9, .13)
            if j % 2 == 0: tel(u3(c, y - .55), u3(c, y - .02), .010, (.75, .55, .25), 5); koy('avize', u3(c, y - .50), ax, 1.35); lamba(u3(c, y - 2.0), 13, 0)
            else: tel(u3(c, y - .7), u3(c, y - .02), .012, (.80, .79, .75), 5); koy('vantilator', u3(c, y - .7), ax, 1.35)
        for j in range(len(X)): kaburga_(X[j], Z[j], Y[j] + US, H1, ax, .62, .24, K, tuple(1.02 * v for v in TS), y0=Y[j] - .3); [koy('bayrak_g', u3(p + q * .27, Y[j] + US - .12), q + ax * .25 * R.normal(), 1.) for p, q in ((X[j], nx), (Z[j], -nx))]
    govde(N, S, Y1, d1, n1); govde(W, E, Y2, d2, -n2); capraz(KSW, KSE, KNW, KNE, yB + US, H1, H1, K, TS, pay=0.); ortu([KSW, KSE, KNE, KNW], yB + US + H1 - .9, .13); koy('avize', u3(B, yB + US + H1 - .45), d1, 1.7); tel(u3(B, yB + US + H1 - .5), u3(B, yB + US + H1), .012, (.75, .55, .25), 5); lamba(u3(B, yB + 4.3), 15, 0)
    # yan duvarlar: her gozde bir dukkan, ustunde ahsap dogramali kemerli pencere
    TUR = [0, 0, 0, 8, 8, 15, 5, 6, 10, 3, 14, 7, 4, 0, 8]; sira = list(R.permutation(TUR * 4)); I = []
    def duvar_(a, b, ya, yb, gec=None):
        d, n, L = yon(a, b); g = min(L - 1.15, 3.45); y0, y1 = (ya - .5, yb - .5), (ya + US, yb + US)
        if gec: O = [ac(L / 2, gec[0], (ya + yb) / 2 - .05, gec[1], 'bos', 'sivri', gec[2], de=.35, sove=.22, renkler=[(1.05, 1.03, 1.0)])]
        else: O, J = cephe_dukkan(a, b, [L / 2], 1e9, [int(sira.pop())], R, g=g, h=2.5, de=2.7, on=.95, kapali=.03); I.extend(J)
        cephe(a, b, y0, y1, K, O, TS); lunet(a, b, y1, H2, .09, K, TS)
    for j in range(M1): duvar_(N[j], N[j + 1], Y1[j], Y1[j + 1]); duvar_(S[j + 1], S[j], Y1[j + 1], Y1[j])
    for j in range(M2): duvar_(W[j + 1], W[j], Y2[j + 1], Y2[j], (2.7, 2.95, 1.25) if j == 1 else None); duvar_(E[j], E[j + 1], Y2[j], Y2[j + 1])
    a, b = KNE, KSE; dd, nn, LL = yon(a, b); O, J = cephe_dukkan(a, b, [LL / 2], 1e9, [0], R, g=3.6, h=2.55, de=2.9, on=.95, kapali=0); I.extend(J); cephe(a, b, yB - .5, yB + US, K, O, TS); lunet(a, b, yB + US, H1, .0, K, TS, ic=.5)
    # kapilar: kuzeybati (Haci Nasir yani), dirsekte kuzeydogu, guneybati (Eski Saray), avlu yani
    AK_, SV = (1.05, 1.03, 1.0), 1.7; alinlik(aS, aN, Y1[0] - .4, Y1[0] + US, H1, K, TS, delik=(3.4, Y1[0] - .05, 4.2, 1.8)); gecit_e(A, A + d1 * 1.3, n1, SV, Y1[0], Y1[0], 2.4, 1.8, K, TS, lamb=0); dg = yon(P[6], P[0])[0]; tackapi(A, dg, yon(P[6], P[0])[1], Y1[0], 6.4, 6.5, 3.4, 4.2, 1.8, 17, zincir=True)
    c1 = (cW + cE) / 2; c0 = kesis(c1, d2, P[2], e2); ys_ = F2((c0 - B) @ d2); alinlik(cE, cW, Y2[-1] - .4, Y2[-1] + US, H1, K, TS, delik=(3.4, Y2[-1] - .05, 4.2, 1.8)); gecit_e(c0, c1, e2, SV, ys_, Y2[-1], 2.4, 1.8, K, TS, lamb=0); tackapi(c0, e2, -m2, ys_, 6.4, 6.5, 3.4, 4.2, 1.8, 17, zincir=True)
    q1 = (KNW + KNE) / 2; ek = yon(P[4], P[5])[0]; q0 = kesis(q1, -n1, P[4], ek); yq = yk(q0 - n1 * .8); alinlik(KNW, KNE, yB - .4, yB + US, H1, K, TS, delik=(3.4, yB - .05, 4.2, 1.8)); gecit_e(q0, q1, d1, SV, yq, yB, 2.4, 1.8, K, TS, lamb=2); tackapi(q0, ek, yon(P[4], P[5])[1], yq, 6.2, 5.9, 3.4, 4.2, 1.8, 17, t=1.2, zincir=True)
    h1 = (W[1] + W[2]) / 2; eW, nW, _ = yon(P[1], P[2]); h0 = kesis(h1, nW, P[1], eW); yh = yk(h0 + nW * .6); yi = (Y2[1] + Y2[2]) / 2; gecit_e(h0, h1, eW, 1.35, yh, yi, 1.7, 1.25, K, TS, lamb=2)
    for p, d_, n_, y in ((A, dg, yon(P[6], P[0])[1], Y1[0]), (c0, e2, -m2, ys_), (q0, ek, yon(P[4], P[5])[1], yq)): [pano(u3(p + d_ * q * 1.62 - n_ * 1.05, y), n_ * -q, d_ * -q, 1.6, 2.85, (.60, .45, .34), (2, 4)) for q in (-1, 1)]
    dukkanlar(I, R)
    # dis duvarlar: sokak egimine uyan kademeli govdeler
    TA, TB, TC, TD, TE = 8.35, 7.8, 7.2, 6.15, 5.45; Sp = lambda s: kesis(A + d1 * s, n1, P[0], P[1] - P[0]); Np = lambda s: kesis(A + d1 * s, n1, P[6], P[4] - P[6]); Wp = lambda t: kesis(B + d2 * t, n2, P[1], P[2] - P[1]); Ep = lambda t: kesis(B + d2 * t, n2, P[4], P[3] - P[4]); DT = [5, 1, 9, 0, 5, 2, 7]
    def kapi_yeri(a, b, p, w): d, n, L = yon(a, b); s = (p - dz(*a[:2])) @ d; return ((s - w, s + w),)
    kg = lambda a, b, p: [ac((p - dz(*a[:2])) @ yon(a, b)[0], 3.4, yk(p) - .5, 4.6, 'bos', 'sivri', 1.8, de=.2)]
    for a, b, t in ((P[0], Sp(23), TA), (Sp(23), Sp(46), TB), (Sp(46), P[1], TC), (Wp(17), Wp(28), TD), (Wp(28), P[2], TE), (P[3], Ep(28), TE), (Ep(28), Ep(17), TD), (Ep(17), P[4], TC), (Np(46), Np(23), TB), (Np(23), P[6], TA)): dis_dukkan(a, b, t, R, DT)
    a, b = P[1], Wp(17); dis_dukkan(a, b, TC, R, DT, atla=kapi_yeri(a, b, h0, 3.1), ek=[ac((h0 - a) @ eW, 2.7, yh - .05, 2.95, 'bos', 'sivri', 1.25, de=.3, sove=.40, renkler=[(1.6, 1.6, 1.65, 'bazalt'), (1.05, 1.03, 1.0, 'pursefa')], on=.03)]); [(koy('fener', u3(h0 + eW * q * 2.2, yh + 2.7), nW, 1.1), lamba(u3(h0 + eW * q * 2.2 + nW * .5, yh + 2.5), 9, 1)) for q in (-1, 1)]
    a, b = P[4], Np(46); dis_dukkan(a, b, TC, R, DT, atla=kapi_yeri(a, b, q0, 4.6), ek=kg(a, b, q0)); a, b = P[2], P[3]; dis_dukkan(a, b, TE, R, DT, atla=kapi_yeri(a, b, c0, 4.8), ek=kg(a, b, c0)); a, b = P[6], P[0]; dis_dukkan(a, b, TA, R, DT, atla=kapi_yeri(a, b, A, 4.8), ek=kg(a, b, A))
    # catilar: govde govde alcalan kiremit; dirsekte vadi
    eg, s, kr = .32, .95, KIREMIT[2]; X, Y_ = kesis(P[0], P[1] - P[0], P[3], P[4] - P[3]), kesis(P[2], P[1] - P[2], P[4], P[5] - P[4]); nv = nW - yon(P[0], P[1])[1]; kirma([P[0], Sp(23), Np(23), P[6]], TA, eg, s, kr, payanda=2.8, kalkan=(1, 3), serit={1: TA - TB}); kirma([Sp(23), Sp(46), Np(46), Np(23)], TB, eg, s, kr, payanda=2.8, kalkan=(1, 3), serit={1: TB - TC, 3: 0}); kirma([Sp(46), X, P[4], Np(46)], TC, eg, s, kr, payanda=2.8, kalkan=(3,), kes={0: (P[1], nv)}, serit={3: 0}, bosluk={2: tuple(np.hypot(*(q0 - P[4])) + v for v in (-3.12, 3.12))}); kirma([Ep(17), P[4], Y_, Wp(17)], TC, eg, s, kr, payanda=2.8, kalkan=(3,), kes={2: (P[1], -nv)}, serit={3: TC - TD}); kirma([Ep(28), Ep(17), Wp(17), Wp(28)], TD, eg, s, kr, payanda=2.8, kalkan=(1, 3), serit={1: 0, 3: TD - TE}); kirma([P[3], Ep(28), Wp(28), P[2]], TE, eg, s, kr, payanda=2.8, kalkan=(1, 3), serit={1: 0})
    # doseme: koyu gri, ortada acik tas serit; dirsekte buyuk bakir mangal
    for q, yo in (([aN, KNW, KSW, aS], d1), ([KNW, KNE, KSE, KSW], d1), ([KSW, KSE, cE, cW], d2)): zemin(q, 'doseme', (.84, .87, .92), h=.7, yon_=yo)
    def serit(p, q, n, w=.24):
        k = max(1, round(float(np.hypot(*(q - p))) / 1.2))
        for i in range(k): a, b = ara(p, q, i / k), ara(p, q, (i + 1) / k); dort([u3(a - n * w, yk(a) + .034), u3(b - n * w, yk(b) + .034), u3(b + n * w, yk(b) + .034), u3(a + n * w, yk(a) + .034)], (1.0, .97, .90), (0, 1, 0), 'mermer')
    serit(A + d1 * 1.4, B - d1 * 1.5, n1); serit(B + d2 * 1.5, c1, n2); kutu(u3(B, yB + .11), d1, (1.05, .22, 1.05), (.9, .9, .92), 'bazalt'); koy('semaver', u3(B, yB + .22), d1, (2.5, 2.35, 2.5), KARARMIS); engel_kutu(B, d1, 1.0, 1.0)
    # carpisma, yollar
    gA = [A + d1 * 1.3 + n1 * SV, kesis(A + n1 * SV, d1, P[6], P[0] - P[6]), kesis(A - n1 * SV, d1, P[6], P[0] - P[6]), A + d1 * 1.3 - n1 * SV]; blok([P[0], P[1], h0 - eW * 1.35, h1 - eW * 1.35, KSW, aS, gA[0], gA[1]], 5., yB + 5.2); blok([h0 + eW * 1.35, P[2], c0 - e2 * SV, c1 - e2 * SV, cW, h1 + eW * 1.35], 5.2, TE); blok([P[3], P[4], q0 + d1 * SV, q1 + d1 * SV, KNE, KSE, cE, c1 + e2 * SV, c0 + e2 * SV], 5.2, TE); blok([q0 - d1 * SV, P[5], P[6], gA[2], gA[3], aN, KNW, q1 - d1 * SV], 5., TC)
    MEYDAN.extend([[aN, KNW, KSW, aS], [KNW, KNE, KSE, KSW], [KSW, KSE, cE, cW]]); ad = 'Zincirli Bedesten'; ic = (KSW - B) / np.hypot(*(KSW - B)); K1, K2 = A + d1 * (L1 - 4.5), B + d2 * 4.5; KM = B + ic * 1.75; T1 = B + d2 * float(((h1 - B) @ d2)); K0 = q1 + n1 * 1.2
    yeni_yol(ad, [(137.51, 348.7), A - d1 * 3.6, A, A + d1 * 22, A + d1 * 44, K1, KM, K2, T1, B + d2 * 24, c1, c0, c0 - m2 * 4.2, (174.83, 425.18)], 3.); yeni_yol(ad, [(218.72, 381.2), q0, K0, KM], 3.); yeni_yol(ad, [(191.33, 398.14), h0, h1, T1], 2.4); return dict(A=A, B=B, d1=d1, d2=d2, c0=c0)
HEP['bedesten'] = bedesten
