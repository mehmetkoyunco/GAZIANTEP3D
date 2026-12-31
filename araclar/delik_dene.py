# Kale'de ya da Kurtulus Camii'nde arkasi gorunen yuz, zemini cizilmemis yer var mi? Bisiklet yolundan, avludan, cevreden ve kus bakisindan her yone isin atar.
#   python -I -X utf8 araclar/delik_dene.py veri oyun/veri kale|cami [is/toplam]
import json, sys, math, time, numpy as np; sys.path.insert(0, 'araclar')
from kale_ag import icinde
V, O, AD = sys.argv[1:4]; is_, top = map(int, (sys.argv[4] if len(sys.argv) > 4 else '0/1').split('/')); t0 = time.time(); KALE = AD == 'kale'
J = json.load(open(f'{O}/{AD}.json', encoding='utf-8')); B = open(f'{O}/{AD}.bin', 'rb').read(); Y = J['yer']; al = lambda k, t: np.frombuffer(B, t, offset=Y[k][0], count=Y[k][1] // np.dtype(t).itemsize)
def agi(adlar):
    P, U, n = [], [], 0; global SIN; SIN = []
    for a in adlar: p, t = al(a + '_p', '<f4').reshape(-1, 3), al(a + '_t', '<i4').reshape(-1, 3); P.append(p); U.append(t + n); n += len(p); SIN.append((sum(map(len, U)), a))
    P, U = np.concatenate(P), np.concatenate(U); return P, U, np.cross(P[U[:, 1]] - P[U[:, 0]], P[U[:, 2]] - P[U[:, 0]])
TAM = agi(('tas', 'yakin', 'zemin', 'hendek', 'halka') if KALE else ('tas', 'yakin', 'cati')); ST = SIN; KUS = TAM if KALE else agi(('tas', 'cati'))      # caminin parmakliklari uzaktan cizilmez
SK = SIN
Y5 = np.memmap(f'{V}/yuk5.i16', '<i2', 'r', shape=(4801, 4801))
def sehir(x, z):
    a, b = (np.asarray(x) + 13200) / 5, (np.asarray(z) + 12300) / 5; i, j = a.astype(int), b.astype(int); a, b = a - i, b - j
    return .02 * ((Y5[j, i] * (1 - a) + Y5[j, i + 1] * a) * (1 - b) + (Y5[j + 1, i] * (1 - a) + Y5[j + 1, i + 1] * a) * b)
DEL = np.zeros((96, 96), bool); N = []
if KALE:
    n = J['n']; ALT = al('alt', '<i2')[:n * n].reshape(n, n) / 100.; UST = al('ust', '<i2')[:n * n].reshape(n, n) / 100.; DEL.flat[np.array(J['delik'])] = True; CR = al('carp', '<f4').reshape(-1, 6)
    kare = lambda x, z: (np.clip(np.round((np.asarray(x) + 135) * 2).astype(int), 0, n - 1), np.clip(np.round((np.asarray(z) + 135) * 2).astype(int), 0, n - 1))
    def zem(x, z): i, j = kare(x, z); return ALT[j, i]
    EN = ALT.copy()                                  # duvar kosesinde bir kare otesi duvarin tepesidir: isin icin cevredeki en alcak kot
    for a in (-1, 0, 1):
        for b in (-1, 0, 1): EN[1:-1, 1:-1] = np.minimum(EN[1:-1, 1:-1], ALT[1 + a:n - 1 + a, 1 + b:n - 1 + b])
    def enaz(x, z): i, j = kare(x, z); return EN[j, i]
    def duvarda(x, z, y):
        a, b = CR[:, :2], CR[:, 2:4]; d = b - a; q = np.array([x, z]); t = np.clip(((q - a) * d).sum(1) / np.maximum((d * d).sum(1), 1e-9), 0, 1); return bool(((np.hypot(*(a + d * t[:, None] - q).T) < .3) & (CR[:, 4] < y + 1) & (CR[:, 5] > y - 1)).any())
    y = J['yol']; ek = []
    for a, b in zip(y, y[1:]): m = max(1, int(math.hypot(a[0] - b[0], a[1] - b[1]) / 1.5)); ek += [(a[0] + (b[0] - a[0]) * q / m, a[1] + (b[1] - a[1]) * q / m, a[2] + (b[2] - a[2]) * q / m + 1.7, 'yol') for q in range(m)]
    for q in J['ic'][::2]: i, j = kare(*q); ek.append((*q, max(ALT[j, i], UST[j, i]) + 1.7, 'avlu'))
    for r in (108, 119):
        for k in range(36): a = k * math.pi / 18; x, z = r * math.cos(a), 4 + r * math.sin(a); ek.append((x, z, float(zem(x, z)) + 1.7, 'cevre'))
    for x, z in ((-98, 8), (-103, 6), (-97, 10.6), (-80, -20), (-83, -40), (-70, -85), (-20, -98), (25, -90), (60, -75), (76, 30), (30, 95), (-40, 92), (-86, 30), (-84, 12), (-90, -8)): ek.append((x, z, float(zem(x, z)) + 1.7, 'hendek'))
    N = [q for q in ek if not duvarda(*q[:3])]; mx, mz = 0., 4.; hal = ((95, 25), (125, 45), (150, 90), (60, 70))
else:
    AL = json.load(open(f'{V}/cami_alan.json')); mx, mz = J['merkez']; hal = ((38, 30), (45, 42), (75, 40), (120, 75), (25, 60))
    CK = [np.array(AL['r']).reshape(-1, 2)]
    for x in np.arange(mx - 42, mx + 42.1, 6.): N += [(x, z, float(sehir(x, z)) + 1.7, 'cevre') for z in np.arange(mz - 42, mz + 42.1, 6.) if not any(len(p) > 2 and icinde(p, x, z) for p in CK)]
ky = float(sehir(mx, mz)); N += [(mx + r * math.cos(a), mz + r * math.sin(a), (0 if KALE else ky) + h, 'kus') for r, h in hal for a in np.arange(12) * math.pi / 6 + .1]
EG = np.radians(np.array([-72, -58, -46, -36, -28, -21, -15, -10, -6, -3, 0, 3, 7, 13, 21, 32, 46, 62.])); S = np.arange(.15, 150, .15)
HAZ = {}


def dilim(x, z, h, ad, az, EG):
    """goz (x, h, z), yon az: her EG egimi icin en yakin yuz T, en yakin on yuz F, T'nin ucgeni, zeminin altina girdigi yer (sg: silinmis kare, sc: sehir arazisi)"""
    P, U, KR = KUS if ad == 'kus' else TAM; CE, SE = np.cos(EG), np.sin(EG); an = (x, z, h, ad == 'kus')
    if HAZ.get('an') != an: HAZ.update(an=an, p=(P[:, 0] - x, P[:, 2] - z, P[:, 1] - h))
    px, pz, py = HAZ['p']; s_, c_ = math.sin(az), math.cos(az); yan = px * c_ + pz * s_; ile = px * s_ - pz * c_; w = (yan > 0)[U]; m = w.sum(1); k = np.nonzero((m == 1) | (m == 2))[0]
    if not len(k): return None
    u = U[k]; w = w[k]; tek = np.where((m[k] == 1)[:, None], w, ~w).argmax(1); ix = np.arange(len(k)); v0, v1, v2 = u[ix, tek], u[ix, (tek + 1) % 3], u[ix, (tek + 2) % 3]      # v0 dusey duzlemin bir yaninda, digerleri obur yaninda
    f1, f2 = yan[v0] / (yan[v0] - yan[v1]), yan[v0] / (yan[v0] - yan[v2]); r1, y1, r2, y2 = ile[v0] + f1 * (ile[v1] - ile[v0]), py[v0] + f1 * (py[v1] - py[v0]), ile[v0] + f2 * (ile[v2] - ile[v0]), py[v0] + f2 * (py[v2] - py[v0])
    h1, h2 = y1 * CE[:, None] - r1 * SE[:, None], y2 * CE[:, None] - r2 * SE[:, None]; g = h1 * h2 <= 0; f = h1 / np.where(np.abs(h1 - h2) < 1e-9, 1, h1 - h2); a1, a2 = r1 * CE[:, None] + y1 * SE[:, None], r2 * CE[:, None] + y2 * SE[:, None]; t = np.where(g, a1 + f * (a2 - a1), 1e9); t[t < .05] = 1e9
    nr, ny = KR[k, 0] * s_ - KR[k, 2] * c_, KR[k, 1]; on = nr * CE[:, None] + ny * SE[:, None] > 0; KT, T, F = k[t.argmin(1)], t.min(1), np.where(on, t, 1e9).min(1)      # Godot'ta on yuz saat yonunde sirali
    X, Z, YY = x + s_ * CE[:, None] * S, z - c_ * CE[:, None] * S, h + SE[:, None] * S; sg = np.full(len(EG), 1e9); d_ = np.zeros(X.shape, bool)
    if KALE: i, j = ((X + 240) // 5).astype(int), ((Z + 240) // 5).astype(int); ici = (i >= 0) & (i < 96) & (j >= 0) & (j < 96); d_ = ici & DEL[np.clip(j, 0, 95), np.clip(i, 0, 95)]; alt = d_ & (YY < enaz(X, Z) - .35); sg = np.where(alt.any(1), S[alt.argmax(1)], 1e9)
    c = ~d_ & (YY < sehir(X, Z)); return T, F, KT, sg, np.where(c.any(1), S[c.argmax(1)] - .15, 1e9)


def ters_mi(q): return (q[0] < q[1] - .05) & (q[0] < q[4]) & (q[0] < q[3] + .5)
def delik_mi(q): return (q[3] < q[4]) & (q[1] > q[3] + 4) & (q[0] > q[3] + 1)


def boy(x, z, h, ad, az, eg, mi, r):
    """kusurun gorunen boyu: (en, yukseklik) cm ve 900 piksellik odakta piksel"""
    e = np.arange(-60, 61); o = []
    for yatay in (0, 1):
        ad_ = math.radians(.03)
        if yatay: v = [bool(mi(q)[0]) if (q := dilim(x, z, h, ad, az + k * ad_ * 2 / max(math.cos(eg), .2), np.array([eg]))) else False for k in e]
        else: q = dilim(x, z, h, ad, az, eg + e * ad_); v = list(mi(q))
        a = b = 60
        while a > 0 and v[a - 1]: a -= 1
        while b < 120 and v[b + 1]: b += 1
        o.append((b - a + 1) * ad_ * (2 if yatay else 1))
    return round(o[1] * r * 100, 1), round(o[0] * r * 100, 1), round(o[1] * 900, 1), round(o[0] * 900, 1)


def sehre_carpti(x, z, h, az, eg, r):
    """isin silinmis kareye girmeden hemen once sehir arazisine degdi mi (1 cm adimla)"""
    t = np.arange(max(r - 1.5, .05), r + .3, .01); X, Z, y = x + math.sin(az) * math.cos(eg) * t, z - math.cos(az) * math.cos(eg) * t, h + math.sin(eg) * t; d = DEL[np.clip(((Z + 240) // 5).astype(int), 0, 95), np.clip(((X + 240) // 5).astype(int), 0, 95)]; return bool((~d & (y < sehir(X, Z) + .03)).any())


delik, ters = [], []; isin = 0; AZ = 90; CE, SE = np.cos(EG), np.sin(EG)
ELENEN = []
for x, z, h, ad in N[is_::top]:
    if ad != 'kus':                                  # kapali bir govdenin icine dusen nokta: cevresinin cogu ters yuz
        y = [ters_mi(q) if (q := dilim(x, z, h, ad, k * math.pi / 12 + .03, np.array([0, .35, .8, 1.25]))) else np.zeros(4, bool) for k in range(24)]
        if np.mean(y) > .3: ELENEN.append((round(x, 1), round(z, 1))); continue
    for ka in range(AZ):
        az = (ka + .37) * 2 * math.pi / AZ; s_, c_ = math.sin(az), math.cos(az); q = dilim(x, z, h, ad, az, EG); isin += len(EG)
        if not q: continue
        for L, mi, r in ((ters, ters_mi, q[0]), (delik, delik_mi, q[3])):
            for e in np.nonzero(mi(q))[0]:
                if L is delik and sehre_carpti(x, z, h, az, float(EG[e]), float(r[e])): continue
                L.append([ad, *[round(float(v), 2) for v in (x, h, z, x + s_ * CE[e] * r[e], h + SE[e] * r[e], z - c_ * CE[e] * r[e], min(q[1][e], 1e9))], next((a for u_, a in (SK if ad == 'kus' else ST) if q[2][e] < u_), '?') if L is ters else '-', (x, z, h, ad, az, float(EG[e]), mi, float(r[e]))])
for L in (delik, ters):                              # boy olcumu agirdir: 2 metrelik her kumede en yakin iki isin
    say = {}
    for q in sorted(L, key=lambda q: q[9][7]):
        k = tuple(round(v / 2) for v in q[4:7]); say[k] = say.get(k, 0) + 1; q[9:] = boy(*q[9]) if say[k] < 3 and time.time() - t0 < 150 else (0, 0, 0, 0)
print(f'is {is_}: {len(N[is_::top])} nokta, {isin} isin, {time.time() - t0:.0f} sn, govde icinde kalip elenen {ELENEN}')
if len(sys.argv) > 5: json.dump(dict(delik=delik, ters=ters, isin=isin), open(sys.argv[5], 'w'))
