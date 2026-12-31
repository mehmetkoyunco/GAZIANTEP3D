# Copernicus 30 m yukseklik modelinden butun sehrin zeminini cikarir (binalarin etkisi temizlenir), golleri ve dereleri yatagina oturtur.
#   python 3_arazi.py <dem37.tif> <dem36.tif> <veri klasoru>
# Cikti: yuk5.i16 (5 m aralikli 4801x4801, 2 cm birim), ndsm.f32 (30 m, bina etkisi), su.json (su kiyilari ve yuzey yukseklikleri)
import sys, json, os, time
import numpy as np
import cv2
f37, f36, V = sys.argv[1:4]
A = json.load(open(os.path.join(os.path.dirname(os.path.abspath(sys.argv[0])), 'ayar.json')))
t0 = time.time()
LAT0, LON0 = 37.0664, 37.3833
p = np.radians(LAT0)
MLAT = 111132.92 - 559.82 * np.cos(2 * p) + 1.175 * np.cos(4 * p)
MLON = 111412.84 * np.cos(p) - 93.5 * np.cos(3 * p) + 0.118 * np.cos(5 * p)
R0, C0, C1 = 2820, 740, 1980            # 37.2167 kuzey kenar, sutun araligi
a = cv2.imread(f37, cv2.IMREAD_UNCHANGED)[R0:, C0:C1].copy()
b = cv2.imread(f36, cv2.IMREAD_UNCHANGED)[:260, C0:C1].copy()
dsm = np.vstack([a, b]).astype(np.float32)

k5 = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
acik = cv2.morphologyEx(cv2.GaussianBlur(dsm, (0, 0), .7), cv2.MORPH_OPEN, k5)
zemin = cv2.GaussianBlur(acik, (0, 0), 1.7)
ndsm = np.clip(cv2.GaussianBlur(dsm, (0, 0), .8) - cv2.GaussianBlur(acik, (0, 0), 1.0), 0, 60)


def ornek(g, X, Z, yontem=cv2.INTER_CUBIC):
    r = (38 - (LAT0 - Z / MLAT)) * 3600 - R0
    c = ((LON0 + X / MLON) - 37) * 3600 - C0
    return cv2.remap(g, c.astype(np.float32), r.astype(np.float32), yontem, borderMode=cv2.BORDER_REPLICATE)


UX, UZ, UB, H = A['UZAK_X'], A['UZAK_Z'], A['UZAK_BOY'], A['HUCRE']
n = UB // H + 1
Y = np.zeros((n, n), '<i2')
xs = UX + np.arange(n, dtype=np.float32) * H
for j in range(0, n, 400):               # serit serit: bellek az kullanilsin
    u, v = max(0, j - 16), min(n, j + 416)
    X, Z = np.meshgrid(xs, UZ + np.arange(u, v, dtype=np.float32) * H)
    y = ornek(zemin, X, Z)
    if Z[0, 0] < 200 and Z[-1, 0] > -200:  # Kale tepesi: ham veri korunur, 30 m karelerin yumusattigi yamac diklestirilir
        d = np.hypot(X - 12, Z - 2); w = np.clip((150 - d) / 50, 0, 1); w = w * w * (3 - 2 * w)
        y = y * (1 - w) + cv2.GaussianBlur(ornek(dsm, X, Z), (0, 0), 1.2) * w
    y = (cv2.GaussianBlur(y, (0, 0), 1.6) - A['TABAN']) * 50
    k = min(n, j + 400); Y[j:k] = np.round(y[j - u:k - u])

# ---------- su: havuz ve goller duz, dereler yatagi boyunca inen bir yuzey
oku = lambda ad, t: np.fromfile(f'{V}/{ad}', t)
dug, ref, bas, etk = oku('dugum.f32', '<f4').reshape(-1, 2), oku('yol_ref.i32', '<i4'), oku('yol_bas.i32', '<i4'), oku('yol_etiket.i32', '<i4')
et = json.load(open(f'{V}/etiket.json', encoding='utf-8'))
suT = np.array([t.get('natural') == 'water' or t.get('waterway') == 'riverbank' or t.get('landuse') == 'reservoir' for t in et])
hal = [ref[bas[w]:bas[w + 1]] for w in np.nonzero(suT[etk])[0]]
hal = [dug[h].astype(float) for h in hal if h[0] == h[-1] and len(h) > 3]
for I in json.load(open(f'{V}/iliski.json', encoding='utf-8')):   # iliskiyle cizilmis dereler: yalniz dis kiyi
    if I['t'].get('natural') != 'water': continue
    par = [list(ref[bas[w]:bas[w + 1]]) for w, rol in I['m'] if rol != 'inner']
    while par:
        h = par.pop(); d = True
        while d and h[0] != h[-1]:
            d = False
            for q in par:
                if q[0] == h[-1]: h = h + q[1:]
                elif q[-1] == h[-1]: h = h + q[::-1][1:]
                else: continue
                par.remove(q); d = True; break
        if h[0] == h[-1] and len(h) > 3: hal.append(dug[h].astype(float))
SU = []
for h in hal:
    h = h[:-1]; x, z = h.T
    if x.min() < UX + 40 or z.min() < UZ + 40 or x.max() > UX + UB - 40 or z.max() > UZ + UB - 40: continue
    S = abs((x * np.roll(z, -1) - np.roll(x, -1) * z).sum()) / 2; C = np.hypot(x - np.roll(x, -1), z - np.roll(z, -1)).sum()
    if S < 100: continue
    P = 12; i0, i1 = int((x.min() - UX) // H) - P, int((x.max() - UX) // H) + P + 2; j0, j1 = int((z.min() - UZ) // H) - P, int((z.max() - UZ) // H) + P + 2
    i0, j0, i1, j1 = max(i0, 0), max(j0, 0), min(i1, n), min(j1, n)
    y = Y[j0:j1, i0:i1].astype(np.float32) / 50
    M = np.zeros(((j1 - j0) * 4, (i1 - i0) * 4), np.uint8)       # 1.25 m karede su
    cv2.fillPoly(M, [np.round(((h - (UX + i0 * H, UZ + j0 * H)) / H * 4 + 1.5) * 16).astype(np.int32)], 1, cv2.LINE_8, 4)
    f = cv2.GaussianBlur(cv2.resize(M.astype(np.float32), (i1 - i0, j1 - j0), interpolation=cv2.INTER_AREA), (0, 0), .7)
    gol = S / C > 6                                              # genis su: duz yuzey
    kiyi = cv2.remap(y, ((x - UX) / H - i0).astype(np.float32), ((z - UZ) / H - j0).astype(np.float32), cv2.INTER_LINEAR).ravel()
    W = np.full_like(y, np.percentile(kiyi, 12) - .25) if gol else cv2.GaussianBlur(cv2.erode(y, np.ones((5, 5))), (0, 0), 6) - .55
    dip = W - 1.3
    k = np.clip(f * 2.2, 0, 1); y2 = np.minimum(y, y * (1 - k) + dip * k)
    if gol: y2 = np.where(f < .02, np.maximum(y2, np.minimum(W + .12, y2 + 3)), y2)  # kiyi suyun altinda kalmasin
    Y[j0:j1, i0:i1] = np.round(y2 * 50)
    ys = cv2.remap(W, ((x - UX) / H - i0).astype(np.float32), ((z - UZ) / H - j0).astype(np.float32), cv2.INTER_LINEAR).ravel()
    SU.append([int(gol), [round(float(v), 2) for v in h.ravel()], [round(float(v), 2) for v in ys]])
json.dump(SU, open(f'{V}/su.json', 'w'))
Y.tofile(f'{V}/yuk5.i16')
q = UB // 30 + 1
X, Z = np.meshgrid(UX + np.arange(q) * 30., UZ + np.arange(q) * 30.)
nd = ornek(ndsm, X, Z, cv2.INTER_LINEAR)
nd.astype('<f4').tofile(f'{V}/ndsm.f32')
print(f'{time.time()-t0:.0f} sn: zemin {Y.shape} {Y.min()/50+A["TABAN"]:.0f}..{Y.max()/50+A["TABAN"]:.0f} m, su {len(SU)} (gol {sum(s[0] for s in SU)})')
if os.path.exists(f'{V}/yakin_yuk.f32'):   # onceki asamanin kale cevresiyle karsilastir
    e = np.fromfile(f'{V}/yakin_yuk.f32', '<f4').reshape(513, 513); y = Y[2192:2705, 2348:2861] / 50
    f = np.abs(y - e); print(f'onceki yakin bolgeyle fark: ort {f.mean()*100:.2f} cm, en cok {f.max():.2f} m; kale cevresinde en cok {f[230:310, 260:320].max()*100:.1f} cm')
