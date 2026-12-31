# Gaziantep Kalesi: harita planindan ve fotograflardan olculmus gercek bicim (surlar, 12 burc, hoyuk, kusak duvari, hendek, kopru, kapi, ic avlu).
#   python -I -X utf8 araclar/8_kale.py <veri> <oyun/veri>
# Cikis: kale.bin + kale.json + basla.json, veri/kale_alan.json (4_sehir.mjs bu alana bir sey koymaz). veri/yuk5.i16 icinde kalenin cevresi sokak duzeyine indirilir (aslinin kopyasi: veri/kale_ham.npy); hoyuk ayri modeldir.
import sys, os, json, time; sys.path.insert(0, 'araclar')
import cv2
from kale_ag import *
V, O = sys.argv[1:3]; t0 = time.time(); rr = np.random.default_rng(27); log = lambda *a: print(f'{time.time()-t0:5.1f} s', *a, flush=True)
SX, SZ = -13200, -12300; dz = lambda *a: np.array(a, float)


def gurultu(X, Z, boy, tohum):                       # yumusak rastgele yuzey, sapma ~1
    r = np.random.default_rng(tohum); g = r.standard_normal((64, 64)); fx, fz = X / boy + 900.37, Z / boy + 900.71; i, j = np.floor(fx).astype(int), np.floor(fz).astype(int); u, w = fx - i, fz - j; u, w = u * u * (3 - 2 * u), w * w * (3 - 2 * w); q = lambda a, b: g[b % 64, a % 64]
    return (q(i, j) * (1 - u) + q(i + 1, j) * u) * (1 - w) + (q(i, j + 1) * (1 - u) + q(i + 1, j + 1) * u) * w


# ============================================================ olculen plan (dis yuzler). Sira: bati > guney > dogu > kuzey
HAT = [(-50.5, 38.5, 32.8), (-48.3, 46.5, 33.0), (-43.9, 55.8, 33.4), (-30.7, 63.2, 33.7), (-21.7, 65.3, 34.2), (-3.9, 66.7, 34.3), (4.1, 67.3, 34.3), (27.3, 64.2, 34.0), (35.6, 64.2, 33.9), (56.3, 50.8, 32.6), (62.5, 39.7, 32.8), (62.7, 26.1, 33.2), (62.1, 21.3, 33.4), (56.5, 7.5, 33.9), (55.1, 3.2, 34.1), (52.6, -2.4, 34.4), (47.7, -9.9, 34.7),
       (45.1, -14.6, 34.4), (40.6, -22.3, 33.6), (35.6, -33.1, 32.6), (32.2, -37.9, 32.0), (18.1, -48.8, 30.4), (7.9, -52.9, 29.4), (-3.4, -58.1, 27.4), (-9.4, -60.2, 27.0), (-18.8, -55.2, 26.8), (-24.3, -51.7, 26.6), (-32.7, -42.3, 26.3), (-40.5, -30.6, 26.0), (-44.4, -22.5, 26.2), (-47.9, -9.3, 28.3), (-49.5, -9.5, 28.3), (-52.4, -.5, 29.8), (-54, 5, 30.6), (-60.5, 11.5, 32.2), (-54.5, 28, 32.4)]
na = math.radians(27.8); ca = dz(-47.19, 52.57); sek = [tuple(ca + 4.1 / math.cos(math.pi / 8) * dz(-math.sin(na + math.pi / 8 + k * math.pi / 4), math.cos(na + math.pi / 8 + k * math.pi / 4))) for k in range(8)]
BURC = dict(T1=([(-58.3, 29.3), (-57.2, 37.7), (-50.5, 38.5), (-51, 27.3)], 35.5), A=(sek, 34.8), B=([(-30.7, 63.2), (-31.3, 67.3), (-24.7, 70), (-21.7, 65.3), (-21.5, 61.5), (-30, 59.3)], 35.0), C=([(-3.9, 66.7), (-3.6, 70.2), (1.6, 71.1), (4.1, 67.3), (4, 63.2), (-3.8, 62.6)], 35.3),
            D=([(27.3, 64.2), (28.7, 67.3), (35, 66.2), (35.6, 64.2), (35.2, 61), (27.5, 61)], 31.4), E=([(56.3, 50.8), (59.7, 50.5), (62.8, 50.2), (64.8, 47.6), (63.8, 45.1), (62.8, 43.4), (58.2, 42.2), (55.2, 46.8)], 35.6), G=([(47.7, -9.9), (50.6, -11.3), (48.1, -15.8), (45.1, -14.6), (42.2, -13), (44.6, -8.3)], 35.5),
            H=([(35.6, -33.1), (37.4, -34.3), (34.5, -38.9), (32.2, -37.9), (29.8, -35.5), (32.8, -31.2)], 33.5), I=([(18.1, -48.8), (18.2, -50.5), (16.3, -53.7), (13, -55.3), (9.1, -53.3), (7.9, -52.9), (8.6, -48.9), (16.4, -45.6)], 31.0), J=([(-3.4, -58.1), (-4, -60.5), (-9.4, -60.2), (-9.4, -55.6), (-3.6, -54.8)], 27.6),
            K=([(-24.3, -51.7), (-30.7, -54.9), (-37.3, -45.6), (-32.7, -42.3), (-30.6, -40.6), (-22.2, -50)], 27.4), L=([(-44.4, -22.5), (-45.9, -22.4), (-50.9, -17.8), (-53.5, -12.3), (-47.9, -9.3), (-43.6, -9.8), (-41.6, -20.6)], 28.6))
DIP = [(-58.3, 29.3, 21.6), (-57.2, 37.7, 22.2), (-50.5, 38.5, 23.4), (-48.3, 46.5, 23.4)] + [(*sek[k], y) for k, y in ((2, 22.6), (1, 22.3), (0, 22.9), (7, 24.2))] + [(-43.9, 55.8, 24.6), (-30.7, 63.2, 25.2), (-31.3, 67.3, 24.7), (-24.7, 70, 24.9), (-21.7, 65.3, 25.6), (-3.9, 66.7, 26.4), (-3.6, 70.2, 25.9), (1.6, 71.1, 26), (4.1, 67.3, 26.6), (27.3, 64.2, 26.2), (28.7, 67.3, 25.4), (35, 66.2, 25.2), (35.6, 64.2, 25.8), (56.3, 50.8, 25), (59.7, 50.5, 24.4), (62.8, 50.2, 23.8), (64.8, 47.6, 23.6), (63.8, 45.1, 23.7), (62.8, 43.4, 24), (62.5, 39.7, 24.4), (62.7, 26.1, 24.4), (62.1, 21.3, 24.3), (56.5, 7.5, 24.2), (55.1, 3.2, 24.1),
       (52.6, -2.4, 23.9), (47.7, -9.9, 23.6), (50.6, -11.3, 22.8), (48.1, -15.8, 22.4), (45.1, -14.6, 23), (40.6, -22.3, 22.6), (35.6, -33.1, 22), (37.4, -34.3, 21.2), (34.5, -38.9, 20.8), (32.2, -37.9, 21.4), (18.1, -48.8, 20.8), (18.2, -50.5, 20.2), (16.3, -53.7, 19.7), (13, -55.3, 19.5), (9.1, -53.3, 19.6), (7.9, -52.9, 20), (-3.4, -58.1, 19.4), (-4, -60.5, 18.8), (-9.4, -60.2, 18.6), (-18.8, -55.2, 17.9), (-24.3, -51.7, 17.4), (-30.7, -54.9, 16.2), (-37.3, -45.6, 16), (-32.7, -42.3, 16.8), (-40.5, -30.6, 16.4), (-44.4, -22.5, 16), (-45.9, -22.4, 15.6),
       (-50.9, -17.8, 14.6), (-53.5, -12.3, 14.8), (-49.5, -9.5, 16.2), (-52.4, -.5, 16.4), (-54, 5, 16.5), (-55.9, 6.9, 16.5), (-58.6, 9.6, 16.6), (-60.5, 11.5, 18.4), (-54.5, 28, 21.6)]
# giris ekseni: landingten koprunun ucuna; s sokaga dogru artar, w guneydoguya
A0, eu, ev = dz(-71.4, -13.9), dz(.8, -.6), dz(.6, .8); PP = lambda s, w=0.: tuple(A0 - s * eu + w * ev); GC, ga, gb = dz(-107.5, 6), dz(.769, .639), dz(-.639, .769); GE = lambda p, q: tuple(GC + p * ga + q * gb)
KUS = [(-76.5, -7.7, 7.4), (-76.3, 15, 8.6), (-79.5, 17.5, 8.8), (-81.5, 23, 8.8), (-80.5, 31, 8.8), (-76, 45, 8.8), (-69.5, 60, 9), (-58, 73, 9.2), (-45, 81.5, 9.3), (-19.7, 90, 9.4), (25.9, 87.2, 9.8), (54.5, 76.9, 9.4), (64.3, 66.5, 9), (83.2, 38.2, 8.6), (88, 4.1, 8.3), (76.5, -32.5, 6.6),
       (72.5, -45, 5.2), (66.6, -63.9, 1.8), (57, -75, -1.8), (49.5, -84, -4.2), (36, -84.6, -5.2), (15, -94, -5.6), (-10, -95, -5.6), (-35, -92, -5.6), (-52, -86, -5.6), (-64, -76, -5.6), (-73, -58, -5.6), (-76.5, -40, -5.4), (-77.5, -20, -4.2), (-77.8, -11.5, -1.8)]
IY1, IK = 15, 19            # KUS: 0..15 orme kusak duvari, 15..19 kayalik, sonrasi kuzey kusagi
HEN_G = [(-93.4, 9, 3.3), (-95, 20, 3.), (-94, 35, 2.8), (-88, 52, 2.4), (-75, 65, 1.9)]; HEN_K = [(49.5, -84), (17, -108), (-32, -108), (-70.6, -96), (-86, -67), (-93, -45), (-96, -20), (-93.5, -8), PP(24, -3.8)]
DIS = yonlu([GE(-2.5, -3.9), GE(-2.5, 3.9), GE(2.5, 3.9), (-96.5, 11.8)] + [p[:2] for p in HEN_G[1:]] + [(-63.7, 66.6)] + [p[:2] for p in KUS[7:IK + 1]] + HEN_K[1:] + [PP(30.3, -3.8), GE(2.5, -3.9)])

# ============================================================ sokak duzeyi: 5 m'lik arazi izgarasinin kale cevresi
Y5 = np.memmap(f'{V}/yuk5.i16', '<i2', 'r+').reshape(4801, 4801); R = 240; j0, i0 = (-R - SZ) // 5, (-R - SX) // 5; dl = (slice(j0, j0 + 97), slice(i0, i0 + 97))
if not os.path.exists(f'{V}/kale_ham.npy'): np.save(f'{V}/kale_ham.npy', np.array(Y5[dl]))
ham = np.load(f'{V}/kale_ham.npy') / 50.; x5, z5 = np.meshgrid(-R + np.arange(97) * 5., -R + np.arange(97) * 5.); u5 = cizgiye(DIS, x5, z5, True)[0]; bil = (icinde(DIS, x5, z5) | (u5 < 14)) & (x5 > -117.5); g5 = ham.copy(); sb = ~bil
for x, z, y in ((100, 0, 1.5), (100, 30, 2.9), (100, 50, 3.8), (95, -30, -2.2), (90, -60, -4.6), (-60, 105, 1.7), (0, 105, 3.7), (60, 100, 5.4), (-75, 65, 1.4), (-90, 55, 1.2), (-95, 40, .9), (-100, 20, -.4), (-105, 15, -1.6), (-110, 5, -1.9), (-115, 5, -3.2), (-110, 10, -2.2), (-110, 0, -2.6), (-100, 0, .2), (-100, -10, -3.2), (-100, -20, -6.3), (-100, -35, -8.3), (-95, -60, -9), (-70, -105, -9.3), (-30, -115, -9.), (15, -115, -9.1), (45, -95, -8.8), (60, -80, -7.6), (75, -60, -5.6), (80, -45, -4)):
    j, i = round((z + R) / 5), round((x + R) / 5); g5[j, i] = y; sb[j, i] = True
g5 = coz(sb, g5, np.ones_like(sb)); y = cv2.GaussianBlur(g5, (0, 0), .8); g5 = np.where(bil, y, ham); g5 = np.round(g5 * 50) / 50; Y5[dl] = np.round(g5 * 50).astype('<i2'); Y5.flush(); TB = lambda x, z: ornek(g5, -R, -R, 5., x, z)
json.dump(dict(alan=[round(float(v), 2) for p in DIS for v in p], giris=[-122, 4.4, *[round(float(v), 2) for v in GE(-2.5, 0)]], bos=[[-101, -19], [-67.4, 102.4], [-40.2, 102.5]]), open(f'{V}/kale_alan.json', 'w'))
log('sokak duzeyi: dogu %.1f guney %.1f bati %.1f kuzey %.1f' % tuple(float(TB(*p)) for p in ((90, 4), (0, 92), (-112, 4.5), (-10, -110))))

# ============================================================ 1 m'lik yukseklikler
n, g0 = 271, -135.; X, Z = np.meshgrid(g0 + np.arange(n), g0 + np.arange(n)); duz = lambda P: [p[:2] for p in P]; SUR = duz(DIP)
sD = lambda x, z: -((np.asarray(x) - A0[0]) * eu[0] + (np.asarray(z) - A0[1]) * eu[1]); wD = lambda x, z: (np.asarray(x) - A0[0]) * ev[0] + (np.asarray(z) - A0[1]) * ev[1]
S_GIR = [(41.8, -1.9), (36.8, -.6), (30.3, 2.8), (24, 4.85), (19.7, 6.2), (13, 6.5), (-1, 9.9)]       # giris yolu boyunca yukseklik (s, y)
yol_y = lambda s: np.interp(-np.asarray(s, float), [-q[0] for q in S_GIR], [q[1] for q in S_GIR])
TP = [(-70.2, -13.9, 9.95), (-66.8, -9, 11.35), (-63.6, -2.6, 13.4), (-61.3, 3.2, 15.2), (-59.4, 6.3, 16.3), (-57.9, 7.6, 16.6)]      # teras yolu
RW = [(*PP(13, -1.9), 7.7), (*PP(-1, -1.9), 10.9), (-70.1, -17.2, 11.), (-60, -17.6, 13.2), (-52.2, -14.2, 16.2)]                    # merdivenin ve terasin kuzey istinat duvari
# hoyuk etegi: her kusak kenarindan yukari egik duzlem
SH = yonlu(SUR); FAS = []
for i in range(3, IY1):
    a, b = dz(*KUS[i][:2]), dz(*KUS[i + 1][:2]); L = np.hypot(*(b - a)); d = (b - a) / L; ic = dz(d[1], -d[0]); t = np.linspace(.04, .96, 25) * L; q = np.arange(0, 60, .25); p = a + d * t[:, None, None] + ic * q[None, :, None]; m = icinde(SH, p[..., 0], p[..., 1]); uz = np.where(m.any(1), q[m.argmax(1)], 40.)
    e = p[np.arange(25), np.minimum(np.searchsorted(q, uz), len(q) - 1)]; ay = cizgiye(DIP, e[:, 0], e[:, 1], True)[1]; ya, yb = KUS[i][2], KUS[i + 1][2]; tan = float(np.median((ay - (ya + (yb - ya) * t / L)) / uz)) * 1.10; kap = {3: .45, 4: .5, 5: .5, 6: .55, 7: .6, 8: .66, 9: .70, 10: .68, 11: .62, 12: .62, 13: .64, 14: .45}[i]
    FAS.append(dict(i=i, a=a, d=d, ic=ic, L=L, ya=ya, dy=(yb - ya) / L, tan=tan, t=t, uz=uz, kap=kap, yeni=i in (7, 8, 9, 10)))
f_y = lambda f, x, z: f['ya'] + f['dy'] * ((x - f['a'][0]) * f['d'][0] + (z - f['a'][1]) * f['d'][1]) + f['tan'] * ((x - f['a'][0]) * f['ic'][0] + (z - f['a'][1]) * f['ic'][1])
f_boy = lambda f, t: f['kap'] * np.interp(t, f['t'], f['uz']) * (1 + .10 * np.sin(t * .31 + f['i'] * 2.1) + .05 * np.sin(t * 1.13 + f['i']) - .10 * (np.sin(t * .17 + f['i']) > .6))
print('  yamac egimleri', {f['i']: round(math.degrees(math.atan(f['tan']))) for f in FAS})
kd, ky, kn, _, _ = cizgiye(KUS, X, Z); HP = duz(KUS); ic_h = icinde(HP, X, Z); ic_s = icinde(SH, X, Z); ku = icinde(yonlu([PP(13, -1.9), PP(13, 1.9), PP(-1, 1.9), PP(-1, -1.9)]), X, Z)
sab = np.zeros((n, n), bool); deg = np.zeros((n, n)); k = ~ic_h | (kd < .6); sab |= k; deg[k] = ky[k]
hy = np.stack([f_y(f, X, Z) for f in FAS]); w = hy.argmin(0); tt = np.stack([(X - f['a'][0]) * f['d'][0] + (Z - f['a'][1]) * f['d'][1] for f in FAS]); dd = np.stack([(X - f['a'][0]) * f['ic'][0] + (Z - f['a'][1]) * f['ic'][1] for f in FAS]); al = lambda a: np.take_along_axis(a, w[None], 0)[0]
bo = np.stack([f_boy(f, tt[q]) for q, f in enumerate(FAS)]); uy = np.stack([(tt[q] > -.5) & (tt[q] < f['L'] + .5) | (q not in (0, len(FAS) - 1)) for q, f in enumerate(FAS)]); k = ic_h & ~ic_s & (al(dd) < al(bo)) & (al(dd) > .6) & al(uy) & (al(dd) < 30) & ~((X < -60) & (Z < 22)) & ~((X > 60) & (Z < -30)); sab |= k; deg[k] = al(hy)[k] - .4
u, y, *_ = cizgiye(DIP, X, Z, True); k = ic_s | (u < .5); sab |= k; deg[k] = y[k]
u, y, *_ = cizgiye(TP, X, Z); k = (u < 2.35) & ~ic_s; sab |= k; deg[k] = y[k]
sn, wn = sD(X, Z), wD(X, Z); k = (sn < 13.4) & (sn > -4.2) & (np.abs(wn) < 2.4) & ~ic_s; sab |= k; deg[k] = yol_y(np.clip(sn, -1, 13))[k]
RWd = cizgiye(RW, X, Z); alan = ~((RWd[0] < .75) & (X > -78.2)); KY = yonlu([PP(13.5, -2.0), PP(-1, -2.0), (-70.2, -17.3), (-60, -17.7), (-51.5, -14.0), (-48, -16.5), (-48, -120), (-120, -120), (-120, -7)]); kuz = icinde(KY, X, Z)
sab2 = sab & ~(kuz & (sn < 13.4) & (sn > -4.2) & (np.abs(wn) < 2.4)); h = coz(sab2, deg, alan); HG, _ = yay(h, alan & ~(kuz & (RWd[0] < 3)), 8); HK, _ = yay(h, alan & ~(~kuz & (RWd[0] < 3)), 8); HG[(RWd[0] > 9)] = HK[(RWd[0] > 9)] = h[RWd[0] > 9]
bosluk = np.clip(np.minimum.reduce([kd - .8, cizgiye(DIP, X, Z, True)[0] - .8, cizgiye(TP, X, Z)[0] - 2.8]) / 3, 0, 1) * ic_h * ~ic_s; pur = (gurultu(X, Z, 7, 1) * .28 + gurultu(X, Z, 2.6, 2) * .13) * bosluk * np.where(Z < -10, 1.5, 1.); k = al(dd) < al(bo) + .5; pur[k & (X > -60) & (Z > -30)] = 0; HG, HK = HG + pur, HK + pur
# hendek tabani
DERIN = lambda x, z: (wD(x, z) < 1.7) | (np.asarray(z) < -30)          # koprunun altindaki set duvarinin kuzeyi
ORTA_G = [(-69.5, 66, 1.4), (-80, 55, .7), (-86.5, 36, .2), (-87.5, 20, -.2), (-85.5, 8, -.7), (-83.5, -1.5, -1.)]; ORTA_K = [(-84, -5, -11.6), (-86, -20, -11.8), (-86.5, -30, -11.9), (-84, -42, -12.), (-80, -58, -12.1), (-72, -78, -12.2), (-58, -92, -12.3), (-33, -100, -12.4), (0, -101.5, -12.5), (20, -100, -12.4), (40, -88, -12), (49, -83.5, -10.5)]
w = np.clip((cizgiye([(-75, 65), (-63.7, 66.6)], X, Z)[0] - 1) / 7, 0, 1); g = gurultu(X, Z, 5, 3); HMG = (cv2.GaussianBlur(cizgiye(ORTA_G, X, Z)[1], (0, 0), 2.) + g * .05) * w + TB(X, Z) * (1 - w); HMK = cv2.GaussianBlur(cizgiye(ORTA_K, X, Z)[1], (0, 0), 2.) + g * .10
# ic avlu
HI = 26.9 + .035 * Z + gurultu(X, Z, 13, 4) * .10 + gurultu(X, Z, 4, 5) * .04; CK = (-25., 23.8); w = np.clip(1 - np.hypot(X - CK[0] - 2, Z - CK[1] - .8) / 9, 0, 1); HI = HI * (1 - w) + 27.2 * w
log('yukseklikler hazir')

# ============================================================ yurunen yuzeyler ve kati cisimler: 0.5 m
N2 = 541; X2, Z2 = np.meshgrid(g0 + np.arange(N2) * .5, g0 + np.arange(N2) * .5); YOK = -300.; ALT = TB(X2, Z2); UST = np.full((N2, N2), YOK); TAV = np.full((N2, N2), 300.); TEP = np.full((N2, N2), YOK); SER = np.zeros((N2, N2), np.uint8)       # SER: 0 sokak 1 tas 2 toprak 3 ahsap/celik
CARP = []


def carp(P, y0, y1, kapali=False):                   # P: [(x, z)] ya da [(x, z, y0, y1)]
    P = list(P); Q = P + P[:1] if kapali else P
    for a, b in zip(Q[:-1], Q[1:]): CARP.append([a[0], a[1], b[0], b[1], min(y0(*a[:2]), y0(*b[:2])) if callable(y0) else y0, max(y1(*a[:2]), y1(*b[:2])) if callable(y1) else y1])


def dolu(P, y, pay=0.):                              # kameranin icine giremeyecegi cisim
    q = np.asarray(duz(P)); a, b = np.floor((q.min(0) - pay - g0) * 2).astype(int), np.ceil((q.max(0) + pay - g0) * 2).astype(int) + 1; w = (slice(max(a[1], 0), b[1]), slice(max(a[0], 0), b[0])); k = icinde(P, X2[w], Z2[w])
    if pay: k |= cizgiye(q, X2[w], Z2[w], True)[0] < pay
    TEP[w][k] = np.maximum(TEP[w], y)[k]


MP = yonlu(duz(HEN_G) + [(-63.7, 66.6)] + [p[:2] for p in KUS[6::-1]] + [PP(13, 1.9), PP(13, -1.9), (-77.8, -11.5)] + [p[:2] for p in KUS[:IK - 1:-1]] + HEN_K + [PP(24, -1.9), PP(19.7, -1.9), PP(19.7, 1.9), PP(24, 1.9), PP(24, 3.8), PP(30.3, 3.8)])
hoy = icinde(HP, X2, Z2); hen = icinde(MP, X2, Z2); sur = icinde(SH, X2, Z2); kz2 = icinde(KY, X2, Z2); oI, oG, oK, oM, oD = (ornek(a, g0, g0, 1., X2, Z2) for a in (HI, HG, HK, HMG, HMK)); oM = np.where(DERIN(X2, Z2), oD, oM); IC = kaydir(duz(HAT), -1.); ALT[hen] = oM[hen]; ALT[hoy] = np.where(kz2, oK, oG)[hoy]; ALT[sur] = oI[sur]; SER[hoy | hen] = 2
AV = yonlu([GE(2.5, 3.9), GE(2.5, -3.9), PP(30.3, -3.8), PP(30.3, 3.8), (-96.5, 11.8)]); EKS = [GE(-2.5, 0), GE(2.5, 0), PP(30.3), PP(24)]; EKU = [(*p, y) for p, y in zip(EKS, (-1.9, -.6, 2.8, 4.85))]
AVG = dz(*GE(2.5, 0)); AVF = AVG * .45 + dz(*PP(30.3)) * .55; AVL = float(np.hypot(*(AVF - AVG))); avd = (AVF - AVG) / AVL; avn = dz(-avd[1], avd[0]); avm = dz(-ga[1] - avd[1], ga[0] + avd[0]); avm /= np.hypot(*avm)      # avlu: kapinin ic yuzu, basamaklarin dibi, eksen, guneye dik, kapiyla aciortay


def yE(x, z):                                        # kapilarin ve avlunun zemini
    x, z = np.asarray(x, float), np.asarray(z, float); a, b = x - AVG[0], z - AVG[1]; t = a * avd[0] + b * avd[1]; m = a * avm[1] - b * avm[0]; al, be = m / (avd[0] * avm[1] - avd[1] * avm[0]), m / (ga[0] * avm[1] - ga[1] * avm[0]); s = np.maximum((x - GC[0]) * ga[0] + (z - GC[1]) * ga[1] + 2.5, 0)
    return np.where((al >= 0) & (t < AVL), -.6 + 1.87 * al / np.maximum(al + AVL - t, 1e-6), np.where(al < 0, -1.9 + 1.3 * s / np.maximum(s - be, 1e-6), cizgiye(EKU, x, z)[1]))


k = icinde(AV, X2, Z2) | (cizgiye(EKU, X2, Z2)[0] < 2.3) & (icinde(yonlu([GE(-2.5, 3), GE(-2.5, -3), GE(3, -3), GE(3, 3)]), X2, Z2) | icinde(yonlu([PP(31.2, 3), PP(31.2, -3), PP(24, -3), PP(24, 3)]), X2, Z2)); ALT[k] = yE(X2[k], Z2[k]); SER[k] = 1
s2, w2 = sD(X2, Z2), wD(X2, Z2); k = (np.abs(w2) < 2.4) & (s2 > 19.7) & (s2 < 24.3); ALT[k] = yol_y(s2[k]); SER[k] = 1; k = (np.abs(w2) < 2.4) & (s2 > -1.2) & (s2 <= 13.); ALT[k] = yol_y(s2[k]); SER[k] = 1; k = (np.abs(w2) < 2.3) & (s2 > 12.4) & (s2 < 20.2); UST[k] = yol_y(s2[k]); TAV[k] = yol_y(s2[k]) - .5
# gecit (kapidan ic avluya)
k_ = dz(-51.95, 13.55); ka_, kb_ = k_ - 2.8 * dz(.707, .707), k_ + 2.8 * dz(.934, .357); GEC = [(-57.45, 8.05), (-56.3, 9.2)] + [tuple((1 - t) ** 2 * ka_ + 2 * t * (1 - t) * k_ + t * t * kb_) for t in np.linspace(0, 1, 7)] + [(-38.6, 18.65), CK]
u = np.r_[0, np.cumsum([math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(GEC, GEC[1:])])]; GEC = [(*map(float, p), float(np.interp(v, [0, 1.6, u[-1]], [16.6, 16.65, 27.2])), 1.5) for p, v in zip(GEC, u)]; GKES = len(GEC) - 2; GT = 3.5
ge = lambda x, z: cizgiye([q[:3] for q in GEC], np.asarray(x, float), np.asarray(z, float)); ud, uy_, un, ut, _ = ge(X2, Z2); yg = np.array([q[3] for q in GEC]); gen = yg[un] + (yg[np.minimum(un + 1, len(GEC) - 1)] - yg[un]) * ut
kp = (ud < gen + .7) & (un < GKES) & ~((ut <= 0) & (un == 0) & (ud > gen)); ka = (ud < gen + .7) & (un >= GKES) & ~((ut >= 1) & (ud > gen)); ustu = np.where(icinde(IC, X2, Z2), oI, 40.); UST[kp] = ustu[kp]; TAV[kp] = np.where(ud < gen, uy_ + GT - .9 * (ud / gen) ** 2, uy_ - 1)[kp]; ALT[kp | ka] = uy_[kp | ka]; SER[kp | ka] = 1; kk = ka & (ud > gen); TEP[kk] = (oI + .9)[kk]

# ============================================================ tas isleri
T = Ag(); YK = Ag()          # YK: yalniz yakindan gorunen (hendek duvari, avlu, sokak yani)
at = lambda F: (lambda x, z: float(ornek(F, g0, g0, 1., x, z))); hG, hK, hMG, hMK, hI = map(at, (HG, HK, HMG, HMK, HI)); hM = lambda x, z: (hMK if DERIN(x, z) else hMG)(x, z); tb = lambda x, z: float(TB(x, z)); dip_y = lambda x, z: float(cizgiye(DIP, np.array(x, float), np.array(z, float), True)[1]); koyu = (.05, .045, .04)
mazgal = lambda s, alt, g=.2, boy=1.35: dict(s=s, g=g, alt=alt, boy=boy, derin=.9)
# --- surlar
icp = kaydir(duz(HAT), -2.3); LS = 0.; SURK = ['duvar'] * 9 + ['karma'] * 9 + ['karma'] * 11 + ['karma'] * 2 + ['burc'] * 4 + ['duvar']; SR = lambda i: (.95, .98, 1.04) if i < 9 or i >= 35 else (.92, .92, .92) if i < 18 else (.86, .84, .82) if i < 31 else (.93, .92, .91)
for i, (a, b) in enumerate(zip(HAT, HAT[1:] + HAT[:1])):
    A, B = dz(*a[:2]), dz(*b[:2]); L = np.hypot(*(B - A)); ia, ib = icp[i], icp[(i + 1) % len(HAT)]; y = (dip_y(*A), dip_y(*B)); D = []; m = max(1, round(L / 8.2)); kapi = i == 33
    if L > 6 and not kapi:
        for q in range(m): s = L * (q + .5) / m; g = np.interp(s, [0, L], y); D.append(mazgal(s, min(g + 4.6, np.interp(s, [0, L], [a[2], b[2]]) - 3.2)))
    if kapi: D = [dict(s=L * .5, g=2.7, alt=16.5, boy=3.6, kemer='sivri', kemer_boy=1.35, derin=.3, acik=True), mazgal(L * .5, 24.6), mazgal(L * .85, 23.4)]
    T.duvar(A, B, y[0] - 1.6, y[1] - 1.6, a[2], b[2], SURK[i], LS, SR(i), D, yer=y, metal=.14 if i < 9 or i == 35 else .34 if i < 18 else .5 if i < 31 else .40, puruz=1. if i < 31 or i == 35 else (24.2 if i < 33 else 25.6) / 51)
    gi = (hI(*ia), hI(*ib)); Di = []; Li = np.hypot(*(ib - ia))
    if i in (2, 4, 5, 6): Di = [dict(s=Li * (q + .5) / max(1, int(Li / 3.4)), g=2.2, alt=(gi[0] + gi[1]) / 2 - .1, boy=3., kemer='yuvarlak', derin=1.5) for q in range(max(1, int(Li / 3.4)))]
    T.duvar(ib, ia, gi[1] - 1, gi[0] - 1, b[2], a[2], 'karma', -LS, (.95, .92, .87), [dict(d, s=Li - d['s']) for d in Di], yer=(gi[1], gi[0])); q = [(A[0], a[2], A[1]), (B[0], b[2], B[1]), (ib[0], b[2], ib[1]), (ia[0], a[2], ia[1])]; T.ekle(q, (0, 1, 0), [(v[0] / OLCEK, v[2] / OLCEK) for v in q], 'karma', (.95, .93, .9))
    LS += L; dolu([A, B, ib, ia], max(a[2], b[2]))
    if kapi: d = (B - A) / L; m_ = A + d * L * .5 - dz(-d[1], d[0]) * .3; T.duvar(m_ + d * 1.62, m_ - d * 1.62, 16.3, 16.3, 20.25, 20.25, 'karma', 0, (.42, .41, .385), [dict(s=1.62, g=2.7, alt=16.35, boy=3.75, kemer='sivri', kemer_boy=1.35, derin=0, acik=True)], isik=.25); carp([A, A + d * (L / 2 - 1.3)], 10, 32); carp([A + d * (L / 2 + 1.3), B], 10, 32); carp([ia, ib], 26, 32)
    else: carp([A, B], min(y) - 4, max(a[2], b[2])); carp([ia, ib], min(gi) - 1, max(a[2], b[2]))
# --- burclar
foto = {('T1', 0): ('t1_on', 35.5, 11., 0, 1), ('T1', 1): ('t1_yan', 35.5, 11.4, 0, 1.24), ('A', 0): ('a_on', 34.8, 11.5, 0, 1), ('A', 1): ('a_yan', 34.8, 11.5, 0, 1), ('B', 1): ('b_on', 35., 9.9, 0, 1)}; KT = dict(T1='burc', A='burc', B='burc', C='duvar', D='duvar', E='duvar', G='karma', H='karma', I='karma', J='karma', K='duvar', L='burc')
for ad, (P, ta) in BURC.items():
    P = yonlu(P); cc = np.mean(P, 0); oz = {}
    for i, (a, b) in enumerate(zip(P, P[1:] + P[:1])):
        m = dz(a[0] + b[0], a[1] + b[1]) / 2; L = math.hypot(b[0] - a[0], b[1] - a[1])
        for (q, e), f in foto.items():
            if q != ad: continue
            if ad == 'A': hed = (na, na + math.pi / 4)[e]; v = dz(-(b[1] - a[1]), b[0] - a[0]) / L; tut = v @ dz(-math.sin(hed), math.cos(hed)) > .99
            else: tut = i == [j for j in range(len(P)) if abs(math.hypot(P[j][0] - BURC[ad][0][e][0], P[j][1] - BURC[ad][0][e][1])) < 1e-6][0]
            if tut: oz[i] = dict(foto=f)
        if i not in oz and L > 3 and not icinde(IC, m[0], m[1]) and ad != 'L': oz[i] = dict(delik=[mazgal(L / 2, max(dip_y(*m) + 4.2, ta - 5.4))])
    r = {'L': (.93, .9, .86), 'K': (.98, .97, .95), 'I': (.88, .85, .8), 'J': (.88, .85, .8), 'H': (.9, .87, .83)}.get(ad, (1, 1, 1)); T.kir = {'L': .5, 'I': .5, 'J': .5, 'H': .45, 'G': .4, 'C': .12, 'D': .12, 'E': .14, 'K': .16}.get(ad, .3)
    if ad == 'L':                                    # tepesi pahli burc
        Pu = [tuple(p) for p in kaydir(P, -2.)]; T.prizma(P, 25.1, lambda x, z: dip_y(x, z) - 1.8, KT[ad], r, oz, dip_y, ust=False, egik=.75, puruz=18.8 / 51); u = 0
        for i in range(len(P)): j = (i + 1) % len(P); T.egik(Pu[i], Pu[j], P[i], P[j], ta, 25.1, 25.1, KT[ad], u, r, None); u += math.hypot(P[j][0] - P[i][0], P[j][1] - P[i][1])
        T.tepe(Pu, ta, KT[ad], r)
    else: T.prizma(P, ta, lambda x, z: dip_y(x, z) - 1.8, KT[ad], r, oz, dip_y)
    T.kir = .3
    dolu(P, ta); Q = kaydir(P, .75) if ad == 'L' else P
    carp(Q, lambda x, z: dip_y(x, z) - 4, ta, True)


disari_ = lambda a, b: dz(-(b[1] - a[1]), b[0] - a[0]) / np.hypot(b[0] - a[0], b[1] - a[1])


def payanda(p, n, ta, g=.36, boyu=(.95, .62, .32), h=(.42, .42, .5), kat='burc'):      # burc tepesindeki konsol taslari
    n = dz(*n); n /= np.hypot(*n); X_ = (n[1], 0, -n[0]); y = ta
    for d, k in zip(boyu, h): m = dz(*p) + n * (d / 2 - .05); T.kutu((m[0], y - k / 2, m[1]), (g, k, d + .1), X_, kat, (1, .98, .95), alt=True); y -= k + .01


def konsollar(a, b, ta, yer, **o):
    a, b = dz(*a), dz(*b); L = np.hypot(*(b - a)); d = (b - a) / L; nn = (-d[1], d[0])
    for s in yer: payanda(a + d * (s if s >= 0 else L + s), nn, ta, **o)


P1 = yonlu(BURC['T1'][0]); i = [j for j in range(4) if P1[j] == (-58.3, 29.3)][0]; T1a, T1b, T1c, T1d = [P1[(i + k) % 4] for k in range(4)]; konsollar(T1a, T1b, 33.6, (.35, .95, -.95, -.35)); konsollar(T1b, T1c, 33.6, (.35, 1.05)); konsollar(T1d, T1a, 33.6, (-1.05, -.35)); T.kir = .3
SC = [dz(*HAT[i][:2], HAT[i][2] + .32) for i in range(30, 35)]; SI = [dz(*kaydir(duz(HAT), -3.6)[i], HAT[i][2] + .75) for i in range(30, 35)]; SD = [dz(*kaydir(duz(HAT), .12)[i], HAT[i][2] + .30) for i in range(30, 35)]      # kapi duvarinin ustunde koyu renk siper cati
for a, b, c, d in zip(SD, SD[1:], SI[1:], SI):
    q = [(v[0], v[2], v[1]) for v in (a, b, c, d)]; nn = np.cross(dz(*q[1]) - q[0], dz(*q[3]) - q[0]); nn /= np.linalg.norm(nn); nn = nn if nn[1] > 0 else -nn; T.ekle(q, nn, [(0, 0)] * 4, DUZ, (.20, .17, .15), puruz=.75, metal=.2); T.ekle([dz(*v) - dz(0, .10, 0) for v in q], -nn, [(0, 0)] * 4, DUZ, (.12, .10, .09), .5); o_ = disari_(a, b); u_ = dz(q[1][0] - q[0][0], 0, q[1][2] - q[0][2])
    for i, j, y in ((0, 1, dz(o_[0], 0, o_[1])), (3, 2, dz(-o_[0], 0, -o_[1])), *(((0, 3, -u_),) if a is SD[0] else ()), *(((1, 2, u_),) if b is SD[-1] else ())): T.ekle([q[i], q[j], dz(*q[j]) - dz(0, .10, 0), dz(*q[i]) - dz(0, .10, 0)], y / np.linalg.norm(y), [(0, 0)] * 4, DUZ, (.16, .13, .11))
log('surlar ve burclar', T.n, 'nokta')

# --- kusak duvari (sokak hizasindaki alt duvar), ustunde egik kaplama
sok = lambda x, z: tb(x, z) if not icinde(MP, x, z) and cizgiye(duz(HEN_G) + [(-63.7, 66.6)], np.array(x, float), np.array(z, float))[0] > .1 and cizgiye(HEN_K, np.array(x, float), np.array(z, float))[0] > .1 else hM(x, z); LS = 0.


def disari(a, b, m=.6): d = dz(b[0] - a[0], b[1] - a[1]); d /= np.hypot(*d); return dz(-d[1], d[0]) * m


for i, (a, b) in enumerate(zip(KUS[:-1], KUS[1:])):
    A, B = dz(*a[:2]), dz(*b[:2]); L = np.hypot(*(B - A)); o_ = disari(a, b); y = (sok(*(A + o_ + (B - A) * .02)), sok(*(B + o_ - (B - A) * .02))); kz = i >= IK; hedef = T
    if IY1 <= i < IK: LS += L; continue
    D = []; m = max(1, round(L / (4.6 if not kz else 7)))
    if L > 4:
        for q in range(m): s = L * (q + .5) / m; g = np.interp(s, [0, L], y); D.append(mazgal(s, g + (1.05 if i in (8, 9, 10) else 1.3), .17, 1.15))
    r = (.84, .75, .65) if kz else (1, 1, 1) if 7 <= i <= 10 else (.92, .89, .84); T.kir = 1. if kz else .12 if 7 <= i <= 10 else .5; T.duvar(A, B, y[0] - 2, y[1] - 2, a[2] - .34, b[2] - .34, 'galeri', LS, r, D, yer=y); on, ns = A + o_ * .22, B + o_ * .22; nn = (o_[0], 0, o_[1])
    for q0, q1, y0, y1 in ((on, ns, -.34, -.04),): T.ekle([(q0[0], a[2] + y0, q0[1]), (q1[0], b[2] + y0, q1[1]), (q1[0], b[2] + y1, q1[1]), (q0[0], a[2] + y1, q0[1])], nn, [(LS / OLCEK, .30), ((LS + L) / OLCEK, .30), ((LS + L) / OLCEK, .2531), (LS / OLCEK, .2531)], 'yamac', r)
    T.ekle([(A[0], a[2] - .34, A[1]), (B[0], b[2] - .34, B[1]), (ns[0], b[2] - .34, ns[1]), (on[0], a[2] - .34, on[1])], (0, -1, 0), [(0, 0), (1, 0), (1, .02), (0, .02)], 'yamac', (.6, .58, .55)); ie, iu = (-o_ / .6 * (1.1 if i >= 3 and i < IY1 else .9), .55 if kz or i < 3 else .02)
    T.ekle([(on[0], a[2] - .04, on[1]), (ns[0], b[2] - .04, ns[1]), (B[0] + ie[0], b[2] + iu, B[1] + ie[1]), (A[0] + ie[0], a[2] + iu, A[1] + ie[1])], (0, 1, 0), [(LS / OLCEK, .2531), ((LS + L) / OLCEK, .2531), ((LS + L) / OLCEK, .0719), (LS / OLCEK, .0719)], 'yamac', tuple(.95 * c for c in r)); LS += L
    carp([A, B], min(y) - 3, max(a[2], b[2]) + 1)
# --- egik tas kaplama
for q, f in enumerate(FAS):
    ts = np.unique(np.concatenate([np.arange(0, f['L'], 1.05), [f['L']]])); D = np.minimum(f_boy(f, ts), 40.)
    for w in (q - 1, q + 1):
        if not 0 <= w < len(FAS): continue
        h_ = FAS[w]; p = f['a'] + f['d'] * ts[:, None]; b0 = f_y(h_, p[:, 0], p[:, 1]); e = p + f['ic']; c = f_y(h_, e[:, 0], e[:, 1]) - b0; a0 = f['ya'] + f['dy'] * ts; pay = f['tan'] - c; dm = np.where(pay > 1e-6, (b0 - a0) / np.maximum(pay, 1e-6), 1e9); D = np.minimum(D, np.maximum(dm, 0))
    if f['i'] == 3: D *= np.clip(ts / 4, .3, 1)
    if f['i'] == 14: D *= np.clip((f['L'] - ts) / 9, .15, 1)
    nn = np.cross([f['d'][0], f['dy'], f['d'][1]], [f['ic'][0], f['tan'], f['ic'][1]]); nn /= np.linalg.norm(nn); nn = nn if nn[1] > 0 else -nn; kos = 1 / math.cos(math.atan(f['tan'])); pt = lambda t, d: (f['a'][0] + f['d'][0] * t + f['ic'][0] * d, f['ya'] + f['dy'] * t + f['tan'] * d + .02, f['a'][1] + f['d'][1] * t + f['ic'][1] * d); r = (.54, .61, .81) if f['yeni'] else (.62, .69, .82); T.kir = .10 if f['yeni'] else .5; kat = 'yamac' if f['yeni'] else 'karma'
    for t0_, t1_, d0, d1 in zip(ts[:-1], ts[1:], D[:-1], D[1:]):
        if max(d0, d1) < .05: continue
        for k in range(4):
            a, b = k / 4, (k + 1) / 4; p = [(t0_, d0 * a), (t1_, d1 * a), (t1_, d1 * b), (t0_, d0 * b)]; p = [v for w, v in enumerate(p) if w == 0 or abs(v[0] - p[w - 1][0]) + abs(v[1] - p[w - 1][1]) > 1e-4]
            if len(p) > 2: T.ekle([pt(*v) for v in p], nn, [((v[0] + f['i'] * 37.7) / OLCEK, -v[1] * kos / OLCEK) for v in p], kat, tuple(c * (1 - .05 * k * (not f['yeni'])) for c in r))
        a, b = pt(t0_, d0), pt(t1_, d1); T.ekle([a, b, (b[0], b[1] - .7, b[2]), (a[0], a[1] - .7, a[2])], (f['ic'][0], .1, f['ic'][1]), [(t0_ / OLCEK, 0), (t1_ / OLCEK, 0), (t1_ / OLCEK, .1), (t0_ / OLCEK, .1)], kat, (.7, .68, .64))
    for t, w, y in ((0, D[0], -1), (f['L'], D[-1], 1)):
        for k in range(6): a, b = pt(t, w * k / 6), pt(t, w * (k + 1) / 6); T.ekle([a, b, (b[0], b[1] - 1.1, b[2]), (a[0], a[1] - 1.1, a[2])], (f['d'][0] * y, 0, f['d'][1] * y), [(w * k / 6 / OLCEK, 0), (w * (k + 1) / 6 / OLCEK, 0), (w * (k + 1) / 6 / OLCEK, .17), (w * k / 6 / OLCEK, .17)], kat, (.7, .68, .64)) if w > .15 else None
log('kusak duvari ve yamac', T.n)

T.kir = YK.kir = .55
# --- kuzeydoguda kayalik: oyuklu dogal kaya
kl = [dz(*p) for p in KUS[IY1:IK + 2]]; ls = np.r_[0, np.cumsum([np.hypot(*(b[:2] - a[:2])) for a, b in zip(kl, kl[1:])])]; ss = np.linspace(0, ls[-1], int(ls[-1] / .9)); px, pz, py = (np.interp(ss, ls, [p[k] for p in kl]) for k in (0, 1, 2)); tx, tz = np.gradient(px), np.gradient(pz); u = np.hypot(tx, tz); nx_, nz_ = -tz / u, tx / u; ay = np.array([sok(x + a * .8, z + b * .8) for x, z, a, b in zip(px, pz, nx_, nz_)]); M = 13; G = np.zeros((len(ss), M + 2, 3)); GA = np.ones((len(ss), M + 2))
OY = [(7, .30, 2.2, .16), (15.5, .42, 3.2, .20), (24, .24, 1.6, .17), (31, .45, 3.8, .22), (40, .3, 2, .18), (49, .4, 2.8, .2)]
for k in range(M + 2):
    v = min(k, M) / M; y = ay - .6 + (py + .35 - ay + .6) * v; b = gurultu(ss, y * 1.2 + 50, 5.5, 11) * .55 + gurultu(ss, y * 1.6 + 90, 1.9, 12) * .22; de = .75 + b - 1.3 * v ** 2.2 + .35 * math.sin(v * 9); go = np.zeros_like(ss)
    for s, h_, g, b_ in OY: go = np.maximum(go, np.clip(1.35 - np.hypot((ss - s) / g, (v - h_) / b_), 0, .45) / .45)
    de = de - go * 2.4; uc = np.minimum(np.clip(ss / 3, 0, 1), np.clip((ls[-1] - ss) / 3, 0, 1)); de = de * uc
    if k > M: de = np.full_like(ss, -3.); y = np.array([hG(x - a * 3, z - c * 3) - .3 for x, z, a, c in zip(px, pz, nx_, nz_)])
    G[:, k] = np.column_stack([px + nx_ * de, y, pz + nz_ * de]); GA[:, k] = 1 - .82 * go - .25 * max(0, 1 - v * 6)
Na = np.cross(np.gradient(G, axis=0), np.gradient(G, axis=1)); Na /= np.linalg.norm(Na, axis=2, keepdims=True) + 1e-9; Na *= np.sign((Na[..., 0] * nx_[:, None] + Na[..., 2] * nz_[:, None] + Na[..., 1] * .6).mean())
for i in range(len(ss) - 1):
    for k in range(M + 1): w = [(i, k), (i + 1, k), (i + 1, k + 1), (i, k + 1)]; T.ekle([G[q] for q in w], np.array([Na[q] for q in w]), [(ss[q[0]] / OLCEK, -G[q][1] / OLCEK - (k > M - 1) * .2 * (q[1] - M)) for q in w], 'kaya', (1.05, 1.02, .98), [GA[q] for q in w])
kay = [(x + a * .9, z + b * .9) for x, z, a, b in zip(px[::4], pz[::4], nx_[::4], nz_[::4])]; carp([tuple(kl[0][:2])] + kay + [tuple(kl[-1][:2])], -20, 8)


def dipte(f, x, z): return min(float(f(x + a, z + b)) for a in (-.6, 0, .6) for b in (-.6, 0, .6))      # duvar dibi: cevredeki en alcak zemin (tam sinirdaki noktada yukari kot okunmasin)


def etek(H, a, b, alt, ust, n, kat, renk, m=6):      # iki doseme arasinda acikta kalan dikey araligi kapatir; alt, ust: (x, z) -> y; n: bakilan yon
    a, b = dz(*a[:2]), dz(*b[:2]); L = np.hypot(*(b - a)); n = dz(*n) / np.hypot(*n)
    for i in range(m): p, q = a + (b - a) * i / m, a + (b - a) * (i + 1) / m; y = [float(f(*k)) for f, k in ((alt, p), (alt, q), (ust, q), (ust, p))]; H.ekle([(k[0], v, k[1]) for k, v in zip((p, q, q, p), y)], (n[0], 0, n[1]), [(L * j / m / OLCEK, -v / OLCEK) for j, v in zip((i, i + 1, i + 1, i), y)], kat, renk) if max(y[2] - y[1], y[3] - y[0]) > .004 else None


for a, b in zip(kl[:-1], kl[1:]): etek(T, a, b, lambda x, z: hG(x, z) - 1., hG, disari(a, b), 'kaya', (.86, .82, .76), max(1, int(np.hypot(*(b[:2] - a[:2])))))      # kayaligin ustundeki topragin kenari


def cit(P, kal, ya, yb, kat, renk=(1, 1, 1), hedef=None, yer=None, ek=1.5, carpma=True, alt_ust=None):      # ince duvar: P [(x, z, tepe)]; sagi (dis) ya, solu (ic) yb zemini
    H = hedef or T; I = kaydir(duz(P), -kal, False); u = 0.
    for i, (a, b) in enumerate(zip(P[:-1], P[1:])):
        L = math.hypot(b[0] - a[0], b[1] - a[1]); ia, ib = I[i], I[i + 1]; o_ = disari(a, b, .5); y = (ya(a[0] + o_[0], a[1] + o_[1]), ya(b[0] + o_[0], b[1] + o_[1])); z = (yb(ia[0] - o_[0], ia[1] - o_[1]), yb(ib[0] - o_[0], ib[1] - o_[1]))
        H.duvar(a, b, min(y[0], dipte(ya, *a[:2])) - ek, min(y[1], dipte(ya, *b[:2])) - ek, a[2], b[2], kat, u, renk, yer=y); H.duvar(ib, ia, min(z[1], dipte(yb, *ib)) - ek, min(z[0], dipte(yb, *ia)) - ek, b[2], a[2], kat, -u, renk, yer=(z[1], z[0])); q = [(a[0], a[2], a[1]), (b[0], b[2], b[1]), (ib[0], b[2], ib[1]), (ia[0], a[2], ia[1])]; H.ekle(q, (0, 1, 0), [(u / OLCEK, 0), ((u + L) / OLCEK, 0), ((u + L) / OLCEK, kal / OLCEK), (u / OLCEK, kal / OLCEK)], kat, renk); u += L
        dolu([a[:2], b[:2], ib, ia], max(a[2], b[2]), .2)
        if carpma: carp([a[:2], b[:2]], min(y) - 2, max(a[2], b[2])); carp([ia, ib], min(z) - 2, max(a[2], b[2]))
    for i, (c, e) in ((0, (I[0], P[0][:2])), (-1, (P[-1][:2], I[-1]))): y = min(dipte(ya, *P[i][:2]), dipte(yb, *I[i])) - ek; H.duvar(c, e, y, y, P[i][2], P[i][2], kat, 0, renk)


# --- hendegin dis duvari; kuzeyde ustunde beyaz tirabzan
cit(HEN_G[::-1], .6, lambda x, z: hM(x, z), tb, 'karma', (.95, .92, .88), YK); HK3 = [(*p, 0.) for p in HEN_K]; HK3 = [(x, z, (tb(x, z) + .25) if i < 6 else (-5.6, .4, 2.4)[i - 6]) for i, (x, z, _) in enumerate(HK3)]; cit(HK3[::-1], .6, lambda x, z: hM(x, z), tb, 'karma', (.88, .84, .77), YK)
for a, b in zip(HK3[:6], HK3[1:7]):
    A, B = dz(a[0], a[2], a[1]), dz(b[0], b[2], b[1]); L = np.linalg.norm(B - A); d = (B - A) / L; ic = dz(d[2], 0, -d[0]); A, B = A + ic * -.3, B + ic * -.3; bey = (.86, .85, .82); X_ = (d[0], 0, d[2])
    for y, h_, g in ((.06, .12, .34), (.92, .14, .30)): T_ = (A + B) / 2 + dz(0, y, 0); YK.kutu(T_, (L, h_, g), d, DUZ, bey, puruz=.7, alt=True)
    for k in range(int(L / .33)): c = A + d * (k + .5) * L / int(L / .33); w = k % 9 == 0; YK.kutu(c + dz(0, .49, 0), (.3 if w else .1, .78 if not w else 1.02, .3 if w else .12), X_, DUZ, bey, puruz=.7)
    carp([(a[0], a[1]), (b[0], b[1])], -20, max(a[2], b[2]) + 1.1)

# ============================================================ giris: kapi evi, avlu, dis kule, kopru, merdiven, teras
def merdiven(H, p0, p1, y0, y1, w, m, kat='yamac', renk=(.84, .82, .78)):
    p0, p1 = dz(*p0), dz(*p1); L = np.hypot(*(p1 - p0)); d = (p1 - p0) / L; nn = dz(-d[1], d[0]); q = lambda s, k, y: (p0[0] + d[0] * s + nn[0] * k, y, p0[1] + d[1] * s + nn[1] * k)
    for i in range(m):
        s0, s1 = L * i / m, L * (i + 1) / m; y = y0 + (y1 - y0) * (i + .5) / m; a = y - (y1 - y0) / m if i else y0 - .3
        H.ekle([q(s0, -w, y), q(s1, -w, y), q(s1, w, y), q(s0, w, y)], (0, 1, 0), [(-w / OLCEK, s0 / OLCEK), (-w / OLCEK, s1 / OLCEK), (w / OLCEK, s1 / OLCEK), (w / OLCEK, s0 / OLCEK)], kat, renk, [.8, 1, 1, .8]); H.ekle([q(s0, -w, a), q(s0, w, a), q(s0, w, y), q(s0, -w, y)], (-d[0], 0, -d[1]), [(-w / OLCEK, 0), (w / OLCEK, 0), (w / OLCEK, .03), (-w / OLCEK, .03)], kat, tuple(.78 * c for c in renk))


def rampa(H, P, w, kat, renk=(1, 1, 1)):             # P: [(x, z, y)] egik doseme
    A = kaydir(duz(P), w, False); B = kaydir(duz(P), -w, False); u = 0
    for i in range(len(P) - 1): L = math.hypot(P[i + 1][0] - P[i][0], P[i + 1][1] - P[i][1]); H.ekle([(A[i][0], P[i][2], A[i][1]), (A[i + 1][0], P[i + 1][2], A[i + 1][1]), (B[i + 1][0], P[i + 1][2], B[i + 1][1]), (B[i][0], P[i][2], B[i][1])], (0, 1, 0), [(w / OLCEK, u / OLCEK), (w / OLCEK, (u + L) / OLCEK), (-w / OLCEK, (u + L) / OLCEK), (-w / OLCEK, u / OLCEK)], kat, renk); u += L


def kutu_kapi(H, K, ta, kat, renk, gir, yer, gen, boy, taban):          # icinden gecilen kule: K 4 kose, gir: kapili iki kenar no, gen/boy: kapi, taban(x, z)
    K = yonlu(K)
    for i, (a, b) in enumerate(zip(K, K[1:] + K[:1])):
        L = math.hypot(b[0] - a[0], b[1] - a[1]); y = (yer(*a), yer(*b)); m = dz(a[0] + b[0], a[1] + b[1]) / 2; d = (dz(*b) - dz(*a)) / L; ic = m - dz(-d[1], d[0]) * .7; es = min(taban(*m), taban(*ic)) - .05      # ic: kemerin ic yuzu, es: esik (rampanin altinda kalir)
        D = [dict(s=L / 2, g=gen, alt=es, boy=boy + taban(*m) - .02 - es, kemer='sivri', derin=.7, acik=True)] if i in gir else [mazgal(L / 2, max(y) + 2.6)]; H.duvar(a, b, min(dipte(yer, *a), taban(*m)) - 2, min(dipte(yer, *b), taban(*m)) - 2, ta, ta, kat, i * 7., renk, D, yer=y)
        if i in gir:                                 # kemerin arka yuzu: gecitten bakinca duvarin ici gorunmesin
            w = gen / 2 + .25; H.duvar(ic + d * w, ic - d * w, es - .3, es - .3, taban(*ic) + boy + .25, taban(*ic) + boy + .25, kat, 0, (.45, .435, .41), [dict(s=w, g=gen, alt=es, boy=boy + taban(*m) - .02 - es, kemer='sivri', derin=0, acik=True)], isik=.3)
            carp([a, dz(*a) + d * (L / 2 - gen / 2)], min(y) - 4, ta); carp([dz(*a) + d * (L / 2 + gen / 2), b], min(y) - 4, ta)
        else: carp([a, b], min(y) - 4, ta)
    H.tepe(K, ta, kat, renk); a, b = [(dz(*K[i]) + dz(*K[(i + 1) % 4])) / 2 for i in gir]; d = (b - a) / np.hypot(*(b - a)); nn = dz(-d[1], d[0]); w = gen / 2 + .25
    q = lambda p, k, y: (p[0] + nn[0] * k, y, p[1] + nn[1] * k); ya, yb = taban(*a), taban(*b); h_ = boy + .15
    for k, s in ((-w, 1), (w, -1)): H.ekle([q(a, k, ya - .3), q(b, k, yb - .3), q(b, k, yb + h_), q(a, k, ya + h_)], (nn[0] * s, 0, nn[1] * s), [(0, 0), (1, 0), (1, -.6), (0, -.6)], kat, (.6, .58, .55), .75, isik=.3)
    H.ekle([q(a, -w, ya + h_), q(b, -w, yb + h_), q(b, w, yb + h_), q(a, w, ya + h_)], (0, -1, 0), [(0, 0), (1, 0), (1, .4), (0, .4)], kat, (.5, .48, .46), .7, isik=.3); carp([a + nn * w, b + nn * w], min(ya, yb) - 3, ta); carp([a - nn * w, b - nn * w], min(ya, yb) - 3, ta)
    kc = icinde(K, X2, Z2); o = np.abs((X2 - a[0]) * nn[0] + (Z2 - a[1]) * nn[1]); UST[kc] = ta; TAV[kc] = np.where(o < w, ALT + h_, -50.)[kc]


KG = yonlu([GE(-2.5, -3.9), GE(-2.5, 3.9), GE(2.5, 3.9), GE(2.5, -3.9)]); kose = lambda K, a, b: [i for i in range(4) if {K[i], K[(i + 1) % 4]} == {a, b}][0]; eks = lambda x, z: float(yE(x, z)); avy = lambda x, z: eks(x, z) if icinde(AV, x, z) else tb(x, z)
kutu_kapi(YK, KG, 6.6, 'burc', (.9, .87, .82), (kose(KG, GE(-2.5, -3.9), GE(-2.5, 3.9)), kose(KG, GE(2.5, 3.9), GE(2.5, -3.9))), tb, 4.4, 3.9, eks)
KU = yonlu([PP(24, -3.8), PP(24, 3.8), PP(30.3, 3.8), PP(30.3, -3.8)]); kutu_kapi(T, KU, 12., 'burc', (.86, .84, .80), (kose(KU, PP(30.3, 3.8), PP(30.3, -3.8)), kose(KU, PP(24, -3.8), PP(24, 3.8))), lambda x, z: avy(x, z) if sD(x, z) > 27 else hM(x, z), 2.5, 3.5, eks)
# acik kapi kanatlari: sokakta mavi demir, kulede ahsap
for c, d, w, h_, r, y in ((dz(*GE(-1.7, 0)), ga, 2.15, 3.2, (.10, .24, .42), -1.7), (dz(*PP(29.6)), eu, 1.2, 2.7, (.30, .19, .11), 3.0), (dz(-56.45, 9.05), dz(.707, .707), 1.28, 2.6, (.27, .17, .10), 16.75)):
    nn = dz(-d[1], d[0])
    for s in (-1, 1): m = c + nn * s * (w - .05) + d * w * .5; (T if y > 0 else YK).kutu((m[0], y + h_ / 2, m[1]), (w, h_, .08), (d[0], 0, d[1]), DUZ, r, puruz=.55 if y < 0 else .8, metal=.5 if y < 0 else 0., alt=True)
# avlu dosemesi, basamaklar, yan duvarlar
def kesis(p, u, q, v): p, u, q, v = (np.asarray(w, float) for w in (p, u, q, v)); r = q - p; return p + u * float((r[0] * v[1] - r[1] * v[0]) / (u[0] * v[1] - u[1] * v[0]))      # iki dogrunun kesisimi


merdiven(YK, AVF, PP(30.2), 1.27, 2.8, 2.46, 10); BK, BG = kesis(AVF, avn, PP(30.3, -3.8), dz(*GE(2.5, -3.9)) - dz(*PP(30.3, -3.8))), kesis(AVF, avn, GE(2.5, 3.9), dz(-96.5, 11.8) - dz(*GE(2.5, 3.9))); SG0, SG1, SK0, SK1 = AVF + avn * 2.45, dz(*PP(30.2)) + avn * 2.45, AVF - avn * 2.45, dz(*PP(30.3, -2.6))
DOS = yonlu([GE(-2.7, -2.45), GE(-2.7, 2.45), GE(2.5, 2.45), GE(2.5, 3.9), tuple(BG), tuple(BK), GE(2.5, -3.9), GE(2.5, -2.45)]); P, U, _, _ = bolge_ag([DOS], yE(X, Z), g0, g0, 1., lambda x, z: icinde(DOS, x, z)); u = np.column_stack([(P[:, [0, 2]] - AVG) @ avn, (P[:, [0, 2]] - AVG) @ avd]) / OLCEK
n = np.column_stack([-(yE(P[:, 0] + .5, P[:, 2]) - yE(P[:, 0] - .5, P[:, 2])), np.ones(len(P)), -(yE(P[:, 0], P[:, 2] + .5) - yE(P[:, 0], P[:, 2] - .5))]); n /= np.linalg.norm(n, axis=1, keepdims=True)
for q in U: YK.ekle(P[q], n[q], u[q], 'yamac', (.78, .76, .72))
BAHG = yonlu([tuple(SG0), tuple(SG1), PP(30.25, 2.32), PP(30.3, 3.8), (-96.5, 11.8), tuple(BG)]); BAHK = yonlu([tuple(SK0), tuple(SK1), PP(30.3, -3.8), tuple(BK)]); yB = lambda x, z: 1.12 + .5 * np.clip(((np.asarray(x, float) - AVF[0]) * avd[0] + (np.asarray(z, float) - AVF[1]) * avd[1]) / 4.6, 0, 1)      # basamaklarin iki yanindaki toprak
for a, b, nn in ((SG0, SG1, avn), (SK0, dz(*PP(30.2)) - avn * 2.45, -avn)):      # basamak yanlari
    for i in range(10): p, q, y = a + (b - a) * i / 10, a + (b - a) * (i + 1) / 10, 1.27 + .153 * (i + .5); YK.ekle([(p[0], .9, p[1]), (q[0], .9, q[1]), (q[0], y, q[1]), (p[0], y, p[1])], (nn[0], 0, nn[1]), [(i * .46 / OLCEK, -.9 / OLCEK), ((i + 1) * .46 / OLCEK, -.9 / OLCEK), ((i + 1) * .46 / OLCEK, -y / OLCEK), (i * .46 / OLCEK, -y / OLCEK)], 'karma', (.80, .77, .72))
p, q = dz(*PP(30.2)), dz(*PP(30.25, 2.32)); YK.ekle([(p[0], 2.79, p[1]), (SG1[0], 2.79, SG1[1]), (q[0], 2.79, q[1])], (0, 1, 0), [(0, 0), (.38, 0), (.38, .1)], 'yamac', (.84, .82, .78)); nn = dz(-(q - SG1)[1], (q - SG1)[0]); nn = nn / np.hypot(*nn) * (1 if nn @ avn > 0 else -1); YK.ekle([(SG1[0], .9, SG1[1]), (q[0], .9, q[1]), (q[0], 2.79, q[1]), (SG1[0], 2.79, SG1[1])], (nn[0], 0, nn[1]), [(0, 0), (.1, 0), (.1, -.3), (0, -.3)], 'karma', (.80, .77, .72))
for a, b in ((SG0, BG), (SK0, BK)): m, L = (a + b) / 2, float(np.hypot(*(b - a))); YK.kutu((m[0], 1.24, m[1]), (L, .34, .24), (avn[0], 0, avn[1]), DUZ, (.68, .62, .53), puruz=.95)      # bahce kenar tasi
carp([tuple(BG), tuple(SG0), tuple(SG1), PP(30.25, 2.32)], -1, 6); carp([tuple(BK), tuple(SK0), tuple(SK1)], -1, 6)
Q = [GE(2.5, 3.9), (-96.5, 11.8), PP(30.3, 3.8)]; cit([(*q, eks(*p) + 1.6) for p, q in zip(Q, kaydir(Q, .5, False))], .5, lambda x, z: min(tb(x, z), hMG(x, z)) - .5, eks, 'karma', (.9, .87, .82), YK); Q = [PP(30.3, -3.8), GE(2.5, -3.9)]; cit([(*q, eks(*p) + 1.7) for p, q in zip(Q, kaydir(Q, .5, False))], .5, lambda x, z: tb(x, z) - 1, eks, 'karma', (.9, .87, .82), YK)
# kulenin ici ve tas ayak
sk = PP(1) - dz(*PP(0)); etek(YK, PP(30.4, -1.6), PP(30.4, 1.6), lambda x, z: 2.5, lambda x, z: 2.8, sk, 'yamac', (.66, .64, .61), 1); etek(YK, p, SG1 + (SG1 - p) * .03, lambda x, z: 2.5, lambda x, z: 2.79, -avd, 'yamac', (.66, .64, .61), 1)      # esigin alni
rampa(T, [(*PP(30.4), 2.8), (*PP(24), 4.85)], 1.6, 'yamac', (.7, .68, .64)); merdiven(T, PP(24), PP(19.7), 4.85, 6.2, 1.55, 8)
AY = yonlu([PP(19.7, -1.9), PP(19.7, 1.9), PP(24, 1.9), PP(24, -1.9)])
for w in (-1, 1): cit([(*PP(s, 1.9 * w), y) for s, y in (((24, 6.0), (19.7, 7.3)) if w < 0 else ((19.7, 7.3), (24, 6.0)))][::-1], .35, hM, lambda x, z: float(yol_y(sD(x, z))) + 1.5, 'burc', (.86, .84, .8))
a, b = PP(19.7, 1.9), PP(19.7, -1.9); T.duvar(a, b, dipte(hM, *a) - 2, dipte(hM, *b) - 2, 6.2, 6.2, 'burc', 0, (.86, .84, .8), yer=(hM(*a), hM(*b)))
cit([(*PP(19.9, 1.95), .15), (*PP(12.9, 1.95), .15)], .6, hMG, hMK, 'burc', (.86, .84, .8))          # koprunun altinda hendegi bolen set duvari
# kopru: celik kirisli ahsap doseme, korkulukta bayraklar
rampa(T, [(*PP(19.75), 6.2), (*PP(12.95), 6.5)], 1.75, 'tahta', (.95, .93, .9)); BAY = []; cel = (.10, .10, .11)
for w in (-1.72, 1.72):
    a, b = dz(PP(19.9, w)[0], 5.98, PP(19.9, w)[1]), dz(PP(12.8, w)[0], 6.28, PP(12.8, w)[1]); T.kutu((a + b) / 2 - dz(0, .12, 0), (np.linalg.norm(b - a), .55, .16), b - a, DUZ, cel, puruz=.5, metal=.7, alt=True); carp([PP(19.9, w * 1.04), PP(12.8, w * 1.04)], 5.2, 7.6)
    for q, r_ in ((1.08, .03), (.75, .014), (.55, .014), (.35, .014), (.15, .014)): T.boru(a + dz(0, .24 + q, 0), b + dz(0, .24 + q, 0), r_, cel, 6, puruz=.45, metal=.8)
    for k in range(8): c = a + (b - a) * k / 7; T.kutu(c + dz(0, .78, 0), (.045, 1.1, .045), b - a, DUZ, cel, puruz=.45, metal=.8)
    for k in range(10): c = a + (b - a) * (k + .5) / 10; BAY.append([*(c + dz(0, 1.27, 0) + dz(ev[0], 0, ev[1]) * .05 * np.sign(w)), math.atan2(ev[0] * w, ev[1] * w), .62, .93])
T.ekle([(*PP(19.7, -1.7)[:1], 5.9, PP(19.7, -1.7)[1]), (PP(19.7, 1.7)[0], 5.9, PP(19.7, 1.7)[1]), (PP(13, 1.7)[0], 6.2, PP(13, 1.7)[1]), (PP(13, -1.7)[0], 6.2, PP(13, -1.7)[1])], (0, -1, 0), [(0, 0), (.5, 0), (.5, 1), (0, 1)], DUZ, (.12, .12, .13), .6)
# merdiven kutlesi ve kuzey istinat duvari (basamakli korkuluk)
merdiven(T, PP(13), PP(-1), 6.5, 9.9, 1.9, 21); a, b = dz(*PP(3.4, 1.9)), dz(*PP(-1, 1.9)); sg = lambda x, z: hG(x, z) + .02; yb_ = lambda x, z: float(yol_y(sD(x, z)))
etek(T, a, b, lambda x, z: yb_(x, z) - .3, sg, PP(0, -1) - dz(*PP(0)), 'karma', (.80, .77, .71), 14); etek(T, b, PP(-1, -1.9), lambda x, z: 9.6, sg, PP(1) - dz(*PP(0)), 'yamac', (.66, .64, .61), 8)
for k in range(21):                                  # basamaklarin acik yani
    s0, s1 = 13 - 14 * k / 21, 13 - 14 * (k + 1) / 21; y = 6.5 + 3.4 * (k + .5) / 21
    if s1 < 3.4: etek(T, PP(s0, 1.9), PP(s1, 1.9), lambda x, z: y - .5, lambda x, z: y, PP(0, 1) - dz(*PP(0)), 'yamac', (.66, .64, .61), 1)
a, b = PP(13, -1.9), PP(13, 1.9); T.duvar(a, b, dipte(hM, *a) - 2, dipte(hM, *b) - 2, 6.5, 6.5, 'burc', 0, (.9, .88, .84), yer=(hM(*a), hM(*b))); carp([a, b], -8, 6.0)
kz_alt = lambda x, z: hM(x, z) if sD(x, z) > 4.2 else hK(x, z)
for k in range(5): s0, s1 = 13 - 2.8 * k, 13 - 2.8 * (k + 1); cit([(*PP(s0, -1.9), 7.75 + .72 * k), (*PP(s1, -1.9), 7.75 + .72 * k)][::-1], .55, kz_alt, lambda x, z: float(yol_y(sD(x, z))), 'burc', (.92, .9, .86))
cit([RW[k] for k in (4, 3, 2)] + [(*PP(-1, -1.9), 10.95)], .7, hK, hG, 'karma', (.9, .87, .82)); a = [(*PP(s, 1.9), y) for s, y in ((13, 7.45), (7.9, 8.7), (3.2, 9.8))]; cit(a, .45, lambda x, z: hM(x, z) if sD(x, z) > 7.8 else hG(x, z), lambda x, z: float(yol_y(sD(x, z))), 'burc', (.92, .9, .86))
# teras: yolun dis kenarinda alcak duvar
o_ = kaydir(duz(TP), 2.45, False); o_ = [tuple(p) for p in o_]; Q = [(*PP(3.2, 1.9), 9.85)] + [(x, z, y + .75) for (x, z), (_, _, y) in zip(o_[1:4], TP[1:4])] + [(-62.2, 8.6, 17.4), (-60.7, 11.2, 18.9)]; Q = Q if disari(Q[1], Q[2])[0] < 0 else Q; cit(Q[::-1] if disari(Q[1], Q[2])[0] > 0 else Q, .45, hG, hG, 'karma', (.86, .83, .78))
log('giris', T.n, YK.n)

for c in ((-67.4, 102.4), (-40.2, 102.5)):             # haritada yuvarlak gorunen alcak tas halkalar (bina degil)
    q = [(c[0] + 2.9 * math.cos(-2 * math.pi * k / 20), c[1] + 2.9 * math.sin(-2 * math.pi * k / 20)) for k in range(21)]; cit([(*p, tb(*c) + .48) for p in q][:: 1 if disari(q[0], q[1]) @ (dz(*q[0]) - dz(*c)) > 0 else -1], .45, tb, tb, 'yamac', (.98, .96, .92), YK)

# ============================================================ kapidan ic avluya cikan gecit
def kesit(q0, q1, q2): a, b = [(dz(*v[:2]) - dz(*u[:2])) for u, v in ((q0, q1), (q1, q2))]; a, b = a / max(np.hypot(*a), 1e-9), b / max(np.hypot(*b), 1e-9); d = a + b; d /= np.hypot(*d); return d, 1 / max(.6, float(d @ b) if np.hypot(*b) > .5 else 1)
IST = [GEC[0]]
for a, b in zip(GEC[:-1], GEC[1:]): m = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 1.6)); IST += [tuple(np.array(a) + (np.array(b) - np.array(a)) * k / m) for k in range(1, m + 1)]
HAL = []; ns = sum(1 for q in IST if (dz(*q[:2]) - dz(*GEC[GKES][:2])) @ dz(.934, .357) <= .01)
for i, q in enumerate(IST):
    d, c = kesit(IST[max(i - 1, 0)], q, IST[min(i + 1, len(IST) - 1)]) if 0 < i < len(IST) - 1 else (dz(.707, .707) if i == 0 else dz(.934, .357), 1.); w = q[3]; q = q if i else (*(dz(*q[:2]) + d * .58), q[2]); nn = dz(-d[1], d[0]) * c; r = [(-w, 0.), (-w, GT - 1.55)] + [(-w * math.cos(math.pi * k / 10), GT - 1.55 + 1.55 * math.sin(math.pi * k / 10)) for k in range(1, 10)] + [(w, GT - 1.55), (w, 0.)]; HAL.append([(q[0] + nn[0] * k, q[2] + h_, q[1] + nn[1] * k) for k, h_ in r])
u = 0.; LMB = []
for i in range(ns - 1):
    L = math.hypot(IST[i + 1][0] - IST[i][0], IST[i + 1][1] - IST[i][1]); A, B = HAL[i], HAL[i + 1]; mr = (np.mean(A, 0) + np.mean(B, 0)) / 2; cev = 0.; ko = .52 if .8 < u < 12 else .62
    for k in range(len(A) - 1):
        p = [np.array(v) for v in (A[k], B[k], B[k + 1], A[k + 1])]; nn = np.cross(p[1] - p[0], p[3] - p[0]); nn /= np.linalg.norm(nn) + 1e-9; nn = nn if nn @ (mr - sum(p) / 4) > 0 else -nn; h_ = np.linalg.norm(p[3] - p[0]); T.ekle(p, nn, [(u / OLCEK, -cev / OLCEK), ((u + L) / OLCEK, -cev / OLCEK), ((u + L) / OLCEK, -(cev + h_) / OLCEK), (u / OLCEK, -(cev + h_) / OLCEK)], 'karma', (ko, ko * .97, ko * .92), .62 if i else .8, isik=.25); cev += h_
    u += L
    if i % 5 == 3: LMB.append([float(v) for v in (IST[i][0], IST[i][2] + GT - .55, IST[i][1])])
q = IST[ns - 1]; d = dz(.934, .357); nn = dz(-d[1], d[0]); a, b = dz(*q[:2]) - nn * 3.2, dz(*q[:2]) + nn * 3.2; a, b = (a, b) if disari(a, b) @ d > 0 else (b, a); T.duvar(a, b, q[2] - 1, q[2] - 1, hI(*q[:2]) + 1., hI(*q[:2]) + 1., 'karma', 0, (.95, .92, .88), [dict(s=3.2, g=q[3] * 2, alt=q[2] - .05, boy=GT, kemer='yuvarlak', kemer_boy=1.55, derin=.4, acik=True)], yer=(q[2], q[2]))
kn = [(IST[i], HAL[i][0], HAL[i][-1]) for i in range(ns - 1, len(IST))]; carp([a, b], hI(*q[:2]) - .4, hI(*q[:2]) + 1.)
for y in (0, 1):
    e = [k[1 + y] for k in kn]; e = [(p[0], p[2], hI(p[0], p[2]) + .85) for p in e]; e = e[::-1] if y == 0 else e; d_ = disari(e[0][:2], e[1][:2]); mm = dz(*kn[0][0][:2]); s = (dz(*e[0][:2]) - mm) @ d_ if True else 0; e = e if (mm - dz(*e[0][:2]) if y == 0 else mm - dz(*e[-1][:2])) @ disari(e[0][:2], e[1][:2]) > 0 else e[::-1]
    cit(e, .5, lambda x, z: float(ge(x, z)[1]), hI, 'karma', (.95, .92, .88), ek=.6)
top = [(q[0], q[1], q[2]) for q in IST]
for i in range(len(top) - 1):                        # basamaklar
    a, b = top[i], top[i + 1]; L = math.hypot(b[0] - a[0], b[1] - a[1]); w = max(IST[i][3], IST[i + 1][3]); merdiven(T, a[:2], b[:2], a[2], b[2], w + .12, max(1, round(abs(b[2] - a[2]) / .175)), 'yamac', (.62, .60, .56) if i < ns - 1 else (.86, .84, .8))
    if i:                                            # donemecte iki basamak kolu arasinda acilan kama
        c, d0, d1 = dz(*a[:2]), dz(*a[:2]) - dz(*top[i - 1][:2]), dz(*b[:2]) - dz(*a[:2]); d0, d1 = d0 / np.hypot(*d0), d1 / np.hypot(*d1); y = a[2] - abs(a[2] - top[i - 1][2]) / max(1, round(abs(a[2] - top[i - 1][2]) / .175)) / 2 - .004
        for k in (-w - .12, w + .12): u, v = c + dz(-d0[1], d0[0]) * k, c + dz(-d1[1], d1[0]) * k; YK.ekle([(c[0], y, c[1]), (u[0], y, u[1]), (v[0], y, v[1])], (0, 1, 0), [(0, 0), (.25, 0), (.25, .05)], 'yamac', (.62, .60, .56) if i < ns - 1 else (.86, .84, .8)) if np.hypot(*(u - v)) > .004 else None
d = dz(*top[-1][:2]) - dz(*top[-2][:2]); d /= np.hypot(*d); nn = dz(-d[1], d[0]) * (IST[-1][3] + .14); c = dz(*top[-1][:2]); etek(T, c - nn, c + nn, lambda x, z: 26.9, lambda x, z: hI(x, z) + .02, -d, 'yamac', (.68, .66, .62), 8)
for y in (0, -1): carp([(h_[y][0], h_[y][2], q[2]) for h_, q in zip(HAL[1:ns], IST[1:ns])], lambda x, z: float(ge(x, z)[1]) - 2, lambda x, z: float(ge(x, z)[1]) + 3.2)
log('gecit', len(IST), 'kesit,', ns, 'kapali')

# ============================================================ ic avlu: kalintilar, cati ortuleri, yuruyus yolu, toplar, bayrak
T.kir = .3
YL = [CK, (-20, 25.8), (-14, 31.5), (-2, 34.5), (12, 34.8), (24, 31), (31, 28.5), (45, 30.5), (49.5, 22), (47, 8), (38, -4), (27, -23), (12, -34), (-2, -45), (-12, -50)]; ince = [YL[0]]
for a, b in zip(YL[:-1], YL[1:]): m = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 1.5)); ince += [tuple(dz(*a) + (dz(*b) - dz(*a)) * k / m) for k in range(1, m + 1)]
ince = np.array(ince); 
for _ in range(3): ince[1:-1] = (ince[:-2] + 2 * ince[1:-1] + ince[2:]) / 4

def kalinti(c, en, boy, aci, h_=(.5, 1.3), kal=.75, bos=.14):
    c = dz(*c); X_, Z_ = dz(math.cos(aci), math.sin(aci)), dz(-math.sin(aci), math.cos(aci)); K = [c + X_ * a * en / 2 + Z_ * b * boy / 2 for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    t = np.linspace(0, 1, 9)[:, None]; q = np.concatenate([a + (b - a) * t for a, b in zip(K, K[1:] + K[:1])]); u = cizgiye(ince, q[:, 0], q[:, 1])[0].min(); assert u > 2 and not icinde(K, ince[:, 0], ince[:, 1]).any(), ('kalinti yolun ustunde', c, u)
    for a, b in zip(K, K[1:] + K[:1]):
        L = np.hypot(*(b - a)); d = (b - a) / L; s = 0.
        while s < L - .5:
            w = min(rr.uniform(.8, 2.0), L - s); y = rr.uniform(*h_)
            if rr.random() > bos: m = a + d * (s + w / 2); g = hI(*m); T.kutu((m[0], g + y / 2 - .3, m[1]), (w + .01, y + .6, kal * rr.uniform(.85, 1.1)), (d[0], 0, d[1]), 'karma', (.90 + rr.uniform(-.08, .06),) * 3); dolu([tuple(m + d * w * i / 2 + dz(-d[1], d[0]) * j * kal / 2) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))], g + y)
            s += w
        carp([a, b], hI(*a) - 1, hI(*a) + 1.1)


for q in (((-4, 8), 13, 9, .12), ((9, 6), 9, 11, .10), ((24, 14), 12, 8, -.2), ((-6, 46), 15, 8, .04), ((14, 47), 11, 9, -.06), ((30, 40), 10, 9, -.35), ((38, 17), 8, 9, .25), ((21, -8), 11, 9, .5), ((4, -21), 12, 8, .35), ((-8, -36), 9, 6, .6), ((-37, 44), 7, 9, .2)): kalinti(*q)


def tonoz_cati(K, sac=2.7, ege=2.6, renk=(.90, .91, .92)):         # beyaz celik koruma catisi: K dort kose, uzun kenar K0-K1
    K = [dz(*k) for k in K]; g = max(hI(*k) for k in K); m = 14
    for i in range(m):
        a, b = [(-math.cos(math.pi * (k / m * .84 + .08)), math.sin(math.pi * (k / m * .84 + .08))) for k in (i, i + 1)]; f = lambda t, u_: (lambda e: (e[0], g + sac + (t[1] - .25) * ege, e[1]))((K[0] if u_ == 0 else K[1]) * (.5 - t[0] / 2) + (K[3] if u_ == 0 else K[2]) * (.5 + t[0] / 2)); p = [np.array(v) for v in (f(a, 0), f(a, 1), f(b, 1), f(b, 0))]; nn = np.cross(p[1] - p[0], p[3] - p[0]); nn /= np.linalg.norm(nn); nn = nn if nn[1] > 0 else -nn
        T.ekle(p, nn, [(0, 0)] * 4, DUZ, renk, puruz=.38, metal=.25, isik=.15); T.ekle([v - dz(0, .06, 0) for v in p], -nn, [(0, 0)] * 4, DUZ, (.55, .56, .57), .6, puruz=.6, isik=0.); e1, e3 = K[1] - K[0], K[3] - K[0]
        for j, k, y in ((0, 3, -e1), (1, 2, e1), *(((0, 1, -e3),) if i == 0 else ()), *(((3, 2, e3),) if i == m - 1 else ())): T.ekle([p[j], p[k], p[k] - dz(0, .06, 0), p[j] - dz(0, .06, 0)], (y[0] / np.hypot(*y), 0, y[1] / np.hypot(*y)), [(0, 0)] * 4, DUZ, renk, puruz=.38, metal=.25)
    for j in range(5):
        for s, e in ((0, 1), (3, 2)): c = K[s] + (K[e] - K[s]) * j / 4 * .98 + (K[(s + 2) % 4 if False else (3 - s)] - K[s]) * .02; T.boru((c[0], hI(*c) - .3, c[1]), (c[0], g + sac, c[1]), .09, (.55, .56, .58), 6, puruz=.4, metal=.6); carp([tuple(c + dz(-.12, 0)), tuple(c + dz(.12, 0))], g - 3, g + 3)


tonoz_cati([(-14, 1), (-3.5, -23), (-17, -29), (-27.5, -5)]); tonoz_cati([(-21.5, -19), (-39, -27), (-44, -16), (-26.5, -8)], 2.4, 2.2); tonoz_cati([(-14, -47), (-27.5, -29), (-34, -34), (-21, -52)], 2.5, 2.3)
for q in (((-15.5, -14), 14, 9, 1.98), ((-32, -17.5), 13, 8, .43), ((-24, -40.5), 14, 5, -.93)): kalinti(q[0], q[1], q[2], q[3], (.3, .9))
# kemerli eski yapi (batida, surun icinde)
K = yonlu([(-44.5, 30), (-41.5, 41), (-34.5, 39), (-37.5, 28)]); g = min(hI(*k) for k in K); oz = {i: dict(delik=[dict(s=math.hypot(b[0] - a[0], b[1] - a[1]) * q, g=1.9, alt=g + .15, boy=3.1, kemer='yuvarlak', derin=1.3) for q in ((.25, .75) if math.hypot(b[0] - a[0], b[1] - a[1]) > 9 else (.5,))]) for i, (a, b) in enumerate(zip(K, K[1:] + K[:1]))}; T.prizma(K, g + 5.1, lambda x, z: hI(x, z) - .8, 'burc', (.84, .82, .78), oz, hI); dolu(K, g + 5.1); carp(K, g - 2, g + 5, True)
# ahsap yuruyus yolu ve celik korkuluk
yy = np.array([hI(*p) for p in ince]) + .07; rampa(T, [(p[0], p[1], y) for p, y in zip(ince, yy)], 1.25, 'tahta', (1., .97, .93)); k = icinde(IC, X2, Z2) & ~(kp | ka) & (cizgiye(ince, X2, Z2)[0] < 1.3); ALT[k] += .07; SER[k] = 3; ko = kaydir(ince, 1.3, False)
for i in range(6, len(ko) - 1):
    a, b = [dz(p[0], hI(*p) + .05, p[1]) for p in (ko[i], ko[i + 1])]; gri = (.62, .63, .65); T.boru(a, a + dz(0, 1.05, 0), .035, gri, 6, puruz=.3, metal=.9)
    for q in (1.05, .7, .35): T.boru(a + dz(0, q, 0), b + dz(0, q, 0), .022 if q < 1 else .032, gri, 6, puruz=.3, metal=.9)
    carp([ko[i], ko[i + 1]], a[1] - 1, a[1] + 1)
for c, aci in (((44, 40), .7), ((-30, 55), 2.2)):       # eski toplar
    y = hI(*c); d = dz(math.cos(aci), .10, math.sin(aci)); m = dz(c[0], y + .72, c[1]); T.boru(m - d * .9, m + d * 1.5, .19, (.12, .13, .12), 10, .12, True, puruz=.5, metal=.7); X_ = (d[0], 0, d[2])
    for s in (-1, 1): v = m + dz(-d[2], 0, d[0]) * .42 * s - dz(0, .3, 0); T.boru(v - dz(-d[2], 0, d[0]) * .05, v + dz(-d[2], 0, d[0]) * .05, .42, (.26, .19, .13), 12, None, True, puruz=.85)
    T.kutu(m - d * .5 - dz(0, .32, 0), (1.7, .22, .5), X_, DUZ, (.24, .17, .11), puruz=.85); carp([(c[0] - .8, c[1]), (c[0] + .8, c[1])], y - 1, y + 1)
BD = (-40.2, 51.); by = hI(*BD); T.boru((BD[0], by - .5, BD[1]), (BD[0], by + 17.2, BD[1]), .13, (.86, .87, .88), 10, .06, puruz=.35, metal=.4); T.kutu((BD[0], by + .3, BD[1]), (1.8, 1., 1.8), kat='karma'); carp([(BD[0] - .9, BD[1] - .9), (BD[0] + .9, BD[1] - .9), (BD[0] + .9, BD[1] + .9), (BD[0] - .9, BD[1] + .9)], by - 1, by + 1, True)
# duvar diplerinde projektorler
ISI = []
for (x0, z0_, _), (x1, z1_, _), (xx, zz, y) in zip(DIP[-1:] + DIP[:-1], DIP[1:] + DIP[:1], DIP):
    v = dz(-(z1_ - z0_), x1 - x0); v /= np.hypot(*v); c = dz(xx, zz) + v * 3.4
    if icinde(HP, *c) and not icinde(SH, *c) and np.hypot(*(c - dz(-60, 3))) > 16 and all(np.hypot(*(c - dz(q[0], q[1]))) > 7 for q in ISI): h_ = hK(*c) if icinde(KY, *c) else hG(*c); ISI.append([c[0], c[1]]); T.kutu((c[0], h_ + .45, c[1]), (.42, .26, .16), (v[1], 0, -v[0]), DUZ, (.70, .71, .72), Y=(-v[0] * .5, .86, -v[1] * .5), puruz=.4, metal=.3, alt=True); T.boru((c[0], h_ - .2, c[1]), (c[0], h_ + .4, c[1]), .03, (.5, .5, .52), 5)
log('ic avlu', T.n)

# ============================================================ zemin aglari
golge = np.maximum(TEP, np.where(UST > -200, UST, YOK)); fark = np.clip((golge - ALT) / 5, 0, 1); fark[UST > -200] = 0; ak = cv2.GaussianBlur(fark.astype(np.float32), (0, 0), 2.6); AOY = np.clip(1.05 - .75 * ak, .5, 1); ao_o = lambda x, z: np.clip(ornek(AOY, g0, g0, .5, x, z), 0, 1)


def normaller(F, P):
    e = .6; f = lambda x, z: ornek(F, g0, g0, 1., x, z); q = np.column_stack([f(P[:, 0] - e, P[:, 2]) - f(P[:, 0] + e, P[:, 2]), np.full(len(P), 2 * e), f(P[:, 0], P[:, 2] - e) - f(P[:, 0], P[:, 2] + e)]); return q / np.linalg.norm(q, axis=1, keepdims=True)


HP2 = HP + [PP(6.6, -1.9)]; SHm = [tuple(map(float, p)) for p in duz(SH)]
for k, y in (((60.95, 43.05), (62.8, 43.4)), ((-47.55, 48.45), (-48.3, 46.5))): SHm.insert(min(range(len(SHm)), key=lambda q: math.hypot(SHm[q][0] - y[0], SHm[q][1] - y[1])) + 1, k)      # surun burca girdigi iki ic kose
sur_ic = duz(kaydir(SHm, -.9)); GD = [duz(FAS and KUS)]; AYK = yonlu([PP(13, -1.9), PP(13, 1.9), PP(-1, 1.9), PP(-1, -1.9)]); KAP = yonlu([(-56.0, 7.0), (-58.45, 9.45), (-54.8, 13.1), (-52.4, 10.7)])


def zemin_ag(F, halka, sec, renk_fn):
    P, U, _, _ = bolge_ag(halka, F, g0, g0, 1., sec); kul = np.unique(U); y = np.zeros(len(P), int); y[kul] = np.arange(len(kul)); P = P[kul]; U = y[U]; Nn = normaller(F, P); W, C = renk_fn(P, Nn); C = np.column_stack([C, ao_o(P[:, 0], P[:, 2])]); return P, Nn.astype(np.float32), (np.clip(C, 0, 1) * 255 + .5).astype(np.uint8), (np.clip(W / W.sum(1, keepdims=True), 0, 1) * 255 + .5).astype(np.uint8), U.astype(np.int32)


def yamac_renk(P, Nn):          # agirliklar: toprak, kuru ot, kaya, cakil
    x, y, z = P.T; dik = np.clip((.80 - Nn[:, 1]) / .14, 0, 1); g1, g2, g3 = gurultu(x, z, 9, 21), gurultu(x, z, 3.5, 22), gurultu(x, z, 17, 23); u = cizgiye(DIP, x, z, True)[0]; gun = np.clip((z - 40) / 14, 0, 1) * (x > -44); bat = np.clip((-46 - x) / 8, 0, 1) * (z > 18); kuzey = np.clip((-14 - z) / 12, 0, 1); yol = np.clip(1.4 - cizgiye(TP, x, z)[0] / 2.6, 0, 1)
    ot = np.clip(.42 + .30 * g1 + .22 * g2, 0, 1) * (1 - .82 * gun) + .45 * bat; to = np.clip(.55 - .30 * g1 + .15 * g3 - .12 * kuzey, .05, 1) + .5 * gun * np.clip((u - 2.2) / 2, 0, 1); ck = np.clip(.25 + .3 * g3 - .1 * g2, 0, 1) + gun * np.clip((3.2 - u) / 2, 0, 1) * 1.2 + .35 * kuzey; ky_ = dik * (1.1 + .5 * g2) * (1 + kuzey)
    W = np.column_stack([to, ot, np.clip(ky_, 0, 3), ck]).clip(0); W = W * (1 - yol[:, None]) + yol[:, None] * np.array([.95, .05, 0, .35]); gri = np.clip(np.maximum(np.maximum((-6 - z) / 14, (x - 40) / 14), (-52 - x) / 8), 0, 1)[:, None]; C = (np.array([.80, .80, .80]) * (1 - gri) + np.array([.66, .74, .87]) * gri) * (1 + .05 * g3[:, None]); C *= 1 + yol[:, None] * np.array([.06, -.02, -.08]); return W, C


def ic_renk(P, Nn):
    x, y, z = P.T; g1, g2 = gurultu(x, z, 8, 31), gurultu(x, z, 3, 32); u = cizgiye(ince, x, z)[0]; yk = np.clip(2.4 - u, 0, 1); return np.column_stack([.10 + .10 * g2.clip(0), np.clip(.95 + .3 * g1, .2, 2), 0 * x, np.clip(.30 - .3 * g1 + yk, 0, 2)]).clip(0) + 1e-3, np.tile([.8, .79, .76], (len(P), 1)) * (1 + .04 * g1[:, None])


def hendek_renk(P, Nn):
    x, y, z = P.T; g1, g2 = gurultu(x, z, 8, 41), gurultu(x, z, 3, 42); bah = (~DERIN(x, z)).astype(float)[:, None]; W = np.column_stack([.25 - .15 * g1 + .55 * (1 - bah[:, 0]), .25 + .2 * g2 + bah[:, 0], 0 * x, .45 + .25 * g1]).clip(.01); return W, np.array([.86, .92, 1.]) * (1 - bah) + np.array([.52, .74, .36]) * bah * (1 + .06 * g1[:, None])


KY2 = yonlu([PP(13.5, -1.55), PP(-1, -1.55), (-70.0, -16.85), (-60.05, -17.25), (-52.1, -13.85), (-48, -16.5), (-48, -120), (-120, -120), (-120, -7)])     # iki topragin siniri istinat duvarinin icinden gecer, disari tasmaz
hal = [HP2, sur_ic, RW_p := yonlu([PP(6.6, -1.9)] + [p[:2] for p in RW[1:]] + [tuple(p) for p in kaydir(duz(RW), .6 if disari(RW[1], RW[2])[1] > 0 else -.6, False)[:0:-1]]), AYK, KAP, KY2]
hsec = lambda x, z: icinde(HP2, x, z) & ~icinde(sur_ic, x, z) & ~icinde(AYK, x, z) & ~icinde(KAP, x, z); ZM = [zemin_ag(HG, hal, lambda x, z: hsec(x, z) & ~icinde(KY2, x, z), yamac_renk), zemin_ag(HK, hal, lambda x, z: hsec(x, z) & icinde(KY2, x, z), yamac_renk)]
sol, sag = [[(h_[y][0], h_[y][2]) for h_ in HAL[ns - 1:]] for y in (0, -1)]; KESIK = yonlu(sol + sag[::-1]); IC2 = duz(kaydir(duz(HAT), -.6)); ZM.append(zemin_ag(HI, [IC2, KESIK], lambda x, z: icinde(IC2, x, z) & ~icinde(KESIK, x, z), ic_renk)); SET = [PP(26, 1.7), PP(5, 1.7), PP(5, -30), PP(26, -30)]; ZY = [zemin_ag(HMG, [MP, SET], lambda x, z: icinde(MP, x, z) & ~DERIN(x, z), hendek_renk), zemin_ag(HMK, [MP, SET], lambda x, z: icinde(MP, x, z) & DERIN(x, z), hendek_renk)]
ZM.append(zemin_ag(yB(X, Z) + gurultu(X, Z, 3, 51) * .06, [BAHG, BAHK], lambda x, z: icinde(BAHG, x, z) | icinde(BAHK, x, z), lambda P, Nn: (np.column_stack([.75 - .3 * gurultu(P[:, 0], P[:, 2], 2.5, 52), .35 + .35 * gurultu(P[:, 0], P[:, 2], 2.5, 52), 0 * P[:, 0], np.full(len(P), .12)]).clip(.01), np.tile([.74, .86, .56], (len(P), 1)))))


def kaya_ag(c, r, tohum, w=None):                           # yamactan cikan kaya: gurultuyle bozulmus basik kure, yarisi gomulu
    ro = np.random.default_rng(tohum); nu, nv = 33, 17; a, b = np.meshgrid(np.linspace(0, 2 * np.pi, nu), np.linspace(-.5, np.pi / 2, nv)); q = np.stack([np.cos(b) * np.cos(a), np.sin(b), np.cos(b) * np.sin(a)], -1); s = lambda f, t: gurultu(q[..., 0] * f + q[..., 1] * f * .8, q[..., 2] * f - q[..., 1] * f * .6, 1., t)
    m = ro.normal(size=(15, 3)); m[:, 1] = np.abs(m[:, 1]) * .8; m = np.r_[m / np.linalg.norm(m, axis=1, keepdims=True), [[0, 1, 0], [.96, .28, 0], [-.6, .28, .75], [-.4, .28, -.87]]]; h = np.r_[ro.uniform(.66, 1.02, 15), .72, .8, .84, .8]; k = (h / np.maximum(q @ m.T, .05)).min(-1).clip(0, 1.25)      # duzlemlerle kesilmis govde
    k *= 1 + .07 * s(2.3, tohum) + .05 * s(6., tohum + 1); k[:, -1] = k[:, 0]; k[-1] = k[-1].mean(); p = q * k[..., None] * np.asarray(r); kt = r[1] * .30; f = p[..., 1] / kt + .35 * s(1.6, tohum + 2); f[:, -1] = f[:, 0]; f[-1] = f[-1].mean(); o = f - np.floor(f); p[..., 1] += (np.where(o < .75, .12, (o - .75) * 3.5) - o * .55) * kt * .8; ci = 1 - .10 * np.exp(-((o - .78) / .13) ** 2); p[..., 0] *= ci; p[..., 2] *= ci      # yatay katmanlar
    w = tohum * 1.3 if w is None else w; x, z = p[..., 0] * math.cos(w) - p[..., 2] * math.sin(w), p[..., 0] * math.sin(w) + p[..., 2] * math.cos(w); p = np.stack([x + c[0], p[..., 1] + c[2] - r[1] * .22, z + c[1]], -1); u_ = np.gradient(p, axis=1); u_[:, 0] = u_[:, -1] = (p[:, 1] - p[:, -2]) / 2; N = np.cross(np.gradient(p, axis=0), u_); N /= np.linalg.norm(N, axis=2, keepdims=True) + 1e-9; N *= np.sign((N * (p - np.array([c[0], c[2] - r[1], c[1]]))).sum(-1).mean()); N[-1] = (0, 1, 0)
    i, j = np.mgrid[0:nv - 1, 0:nu - 1]; o = i * nu + j; U = np.stack([o, o + 1, o + nu + 1, o, o + nu + 1, o + nu], -1).reshape(-1, 3); P = p.reshape(-1, 3).astype(np.float32); f = np.cross(P[U[:, 1]] - P[U[:, 0]], P[U[:, 2]] - P[U[:, 0]]); m = N.reshape(-1, 3)[U].mean(1); t = (f * m).sum(1) > 0; U[t] = U[t][:, [0, 2, 1]]
    C = np.tile([.63, .65, .67, 1.], (len(P), 1)); C[:, :3] *= (.86 + .2 * ci.ravel() ** 4)[:, None]; C[:, 3] = np.clip(.45 + .55 * (P[:, 1] - c[2]) / r[1] * 1.6, .4, 1) * (ci.ravel() ** 3); W = np.tile([.06, .10, .84, 0], (len(P), 1)); return P, N.reshape(-1, 3).astype(np.float32), (C.clip(0, 1) * 255).astype(np.uint8), (W * 255).astype(np.uint8), U.astype(np.int32)


for q, (x, z, r) in enumerate(((-48.5, -27, (3.2, 2.2, 2.4)), (-53, -21, (2.6, 1.9, 2.2)), (-46, -34, (2.2, 1.5, 1.8)), (-57, -33, (2.8, 1.5, 2.1)), (-50, -52, (4.2, 2.2, 3.)), (-44, -60, (2.4, 1.3, 1.9)), (-33, -70, (3.6, 1.8, 2.6)), (-20, -69, (2.6, 1.4, 2.)), (-8, -78, (3.8, 1.9, 2.7)), (8, -70, (2.5, 1.5, 2.)), (22, -66, (3.4, 1.8, 2.4)), (36, -58, (3.2, 1.9, 2.4)), (46, -42, (2.4, 1.4, 1.9)), (56, -52, (3.8, 2., 2.8)), (62, -30, (2.2, 1.2, 1.7)), (30, -78, (2.6, 1.3, 2.)), (-62, -30, (1.8, 1., 1.4)), (-67, 12, (1.6, .9, 1.3)), (-63, 27, (1.9, 1., 1.4)), (70, -8, (1.8, 1., 1.4)))): ZM.append(kaya_ag((x, z, hK(x, z) if icinde(KY, x, z) else hG(x, z)), r, 60 + q * 3))
for q, (x, z, r) in enumerate(((-76.8, -44, (1.6, 2.6, 2.2)), (-75.4, -53, (1.4, 2., 1.8)), (-68, -72, (1.8, 2.4, 2.)), (-43, -90.4, (2.2, 2.2, 1.5)), (-2, -96.2, (2.4, 1.9, 1.4)), (24, -91, (2., 2.2, 1.6)), (-77.6, -30, (1.2, 1.6, 1.7)))): ZY.append(kaya_ag((x, z, hMK(x, z)), r, 160 + q * 3))
kk = [p for p in KUS if p[1] < -30]; ro_ = np.random.default_rng(12)      # galerinin dibinde acikta kalmis ana kaya
for a, b in zip(kk, kk[1:]):
    L = math.hypot(b[0] - a[0], b[1] - a[1]); d = dz(b[0] - a[0], b[1] - a[1]) / L; n_ = dz(-d[1], d[0]); n_ = n_ if n_ @ dz(a[0] - 0, a[1] + 5) > 0 else -n_; t = ro_.uniform(1, 5)
    while t < L - 2: r = (ro_.uniform(2.2, 4.8), ro_.uniform(1.8, 4.2), ro_.uniform(.9, 1.5)); m = dz(a[0], a[1]) + d * (t + r[0] * .8) + n_ * .55; ZY.append(kaya_ag((*m, float(hMK(*m)) - .1), r, 200 + len(ZY) * 3, math.atan2(d[1], d[0]))); t += r[0] * 1.6 + ro_.uniform(.5, 7)
# sokak halkasi: arazinin 5 m'lik kareleri kale sinirinda kesilir
DISm = yonlu([GE(-2.5, -3.9), GE(-2.5, 3.9), GE(2.5, 3.9), (-96.5, 11.8), (-93.25, 8.6)] + [p[:2] for p in HEN_G[1:]] + [(-63.7, 66.6)] + [p[:2] for p in KUS[7:IK + 1]] + HEN_K[1:] + [PP(30.3, -3.8), GE(2.5, -3.9)])      # DIS'ten farki: hendek duvari ile avlu duvari arasindaki kama sokaga katilir
P, U, tam, kes = bolge_ag([DISm], g5, -R, -R, 5.); m = P[U].mean(1); hx, hz = np.arange(96), np.arange(96); DEL = sorted({(i, j) for i, j in kes} | {(int(i), int(j)) for j, i in zip(*np.nonzero(tam))}); hv = np.zeros((96, 96), bool)
for i, j in kes: hv[j, i] = True
hal5 = [DISm, [(-R, -R), (R, -R), (R, R), (-R, R)]]; P, U, _, _ = bolge_ag(hal5, g5, -R, -R, 5.); m = P[U].mean(1); ci, cj = ((m[:, 0] + R) // 5).astype(int).clip(0, 95), ((m[:, 2] + R) // 5).astype(int).clip(0, 95); U = U[hv[cj, ci] & ~icinde(DISm, m[:, 0], m[:, 2])]; kul = np.unique(U); y = np.zeros(len(P), int); y[kul] = np.arange(len(kul)); P = P[kul]; U = y[U]
gn = lambda x, z: ornek(g5, -R, -R, 5., x, z); fx, fz = (P[:, 0] + R) / 5, (P[:, 2] + R) / 5; NX = np.pad(g5, 1, 'edge'); NX = np.dstack([NX[1:-1, :-2] - NX[1:-1, 2:], np.full((97, 97), 10.), NX[:-2, 1:-1] - NX[2:, 1:-1]]); NX /= np.linalg.norm(NX, axis=2, keepdims=True); Nh = np.column_stack([ornek(NX[..., k], -R, -R, 5., P[:, 0], P[:, 2]) for k in range(3)]); Nh /= np.linalg.norm(Nh, axis=1, keepdims=True); HALKA = (P, Nh.astype(np.float32), U.astype(np.int32))
log('zemin aglari', [len(z[4]) for z in ZM + ZY], 'halka', len(U), 'ucgen; arazide bosluk', len(DEL), 'kare')

# ============================================================ agaclar, isiklar, yazim
AGC = [[-55.2, 43.6, 'selvi', 10.4], [-24, -74, 'cam', 6.5], [-16, -71, 'cam', 5.2], [-31, -76, 'cam', 4.6], [-3, -73, 'cam', 5.6], [14, -74, 'cam', 4.2]]; bos = lambda x, z, r: all(math.hypot(x - a[0], z - a[1]) > r for a in AGC)
def sirala(x, z, k, tur, boy, ara, en):              # uygun adaylari sirayla, aralikli yerlestir
    for i in np.nonzero(k)[0]:
        if en <= 0: break
        if bos(x[i], z[i], ara): AGC.append([x[i], z[i], tur, float(rr.uniform(*boy))]); en -= 1


x, z = rr.uniform(-96, -60, 900), rr.uniform(-20, 66, 900); sirala(x, z, icinde(MP, x, z) & (cizgiye(duz(HEN_G), x, z)[0] > 2.6) & (cizgiye(duz(KUS[:8]), x, z)[0] > 2.6) & (np.abs(wD(x, z)) > 4.5), 'agac', (4.5, 7.5), 6.5, 13)
x, z = rr.uniform(-80, 85, 3000), rr.uniform(-92, 86, 3000); u = cizgiye(DIP, x, z, True)[0]; k = hsec(x, z) & (cizgiye(TP, x, z)[0] > 3.5) & (cizgiye(RW, x, z)[0] > 2) & (rr.random(3000) < np.where((x < -45) & (z > 15), .9, np.where(z < -20, .5, .25)) * np.where(u < 5, 1.6, .7))
for f in FAS:
    if f['i'] > 3: t, q = (x - f['a'][0]) * f['d'][0] + (z - f['a'][1]) * f['d'][1], (x - f['a'][0]) * f['ic'][0] + (z - f['a'][1]) * f['ic'][1]; k &= ~((t > -1) & (t < f['L'] + 1) & (q < f_boy(f, t) + .8))
sirala(x, z, k, 'cali', (.5, 1.7), 2.2, 120)
e = kaydir([p[:2] for p in HEN_K[1:-1]], -3.1, False); u = np.r_[0, np.cumsum(np.hypot(*np.diff(e, axis=0).T))]
for q in np.arange(6, u[-1] - 4, 9.5): x, z = (float(np.interp(q, u, e[:, k])) for k in (0, 1)); AGC.append([x, z, 'agac', float(rr.uniform(6.5, 9.5))]) if not icinde(DIS, x, z) else None
for a in AGC:
    if a[2] in ('agac', 'cam', 'selvi'): x, z = a[:2]; y = hM(x, z) if icinde(MP, x, z) else tb(x, z) if not icinde(DIS, x, z) else hG(x, z); carp([(x - .16, z), (x + .16, z)], y - 2, y + 3)
for a in AGC: a += [tb(a[0], a[1]) if not icinde(DIS, a[0], a[1]) else float(hK(a[0], a[1]) if icinde(KY, a[0], a[1]) and icinde(HP, a[0], a[1]) else hG(a[0], a[1]) if icinde(HP, a[0], a[1]) else hM(a[0], a[1]))]; a[:2] = [round(float(v), 2) for v in a[:2]]
AGC += [[x, z, tur, boy, float(yB(x, z))] for x, z, tur, boy in ((-95.35, 8.75, 'selvi', 6.8), (-96.75, 10.75, 'selvi', 3.6), (-96.3, 9.75, 'selvi', 1.7), (-99.45, 2.62, 'cali', .75))]      # avludaki camlar (foto 16 ve 34)
m = 26000; x, z = rr.uniform(-82, 88, m), rr.uniform(-95, 88, m); ic_ = icinde(IC2, x, z) & ~icinde(KESIK, x, z) & (cizgiye(ince, x, z)[0] > 1.55); dv = hsec(x, z) & (cizgiye(TP, x, z)[0] > 2.5) & (cizgiye(RW, x, z)[0] > 1.); g = gurultu(x, z, 6, 71) * .5 + gurultu(x, z, 2.2, 72) * .35
for f in FAS: t, q = (x - f['a'][0]) * f['d'][0] + (z - f['a'][1]) * f['d'][1], (x - f['a'][0]) * f['ic'][0] + (z - f['a'][1]) * f['ic'][1]; dv &= ~((t > -1) & (t < f['L'] + 1) & (q < f_boy(f, t) + .5))
k = (ic_ | dv) & (g + rr.random(m) * .9 > np.where(ic_, .35, np.where((z > 38) & (x > -44), 1.1, .45))); x, z, ic_ = x[k], z[k], ic_[k]; kz_ = icinde(KY, x, z); y = np.where(ic_, ornek(HI, g0, g0, 1., x, z), np.where(kz_, ornek(HK, g0, g0, 1., x, z), ornek(HG, g0, g0, 1., x, z))) - .03
kp_ = ALT[((z - g0) * 2 + .5).astype(int), ((x - g0) * 2 + .5).astype(int)]; k = (np.abs(kp_ - y) < .35) & (TEP[((z - g0) * 2 + .5).astype(int), ((x - g0) * 2 + .5).astype(int)] < y); x, y, z = x[k], y[k], z[k]; b_, a_ = rr.uniform(.65, 1.5, len(x)), rr.uniform(0, 2 * np.pi, len(x)); h_ = b_ * rr.uniform(.8, 1.25, len(x)); c, s = np.cos(a_) * b_, np.sin(a_) * b_; o_ = np.zeros_like(x)
OT = np.column_stack([c, o_, s, x, o_, h_, o_, y, -s, o_, c, z, rr.uniform(.8, 1.15, len(x)), rr.uniform(.85, 1.05, len(x)), rr.uniform(.7, 1., len(x)), rr.random(len(x))]); ka_ = (np.floor((x + 200) / 24) * 100 + np.floor((z + 200) / 24)).astype(int); k = np.argsort(ka_, kind='stable'); OT, ka_ = OT[k], ka_[k]; _, i, q = np.unique(ka_, return_index=True, return_counts=True); OTB = [[int(a), int(b)] for a, b in zip(i, q)]
YOLU = [(-121.5, 4.4, float(TB(-121.5, 4.4)))] + [(*GE(-2.5, 0), -1.9), (*GE(2.5, 0), -.6), (*PP(30.3), 2.8), (*PP(24), 4.85), (*PP(19.7), 6.2), (*PP(13), 6.5), (*PP(-1), 9.9)] + [tuple(p) for p in TP[1:]] + [q[:3] for q in GEC[1:]] + [(-20, 25.8, 27.3)]
B, J, o = [], {}, 0


def yaz(ad, a, d):
    global o
    b = np.ascontiguousarray(a).astype(d).tobytes(); b += b'\0' * (-len(b) % 4); J[ad] = [o, len(b)]; B.append(b); o += len(b)


for ad, A in (('tas', T), ('yakin', YK)): P, Nn, Uv, C, K, U = A.dizi(); assert np.isfinite(P).all() and np.isfinite(Nn).all(); [yaz(f'{ad}_{e}', a, d) for e, a, d in (('p', P, '<f4'), ('n', Nn, '<f4'), ('u', Uv, '<f4'), ('c', C, 'u1'), ('k', K, 'u1'), ('t', U, '<i4'))]
for ad, L in (('zemin', ZM), ('hendek', ZY)):
    k, P = 0, []
    for z in L: P.append((z[0], z[1], z[2], z[3], z[4] + k)); k += len(z[0])
    for e, i, d in (('p', 0, '<f4'), ('n', 1, '<f4'), ('c', 2, 'u1'), ('k', 3, 'u1'), ('t', 4, '<i4')): yaz(f'{ad}_{e}', np.concatenate([q[i] for q in P]), d)
for e, a, d in zip('pnt', HALKA, ('<f4', '<f4', '<i4')): yaz(f'halka_{e}', a, d)
sm = lambda a: np.round(np.clip(a, -300, 300) * 100).astype('<i2')
for ad, a in (('alt', ALT), ('ust', UST), ('tavan', TAV), ('tepe', TEP)): yaz(ad, sm(a), '<i2')
yaz('serit', SER, 'u1'); yaz('ot', OT, '<f4'); yaz('carp', np.array(CARP, '<f4'), '<f4'); open(f'{O}/kale.bin', 'wb').write(b''.join(B)); yv = lambda L: [[round(float(v), 3) for v in p] for p in L]
json.dump(dict(yer=J, bas=g0, adim=.5, n=N2, delik=[int(j) * 96 + int(i) for i, j in DEL], yol=yv(YOLU), ic=yv([(p[0], p[1]) for p in ince[::4]]), bayrak=[BD[0], round(by + 17.0, 2), BD[1]], bayraklar=yv(BAY), lamba=yv(LMB), agac=AGC, ot=OTB), open(f'{O}/kale.json', 'w'))
json.dump(dict(x=-121., z=70., yon=-1.05), open(f'{O}/basla.json', 'w'))      # batidaki sokak: kale tam karsida, sokagin kuzey ucunda tas kapi
log(f'yazildi: {o/1e6:.1f} MB, tas {T.n} + {YK.n} nokta, {len(CARP)} carpma cizgisi, {len(AGC)} bitki, {len(OT)} ot obegi; yol {sum(math.hypot(a[0]-b[0],a[1]-b[1]) for a,b in zip(YOLU,YOLU[1:])):.0f} m, en dik %d derece' % max(math.degrees(math.atan2(abs(b[2] - a[2]), math.hypot(a[0] - b[0], a[1] - b[1]))) for a, b in zip(YOLU, YOLU[1:])))
if len(sys.argv) > 3:                                # denetim resmi: yukseklik haritasi
    from PIL import Image
    a = np.where(UST > -200, np.minimum(UST, 40), ALT); a = np.maximum(a, np.where(TEP > -200, TEP, -99)); g = (np.clip((a + 13) / 50, 0, 1) * 255).astype(np.uint8); c = cv2.applyColorMap(g, cv2.COLORMAP_TURBO)[..., ::-1].copy(); gx, gz = np.gradient(a); c = (c * np.clip(1 - (gx + gz) * .35, .35, 1.3)[..., None]).clip(0, 255).astype(np.uint8); c = cv2.resize(c, None, fx=2.6, fy=2.6, interpolation=cv2.INTER_NEAREST)
    for s in CARP: cv2.line(c, *[tuple(int((v - g0) / .5 * 2.6 + 1.3) for v in s[q:q + 2]) for q in (0, 2)], (255, 255, 255), 1)
    for a, b in zip(YOLU, YOLU[1:]): cv2.line(c, *[tuple(int((v - g0) / .5 * 2.6 + 1.3) for v in q[:2]) for q in (a, b)], (255, 0, 255), 2)
    Image.fromarray(c).save(sys.argv[3], quality=92)
