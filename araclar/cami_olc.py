# Kurtulus Camii'nin olculeri: uc fotografin kamera yeri ve yapinin plani/yukseklikleri birlikte cozulur (en kucuk kareler).
# Yerel eksen: u batidan doguya, v guneye, y yukari; yapi uzunlamasina eksene gore simetrik. Olcek haritadaki kenarlardan gelir.
import json, sys
import numpy as np
AD = 'a wa ws ue wl uf ul we yp y1 y2 yg yo c1 c2 k1 k2 p g ud g1 g2 ygd xw vb xd x1 x2 x3 xe ve'.split()
B0 = dict(a=8, wa=8.4, ws=13, ue=24, wl=18, uf=36.5, ul=42, we=8.5, yp=1.9, y1=11, y2=14.5, yg=18, yo=12.7, c1=.8, c2=.8, k1=.5, k2=.5, p=.4, g=0, ud=13.5, g1=13, g2=24, ygd=18, xw=5, vb=11, xd=11, x1=16, x2=18.7, x3=21.5, xe=39, ve=-11)
G = lambda q: {
 '08': [((q.a - .2, q.wa + .2, 0), 927.9, 1153.7), ((q.a - .2, q.wa + .2, q.yp), 927.9, 1077.4), ((q.a - q.k1, q.wa + q.k1, q.y1), 938.4, 643), ((q.a - q.k2, q.wa + q.k2, q.y2), 938.4, 503.7), ((q.a - q.c1, q.ws + q.c1, q.y1), 1057.9, 582.6), ((q.a - q.c2, q.ws + q.c2, q.y2), 1059.5, 424.7), ((q.a - q.p, q.ws + q.p, 0), 1079, 1182.6),
   ((-q.c1, q.wa + q.c1, q.y1), 706.8, 567.9), ((-q.c2, q.wa + q.c2, q.y2), 728, 411.6), ((-q.p, q.wa + q.p, 0), 605, 1180), ((q.ud, q.ws + q.c1, q.y1), 1243.5, 668), ((q.ud, q.ws + q.p, 0), 1306, 1152), ((q.ue - q.k1, q.ws + q.k1, q.y1), 1464, 779), ((q.ue - .2, q.ws + .2, 0), 1550.6, 1124.4), ((q.ue - q.p, q.wl + q.p, 0), 1747.8, 1138.9),
   (((q.g1 + q.g2) / 2, q.ws + q.k2, q.yg), 1335, 509.4), ((q.g2, q.ws + q.k2, q.y2), 1458.9, 665), ((q.g1, q.ws + q.k2, q.y2), 1208.9, 523), ((q.xw, q.wa, q.yo), 859.5, 570.5), ((q.a, q.vb, q.yo), 978.9, 580), ((q.xd, q.ws, q.yo), 1154.4, 581.7), ((q.x1, q.ws, q.yo), 1284.4, 646.7), ((q.x2, q.ws, q.yo), 1353.3, 682.8), ((q.x3, q.ws, q.yo), 1412.8, 710.6)],
 '01': [((-q.c2, q.wa + q.c2, q.y2), 408.9, 739.8), ((-q.c1, q.wa + q.c1, q.y1), 447, 880), ((q.a - q.k2, q.wa + q.k2, q.y2), 655, 688), ((q.a - q.k1, q.wa + q.k1, q.y1), 673, 804), ((q.a - q.c2, q.ws + q.c2, q.y2), 706, 741.6), ((q.a - q.c1, q.ws + q.c1, q.y1), 737, 889), ((q.ud, q.ws + q.c1, q.y1), 974, 810), ((q.g1, q.ws + q.k2, q.y2), 947, 688), ((q.g2, q.ws + q.k2, q.y2), 1362.5, 563), (((q.g1 + q.g2) / 2, q.ws + q.k2, q.yg), 1173, 485.4),
   ((q.xw, q.wa, q.yo), 581.3, 772.9), ((q.xd, q.ws, q.yo), 858, 781.8), ((q.x1, q.ws, q.yo), 1042.9, 723.8), ((q.x2, q.ws, q.yo), 1152.7, 688), ((q.x3, q.ws, q.yo), 1252.7, 656.8), ((q.ue - q.c1, q.wl + q.c1, q.y1), 1402.7, 741.6), ((q.uf + q.c1, q.wl + q.c1, q.y1), 1643.8, 647.9), ((q.ue - .2, q.ws + .2, 0), 1282, 938), ((q.ue - q.p, q.wl + q.p, 0), 1362.5, 1027), ((q.uf + q.k2, q.ws + q.k2, q.y2), 1563.4, 500.5)],
 '09': [((q.ul + q.c2, -q.we - q.c2, q.y2), 605, 135), ((q.ul + q.c1, -q.we - q.c1, q.y1), 584.8, 329.8), ((q.ul + q.p, -q.we - q.p, q.g), 435.7, 1146.8), ((q.uf + q.k2, -q.we - q.k2, q.y2), 800, 280.7), ((q.uf + q.k1, -q.we - q.k1, q.y1), 794.6, 452), ((q.uf + .2, -q.we - .2, q.g), 766, 1097.7), ((q.uf + q.k2, -q.ws - q.k2, q.y2), 958, 151), ((q.uf + q.c1, -q.wl - q.c1, q.y1), 1194, 222.7), ((q.ue - q.c1, -q.wl - q.c1, q.y1), 1382, 526),
   ((q.ul + q.k2, 0, q.ygd), 449, 231.6), ((q.ul + q.c2, q.we + q.c2, q.y2), 306, 481.6), ((q.ul + q.c1, q.we + q.c1, q.y1), 282, 602), ((q.xe, -q.we, q.yo), 730.4, 365.5), ((q.uf, q.ve, q.yo), 853.6, 372.7)]}
ON = [('wa', 8.35, .5), ('we', 8.63, .4), (('uf', 'ue'), 12.7, .8), (('ue', 'a'), 16.05, 1.), (('wl', 'ws'), 5.26, .6), (('ul', 'uf'), 5.28, .6), (('wl', 'we'), 10.47, .6), ('c1', .75, .2), ('c2', .8, .2), ('k1', .45, .12), ('k2', .5, .12), ('p', .4, .12), ('g', 0, .3), (('xw', 'a'), -2.6, .8), ('vb', 11, .6), (('xd', 'a'), 3.6, 1.), (('xe', 'uf'), 2.3, .7), ('ve', -10.9, .7)]
F = {'08': 15 / 35.9 * 1920, '01': 8.8 / 13.2 * 1920, '09': 14 / 35.9 * 1920}; MRK = {'08': (960, 640), '01': (960, 540), '09': (960, 640)}
class Q: pass
def ac(x): q = Q(); q.__dict__.update(zip(AD, x)); return q
def izd(cam, P, f, m):                                 # cam: u, v, y, bakis acisi (u ekseninden v'ye), egim, yuvarlanma
    P = np.asarray(P, float) - cam[:3][[0, 1, 2]]; ca, sa, cp, sp, cr, sr = np.cos(cam[3]), np.sin(cam[3]), np.cos(cam[4]), np.sin(cam[4]), np.cos(cam[5]), np.sin(cam[5])
    on = P[:, 0] * ca + P[:, 1] * sa; sag = -P[:, 0] * sa + P[:, 1] * ca; z = on * cp + P[:, 2] * sp; y = -on * sp + P[:, 2] * cp; z = np.maximum(z, .2); X, Y = f * sag / z, -f * y / z
    return np.column_stack([m[0] + X * cr - Y * sr, m[1] + X * sr + Y * cr])
KM = ['08', '01', '09']; nb = len(AD)
def kalan(x, ayri=False):
    q = ac(x[:nb]); g = G(q); r = []; A = {}
    for i, k in enumerate(KM):
        L = g[k]; e = izd(x[nb + i * 6:nb + i * 6 + 6], [v[0] for v in L], F[k] , MRK[k]) - np.array([v[1:] for v in L]); A[k] = e; e = e / (4 if k != '01' else 5); w = np.sqrt(1 / (1 + (e ** 2).sum(1) / 9))[:, None]; r.append((e * w).ravel())
    o = [((x[AD.index(a)] if isinstance(a, str) else x[AD.index(a[0])] - x[AD.index(a[1])]) - v) / s for a, v, s in ON]; r.append(np.array(o)); return A if ayri else np.concatenate(r)
def coz(x, n=120):
    lam = 1e-2; r = kalan(x); c = r @ r
    for _ in range(n):
        J = np.empty((len(r), len(x)))
        for j in range(len(x)): h = 1e-5 * max(1, abs(x[j])); y = x.copy(); y[j] += h; J[:, j] = (kalan(y) - r) / h
        H = J.T @ J; b = -J.T @ r; ok = False
        for _ in range(8):
            d = np.linalg.solve(H + lam * np.diag(np.diag(H) + 1e-6), b); y = x + d; s = kalan(y); cc = s @ s
            if cc < c: ok = True; break
            lam *= 4
        if not ok: break
        x, r, lam = y, s, max(lam / 5, 1e-8)
        if c - cc < 1e-7 * c: c = cc; break
        c = cc
    return x, c
if __name__ == '__main__':
    en = None; rr = np.random.default_rng(1)
    for dene in range(10):
        s = lambda k: rr.normal(0, k) if dene else 0
        cam = np.r_[-5 + s(3), 26 + s(3), 1.7, -.6 + s(.2), .33, 0, -18 + s(5), 45 + s(6), 34 + s(4), -.75 + s(.15), -.32, 0, 48 + s(3), -22 + s(3), 1.7, 2.35 + s(.2), .3, 0]
        x, c = coz(np.r_[[B0[k] for k in AD], cam], 60)
        if en is None or c < en[1]: en = (x, c); print(dene, round(float(c), 2))
    x, c = coz(en[0]); q = dict(zip(AD, x[:nb].round(2).tolist())); print(q)
    for i, k in enumerate(KM): e = kalan(x, True)[k]; print(k, 'kamera', x[nb + i * 6:nb + i * 6 + 6].round(2).tolist(), 'sapma px ort', np.hypot(*e.T).mean().round(1), np.hypot(*e.T).round(0).astype(int).tolist())
    json.dump(dict(olcu=q, kamera={k: x[nb + i * 6:nb + i * 6 + 6].tolist() for i, k in enumerate(KM)}), open('veri/cami_olcu.json', 'w'))
