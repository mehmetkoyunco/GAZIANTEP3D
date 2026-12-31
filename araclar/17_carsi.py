# Bakircilar Carsisi: dukkan adalari, sundurmalar, mallar (17_han.py icinden calisir; olculer foto/carsi, foto_han/carsi, foto_sokak fotograflarindan)
BK = [(.90, .53, .37), (.94, .58, .42), (.80, .43, .29), (.92, .62, .46)]; PR = [(.88, .66, .32), (.80, .57, .26)]; KL = [(.76, .75, .72), (.66, .65, .62)]; BKP = BK + BK + PR + KL
BAH = [(.62, .07, .03), (.74, .18, .04), (.82, .52, .06), (.42, .28, .12), (.30, .36, .13), (.34, .08, .10), (.88, .82, .68), (.15, .12, .09), (.55, .34, .16), (.50, .10, .20), (.72, .36, .10), (.58, .50, .26)]; KUR = [(.80, .58, .34), (.88, .74, .52), (.62, .38, .22), (.30, .16, .09), (.82, .44, .10), (.92, .86, .72), (.50, .32, .20), (.70, .52, .36)]
DERI = [(.58, .05, .04), (.62, .08, .05), (.06, .05, .05), (.80, .52, .08), (.10, .16, .36), (.36, .16, .08), (.42, .04, .06), (.12, .28, .16)]; KUM = [(.62, .06, .10), (.80, .56, .14), (.10, .22, .44), (.34, .08, .34), (.12, .36, .30), (.84, .78, .64), (.74, .30, .10), (.42, .04, .08), (.20, .14, .12)]; CAMR = [(.80, .10, .06), (.10, .30, .70), (.86, .60, .12), (.10, .50, .28), (.55, .15, .55), (.90, .86, .74), (.12, .55, .60)]
SAB = [(.42, .52, .24), (.78, .72, .52), (.30, .42, .18), (.86, .80, .66)]; PAK = [(.46, .31, .18), (.62, .44, .26), (.80, .74, .58), (.12, .22, .10), (.30, .05, .045), (.56, .38, .10), (.09, .13, .22), (.82, .80, .74), (.40, .12, .06)]; AHS = [(1, 1, 1)]
B_ = (1, 1, 1)
# (kalip, en, (olcek), renkler, agirlik, yukseklik payi)
RAF = {
    0: [('ibrik', .30, (.75, 1.1), BKP, 3), ('gugum', .37, (.7, 1.0), BKP, 2.4), ('cezve', .30, (.8, 1.3), BK, 2), ('sahan', .24, (.8, 1.2), BKP, 2.4), ('tas', .25, (.8, 1.2), BKP, 1.6), ('semaver', .42, (.55, .75), BKP, 1.1), ('vazo', .17, (.8, 1.05), BKP, 1.8), ('havan', .15, (.9, 1.2), PR, 1), ('caytakim', .35, (.8, 1.0), BKP, 1.4), ('T', .36, (.14, .20), BKP, 4)],
    3: [('kavanoz', .105, (.9, 1.25), BAH, 6), ('paket', .125, (.9, 1.2), PAK + BAH, 5), ('sise', .085, (.9, 1.2), [(.62, .30, .06), (.40, .10, .05), (.80, .66, .20)], 2.6), ('teneke', .25, (.75, .95), PAK, 1.0), ('kova', .30, (.55, .7), BAH, 1.6)],
    4: [('kavanoz', .11, (1.0, 1.35), KUR, 5), ('paket', .125, (.9, 1.25), KUR + PAK, 6), ('kova_f', .30, (.6, .75), [B_], 1.4), ('teneke', .25, (.8, .95), PAK, .8)],
    5: [('yemeni', .22, (.85, 1.0), DERI, 1)],
    6: [('yigin', .64, (.62, .74), AHS, 2), ('rulo_a', .20, (.24, .28), AHS, .6), ('paket', .15, (1.1, 1.4), KUM, 3)],
    7: [('sandik', .74, (.34, .52), AHS, 2), ('sehpa', .52, (.55, .7), AHS, 1.4), ('tahta', .23, (.8, 1.), AHS, 1), ('vazo', .17, (.9, 1.1), PR, 1)],
    8: [('mozaik', .22, (.8, 1.0), CAMR, 1.4), ('vazo', .17, (.8, 1.1), BKP, 2), ('darbuka', .25, (.6, .85), BKP, 1.4), ('T', .36, (.12, .18), BKP, 2.6), ('ibrik', .30, (.6, .9), BKP, 2), ('sepet', .38, (.5, .7), AHS, 1), ('caytakim', .35, (.8, .95), BKP, 1.2), ('yemeni', .22, (.8, .95), DERI, 1.2)],
    9: [('kasiklar', .24, (.9, 1.2), AHS, 3), ('tahta', .23, (.8, 1.15), AHS, 3), ('sepet', .38, (.6, .85), AHS, 1.4), ('elek', .42, (.7, .95), AHS, 1.2), ('havan', .15, (1.0, 1.4), [(.62, .40, .25)], 1.6)],
    13: [('kavanoz', .11, (1.0, 1.4), [(.24, .28, .08), (.14, .12, .06), (.70, .12, .06), (.80, .56, .16)], 5), ('teneke', .25, (.8, 1.0), PAK, 1.6), ('peynir', .27, (.7, .9), AHS, 1.2), ('sise', .085, (1.0, 1.25), [(.62, .56, .12), (.46, .44, .10)], 3)],
    14: [('sabun', .40, (.7, .95), SAB, 4), ('paket', .125, (.9, 1.1), SAB + KUM, 3), ('sepet', .38, (.55, .7), AHS, 1), ('sise', .085, (.8, 1.0), CAMR, 2)]}
for a_, b_ in ((1, 0), (2, 0), (10, 6), (11, 4), (12, 3)): RAF[a_] = RAF[b_]
KDF = [(.34, .03, .05), (.05, .06, .16), (.035, .035, .04), (.80, .76, .66), (.05, .16, .12)]
RAF[15] = [('takipano', .32, (.80, 1.0), KDF, 3.4), ('takitabla', .36, (.85, 1.0), KDF, 2.6), ('ibrik', .30, (.42, .56), KL, .8), ('tas', .25, (.50, .70), KL, .6), ('vazo', .17, (.60, .85), KL, .8)]      # gumuscu: kadife ustunde kolye, yuzuk; kucuk gumus kaplar


def raf(p, d, n, w, y, R, L, der=.26, agac=(.62, .42, .29), tahta_=True):
    """p rafin baslangici (plan), d boyunca w metre, n sokaga; ustune L'den esya dizer"""
    if tahta_: kutu(u3(p + d * w / 2 + n * der / 2, y - .014), d, (w, .028, der), agac, 'ahsap', G.T, boyuna=True)
    ag = np.array([l[4] for l in L], float); ag /= ag.sum(); x = .03; o = -1; kac = 0
    while x < w - .1:
        if kac <= 0: o = int(R.choice(len(L), p=ag)); kac = int(R.integers(2, 7)) if L[o][1] < .2 else int(R.integers(1, 4)); s = R.uniform(*L[o][2]); rk = L[o][3][int(R.integers(len(L[o][3])))]
        ad, en, _, rks, _ = L[o]; kac -= 1
        if ad == 'T': e = 2 * s + .02
        else: e = en * s * 1.03
        if x + e > w: kac = 0; x += .06; continue
        if R.random() < .95:
            q = p + d * (x + e / 2) + n * (der * .5 + R.normal(0, .010)); r2 = rk if R.random() < .7 else rks[int(R.integers(len(rks)))]; dn = n + d * R.normal(0, .10)
            if ad == 'T': koy('tepsi' if R.random() < .6 else 'tepsi2', u3(p + d * (x + e / 2) + n * .10, y + s * .985), n, s, r2, egim=-.16)
            elif ad == 'cezve': koy(ad, u3(q - d * .05, y), n + d * R.uniform(-.8, .2), s, r2)
            else: koy(ad, u3(q, y), dn, s, r2)
        x += e
def tepsi_as(c, n, s, renk, egim=.0): koy('tepsi' if s > .2 else 'tepsi2', c, n, s, renk, egim=egim)
def sundurma(c, d, n, w, y, on, dus, renk, desen=None, etek=.20):
    """bez golgelik: c cephe orta noktasi (plan), y duvardaki kot, on cikinti, dus one dogru alcalma"""
    k = max(2, round(w / .5)); X = np.linspace(-w / 2, w / 2, k + 1); f = lambda x, t, e=0.: u3(c + d * x + n * (on * t + .02), y - dus * t - e - .05 * math.sin(math.pi * t) * (1 + .5 * math.sin(x * 9)))
    for i, (a, b) in enumerate(zip(X, X[1:])):
        r = desen if desen and i % 2 else renk
        for s in (1, -1): [dort([f(a, t0), f(b, t0), f(b, t1), f(a, t1)], tuple((1. if s > 0 else .85) * v for v in r), (0, s, 0), DUZ, ag=G.Y, ozel=KUMAS, puruz=.95) for t0, t1 in ((0, .5), (.5, 1))]; dort([f(a, 1), f(b, 1), f(b, 1, etek), f(a, 1, etek)], r, u3(n, 0) * s, DUZ, ag=G.Y, ozel=KUMAS, puruz=.95)
    for x in (-w / 2 + .05, w / 2 - .05): tel(u3(c + d * x, y - .55), u3(c + d * x + n * on, y - dus), .013, (.16, .15, .14), 5)


def esnaf(c, d, n, g, w, y, de, tur, acik, on):
    """dukkanin insanlari: esikte ya da iceride satici, disarida mala bakan musteriler (dukkanin yerine bagli sabit rastgelelik)"""
    R = np.random.default_rng(int(abs(c[0] * 717 + c[1] * 131))); f = lambda x, q=0.: c + d * x - n * q; yd = lambda p: y + .01 if abs(yk(p) - y) < .08 else yk(p) + .01; s = int(R.choice([-1, 1])); sat = (8.3 + .9 * R.random(), 20.4 + 1.8 * R.random()); erk = lambda: int(R.choice([0, 1, 2, 3, 4], p=[.38, .24, .16, .14, .08])); kad = lambda: int(R.choice([5, 6, 7, 8], p=[.32, .24, .26, .18]))
    if R.random() < .62:                                       # satici
        if acik == 'acik' and de > 1.7 and tur not in (1, 2) and R.random() < .55: p = f(s * w * .12, min(de - 1.0, 1.05)); insan(u3(p, y + .01), n + d * R.uniform(-.3, .3), str(R.choice(['dur', 'kavus', 'bak'], p=[.45, .35, .20])), erk(), 0, sat)
        else: p = f(s * (g / 2 - .22), -.36); insan(u3(p, yd(p)), n - d * s * R.uniform(.1, .7), str(R.choice(['kavus', 'dur', 'tel'], p=[.55, .30, .15])), erk(), 0, sat)
    if R.random() < .36 and tur != 12:                          # musteri
        q = -(max(on, .25) + .42); x = -s * R.uniform(.05, max(.1, g / 2 - .35)); sat = (9.2 + 1.6 * R.random(), 19.4 + 2.4 * R.random()); p = f(x, q)
        if R.random() < .45: b = f(x + s * .62, q - .04); insan(u3(p, yd(p)), -n + d * s * .35, 'konus', kad(), 0, sat); insan(u3(b, yd(b)), -n - d * s * .55, str(R.choice(['dur', 'kavus'])), erk() if R.random() < .6 else kad(), 0, sat)
        else: insan(u3(p, yd(p)), -n + d * R.uniform(-.4, .4), str(R.choice(['dur', 'dur', 'konus', 'bak'])), erk() if R.random() < .5 else kad(), 0, sat)
def dukkan(c, d, n, g, w, y, h, de, tur, R, acik='acik', q0=.30, on=.8, asma=True, isik=8., tab=True, ust=None):
    """c: goz ortasi (cephe cizgisi, plan). g goz eni, w ic en, y doseme kotu, h goz boyu, de derinlik (cepheden), on: disariya mal cikabilecek pay"""
    f = lambda x, q=0.: c + d * x - n * q; w2 = w / 2; L = RAF[tur]; T = lambda r, k: tuple(k * v for v in r)
    AH = [(.80, .62, .48), (.66, .52, .41), (.95, .76, .58), (.72, .47, .36)][int(R.integers(4))]; sv = tur in (4, 5, 6, 10, 13, 14, 15) and R.random() < .7; dk, dr = (DUZ, [(.80, .76, .66), (.74, .72, .66), (.82, .80, .74), (.66, .70, .66)][int(R.integers(4))]) if sv else ('lambri', T(AH, 1.05))
    for q in (-1, 1): dort([u3(f(q * w2, q0), y), u3(f(q * w2, de), y), u3(f(q * w2, de), y + h), u3(f(q * w2, q0), y + h)], dr, u3(d, 0) * -q, dk); dort([u3(f(q * w2, q0), y), u3(f(q * g / 2, q0), y), u3(f(q * g / 2, q0), y + h), u3(f(q * w2, q0), y + h)], T(dr, .7), u3(-n, 0), dk)
    dort([u3(f(-w2, de), y), u3(f(w2, de), y), u3(f(w2, de), y + h), u3(f(-w2, de), y + h)], dr, u3(n, 0), dk); dort([u3(f(-w2, 0), y + h), u3(f(w2, 0), y + h), u3(f(w2, de), y + h), u3(f(-w2, de), y + h)], T(AH, .9) if not sv else (.78, .77, .73), (0, -1, 0), 'lambri' if not sv else DUZ)
    dort([u3(f(-w2, -.02), y), u3(f(w2, -.02), y), u3(f(w2, de), y), u3(f(-w2, de), y)], (.95, .92, .88), (0, 1, 0), 'doseme' if R.random() < .6 else 'tahta'); dort([u3(f(-g / 2, -.02), y), u3(f(g / 2, -.02), y), u3(f(g / 2, -.02), y - .5), u3(f(-g / 2, -.02), y - .5)], (.9, .9, .9), u3(n, 0), 'bazalt')
    # lamba
    if w > 1.6: koy('floresan' if sv or R.random() < .5 else 'ampul', u3(f(0, de * .48), y + h - .03), n, 1.); lamba(u3(f(0, de * .48), y + h - .42), isik)
    # ahsap cerceve ve levha
    for q in (-1, 1): kutu(u3(f(q * (g / 2 - .05), .06), y + h / 2), d, (.10, h, .12), AH, 'ahsap', G.Y)
    kutu(u3(f(0, .06), y + h - .06), d, (g, .12, .12), AH, 'ahsap', G.Y, boyuna=True)
    if tab: tabela(u3(f(0, -.05), y + h + (.30 if ust is None else ust)), d, n, min(g + .30, w + .1), .42, tur, [(.50, .32, .23), (.24, .36, .28), (.62, .20, .17), (.34, .30, .27), (.80, .58, .40)][int(R.integers(5))])
    if acik == 'kapali':                                        # tablali ahsap ya da sac kepenk
        m = max(2, round(g / .85)); [pano(u3(f(-g / 2 + g * (i + .5) / m, .16), y + .01), d, n, g / m - .02, h - .14, AH, (1, 3)) for i in range(m)]; return
    esnaf(c, d, n, g, w, y, de, tur, acik, on); DUK.append([round(float(v), 2) for v in (*(c - d * g / 2), *(c + d * g / 2))])
    if acik == 'camli':                                         # ahsap vitrin, ortasi acik kapi
        k = .95; e = (g - k) / 2
        for q in (-1, 1): x = q * (k / 2 + e / 2); pano(u3(f(x, .10), y), d, n, e, .72, AH, (max(1, round(e / .6)), 1)); [kutu(u3(f(x + v * (e / 2 - .025), .10), y + (h + .60) / 2), d, (.05, h - .72, .06), AH, 'ahsap', G.Y) for v in (-1, 1)]; kutu(u3(f(x, .10), y + 2.15), d, (e, .05, .06), AH, 'ahsap', G.Y, boyuna=True); raf(f(x - e / 2 + .02, .46), d, n, e - .04, y + .74, R, L, .32, AH)
    der = .24 if tur not in (6, 10) else .42; K = {5: [.35, .62, .89, 1.16, 1.43, 1.70, 1.97], 6: [.30, .78, 1.26, 1.74], 10: [.30, .78, 1.26, 1.74]}.get(tur, [.42, .86, 1.28, 1.68, 2.06])
    # arka ve yan raflar
    if de < 1. and acik == 'acik': [raf(f(-w2 + .04, de - .01), d, n, w - .08, y + v, R, L, .24, AH) for v in K]
    if tur not in (10, 12) and de > 1.1:
        for v in K: raf(f(-w2 + .04, de - .01), d, n, w - .08, y + v, R, L, der, AH)
        if de > 1.7:
            for q in (-1, 1):
                if tur == 6 and q > 0: continue
                for v in K[:-1] if de < 2.2 else K: raf(f(q * (w2 - .01), de - .30) if q < 0 else f(q * (w2 - .01), .55), n if q < 0 else -n, d * -q, de - .85, y + v, R, L, min(der, .22), AH)
    # tezgah
    if tur in (0, 3, 4, 8, 11, 13, 14, 15) and de > 2.0 and acik != 'camli': x = R.choice([-1, 1]) * (w2 - .75); kutu(u3(f(x, de - .95), y + .46), d, (1.1, .92, .46), AH, 'ahsap', G.T); kutu(u3(f(x, de - .95), y + .94), d, (1.2, .04, .54), T(AH, 1.2), 'ahsap', G.T, boyuna=True); koy('terazi', u3(f(x - .25, de - .95), y + .96), n, .95)
    if tur in (1, 2):                                             # atolye: ors, tabure, yarim isler
        RK = np.random.default_rng(int(abs(c[0] * 131 + c[1] * 717))); var = RK.random() < .82; koy('ors_b' if var else 'ors', u3(f(-w * .16, .95), y), n + d * .4, 1.); koy('tabure', u3(f(-w * .16 - .1, 1.55), y), n, .85)
        if var: v = f(-w * .16, .95) - f(-w * .16 - .1, 1.55); insan(u3(f(-w * .16 - .1, 1.55), y), v, 'cekic', RK.choice([11, 11, 11, 3, 0]), 1, (8.2 + RK.random(), 18.6 + 1.2 * RK.random()))
        [koy('kazan', u3(f(w * .28, .75 + .5 * i), y), n, R.uniform(.7, 1.), BK[i % 4]) for i in range(2)]; [tepsi_as(u3(f(w2 - .30 - .12 * i, .50 + .10 * i), y + .36), n - d * .3, .36, BK[(i + 1) % 4], -.2) for i in range(3)]
    if tur == 10:                                                  # kilimci: duvarda ve kapida kilim
        for q in (-1, 1): [koy(R.choice(['kilim_a', 'kilim_b']), u3(f(q * (w2 - .05), .85 + i * 1.12), y + h - .25), d * -q, (1., 1.15, 1.)) for i in range(int((de - .5) / 1.12))]
        m = int(w / 1.08); [koy(R.choice(['kilim_a', 'kilim_b']), u3(f(-w2 + (i + .5) * w / m, de - .06), y + h - .22), n, (.98, 1.2, 1.)) for i in range(m)]; koy('yigin', u3(f(-w2 + .5, 1.0), y), n, 1.15); koy('yigin', u3(f(w2 - .5, 1.3), y), n, 1.1); koy('sedir', u3(f(0, de - .5), y), n, .95)
        [koy('rulo_a' if i % 2 else 'rulo_b', u3(f(w2 - .18 - .2 * i, .52), y), n, 1., egim=0, yat=.05) for i in range(3)]
    if tur == 12:                                                  # kahve: masa, tabure, degirmen
        koy('degirmen', u3(f(w2 - .4, .55), y + .9), n); kutu(u3(f(w2 - .55, .60), y + .45), d, (1.0, .90, .5), AH, 'ahsap', G.T); [raf(f(-w2 + .04, de - .01), d, n, w - .08, y + v, R, L, .24, AH) for v in (1.0, 1.4, 1.8)]
        for x, q in ((-w * .2, 1.0), (w * .18, 1.75)): koy('masa', u3(f(x, q), y), n); [koy('tabure', u3(f(x + .48 * math.cos(a), q + .48 * math.sin(a)), y), (math.cos(a), math.sin(a)), .95) for a in (.5, 2.4, 4.4)]
    if asma and acik == 'acik': _asili(f, d, n, g, y + h, tur, R)
    if asma and on > .5 and acik != 'kapali' and tur in (0, 1, 2, 8, 9, 3, 4, 11): _sacakta(f, d, n, g, y + h, tur, R)
    if on > .3: _disari(f, d, n, g, y, on, tur, R, AH, acik)


def _sacakta(f, d, n, g, ys, tur, R):
    """sacagin altindan sarkanlar: tepsi zincirleri, davullar, elekler, diziler (foto carsi/01, 04)"""
    c = lambda L: L[int(R.integers(len(L)))]; ip = lambda p, y: tel(u3(p, y), u3(p, ys + .42), .004, (.40, .36, .30), 3)
    if tur in (0, 1, 2, 8):
        for q in (-1, 1):
            if R.random() < .62: p = f(q * (g / 2 + .10), -.80 - R.uniform(0, .10)); s = R.uniform(.17, .22); m = int(R.integers(3, 5)); r = c(BKP); ip(p, ys + .3); [koy('tepsi' if s > .19 else 'tepsi2', u3(p, ys + .10 - i * s * 2.1), n + d * R.normal(0, .5), s, r) for i in range(m)]
        for x in np.arange(-g / 2 + .35, g / 2 - .2, .42):
            if R.random() < .5: k = R.random(); p = f(x, -.62 - R.uniform(0, .2)); ip(p, ys - .1); koy('cezve', u3(p, ys - .38), n + d * .3, R.uniform(1.2, 1.7), c(BKP), yat=1.35) if k < .4 else koy('ibrik', u3(p, ys - .46), n + d * R.normal(0, .5), R.uniform(.8, 1.05), c(BKP)) if k < .7 else koy('gugum', u3(p, ys - .52), n, .85, c(BKP))
    elif tur == 9:
        for i, x in enumerate(np.arange(-g / 2 - .05, g / 2 + .1, .36)):
            k = R.random(); p = f(x, -.55 - .30 * (i % 2)); y = ys - .22 - .30 * R.random(); ip(p, y); koy('davul', u3(p, y), n + d * R.normal(0, .3), R.uniform(.62, .95), c([(.55, .05, .04), (.10, .12, .30), (.06, .06, .06), (.62, .36, .16)])) if k < .38 else koy('elek', u3(p, y), n + d * R.normal(0, .3), R.uniform(.9, 1.35)) if k < .72 else koy('sepet', u3(p, y - .35), n + d * R.normal(0, .5), R.uniform(.9, 1.2)) if k < .88 else koy('darbuka', u3(p, y - .35), n, 1., c(BKP + [(.62, .40, .25)]))
    else: [koy(c(['dizi_biber', 'dizi_biber', 'dizi_patlican', 'dizi_kabak']), u3(f(x, -.62), ys + .02), n + d * R.normal(0, 1), R.uniform(.85, 1.05)) for x in np.arange(-g / 2 - .1, g / 2 + .15, .23) if abs(x) > .48]


def _asili(f, d, n, g, ys, tur, R):
    """lentonun altina ve onune asilanlar"""
    X = lambda a: np.arange(-g / 2 + a * .7, g / 2 - a * .5, a); c = lambda L: L[int(R.integers(len(L)))]
    if tur in (0, 1, 2):
        for x in X(.34): k = R.random(); (koy('cezve', u3(f(x, .02), ys - .42), n + d * .2, R.uniform(1., 1.5), c(BKP), yat=1.35) if k < .30 else koy('ibrik', u3(f(x, .04), ys - .62), n + d * R.normal(0, .5), R.uniform(.7, .95), c(BKP)) if k < .55 else tepsi_as(u3(f(x, -.02), ys - .34), n, R.uniform(.13, .19), c(BKP)) if k < .85 else koy('gugum', u3(f(x, .05), ys - .60), n, .75, c(BKP))); tel(u3(f(x, .03), ys - .10), u3(f(x, .03), ys - .30), .003, (.5, .45, .4), 3)
        for q in (-1, 1): [tepsi_as(u3(f(q * (g / 2 + .17), -.045), ys - .42 - i * .46), n, .21, c(BKP)) for i in range(4)]
    elif tur in (3, 13): [koy(c(['dizi_biber', 'dizi_biber', 'dizi_patlican', 'dizi_kabak']), u3(f(x, R.uniform(-.10, .10)), ys - .12), n + d * R.normal(0, 1), R.uniform(.72, .95)) for x in X(.19)]
    elif tur == 5: [koy('yemeni_as', u3(f(x, .04 + .10 * k), ys - .12 - .34 * k), n, R.uniform(.9, 1.0), c(DERI)) for k in range(2) for x in X(.24)]
    elif tur == 6: [koy('sal' if R.random() < .6 else 'kutnu', u3(f(x, .05), ys - .10), n + d * R.normal(0, .25), (.8, R.uniform(.85, 1.05), .8), c(KUM)) for x in X(.30)]
    elif tur == 8: [koy('mozaik', u3(f(x, .10), ys - .62 - R.uniform(0, .25)), n, 1., c(CAMR)) if R.random() < .55 else tepsi_as(u3(f(x, .0), ys - .36), n, .16, c(BKP)) for x in X(.33)]; [koy('davul', u3(f(q * (g / 2 + .10), -.18), ys - .65), n, .8, c(DERI)) for q in (-1, 1) if R.random() < .5]
    elif tur == 9: [koy('elek', u3(f(x, .02), ys - .38 - .05 * R.random()), n, R.uniform(.8, 1.1)) if R.random() < .6 else koy('sepet', u3(f(x, .05), ys - .55), n + d * R.normal(0, .4), .75) for x in X(.42)]
    elif tur in (4, 11): [koy('dizi_kabak' if R.random() < .4 else 'dizi_patlican' if R.random() < .5 else 'dizi_biber', u3(f(x, 0), ys - .12), n, .7) for x in X(.45)]
    elif tur == 14: [koy('sal', u3(f(x, .05), ys - .10), n, (.7, .6, .7), c(KUM + SAB)) for x in X(.36)]
    elif tur in (10,): [koy(c(['kilim_a', 'kilim_b']), u3(f(q * (g / 2 + .28), -.06), ys - .08), n, (.62, 1.05, 1.)) for q in (-1, 1)]


def tezgah(p, d, n, w, der, y, R, tur, arka=.0):
    """kilim ortulu tezgah: p on kenar ortasi degil, tezgah merkezi (plan); n musteriye"""
    k = 'kilim1' if R.random() < .55 else 'kilim2'; kutu(u3(p, y + .70), d, (w, .05, der), (.85, .62, .44), 'ahsap', G.T, boyuna=True); q = p + n * (der / 2 + .012); a, b = q - d * w / 2, q + d * w / 2; r = (1.15,) * 3 if k == 'kilim1' else (1.4,) * 3; U = lambda s, v: (s / OLCEK, v / OLCEK)
    dort([u3(a, y + .06), u3(b, y + .06), u3(b, y + .735), u3(a, y + .735)], r, u3(n, 0), k, U=[U(0, .68), U(w, .68), U(w, 0), U(0, 0)]); [dort([u3(e, y + .06), u3(e - n * der, y + .06), u3(e - n * der, y + .735), u3(e, y + .735)], r, u3(d, 0) * s, k, U=[U(0, .68), U(der, .68), U(der, 0), U(0, 0)]) for e, s in ((a, -1), (b, 1))]
    c = lambda L: L[int(R.integers(len(L)))]
    if tur == 13:
        for i in range(int(w / .38)): x = -w / 2 + .20 + i * .38; koy('zeytin' if i % 3 else 'peynir', u3(p + d * x + n * .12, y + .725), n, .95, c([(.20, .22, .07), (.10, .09, .06), (.34, .30, .10)])); koy('kavanoz', u3(p + d * x - n * .22, y + .725), n, 1.4, c([(.24, .28, .08), (.70, .12, .06)]))
        return
    fi = tur in (4, 11); RK = KUR if fi else BAH; m = int(w / .47); kay = (w - m * .47) / 2
    for i in range(m):
        x = -w / 2 + kay + .235 + i * .47; koy('kasa_f' if fi and R.random() < .5 else 'kasa', u3(p + d * x + n * (der / 2 - .22), y + .725), n, (1., 1., .96), c(RK), egim=.10)
        if der > .7: koy('kova_f' if fi and R.random() < .4 else 'kova', u3(p + d * x - n * (der / 2 - .20), y + .78), n, R.uniform(.95, 1.1), c(RK))
def _disari(f, d, n, g, y, on, tur, R, AH, acik):
    c = lambda L: L[int(R.integers(len(L)))]; yy = lambda p: yk(p) + .02; q2 = min(on, .85); pay = .95 if acik == 'camli' else .85; yan = (g - pay) / 2          # ortada gecis payi
    X = [(-g / 2 - .1, -g / 2 + yan), (g / 2 - yan, g / 2 + .1)]
    if tur == 15:                                                  # ahsap tezgah ustunde kadife tablalar
        for a, b in X:
            if b - a < .5: continue
            p = f((a + b) / 2, -.30); m = max(1, int((b - a) / .37)); kutu(u3(p, yy(p) + .41), d, (b - a, .84, .44), AH, 'ahsap', G.T); kutu(u3(p, yy(p) + .84), d, (b - a + .06, .03, .50), tuple(1.2 * v for v in AH), 'ahsap', G.T, boyuna=True)
            for i in range(m): q_ = p + d * ((i + .5) / m - .5) * (b - a); koy('takitabla', u3(q_ + n * .10, yy(p) + .858), n, 1., c(KDF)); koy('takipano', u3(q_ - n * .13, yy(p) + .858), n, R.uniform(.9, 1.05), c(KDF))
    elif tur in (0, 1, 2, 8):
        for a, b in X:
            x = a + .26
            while x < b - .1:
                k = R.random(); p = f(x, -.34); s = R.uniform(.75, 1.05)
                if k < .45: koy('kazan', u3(p, yy(p)), n, s, c(BKP)); R.random() < .6 and koy('kazan', u3(p, yy(p) + .31 * s), n, s * .82, c(BKP)); R.random() < .4 and koy('gugum', u3(p, yy(p) + .56 * s), n, .85, c(BKP)); x += .62 * s
                elif k < .75: koy('gugum', u3(p, yy(p)), n + d * R.normal(0, .5), R.uniform(1.1, 1.5), c(BKP)); x += .44
                else: koy('semaver', u3(p, yy(p)), n, R.uniform(.9, 1.1), c(BKP)); x += .46
            for i in range(3): s = R.uniform(.26, .40); p = f((a + b) / 2 + (i - 1) * .22, -.10 - .06 * i); tepsi_as(u3(p, yy(p) + s * .97), n + d * R.normal(0, .12), s, c(BKP), -.17)
    elif tur in (3, 4, 11, 13):
        for a, b in X:
            if b - a > .8 and on > .7: p = f((a + b) / 2, -.46); tezgah(p, d, n, b - a, .78, yy(p) - .02, R, tur)
            else: [koy('cuval' if tur == 3 else 'cuval_f', u3(f(x, -.32), yy(f(x, -.32))), n, .92, c(BAH if tur == 3 else [B_])) for x in np.arange(a + .3, b, .56)]
        if on > 1.0:
            for x in np.arange(-g / 2, g / 2, .60): (abs(x) > .5 and R.random() < .55) and koy('cuval_f' if tur in (4, 11) and R.random() < .6 else 'cuval', u3(f(x, -1.12), yy(f(x, -1.12))), n, .85, c(KUR if tur in (4, 11) else BAH))
    elif tur == 5: [[koy('yemeni', u3(p, yy(p) + .30 * k + .25), n, 1., c(DERI)) for k in range(3) for p in [f(x, -.24 + .10 * k)]] for a, b in X for x in np.arange(a + .15, b, .23)]; [kutu(u3(f((a + b) / 2, -.24 + .10 * k), yy(f(a, -.2)) + .30 * k + .235), d, (b - a, .03, .30), AH, 'ahsap', G.Y, boyuna=True) for a, b in X for k in range(3)]
    elif tur in (6, 10, 14): [koy('yigin', u3(f((a + b) / 2, -.30), yy(f((a + b) / 2, -.30))), n, (min(1.2, (b - a) / .66), 1.1, 1.), AHS[0]) for a, b in X if b - a > .5]; tur == 10 and [koy('rulo_a' if i % 2 else 'rulo_b', u3(f(X[1][1] - .1 - .2 * i, -.62), yy(f(X[1][1], -.62))), n, 1., egim=-.12) for i in range(2)]
    elif tur == 9:
        for a, b in X: [koy(c(['oklavalar', 'sepet', 'kasiklar', 'tabure', 'oklavalar']), u3(p, yy(p)), n + d * R.normal(0, .4), R.uniform(.95, 1.25)) for x in np.arange(a + .22, b, .42) for p in [f(x, -.30)]]
    elif tur == 7: [koy('sandik' if i else 'sehpa', u3(p, yy(p)), n, .95) for i, (a, b) in enumerate(X) if b - a > .55 for p in [f((a + b) / 2, -.32)]]
    elif tur == 12:
        p = f(-g / 2 + .1, -.55); koy('masa', u3(p, yy(p)), n); [koy('tabure', u3(p + dz(math.cos(a), math.sin(a)) * .5, yy(p)), (math.cos(a), math.sin(a)), .95) for a in (.3, 3.3)]; p = f(g / 2 - .15, -.35); koy('cuval', u3(p, yy(p)), n, .95, (.40, .25, .13))
    G.E.append([*f(-g / 2 - .1, -q2), *f(g / 2 + .1, -q2)])


# ---------------------------------------------------------------- dukkan adalari
KOMSU = []                                                          # yakindaki butun bina oturumlari: onu kapali cephelere dukkan acilmaz
def komsu_kur():
    et = json.load(open(f'{V}/etiket.json', encoding='utf8')); etk = np.fromfile(f'{V}/yol_etiket.i32', '<i4'); b = [('building' in e and e['building'] != 'no') for e in et]; sil = set(SIL)
    ilk = D_[rf[np.minimum(bs[:-1], len(rf) - 1)]]; x0, z0, x1, z1 = KUT[0]
    for i in np.nonzero((ilk[:, 0] > x0) & (ilk[:, 0] < x1) & (ilk[:, 1] > z0) & (ilk[:, 1] < z1))[0]:
        if b[etk[i]] and bs[i + 1] - bs[i] > 3 and i not in sil: komsu_ek(int(i), osm(i))
def komsu_ek(k, P): P = [tuple(map(float, p[:2])) for p in P]; x, z = zip(*P); KOMSU.append((k, P, min(x), min(z), max(x), max(z)))
def dolu(p, haric=None): x, z = float(p[0]), float(p[1]); return any(k is not haric and a <= x <= c and b <= z <= d and icte(P, x, z) for k, P, a, b, c, d in KOMSU)
def sat(A, B):
    for P in (A, B):
        for i in range(len(P)):
            e = P[(i + 1) % len(P)] - P[i]; n = dz(-e[1], e[0]); a, b = A @ n, B @ n
            if a.max() <= b.min() + .02 or b.max() <= a.min() + .02: return False
    return True
def ada(ad, P, H=4.35, kat='kurkcu', kose=.42, adim=3.15, kapali=.16, tur=None, sac=1.25, eg=.36, renk=TAS, cati=0, kenar=None, on=.80, h=2.75, payanda=2.6, levha=True, tohum=1, atla=(), sut=.40, kf=None):
    """disi dukkanli tek katli ada. tur: olasi dukkan turleri; kenar: {no: {secenek}} (tur, on, sac, dukkan=False); atla: komsuya bitisik kenarlar"""
    P = disi(P); n_ = len(P); R = np.random.default_rng(tohum); K = dict(kenar or {}); kf and K.update({i: {**kf((P[i] + P[(i + 1) % n_]) / 2, yon(P[i], P[(i + 1) % n_])[1]), **K.get(i, {})} for i in range(n_)}); yer_ = [yk(p) for p in P]; ys = [v + H for v in yer_]; A = np.array(P); kutular = []; tur = tur or [0]; komsu_ek(ad, P); PL = [tuple(p) for p in P]; say = 0
    sira = sorted(range(n_), key=lambda i: -np.hypot(*(P[(i + 1) % n_] - P[i]))); goz_ = {i: [] for i in range(n_)}; isler = []
    for i in sira:
        o = K.get(i, {}); a, b = P[i], P[(i + 1) % n_]; d, n, L = yon(a, b)
        if i in atla or o.get('dukkan') is False or L < 2.2: continue
        U = L - 2 * kose + sut; m = max(1, round(U / o.get('adim', adim))); e = U / m; g = e - sut
        for q in range(m):
            s = kose + e * (q + .5) - sut / 2; c = a + d * s
            if dolu(c + n * 1.1, ad): continue
            y = max(yk(c + d * x + n * .25) for x in (-g / 2, 0, g / 2)) + .07; yt = ys[i] + (ys[(i + 1) % n_] - ys[i]) * s / L; hh = min(o.get('h', h), yt - y - .72); de = 0
            if hh < 1.9: continue
            for v in (3.0, 2.6, 2.2, 1.8, 1.45):
                w = e - .14; r = np.array([c - d * w / 2 - n * .05, c + d * w / 2 - n * .05, c + d * w / 2 - n * v, c - d * w / 2 - n * v])
                if all(icte(PL, p[0], p[1]) for p in r) and not any(sat(r, k) for k in kutular): de = v; kutular.append(r); break
            t = int(R.choice(o.get('tur', tur))); k = R.random(); k = R.random() * .8 if de == 0 else k; de = de or .62; acik = 'kapali' if k < o.get('kapali', kapali) else 'camli' if k > .84 and t not in (3, 4, 10, 11, 13) else 'acik'; goz_[i].append(ac(s, g, y, hh, 'bos', None, de=.30, ic=(.95, .93, .90))); isler.append((c, d, n, g, e - .14, y, hh, de, t, acik, o.get('on', on), o)); say += 1
    for i in range(n_):
        a, b = P[i], P[(i + 1) % n_]; d, n, L = yon(a, b); y0 = min(yk(ara(a, b, t)) for t in np.linspace(0, 1, max(2, int(L / 2.5)))) - .7
        if i in atla: continue
        O = list(goz_[i])
        if not O and L > 2.4 and K.get(i, {}).get('pencere', True): O = [ac(q, .8, yk(a + d * q) + 1.35, 1.25, 'cam', 'basik', demir=True, de=.24) for q in bolum(L, 3.4)[0]]
        cephe(a, b, y0, (ys[i], ys[(i + 1) % n_]), kat, O, renk)
        if L > 5.5: q = dz(*a) + d * .2; koy('fener', u3(q, yk(q + n * .3) + 2.75), n, 1.05); lamba(u3(q + n * .5, yk(q + n * .3) + 2.55), 9, 1)
    for c, d, n, g, w, y, hh, de, t, acik, on_, o in isler: dukkan(c, d, n, g, w, y, hh, de, t, R, acik, on=on_, tab=levha)
    s_ = {i: o['sac'] for i, o in K.items() if 'sac' in o}; s_.update({i: 0. for i in atla}); egim_cati(P, ys, sac, eg, 9., KIREMIT[cati], payanda=payanda, kenar=s_); blok(P, H); return P, ys


CARSI_TUR = [0, 0, 0, 0, 1, 2, 5, 7, 8, 9, 3, 12]
def carsi():
    SIL.extend([107192, 107191, 83379, 83380, 83381, 83390, 83393, 99088, 99089, 107195, 51795, 53868, 53867, 53869, 51794, 51792, 51793, 51798, 51799, 53893, 53892, 53891, 53890]); komsu_kur(); o = osm; al = [(266, 446), (285, 430), (306, 437), (318, 448), (327, 460), (368, 478), (374, 489), (409, 494), (403, 529), (424, 532), (432, 524), (422, 555), (406, 558), (362, 552), (326, 551), (318, 536), (296, 521), (283, 511), (268, 497), (268, 485), (277, 472), (272, 456)]; ALAN.append(al); ZEMIN.append(al)
    ada('K1', o(107192), tohum=11, tur=[0, 0, 8, 3]); ada('K2', [(295.0, 461.4), (291.6, 459.5), (288.9, 454.6), (286.6, 446.0), (293.0, 443.5), (295.8, 438.7), (303.8, 441.4), (302.5, 444.6), (299.4, 444.2), (298.6, 448.9), (305.5, 453.3), (305.4, 450.6), (312.0, 451.1), (305.8, 461.7)], tohum=12, tur=[0, 0, 0, 1, 5, 8])
    ada('K3', [(275.5, 443.8), (278.6, 449.4), (281.6, 454.6), (288.3, 467.0), (280.2, 471.6), (277.3, 464.0), (276.1, 457.4), (272.7, 453.5), (270.9, 447.2)], tohum=13, tur=[0, 0, 0, 2, 9, 7], cati=2)
    ada('K4', o(83390), tohum=14, tur=[0, 0, 0, 5, 8, 9], cati=1); ada('K5', o(83393), tohum=15, tur=[0, 5, 9, 1]); ada('K6', [(310.0, 502.0), (312.7, 501.2), (314.3, 499.7), (317.5, 502.5), (327.9, 507.9), (330.7, 509.0), (335.4, 509.4), (341.3, 512.0), (340.3, 515.4), (329.0, 515.1), (323.1, 516.4), (314.8, 515.5)], tohum=16, tur=[0, 0, 0, 0, 8, 1], cati=1, kf=lambda m, n: dict(on=.3) if np.hypot(*(m - (315.9, 501.1))) < 1 else {})          # ortulu sokagin agzi genis kalsin
    ada('K7', o(107195), tohum=17, tur=[0, 8, 5], cati=3); ada('K8', o(51795), tohum=18, tur=[9, 0, 3]); ada('K9', o(53868), tohum=19, tur=[0, 9, 7]); AL = [3, 3, 3, 4, 11, 13, 14]; gun = lambda c, n: dict(tur=AL, kapali=.0) if n[1] > .8 else {}; ada('K10', kf=gun, P=[(319.9, 519.6), (327.3, 520.1), (330.4, 519.8), (337.5, 520.5), (336.2, 533.1), (326.7, 532.1), (322.0, 531.5), (319.5, 525.3)], tohum=20, tur=[0, 0, 9, 8, 12], cati=1); ada('K11', o(51794), tohum=21, tur=[0, 0, 5, 3], kf=gun)
    ada('A1', [(321.6, 536.9), (326.4, 548.9), (333.6, 548.9), (334.1, 538.0)], tohum=31, tur=AL, cati=2); ada('A2', [(337.4, 540.0), (336.7, 549.1), (345.8, 549.8), (346.4, 540.6)], tohum=32, tur=AL); ada('A3', [(351.6, 542.0), (350.8, 549.7), (358.8, 550.5), (359.5, 542.8)], tohum=33, tur=AL, cati=1); ada('A4', [(364.1, 542.8), (363.0, 548.2), (378.7, 552.3), (387.1, 554.0), (388.4, 547.9), (379.9, 546.2)], tohum=34, tur=AL); ada('A5', [(388.8, 549.2), (387.9, 552.6), (405.8, 556.4), (406.6, 553.0)], tohum=35, tur=AL, cati=2)
    ada('A6', o(53891), tohum=36, tur=[3, 4, 13, 0]); ada('A7', o(53890), tohum=37, tur=AL + [6], cati=1); s = 20.1; p0 = dz(316.2, 498.2) + d_T * s; carsi_ek((dz(316.2, 498.2), d_T, s, tutun_kot()[1]))
d_T = yon((316.2, 498.2), (355.4, 512.7))[0]
def tutun_kot(): p0 = dz(316.2, 498.2) + d_T * 20.1; y = round(yk(p0 + dz(-d_T[1], d_T[0]) * .8), 2); return y, y + 5.6
HEP['carsi'] = carsi
