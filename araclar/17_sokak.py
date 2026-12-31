# Carsi sokaklarinin ortuleri, bayraklari, meydan tezgahlari ve yollari (17_han.py icinden calisir). Olculer: foto/carsi/01, 03, 04, foto_han/carsi/11, foto_han/kurkcu/07
SAC_K = (.36, .355, .35)


def isin_kenar(p, n, Q):
    """p'den n yonunde Q kirik cizgisine uzaklik; yoksa None"""
    en = None
    for a, b in zip(Q, Q[1:]):
        a, b = dz(*a), dz(*b); e = b - a; D = n[0] * -e[1] + n[1] * e[0]
        if abs(D) < 1e-9: continue
        w = a - p; t = (w[0] * -e[1] + w[1] * e[0]) / D; u = (n[0] * w[1] - n[1] * w[0]) / D
        if t > .3 and -1e-6 <= u <= 1 + 1e-6: en = t if en is None else min(en, t)
    return en


def seffaf_ortu(A, B, yA, yB, kab=.62, renk=(1.0, .80, .46), kaburga=True):
    """karsilikli sacak kenarlari A[i]-B[i] arasinda isik geciren, demir kaburgali iki egimli ortu (foto carsi/01)"""
    M = [(dz(*a) + dz(*b)) / 2 for a, b in zip(A, B)]; yM = [max(a, b) + kab for a, b in zip(yA, yB)]; yol = 0.; DM = (.13, .12, .11)
    for i in range(len(A) - 1):
        l = float(np.hypot(*(M[i + 1] - M[i])))
        for P, y in ((A, yA), (B, yB)):
            g = float(np.hypot(*(M[i] - P[i]))) + .2; U = [(yol / OLCEK, 0), ((yol + l) / OLCEK, 0), ((yol + l) / OLCEK, g / OLCEK), (yol / OLCEK, g / OLCEK)]; Q = [u3(P[i], y[i]), u3(P[i + 1], y[i + 1]), u3(M[i + 1], yM[i + 1]), u3(M[i], yM[i])]
            dort(Q, renk, (0, 1, 0), 'sac', U=U, ozel=SEFFAF); dort([q - dz(0, .025, 0) for q in Q], renk, (0, -1, 0), 'sac', U=U, ag=G.Y, ozel=SEFFAF)
        yol += l; ortu([A[i], A[i + 1], B[i + 1], B[i]], min(yM[i], yM[i + 1]) - .35, .60)
    for i in range(len(A) if kaburga else 0): a, m, b = u3(A[i], yA[i] - .05), u3(M[i], yM[i] - .05), u3(B[i], yB[i] - .05); tel(a, m, .030, DM, 6); tel(m, b, .030, DM, 6); tel(a, b, .020, DM, 5); tel(m, (a + b) / 2, .016, DM, 5)
    for i in range(len(A) - 1): tel(u3(M[i], yM[i] - .05), u3(M[i + 1], yM[i + 1] - .05), .028, DM, 6)
    return M, yM


def boyunca(P, adim, ilk=0.):
    """kirik cizgi boyunca esit aralikli (nokta, yon)"""
    P = [dz(*p) for p in P]; s = ilk; top = 0.
    for a, b in zip(P, P[1:]):
        l = float(np.hypot(*(b - a))); d = (b - a) / l
        while s <= top + l + 1e-6: yield a + d * (s - top), d; s += adim
        top += l


def celik_cati(p0, p1, yan, h1, h2, R, asi=(), adim=3.9):
    """Almaci Pazari'nin koyu sac kapli, makasli cati hali (foto carsi/03): p0-p1 eksen; yan: yari en"""
    d, n, L = yon(p0, p1); k = max(2, round(L / adim)); y = np.array([yk(ara(p0, p1, i / k)) for i in range(k + 1)]); y = np.linspace(y[0], y[-1], k + 1); f = lambda i, q, v: u3(ara(p0, p1, i / k) + n * q, y[i] + v); DM = (.075, .078, .085); KY = (.115, .12, .135)
    for i in range(k):
        for q in (-1, 1):
            g = math.hypot(yan, h2 - h1); a, b = i * L / k, (i + 1) * L / k; U = [(a / OLCEK, g / OLCEK), (b / OLCEK, g / OLCEK), (b / OLCEK, 0), (a / OLCEK, 0)]; Q = [f(i, q * yan, h1), f(i + 1, q * yan, h1), f(i + 1, 0, h2), f(i, 0, h2)]; N = u3(n * q * (h2 - h1) / g, yan / g)
            dort([p + dz(0, .06, 0) for p in Q], SAC_K, N, 'sac', U=U); dort(Q, KY, -N, 'sac', U=U, ag=G.T); dort([Q[0] + dz(0, .06, 0), Q[1] + dz(0, .06, 0), Q[1] - dz(0, .10, 0), Q[0] - dz(0, .10, 0)], DM, u3(n * q, 0), DUZ, ag=G.T)
            for v in (.33, .66): tel(f(i, q * yan * v, h1 + (h2 - h1) * (1 - v) - .06), f(i + 1, q * yan * v, h1 + (h2 - h1) * (1 - v) - .06), .035, DM, 5)
        ortu([ara(p0, p1, i / k) - n * yan, ara(p0, p1, (i + 1) / k) - n * yan, ara(p0, p1, (i + 1) / k) + n * yan, ara(p0, p1, i / k) + n * yan], y[i] + h1); c = (f(i, 0, h2 - .95) + f(i + 1, 0, h2 - .95)) / 2
        kutu(c, d, (.36, .07, .36), (1., 1., .97), DUZ, G.Y, ozel=AMPUL); kutu(c + dz(0, .09, 0), d, (.22, .12, .22), DM, DUZ, G.Y); tel(c, c + dz(0, .9, 0), .008, DM, 4); lamba(c - dz(0, .3, 0), 26, 0)
    for i in range(k + 1):
        a, m, b = f(i, -yan, h1 - .06), f(i, 0, h2 - .06), f(i, yan, h1 - .06); tel(a, m, .05, DM, 6); tel(m, b, .05, DM, 6); tel(a, b, .042, DM, 6); tel(m, (a + b) / 2, .03, DM, 5)
        for q in (-1, 1): u = f(i, q * yan * .5, h1 - .06); tel(u, f(i, q * yan * .5, (h1 + h2) / 2 - .06), .03, DM, 5); tel(u, m, .025, DM, 5)
    for q, v in asi:                                                    # askilar: boydan boya boru, ustunde kurutmalik dizileri
        tel(f(0, q, v), f(k, q, v), .022, (.30, .30, .31), 5); s = .2; o = 'dizi_biber'; kac = 0
        for i in range(0, k + 1): tel(f(i, q, v), f(i, q, h1 + (h2 - h1) * (1 - abs(q) / yan) - .06), .010, DM, 4)
        while s < L - .2:
            if kac <= 0: o = ['dizi_biber', 'dizi_biber', 'dizi_patlican', 'dizi_kabak'][int(R.integers(4))]; kac = int(R.integers(3, 8))
            t = s / L; p = dz(*p0) + d * s + n * (q + R.normal(0, .03)); koy(o, u3(p, y[0] + (y[-1] - y[0]) * t + v - .15), (math.cos(s * 9), math.sin(s * 9)), (R.uniform(.95, 1.15), R.uniform(1.0, 1.25), R.uniform(.95, 1.15))); s += R.uniform(.19, .25); kac -= 1


def pazar_tezgahi(p, yo, R, tur, en=2.3, renk=(.60, .06, .05)):
    """meydandaki semsiyeli tezgah: p orta (plan), yo musteriye bakan yon"""
    n = dz(*yo); n = n / np.hypot(*n); d = dz(-n[1], n[0]); y = max(yk(p + d * q) for q in (-en / 2, 0, en / 2)); der = .95; koy('semsiye', u3(p - n * .2, y), n, (1.25, 1.12, 1.25), renk); engel_kutu(p, d, en, der); koy('tabure', u3(p - n * 1.1 + d * .4, y), n, 1.)
    if tur in (0, 8, 9):
        k = 'kilim1' if R.random() < .5 else 'kilim2'; kutu(u3(p, y + .70), d, (en, .05, der), (.85, .62, .44), 'ahsap', G.T, boyuna=True); ro = (1.15,) * 3 if k == 'kilim1' else (1.4,) * 3; co = [p + d * a * en / 2 + n * b * der / 2 * 1.02 for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        for a, b in zip(co, co[1:] + co[:1]): dd, nn, l = yon(a, b); nn = nn if nn @ ((a + b) / 2 - p) > 0 else -nn; dort([u3(a, y + .05), u3(b, y + .05), u3(b, y + .735), u3(a, y + .735)], ro, u3(nn, 0), k, U=[(0, .68 / OLCEK), (l / OLCEK, .68 / OLCEK), (l / OLCEK, 0), (0, 0)])
        for q in (-.30, .02, .34): raf(p - d * (en / 2 - .05) + n * (q - .14), d, n, en - .1, y + .725, R, RAF[tur], .28, tahta_=False)
        for q in (-1, 1): q2 = p + d * q * (en / 2 + .28); koy('kazan' if tur != 9 else 'oklavalar', u3(q2, yk(q2) + .01), n, 1.05, BKP[int(R.integers(len(BKP)))])
    else:
        tezgah(p, d, n, en, der, y, R, tur)
        for q in (-1, 1): q2 = p + d * q * (en / 2 + .32); koy('cuval' if tur == 3 else 'cuval_f', u3(q2, yk(q2)), n, .95, [(.55, .34, .16), (.86, .80, .66), (.62, .10, .05)][int(R.integers(3))])


def carsi_ek(TU):
    """TU: Tutun Hani'nin guney duvari (kose, yon, kapi yeri, sacak kotu)"""
    R = np.random.default_rng(77); P3, d, sk, ust = TU; no = dz(-d[1], d[0]); no = no if no[1] > 0 else -no; K6 = [(312.9, 500.9), (314.3, 499.7), (317.5, 502.5), (327.9, 507.9), (330.7, 509.0), (335.4, 509.4), (341.3, 512.0)]; A, B, ya, yb = [], [], [], []
    for s in np.arange(1.6, 27.5, 2.55):
        a = P3 + d * s; w = min(isin_kenar(a, no, K6) or 4.6, 5.4); b = a + no * w; A.append(a + no * .85); B.append(a + no * (w - .72)); ya.append(ust - .85 * .36 + .17); yb.append(yk(b) + 4.35 - .72 * .36 + .17)
    M, yM = seffaf_ortu(A, B, ya, yb)
    H = lambda p: float(np.interp((dz(*p) - M[0]) @ d, [(m - M[0]) @ d for m in M], yM))
    for i in range(len(M) - 1): tel(u3(M[i], yM[i] - .42), u3(M[i + 1], yM[i + 1] - .42), .006, (.2, .2, .2), 4)
    for p, e in boyunca(M, 3.1, 1.5): koy('bayrak_d', u3(p, H(p) - .44), e, (1.02, 1.0, 1.))
    for p, e in boyunca(M, 5.1, 3.0): koy('floresan', u3(p + no * .55, H(p) - .62), no, 1.); lamba(u3(p, H(p) - .8), 8, 0)
    # Almaci Pazari: makasli celik cati, iki yanda kurutmaliklar
    celik_cati((321.6, 534.3), (347.4, 537.9), 3.45, 4.75, 6.55, R, asi=((-1.75, 3.45), (-1.45, 3.45), (1.75, 3.45), (1.45, 3.45)))
    # meydan: semsiyeli tezgahlar, banklar, el arabasi
    for x, z, a, b, t, r in ((295.6, 465.6, .1, 1, 0, (.60, .06, .05)), (300.6, 465.7, 0, 1, 3, (.72, .62, .44)), (314.6, 465.2, -1, .3, 9, (.13, .32, .19)), (313.2, 471.6, -1, .25, 4, (.60, .06, .05)), (311.6, 478.2, -1, .2, 8, (.72, .62, .44)), (296.4, 476.2, .5, -1, 13, (.13, .32, .19))): pazar_tezgahi(dz(x, z), (a, b), R, t, renk=r)
    for x, z, a, b in ((304.6, 464.6, 0, 1), (306.9, 480.2, -1, .1)): p = dz(x, z); koy('bank', u3(p, yk(p)), (a, b), 1.1); engel_kutu(p, (b, -a), 1.6, .5)
    for x, z, a in ((291.0, 473.6, .8), (318.8, 458.4, 2.4)): p = dz(x, z); koy('elarabasi', u3(p, yk(p)), (math.cos(a), math.sin(a)), 1.); engel_kutu(p + dz(math.cos(a), math.sin(a)) * .3, (math.cos(a), math.sin(a)), 2.0, 1.1); [koy('kasa', u3(p + dz(math.cos(a), math.sin(a)) * q, yk(p) + .645), (math.cos(a), math.sin(a)), 1.1, BAH[int(R.integers(5))]) for q in (-.45, .0, .45)]
    # kuzey girisi: ahsap kapi, levha
    a, b = dz(276.4, 442.6), dz(284.05, 440.6); dd, nn, L = yon(a, b); y = max(yk(a), yk(b)); W = (.80, .60, .46)
    for p in (a, b): kutu(u3(p, y + 2.3), dd, (.30, 5.4, .30), W, 'ahsap', Y=(0, 1, 0)); kutu(u3(p, y + .15), dd, (.46, .9, .46), (1, 1, 1), 'kurkcu'); engel_kutu(p, dd, .5, .5)
    kutu(u3((a + b) / 2, y + 4.72), dd, (L + .5, .32, .26), W, 'ahsap', boyuna=True); [kutu(u3(ara(a, b, t), y + 4.35), dd, (.9, .14, .14), W, 'ahsap', G.Y, Y=(dd[0] * -q * .6, .8, dd[1] * -q * .6), boyuna=True) for t, q in ((.075, 1), (.925, -1))]
    for q in (1, -1): tabela(u3((a + b) / 2 + nn * q * .16, y + 5.32), dd * q, nn * q, 5.2, .86, 16, (.42, .26, .17))
    kirma([a - dd * .3 + nn * .38, b + dd * .3 + nn * .38, b + dd * .3 - nn * .38, a - dd * .3 - nn * .38], y + 5.95, .5, .22, KIREMIT[1]); [(koy('fener', u3(p - nn * .16, y + 3.6), -nn, 1.1), lamba(u3(p - nn * .6, y + 3.4), 11, 1)) for p in (a, b)]
    # yollar: hepsi birbirine ve haritadaki sokaklara ayni noktadan baglanir
    B_A = 'Bakırcılar Çarşısı'; yeni_yol(B_A, [(269.76, 416.32), (283, 423.4), (284.2, 430), (281, 436.5), (280.4, 441.6), (282.2, 447), (286.3, 457), (291.5, 466.5), (298, 474), (302.6, 486), (304.6, 496), (306.4, 507), (308.4, 516.3), (312, 517.6)], 4.4)
    yeni_yol(B_A, [(325.42, 440.91), (318, 447.5), (314.6, 456), (307.6, 467.5), (298, 474)], 4.4); yeni_yol(B_A, [(306.4, 507), (299, 512.6), (289.5, 514.2)], 3.4)
    yeni_yol(B_A, [(304.6, 496), (312.0, 496.9), (314.2, 497.9), (315.55, 499.05), (317.1, 500.3), (319, 501.3), (322, 502.9), (328, 505.1), (335, 507.3), (341, 509.7), (349, 514), (356.5, 516.5)], 2.6); yeni_yol(B_A, [(312, 517.6), (323, 518), (339.8, 518.2), (345, 517.4), (349, 514)], 2.8); yeni_yol(B_A, [(339.8, 518.2), (339.4, 521.5), (337.2, 533.5), (336.5, 536.4)], 2.0)
    yeni_yol('Kürkçü Hanı Önü', [(382.55, 455.44), (383, 470), (376, 484), (367.2, 487.9), (364.8, 490.9), (362.3, 500), (360.4, 507.6), (358.4, 513.5), (356.5, 516.5), (357, 526), (359, 537), (360.6, 540.8), (361.6, 543.5), (361, 551), (362.4, 555.9)], 2.6)
    yeni_yol('Almacı Pazarı', [(322.43, 549.6), (318.4, 541.5), (319.6, 535.2), (328, 535.4), (336.5, 536.4), (349, 539.1), (360.6, 540.8), (376, 542.6), (388, 545), (396.5, 548.7), (403.4, 550.2), (407.2, 551.6), (409.2, 553.0), (409.5, 555.2), (409, 558.6), (404, 560.6), (391.93, 559.24)], 3.0)
