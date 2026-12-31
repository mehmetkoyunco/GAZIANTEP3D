# Hanlar ve carsi: ham aglar (17_han.py) + isik (18_han_isik.mjs) -> oyun/veri/han.bin, han.json
#   python -I -X utf8 araclar/19_han_yaz.py <veri> <oyun/veri>
import sys, json, time; sys.path.insert(0, 'araclar')
import numpy as np
from han_esya import KAL, kalip_yap
V, O = sys.argv[1:3]; t0 = time.time(); KARE = 32.; d = dict(np.load(f'{V}/han_ham.npz')); J = json.load(open(f'{V}/han_ham.json')); S = np.fromfile(f'{V}/han_isik.u8', np.uint8).reshape(-1, 4); assert len(S) == int(d['ornek']) or len(S) == len(np.fromfile(f'{V}/han_isik.u8', np.uint8)) // 4
B, yer, o = [], {}, [0]
def yaz(ad, a, t):
    b = np.ascontiguousarray(a, t).tobytes(); yer[ad] = [o[0], len(b)]; b += b'\0' * (-len(b) % 4); B.append(b); o[0] += len(b)
def kare(P, T): g = P[T].mean(1); return np.floor(g[:, [0, 2]] / KARE).astype(int)
T = [d[f'T{i}'] for i in range(6)]; Y = [d[f'Y{i}'] for i in range(6)]; C = [d[f'C{i}'] for i in range(5)]; Z = d['Z5']; lT, lY = S[d['izT']], S[d['izY']]
def doldur(A, L, ad):
    """tasin icinde kalan noktalarin isigi: ucgen komsularinin ortalamasi, adim adim iceri dogru"""
    P, T_ = A[0], A[5]; an = np.round(np.column_stack([P * 50, A[1] * 4])).astype(np.int64); _, ix, t = np.unique(an, axis=0, return_index=True, return_inverse=True); t = t.ravel(); kt = (L[ix, 3] == 1) & (L[ix, 0] == 0); v = L[ix].astype(float); v[kt] = 0; n0 = kt.sum(); E = t[np.concatenate([T_[:, [0, 1]], T_[:, [1, 2]], T_[:, [2, 0]]])]; E = np.concatenate([E, E[:, ::-1]])
    for _ in range(24):
        m = kt[E[:, 0]] & ~kt[E[:, 1]]
        if not m.any(): break
        s_ = np.zeros_like(v); c = np.zeros(len(v)); np.add.at(s_, E[m, 0], v[E[m, 1]]); np.add.at(c, E[m, 0], 1); q = c > 0; v[q] = s_[q] / c[q, None]; kt = kt & ~q
    print(f'{ad}: icte kalan {n0} nokta, doldurulamayan {kt.sum()} / {len(v)}'); v[kt] = [40, 8, 8, 0]; return np.round(v[t]).astype(np.uint8)
lT, lY = doldur(T, lT, 'ana'), doldur(Y, lY, 'ince'); kZ = kare(T[0], Z); kT = kZ[d['ebe']]; kY = kare(Y[0], Y[5]); kC = kare(C[0], C[4]); KR = sorted({tuple(k) for a in (kZ, kY, kC) for k in np.unique(a, axis=0).tolist()}); kareler = []; ns = 0
def ag(ad, A, isik, tr, lod=None):
    global ns
    u, ters = np.unique(np.concatenate([tr.ravel(), lod.ravel()]) if lod is not None else tr.ravel(), return_inverse=True); ters = ters.ravel(); m = tr.size; yaz(ad + '_p', A[0][u], '<f4'); yaz(ad + '_n', A[1][u], '<f4'); yaz(ad + '_u', A[2][u], '<f4'); yaz(ad + '_c', A[3][u], 'u1'); ns += len(u)
    if len(A) == 6: yaz(ad + '_k', A[4][u], 'u1'); yaz(ad + '_i', isik[u], 'u1')
    yaz(ad + '_t', ters[:m], '<i4')
    if lod is not None: yaz(ad + '_l', ters[m:], '<i4')
for i, k in enumerate(KR):
    e = []
    q = (kT == k).all(1)
    if q.any(): ag(f'T{i}', T, lT, T[5][q], Z[(kZ == k).all(1)]); e.append('T')
    q = (kY == k).all(1)
    if q.any(): ag(f'Y{i}', Y, lY, Y[5][q]); e.append('Y')
    q = (kC == k).all(1)
    if q.any(): ag(f'C{i}', C, None, C[4][q]); e.append('C')
    kareler.append([int(k[0]), int(k[1]), ''.join(e)])
# esyalar: kalip aglari ve dizim (kalip basina: 12 sayi donusum, 4 renk, 4 isik)
R = kalip_yap(); ad = J['ad']; mi, mt, mc = d['mi'], d['mt'], d['mc']; n = len(mi); a0 = int(d['izM']); ust, yan = S[a0:a0 + n].astype(float), S[a0 + n:a0 + 2 * n].astype(float); q = (ust[:, 3] == 1) & (ust[:, 0] == 0); w = (yan[:, 3] == 1) & (yan[:, 0] == 0); ust[q & ~w] = yan[q & ~w]; yan[w & ~q] = ust[w & ~q] * .8; ust[q & w] = yan[q & w] = [60, 20, 20, 0]; isik = ust + np.minimum(yan, 254.) / 255.; kal = {}
tm = np.column_stack([mt[:, 0], mt[:, 3], mt[:, 6], mt[:, 9], mt[:, 1], mt[:, 4], mt[:, 7], mt[:, 10], mt[:, 2], mt[:, 5], mt[:, 8], mt[:, 11], mc, np.ones(n), isik]).astype('<f4') if n else np.zeros((0, 20), '<f4')
for i, a in enumerate(ad):
    for q in (0, 1): P, N, U, Cc, K, I = R[a][q]; m = f'E{i}_{q}'; yaz(m + '_p', P, '<f4'); yaz(m + '_n', N, '<f4'); yaz(m + '_u', U, '<f4'); yaz(m + '_c', Cc, 'u1'); yaz(m + '_k', K, 'u1'); yaz(m + '_t', I, '<i4')
    q = tm[mi == i]; yaz(f'E{i}_m', q, '<f4'); kal[a] = [i, KAL[a]['yakin'], KAL[a]['uzak'], bool(KAL[a]['golge']), len(q)]
# nereden ne gorunur: goz karesi basina gorunen esya hucreleri, ardindan insanlar (komsu karelerle birlestirilir: gecerken esya birden belirmesin)
Q = open(f'{V}/han_hedef.bin', 'rb').read(); qb = int(np.frombuffer(Q, '<i4', 1)[0]); QH = json.loads(Q[4:4 + qb]); nh, nk, ne = QH['hucre'], QH['kisi'], sum(k[2] * k[3] for k in QH['kare']); hi = np.frombuffer(Q, '<i4', QH['mal'], 4 + qb); hm = np.frombuffer(Q, '<f4', nh * 5, 4 + qb + QH['mal'] * 4).reshape(nh, 5); assert QH['ad'] == ad and QH['mal'] == n, 'han_hedef baska kosudan'
for i, a in enumerate(ad): h = hi[mi == i]; b = np.nonzero(np.r_[True, h[1:] != h[:-1]])[0] if len(h) else np.zeros(0, int); yaz(f'E{i}_h', np.column_stack([h[b], b, np.diff(np.r_[b, len(h)])]), '<i4')
gb = np.fromfile(f'{V}/han_gor.bin', 'u1'); rb = (nh + nk + 7) >> 3; assert len(gb) == ne * (1 + rb), 'han_gor.bin eski'; gv, gd = gb[:ne] > 0, np.unpackbits(gb[ne:].reshape(ne, rb), axis=1)[:, :nh + nk].astype(bool); kareo, o_, L_, B_ = [], 0, [], [0]
for x0, z0, w_, h_ in QH['kare']:
    s = slice(o_, o_ + w_ * h_); g = gd[s].reshape(h_, w_, -1); p = np.pad(g, ((1, 1), (1, 1), (0, 0))); gd[s] = np.any([p[1 + j:h_ + 1 + j, 1 + i:w_ + 1 + i] for i in (-1, 0, 1) for j in (-1, 0, 1)], 0).reshape(w_ * h_, -1); kareo.append([x0, z0, w_, h_, o_]); o_ += w_ * h_
for e in range(ne): q = np.nonzero(gd[e])[0] if gv[e] else [-1]; L_.append(np.asarray(q, np.int32)); B_.append(B_[-1] + len(q))
yaz('gor_l', np.concatenate(L_), '<i4'); yaz('gor_b', B_, '<i4'); yaz('hucre', np.column_stack([hm[:, :4]]), '<f4'); gor = dict(adim=5, kare=kareo, hucre=nh, kisi=nk); print(f'gorunurluk: {int(gv.sum())}/{ne} goz karesi, ortalama {np.mean([len(q) for q, v in zip(L_, gv) if v]):.0f} hedef')
# yerdeki isik haritasi (0.5 m): tasin icinde kalan ve maske disindaki noktalar komsularindan dolar
import cv2
mas = d['zmas']; H, W = mas.shape; Zg = np.zeros((H, W, 4), np.float32); ge = np.zeros((H, W), np.float32); a0 = int(d['izZ'])
for k in J['zemin']:
    g = mas[k['H0']:k['H0'] + k['H'], :k['W']] > 0; m = int(g.sum()); q = S[a0:a0 + m].astype(np.float32); a0 += m; Zg[k['H0']:k['H0'] + k['H'], :k['W']][g] = q; v = g.copy(); v[g] = ~((q[:, 3] == 1) & (q[:, 0] == 0)); ge[k['H0']:k['H0'] + k['H'], :k['W']] = v
assert a0 == len(S), (a0, len(S)); on, og = Zg * ge[..., None], ge.copy(); son, sg = cv2.GaussianBlur(on, (3, 3), .7), cv2.GaussianBlur(og, (3, 3), .7); Zs = np.where(og[..., None] > 0, son / np.maximum(sg, 1e-3)[..., None], 0.)
for kn in (3, 7, 15, 41): s1, s2 = cv2.blur(on, (kn, kn)), cv2.blur(og, (kn, kn)); q = (og == 0) & (s2 > .02); Zs[q] = (s1 / np.maximum(s2, 1e-3)[..., None])[q]; on = np.where(q[..., None], Zs, on); og = np.where(q, 1., og).astype(np.float32); on = on.astype(np.float32)
Zs[og == 0] = [200, 0, 0, 40]; yaz('zisik', np.round(Zs).clip(0, 255), 'u1'); yaz('zmaske', np.round(mas * 255), 'u1'); zk = J['zemin']
# en ustteki yuzeyin kotu (18_han_isik.mjs) ve semsiyeler: kar ile yagmur bunlarin altina girmez
ust = np.fromfile(f'{V}/han_ust.f32', '<f4').reshape(H, W).copy(); tw = 0
for r_ in mt[mi == ad.index('semsiye')].astype(float) if 'semsiye' in ad else ():
    P = R['semsiye'][0][0]; P = P[P[:, 1] > P[:, 1].max() - .85]; M_ = r_.reshape(4, 3); q = P @ M_[:3] + M_[3]; k = min(zk, key=lambda k: abs(k['lo'][0] + k['W'] * .25 - M_[3][0])); c = np.zeros((k['H'], k['W']), np.uint8)
    cv2.fillConvexPoly(c, cv2.convexHull(np.round((q[:, [0, 2]] - k['lo']) / .5 * 16 - 8).astype(np.int32)), 1, shift=4); s = ust[k['H0']:k['H0'] + k['H'], :k['W']]; s[c > 0] = np.maximum(s[c > 0], q[:, 1].min() + .1); tw += int(c.sum())
yaz('zust', ust, '<f2'); print(f'ustu acik mi: {W} x {H}, semsiye altinda {tw} kare')
zk = J['zemin']; zem = dict(W=W, H=H, yer=zk[0]['lo'], yer2=[zk[-1]['lo'][0], zk[-1]['lo'][1] - zk[-1]['H0'] * .5], ayir=-300. if len(zk) > 1 else -1e6)
yaz('lamba', d['L'], '<f4'); json.dump(dict(yer=yer, zemin=zem, kare=kareler, KARE=KARE, esya=kal, tavan=J['tavan'], ortulu=J['ortulu'], ort=J['ort'], gor=gor, kes=J['kes']), open(f'{O}/han.json', 'w')); open(f'{O}/han.bin', 'wb').write(b''.join(B)); print(f'{len(KR)} kare, {ns} nokta, ana {len(T[5])} / uzak {len(Z)}, ince {len(Y[5])}, cati {len(C[4])} ucgen, esya {n} ({len(ad)} cesit); {o[0] / 1e6:.1f} MB; {time.time() - t0:.1f} sn')
