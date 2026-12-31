# Gaziantep'in tarihi hanlari, Zincirli Bedesten ve Bakircilar Carsisi: fotograflardan (indirilen/foto_han, foto, foto_sokak) ve haritadaki oturumlarindan.
#   python -I -X utf8 araclar/17_han.py <veri> <oyun/veri> [yalniz: ad,ad]
# Cikis: veri/han_ham.bin (18_han_isik.mjs isigini hesaplar, 19_han_yaz.py oyuna yazar), veri/han_alan.json (4_sehir.mjs: kaldirilan binalar, carpisma, yollar, meydan). veri/yuk5.i16 icinde avlular duzlenir (asli veri/han_yuk.npz)
import sys, os, json, time; sys.path.insert(0, 'araclar')
from han_yapi import *
import han_yapi; from han_yapi import _yay, _ters
V, O_ = sys.argv[1:3]; SEC = sys.argv[3].split(',') if len(sys.argv) > 3 else None; t0 = time.time(); log = lambda *a: print(f'{time.time() - t0:5.1f} sn', *a, flush=True)
D_ = np.fromfile(f'{V}/dugum.f32', '<f4').reshape(-1, 2); bs = np.fromfile(f'{V}/yol_bas.i32', '<i4'); rf = np.fromfile(f'{V}/yol_ref.i32', '<i4'); osm = lambda i: [tuple(map(float, q)) for q in D_[rf[bs[i]:bs[i + 1] - 1]]]
SIL, EK, YOL, MEYDAN, ALAN, ZEMIN, ORT, KAYDIR, NOKTA, ARABA, AGAC = [], [], [], [], [], [], [], [], [], [], []           # haritadan kaldirilan binalar, carpisma cokgenleri, yeni yaya yollari, avlular, sabit alanlar
# ---------------------------------------------------------------- arazi: asli saklanir, avlular duzlenir
UX, UZ, N5 = -13200, -12300, 4801; KUT = [(60, 50, 470, 880), (-1190, 470, -1040, 620)]; Y5 = np.memmap(f'{V}/yuk5.i16', '<i2', 'r+', shape=(N5, N5)); dil = [np.s_[(z0 - UZ) // 5:(z1 - UZ) // 5 + 1, (x0 - UX) // 5:(x1 - UX) // 5 + 1] for x0, z0, x1, z1 in KUT]; hf = f'{V}/han_yuk.npz'
if not os.path.exists(hf): np.savez(hf, *[np.array(Y5[d]) for d in dil])
HAM = np.load(hf); GRID = [HAM[f'arr_{i}'].astype(float) * .02 for i in range(len(dil))]
def bolge(x, z): return next(i for i, (x0, z0, x1, z1) in enumerate(KUT) if x0 <= x <= x1 and z0 <= z <= z1)
def yer(x, z):
    x, z = np.asarray(x, float), np.asarray(z, float); mx, mz = float(np.mean(x)), float(np.mean(z)); i = next((i for i, (x0, z0, x1, z1) in enumerate(KUT) if x0 <= mx <= x1 and z0 <= mz <= z1), None)
    if i is not None: return ornek(GRID[i], KUT[i][0], KUT[i][1], 5., x, z)
    a, c = int((x.min() - UX) // 5) - 1, int((z.min() - UZ) // 5) - 1; e, f = int((x.max() - UX) // 5) + 3, int((z.max() - UZ) // 5) + 3; return ornek(np.array(Y5[c:f, a:e]).astype(float) * .02, UX + a * 5., UZ + c * 5., 5., x, z)      # duzlenmeyen cevre
import han_ag; han_ag.yer = yer
def duzle(P, kot):
    """cokgenin degdigi butun arazi karelerinin koselerini kot'a getirir (sayi ya da f(x, z))"""
    P = np.asarray(P, float); i = bolge(*P.mean(0)); x0, z0 = KUT[i][:2]; g = GRID[i]; q = []
    for t in np.linspace(0, 1, 60): q.append(P + (np.roll(P, -1, 0) - P) * t)
    lo, hi = P.min(0), P.max(0); X, Z = np.meshgrid(np.arange(lo[0], hi[0], .5), np.arange(lo[1], hi[1], .5)); m = icinde(P, X, Z); q.append(np.column_stack([X[m], Z[m]])); q = np.concatenate(q); k = np.unique(np.floor((q - [x0, z0]) / 5).astype(int), axis=0); no = np.unique(np.concatenate([k + [a, b] for a in (0, 1) for b in (0, 1)]), axis=0)
    for a, b in no: g[b, a] = kot if np.ndim(kot) == 0 and not callable(kot) else kot(x0 + a * 5., z0 + b * 5.)
def yeni_yol(ad, P, g=None, bag=None, **t):
    """bag: caddenin ortasindaki kose; oradan P[0]'a kadar yol agina baglanir ama asfaltin ustune doseme cizilmez"""
    if bag is not None: YOL.append(dict(ad=ad, p=[round(float(v), 2) for q in (bag, P[0]) for v in q[:2]], t={'highway': 'pedestrian', 'surface': 'paving_stones', 'name': ad, **t}, g=g, gizli=1))
    YOL.append(dict(ad=ad, p=[round(float(v), 2) for q in P for v in q[:2]], t={'highway': 'pedestrian', 'surface': 'paving_stones', 'name': ad, **t}, g=g))
def park(p, d, *tip): ARABA.append((p[0], p[1], d[0], d[1], *tip))                      # park etmis araba: yeri, burnunun yonu, tipi (0 sedan .. 5 minibus)
def blok(P, h=6., ust=None): ORT.append((P, min(yk(p) for p in P) - 1.5, ust or min(yk(p) for p in P) + h - .5)); EK.append(dict(t={'building': 'yes', 'building:levels': '2'}, r=[round(float(v), 3) for p in P for v in p[:2]], h=h))


# ================================================================ KURKCU HANI (1890)
TAS, TAS2, GRI, DEMIR = (1, 1, 1), (.94, .93, .92), (.50, .54, .56), (.62, .62, .60); AK, KARA = (1.06, 1.05, 1.04), (.92, .94, .98)
def kurkcu():
    SIL.extend([51796, 53894]); A, B_, D, E = (407.7, 494.8), (373.5, 490.3), (366.2, 490.6), (362.3, 520.1); G_, H, SE, SW = dz(379.4, 499.0), dz(397.0, 501.3), dz(394.35, 521.5), dz(376.8, 519.1)
    P = [dz(*p) for p in (D, E, (376.4, 522.0), (376.2, 528.2), (389.3, 530.1), (389.8, 526.7), (393.6, 527.2), (403.3, 528.4), A, B_)]; d, n, L = yon(D, E); s = 17.6; p0 = P[0] + d * s; y = round(yk(p0 + n * 1.2), 2); da, na, La = yon(SW, G_); t = ((p0 - SW) @ da) - .6; p1 = SW + da * t
    duzle([G_, H, SE, SW], y); duzle([p0 + n * .5 - d * 2, p0 + n * .5 + d * 2, p1 + da * 2, p1 - da * 2], y); K = 'kurkcu'; y1, UST = y + 4.55, y + 8.7
    # dis duvarlar: bati yuzu (kapi), oteki yuzler
    kapi = ac(s, 3.5, y - .05, 4.35, 'bos', 'basik', 1.15, de=.75, sove=.62, sk='pursefa', renkler=[KARA_T + ('bazalt',), AK_T + ('pursefa',)], on=.03)
    def g(i, dd, nn, LL, a, b):
        if i == 0: return [kapi] + [ac(q, .95, y1 + .75, 1.55, 'cam', 'basik', de=.30, demir=True, sove=.20, cer=(.50, .40, .33)) for q in (s - 1.05, s + 1.05)] + [ac(q, .8, y1 + .9, 1.3, 'cam', 'basik', de=.30, demir=True, sove=.16, cer=(.50, .40, .33)) for q in (3.2, 7.4, 11.6, 24.4, 28.2)] + [ac(q, 2.5, yk(a + dd * q + nn * .5) + .05, 2.7, 'kepenk', None, de=.25, cer=c, goz_=(1, 5), kanat=3) for q, c in ((10.4, KAH), (28.2, KAH))] + KD[0]
        if i in (7, 8, 9): return [ac(q, .85, y1 + .9, 1.35, 'cam', 'basik', de=.30, demir=True, sove=.16) for q in bolum(LL, 3.6)[0]] + [ac(q, .45, y + 2.6, .55, 'cam', None, de=.25, demir=True) for q in bolum(LL, 5.2)[0]]
        return [ac(q, .75, y1 + .8, 1.3, 'cam', 'basik', de=.28, demir=True) for q in bolum(LL, 4.)[0]] if LL > 5 else []
    KD = cephe_dukkan(P[0], P[1], [3.4, 6.9, 24.6], UST, [3, 9], np.random.default_rng(61), g=2.5, h=2.7, de=3.0, on=.85, kapali=0, tek={0: (0, True), 1: (9, True), 2: (3, True)}); dis_duvar(P, UST, K, g, silme=[(-.42, .10)]); R = np.random.default_rng(62)
    for a_ in KD[1]: c_, d_, n_, g_, w_, y_, h_, de_, t_, ac_, on_, lv_, u_ = a_; dukkan(c_, d_, n_, g_, w_, y_, h_, de_, t_, R, ac_, on=on_, tab=lv_, ust=u_)
    for u_, v_ in ((1.4, s - 3.7), (s + 5.6, L - .5)): a_, b_ = P[0] + d * u_, P[0] + d * v_; sac_sundurma(a_, b_, yk(a_ + n) + 3.95, yk(b_ + n) + 3.95, 2.1)
    q_ = p0 + d * 4.7 + n * .55; tezgah(q_, d, n, 2.1, .9, yk(q_), R, 3); engel_kutu(q_, d, 2.1, .9); sundurma(p0 + d * 4.7, d, n, 2.3, y + 3.5, 1.9, .55, (.90, .50, .24), etek=.35)
    # kapinin iki yaninda koyu-acik tas kusak, ustunde oyma konsollar, istiridye korniş, kitabe (foto kurkcu/03, 04)
    f = lambda x, v, o=0.: u3(p0 + d * x + n * o, v)
    for k in range(9):
        v = y + .05 + k * .46; r = KARA_T if k % 2 == 0 else AK_T
        for q in (-1, 1): x0, x1 = sorted((q * 2.38, q * 3.55)); dort([f(x0, v, .022), f(x1, v, .022), f(x1, v + .46, .022), f(x0, v + .46, .022)], r, u3(n, 0), 'bazalt' if k % 2 == 0 else 'pursefa'); [dort([f(x, v, .022), f(x, v + .46, .022), f(x, v + .46, 0), f(x, v, 0)], r, u3(d, 0) * (1 if x > 0 else -1), 'bazalt' if k % 2 == 0 else 'pursefa') for x in ((x1,) if q > 0 else (x0,))]
    for v, r, kt_ in ((y1 + .02, KARA_T, 'bazalt'), (y1 + .34, AK_T, 'pursefa')): kutu(f(0, v + .16, .012), d, (6.6, .32, .05), r, kt_)
    for x in (-2.2, 2.2): kutu(f(x, y1 + 1.05, .16), d, (.34, .42, .34), AK_T, 'pursefa'); kutu(f(x, y1 + 1.32, .20), d, (.44, .14, .42), AK_T, 'pursefa'); kutu(f(x, y1 + .72, .10), d, (.26, .26, .22), AK_T, 'pursefa')
    kutu(f(0, y1 + 2.95, .12), d, (2.7, .16, .26), AK_T, 'pursefa'); kutu(f(0, y1 + 2.74, .07), d, (2.5, .26, .16), AK_T, 'pursefa'); kutu(f(0, y1 + 1.45, .03), d, (.62, .86, .08), AK_T, 'pursefa'); kutu(f(0, y1 + 1.45, .075), d, (.44, .62, .02), (.86, .85, .82), 'mermer')
    for k in range(8): c = f(-1.17 + k * .334, y1 + 3.05, .12); han_yapi_istiridye(c, d, n)
    tabela(f(0, y + 4.78, .07), d, n, 3.4, .42, 18)
    # gecit
    kp = lambda q, k=1.0: ac(q, k, .02, 2.25, 'kapi', 'yuvarlak', de=.22, cer=GRI, demir=False)
    gecit(p0 - n * .7, d, 1.95, p1, -da, 1.95, y, 2.45, 1.75, K, tip='sivri', gz0=[kp(3.2), kp(9.6)], gz1=[kp(4.6), ac(8.6, 1.5, .9, 1.4, 'cam', 'yuvarlak', de=.25, demir=True)], kaburga=(.33, .66), lamb=3); arka_alin(p0 - n * .752, d, -n, y, 1.95, 2.45, 1.75, 'sivri', 3.5, 3.15, 1.15, 'yuvarlak', K); arka_alin(p1 - na * .552, da, -na, y, 1.95, 2.45, 1.75, 'sivri', 3.6, 2.30, 1.7, 'sivri', K)
    # avlu yuzleri: zemin kat ve ust revak
    AV = [SW, G_, H, SE]
    for i, k in ((0, 4), (1, 5), (2, 5), (3, 4)):
        a, b = AV[i], AV[(i + 1) % 4]; d2, n2, L2 = yon(a, b); w = L2 / k; O = []
        if i == 3: cephe(a, b, y - .4, UST, K, [ac(q, .9, y + 1., 1.4, 'cam', 'yuvarlak', demir=True) for q in (3., 6.2, 14.)] + [ac(9.6, 1.3, y, 2.4, 'kapi', 'yuvarlak', cer=GRI)] + [ac(q, .8, y1 + .9, 1.3, 'cam', 'basik', demir=True) for q in (2.4, 6., 9.6, 13.2, 16.2)], TAS); continue
        for j in range(k):
            for e, tip in ((-.25, 0), (.25, 1)):
                q = (j + .5 + e) * w
                if i == 0 and abs(q - t) < 2.4: continue
                if (j * 2 + tip + i) % 3 == 0: O.append(ac(q, 1.12, y + .02, 2.35, 'kapi', 'yuvarlak', de=.24, cer=GRI, goz_=(1, 2), ustcam=False, sove=.20))
                else: O.append(ac(q, .98, y + .78, 1.62, 'cam', 'yuvarlak', de=.26, demir=True, demir_renk=DEMIR, cer=(.80, .79, .74), sove=.18))
            if not (i == 0 and abs((j + .5) * w - t) < 2.2): O.append(ac((j + .5) * w, .46, y + 3.25, .56, 'cam', None, de=.22, demir=True))
        if i == 0: O.append(ac(t, 3.6, y - .05, 4.05, 'bos', 'sivri', 1.7, de=.55, sove=.42, sk='bazalt', renkler=[(1.5, 1.5, 1.5), (1.25, 1.25, 1.25)]))
        cephe(a, b, y - .4, y1, K, O, TAS); revak(a, b, y1, UST - y1, k, K, 2.5, w - .72, 'sivri', arka='kapi', sove=.0, cer=GRI)
        for q in range(1, k): p = a + d2 * w * q; T_ = G.T; T_.boru(u3(p + n2 * .09, y + .1), u3(p + n2 * .09, UST - .2), .055, (.44, .50, .55), 8, puruz=.5, metal=.5) if q % 2 == 1 else None
    r = KIREMIT[1]; kirma([D, E, (376.4, 522.0), (380.4, 491.2)], UST, .40, .5, r); kirma([A, D, (365.1, 497.1), (406.7, 502.6)], UST, .40, .5, r); kirma([(403.3, 528.4), A, (398.0, 493.5), (393.5, 527.2)], UST, .40, .5, r); kirma([(376.2, 528.2), (389.3, 530.1), (390.6, 521.0), (377.5, 519.1)], UST, .40, .45, r)
    dort([u3(p, UST - .25) for p in ((388.5, 520.4), (389.5, 527.0), (393.8, 527.4), (394.6, 521.2))], (.62, .60, .57), (0, 1, 0), 'k_cakil')
    # avlu: sikismis toprak ve kirik beton (foto kurkcu/01, 09), el arabalari, cuvallar
    zemin([G_, H, SE, SW], 'toprak_', (.66, .78, .92), kot=y + .015, h=.7); av = lambda u, v: ara(ara(G_, H, u), ara(SW, SE, u), v)
    for u, v, a in ((.42, .30, .4), (.60, .52, 2.2)): koy('elarabasi', u3(av(u, v), y + .02), (math.cos(a), math.sin(a)))
    for k, (u, v) in enumerate(((.08, .10), (.12, .08), (.165, .11), (.10, .17), (.21, .07))): koy('cuval', u3(av(u, v), y + .02), (1, k), .95, [(.86, .84, .80), (.80, .74, .62), (.55, .33, .20)][k % 3])
    for u, v in ((.90, .12), (.93, .80)): koy('saksi', u3(av(u, v), y + .02), (0, 1), 1.25)
    koy('masa', u3(av(.80, .20), y + .02), (0, 1)); [koy('tabure', u3(av(.80 + .05 * math.cos(q), .20 + .045 * math.sin(q)), y + .02), (math.cos(q), math.sin(q))) for q in (.4, 2.2, 4.4)]
    a0, b0, b1, a1 = p0 - d * 1.95, p0 + d * 1.95, p1 - da * 1.95, p1 + da * 1.95           # a: kuzey yani
    blok([D, a0, a1, G_, H, SE, (393.6, 527.2), (403.3, 528.4), A, B_], UST - y); blok([b0, E, (376.4, 522.0), (376.2, 528.2), (389.3, 530.1), (389.8, 526.7), (393.6, 527.2), SE, SW, b1], UST - y)
    MEYDAN.append([G_, H, SE, SW]); yeni_yol('Kürkçü Hanı', [(360.4, 507.6), p0, p1, p1 + (av(.5, .5) - p1) * .5, av(.5, .5)], 3.4); return dict(p0=p0, n=n, p1=p1, y=y, av=av, orta=av(.5, .5))
KARA_T, AK_T = (1.55, 1.56, 1.62), (1.02, 1.01, 1.0)
def han_yapi_istiridye(c, d, n, r=.158, on=.16):          # dilimli yarim kubbe: istiridye kabugu
    D3, N3 = u3(d, 0), u3(n, 0); a = np.linspace(0, math.pi, 15); t = np.linspace(0, math.pi / 2, 5); f = lambda i, j: c + (D3 * math.cos(a[i]) + dz(0, 1.25 * math.sin(a[i]), 0)) * r * math.sin(t[j]) * (1 - .10 * (i % 2)) + N3 * on * math.cos(t[j]) * (1 - .12 * (i % 2))
    for i in range(14):
        for j in range(4): P = [f(i, j), f(i + 1, j), f(i + 1, j + 1), f(i, j + 1)]; m = sum(P) / 4 - c; dort(P[1:] if j == 0 else P, tuple((.80 if i % 2 else 1.) * v for v in AK_T), m, 'pursefa')
HEP = dict(kurkcu=kurkcu); BIL = {}
def meydan_fenerleri(P, ara_=8.5, en_cok=9):
    """Acik meydanin karanlik kalan yerlerine iki kollu dokum fener diker: dukkan onlerini, yollari ve insanlari kapatmadan"""
    P = np.asarray(P, float); x, z = [v.ravel() for v in np.meshgrid(np.arange(P[:, 0].min(), P[:, 0].max(), 1.), np.arange(P[:, 1].min(), P[:, 1].max(), 1.))]; q = icinde(P, x, z)
    for t in G.TV: q &= ~icinde(np.array([v[:2] for v in t[0]]), x, z)
    C = np.column_stack([x[q], z[q]])
    def uz(S): S = np.asarray(S, float).reshape(-1, 4); v = S[:, 2:] - S[:, :2]; t = np.clip(((C[:, None] - S[None, :, :2]) * v).sum(2) / np.maximum((v * v).sum(1), 1e-9), 0, 1); return np.hypot(*np.moveaxis(S[None, :, :2] + v * t[..., None] - C[:, None], 2, 0)).min(1)
    yk_ = [np.array(y['p']).reshape(-1, 2) for y in YOL]; d = np.minimum(uz(np.concatenate([np.column_stack([a[:-1], a[1:]]) for a in yk_])) / 2.3, uz(G.E) / 1.7); d = np.minimum(d, np.hypot(*(C[:, None] - np.array([(k[0], k[2]) for k in KISI])[None]).transpose(2, 0, 1)).min(1) / 1.2); C = C[d > 1]; L = [(l[0], l[2]) for l in G.L]; n = 0
    while len(C) and n < en_cok:
        u = np.hypot(*(C[:, None] - np.array(L)[None]).transpose(2, 0, 1)).min(1); i = int(u.argmax())
        if u[i] < ara_: break
        p = C[i]; y = yk(p); D = (.07, .065, .06); e = dz(1, 0) if n % 2 else dz(0, 1); kutu(u3(p, y + .12), e, (.46, .36, .46), (.95, .95, .93), 'doseme'); tel(u3(p, y + .30), u3(p, y + .95), .13, D, 10, G.T, .55, .5, r1=.085); tel(u3(p, y + .95), u3(p, y + 3.75), .085, D, 8, G.T, .55, .5, r1=.06); tel(u3(p, y + 3.75), u3(p, y + 4.0), .10, D, 8, G.T, .55, .5, r1=.01); engel_kutu(p, (1, 0), .5, .5); n += 1; L.append(tuple(p))
        for s in (1, -1): koy('fener', u3(p + e * s * .05, y + 3.35), e * s, 1.15); lamba(u3(p + e * s * .55, y + 3.05), 24, 1)
    log(f'meydan feneri: {n}')
def sabit_insanlar():
    """Masalarin cevresindeki oturaklara musteri oturtur; gecidi kapatanlari ayiklar; oyun/veri/han_kisi.json yazar"""
    R = np.random.default_rng(71); M = G.M; MS = [(np.array(m[1][9:12]), m[0]) for m in M if m[0] in ('masa', 'kahvemasa', 'yemekmasa')]; dolu = {}; say = {}
    for i, (ad, m, rk) in enumerate(M):
        if ad not in ('tabure', 'sandalye', 'sandalye_k', 'sedir', 'bank'): continue
        p = np.array(m[9:12]); z = np.array((m[6], m[8])); z = z / np.hypot(*z); X = np.array((m[0], m[2])); X = X / np.hypot(*X); en, no = 1.25 if ad != 'sedir' else 1.5, -1
        for j, (q, a) in enumerate(MS):
            u = math.hypot(q[0] - p[0], q[2] - p[2])
            if u < en and abs(q[1] - p[1]) < .5: en, no = u, j
        if no < 0 and ad in ('tabure', 'sandalye', 'sandalye_k'): continue
        k = dolu.setdefault(no if no >= 0 else -1000 - i, R.random() < (.62 if no >= 0 else .34)); say.setdefault(no, 0)
        if not k or say[no] >= 3 and no >= 0: continue
        v = z if ad in ('sedir', 'bank', 'sandalye', 'sandalye_k') or no < 0 else MS[no][0][[0, 2]] - p[[0, 2]]; yer_ = [-.36, .36] if ad in ('sedir', 'bank') else [0.]
        for o in yer_:
            if R.random() < (.38 if ad in ('sedir', 'bank') else .28): continue
            q = p[[0, 2]] + X * o + (z * .02 if ad != 'sedir' else z * .08); cay = no >= 0 and R.random() < .45; oh = {'tabure': .378, 'sandalye': .472, 'sandalye_k': .472, 'sedir': .405, 'bank': .455}[ad] * (1.18 if ad == 'tabure' else m[4])
            if ad == 'tabure': M[i] = (ad, [t * 1.18 / m[4] if n_ < 9 else t for n_, t in enumerate(m)], rk)        # ustunde insan oturan tabure az buyur
            insan((q[0], p[1] + max(-.045, oh - .452), q[1]), v, 'otur_cay' if cay else 'otur', int(R.choice([0, 1, 2, 3, 4, 7], p=[.27, .16, .10, .15, .08, .24])), 2 if cay else 0, (8.8 + 2.5 * R.random(), 19.5 + 3.2 * R.random())); say[no] += 1
    S = [(np.array(y['p']).reshape(-1, 2)) for y in YOL]; S = np.concatenate([np.column_stack([q[:-1], q[1:]]) for q in S]) if S else np.zeros((0, 4)); L = []; TV = [(np.array([q[:2] for q in t[0]]), t[1]) for t in G.TV]
    for q in KISI:
        x, y, z = q[:3]; v = S[:, 2:] - S[:, :2]; t = np.clip(((np.array((x, z)) - S[:, :2]) * v).sum(1) / np.maximum((v * v).sum(1), 1e-9), 0, 1); u = np.hypot(*(S[:, :2] + v * t[:, None] - (x, z)).T).min() if len(S) else 9.
        if u < (.95 if q[5] not in ('cekic', 'otur', 'otur_cay') else .75): continue                                        # bisiklet yolu acik kalsin
        L.append(q + [bool(any(y < h and icinde(P_, np.array(x), np.array(z)) for P_, h in TV))])
    G.K, G.KUT = L, KUT; json.dump(L, open(f'{O_}/han_kisi.json', 'w')); log(f'insan: {len(KISI)} yer, yolu kapatan {len(KISI) - len(L)}; ' + ', '.join(f'{k} {sum(q[5] == k for q in L)}' for k in ('cekic', 'otur', 'otur_cay', 'dur', 'konus', 'kavus', 'tel', 'bak')) + f'; ustu kapali {sum(q[-1] for q in L)}')


# ================================================================ calistir, yaz
if __name__ == '__main__':
    for ad in os.listdir('araclar'):
        if ad.startswith('17_') and ad.endswith('.py') and ad not in ('17_han.py', '17_han_doku.py'): exec(compile(open(f'araclar/{ad}', encoding='utf8').read(), ad, 'exec'))
    for ad, fn in HEP.items():
        if SEC and ad not in SEC: continue
        n0 = G.T.n, G.Y.n, len(G.M); BIL[ad] = fn(); log(f'{ad:12s} ana {G.T.n - n0[0]:6d} ince {G.Y.n - n0[1]:6d} nokta, esya {len(G.M) - n0[2]}')
    for i, d in enumerate(dil): Y5[d] = np.round(GRID[i] / .02).astype(np.int16)
    for P_ in MEYDAN + ALAN:
        q_ = np.asarray(P_, float); len(q_) > 20 and meydan_fenerleri(q_)
    Y5.flush(); sabit_insanlar(); import han_cikti; han_cikti.ham_yaz(V, G, dict(sil=SIL, ek=EK, yol=YOL, dugum=KAYDIR, nokta=NOKTA, araba=[[round(float(v), 3) for v in q] for q in ARABA], agac=[[round(float(v), 3) for v in q] for q in AGAC], dukkan=DUK, meydan=[[round(float(v), 2) for p in P for v in p] for P in MEYDAN + ALAN], engel=G.E, alan=[[round(float(v), 2) for p in P for v in p] for P in ALAN], zemin=[[round(float(v), 2) for p in P for v in p] for P in ZEMIN], ortu=[[[round(v, 2) for p in t[0] for v in p], t[3] if len(t) > 3 else .22] for t in G.TV]), KAL, osm, bs, [[[round(float(v), 2) for p in P for v in p[:2]], round(float(a), 2), round(float(b), 2)] for P, a, b in ORT]); log('yazildi')
