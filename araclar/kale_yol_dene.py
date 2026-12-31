# Kale yolunu oyunu acmadan dener: 8_kale.py'nin yazdigi yol ve ic gezinti cizgisi carpisma cizgilerine
# ne kadar yaklasiyor, zemin yuksekligi yolda sicriyor mu?  kullanim: kale_yol_dene.py oyun/veri
import json, sys
import numpy as np
V = sys.argv[1]; J = json.load(open(f'{V}/kale.json', encoding='utf-8')); H = open(f'{V}/kale.bin', 'rb').read(); n, bas, ad = J['n'], J['bas'], J['adim']
al = lambda a, t: np.frombuffer(H, t, J['yer'][a][1] // np.dtype(t).itemsize, J['yer'][a][0])
ALT, UST = al('alt', '<i2')[:n * n].reshape(n, n) / 100, al('ust', '<i2')[:n * n].reshape(n, n) / 100; C = al('carp', '<f4').reshape(-1, 6); YOK = UST.min()
def ara(A, x, z, yok=None):
    fx, fz = (x - bas) / ad, (z - bas) / ad; i, j = int(fx), int(fz); fx -= i; fz -= j; q = A[j:j + 2, i:i + 2]
    if yok is not None: q = np.where(q > YOK + 1, q, yok)
    return q[0, 0] * (1 - fx) * (1 - fz) + q[0, 1] * fx * (1 - fz) + q[1, 0] * (1 - fx) * fz + q[1, 1] * fx * fz
def yuzey(x, z, y): u = UST[int(round((z - bas) / ad)), int(round((x - bas) / ad))]; return ara(UST, x, z, u) if u > YOK + 1 and y > u - 1 else ara(ALT, x, z)
Y = [tuple(p[:2]) for p in J['yol']] + [tuple(p[:2]) for p in J['ic']]; y = J['yol'][0][2]; kotu = []; enk, ens, top = 9, 0, 0.
for k, (a, b) in enumerate(zip(Y, Y[1:])):
    a, b = np.array(a), np.array(b); L = np.hypot(*(b - a)); m = max(2, int(L / .2)); dk = 9; ks = None
    for t in np.linspace(0, 1, m):
        p = a + (b - a) * t; e = yuzey(*p, y); ens = max(ens, abs(e - y)) if top else ens
        if top and abs(e - y) > .42: kotu.append(('basamak', k, p.round(2).tolist(), round(float(y), 2), round(float(e), 2)))
        y = e; top += L / m; d = C[:, 2:4] - C[:, :2]; u = np.clip(((p - C[:, :2]) * d).sum(1) / np.maximum((d * d).sum(1), 1e-9), 0, 1); s = np.hypot(*(p - C[:, :2] - d * u[:, None]).T); s[(C[:, 5] < y + .3) | (C[:, 4] > y + .5)] = 99; i = s.argmin()
        if s[i] < dk: dk, ks = float(s[i]), (p.round(2).tolist(), round(float(y), 2), C[i].round(2).tolist())
    enk = min(enk, dk)
    if dk < .75: kotu.append(('dar', k, round(dk, 2), *ks))
print(f'yol {top:.0f} m, {len(Y)} nokta, en dar aralik {enk:.2f} m, en buyuk yukseklik adimi {ens:.2f} m, sorun {len(kotu)}'); [print('  ', q) for q in kotu[:24]]; sys.exit(bool(kotu))
