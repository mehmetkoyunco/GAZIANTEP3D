# Hanlarin ortak buyuk parcalari: avlu revaki, gecit, halka cati, dis duvar; ve dukkan gozu. (han_ag.py'nin ustune)
from han_ag import *
from han_esya import KAL, BAKIR, PIRINC, KALAY, KARARMIS
def koy(ad, p, yaw_d, s=1., renk=(1, 1, 1), egim=0., yat=0.):
    """esya dizer. p dunya (3B), yaw_d: esyanin on yonu (plan vektoru; z ekseni). egim: one egilme (rad), yat: yana yatma; s: sayi ya da (x, y, z)"""
    assert ad in KAL, ad; nx, nz = float(yaw_d[0]), float(yaw_d[1]); l = math.hypot(nx, nz); nx, nz = nx / l, nz / l; X, Y, Z = (nz, 0., -nx), (0., 1., 0.), (nx, 0., nz)
    if egim: c, k = math.cos(egim), math.sin(egim); Y, Z = tuple(a * c + b * k for a, b in zip(Y, Z)), tuple(b * c - a * k for a, b in zip(Y, Z))
    if yat: c, k = math.cos(yat), math.sin(yat); X, Y = tuple(a * c + b * k for a, b in zip(X, Y)), tuple(b * c - a * k for a, b in zip(X, Y))
    a, b, c = (s, s, s) if np.ndim(s) == 0 else s; G.M.append((ad, [X[0] * a, X[1] * a, X[2] * a, Y[0] * b, Y[1] * b, Y[2] * b, Z[0] * c, Z[1] * c, Z[2] * c, float(p[0]), float(p[1]), float(p[2])], tuple(renk)))
KISI, DUK = [], []  # KISI: carsi ve hanlardaki sabit insanlar (oyun/yaya.gd _sabit_al); DUK: dukkan onleri (13_yaya.mjs: onlerinde daha cok insan yurur)
def insan(p, bak, klip, tip, esya=0, saat=(8.6, 19.4)):
    """p: ayaklarin yeri (3B), bak: baktigi yon (plan), klip: 12_insan.py'deki hareket, tip: 0 gomlek 1 mont 2 genc 3 yasli 4 takim 5 pardosu 6 tunik 7 kot 8 bluz 11 usta, esya: 1 cekic 2 cay"""
    l = math.hypot(bak[0], bak[1]); KISI.append([round(float(v), 3) for v in (*p, bak[0] / l, bak[1] / l)] + [klip, int(tip), int(esya), *saat])
def lamba(p, guc, tur=0): G.L.append([*map(float, p), float(guc), int(tur)])       # tur 0 hep, 1 gece


def bolum(L, adim, pay=.8): m = max(1, round((L - 2 * pay) / adim)); return [pay + (L - 2 * pay) * (i + .5) / m for i in range(m)], (L - 2 * pay) / m
def dis_duvar(P, ust, kat, gozler=lambda i, d, n, L, a, b: [], renk=(1, 1, 1), atla=(), alt=.9, silme=None, tabii=None):
    """disi sagda cokgen; ust: sayi ya da kose basina"""
    m = len(P)
    for i in range(m):
        if i in atla: continue
        a, b = P[i], P[(i + 1) % m]; d, n, L = yon(a, b); k = max(1, round(L / 5)); y = min(yk(ara(a, b, t)) for t in np.linspace(0, 1, k + 1)) - alt; t = ust if np.ndim(ust) == 0 else (ust[i], ust[(i + 1) % m]); cephe(a, b, y, t, kat, gozler(i, d, n, L, a, b), renk)
        if silme:                                               # sacak altinda tas silme
            for h, o in silme: q = t if np.ndim(t) else (t, t); aa, bb = dz(*a) - d * o, dz(*b) + d * o; dort([u3(aa + n * o, q[0] + h), u3(bb + n * o, q[1] + h), u3(bb + n * o, q[1] + h + .16), u3(aa + n * o, q[0] + h + .16)], tuple(1.05 * v for v in renk), u3(n, 0), kat); dort([u3(a, q[0] + h), u3(b, q[1] + h), u3(bb + n * o, q[1] + h), u3(aa + n * o, q[0] + h)], renk, (0, -1, 0), kat); dort([u3(a, q[0] + h + .16), u3(b, q[1] + h + .16), u3(bb + n * o, q[1] + h + .16), u3(aa + n * o, q[0] + h + .16)], renk, (0, 1, 0), kat)


def korkuluk(a, b, y, tur='ahsap', renk=(.78, .60, .47), h=.95):
    d, n, L = yon(a, b); m = max(2, round(L / (.15 if tur == 'ahsap' else .13)))
    if tur == 'ahsap':
        for v, k in ((h, .07), (.14, .06)): kutu(u3(ara(a, b, .5), y + v), d, (L, k, .06), renk, 'ahsap', G.Y, boyuna=True)
        for i in range(1, m): kutu(u3(ara(a, b, i / m), y + (h + .14) / 2), d, (.034, h - .16, .03), renk, 'ahsap', G.Y)
    else:
        for v in (h, .12): tel(u3(a, y + v), u3(b, y + v), .018, (.08, .08, .085), 5)
        for i in range(0, m + 1): tel(u3(ara(a, b, i / m), y + .12), u3(ara(a, b, i / m), y + h), .008, (.08, .08, .085), 4)


def revak(a, b, y, h, k, kat, der=2.4, g=None, kemer='yuvarlak', uz=None, kork='ahsap', arka='kapi', renk=(1, 1, 1), cam=False, sove=.26, renkler=None, kal=.5, taban='tahta', tavan_='lambri', ayak=None, lamb=1, alt=0., cer=KAH, kiris=True, icyuz=False, oda_=None):
    """avluya bakan kemerli kat: k kemer, arkada der m derin galeri ve oda kapilari. a->b: avlu sagda"""
    d, n, L = yon(a, b); a, b = dz(*a[:2]), dz(*b[:2]); w = L / k; g = g or w - .62; H = h - .55; kb = {'yuvarlak': g / 2, 'sivri': g * .60, 'basik': g * .16}[kemer]; kb = min(kb, H - .5); O = [ac(w * (i + .5), g, y + alt, H - alt, 'cam' if cam else 'bos', kemer, kb, de=kal if not cam else .34, sove=sove, renkler=renkler, kanat=4, cer=cer) for i in range(k)]
    cephe(a, b, y, y + h, kat, O, renk)
    if cam: return
    if icyuz: cephe(b - n * kal, a - n * kal, y, y + h - .12, kat, [dict(o, s=L - o['s'], de=.02, sove=.0) for o in O], tuple(.97 * v for v in renk))      # galeriden bakinca kemerli duvarin arkasi
    a2, b2 = a - n * der, b - n * der; oda = [q for i in range(k) for q in oda_(w * (i + .5), i)] if oda_ else [ac(w * (i + .5) + e, *(z)) for i in range(k) for e, z in (((-w * .20, (1.05, y + .02, 2.25, arka, 'yuvarlak')), (w * .24, (.72, y + .95, 1.35, 'cam', 'yuvarlak'))) if w > 2.4 else ((0, (1.0, y + .02, 2.2, arka, 'yuvarlak')),))]
    if not oda_: [o.update(de=.22, cer=cer, demir=o['tip'] == 'cam') for o in oda]
    cephe(a2, b2, y, y + h, kat, oda, tuple(.97 * v for v in renk)); dort([u3(a, y + .012), u3(b, y + .012), u3(b2, y + .012), u3(a2, y + .012)], (.80, .66, .54) if taban == 'tahta' else renk, (0, 1, 0), taban); dort([u3(a, y + h - .12), u3(b, y + h - .12), u3(b2, y + h - .12), u3(a2, y + h - .12)], (.90, .70, .54), (0, -1, 0), tavan_)
    for i in range(int(L / .8) if kiris else 0): p = a + d * (.4 + .8 * i); kutu(u3(p - n * der / 2, y + h - .19), n, (der, .15, .11), (.80, .62, .48), 'ahsap', G.Y, boyuna=True)
    for p, s in ((a, 1), (b, -1)): dort([u3(p, y), u3(p - n * der, y), u3(p - n * der, y + h), u3(p, y + h)], renk, u3(d, 0) * s, kat)
    if kork: [korkuluk(a + d * (w * (i + .5) - g / 2) - n * .22, a + d * (w * (i + .5) + g / 2) - n * .22, y, kork) for i in range(k)]
    if lamb:
        for i in range(0, k, 2): p = u3(a + d * w * (i + .5) - n * der * .55, y + h - .14); koy('ampul', p, n); lamba(p - dz(0, .55, 0), 5., 1)


def halka_cati(O, I, y, eg=.42, sd=.55, si=.65, kapali=True, renk=KIREMIT[0], payanda=0., sac=(.46, .31, .22), y2=None, ucsac=.35):
    """dis O ve ic I koseleri (ayni sayida, ayni sirada) arasinda, ortada mahyali kiremit cati"""
    m = len(O); O, I = [dz(*p[:2]) for p in O], [dz(*p[:2]) for p in I]; yb = [y] * m if np.ndim(y) == 0 else list(y); W = [np.hypot(*(o - i)) / 2 for o, i in zip(O, I)]; dik = [min(np.hypot(*(O[i] - I[i])), 1e9) for i in range(m)]; R = [(o + i) / 2 for o, i in zip(O, I)]
    def yarim(i, j, A, dis):                                   # bir egimli yuz
        d, nn, L = yon(A[i], A[j]); s = 1 if (A[i] - R[i]) @ nn > 0 else -1; nn = nn * s; e = sd if dis else si; wi, wj = (A[i] - R[i]) @ nn, (A[j] - R[j]) @ nn; ti, tj = 1 + e / wi, 1 + e / wj; pi, pj = R[i] + (A[i] - R[i]) * ti, R[j] + (A[j] - R[j]) * tj; Y0i, Y0j = yb[i] - e * eg, yb[j] - e * eg; q = [u3(pi, Y0i), u3(pj, Y0j), u3(R[j], yb[j] + wj * eg), u3(R[i], yb[i] + wi * eg)]; kiremit(q, (0, 1, 0), d, renk); k = .11; w = [v - dz(0, k, 0) for v in q[:2]]
        if e > .05: dort([w[0], w[1], u3(A[j], yb[j] - k), u3(A[i], yb[i] - k)], sac, (0, -1, 0), 'lambri', U=[((v[0] * d[0] + v[2] * d[1]) / OLCEK, (v[0] * nn[0] + v[2] * nn[1]) / OLCEK) for v in (w[0], w[1], u3(A[j], 0), u3(A[i], 0))]); dort([q[0] + dz(0, .02, 0), q[1] + dz(0, .02, 0), w[1] - dz(0, .05, 0), w[0] - dz(0, .05, 0)], sac, u3(nn, 0), 'ahsap'); tel(u3(pi + nn * .07, Y0i - .03), u3(pj + nn * .07, Y0j - .03), .07, (.40, .41, .42), 8, G.T, .45, .7)
        if payanda and not dis:
            c = max(1, round(L / payanda))
            for t in np.linspace(.4 / L, 1 - .4 / L, c + 1): a = ara(A[i], A[j], t); yy = yb[i] + (yb[j] - yb[i]) * t; kutu(u3(a + nn * e * .48, yy - e * .5), tuple(u3(nn, 0) * .72 + dz(0, .69, 0)), (e * 1.25, .08, .08), sac, 'ahsap', G.Y, Y=tuple(u3(nn, 0) * -.69 + dz(0, .72, 0)), boyuna=True)
    for i in range(m if kapali else m - 1): j = (i + 1) % m; yarim(i, j, O, True); yarim(i, j, I, False)
    if not kapali:
        for i in (0, m - 1): dort([u3(O[i], yb[i] - .1), u3(I[i], yb[i] - .1), u3(R[i], yb[i] + W[i] * eg)], (.95, .92, .88), u3(O[i] - O[1 if i == 0 else m - 2], 0), 'kurkcu')


def gecit(p0, d0, w0, p1, d1, w1, y, uz, kb, kat, kot2=None, tip='yuvarlak', renk=(1, 1, 1), gz0=(), gz1=(), doseme_='bazalt', drenk=(1.3, 1.3, 1.3), kaburga=(), lamb=2, kir=None, guc=9.):
    """tonozlu gecit: p0 dis agiz ortasi, d0 agzin en yonu (yarim en w0), p1 avlu agzi. gz: sol/sag duvar gozleri (y'ye gore)"""
    if d0 @ d1 < 0: d1 = -d1; print('  gecit: agiz yonu cevrildi', p0.round(1))      # yoksa duvarlar capraz kurulur
    a0, b0, a1, b1 = p0 - d0 * w0, p0 + d0 * w0, p1 - d1 * w1, p1 + d1 * w1; ic = (p1 - p0) / np.hypot(*(p1 - p0))
    # a yani: ic yuz b'ye bakar
    for u, v, gz in ((a0, a1, gz0), (b0, b1, gz1)):
        d, n, L = yon(u, v); s = (p0 + p1) / 2 - (u + v) / 2
        if n @ s < 0: u, v = v, u; gz = [dict(o, s=L - o['s']) for o in gz]
        cephe(u, v, y - .3, y + uz, kat, [dict(o, y=o['y'] + y) for o in gz], renk)
    tonoz(a0, a1, b0, b1, y + uz, kb, tip, kat, renk, kaburga=kaburga); zemin([a0, b0, b1, a1], doseme_, drenk, h=.6, kot=y + .02, yon_=d0); L = np.hypot(*(p1 - p0))
    for i in range(lamb): c = p0 + (p1 - p0) * (i + .5) / lamb; koy('ampul', u3(c, y + uz + kb - .05), ic); lamba(u3(c, y + uz + kb - .75), guc, 0)
    qx, qy = kemer_egri(2., kb, tip, 17); yt = y + uz + kb + .55                      # agiz alni: tonoz egrisi ile kapi kemeri arasinda kalan bosluk (yoksa gok gorunur)
    for A_, B_, s_ in ((a0, b0, -1), (a1, b1, 1)):
        for i in range(16): P2 = [ara(A_, B_, (qx[j] + 1) / 2) for j in (i, i + 1)]; dort([u3(P2[0], y + uz + kb + qy[i]), u3(P2[1], y + uz + kb + qy[i + 1]), u3(P2[1], yt), u3(P2[0], yt)], renk, u3(ic * s_, 0), kat)
    ortu([a0, b0, b1, a1], y + uz + kb * .75); return a0, b0, b1, a1
def kes_c(P, i, p0, w0, d0, q1, avlu_i=None): pass
def kesis(p, d, q, e): A = np.array([[d[0], -e[0]], [d[1], -e[1]]]); t = np.linalg.solve(A, dz(*q[:2]) - dz(*p[:2])); return dz(*p[:2]) + dz(*d) * t[0]
def kanatlar(O, I):
    """dis ve ic dortgenden (disi sagda, ayni sira) dort kanadin oturumu: [dis i, dis i+1, ic uzantisi i+1, ic uzantisi i]"""
    R = []
    for i in range(4):
        a, b, c, e = [dz(*O[k % 4][:2]) for k in (i, i + 1, i + 2, i - 1)]; p, q = dz(*I[i][:2]), dz(*I[(i + 1) % 4][:2]); R.append([a, b, kesis(p, q - p, b, c - b), kesis(p, q - p, a, e - a)])
    return R
def avlulu_cati(O, I, y, eg=.40, s=.6, renk=KIREMIT[0], payanda=0.): [kirma(q, y, eg, s, renk, payanda=payanda, gizli=(1, 3)) for q in kanatlar(O, I)]
def engel_kutu(c, d, w, l): d = dz(*d); n = dz(-d[1], d[0]); p = [dz(*c[:2]) + d * (w / 2 * i) + n * (l / 2 * j) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; engel(p, True)
def seritler(P, d, aralik, en, kot, kat, renk, ilk=0.):
    """doseme uzerine paralel tas seritler: d serit yonu; cokgenle kesilir"""
    P = [dz(*p[:2]) for p in P]; d = dz(*d); n = dz(-d[1], d[0]); v = [p @ n for p in P]; q = min(v) + ilk
    while q < max(v):
        for o in (0,):
            K = []
            for e in (q, q + en):
                X = []
                for a, b in zip(P, P[1:] + P[:1]):
                    u, w = a @ n - e, b @ n - e
                    if u * w < 0: X.append((a + (b - a) * u / (u - w)) @ d)
                K.append(sorted(X))
            if len(K[0]) >= 2 and len(K[1]) >= 2: a, b, c, f = K[0][0], K[0][-1], K[1][0], K[1][-1]; m = max(1, round((b - a) / 2.5)); [dort([u3(d * (a + (b - a) * i / m) + n * q, kot), u3(d * (a + (b - a) * (i + 1) / m) + n * q, kot), u3(d * (c + (f - c) * (i + 1) / m) + n * (q + en), kot), u3(d * (c + (f - c) * i / m) + n * (q + en), kot)], renk, (0, 1, 0), kat) for i in range(m)]
        q += aralik
def cadir(c, d, w, l, y, y1, renk=(.05, .05, .055), direk=(.80, .52, .34)):
    """kara kil cadir: ortasi yuksek, etekleri sarkik, ahsap direkli"""
    d = dz(*d); n = dz(-d[1], d[0]); m, k = 14, 10; f = lambda u, v: u3(c + d * (u * w / 2) + n * (v * l / 2), y + (y1 - y) * max(0, 1 - (abs(u) ** 2.2 + abs(v) ** 2.2) ** .62) ** .8 - .16 * (abs(math.sin(u * 7.5)) * abs(v) ** 6 + abs(math.sin(v * 6)) * abs(u) ** 6)); U, W = np.linspace(-1, 1, m + 1), np.linspace(-1, 1, k + 1)
    for i in range(m):
        for j in range(k): P = [f(U[i], W[j]), f(U[i + 1], W[j]), f(U[i + 1], W[j + 1]), f(U[i], W[j + 1])]; [dort(q, renk if s > 0 else (.30, .235, .19), (0, s, 0), 'cuval', ozel=KUMAS, puruz=1.) for s in (1, -1) for q in (P[:3], [P[0], P[2], P[3]])]
    for u, v in [(a, b) for a in (-.82, 0, .82) for b in (-.80, .80)] + [(0, 0)]: p = f(u, v); kutu(u3(p[[0, 2]], (p[1] + y - 3.) / 2), d, (.12, p[1] - y + 3., .12), direk, 'ahsap'); u and kutu(u3(p[[0, 2]] * .5 + f(0, v)[[0, 2]] * .5, y - .06), d, (w * .41, .09, .07), direk, 'ahsap', boyuna=True)
    ortu([c + d * (a * w / 2) + n * (b * l / 2) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], y); [(koy('ampul', u3(c + d * (a * w * .36) + n * (b * l * .3), y + .05), n), lamba(u3(c + d * (a * w * .36) + n * (b * l * .3), y - .55), 7, 1)) for a in (-1, 0, 1) for b in (-1, 1)]
def sac_sundurma(a, b, ya, yb, on, dus=.45, renk=(.62, .64, .66), etek=None, adim=2.4, uc=True):
    """duvar boyu sac sundurma: demir payanda, oluk; etek: on yuzde bez rengi"""
    d, n, L = yon(a, b); k = max(1, round(L / adim)); f = lambda t, q, e=0.: u3(ara(a, b, t) + n * on * q, ya + (yb - ya) * t - dus * q - e)
    for i in range(k):
        s, t = i / k, (i + 1) / k; U = [(s * L / OLCEK, 0), (t * L / OLCEK, 0), (t * L / OLCEK, on / OLCEK), (s * L / OLCEK, on / OLCEK)]; dort([f(s, 0), f(t, 0), f(t, 1), f(s, 1)], renk, (0, 1, 0), 'sac', U=U); dort([f(s, 0, .03), f(t, 0, .03), f(t, 1, .03), f(s, 1, .03)], tuple(.8 * v for v in renk), (0, -1, 0), 'sac', U=U); etek and [dort([f(s, 1.02), f(t, 1.02), f(t, 1.02, .32), f(s, 1.02, .32)], etek, u3(n, 0) * q, DUZ, ozel=KUMAS, puruz=.9) for q in (1, -1)]
    for i in range(k + 1): t = min(max(i / k, .02), .98); tel(f(t, 0, .75), f(t, .92, .05), .02, (.14, .14, .15), 5); tel(f(t, 0, .06), f(t, 1, .06), .02, (.14, .14, .15), 5)
    tel(f(0, 1.04, .02), f(1, 1.04, .02), .06, (.40, .41, .42), 8, G.T, .45, .4)
def cephe_dukkan(a, b, S, y1, tur, R, g=2.5, h=2.65, de=2.7, on=.8, levha=True, kapali=.12, ust=None, tek=None):
    """cephe duvarindaki dukkan gozleri: S'deki yerler (a'dan metre). donus: duvar gozleri ve sonra cagrilacak isler"""
    d, n, L = yon(a, b); O, I = [], []
    for i, s in enumerate(S):
        c = dz(*a[:2]) + d * s; y = max(yk(c + d * x + n * .3) for x in (-g / 2, 0, g / 2)) + .07; t = int(R.choice(tur)); k = R.random(); lv = levha
        if tek and i in tek: t, lv = tek[i]; k = .5
        if y + h + .5 > (y1 if np.ndim(y1) == 0 else y1[0] + (y1[1] - y1[0]) * s / L): continue                                   # yamacta: duvar burada dukkana yetmiyor
        O.append(ac(s, g, y, h, 'bos', None, de=.30, ic=(.95, .93, .9))); I.append((c, d, n, g, g + .34, y, h, de, t, 'kapali' if k < kapali else 'camli' if k > .85 and t not in (3, 4, 10, 11, 13) else 'acik', on, lv, ust))
    return O, I


# ---------------------------------------------------------------- capraz tonozlu salon, kaburga, alinlik, gecit, tac kapi (Zincirli Bedesten, Inceoglu, Gumruk)
def _yay(q, tip='sivri'): return max(0., 1 - abs(q) ** 1.6) ** .62 if tip == 'sivri' else math.sqrt(max(0., 1 - q * q))
def _ters(k, tip): k = min(max(k, 0.), 1.); return (1 - k ** (1 / .62)) ** (1 / 1.6) if tip == 'sivri' else math.sqrt(max(0., 1 - k * k))
def arka_alin(c, d, nic, y, wv, uz, kb, tip, g, uz2, kb2, tip2, kat, renk=(1, 1, 1)):
    """gecidin icinden gorunen duvar arkasi: tonoz egrisi (yarim en wv, uzengi uz, boy kb) ile kapi acikligi (en g, uz2, kb2) arasi"""
    X = np.unique(np.r_[np.linspace(-wv, wv, 25), -g / 2, g / 2, np.linspace(-g / 2, g / 2, 17)]).round(4)
    for a, b in zip(X, X[1:]):
        if b - a < 1e-3: continue
        ic_ = abs(a + b) / 2 < g / 2; T = [y + uz + kb * _yay(x / wv, tip) for x in (a, b)]; B = [min(y + uz2 + kb2 * _yay(max(-1., min(1., x / (g / 2))), tip2), t) if ic_ else y - .05 for x, t in zip((a, b), T)]
        if max(T[0] - B[0], T[1] - B[1]) > .004: dort([u3(c + d * a, B[0]), u3(c + d * b, B[1]), u3(c + d * b, T[1] + .12), u3(c + d * a, T[0] + .12)], renk, u3(nic, 0), kat)
def capraz(a0, a1, b0, b1, ys, h1, h2, kat='kurkcu', renk=(1, 1, 1), pay=.1, m=6, k=6, yan=2, tip='sivri'):
    """dort kose arasinda capraz tonoz (alttan gorunur). a0->a1 sol, b0->b1 sag uzengi cizgisi; ys: uzengi kotu (bas, son); h1 enine, h2 yan kemerin boyu; pay: yan kemerin iki ucundaki ayak payi"""
    ys = ys if np.ndim(ys) else (ys, ys); a0, a1, b0, b1 = (dz(*p[:2]) for p in (a0, a1, b0, b1)); W = float(np.hypot(*(b0 - a0))); L = float(np.hypot(*((a1 + b1 - a0 - b0) / 2))); e = .5 - pay
    V = sorted({0., 1., .5} | {round(.5 + s * e * math.cos(math.pi / 2 * i / k), 6) for i in range(k + 1) for s in (-1, 1)}); t = np.linspace(-1, 1, 201); uzn = lambda w, h: np.r_[0, np.cumsum(np.hypot(np.diff(t) * w, np.diff([h * _yay(q, tip) for q in t])))]; S1, S2 = uzn(W / 2, h1), uzn(e * L, h2)
    f = lambda v, q, h: u3(ara(ara(a0, a1, v), ara(b0, b1, v), (q + 1) / 2), ys[0] + (ys[1] - ys[0]) * v + h); o = f(.5, 0, -.4)
    def sira(v): w = (v - .5) / e; hh = h2 * _yay(w, tip) if abs(w) < 1 else 0.; qs = _ters(hh / h1, tip); c = [qs * math.cos(math.pi / 2 * i / m) for i in range(m + 1)]; return v, hh, qs, [-q for q in c] + c[:-1][::-1], float(np.interp(w, t, S2))
    R_ = [sira(v) for v in V]
    for (v0, g0, q0, Q0, u0), (v1, g1, q1, Q1, u1) in zip(R_, R_[1:]):
        for i in range(2 * m): P = [(v0, Q0[i]), (v0, Q0[i + 1]), (v1, Q1[i + 1]), (v1, Q1[i])]; X = [f(v, q, h1 * _yay(q, tip)) for v, q in P]; dort(X, renk, o - sum(X) / 4, kat, U=[(v * L / OLCEK, float(np.interp(q, t, S1)) / OLCEK) for v, q in P])
        if g0 + g1 > 0:
            for s in (-1, 1):
                for i in range(yan): P = [(v0, s * (1 - (1 - q0) * i / yan), g0, u0), (v0, s * (1 - (1 - q0) * (i + 1) / yan), g0, u0), (v1, s * (1 - (1 - q1) * (i + 1) / yan), g1, u1), (v1, s * (1 - (1 - q1) * i / yan), g1, u1)]; X = [f(v, q, h) for v, q, h, _ in P]; dort(X, renk, o - sum(X) / 4, kat, U=[(q * W / 2 / OLCEK, u / OLCEK) for v, q, h, u in P])


def lunet(a, b, ys, h2, pay=.1, kat='kurkcu', renk=(1, 1, 1), pencere=True, ic=.26, de=.15, tip='sivri', cer=(1.0, .78, .56), cam=(.80, .84, .82), ozel=SEFFAF):
    """yan kemerin altindaki duvar ve ahsap dograma pencere. a->b: gorunen yuz sagda"""
    ys = ys if np.ndim(ys) else (ys, ys); d, n, L = yon(a, b); w = (.5 - pay) * L; c = (dz(*a[:2]) + dz(*b[:2])) / 2; yc = (ys[0] + ys[1]) / 2; eg = (ys[1] - ys[0]) / L; f = lambda x, v, q=0.: u3(c + d * x - n * q, yc + eg * x + v); N3 = u3(n, 0); ex, ey = kemer_egri(2 * w, h2, tip, 13); D = [(x, h2 + v) for x, v in zip(ex, ey)]
    if not pencere: dort([f(*p) for p in D], renk, N3, kat); return
    tb = .16; ih = h2 - ic * 1.25 - tb; iw = w - ic; ex, ey = kemer_egri(2 * iw, ih, tip, 13); I = [(x, tb + ih + v) for x, v in zip(ex, ey)]; dort([f(-w, 0), f(w, 0), f(iw, tb), f(-iw, tb)], renk, N3, kat); dort([f(-iw, tb), f(iw, tb), f(iw, tb, de), f(-iw, tb, de)], renk, (0, 1, 0), kat)
    for p, q, r, s in zip(D, D[1:], I[1:], I): dort([f(*p), f(*q), f(*r), f(*s)], renk, N3, kat); dort([f(*s), f(*r), f(*r, de), f(*s, de)], renk, f(0, h2 * .3) - f(*r), kat); j = lambda v: (v[0] * .92, tb + (v[1] - tb) * .93); dort([f(*s, .03), f(*r, .03), f(*j(r), .03), f(*j(s), .03)], cer, N3, 'ahsap', ag=G.Y)
    dort([f(*p, de) for p in I], cam, N3, DUZ, ozel=ozel, puruz=.25); [kutu(f(x, v, de - .07), d, by, cer, 'ahsap', G.Y, boyuna=bo) for x, v, by, bo in ((0, tb + ih / 2, (.075, ih, .06), False), (0, tb + .05, (2 * iw, .10, .06), True), (0, tb + ih * .36, (2 * iw * .97, .065, .055), True))]
    for s in (-1, 1): p, q = f(0, tb + ih * .36, de - .075), f(s * iw * .60, tb + ih * .74, de - .075); e = q - p; l = np.linalg.norm(e); e = e / l; kutu((p + q) / 2, d, (.06, l, .05), cer, 'ahsap', G.Y, Y=tuple(e))


def kaburga_(p, q, ys, h1, ax, en=.62, on=.24, kat='kurkcu', renk=(1, 1, 1), tip='sivri', m=8, y0=None):
    """p-q arasinda takviye kemeri; y0: ayaklarin indigi kot"""
    p, q, ax = dz(*p[:2]), dz(*q[:2]), dz(*ax); W = float(np.hypot(*(q - p))); e = (q - p) / W; c = (p + q) / 2; T_ = [-math.cos(math.pi / 2 * i / m) for i in range(m + 1)]; T_ = T_ + [-t for t in T_[:-1][::-1]]; f = lambda x, h, a: u3(c + e * x + ax * a, ys + h); D = [(t * W / 2, h1 * _yay(t, tip)) for t in T_]; I = [(t * (W / 2 - on), (h1 - on * 1.1) * _yay(t, tip)) for t in T_]; o = f(0, 0, 0); u = 0.
    for i in range(2 * m):
        l = math.hypot(I[i + 1][0] - I[i][0], I[i + 1][1] - I[i][1]); r = tuple((1.05 if i % 2 else .96) * v for v in renk); X = [f(*I[i], -en / 2), f(*I[i + 1], -en / 2), f(*I[i + 1], en / 2), f(*I[i], en / 2)]; dort(X, r, o - sum(X) / 4, kat, U=[(0, u / OLCEK), (0, (u + l) / OLCEK), (en / OLCEK, (u + l) / OLCEK), (en / OLCEK, u / OLCEK)]); u += l; [dort([f(*D[i], s * en / 2), f(*D[i + 1], s * en / 2), f(*I[i + 1], s * en / 2), f(*I[i], s * en / 2)], r, u3(ax * s, 0), kat) for s in (-1, 1)]
    if y0 is not None: [(kutu(u3(v + e * s * on / 2, (y0 + ys) / 2), ax, (en, ys - y0, on), renk, kat), kutu(u3(v + e * s * (on / 2 + .02), ys - .09), ax, (en + .10, .15, on + .10), tuple(1.05 * k for k in renk), kat)) for v, s in ((p, 1), (q, -1))]


def alinlik(a, b, y0, ys, h1, kat='kurkcu', renk=(1, 1, 1), delik=None, de=.3, tip='sivri'):
    """salonun kemer bicimli uc duvari (y0'dan tonoza kadar); a->b: gorunen yuz sagda; delik: (en, alt, boy, kemer boyu)"""
    d, n, L = yon(a, b); c = (dz(*a[:2]) + dz(*b[:2])) / 2; f = lambda x, v, q=0.: u3(c + d * x - n * q, v); X = {round(-math.cos(math.pi / 2 * i / 9) * s * L / 2, 5) for i in range(10) for s in (-1, 1)}; ust = lambda x: ys + h1 * _yay(2 * x / L, tip); alt = lambda x: y0
    if delik: g, dy, dh, kb = delik; alt = lambda x: dy + dh - kb * (1 - _yay(2 * x / g, tip)); K_ = sorted({round(-math.cos(math.pi / 2 * i / 7) * s * g / 2, 5) for i in range(8) for s in (-1, 1)}); X = {x for x in X if abs(x) > g / 2 + .02} | set(K_)
    X = sorted(X)
    for x0, x1 in zip(X, X[1:]): m = (x0 + x1) / 2; k = alt if delik and abs(m) < delik[0] / 2 else (lambda x: y0); dort([f(x0, k(x0)), f(x1, k(x1)), f(x1, ust(x1)), f(x0, ust(x0))], renk, u3(n, 0), kat)
    if delik:
        for x0, x1 in zip(K_, K_[1:]): dort([f(x0, alt(x0)), f(x1, alt(x1)), f(x1, alt(x1), de), f(x0, alt(x0), de)], renk, f(0, dy) - f(x0, alt(x0)), kat)
        for s in (-1, 1): x = s * g / 2; dort([f(x, y0), f(x, dy + dh - kb), f(x, dy + dh - kb, de), f(x, y0, de)], renk, u3(d, 0) * -s, kat)


def gecit_e(p0, p1, d0, w, y0, y1, uz, kb, kat='kurkcu', renk=(1, 1, 1), tip='sivri', gz=((), ()), lamb=1, isik=.22, zem=('bazalt', (1.3, 1.3, 1.3)), d1=None):
    """egimli gecit: p0 dis agiz, p1 ic agiz (plan orta noktalari), d0/d1 agizlarin en yonu, w yarim en; taban araziye oturur"""
    p0, p1 = dz(*p0[:2]), dz(*p1[:2]); d1 = d0 if d1 is None else (d1 if d0 @ d1 >= 0 else -d1); a0, b0, a1, b1 = p0 - d0 * w, p0 + d0 * w, p1 - d1 * w, p1 + d1 * w; o = (p0 + p1) / 2
    for u, v, gz_ in ((a0, a1, gz[0]), (b0, b1, gz[1])):
        d, n, L = yon(u, v); yu, yv = y0, y1
        if n @ (o - (u + v) / 2) < 0: u, v, yu, yv = v, u, y1, y0; gz_ = [dict(g, s=L - g['s']) for g in gz_]
        cephe(u, v, (yu - .4, yv - .4), (yu + uz, yv + uz), kat, [dict(g, y=g['y'] + yu + (yv - yu) * g['s'] / L) for g in gz_], renk)
    tonoz(a0, a1, b0, b1, (y0 + uz, y1 + uz), kb, tip, kat, renk); zem and zemin([a0, b0, b1, a1], zem[0], zem[1], h=.6, yon_=d0); ic = (p1 - p0) / np.hypot(*(p1 - p0))
    for i in range(lamb): t = (i + .5) / lamb; c = p0 + (p1 - p0) * t; v = y0 + (y1 - y0) * t + uz + kb; koy('ampul', u3(c, v - .05), ic); lamba(u3(c, v - .75), 9., 0)
    ortu([a0, b0, b1, a1], (y0 + y1) / 2 + uz + kb * .75, isik); return a0, b0, b1, a1


def tackapi(c, d, n, y, w, h, g, gh, kb, yazi=None, t=.5, de=.65, kat='pursefa', renk=(1, 1, 1), tip='sivri', sove=.46, renkler=None, fener=True, zincir=False, ortu_=True, yen=2.4):
    """duvardan one cikan tac kapi: c duvar cizgisinde orta (plan), y esik kotu, w x h blok, g x gh aciklik"""
    c, d, n = dz(*c[:2]), dz(*d), dz(*n); f = lambda x, v, q=0.: u3(c + d * x + n * q, v); cephe(c - d * w / 2 + n * t, c + d * w / 2 + n * t, y - .9, y + h, kat, [ac(w / 2, g, y - .05, gh, 'bos', tip, kb, de=t + de, sove=sove, renkler=renkler or [(1.6, 1.6, 1.65, 'bazalt'), (1.05, 1.03, 1.0, 'pursefa')], on=.03)], renk)
    cephe(c - d * w / 2 - n * .1, c - d * w / 2 + n * t, y - .9, y + h, kat, (), renk); cephe(c + d * w / 2 + n * t, c + d * w / 2 - n * .1, y - .9, y + h, kat, (), renk); cephe(c + d * w / 2 - n * .1, c - d * w / 2 - n * .1, y + h - 3., y + h, kat, (), renk); dort([f(-w / 2, y + h, t), f(w / 2, y + h, t), f(w / 2, y + h, -.1), f(-w / 2, y + h, -.1)], renk, (0, 1, 0), kat)
    for v, o, k in ((h - .02, .20, .16), (h - .19, .12, .18), (h - .62, .07, .12)): kutu(f(0, y + v, (t - .1) / 2 + .0), d, (w + 2 * o, k, t + .1 + 2 * o), tuple(1.04 * q for q in renk), kat)
    if yazi is not None: tabela(f(0, y + gh + sove + .52, t + .05), d, n, yen, .46, yazi, (.93, .90, .84)); kutu(f(0, y + gh + sove + .52, t + .01), d, (yen + .3, .68, .06), tuple(1.06 * q for q in renk), 'mermer')
    if fener: [(koy('fener', f(q * (g / 2 + sove + .32), y + gh * .74, t), n, 1.25), lamba(f(q * (g / 2 + sove + .32), y + gh * .70, t + .6), 11, 1)) for q in (-1, 1)]
    if zincir:
        for q in (-1, 1): N_ = [f(q * (g / 2 - .02), y + 2.5 - .30 * math.sin(math.pi * s) - 1.55 * s * s * .6, t - .10 - .9 * s) for s in np.linspace(0, 1, 13)]; [tel(u, v, .017 if i % 2 else .026, (.22, .21, .20), 5, metal=.7) for i, (u, v) in enumerate(zip(N_, N_[1:]))]
    ortu_ and ortu([(c + d * x + n * q)[:2] for x, q in ((-g / 2, t), (g / 2, t), (g / 2, 0), (-g / 2, 0))], y + gh - .4)
