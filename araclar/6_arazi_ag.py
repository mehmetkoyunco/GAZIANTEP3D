# Uzak arazi agi: butun sehir 60 m aralikla, 480 m'lik parca basina ayri noktalarla (oyun, ayrintisi yuklenen parcayi buradan gizler).
# Kale'nin parcasi 5 m aralikli; hoyuk ve surlar ayri modeldir (8_kale.py), yeri burada bos birakilir.
#   python 6_arazi_ag.py <veri> <oyun/veri>
import sys, json, os
import numpy as np
V, O = sys.argv[1:3]
A = json.load(open(os.path.join(os.path.dirname(os.path.abspath(sys.argv[0])), 'ayar.json')))
UX, UZ, UB, P = A['UZAK_X'], A['UZAK_Z'], A['UZAK_BOY'], A['PARCA']; PN = UB // P
Y5 = np.fromfile(f'{V}/yuk5.i16', '<i2').reshape(UB // 5 + 1, -1)
Y5[::12, ::12].astype('<f4').__truediv__(50).astype('<f4').tofile(f'{O}/yuk_uzak.bin')
L, B, o = [], [], 0


def parca(i, j, h):   # h: nokta araligi (m)
    n = P // h; a = h // 5; k = np.arange(-1, n + 2)
    y = Y5[np.ix_((j * 96 + k * a).clip(0, Y5.shape[0] - 1), (i * 96 + k * a).clip(0, Y5.shape[1] - 1))].astype(np.float32) / 50
    N = np.dstack([y[1:-1, :-2] - y[1:-1, 2:], np.full((n + 1, n + 1), 2. * h), y[:-2, 1:-1] - y[2:, 1:-1]]); N /= np.linalg.norm(N, axis=2, keepdims=True)
    zz, xx = np.mgrid[0:n + 1, 0:n + 1]; p = np.dstack([UX + i * P + xx * h, y[1:-1, 1:-1], UZ + j * P + zz * h]).reshape(-1, 3); q = N.reshape(-1, 3)
    b, c = np.mgrid[0:n, 0:n]; a0 = b * (n + 1) + c; t = np.stack([a0, a0 + 1, a0 + n + 1, a0 + 1, a0 + n + 2, a0 + n + 1], -1).reshape(-1, 3)
    # kenar etegi: komsu parcanin farkli ayrintisiyla arada bosluk gorunmesin
    r = np.arange(n + 1); e = np.concatenate([r, r * (n + 1) + n, (n * (n + 1) + r)[::-1], (r * (n + 1))[::-1]]); alt = p[e] - [0, 14, 0]; m = len(p); T = [t]
    for s in range(4):
        u = np.arange(n) + s * (n + 1); T.append(np.stack([e[u], m + u, e[u + 1], e[u + 1], m + u, m + u + 1], -1).reshape(-1, 3))
    return np.concatenate([p, alt]), np.concatenate([q, q[e]]), np.concatenate(T)


def kaleli(p, q, t):  # kalenin alti kesilir, kesik kareler 8_kale.py'nin yuzeyiyle tamamlanir
    J = json.load(open(f'{O}/kale.json')); D = open(f'{O}/kale.bin', 'rb').read(); al = lambda a, d: np.frombuffer(D[J['yer'][a][0]:sum(J['yer'][a])], d).reshape(-1, 3)
    k = np.ones(len(t), bool); d = np.array(J['delik']) + 12 * 96; k[d * 2] = k[d * 2 + 1] = False
    return np.concatenate([p, al('halka_p', '<f4')]), np.concatenate([q, al('halka_n', '<f4')]), np.concatenate([t[k], al('halka_t', '<i4') + len(p)])


for pj in range(0, PN, 5):
    for pi in range(0, PN, 5):
        Ps, Ns, Us, Ts, n0 = [], [], [], [], 0
        for j in range(pj, pj + 5):
            for i in range(pi, pi + 5):
                p, q, t = kaleli(*parca(i, j, 5)) if (i, j) == (27, 25) else parca(i, j, 60); Ps.append(p); Ns.append(q); Us.append(np.tile([i, j], (len(p), 1))); Ts.append(t + n0); n0 += len(p)
        p, q, u, t = map(np.concatenate, (Ps, Ns, Us, Ts)); L.append([o, len(p), t.size])
        for a, d in ((p, '<f4'), (q, '<f4'), (u, '<f4'), (t, '<i4')): b = a.astype(d).tobytes(); B.append(b); o += len(b)
# sehrin disi: kenar yukseklikleri 14 km daha disari uzatilir, haritanin sinirinda dunya bitmesin
E = Y5[::12, ::12].astype(np.float32) / 50; m = len(E); yum = lambda v: np.convolve(np.pad(v, 20, 'edge'), np.ones(41) / 41, 'valid'); R = np.array([0, 150, 500, 1400, 4000, 14000.])
ku = np.arange(m) * 60.; Ps, Ts, n0 = [], [], 0
for v, yer in ((E[0], lambda a, r: (UX + a, UZ - r)), (E[:, -1], lambda a, r: (UX + UB + r, UZ + a)), (E[-1][::-1], lambda a, r: (UX + UB - a, UZ + UB + r)), (E[:, 0][::-1], lambda a, r: (UX - r, UZ + UB - a))):
    # koseler: iki uctaki ek sutunlar disari dogru yelpaze gibi acilir, komsu kenarinkiyle kosegende bulusur
    a = np.concatenate([ku[:1], ku, ku[-1:]]); w = yum(v); y0, y1 = np.concatenate([v[:1], v, v[-1:]]), np.concatenate([w[:1], w, w[-1:]]); p = np.zeros((len(R), m + 2, 3), np.float32)
    for q, r in enumerate(R):
        aa = a.copy(); aa[0] -= r; aa[-1] += r; t = min(1, r / 1400); x, z = yer(aa, r); p[q, :, 0], p[q, :, 1], p[q, :, 2] = x, y0 * (1 - t) + y1 * t, z
    b, c = np.mgrid[0:len(R) - 1, 0:m + 1]; k = b * (m + 2) + c; Ts.append(np.stack([k, k + m + 2, k + 1, k + 1, k + m + 2, k + m + 3], -1).reshape(-1, 3) + n0); Ps.append(p.reshape(-1, 3)); n0 += p[..., 0].size
p, t = np.concatenate(Ps), np.concatenate(Ts); c = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]); assert (c[:, 1] <= 0).all()
L.append([o, len(p), t.size])
for a, d in ((p, '<f4'), (np.tile([0, 1, 0], (len(p), 1)), '<f4'), (np.full((len(p), 2), 63), '<f4'), (t, '<i4')): b = a.astype(d).tobytes(); B.append(b); o += len(b)
# yon denetimi: ustler yukari, etekler disari baksin (Godot: saat yonu on yuz)
p, q, t = parca(3, 3, 60); c = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]); m = p[t].mean(1) - p.mean(0); ust = 128
print('ust yuz yukari', bool((c[:ust, 1] < 0).all()), '| etek disari', bool(((c[ust:, [0, 2]] * m[ust:][:, [0, 2]]).sum(1) < 0).all()))
open(f'{O}/arazi.bin', 'wb').write(b''.join(B)); json.dump(L, open(f'{O}/arazi.json', 'w'))
print('uzak arazi', len(L), 'yama', sum(l[1] for l in L), 'nokta', sum(l[2] for l in L) // 3, 'ucgen', f'{o/1e6:.1f} MB')
