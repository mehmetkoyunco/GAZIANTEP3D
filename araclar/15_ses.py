# Oyunun butun seslerini sifirdan uretir (dis kaynak kullanilmaz): <cikis>/ses.bin
#   python 15_ses.py <oyun/veri> [resim.jpg]      resim: her sesin dalga bicimi ve tayfi (gozle denetim)
# Donguler daireseldir: son ornekten ilk ornege gecis duyulmaz.
import sys, json, time
import numpy as np
t0 = time.time(); r = np.random.default_rng(2727); OUT = sys.argv[1]; S = {}
TAU = 2 * np.pi


def bant(a, b, k=2.0, egim=0.0):                                        # a-b Hz arasini geciren yumusak suzgec; egim: oktavda dB
    return lambda f: (1 + (a / f) ** (2 * k)) ** -.5 * (1 + (f / b) ** (2 * k)) ** -.5 * (f / np.sqrt(a * b)) ** (egim / 6.0206)


def gur(n, sr, H):                                                      # tayfi H olan dairesel gurultu (sapma 1)
    f = np.maximum(np.fft.rfftfreq(n, 1 / sr), 1e-2); F = H(f) * np.exp(1j * TAU * r.random(len(f))); F[0] = 0; x = np.fft.irfft(F, n); return x / x.std()


def suz(x, sr, H):
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / sr), 1e-2); return np.fft.irfft(np.fft.rfft(x) * H(f), len(x))


def yavas(n, k, lo, hi):                                                # agir agir degisen dairesel egri
    t = np.arange(n) / n; y = sum(np.sin(TAU * (q * t + r.random())) / q ** .5 for q in range(1, k + 1)); y = (y - y.min()) / (y.max() - y.min()); return lo + (hi - lo) * y


def kat(x, h):                                                          # dairesel evrisim
    n = len(x); H = np.zeros(n); np.add.at(H, np.arange(len(h)) % n, h); return np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(H), n)


def yankı(x, sr, sure, tiz=3500, pay=.35):                              # dis mekan yankisi (iki kanal icin ayri ayri cagrilir)
    m = int(sure * sr); t = np.arange(m) / sr; h = r.standard_normal(m) * np.exp(-t / (sure * .28)); h = np.convolve(h, np.ones(max(1, int(sr / tiz))) / max(1, int(sr / tiz)), 'same'); h /= np.sqrt((h ** 2).sum()); return x + pay * kat(x, h)


def koy(ad, sr, x, rms=.10, dongu=True, tepe=.90):                      # x: (n,) ya da (n, 2)
    x = np.asarray(x, float); x = x - x.mean(0); x = x * rms / np.sqrt((x ** 2).mean()); a = np.abs(x).max(); x = np.where(np.abs(x) > .5, np.sign(x) * (.5 + .4 * np.tanh((np.abs(x) - .5) / .4)), x) if a > .5 else x; assert np.abs(x).max() <= tepe + .01
    S[ad] = (sr, 1 if x.ndim == 1 else 2, dongu, np.round(x * 32767).astype('<i2'))


def damla(n, sr, adet, f0, f1, t0_, t1_, sapma=.9):                     # iki kanala dagilmis binlerce damla
    K, m = 64, int(.014 * sr); t = np.arange(m) / sr; f = np.exp(r.uniform(np.log(f0), np.log(f1), K)); tau = np.exp(r.uniform(np.log(t0_), np.log(t1_), K)); P = np.exp(-t[None] / tau[:, None]) * np.sin(TAU * f[:, None] * t[None] * (1 + .15 * t[None] / t[-1])) * (1 - np.exp(-t[None] / .00012))
    P /= np.sqrt((P ** 2).sum(1, keepdims=True)); Y = np.zeros((2, n))
    for q in range(0, adet, 3000):
        c = min(3000, adet - q); b = r.integers(0, n, c); a = np.exp(r.normal(0, sapma, c)); p = r.random(c); I = (b[:, None] + np.arange(m)) % n; W = P[r.integers(0, K, c)] * a[:, None]
        np.add.at(Y[0], I, W * np.sqrt(1 - p)[:, None]); np.add.at(Y[1], I, W * np.sqrt(p)[:, None])
    return Y / Y.std()


# --- yagmur: ince hisirti ve tane tane damlalar
SR = 44100; n = 8 * SR
for ad, ade, his, alt, rms in (('yagmur', 11000, .55, .25, .085), ('saganak', 42000, .95, .55, .13)):
    Y = damla(n, SR, ade, 1300, 7800, .0005, .0026) * .60 + damla(n, SR, ade // 14, 340, 1200, .002, .007, .7) * .22
    for k in range(2): Y[k] += gur(n, SR, bant(900, 9500, 1.2, -2.5)) * his * yavas(n, 7, .75, 1.0) + gur(n, SR, bant(160, 900, 1.5, -2)) * alt * yavas(n, 5, .7, 1.0)
    koy(ad, SR, Y.T, rms)

# --- ruzgar
SR = 22050; n = 14 * SR; e = yavas(n, 6, .28, 1.0); Y = []
for k in range(2):
    e2 = np.roll(e, int(k * .35 * SR)) * yavas(n, 19, .8, 1.0); Y.append(gur(n, SR, bant(55, 420, 1.4, -4)) * e2 + gur(n, SR, bant(420, 1500, 1.6, -5)) * .42 * e2 ** 2.2 + gur(n, SR, bant(560, 700, 3)) * .10 * e2 ** 3)
koy('ruzgar', SR, np.array(Y).T, .12)

# --- gok gurultusu: once catirti (yakinsa), ardindan yuvarlanan boguk patlamalar
for no, (yakin, sure) in enumerate(((1.0, 9.0), (.35, 10.0), (.0, 11.0))):
    n = int(sure * SR); t = np.arange(n) / SR; Y = np.zeros((2, n)); ad = 9 + no * 2; bas = np.sort(np.r_[.02, r.uniform(.05, sure * .45, ad - 1)])
    for i, b in enumerate(bas):
        kes = r.uniform(70, 210) * (1 + yakin * .6) * (1 - .35 * b / sure); at, so = r.uniform(.02, .10) * (1 + 2 * (1 - yakin)), r.uniform(.45, 1.5); z = np.maximum(t - b, 0); ev = (1 - np.exp(-z / at)) * np.exp(-z / so) * (t >= b) * r.uniform(.35, 1.0) * (1 - .55 * b / sure); g = gur(n, SR, bant(24, kes, 1.6, -3)); p = r.uniform(.3, .7)
        Y[0] += g * ev * np.sqrt(1 - p) * 1.4; Y[1] += np.roll(g, r.integers(20, 200)) * ev * np.sqrt(p) * 1.4
    if yakin > 0:
        for i in range(int(6 + 10 * yakin)):
            b = r.uniform(0, .42) ** 1.4; z = np.maximum(t - b, 0); ev = (1 - np.exp(-z / .0008)) * np.exp(-z / r.uniform(.02, .11)) * (t >= b); g = gur(n, SR, bant(260, r.uniform(1800, 6500), 1.3, -3)); p = r.uniform(.2, .8); Y[0] += g * ev * yakin * .8 * (1 - p); Y[1] += g * ev * yakin * .8 * p
    son = np.clip((sure - t) / 2.2, 0, 1) ** 1.5; koy(f'gurle{no}', SR, (np.tanh(Y * .55) * son).T, .17, False)

# --- bisiklet: teker, zincir, serbest donen gobek, fren
n = 3 * SR; e = 1 + .10 * np.sign(np.sin(TAU * np.arange(n) / SR * 7)) * 0
koy('teker', SR, gur(n, SR, bant(260, 1700, 1.3, -3)) * yavas(n, 40, .75, 1.0) + gur(n, SR, bant(70, 220, 2)) * .5, .10)
koy('teker_islak', SR, gur(n, SR, bant(1500, 7000, 1.3, -1)) * yavas(n, 60, .55, 1.0) + gur(n, SR, bant(300, 1500, 1.4)) * .35, .10)


def tikla(sr, sure, adet, F, T, A, oyn=.25, kay=.05):                   # esit aralikli metal tiklar (dongu suresinde tam sayida)
    n = int(sure * sr); x = np.zeros(n); b = ((np.arange(adet) + r.normal(0, kay, adet)) * n / adet).astype(int) % n; np.add.at(x, b, np.exp(r.normal(0, oyn, adet))); t = np.arange(int(.03 * sr)) / sr
    return kat(x, sum(a * np.exp(-t / u) * np.sin(TAU * f * t) for f, u, a in zip(F, T, A)))


koy('gobek', 32000, tikla(32000, 2.0, 116, (2650, 4300, 6900, 9400), (.0016, .0012, .0008, .0005), (1, .9, .7, .35)) , .055)
koy('zincir', 32000, tikla(32000, 2.0, 112, (900, 1750, 3100), (.004, .0025, .0015), (1, .7, .35), .5, .16) * .5 + gur(64000, 32000, bant(500, 3200, 1.3, -4)) * tikla(32000, 2.0, 112, (0.001,), (.004,), (1,), .4, .1).std() * .05, .05)
n = 32000; koy('fren', 32000, gur(n, 32000, bant(700, 3600, 1.4, -3)) * (1 + .45 * np.sin(TAU * 31 * np.arange(n) / 32000)) + .25 * np.sin(TAU * 1180 * np.arange(n) / 32000 + 1.5 * np.sin(TAU * 31 * np.arange(n) / 32000)), .07)

# --- motorlar: silindir patlamalari govde ve egzoz tinisiyla
SR = 22050
for ad, dev, sil, F, T, A, kn, gu in (('motor_b', 2000, 2, (74, 148, 236, 430, 820), (.020, .013, .009, .005, .003), (1, .75, .50, .22, .08), 0, .16), ('motor_d', 1500, 2, (58, 118, 205, 380, 700), (.024, .015, .010, .006, .004), (1, .8, .6, .35, .20), .55, .30)):
    sure = 3.0; n = int(sure * SR); adet = int(round(dev / 60 * sil * sure)); x = np.zeros(n); sl = np.array([1.0, .90, 1.06, .94]); b = ((np.arange(adet) + r.normal(0, .012, adet)) * n / adet).astype(int) % n; np.add.at(x, b, sl[np.arange(adet) % 4] * np.exp(r.normal(0, .10, adet))); t = np.arange(int(.12 * SR)) / SR
    y = kat(x, sum(a * np.exp(-t / u) * np.sin(TAU * f * t) for f, u, a in zip(F, T, A))); y /= y.std(); fa = np.arange(n) / n * adet; ev = .55 + .45 * np.cos(TAU * fa) ** 2
    y += gur(n, SR, bant(140, 1500, 1.3, -4)) * ev * gu
    if kn:
        x2 = np.zeros(n); np.add.at(x2, b, np.exp(r.normal(0, .35, adet))); z = kat(x2, sum(a * np.exp(-t / u) * np.sin(TAU * f * t) for f, u, a in zip((980, 1700, 2900), (.0028, .0019, .0012), (1, .7, .45)))); y += z / z.std() * kn * .5
    koy(ad, SR, suz(y, SR, bant(28, 2600, 1.6)), .13)
n = 4 * SR; koy('lastik', SR, gur(n, SR, bant(380, 1500, 1.5, -3)) * yavas(n, 30, .85, 1.0) + gur(n, SR, bant(60, 300, 1.8)) * .55, .11)
n = 4 * 32000; koy('lastik_islak', 32000, gur(n, 32000, bant(1100, 7500, 1.2, -2)) * yavas(n, 50, .72, 1.0) + gur(n, 32000, bant(120, 900, 1.5)) * .42, .12)

# --- uzak sehir ugultusu: surekli boguk ses, ustunde uzaktan gecen araclar
n = 18 * SR; Y = []; t = np.arange(n) / n; G = [(r.random(), r.uniform(.05, .11), r.uniform(.3, 1.0), r.uniform(-.8, .8)) for _ in range(9)]
for k in range(2):
    y = gur(n, SR, bant(45, 330, 1.3, -5)) * yavas(n, 5, .7, 1.0) + gur(n, SR, bant(300, 1300, 1.3, -6)) * .20 * yavas(n, 7, .5, 1.0)
    for a, b, c, p in G: u = np.abs((t - a + .5) % 1 - .5) / b; y += gur(n, SR, bant(180, 1100, 1.4, -4)) * np.exp(-u * u * 2) * c * .38 * (1 + p * (1 if k else -1) * .7)
    Y.append(y)
koy('sehir', SR, np.array(Y).T, .10)

# --- cekirge / ağustos bocegi (gece) ve kuslar (gunduz)
SR = 32000; n = 10 * SR; Y = np.zeros((2, n)); t = np.arange(n) / SR
for i in range(6):
    f, d, p, a = r.uniform(3900, 4900), r.integers(14, 21), r.random(), r.uniform(.25, 1.0); ev = np.zeros(n)
    for b in (np.arange(d) + r.normal(0, .06, d)) / d * 10:
        for q in range(3): z = (t - b - q * .034) % 10; ev += np.where(z < .021, np.sin(np.pi * np.clip(z / .021, 0, 1)) ** 2, 0)
    s = np.sin(TAU * round(f * 10) / 10 * t) * ev * a; Y[0] += s * np.sqrt(1 - p); Y[1] += s * np.sqrt(p)
koy('cekirge', SR, Y.T, .03)
n = 26 * SR; Y = np.zeros((2, n)); say = 0


def ekle(s, b, a, p): I = (int(b * SR) + np.arange(len(s))) % n; Y[0][I] += s * a * np.sqrt(1 - p); Y[1][I] += s * a * np.sqrt(p)


for ku in range(9):                                                     # serceler: kisa, kivrik civiltilar
    p, a, f0 = r.random(), np.exp(r.uniform(np.log(.12), 0)), r.uniform(3100, 4300); z = r.uniform(0, 3)
    while z < 25.5:
        for q in range(r.integers(2, 8)):
            u = r.uniform(.045, .095); m = int(u * SR); k = np.arange(m) / m; f = f0 * r.uniform(.92, 1.10) * (1 + r.uniform(.10, .34) * np.sin(np.pi * (k * r.uniform(.8, 1.5) + r.uniform(0, .4))) - .12 * k); fz = np.cumsum(f) / SR * TAU; ekle((np.sin(fz) + .22 * np.sin(2 * fz)) * np.sin(np.pi * k) ** 1.3, z, a * r.uniform(.6, 1.0), p); z += u + r.uniform(.05, .17); say += 1
        z += r.uniform(.8, 5.0)
for ku in range(3):                                                     # guvercinler: guguk-guu
    p, a, f0 = r.random(), r.uniform(.25, .6), r.uniform(430, 520); z = r.uniform(0, 7)
    while z < 23:
        for q in range(r.integers(2, 4)):
            for u, fk, ge in ((.16, 1.0, .5), (.42, 1.12, 1.0), (.24, .96, .55)): m = int(u * SR); k = np.arange(m) / m; fz = np.cumsum(f0 * fk * (1 + .05 * np.sin(np.pi * k))) / SR * TAU; ekle((np.sin(fz) + .10 * np.sin(2 * fz)) * (1 + .35 * np.sin(TAU * 26 * u * k)) * np.sin(np.pi * k) ** .7, z, a * ge, p); z += u + .07
            z += .35
        z += r.uniform(5, 10)
Y = np.array([yankı(y, SR, .9, 5000, .5) for y in Y]); koy('kus', SR, Y.T, .035)

# --- kalabalik: onlarca anlasilmaz konusma ust uste (carsi ugultusu)
SR = 22050; n = 14 * SR; Y = np.zeros((2, n)); UN = np.array([(730, 1300, 2500), (520, 1850, 2500), (340, 1400, 2300), (300, 2250, 2950), (480, 880, 2400), (440, 1500, 2300), (320, 800, 2300), (300, 1750, 2200)], float)
for ki in range(34):
    kad = r.random() < .42; f0 = r.uniform(175, 235) if kad else r.uniform(95, 145); p, a, uz = r.random(), np.exp(r.uniform(np.log(.2), 0)), r.uniform(1.08, 1.18) if kad else 1.0; z = r.uniform(0, 1.5)
    while z < 13.6:
        cum = r.integers(4, 14); ton = r.uniform(.94, 1.10)
        for q in range(cum):
            u = r.uniform(.09, .21); m = int(u * SR); k = np.arange(m) / SR; F = UN[r.integers(8)] * uz * r.uniform(.94, 1.06); g = f0 * ton * (1 + .10 * np.sin(np.pi * q / cum) - .10 * q / cum) * (1 + r.uniform(-.05, .05)); h = np.arange(1, int(3600 / g))[:, None]; fh = h * g
            A = sum(w / (1 + ((fh - c) / (b)) ** 2) for c, b, w in zip(F, (75, 105, 150), (1, .55, .22))) / h ** .35; s = (A * np.sin(TAU * fh * k[None] + r.random((len(h), 1)) * 6)).sum(0) * np.sin(np.pi * np.arange(m) / m) ** .8; I = (int(z * SR) + np.arange(m)) % n; v = a * r.uniform(.5, 1.0); Y[0][I] += s * v * np.sqrt(1 - p); Y[1][I] += s * v * np.sqrt(p)
            if r.random() < .45: m2 = int(.05 * SR); w = np.diff(r.standard_normal(m2 + 1)) * np.hanning(m2); I = (int((z - .03) * SR) + np.arange(m2)) % n; Y[0][I] += w * v * .30 * np.sqrt(1 - p); Y[1][I] += w * v * .30 * np.sqrt(p)
            z += u + (r.uniform(.0, .03) if r.random() < .8 else r.uniform(.06, .14))
        z += r.uniform(.3, 2.2)
Y = np.array([suz(yankı(y, SR, 1.1, 2500, .9), SR, bant(140, 2600, 1.2)) for y in Y]); koy('kalabalik', SR, Y.T, .06)

# --- bakircilar: orste dovulen bakir kap (tok madeni vurus, kabin ve orsun tinlamasi) ve carsinin uzaktan gelen cekic ugultusu
SR = 44100; CK = []
for no, (f0, kap, sure, ors) in enumerate(((905, .055, .60, .9), (1290, .038, .50, 1.1), (640, .085, .75, .7), (1710, .030, .42, 1.2), (1080, .110, .90, .6))):      # f0: kabin ana sesi, kap: sonme suresi (elle tutulan kap cabuk susar)
    n = int(sure * SR); t = np.arange(n) / SR; y = np.zeros(n)
    for q, (o, a) in enumerate(zip((1, 1.587, 2.136, 2.64, 3.31, 4.06, 5.12, 6.4), (1., .85, .62, .70, .46, .34, .22, .14))): f = f0 * o * r.uniform(.985, 1.015); u = kap * (1.3 if q == 0 else 1.) / (1 + .22 * q) * r.uniform(.8, 1.25); y += a * np.exp(-t / u) * (np.sin(TAU * f * t + r.uniform(0, 1)) + .45 * np.sin(TAU * f * 1.0065 * t))
    for f, u, a in ((3150, .060, .30), (4720, .085, .26), (6930, .040, .16)): y += ors * a * np.exp(-t / u) * np.sin(TAU * f * r.uniform(.98, 1.02) * t)                       # orsun cinlamasi
    y += gur(n, SR, bant(1800, 9500, 1.4, -2)) * np.exp(-t / .0022) * 1.9 + gur(n, SR, bant(150, 700, 1.4, -3)) * np.exp(-t / .012) * .9; y *= np.clip(t / .0004, 0, 1) * np.clip((sure - t) / .05, 0, 1); CK.append(y / np.abs(y).max()); koy(f'cekic{no}', SR, suz(yankı(np.r_[y, np.zeros(int(.35 * SR))], SR, .35, 4200, .22), SR, bant(180, 9000, 1.2)), .075, False)
SR2 = 22050; n = 16 * SR2; Y = np.zeros((2, n))
for ki in range(13):                                                    # uzaktaki on uc usta: her birinin kendi vurus duzeni
    v = CK[r.integers(5)][::2]; v = suz(v, SR2, bant(300, r.uniform(1800, 4200), 1.3)); per, p, a = r.uniform(.36, .58), r.random(), np.exp(r.uniform(np.log(.22), 0)); z = r.uniform(0, 3)
    while z < 15.4:
        for q in range(r.integers(5, 22)):
            if z > 15.4: break
            I = (int(z * SR2) + np.arange(len(v))) % n; g = a * r.uniform(.6, 1.) * (1 if q % 2 else .8); Y[0][I] += v * g * np.sqrt(1 - p); Y[1][I] += v * g * np.sqrt(p); z += per * r.uniform(.94, 1.06)
        z += r.uniform(.8, 3.4)
Y = np.array([yankı(y, SR2, 1.0, 3000, .9) for y in Y]); koy('cekicler', SR2, Y.T, .035)

SR = 22050
# --- korna ve carpma
n = int(1.3 * SR); t = np.arange(n) / SR
for no, (fa, fb, su) in enumerate(((408, 512, .34), (350, 440, .55), (470, 590, .16))):
    ev = np.clip(t / .008, 0, 1) * np.clip((su - t) / .03, 0, 1); y = sum(np.tanh(2.4 * np.sin(TAU * f * t + .3 * np.sin(TAU * f * 2 * t))) for f in (fa, fb)) * ev; koy(f'korna{no}', SR, suz(yankı(y, SR, .8, 2500, .30), SR, bant(300, 3800, 1.5)), .11, False)
n = int(.7 * SR); t = np.arange(n) / SR; y = np.sin(TAU * (82 * t + 1.2 * (1 - np.exp(-t / .03)))) * np.exp(-t / .07) * 1.3 + gur(n, SR, bant(200, 2400, 1.2, -4)) * np.exp(-t / .035) * .8 + sum(np.sin(TAU * f * t + f) * np.exp(-t / u) * .12 for f, u in ((1320, .12), (2110, .09), (3370, .06))); koy('carpma', SR, y * np.clip((.7 - t) / .1, 0, 1), .14, False)

# --- tramvay: raydaki ugultu, motor, duran aracin vinlamasi, virajda teker ciyagi, gong, kapi, kapanis uyarisi
SR = 22050; n = 6 * SR; koy('tram_ray', SR, gur(n, SR, bant(65, 400, 1.5, -3)) * yavas(n, 9, .85, 1.0) + gur(n, SR, bant(480, 900, 2.6, -2)) * .55 * yavas(n, 23, .6, 1.0) + gur(n, SR, bant(596, 628, 7)) * .26 * yavas(n, 11, .3, 1.0) + gur(n, SR, bant(1200, 4200, 1.2, -4)) * .24 * yavas(n, 31, .7, 1.0), .13)
n = 4 * SR; t = np.arange(n) / SR; y = sum(a * np.sin(TAU * f * t + b * np.sin(TAU * m * t + f)) * yavas(n, 7, .75, 1.0) for f, a, b, m in ((184.5, .55, .25, 5.5), (369, 1.0, .35, 7.25), (553.5, .42, .4, 6.0), (738, .50, .5, 9.5), (1107, .20, .6, 11.25), (1476, .17, .8, 13.5)))
koy('tram_motor', SR, y / y.std() + gur(n, SR, bant(340, 400, 5)) * .35 + gur(n, SR, bant(120, 2200, 1.2, -4)) * .28, .10)
y = sum(a * np.sin(TAU * f * t + f) for f, a in ((50, .35), (100, 1.0), (200, .55), (300, .34), (400, .12), (600, .10))); koy('tram_dur', SR, y / y.std() * .8 + gur(n, SR, bant(170, 1500, 1.3, -4)) * yavas(n, 5, .9, 1.0) * .75, .06)
SR = 32000; n = 5 * SR; t = np.arange(n) / SR
koy('tram_ciyak', SR, sum(a * np.sin(TAU * f * t + b * np.sin(TAU * m * t + f)) * yavas(n, 17, 0, 1.0) ** 2.4 for f, a, b, m in ((1482, .8, 1.2, 6.2), (1530.4, .45, 1.6, 8.4), (2236, 1.0, 1.5, 7.0), (3348, .55, 2.0, 9.6), (4712, .28, 2.4, 5.4))) + gur(n, SR, bant(2300, 7800, 1.4, -2)) * .10 * yavas(n, 13, .2, 1.0), .055)
n = int(1.9 * SR); t = np.arange(n) / SR; y = np.zeros(n)
for b, g in ((.0, .85), (.21, 1.0)): z = np.maximum(t - b, 0); y += g * (t >= b) * np.clip(z / .0012, 0, 1) * sum(a * np.exp(-z / u) * np.sin(TAU * f * z) for f, u, a in ((872, .55, 1.0), (1744, .38, .62), (2407, .24, .50), (3549, .14, .30), (4718, .08, .20), (6120, .05, .10)))
koy('zil', SR, yankı(y, SR, .9, 5000, .22) * np.clip((1.9 - t) / .25, 0, 1), .10, False)
n = int(1.75 * SR); t = np.arange(n) / SR; ev = np.clip(t / .006, 0, 1) * np.exp(-t / .13) + .35 * np.clip((t - 1.18) / .01, 0, 1) * np.exp(-np.maximum(t - 1.19, 0) / .10) * (t > 1.18); z = np.maximum(t - 1.17, 0)
koy('tram_kapi', SR, gur(n, SR, bant(1500, 9500, 1.2, -1)) * ev * 1.3 + gur(n, SR, bant(110, 720, 1.4, -3)) * np.clip((t - .10) / .12, 0, 1) * np.clip((1.22 - t) / .06, 0, 1) * .38 + (t > 1.17) * (np.sin(TAU * 96 * z) * np.exp(-z / .055) * 2.0 + gur(n, SR, bant(200, 1800, 1.3, -4)) * np.exp(-z / .022) * 1.4), .10, False)
n = int(1.15 * SR); t = np.arange(n) / SR; u = (t % .26); ev = np.clip(u / .004, 0, 1) * np.clip((.125 - u) / .008, 0, 1) * (t < 1.04); koy('tram_uyari', SR, yankı((np.sin(TAU * 1318 * t) + .32 * np.sin(TAU * 2636 * t) + .14 * np.sin(TAU * 3954 * t)) * ev, SR, .5, 4500, .15), .08, False)

ham, J = b'', {}
for ad, (sr, kanal, don, x) in S.items(): J[ad] = [len(ham), x.nbytes, sr, kanal, int(don)]; ham += x.tobytes()
b = json.dumps(J).encode(); open(OUT + '/ses.bin', 'wb').write(len(b).to_bytes(4, 'little') + b + ham); print(f'ses.bin {len(ham) / 1e6:.1f} MB, {len(S)} ses, {time.time() - t0:.0f} sn')
for ad, (sr, kanal, don, x) in S.items():
    y = x.reshape(-1, kanal).astype(float) / 32768; ek = np.abs(y[0] - y[-1]).max() / (np.abs(np.diff(y, axis=0)).mean() + 1e-9); f = np.fft.rfftfreq(len(y), 1 / sr); P = (np.abs(np.fft.rfft(y[:, 0])) ** 2); print(f'  {ad:13s} {len(y) / sr:5.1f} sn {sr} Hz {kanal} kanal  rms {20 * np.log10(np.sqrt((y ** 2).mean())):6.1f} dB  tepe {20 * np.log10(np.abs(y).max()):5.1f} dB  agirlik merkezi {(P * f).sum() / P.sum():6.0f} Hz' + (f'  dongu eki {ek:.1f}' if don else ''))
if len(sys.argv) > 2:
    from PIL import Image, ImageDraw
    B = []
    for ad, (sr, kanal, don, x) in S.items():
        y = x.reshape(-1, kanal)[:, 0].astype(float) / 32768; w = 1024; m = 300; ad_ = np.linspace(0, max(1, len(y) - w - 1), m).astype(int); Q = np.log10(np.abs(np.fft.rfft(y[ad_[:, None] + np.arange(w)] * np.hanning(w))) + 1e-4).T; fz = np.geomspace(40, sr / 2 - 50, 120); Q = Q[np.clip((fz / sr * w).astype(int), 0, w // 2)][::-1]; Q = np.clip((Q + 2.6) / 3.8, 0, 1)
        im = Image.fromarray((np.dstack([Q ** .7, Q ** 1.4, .25 + .5 * Q * (1 - Q)]) * 255).astype(np.uint8)); T = Image.new('RGB', (m + 4, 164), (20, 20, 24)); T.paste(im, (0, 0)); d = ImageDraw.Draw(T); p = np.abs(y[:len(y) // m * m]).reshape(m, -1).max(1); [d.line((i, 142 - p[i] * 20, i, 142 + p[i] * 20), fill=(120, 200, 255)) for i in range(m)]; d.text((4, 2), ad, fill='white'); B.append(T)
    k = 6; W = Image.new('RGB', (k * 304, -(-len(B) // k) * 164)); [W.paste(q, ((i % k) * 304, (i // k) * 164)) for i, q in enumerate(B)]; W.save(sys.argv[2], quality=90)
