# Her sehir parcasi icin zemin haritasini, gokyuzu gorunurlugunu ve gece isigini hesaplar, esyalari ayiklar ve
# hepsini oyunun okudugu tek dosyada toplar: oyun/veri/p/i_j.bin
#   python 5_zemin.py <veri> <oyun/veri> <oyun/doku> uzak          once bir kez: butun sehrin uzak haritasi
#   python 5_zemin.py <veri> <oyun/veri> <oyun/doku> 0/3 [i_j,..]  parcalar (uc is ayni anda: 0/3 1/3 2/3)
import sys, json, os, io, time, zlib, ctypes
import numpy as np
import cv2
from PIL import Image
ctypes.windll.kernel32.SetPriorityClass(ctypes.c_void_p(-1), 0x4000)   # dusuk oncelik
cv2.setNumThreads(1)
V, OUT, DOKU, IS = sys.argv[1:5]; YALNIZ_KAVSAK = os.environ.get('YALNIZ') == 'kavsak'; YALNIZ_HARITA = YALNIZ_KAVSAK or os.environ.get('YALNIZ') == 'harita'   # YALNIZ=harita: var olan parcalarin yalniz zemin haritalari yenilenir (3 dk)
A = json.load(open(os.path.join(os.path.dirname(os.path.abspath(sys.argv[0])), 'ayar.json')))
t0 = time.time()
UX, UZ, UB, P = A['UZAK_X'], A['UZAK_Z'], A['UZAK_BOY'], A['PARCA']; PN = UB // P
ac = lambda ad, t, s: np.fromfile(f'{V}/{ad}', t).reshape(s)
YOL = ac('c_yol.f32', '<f4', (-1, 7))                                   # ax az bx bz yari_genislik tur(0 asfalt 1 tas 2 toprak) arac
_b, _bi, BY = ac('c_bina.f32', '<f4', (-1, 2)), ac('c_bina.i32', '<i4', (-1, 3)), ac('c_bina_y.f32', '<f4', -1)
_y, _yi = ac('c_yesil.f32', '<f4', (-1, 2)), ac('c_yesil.i32', '<i4', (-1, 3))
KV, KENT = ac('c_kavsak.f32', '<f4', (-1, 2)), ac('c_kent.f32', '<f4', (400, 400))
sinir = lambda p, i: np.column_stack([np.minimum.reduceat(p, i[:, 0]), np.maximum.reduceat(p, i[:, 0])])   # x0 z0 x1 z1
BK, YK = sinir(_b, _bi), sinir(_y, _yi)
bol = lambda p, i: [p[a:a + n] for a, n, _ in i]


def parcala(S, en):                                                     # uzun yollari kisa parcalara bol (kutulari kucuk kalsin)
    L = np.hypot(S[:, 2] - S[:, 0], S[:, 3] - S[:, 1]); n = np.maximum(1, np.ceil(L / en)).astype(int)
    k = np.repeat(np.arange(len(S)), n); s = np.arange(len(k)) - np.repeat(np.cumsum(n) - n, n); a, b = s / n[k], (s + 1) / n[k]
    q = S[k].copy(); d = S[k][:, 2:4] - S[k][:, :2]; q[:, :2] = S[k][:, :2] + d * a[:, None]; q[:, 2:4] = S[k][:, :2] + d * b[:, None]
    return q.astype(np.float32)


def yol_mesafe(seg, x0, z0, n, px, pay):
    """n x n karelik alanda en yakin yol kenarina isaretli uzaklik ve o yolun numarasi (-1 yok)"""
    D = np.full((n, n), 99, np.float32); T = np.full((n, n), -1, np.int32)
    e = seg[:, 4] + pay
    a = np.floor((np.minimum(seg[:, 0], seg[:, 2]) - e - x0) / px).astype(int).clip(0, n)
    b = np.ceil((np.maximum(seg[:, 0], seg[:, 2]) + e - x0) / px).astype(int).clip(0, n)
    c = np.floor((np.minimum(seg[:, 1], seg[:, 3]) - e - z0) / px).astype(int).clip(0, n)
    d = np.ceil((np.maximum(seg[:, 1], seg[:, 3]) + e - z0) / px).astype(int).clip(0, n)
    xs = x0 + (np.arange(n, dtype=np.float32) + .5) * px; zs = z0 + (np.arange(n, dtype=np.float32) + .5) * px
    for i in np.nonzero((b > a) & (d > c))[0]:
        ax, az, bx, bz, h = seg[i, :5]
        X = xs[a[i]:b[i]][None, :] - ax; Z = zs[c[i]:d[i]][:, None] - az
        vx, vz = bx - ax, bz - az; L = vx * vx + vz * vz
        t = np.clip((X * vx + Z * vz) / L, 0, 1) if L > 1e-6 else 0
        r = np.sqrt((X - t * vx) ** 2 + (Z - t * vz) ** 2) - h
        w = D[c[i]:d[i], a[i]:b[i]]; m = r < w
        w[m] = r[m]; T[c[i]:d[i], a[i]:b[i]][m] = i
    return D, T


def doldur(img, polys, x0, z0, px, deger=255):
    for i, p in enumerate(polys):
        q = np.round((p.astype(np.float64) - (x0, z0)) / px * 16 - 8).astype(np.int32)
        cv2.fillPoly(img, [q], deger[i] if isinstance(deger, list) else deger, lineType=cv2.LINE_8, shift=4)


def isaretliK(polys, x0, z0, n, px):                                    # kenari pikselden ince bilinen isaretli uzaklik: cim kenari basamak basamak gorunmez
    K = 4; M = np.zeros((n * K, n * K), np.uint8); doldur(M, polys, x0, z0, px / K)
    if not M.any(): return np.full((n, n), 9, np.float32)
    c = cv2.resize(M, (n, n), interpolation=cv2.INTER_AREA).astype(np.float32) / 255; ic_ = c >= .5; a = ic_.astype(np.uint8); u = np.ones((3, 3), np.uint8)
    E = ((c > 0) & (c < 1)) | (cv2.dilate(a, u) != cv2.erode(a, u))
    d, L = cv2.distanceTransformWithLabels((~E).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); t = np.zeros(L.max() + 1, np.float32); t[L[E]] = .5 - c[E]
    return np.clip((np.where(ic_, -d, d) + t[L]) * px, -999, 999).astype(np.float32)


def isaretli(m, px):
    a = cv2.distanceTransform((m == 0).astype(np.uint8), cv2.DIST_L2, 5)
    b = cv2.distanceTransform((m > 0).astype(np.uint8), cv2.DIST_L2, 5)
    return np.clip((a - b) * px, -999, 999)                             # tamami ici olan karede uzaklik sonsuz cikar


if IS == 'uzak':     # ---------- butun sehir, 5.9 m/piksel: R yol, G yesil, B yerlesim, A su
    n = 4096; px = UB / n
    D, _ = yol_mesafe(parcala(YOL[YOL[:, 6] > 0], 400), UX, UZ, n, px, 26)
    M = np.zeros((n, n), np.uint8); doldur(M, [np.array(o['r']).reshape(-1, 2) for o in json.load(open(f'{V}/c_oto.json'))] if os.path.exists(f'{V}/c_oto.json') else [], UX, UZ, px); D = np.minimum(D, isaretli(M, px)) if M.any() else D
    R = np.clip((D / 48 + .5) * 255 + .5, 0, 255).astype(np.uint8); del D, _
    M[:] = 0; doldur(M, bol(_y, _yi), UX, UZ, px); G = cv2.GaussianBlur(M, (0, 0), .8)
    M[:] = 0; doldur(M, bol(_b, _bi[_bi[:, 2] == 0]), UX, UZ, px)
    B = np.clip(cv2.GaussianBlur(M.astype(np.float32), (0, 0), 7) * 5.0, 0, 255).astype(np.uint8)
    M[:] = 0; doldur(M, [np.array(s[1]).reshape(-1, 2) for s in json.load(open(f'{V}/su.json'))], UX, UZ, px); W = cv2.GaussianBlur(M, (0, 0), .7)
    Image.fromarray(np.dstack([R, G, B, W]), 'RGBA').save(f'{DOKU}/uzak_harita.png', compress_level=3)
    B.tofile(f'{V}/c_yerlesim.u8'); print(f'uzak harita {time.time()-t0:.0f} sn'); sys.exit()

kod = lambda d: np.clip((d / 16 + .5) * 255 + .5, 0, 255).astype(np.uint8)
def kodK(d):                                                            # kenar tasina uzaklik: ilk 2 m 2 cm'lik basamakla saklanir (bordur dalgalanmaz), 8 m'ye dek otesi kaba
    a = np.abs(d); s = np.where(a <= 2, a * .375, np.minimum(.75 + (a - 2) / 24, 1)); return np.clip((np.sign(d) * s + 1) * 127.5 + .5, 0, 255).astype(np.uint8)
def ince(Q, r, K=4):                                                    # {Q >= r} bolgesine uzaklik; yarim metrelik karenin dortte birinde olculur
    h, w = Q.shape; E = cv2.distanceTransform((cv2.resize(Q, (w * K, h * K), interpolation=cv2.INTER_LINEAR) < r).astype(np.uint8), cv2.DIST_L2, cv2.DIST_MASK_PRECISE); return cv2.resize(E, (w, h), interpolation=cv2.INTER_AREA) * (PX / K) - PX / K / 2
def kavsak_uzak(kv, X0, Z0, n, R=13):                                   # en yakin kavsaga uzaklik - R (cemberin 4 m disina dek)
    J = np.full((n, n), 9, np.float32); w = int((R + 4) / PX) + 1
    for x, z in kv:
        a, b = int((x - X0) / PX), int((z - Z0) / PX); o = np.s_[max(0, b - w):max(0, b + w), max(0, a - w):max(0, a + w)]; q = J[o]
        if q.size: q[:] = np.minimum(q, np.hypot((np.arange(n)[o[1]] + .5) * PX + X0 - x, ((np.arange(n)[o[0]] + .5) * PX + Z0 - z)[:, None]) - R)
    return J
def kose(D, J, r=3.4, y=1.5):                                           # kavsakta kose yuvarlama (J: kavsak_uzak). Duz kenar oldugu gibi kalir; cemberde kesilen orta refuj yuvarlak burunla biter
    a, b = np.nonzero((J < y).any(1))[0], np.nonzero((J < y).any(0))[0]
    if not len(a): return D
    o = np.s_[max(0, a[0] - 12):a[-1] + 13, max(0, b[0] - 12):b[-1] + 13]; Q = D[o].astype(np.float32); j = J[o]; t = np.clip(1 - Q / y, 0, 1)
    D = D.copy(); D[o] = np.where(j < y, np.minimum(Q, np.maximum(r - ince(Q, r) + .03, (j - y * t * t) / np.sqrt(1 + 4 * t * t))), Q); return D
def s01(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def yol_alani(S, n, X0, Z0):                                            # butun yollar + kenar tasli arac yollari: uzaklik, doseme/yas kodu, yon, yari en
    ar = (S[:, 6] > 0) & (S[:, 5] != 2); Da, Ia = yol_mesafe(S[ar], X0, Z0, n, PX, 9); Db, Ib = yol_mesafe(S[~ar], X0, Z0, n, PX, 9); SA, SB = S[ar], S[~ar]
    kd = lambda Q: np.append(np.where(Q[:, 5] == 1, 255, np.where(Q[:, 5] == 2, 100, np.round(Q[:, 7] * 40))), 0).astype(np.uint8)
    D = np.minimum(Da, Db); T = np.where(Da <= Db, kd(SA)[Ia], kd(SB)[Ib]); return D, T, Da, Ia, SA
if os.path.exists(f'{V}/c_yol2.f32'): YOL = np.column_stack([YOL, ac('c_yol2.f32', '<f4', (len(YOL), -1))])   # yas (0 yeni, 1 eski asfalt), kenar tasi (0..1)
else: YOL = np.column_stack([YOL, np.full(len(YOL), .7, np.float32), np.ones(len(YOL), np.float32), np.zeros(len(YOL), np.float32)])
GCT = ac('c_gecitler.f32', '<f4', (-1, 5)) if os.path.exists(f'{V}/c_gecitler.f32') else np.zeros((0, 5), np.float32)
YOLB = parcala(YOL, 50); hk = YOLB[:, 4] + 9
YB = np.column_stack([np.minimum(YOLB[:, 0], YOLB[:, 2]) - hk, np.minimum(YOLB[:, 1], YOLB[:, 3]) - hk, np.maximum(YOLB[:, 0], YOLB[:, 2]) + hk, np.maximum(YOLB[:, 1], YOLB[:, 3]) + hk])
Y5 = np.memmap(f'{V}/yuk5.i16', '<i2', 'r').reshape(UB // A['HUCRE'] + 1, -1)
YER = np.memmap(f'{V}/c_yerlesim.u8', 'u1', 'r').reshape(4096, 4096)
LAM, VIT = ac('c_lamba.f32', '<f4', (-1, 4)), ac('c_vitrin.f32', '<f4', (-1, 6)); LAM2 = ac('c_lamba2.f32', '<f4', (-1, 4)) if os.path.exists(f'{V}/c_lamba2.f32') else np.zeros((0, 4), np.float32)   # tramvay direklerinin lambalari
VK = np.column_stack([np.minimum(VIT[:, 0], VIT[:, 2]), np.minimum(VIT[:, 1], VIT[:, 3]), np.maximum(VIT[:, 0], VIT[:, 2]), np.maximum(VIT[:, 1], VIT[:, 3])])
RAY = ac('c_ray.f32', '<f4', (-1, 5)); SUY = [np.array(s[1]).reshape(-1, 2) for s in json.load(open(f'{V}/su.json'))]  # rayin ustune ve suya agac konmaz
YAP = ac('c_yapi.f32', '<f4', (-1, 7)) if os.path.exists(f'{V}/c_yapi.f32') else np.zeros((0, 7), np.float32)          # kopru, rampa, alt gecit, tunel: ax az bx bz yari_en tur kot
YPK = np.column_stack([np.minimum(YAP[:, 0], YAP[:, 2]) - 20, np.minimum(YAP[:, 1], YAP[:, 3]) - 20, np.maximum(YAP[:, 0], YAP[:, 2]) + 20, np.maximum(YAP[:, 1], YAP[:, 3]) + 20])
TUR = json.load(open(f'{V}/c_tur.json')); T_ = {t: i for i, t in enumerate(TUR)}; AGAC = [T_[f'agac{i}'] for i in range(6)]; ARABA = [T_[f'araba{i}'] for i in range(6)]
ESN = [T_[a] for a in ('kmasa', 'semsiye', 'tabure', 'manavt', 'askilik', 'apano', 'atm', 'dolapb', 'asma', 'tezgah') if a in T_]     # dukkan onu esyasi: kaldirima oturur
PDAI = {T_[a]: b for a, b in {'plamba': .14, 'copk': .20, 'palmiye': .36, 'pota': .10, 'superagac': .95, 'top': .5}.items() if a in T_}
PKUT = {T_[a]: b for a, b in {'bank': (.30, .92), 'kamelya': (1.8, 1.8), 'oyun': (.75, 3.0), 'salincak': (.85, 1.8), 'fitnes': (.30, .85), 'cicek': (.62, 1.28), 'cali': (.40, 1.0), 'kale': (.10, 3.66), 'telcit': (.06, 1.5), 'masa': (.92, .92), 'parktas': (.28, .52), 'kmasa': (.36, .90), 'tabure': (.66, .66), 'manavt': (.94, .98), 'askilik': (.70, .78), 'apano': (.24, .30), 'atm': (.74, .46), 'dolapb': (.66, 1.0), 'asma': (.90, .88), 'tezgah': (.80, .92)}.items() if a in T_}
SAHA = ac('c_saha.f32', '<f4', (-1, 7)) if os.path.exists(f'{V}/c_saha.f32') else np.zeros((0, 7), np.float32)   # spor sahasi ve oyun alani zeminleri: altinda ot bitmez
ARY = np.array([[2.25, .90], [2.02, .87], [2.20, .92], [2.11, .83], [2.16, .92], [2.76, .99]])                 # araba yari boy, yari en
GUR = np.asarray(Image.open(f'{DOKU}/gurultu.png').convert('RGB'))[..., 0].astype(np.float32) / 255
ic = lambda K, x0, z0, x1, z1: np.nonzero((K[:, 0] < x1) & (K[:, 2] > x0) & (K[:, 1] < z1) & (K[:, 3] > z0))[0]
yuv = lambda a, k: np.round(a * k) / k
MEYDAN = [(np.array(J['alan']).reshape(-1, 2), p, np.array(J['meydan']).reshape(-1, 2) if 'meydan' in J else None) for J, p in ((json.load(open(f'{V}/{a}_alan.json')), p) for a, p in (('kale', 15), ('cami', 40)))]; _H = json.load(open(f'{V}/han_alan.json')); CARSI = [np.array(a).reshape(-1, 2) for a in _H.get('zemin', []) + json.load(open(f'{V}/kent_alan.json')).get('bazalt', [])]; NHAN = len(_H.get('zemin', [])); ORTU = [(np.array(a).reshape(-1, 2), k) for a, k in _H.get('ortu', [])]; HARB = np.array([q[:2] for q in _H.get('araba', [])] or [[1e9, 1e9]])      # cevresi tas doseli yapilar; meydan verilirse yalniz onun ici
KMEY = [np.array(a).reshape(-1, 2) for a in json.load(open(f'{V}/kent_alan.json')).get('meydan', [])] if os.path.exists(f'{V}/kent_alan.json') else []      # kent_*.mjs yapilarinin tas doseli onu ve ici (cimin ustune gelir)
OTOP = [(np.array(o['r']).reshape(-1, 2), o['kod']) for o in json.load(open(f'{V}/c_oto.json'))] if os.path.exists(f'{V}/c_oto.json') else []      # haritadaki otoparklar: asfalt, kenari bordurlu
KMA = json.load(open(f'{V}/kent_alan.json')).get('meydanAci', []) if KMEY else []
PRF, PRI = (ac('c_parsel.f32', '<f4', (-1, 2)), ac('c_parsel.i32', '<i4', (-1, 4))) if os.path.exists(f'{V}/c_parsel.i32') else (np.zeros((0, 2), np.float32), np.zeros((0, 4), '<i4'))      # apartman bahceleri (parsel.mjs)
PRK = sinir(PRF, PRI) if len(PRI) else np.zeros((0, 4), np.float32); BSG = np.column_stack([_b, np.zeros_like(_b), np.zeros(len(_b), np.float32)]); _n = np.arange(len(_b)) + 1; _n[_bi[:, 0] + _bi[:, 1] - 1] = _bi[:, 0]; BSG[:, 2:4] = _b[_n]
BSK = np.column_stack([np.minimum(BSG[:, 0], BSG[:, 2]), np.minimum(BSG[:, 1], BSG[:, 3]), np.maximum(BSG[:, 0], BSG[:, 2]), np.maximum(BSG[:, 1], BSG[:, 3])])
PX, N, KEN, PAD = .5, P * 2, 16, 64                                     # 0.5 m kare, parca 960, kenar payi 16, hesap payi 64
SN, SPX, SK = 384, 1.25, 4                                              # gokyuzu ve isik: 1.25 m kare


def bil(g, fx, fz):                                                     # iki yonlu dogrusal ornek (tasarsa kenar)
    i, j = np.floor(fx).astype(int).clip(0, g.shape[1] - 2), np.floor(fz).astype(int).clip(0, g.shape[0] - 2); u, w = (fx - i).clip(0, 1), (fz - j).clip(0, 1)
    return (g[j, i] * (1 - u) + g[j, i + 1] * u) * (1 - w) + (g[j + 1, i] * (1 - u) + g[j + 1, i + 1] * u) * w


fr = lambda v: v - np.floor(v)
def h21(x, y):                                                          # golgelendiricideki h21 ile ayni
    q = fr(np.array([x, y, x], np.float32) * np.float32(.1031)); q = q + np.float32(q[0] * (q[1] + 33.33) + q[1] * (q[2] + 33.33) + q[2] * (q[0] + 33.33)); return float(fr((q[0] + q[1]) * q[2]))


def bahce(x0, z0, D, B, G, yerles):                                     # kirda fistik ve zeytin bahceleri: uzak zemindeki desenle ayni yerlerde
    son = []
    for tj in range(int(np.floor(z0 / 210 - .2)), int(np.floor((z0 + P) / 210 + .2)) + 1):
        for ti in range(int(np.floor(x0 / 210 - .2)), int(np.floor((x0 + P) / 210 + .2)) + 1):
            th = h21(ti, tj)
            if th < .38: continue
            an = th * 1.57; mx, mz = (ti + .5) * 210, (tj + .5) * 210; k = np.arange(-19, 19) + .5; u, v = np.meshgrid(k * 9, k * 9); c, s = np.cos(an), np.sin(an)
            x, z = (mx + c * u + s * v).ravel(), (mz - s * u + c * v).ravel(); m = (x > x0) & (x < x0 + P) & (z > z0) & (z < z0 + P); x, z = x[m], z[m]
            if not len(x): continue
            g2 = (bil(GUR, (x / 700 * 1024 - .5) % 1023, (z / 700 * 1024 - .5) % 1023) - .5) * .35
            m = (np.floor(x / 210 + g2) == ti) & (np.floor(z / 210 + g2) == tj); x, z = x[m], z[m]; q = lambda g: bil(g, (x - x0) * 2 + PAD - .5, (z - z0) * 2 + PAD - .5)
            m = (q(D) > 2.6) & (q(B) > 4) & (q(G) > 1.5) & (yerles(x, z) < 40); son.append(np.column_stack([x[m], z[m]]))
    return np.concatenate(son) if son else np.zeros((0, 2))


def mey_tas(MY):                                                        # meydan dosemesi: (yon derece, kod 126 ince cizgili / 134 genis koyu seritli); yon verilmemisse en uzun kenara kosut
    for x, z, a, g in KMA:
        if cv2.pointPolygonTest(MY.astype(np.float32), (float(x), float(z)), False) >= 0: return a % 180, 134 if g else 126
    e = np.roll(MY, -1, 0) - MY; e = e[np.argmax(np.hypot(e[:, 0], e[:, 1]))]; return np.degrees(np.arctan2(e[1], e[0])) % 180, 126


def dukkan_onu(X0, Z0, X1, Z1, n, D, T, G, M, PM):                       # dukkanin onu duvardan kaldirima kadar doselidir: toprak, ot ve bos arsa girmez. G: haritadaki yesil (o kalir)
    q = ic(VK, X0 - 1, Z0 - 1, X1 + 1, Z1 + 1); F = np.zeros((n, n), np.uint8); e = np.arange(.5, 18.1, .5)
    for ax, az, bx, bz, nx, nz in VIT[q].astype(np.float64):
        L = np.hypot(bx - ax, bz - az)
        if L < 1: continue
        tx, tz = (bx - ax) / L, (bz - az) / L; m = max(1, int(round(L / 5))); w = L / m; u = (np.arange(m) + .5)[:, None] * w      # en cok 5 m'lik dilimler: her dilim kendi onundeki yola kadar uzar
        I = np.floor((ax + tx * u + nx * e - X0) / PX).astype(int); J = np.floor((az + tz * u + nz * e - Z0) / PX).astype(int); dis = (I < 0) | (I >= n) | (J < 0) | (J >= n); I, J = I.clip(0, n - 1), J.clip(0, n - 1)
        yl = ~dis & (D[J, I] < 2.9); dr = dis | ((M[J, I] > 0) & (e > 1.2)); iy, id_ = np.where(yl.any(1), yl.argmax(1), 99), np.where(dr.any(1), dr.argmax(1), 99); der = np.where((iy < 99) & (iy <= id_), iy * .5 + 1, np.minimum(id_ * .5, 6.5))
        cv2.fillPoly(F, [np.round((np.array([(ax + tx * a - nx * .4, az + tz * a - nz * .4), (ax + tx * c - nx * .4, az + tz * c - nz * .4), (ax + tx * c + nx * d, az + tz * c + nz * d), (ax + tx * a + nx * d, az + tz * a + nz * d)]) - [X0, Z0]) / PX - .5).astype(np.int32) for a, c, d in zip(np.arange(m) * w - .2, (np.arange(m) + 1) * w + .2, der) if d > .6], 1)
    k = (F > 0) & (D > 2.7) & (M == 0) & (G > .35); iyi = PM & (T >= 50) & (T <= 70); d = k & ~iyi
    if d.any() and iyi.any():                                           # yanindaki bahcenin dosemesi surer
        us, L = cv2.distanceTransformWithLabels((~iyi).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); t = np.zeros(L.max() + 1, np.uint8); t[L[iyi]] = T[iyi]; y = d & (us * PX < 8); T[y] = t[L[y]]; d &= ~y
    T[d] = 85; return k                                                 # 85: kaldirimin tasi duvara kadar surer


def parsel_ciz(X0, Z0, X1, Z1, n, D, T, G, B, M):                       # bahce dosemesi, cimi ve aralarinda kalan bos arsa. M: bina maskesi
    q = ic(PRK, X0 - 1, Z0 - 1, X1 + 1, Z1 + 1); GH = G.copy()
    if not len(q): dukkan_onu(X0, Z0, X1, Z1, n, D, T, GH, M, np.zeros((n, n), bool)); return
    Bd = yol_mesafe(BSG[ic(BSK, X0 - 3, Z0 - 3, X1 + 3, Z1 + 3)], X0, Z0, n, PX, 2.4)[0]; PM = np.zeros((n, n), bool); g = (np.arange(n) + .5) * PX; xs, zs = X0 + g, Z0 + g
    for t in q:
        a, m, kd, _ = PRI[t]; p = PRF[a:a + m].astype(np.float64); u0, w0 = np.floor((p.min(0) - (X0, Z0)) / PX - 2).astype(int).clip(0, n); u1, w1 = np.ceil((p.max(0) - (X0, Z0)) / PX + 2).astype(int).clip(0, n)
        if u1 <= u0 or w1 <= w0: continue
        w = np.s_[w0:w1, u0:u1]; r = np.roll(p, -1, 0); d = r - p; L = np.hypot(d[:, 0], d[:, 1]); k = L > 1e-3; p, d = p[k], d[k] / L[k][:, None]
        s = np.max(d[:, 1, None, None] * (xs[None, None, u0:u1] - p[:, 0, None, None]) - d[:, 0, None, None] * (zs[None, w0:w1, None] - p[:, 1, None, None]), 0).astype(np.float32)      # kenara isaretli uzaklik, iceride eksi
        if kd >= 45: k = (s < 0) & (D[w] > .25); T[w][k] = kd; PM[w] |= k
        elif kd == 1: G[w] = np.minimum(G[w], np.maximum(s, 1.0 - Bd[w]))
        else: G[w] = np.maximum(G[w], -s)
    if PM.any():                                                        # parsellerin arasinda ve onunde kalan dar bosluk en yakin bahcenin dosemesini alir
        S = (PM | (D < 2.9) | (M > 0) | (G < .35)).astype(np.uint8); k = (cv2.morphologyEx(S, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 13))) > 0) & (S == 0)
        d, L = cv2.distanceTransformWithLabels((~PM).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); t = np.zeros(L.max() + 1, np.uint8); t[L[PM]] = T[PM]; k &= d * PX < 8; T[k] = t[L[k]]; PM |= k
        k = PM & (G < 0)                                                # cimin altinda kalan piksel yanindaki dosemenin kodunu alir: keskin cim kenarinda basamakli cizgi kalmaz
        if k.any() and (u := PM & ~k).any():
            d, L = cv2.distanceTransformWithLabels((~u).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); t = np.zeros(L.max() + 1, np.uint8); t[L[u]] = T[u]; k &= d < 3.3; T[k] = t[L[k]]
        k = (T == 0) & ~PM & (D > .95) & (D < 3.4)                      # kod kaldirimin altina iki piksel uzar: on kenari golgelendirici yola uzakliktan duz keser
        if k.any(): d, L = cv2.distanceTransformWithLabels((~PM).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); t = np.zeros(L.max() + 1, np.uint8); t[L[PM]] = T[PM]; k &= d < 2.3; T[k] = t[L[k]]
    dis = lambda m_: cv2.distanceTransform((~m_).astype(np.uint8), cv2.DIST_L2, 5) * PX if m_.any() else np.full((n, n), 99, np.float32)
    k = (D > 3.2) & ~PM & ~dukkan_onu(X0, Z0, X1, Z1, n, D, T, GH, M, PM) & (G > .6) & (B > .4) & (dis(PM) < 34) & (dis((M > 0) & ~PM) > 9); T[k] = 80


def adacik_sil(D, Da, n, en_az=5):                                       # 5 m2'den kucuk adacik gercekte olmaz (daralan refujun ucundan ya da otoparkla yolun arasindan kalir): asfaltla kapanir
    m, L, S, _ = cv2.connectedComponentsWithStats((Da > 0).astype(np.uint8), connectivity=4); k = np.flatnonzero((S[:, 4] * PX * PX < en_az) & (S[:, 0] > 0) & (S[:, 1] > 0) & (S[:, 0] + S[:, 2] < n) & (S[:, 1] + S[:, 3] < n)); k = k[k > 0]
    if not len(k): return D, Da
    g = np.isin(L, k); A = cv2.distanceTransform(((Da <= 0) | g).astype(np.uint8), cv2.DIST_L2, cv2.DIST_MASK_PRECISE) * PX - PX / 2; y = g | ((cv2.dilate(g.astype(np.uint8), np.ones((17, 17), np.uint8)) > 0) & (Da <= 0) & (A > .3 - Da))
    Da = np.where(y, -A, Da); return np.where(y, np.minimum(D, Da), D), Da
def dar_kapat(D, Da, r=.45):                                            # iki govde arasinda ,9 m'den dar kalan serit kenar tasi tasiyamaz, kirik kirik gorunur: asfaltla kapanir
    g = (Da > r).astype(np.uint8); dar = (Da > 0) & (cv2.distanceTransform(1 - g, cv2.DIST_L2, 5) * PX > 1.1)
    if not dar.any(): return D, Da
    y = cv2.dilate(dar.astype(np.uint8), np.ones((9, 9), np.uint8)) > 0; Q = Da.astype(np.float32); Da = np.where(y & (Q < r), np.minimum(Q, r - ince(Q, r) + .03), Q); return np.minimum(D, Da), Da


def yol_adasi(X0, Z0, n):                                               # tasit yollari, ray ve rampalar arasinda kalan trafik adalari ile gobekler: belediyenin cimi. Parcadan bagimsiz: adanin tamami goruldugu icin komsu parcada da ayni sonuc cikar
    q_, PAY = 1.5, 246.0; xc, zc = X0 - PAY, Z0 - PAY; m = int(np.ceil((n * PX + 2 * PAY) / q_)); x1, z1 = xc + m * q_, zc + m * q_
    if np.hypot(X0 + n * PX / 2 - 20, Z0 + n * PX / 2 - 180) < 900: return None      # eski sehirde bosluk cim degil meydandir
    S = YOLB[ic(YB, xc, zc, x1, z1)]; S = S[S[:, 6] > 0]; W = np.zeros((m, m), np.uint8)
    if not len(S) or S[:, 4].max() < 3.4: return None
    cz = lambda p: np.round(((p - [xc, zc, xc, zc]) / q_ - .5) * 16).astype(np.int32).tolist()
    S = S[np.argsort(S[:, 4])]
    for (a, b, c, d), h in zip(cz(S[:, :4]), S[:, 4]): cv2.line(W, (a, b), (c, d), int(min(h * 10, 250)), max(1, int(round(2 * h / q_))), cv2.LINE_8, 4)
    U = cv2.dilate(W, np.ones((3, 3), np.uint8))
    for Q, h in ((RAY, 1.7), (YAP[YAP[:, 5] != 4], None)):
        Q = Q[(np.minimum(Q[:, 0], Q[:, 2]) < x1) & (np.maximum(Q[:, 0], Q[:, 2]) > xc) & (np.minimum(Q[:, 1], Q[:, 3]) < z1) & (np.maximum(Q[:, 1], Q[:, 3]) > zc)]
        for (a, b, c, d), e in zip(cz(Q[:, :4]), Q[:, 4]): cv2.line(W, (a, b), (c, d), 1, max(1, int(round(2 * (h or e) / q_))), cv2.LINE_8, 4)
    k, L, st, mr = cv2.connectedComponentsWithStats((W == 0).astype(np.uint8), connectivity=4); al = st[:, 4] * q_ * q_
    ok = (st[:, 0] > 0) & (st[:, 1] > 0) & (st[:, 0] + st[:, 2] < m) & (st[:, 1] + st[:, 3] < m) & (st[:, 2] * q_ < 236) & (st[:, 3] * q_ < 236) & (al > 20) & (al < 14000); ok[0] = False
    if not ok.any(): return None
    Mb = np.zeros((m, m), np.uint8); q = ic(BK, xc, zc, x1, z1); doldur(Mb, bol(_b, _bi[q]), xc, zc, q_, 1); ok &= np.bincount(L.ravel(), Mb.ravel(), k) < 1
    hm = np.zeros(k, np.uint8); np.maximum.at(hm, L[U > 0], U[U > 0]); ok &= hm >= 34                                                # en az iki seritli bir cadde
    F = YOLB[ic(YB, xc, zc, x1, z1)]; F = F[(F[:, 6] <= 0) & (F[:, 9] <= 0)]
    if len(F):                                                          # icinden cok yaya yolu gecen genis bosluk ada degil meydandir
        o = np.clip(((F[:, [0, 1]] + F[:, [2, 3]]) / 2 - [xc, zc]) / q_, 0, m - 1).astype(int); ok &= ~((np.bincount(L[o[:, 1], o[:, 0]], np.hypot(F[:, 2] - F[:, 0], F[:, 3] - F[:, 1]), k) > 70) & (al > 1500))
    g = np.clip(((mr * q_ + [xc - UX, zc - UZ]) / 60).astype(int), 0, 399); ok &= KENT[g[:, 1], g[:, 0]] > .30
    if not ok.any(): return None
    A_ = cv2.dilate(ok[L].astype(np.uint8), np.ones((3, 3), np.uint8)); f = (((np.arange(n) + .5) * PX + PAY) / q_ - .5).astype(np.float32); return cv2.remap(A_, np.tile(f, (n, 1)), np.tile(f[:, None], (1, n)), cv2.INTER_NEAREST) > 0


def orta_refuj(X0, Z0, n):                                             # iki tasit yolunun arasinda kalan dar serit (en cok 11 m): agacli cim refuj. Payi oldugundan komsu parcayla ayni sonucu verir
    q_, PAY, r = .5, 24.0, 5.5; xc, zc = X0 - PAY, Z0 - PAY; m = int(np.ceil((n * PX + 2 * PAY) / q_)); x1, z1 = xc + m * q_, zc + m * q_
    if np.hypot(X0 + n * PX / 2 - 20, Z0 + n * PX / 2 - 180) < 700: return None
    S = YOLB[ic(YB, xc, zc, x1, z1)]; S = S[(S[:, 6] > 0) & (S[:, 5] != 2)]; W = np.zeros((m, m), np.uint8)
    if not len(S) or S[:, 4].max() < 3: return None
    S = S[np.argsort(S[:, 4])]; P_ = np.round(((S[:, :4] - [xc, zc, xc, zc]) / q_ - .5) * 16).astype(np.int32).tolist()
    for (a, b, c, d), h in zip(P_, S[:, 4]): cv2.line(W, (a, b), (c, d), int(min(h * 10, 250)), max(1, int(round(2 * h / q_))), cv2.LINE_8, 4)
    d1 = cv2.distanceTransform((W == 0).astype(np.uint8), cv2.DIST_L2, cv2.DIST_MASK_PRECISE) * q_; d2 = cv2.distanceTransform((d1 < r).astype(np.uint8), cv2.DIST_L2, cv2.DIST_MASK_PRECISE) * q_
    A_ = ((d2 > r - .26) & (W == 0)).astype(np.uint8); k, L, st, _ = cv2.connectedComponentsWithStats(A_, connectivity=8)
    if k < 2: return None
    U = cv2.dilate(W, np.ones((3, 3), np.uint8)); hm = np.zeros(k, np.uint8); np.maximum.at(hm, L[U > 0], U[U > 0]); dm = np.zeros(k); np.maximum.at(dm, L.ravel(), d1.ravel())
    ok = (np.hypot(st[:, 2], st[:, 3]) * q_ > 15) & (hm >= 27) & (dm > .68); ok[0] = False; g = np.clip(((st[:, 0] + st[:, 2] / 2) * q_ + xc - UX, (st[:, 1] + st[:, 3] / 2) * q_ + zc - UZ), 0, None); g = np.clip((np.array(g) / 60).astype(int), 0, 399); ok &= KENT[g[1], g[0]] > .25
    if not ok.any(): return None
    A_ = ok[L].astype(np.uint8); Gc = GCT[(GCT[:, 0] > xc) & (GCT[:, 0] < x1) & (GCT[:, 1] > zc) & (GCT[:, 1] < z1)]
    for x, z in Gc[:, :2]: cv2.circle(A_, (int((x - xc) / q_), int((z - zc) / q_)), int(3.4 / q_), 0, -1)                             # yaya gecidinin gectigi yer doseli kalir
    A_ = cv2.dilate(A_, np.ones((3, 3), np.uint8)); f = (((np.arange(n) + .5) * PX + PAY) / q_ - .5).astype(np.float32); return cv2.remap(A_, np.tile(f, (n, 1)), np.tile(f[:, None], (1, n)), cv2.INTER_NEAREST) > 0


def parca(i, j):
    x0, z0 = UX + i * P, UZ + j * P; n = N + 2 * PAD; X0, Z0 = x0 - PAD * PX, z0 - PAD * PX; X1, Z1 = X0 + n * PX, Z0 + n * PX
    # --- zemin haritasi
    SS = YOLB[ic(YB, X0, Z0, X1, Z1)]; hn = SS[:, 9] > 0; D, T, Da, Ia, SA = yol_alani(SS, n, X0, Z0); DH = D
    if hn.any(): D = yol_alani(SS[~hn], n, X0, Z0)[0]                    # han kapisina inen yol kavsak sayilmaz: kosesi yuvarlatilmaz
    kv = KV[(KV[:, 0] > X0 - 15) & (KV[:, 0] < X1 + 15) & (KV[:, 1] > Z0 - 15) & (KV[:, 1] < Z1 + 15)]
    if len(kv):                                                         # kavsaklarda kose yuvarlatma
        J = kavsak_uzak(kv, X0, Z0, n); D = kose(D, J); Da = kose(Da, J); D = np.minimum(D, Da)
    D = np.minimum(D, DH); Q = Da; D, Da = dar_kapat(D, Da)
    if YALNIZ_KAVSAK and not len(kv) and Da is Q: return np.zeros(8)     # YALNIZ=kavsak: kavsagi ve dar seridi olmayan parca degismez
    M = np.zeros((n, n), np.uint8); q = ic(YK, X0, Z0, X1, Z1); G = isaretliK(bol(_y, _yi[q]), X0, Z0, n, PX)
    q = ic(BK, X0, Z0, X1, Z1); dis, dl = q[_bi[q, 2] == 0], q[_bi[q, 2] == 1]; bp, dp = bol(_b, _bi[dis]), bol(_b, _bi[dl])
    M[:] = 0; doldur(M, bp, X0, Z0, PX); doldur(M, dp, X0, Z0, PX, 0)
    B = isaretli(M, PX) if M.any() else np.full((n, n), 9, np.float32)
    AD = yol_adasi(X0, Z0, n)
    if AD is not None: G = np.where(AD & (D > 0), np.minimum(G, .5 - D), G)
    AD = orta_refuj(X0, Z0, n)
    if AD is not None: G = np.where(AD & (D > 0), np.minimum(G, .42 - D), G)
    parsel_ciz(X0, Z0, X1, Z1, n, D, T, G, B, M)
    SU, RD, Db = None, None, D; q = [p for p in SUY if p[:, 0].min() < X1 and p[:, 0].max() > X0 and p[:, 1].min() < Z1 and p[:, 1].max() > Z0]
    if q:
        M[:] = 0; doldur(M, q, X0, Z0, PX)
        if M.any(): SU = isaretli(M, PX); Db = np.minimum(Db, SU + .6)
    q = RAY[(np.minimum(RAY[:, 0], RAY[:, 2]) < X1) & (np.maximum(RAY[:, 0], RAY[:, 2]) > X0) & (np.minimum(RAY[:, 1], RAY[:, 3]) < Z1) & (np.maximum(RAY[:, 1], RAY[:, 3]) > Z0)]
    if len(q):
        L_ = np.ones((n, n), np.uint8); cv2.polylines(L_, list(np.round(((q[:, :4] - [X0, Z0, X0, Z0]) / PX - .5) * 16).astype(np.int32).reshape(-1, 2, 2)), False, 0, 1, cv2.LINE_8, 4)
        if not L_.all(): RD = cv2.distanceTransform(L_, cv2.DIST_L2, cv2.DIST_MASK_PRECISE) * PX; Db = np.minimum(Db, RD - 1.4)
    YS = YAP[ic(YPK, X0, Z0, X1, Z1)]; q = YS[YS[:, 5] != 4]
    if len(q):                                                          # kopru, rampa ve cukurlarin yerine bahce agaci dikilmez; acik koprunun alti yesil degil
        Yd, Yi = yol_mesafe(q[:, :5], X0, Z0, n, PX, 9); Db = np.minimum(Db, Yd - .4); k = (Yd < .5) & (Yi >= 0) & (np.append(q[:, 5], 0)[Yi] == 2); G = np.where(k, np.maximum(G, 1.5), G)
    OM = np.zeros((n, n), np.uint8); OD = np.full((n, n), 99, np.float32)
    for MY, kd in OTOP:
        if MY[:, 0].min() - 8 > X1 or MY[:, 0].max() + 8 < X0 or MY[:, 1].min() - 8 > Z1 or MY[:, 1].max() + 8 < Z0: continue
        NX_ = np.roll(MY, -1, 0); u = yol_mesafe(np.column_stack([MY, NX_, np.zeros(len(MY))]).astype(np.float32), X0, Z0, n, PX, 9)[0]; gx_, gz_ = X0 + (np.arange(n) + .5) * PX, Z0 + (np.arange(n) + .5) * PX; k = np.zeros((n, n), bool)      # sinira tam uzaklik (kenar tasi tirtiksiz olsun)
        for (ax, az), (bx, bz) in zip(MY, NX_):
            if az != bz: r_ = np.nonzero((az > gz_) != (bz > gz_))[0]; k[r_] ^= gx_[None, :] < (ax + (bx - ax) * (gz_[r_] - az) / (bz - az))[:, None]
        if not k.any() and u.min() > 8: continue
        q = k.astype(np.uint8); u = np.where(k, -u, u).astype(np.float32); OD = np.minimum(OD, u); OM |= q; T[k] = kd; G = np.maximum(G, -u); Db = np.where(k, 0, Db)
    if OM.any(): OK_ = OD < Da; D = np.minimum(D, OD); Da = np.minimum(Da, OD)
    else: OK_ = None
    D, Da = adacik_sil(D, Da, n)
    for MY, pay, MS in MEYDAN:                                              # tas doseli yaya alani
        if MY[:, 0].min() - pay > X1 or MY[:, 0].max() + pay < X0 or MY[:, 1].min() - pay > Z1 or MY[:, 1].max() + pay < Z0: continue
        q = np.ones((n, n), np.uint8); cv2.fillPoly(q, [np.round((MY - [X0, Z0]) / PX - .5).astype(np.int32)], 0); k = cv2.distanceTransform(q, cv2.DIST_L2, 5) * PX < pay
        if MS is not None: q2 = np.zeros((n, n), np.uint8); cv2.fillPoly(q2, [np.round((MS - [X0, Z0]) / PX - .5).astype(np.int32)], 1); k = q2 > 0
        D = np.where(k, np.minimum(D, 1.6), D); T[k & (D > 0) if MS is None else k] = 255; Db = np.where(q == 0, 0, np.minimum(Db, D))      # hoyuge bahce agaci dikilmez
    YA = SA[:, :4]; YA = np.append(np.arctan2(YA[:, 3] - YA[:, 1], YA[:, 2] - YA[:, 0]) % np.pi, 0)[Ia] if len(SA) else np.zeros((n, n)); yayaY = (D <= 0) & (Da > .3) & (T != 100)      # meydandan gecen yaya yolu da ayni tasla dosenir
    for MY in KMEY:
        if MY[:, 0].min() > X1 or MY[:, 0].max() < X0 or MY[:, 1].min() > Z1 or MY[:, 1].max() < Z0: continue
        q = np.zeros((n, n), np.uint8); cv2.fillPoly(q, [np.round((MY - [X0, Z0]) / PX - .5).astype(np.int32)], 1); k = q > 0; ma, mk = mey_tas(MY); T[k & ((D > 0) | yayaY)] = mk; D = np.where(k, np.where(yayaY, 1.2, np.minimum(D, 1.2)), D); YA = np.where(k & (Da > .6), np.radians(ma), YA); G = np.maximum(G, -isaretliK([MY], X0, Z0, n, PX)); Db = np.where(k, 0, Db)      # cim doseme alaninin kenarinda tam cizgide biter
    for iM, MY in enumerate(CARSI):                                                        # carsi ve han onleri: koyu bazalt (doseme kodu .8)
        if MY[:, 0].min() > X1 or MY[:, 0].max() < X0 or MY[:, 1].min() > Z1 or MY[:, 1].max() < Z0: continue
        q = np.zeros((n, n), np.uint8); cv2.fillPoly(q, [np.round((MY - [X0, Z0]) / PX - .5).astype(np.int32)], 1); k = q > 0; D = np.where(k, np.minimum(D, -2.0), D); T[k] = 204 if iM < NHAN else 190; Db = np.where(k, 0, Db); Da = np.where(k, np.maximum(Da, 3.0), Da)
    D, Da, Db = D.copy(), Da.copy(), Db.copy()                           # ucu ayni diziyi gosterebilir; asagida yerinde yazilir
    for x, z, tx, tz, en, boy, tr_ in SAHA[(SAHA[:, 0] > X0 - 60) & (SAHA[:, 0] < X1 + 60) & (SAHA[:, 1] > Z0 - 60) & (SAHA[:, 1] < Z1 + 60)]:   # yuzeyle ayni bicim (serit.gdshader kd), cevresinde 15 cm tas serit
        w = (en + boy) / 2 + 2; o = np.s_[max(0, int((z - w - Z0) / PX)):max(0, int((z + w - Z0) / PX)), max(0, int((x - w - X0) / PX)):max(0, int((x + w - X0) / PX))]
        if not D[o].size: continue
        gx_, gz_ = X0 + (np.arange(n) + .5) * PX - x, Z0 + (np.arange(n) + .5) * PX - z; X_, Z_ = np.meshgrid(gx_[o[1]], gz_[o[0]]); kr = 1.5 if 4 < tr_ < 8 else 0
        qu, qv = np.abs(X_ * tx + Z_ * tz) - boy / 2 + kr, np.abs(Z_ * tx - X_ * tz) - en / 2 + kr; kd = np.hypot(np.maximum(qu, 0), np.maximum(qv, 0)) + np.minimum(np.maximum(qu, qv), 0) - kr
        D[o] = np.where(kd < .95, np.minimum(D[o], np.maximum(kd - .15, -1)), D[o]); T[o][kd < .45] = 255; k = kd < 0; Db[o] = np.where(k, 0, Db[o]); Da[o] = np.where(k, np.maximum(Da[o], 3.0), Da[o])
    n_, L_, st_, _ = cv2.connectedComponentsWithStats(((G < 0) & (D > 0)).astype(np.uint8), connectivity=8); k = np.nonzero(st_[:, 4] * PX * PX < 3)[0]; k = k[k > 0]
    if len(k): G = np.where(np.isin(L_, k), .4, G)                        # bahce sinirlarinin arasindan artan 3 m2'den kucuk yesil lekeler dosemeye katilir
    s = slice(PAD - KEN, PAD + N + KEN); H = np.dstack([kod(D), T, kod(G), kod(B)])[s, s]      # T bulaniklastirilmaz: aradaki degerler baska doseme demektir
    b = io.BytesIO(); Image.fromarray(np.ascontiguousarray(H), 'RGBA').save(b, 'WEBP', lossless=True, exact=True, quality=30, method=2); hw = b.getvalue()
    # ikinci harita: R kenar tasina uzaklik, G kenar tasi yuksekligi (0-20 cm), B yolun yonu, A yari en (5 bit) + kavsaktan uzaklik (3 bit)
    SA = np.vstack([SA, np.zeros((1, SA.shape[1]), np.float32)]); yv, yh, yt, yk_ = (SA[:, 3] - SA[:, 1]), SA[:, 4], SA[:, 5], SA[:, 8]; ya = np.arctan2(yv, SA[:, 2] - SA[:, 0]) % np.pi
    gx = (np.arange(n) + .5) * PX; k = cv2.remap(KENT, np.tile(((X0 + gx - UX - 30) / 60).astype(np.float32), (n, 1)), np.tile(((Z0 + gx - UZ - 30) / 60).astype(np.float32)[:, None], (1, n)), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    hh = np.where(yt == 1, .10 * np.clip((yh - 1.9) / .5, 0, 1), .13 * np.clip((yh - 1.2) / .9, .45, 1)) * yk_; hh[-1] = .13; KH = (hh[Ia] if OK_ is None else np.where(OK_, .12, hh[Ia])) * s01(.03, .22, k); KH = cv2.GaussianBlur(KH.astype(np.float32), (0, 0), 2.6)
    for x, z, tx, tz, g in GCT[(GCT[:, 0] > X0 - 12) & (GCT[:, 0] < X1 + 12) & (GCT[:, 1] > Z0 - 12) & (GCT[:, 1] < Z1 + 12)]:      # yaya gecidinde kaldirim yola iner
        a, c = int((x - X0) / PX), int((z - Z0) / PX); w = int(g / PX / 2 + 8); o = np.s_[max(0, c - w):min(n, c + w), max(0, a - w):min(n, a + w)]; X_, Z_ = np.meshgrid(X0 + gx[o[1]] - x, Z0 + gx[o[0]] - z)
        KH[o] *= np.maximum(s01(1.5, 2.9, np.abs(X_ * tx + Z_ * tz)), s01(g / 2 + 1.6, g / 2 + 3.4, np.abs(X_ * tz - Z_ * tx))) * .93 + .07
    if len(kv):
        Jm = np.ones((n, n), np.uint8); q = np.floor((kv - [X0, Z0]) / PX).astype(int); q = q[(q >= 0).all(1) & (q < n).all(1)]; Jm[q[:, 1], q[:, 0]] = 0; Jd = cv2.distanceTransform(Jm, cv2.DIST_L2, 5) * PX if len(q) else np.full((n, n), 99, np.float32)
    else: Jd = np.full((n, n), 99, np.float32)
    H2 = np.dstack([kodK(Da), np.round(np.clip(KH / .2, 0, 1) * 255).astype(np.uint8), np.round(YA / np.pi * 256).astype(int).astype(np.uint8), (np.clip(np.round(np.where(OM > 0, 2.0, yh[Ia]) * 3.2), 0, 31).astype(np.uint8) << 3) | np.clip((Jd - yh[Ia] - 2.5) / 9 * 7, 0, 7).astype(np.uint8)])[s, s]
    b = io.BytesIO(); Image.fromarray(np.ascontiguousarray(H2), 'RGBA').save(b, 'WEBP', lossless=True, exact=True, quality=30, method=2); hw2 = b.getvalue()
    if YALNIZ_HARITA:                                                   # yalniz zemin haritalari degisti: oteki bloklar dosyada oldugu gibi kalir
        f_ = f'{OUT}/p/{i}_{j}.bin'; d_ = open(f_, 'rb').read(); h_ = np.frombuffer(d_[:64], '<i4').copy(); a_ = 64 + int(h_[1]) + int(h_[3]); g_ = d_[a_ + int(h_[5]):a_ + int(h_[5]) + int(h_[6])]
        h_[5], h_[10] = len(hw), len(hw2); open(f_ + '~', 'wb').write(h_.tobytes() + d_[64:a_] + hw + g_ + hw2); os.replace(f_ + '~', f_); return np.array([0, 0, 0, 0, 0, len(hw), len(g_), len(hw2)])
    # --- bina yukseklikleri (kamera carpismasi) ve gokyuzu gorunurlugu
    yk = [float(v) for v in BY[dis]]; K = np.zeros((N, N), np.uint8)
    doldur(K, bp, x0, z0, PX, [int(h * 4) if h < 48.2 else int(min(255, 192 + (h - 48) / 2)) for h in yk]); doldur(K, dp, x0, z0, PX, 0)
    r = 21; m = SN + 2 * SK; w = m + 2 * r; sx, sz = x0 - (SK + r) * SPX, z0 - (SK + r) * SPX
    if len(dis):
        Hb = np.zeros((w, w), np.float32); doldur(Hb, bp, sx, sz, SPX, yk); doldur(Hb, dp, sx, sz, SPX, 0)
        a, c = max(0, int((sx - UX) // 5)), max(0, int((sz - UZ) // 5)); g = Y5[c:c + 112, a:a + 112].astype(np.float32) / 50
        k = (np.arange(w, dtype=np.float32) + .5) * SPX; gx, gz = np.meshgrid((sx + k - UX) / 5 - a, (sz + k - UZ) / 5 - c); Z = cv2.remap(g, gx, gz, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        top = Z + Hb; o = slice(r, r + m); Zi, Hi = Z[o, o], Hb[o, o]; out = np.zeros((m, m, 4), np.uint8); v = np.zeros((4, m, m), np.float32)
        kats = np.float32([.6, 6, 12, 20])[:, None, None]
        for a in range(8):
            an = (a + .5) * np.pi / 4; TT = np.zeros((4, m, m), np.float32)
            for u in (1.6, 3.2, 5.5, 9, 15, 26):
                dx, dz = int(round(np.cos(an) * u / SPX)), int(round(np.sin(an) * u / SPX)); np.maximum(TT, (top[r + dz:r + dz + m, r + dx:r + dx + m] - Zi - kats) / u, out=TT)
            v += 1 / (1 + TT * TT)
        v /= 8; ox, oz = x0 - SK * SPX, z0 - SK * SPX; q = [(c_, k) for c_, k in ORTU if c_[:, 0].max() > ox and c_[:, 0].min() < ox + m * SPX and c_[:, 1].max() > oz and c_[:, 1].min() < oz + m * SPX]
        if q: # ustu ortulu sokak, gecit, revak: yerde gok gorunmez
            M_ = np.ones((m, m), np.float32)
            for c_, k in q: w_ = np.zeros((m, m), np.uint8); cv2.fillPoly(w_, [np.round(((c_ - [ox, oz]) / SPX - .5) * 16).astype(np.int32)], 1, cv2.LINE_8, 4); M_ = np.where(w_ > 0, np.minimum(M_, k), M_)
            v[0] *= M_
        for l, kat in enumerate((.6, 6, 12, 20)):
            f = v[l]; dolu = Hi > kat; f[dolu] = 0; d = cv2.dilate(f, np.ones((3, 3), np.uint8), iterations=2); f = np.where(dolu, d, f); out[..., l] = np.clip(cv2.GaussianBlur(f, (0, 0), .8) * 255, 0, 255)
        out = ((out.astype(np.uint16) + 2 >> 2).clip(0, 63) * 255 / 63).round().astype(np.uint8)
    else: out = np.full((m, m, 4), 255, np.uint8)
    q = YS[YS[:, 5] == 2]
    if len(q):                                                          # koprunun alti: gokyuzu yalniz iki yandan gorunur
        k = x0 - SK * SPX; u = (np.arange(m, dtype=np.float32) + .5) * SPX; f = np.ones((m, m), np.float32)
        for ax, az, bx, bz, h, _, kt in q:
            pay = h + 14; a, c = np.floor(((np.array([min(ax, bx), min(az, bz)]) - pay) - (k, z0 - SK * SPX)) / SPX).astype(int).clip(0, m); e, g = np.ceil(((np.array([max(ax, bx), max(az, bz)]) + pay) - (k, z0 - SK * SPX)) / SPX).astype(int).clip(0, m)
            if e <= a or g <= c: continue
            X_, Z_ = np.meshgrid(k + u[a:e] - ax, z0 - SK * SPX + u[c:g] - az); L = max(np.hypot(bx - ax, bz - az), 1e-3); tx, tz = (bx - ax) / L, (bz - az) / L; b_, d = X_ * tx + Z_ * tz, np.abs(X_ * tz - Z_ * tx); cc = max(kt - 1.3, 1.2); gg = lambda v: v / np.sqrt(v * v + cc * cc)
            w_ = 1 - .92 * .5 * (gg(d + h) - gg(d - h)); f[c:g, a:e] = np.where((b_ > -1) & (b_ < L + 1), np.minimum(f[c:g, a:e], w_), f[c:g, a:e])
        out[..., 0] = np.round((out[..., 0] / 255 * cv2.GaussianBlur(f, (0, 0), 1.0) * 63)).clip(0, 63) * 255 / 63
    b = io.BytesIO(); Image.fromarray(out, 'RGBA').save(b, 'WEBP', lossless=True, exact=True, quality=40, method=2); gw = b.getvalue()
    # --- esyalar: yola tasan agac ve direkler, kaldirima cikan ya da yol ortasina denk gelen arabalar silinir
    yol = lambda x, z: bil(D, (x - X0) / PX - .5, (z - Z0) / PX - .5)
    E = np.fromfile(f'{V}/p/{i}_{j}.esy', '<f4').reshape(-1, 17); tur = E[:, 0].astype(int); x, z = E[:, 4], E[:, 12]
    ag, la, ar = np.isin(tur, AGAC), np.isin(tur, [T_['lamba'], T_['direk'], T_['baba'], T_['cop'], T_['bahce'], T_['isik'], T_.get('cduvar', -1)]), np.isin(tur, ARABA); es = np.isin(tur, ESN); d = np.where(ag | la | ar | es, yol(x, z), 0); kal = np.ones(len(E), bool); kal[es & (E[:, 16] < 2) & (d < .45)] = False; ko = (tur == T_['lamba']) & (E[:, 16] >= 2)      # ko: koprunun kendi lambasi, han avlusunda ve apartman bahcesinde park etmis arabalar
    kb = ar & (E[:, 16] >= 2); ko |= kb; E[kb, 16] -= 2; E[kb, 7] = -9      # -9: bahcedeki araba, asagida kaldirim boyu kadar yukselir
    if ar.any(): ko |= ar & (np.hypot(x[:, None] - HARB[None, :, 0], z[:, None] - HARB[None, :, 1]).min(1) < .1)
    ot_ = bil(OM.astype(np.float32), (x - X0) / PX - .5, (z - Z0) / PX - .5) > .5; kal[(ag | la) & (d <= .05) & ~(ot_ & (tur == T_['lamba']))] = False; kal[ar & (d >= .1)] = False
    or_ = lambda g, x, z: bil(g, (x - X0) / PX - .5, (z - Z0) / PX - .5)
    co = np.flatnonzero((tur == T_['cop']) & kal)      # cop konteyneri kaldirimda durur: karsilikli iki yani 12 m icinde yol olan refuj ve adalarda olmaz
    if len(co):
        t_ = np.arange(8) * np.pi / 8; q_ = np.arange(1., 12.5, .75); ka = [(yol((x[co][:, None, None] + s * np.cos(t_)[None, :, None] * q_).ravel(), (z[co][:, None, None] + s * np.sin(t_)[None, :, None] * q_).ravel()).reshape(len(co), 8, -1) < 0).any(2) for s in (1, -1)]; kal[co[(ka[0] & ka[1]).any(1)]] = False
    if SU is not None: kal[ag & (or_(SU, x, z) < .6)] = False
    if RD is not None: kal[(ag | la | ar) & (or_(RD, x, z) < np.where(tur == T_['isik'], 1.9, 2.6))] = False
    kal[ko] = True
    if ar.any():
        o = np.zeros((N * 2 + 64, N * 2 + 64), np.uint8); S = YOLB[ic(YB, x0 - 4, z0 - 4, x0 + P + 4, z0 + P + 4)]; S = S[S[:, 6] > 0]
        cv2.polylines(o, list(np.round((((S[:, :4] - [x0, z0, x0, z0]) * 4 + 32) - .5) * 16).astype(np.int32).reshape(-1, 2, 2)), False, 1, 3, cv2.LINE_8, 4)
        for q in range(6):
            w = np.nonzero(tur == ARABA[q])[0]; a = E[w]; hz, hx = ARY[q]; k = np.zeros(len(a), bool)
            for e in np.linspace(-1, 1, 7):
                for f in np.linspace(-1, 1, 13):
                    p = a[:, [4, 12]] + a[:, [1, 9]] * e * (hx + .35) + a[:, [3, 11]] * f * (hz + .35); k |= o[((p[:, 1] - z0) * 4 + 32).astype(int).clip(0, N * 2 + 63), ((p[:, 0] - x0) * 4 + 32).astype(int).clip(0, N * 2 + 63)] > 0
            kal[w[k]] = False
    q = (ag | la | (es & (E[:, 16] < 2) & (or_(Da, x, z) < 7.4))) & kal & ~ko; E[q, 8] += (or_(KH, x, z) * np.clip(or_(Da, x, z) / .2, 0, 1))[q]
    sil = int((~kal).sum()); E = E[kal]
    q = np.isin(E[:, 0].astype(int), ARABA)                             # araclar yokusta yola gore yatar
    if q.any():
        a = E[q].astype(np.float64); Yp = Y5[j * 96:j * 96 + 97, i * 96:i * 96 + 97].astype(np.float32) / 50; yh = lambda x, z: bil(Yp, (x - x0) / 5, (z - z0) / 5)
        X, Z = a[:, [1, 9]], a[:, [3, 11]]; c = a[:, [4, 12]]; o1, o2, r1, r2 = (yh(*(c + v).T) for v in (Z * 1.3, -Z * 1.3, X * .72, -X * .72)); sz, sx = (o1 - o2) / 2.6, (r1 - r2) / 1.44
        vz = np.column_stack([Z[:, 0], sz, Z[:, 1]]); vz /= np.linalg.norm(vz, axis=1)[:, None]; vx = np.column_stack([X[:, 0], sx, X[:, 1]]); vx -= vz * (vx * vz).sum(1)[:, None]; vx /= np.linalg.norm(vx, axis=1)[:, None]; vy = np.cross(vz, vx)
        kb = a[:, 7] < -5
        for n_, v in enumerate((vx, vy, vz)): a[:, [1 + n_, 5 + n_, 9 + n_]] = v
        a[:, 8] = (o1 + o2 + r1 + r2) / 4 + np.where(kb & (or_(Da, a[:, 4], a[:, 12]) < 7.4), or_(KH, a[:, 4], a[:, 12]), 0); E[q] = a
    yerles = lambda x, z: YER[((z - UZ) * 4096 / UB).astype(int).clip(0, 4095), ((x - UX) * 4096 / UB).astype(int).clip(0, 4095)]
    bh = bahce(x0, z0, Db, B, G, yerles)
    if len(bh):                                                         # kucuk bahce agaclari ve calilar, 9 m araliklarla
        u = np.random.default_rng(i * 100 + j); nb = len(bh); a = u.integers(0, 16, nb) * np.pi / 8; k = .72 + u.integers(0, 9, nb) * .035; t = u.integers(0, 4, nb); F = np.zeros((nb, 17), np.float32)
        F[:, 0] = np.array([AGAC[4], AGAC[3], AGAC[4], AGAC[0], AGAC[3], AGAC[5]])[u.integers(0, 6, nb)]; F[:, 1] = np.cos(a) * k; F[:, 3] = np.sin(a) * k; F[:, 4] = bh[:, 0] + u.integers(-8, 9, nb) / 16; F[:, 6] = k; F[:, 9] = -np.sin(a) * k; F[:, 11] = np.cos(a) * k; F[:, 12] = bh[:, 1] + u.integers(-8, 9, nb) / 16
        F[:, 8] = bil(Y5[j * 96:j * 96 + 97, i * 96:i * 96 + 97].astype(np.float32) / 50, (F[:, 4] - x0) / 5, (F[:, 12] - z0) / 5) - .08; F[:, 13:16] = np.float32([[1.0, 1.02, .82], [1.1, 1.06, .72], [.88, .98, .90], [1.02, .94, .76]])[t]; F[:, 16] = u.integers(0, 16, nb) / 16
        E = np.concatenate([E, F])
    tur = E[:, 0].astype(int); lx, lz = (E[:, 4] - x0).clip(0, P - .01), (E[:, 12] - z0).clip(0, P - .01); kr = (lz // 160).astype(int) * 3 + (lx // 160).astype(int); alt = (lz // 80).astype(int) % 2 * 2 + (lx // 80).astype(int) % 2
    s = np.lexsort((alt, kr, tur)); E, tur, kr, alt = E[s], tur[s], kr[s], alt[s]; an, iv = np.unique(tur * 16 + kr, return_inverse=True)
    grup = np.zeros((len(an), 6), '<i4'); grup[:, 0], grup[:, 1] = an // 16, an % 16; np.add.at(grup, (iv, 2 + alt), 1)
    E[:, 4] = yuv(E[:, 4] - x0 - P / 2, 64); E[:, 12] = yuv(E[:, 12] - z0 - P / 2, 64); E[:, 8] = yuv(E[:, 8], 64); E[:, [1, 2, 3, 5, 6, 7, 9, 10, 11]] = yuv(E[:, [1, 2, 3, 5, 6, 7, 9, 10, 11]], 512); E[:, 13:] = yuv(E[:, 13:], 128)
    # --- carpilacak esyalar: konum, eksen, yari boy ve en, yaricap; 8 m'lik karelere gore sirali
    w = np.isin(tur, AGAC + ARABA + [T_['lamba'], T_['direk'], T_['baba'], T_['cop'], T_['isik'], *PDAI, *PKUT]) & ~((tur == T_['lamba']) & (E[:, 16] >= 2)); C = E[w]; t = tur[w]; u = C[:, [3, 11]]; L = np.maximum(np.hypot(u[:, 0], u[:, 1]), 1e-6)
    nes = np.zeros((len(C), 7), '<f4'); nes[:, 0], nes[:, 1] = C[:, 4], C[:, 12]; nes[:, 2:4] = u / L[:, None]; q = np.isin(t, ARABA)
    if q.any(): nes[q, 4:6] = ARY[t[q] - ARABA[0]]
    c = t == T_['cop']; nes[c, 4:6] = .48, .68; q = q | c
    for n_, (hz, hx) in PKUT.items():                                 # park esyasi: ornek olcegiyle buyuyen kutular
        c = t == n_; q = q | c; nes[c, 4], nes[c, 5] = hz * L[c], hx * np.hypot(C[c, 1], C[c, 9])
    nes[:, 6] = np.where(q, 0, np.where(np.isin(t, AGAC), .2 * L, np.where(t == T_['direk'], .16, np.array([PDAI.get(int(v), .12) for v in t], np.float32)))); hc = ((nes[:, 1] + P / 2) // 8).astype(int).clip(0, 59) * 60 + ((nes[:, 0] + P / 2) // 8).astype(int).clip(0, 59); s = np.argsort(hc, kind='stable'); nes = nes[s]; hb = np.concatenate([[0], np.cumsum(np.bincount(hc, minlength=3600))]).astype('<i4')
    # --- gece isigi: lambalar ve vitrinler
    q = 24; w = m + 2 * q; sx, sz = x0 - (SK + q) * SPX, z0 - (SK + q) * SPX; W = w * SPX; Is = np.zeros((m, m), np.uint8)
    l = LAM[(LAM[:, 0] > sx - 3) & (LAM[:, 0] < sx + W + 3) & (LAM[:, 1] > sz - 3) & (LAM[:, 1] < sz + W + 3)]; l = l[(yol(l[:, 0], l[:, 1]) > .05) | (bil(OM.astype(np.float32), (l[:, 0] - X0) / PX - .5, (l[:, 1] - Z0) / PX - .5) > .5)]; l = l if RD is None else l[or_(RD, l[:, 0], l[:, 1]) >= 2.6]; l2 = LAM2[(LAM2[:, 0] > sx - 3) & (LAM2[:, 0] < sx + W + 3) & (LAM2[:, 1] > sz - 3) & (LAM2[:, 1] < sz + W + 3)]; l = np.concatenate([l, l2]); vq = VIT[ic(VK, sx, sz, sx + W, sz + W)]
    if len(l) or len(vq):
        IA, IV = np.zeros((w, w), np.float32), np.zeros((w, w), np.float32)
        def ek(g, x, z, a):
            u, v = ((x - sx) / SPX).astype(int), ((z - sz) / SPX).astype(int); k = (u >= 0) & (v >= 0) & (u < w) & (v < w); np.add.at(g, (v[k], u[k]), a[k])
        ek(IA, l[:, 0] + l[:, 2] * 1.9, l[:, 1] + l[:, 3] * 1.9, np.ones(len(l)))
        y = np.arange(-24, 25) * SPX; d2 = y[:, None] ** 2 + y[None] ** 2; IA = cv2.filter2D(IA, -1, ((7. ** 3 / (d2 + 49) ** 1.5) * np.clip(1 - d2 / 361, 0, 1)).astype(np.float32), borderType=cv2.BORDER_CONSTANT)
        for u in np.linspace(.06, .94, 9): p = vq[:, :2] + (vq[:, 2:4] - vq[:, :2]) * u + vq[:, 4:] * 1.3; ek(IV, p[:, 0], p[:, 1], np.hypot(vq[:, 2] - vq[:, 0], vq[:, 3] - vq[:, 1]) / 9)
        Is = (np.sqrt(np.clip(IA * .62 + cv2.GaussianBlur(IV, (0, 0), 2.6) * 1.15, 0, 1.6) / 1.6) * 255)[q:q + m, q:q + m].astype(np.uint8)
    # --- 5 m'lik yukseklikler (normaller icin bir sira payla)
    jj, ii = np.arange(j * 96 - 1, j * 96 + 98).clip(0, Y5.shape[0] - 1), np.arange(i * 96 - 1, i * 96 + 98).clip(0, Y5.shape[1] - 1); yk5 = Y5[np.ix_(jj, ii)].astype('<f4') / 50
    KES = (0, 0), b'', b''                                              # alt gecit cukurlarinin araziden cikardigi ucgenler ve kesik parcalar
    if os.path.exists(f'{V}/p_kes/{i}_{j}.kes'): q = open(f'{V}/p_kes/{i}_{j}.kes', 'rb').read(); a, b = np.frombuffer(q[:8], '<i4'); KES = (int(a), int(b)), q[8:8 + a * 4], q[8 + a * 4:]
    ham = b''.join([yk5.tobytes(), grup.tobytes(), np.delete(E, 0, 1).astype('<f4').tobytes(), nes.tobytes(), hb.tobytes(), Is.tobytes(), K.tobytes(), *KES[1:]]); z_ = zlib.compress(ham, 7)
    geo = open(f'{V}/p/{i}_{j}.geo', 'rb').read(); gh = int(np.frombuffer(geo[:4], '<i4')[0]); geo = geo[4:]
    bas = np.array([2, len(geo), gh, len(z_), len(ham), len(hw), len(gw), len(grup), len(E), len(nes), len(hw2), *KES[0], 0, 0, 0], '<i4').tobytes()
    f_ = f'{OUT}/p/{i}_{j}.bin'; open(f_ + '~', 'wb').write(bas + geo + z_ + hw + gw + hw2); os.replace(f_ + '~', f_); return [sil, len(bh), len(E), len(geo), len(z_), len(hw), len(gw), len(hw2)]


os.makedirs(f'{OUT}/p', exist_ok=True); a, b = map(int, IS.split('/'))
L = [tuple(map(int, s.split('_'))) for s in sys.argv[5].split(',')] if len(sys.argv) > 5 else [(i, j) for j in range(PN) for i in range(PN)]
# yogun ve seyrek parcalar islere esit dagilsin
L = L[a::b]; T = np.zeros(8)
for n, (i, j) in enumerate(L):
    T += parca(i, j)
    if n % 200 == 199: print(f'  is {a}: {n+1}/{len(L)} {time.time()-t0:.0f} sn', flush=True)
print(f'is {a}: {len(L)} parca {time.time()-t0:.0f} sn, silinen esya {int(T[0])}, bahce agaci {int(T[1])}, esya {int(T[2])}, dosya MB: bina {T[3]/1e6:.0f} esya {T[4]/1e6:.0f} zemin {T[5]/1e6:.0f} gokyuzu {T[6]/1e6:.0f} bordur {T[7]/1e6:.0f}')
