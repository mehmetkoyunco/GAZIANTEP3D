# 17_han.py'nin ciktisi: isik hesabi icin ucgenler ve ornek noktalari (veri/han_isik.bin), oyuna yazilacak ham aglar (veri/han_ham.npz), sehre bildirilecekler (veri/han_alan.json)
import json, math
import numpy as np
from han_ag import OLCEK, KAT, SEFFAF, AMPUL, GECE, yonlu, ucgenle, HADLAR
from han_esya import kalip_yap
def bol(A, mk, tur=6):
    """kenari mk'den uzun ucgenleri kenar ortalarindan boler (ortak kenarlar ayni karari verir: catlak olmaz). mk: sayi ya da nokta basina. donus: ag, her ucgenin ilk ucgeni"""
    P, N, U, C, K, T = A; E_ = np.arange(len(T)); mk = np.full(len(P), mk, float) if np.ndim(mk) == 0 else np.asarray(mk, float)
    for _ in range(tur):
        E = np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]); uz = np.linalg.norm(P[E[:, 0]] - P[E[:, 1]], axis=1) > np.minimum(mk[E[:, 0]], mk[E[:, 1]])
        if not uz.any(): break
        Es = np.sort(E, 1); an = Es[:, 0].astype(np.int64) * len(P) + Es[:, 1]; u, ix, ters = np.unique(an[uz], return_index=True, return_inverse=True); e = Es[uz][ix]; no = np.full(len(E), -1); no[uz] = ters.ravel() + len(P); i, j = e[:, 0], e[:, 1]; n = N[i] + N[j]; n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
        P, N, U, C, K, mk = np.concatenate([P, (P[i] + P[j]) / 2]), np.concatenate([N, n]), np.concatenate([U, (U[i] + U[j]) / 2]), np.concatenate([C, ((C[i].astype(int) + C[j] + 1) // 2).astype(np.uint8)]), np.concatenate([K, K[i]]), np.concatenate([mk, np.minimum(mk[i], mk[j])]); m = len(T); a, b, c = T.T; ab, bc, ca = no[:m], no[m:2 * m], no[2 * m:]; s = (ab >= 0) * 1 + (bc >= 0) * 2 + (ca >= 0) * 4; L, B = [T[s == 0]], [E_[s == 0]]
        def ek(k, *u):
            q = s == k
            for w in u: L.append(np.stack([v[q] for v in w], 1)); B.append(E_[q])
        ek(1, (a, ab, c), (ab, b, c)); ek(2, (a, b, bc), (a, bc, c)); ek(4, (a, b, ca), (ca, b, c)); ek(3, (ab, b, bc), (a, ab, bc), (a, bc, c)); ek(5, (a, ab, ca), (ab, b, ca), (b, c, ca)); ek(6, (bc, c, ca), (a, b, bc), (a, bc, ca)); ek(7, (a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca)); T, E_ = np.concatenate(L), np.concatenate(B)
    return [P, N, U, C, K, T], E_
def ornekle(P, N, T, x=.05):
    """ayni yer ve yondeki noktalar bir kez hesaplanir; ornek noktasi ucgenlerin icine ve yuzeyin onune kaydirilir -> yer, yon, geri dizin"""
    G = P[T].mean(1); s = np.zeros_like(P); k = np.zeros(len(P))
    for i in range(3): v = G - P[T[:, i]]; np.add.at(s, T[:, i], v); np.add.at(k, T[:, i], 1)
    an = np.round(np.column_stack([P * 50, N * 8])).astype(np.int64); u, ters = np.unique(an, axis=0, return_inverse=True); ters = ters.ravel(); m = len(u); S = np.zeros((m, 3)); W = np.zeros(m); PP = np.zeros((m, 3)); NN = np.zeros((m, 3)); np.add.at(S, ters, s); np.add.at(W, ters, np.maximum(k, 1)); np.add.at(PP, ters, P); np.add.at(NN, ters, N); c = np.bincount(ters, minlength=m)[:, None]; PP /= c; NN /= np.linalg.norm(NN, axis=1, keepdims=True) + 1e-9; S /= W[:, None]; l = np.linalg.norm(S, axis=1, keepdims=True); return PP + S * np.minimum(1, x * 1.4 / (l + 1e-9)) + NN * .025, NN, ters
def cati_dizi(C):
    P, N, U, Cc, I, b = [], [], [], [], [], 0; C = C or [([(300., -60., 400.), (300.01, -60., 400.), (300., -60., 400.01)], np.array([0., 1., 0.]), [(0., 0.)] * 3, (1, 1, 1), 255)]      # yalniz duz cati varsa gorunmez bir ucgen
    for q, nn, uv, r, tur in C:
        q = np.array(q); w = np.cross(q[1] - q[0], q[2] - q[0]); s = [(0, i, i + 1) if w @ nn < 0 else (0, i + 1, i) for i in range(1, len(q) - 1)]; P.append(q); N.append(np.tile(nn, (len(q), 1))); U.append(uv); Cc.append(np.tile([*(np.array(r) * 255).clip(0, 255), tur], (len(q), 1))); I += [(a + b, c + b, e + b) for a, c, e in s]; b += len(q)
    return [np.concatenate(P).astype(np.float32), np.concatenate(N).astype(np.float32), np.concatenate(U).astype(np.float32), np.concatenate(Cc).astype(np.uint8), np.array(I, np.int32)]


def zemin_ornek(T0, ara=.5, lam=()):
    """yerdeki isik haritasinin noktalari: hanlarin cevresindeki zemin, ara m'de bir. iki kume (carsi, uzaktaki Bayazhan) tek resimde alt alta. donus: noktalar, resim bilgisi"""
    import cv2, han_ag; P = T0[0][T0[5]]; ny = T0[1][T0[5][:, 0], 1]; K, no, yuk = [], [], []; H0 = 0
    for m in (P[:, 0, 0] > -300, P[:, 0, 0] <= -300):
        if not m.any(): continue
        q = P[m]; nn = ny[m]; lo = np.floor(q[:, :, [0, 2]].min((0, 1)) - 9); hi = np.ceil(q[:, :, [0, 2]].max((0, 1)) + 9); W, H = np.ceil((hi - lo) / ara).astype(int); px = np.round((q[:, :, [0, 2]] - lo) / ara - .5).astype(np.int32); im = np.ones((H, W), np.uint8); cv2.polylines(im, list(px[abs(nn) < .5]), True, 0); u = cv2.distanceTransform(im, cv2.DIST_L2, 5) * ara; mas = np.clip(1.6 - u / 5., 0, 1); il = np.ones((H, W), np.uint8)
        for l in lam:
            a, b = int((l[0] - lo[0]) / ara), int((l[2] - lo[1]) / ara)
            if 0 <= a < W and 0 <= b < H: il[b, a] = 0
        if not il.all(): mas = np.maximum(mas, np.clip(2.3 - cv2.distanceTransform(il, cv2.DIST_L2, 5) * ara / 5., 0, 1))          # fenerlerin aydinlattigi yer
        X, Z = np.meshgrid(lo[0] + (np.arange(W) + .5) * ara, lo[1] + (np.arange(H) + .5) * ara); y = np.zeros((H, W)); b = 40
        for i in range(0, H, b):
            for j in range(0, W, b): y[i:i + b, j:j + b] = han_ag.yer(X[i:i + b, j:j + b], Z[i:i + b, j:j + b])
        ta = np.full((H, W), -1e6, np.float32); f = np.nonzero(nn > .85)[0]; ym = q[f, :, 1].mean(1); c = np.clip(px[f].mean(1).astype(int), 0, [W - 1, H - 1]); fk = ym - y[c[:, 1], c[:, 0]]; f, ym = f[(fk > -.6) & (fk < .42)], ym[(fk > -.6) & (fk < .42)]     # hanin kendi dosemesi: arazinin ustunde
        for i in np.argsort(ym): cv2.fillConvexPoly(ta, px[f[i]], float(ym[i]))
        y = np.maximum(y, ta) + .10; g = mas > 0; no.append(np.column_stack([X[g], y[g], Z[g]])); K.append(dict(lo=[float(v) for v in lo], W=int(W), H=int(H), mas=mas, g=g, H0=H0)); H0 += int(H)
    return np.concatenate(no).astype(np.float32), K


def ham_yaz(V, G, alan, KAL, osm, bs, ort):
    json.dump(alan, open(f'{V}/han_alan.json', 'w', encoding='utf8'), ensure_ascii=False)
    T0 = G.T.dizi(); T, ebe = bol(T0, 1.6); Y = G.Y.dizi() if G.Y.n else None; C = cati_dizi(G.C); hu = lambda m: (int(m[1][9] // 4), int(m[1][11] // 4)); M = sorted(G.M, key=lambda m: (m[0], hu(m))); ad = sorted({m[0] for m in M}); mi = np.array([ad.index(m[0]) for m in M], np.int32); mt = np.array([m[1] for m in M], np.float32).reshape(-1, 12); mc = np.array([m[2] for m in M], np.float32).reshape(-1, 3)
    # ornekler: T, Y, esyalar (biri yukari, biri sokaga bakan)
    So, Sn, iz = [], [], {}; n = 0
    for k, A, x in (('T', T, .05), ('Y', Y, .02)): p, q, t = ornekle(A[0].astype(float), A[1].astype(float), A[5], x); iz[k] = t + n; So.append(p); Sn.append(q); n += len(p)
    Z = mt[:, 6:9] / (np.linalg.norm(mt[:, 6:9], axis=1, keepdims=True) + 1e-9); Yy = mt[:, 3:6] / (np.linalg.norm(mt[:, 3:6], axis=1, keepdims=True) + 1e-9); yb = np.array([KAL[a].get('orta', .15) for a in ad])[mi][:, None]; c = mt[:, 9:12] + Yy * yb + Z * .08; iz['M'] = n; So += [c, c]; Sn += [np.tile([0., 1, 0], (len(c), 1)), Z]; iz['Z'] = n + 2 * len(c); zp, zk = zemin_ornek(T0, lam=G.L); So.append(zp); Sn.append(np.tile([0., 1, 0], (len(zp), 1)))
    So, Sn = np.concatenate(So).astype(np.float32), np.concatenate(Sn).astype(np.float32)
    # dosemenin butunuyle orttugu arazi ucgenleri: oyun cizmez (oyun/dunya.gd)
    import kale_ag; kes = {}; UX, UZ = -13200, -12300; or_ = [(u, w) for u in np.linspace(.015, .97, 9) for w in np.linspace(.015, .97, 9) if u + w < .986]
    for x0, z0, x1, z1 in G.KUT:
        X, Z = np.meshgrid(np.arange(x0 // 5 * 5, x1, 5), np.arange(z0 // 5 * 5, z1, 5)); X, Z = X.ravel().astype(float), Z.ravel().astype(float)
        for t in (0, 1):
            o = np.array(or_) if t == 0 else 1 - np.array(or_); px, pz = X[:, None] + o[:, 0] * 5, Z[:, None] + o[:, 1] * 5; ok = np.zeros(len(X), bool)
            for P_, de in G.ZP:
                a, b = P_.min(0) - 5, P_.max(0) + 5; q = np.nonzero((X > a[0]) & (X < b[0]) & (Z > a[1]) & (Z < b[1]))[0]
                if not len(q): continue
                m = kale_ag.icinde(P_, px[q], pz[q])
                for d_ in de: m &= ~kale_ag.icinde(d_, px[q], pz[q])
                ok[q] |= m.all(1)                              # tek bir dosemenin tam icinde: iki dosemenin araligindan bosluk gorunmesin
            for i in np.nonzero(ok)[0]: gx, gz = int(X[i] - UX) // 5, int(Z[i] - UZ) // 5; kes.setdefault(f'{gx // 96}_{gz // 96}', []).append(((gz % 96) * 96 + gx % 96) * 2 + t)
    print('doseme altinda kalan arazi ucgeni:', {k: len(v) for k, v in kes.items()})
    # nereden ne gorunur (18_han_isik.mjs 'gor'): 4 m'lik esya hucreleri ve sabit insanlar; goz 5 m'lik karelerde
    import han_ag; hn = {k: i for i, k in enumerate(sorted({hu(m) for m in M}))}; hi = np.array([hn[hu(m)] for m in M], np.int32); hm = np.zeros((len(hn), 5), np.float32)
    for i in range(len(hn)): p = mt[hi == i, 9:12]; o = (p.min(0) + p.max(0)) / 2; hm[i, :3] = o; hm[i, 3] = np.hypot(*(p - o)[:, [0, 2]].T).max() + .6; hm[i, 4] = max(KAL[ad[q]]['uzak'] for q in set(mi[hi == i].tolist()))
    KU = [(int(x0 // 5) * 5, int(z0 // 5) * 5, int(-(-x1 // 5) - x0 // 5), int(-(-z1 // 5) - z0 // 5)) for x0, z0, x1, z1 in G.KUT]; yk5 = np.concatenate([np.asarray(han_ag.yer(*np.meshgrid(x0 + 5. * np.arange(w + 1), z0 + 5. * np.arange(h + 1))), np.float32).ravel() for x0, z0, w, h in KU]).astype(np.float32); kp = np.array([(q[0], q[1] + (1.05 if q[5] in ('cekic', 'otur', 'otur_cay') else 1.45), q[2]) for q in getattr(G, 'K', [])], np.float32).reshape(-1, 3)
    bas = json.dumps(dict(mal=len(M), hucre=len(hn), kisi=len(kp), izM=int(iz['M']), kare=KU, ad=ad)).encode(); bas += b' ' * (-len(bas) % 4); open(f'{V}/han_hedef.bin', 'wb').write(np.int32(len(bas)).tobytes() + bas + hi.tobytes() + hm.tobytes() + kp.tobytes() + yk5.tobytes())
    # engeller: duvarlar (bolunmemis), catilar, cevredeki binalar (haritadan, kutu)
    tp = T0[0][T0[5]]; isr = np.round(T0[4][T0[5][:, 0], 3]).astype(int); kat = T0[4][T0[5][:, 0], 0]; ren = T0[3][T0[5][:, 0], :3].mean(1) / 255 * 1.25; YAN = np.array([.12 if i == 3 else .30 if i in (5, 6, 7, 8, 10, 11) else .45 if i == 255 else .55 for i in range(256)]); yan = np.clip(YAN[kat] * ren, .04, .75); tur = np.where((isr == round(SEFFAF * 255)) | (isr == 7), 1, 0); on = T0[1][T0[5][:, 0]]
    cp = C[0][C[4]]; EP, EN, EY, ET = [tp, cp], [on, C[1][C[4][:, 0]]], [yan, np.full(len(cp), .30)], [tur, np.zeros(len(cp), int)]; kutu = np.concatenate([tp.reshape(-1, 3), cp.reshape(-1, 3)]); etk = np.fromfile(f'{V}/yol_etiket.i32', '<i4'); et = json.load(open(f'{V}/etiket.json', encoding='utf8')); bina = np.array(['building' in e and e['building'] != 'no' for e in et])[etk]; D = np.fromfile(f'{V}/dugum.f32', '<f4').reshape(-1, 2); rf = np.fromfile(f'{V}/yol_ref.i32', '<i4'); ilk = D[rf[np.minimum(bs[:-1], len(rf) - 1)]]
    hc = np.unique(np.floor(kutu[:, [0, 2]] / 30).astype(int), axis=0); sil = set(alan['sil']); ky = {(a + i, b + j) for a, b in hc.tolist() for i in (-1, 0, 1) for j in (-1, 0, 1)}; aday = np.nonzero(bina)[0]; aday = [i for i in aday if i not in sil and tuple(np.floor(ilk[i] / 30).astype(int).tolist()) in ky]; q = []; import han_ag
    for i in aday:
        r = yonlu(osm(i)); kt = et[etk[i]].get('building:levels', ''); h = 3.1 * float(kt) + 1 if kt.replace('.', '').isdigit() else 8.5; y = float(han_ag.yer(*np.mean(r, 0)))
        for a, b in zip(r, r[1:] + r[:1]): q += [[(a[0], y - 6, a[1]), (b[0], y - 6, b[1]), (b[0], y + h, b[1])], [(a[0], y - 6, a[1]), (b[0], y + h, b[1]), (a[0], y + h, a[1])]]
        q += [[(r[k][0], y + h, r[k][1]) for k in t] for t in ucgenle(r)]
    if q: q = np.array(q, np.float32); w = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]); w /= np.linalg.norm(w, axis=1, keepdims=True) + 1e-9; w = np.where((abs(w[:, 1:2]) > .5) & (w[:, 1:2] < 0), -w, w); EP.append(q); EN.append(w); EY.append(np.full(len(q), .45)); ET.append(np.zeros(len(q), int))
    # yer: genis kareler halinde arazi (yanlardan isik kacmasin)
    zz = []
    for a, b in ky:
        x = a * 30 + np.arange(0, 31, 5.); z = b * 30 + np.arange(0, 31, 5.)
        try: g = han_ag.yer(*np.meshgrid(x, z))
        except StopIteration: continue
        X, Z_ = np.meshgrid(x, z); p = np.stack([X, g - .03, Z_], -1)
        for i in range(6):
            for j in range(6): zz += [[p[i, j], p[i, j + 1], p[i + 1, j]], [p[i, j + 1], p[i + 1, j + 1], p[i + 1, j]]]
    zz = np.array(zz, np.float32); EP.append(zz); EN.append(np.tile([0, 1., 0], (len(zz), 1))); EY.append(np.full(len(zz), .28)); ET.append(np.zeros(len(zz), int))
    EP, EN, EY, ET = np.concatenate(EP).astype(np.float32), np.concatenate(EN).astype(np.float32), np.concatenate(EY).astype(np.float32), np.concatenate(ET).astype(np.uint8); L = np.array(G.L, np.float32).reshape(-1, 5); bas = json.dumps(dict(ucgen=len(EP), ornek=len(So), lamba=len(L))).encode(); bas += b' ' * (-len(bas) % 4)
    open(f'{V}/han_isik.bin', 'wb').write(np.int32(len(bas)).tobytes() + bas + EP.tobytes() + EN.tobytes() + EY.tobytes() + So.tobytes() + Sn.tobytes() + L.tobytes() + ET.tobytes())
    d = {f'T{i}': a for i, a in enumerate(T)}; d['Z5'] = T0[5]; d.update({f'Y{i}': a for i, a in enumerate(Y)}); d.update({f'C{i}': a for i, a in enumerate(C)}); d.update(ebe=ebe, izT=iz['T'], izY=iz['Y'], izM=iz['M'], izZ=iz['Z'], zmas=np.concatenate([np.pad(k['mas'], ((0, 0), (0, max(q['W'] for q in zk) - k['W']))) for k in zk]).astype(np.float32), mi=mi, mt=mt, mc=mc, L=L, ornek=len(So)); np.savez(f'{V}/han_ham.npz', **d); json.dump(dict(ad=ad, ort=ort, kes=kes, zemin=[dict(lo=k['lo'], W=k['W'], H=k['H'], H0=k['H0']) for k in zk], tavan=[(P, y) for P, y, *_ in G.TV], ortulu=[len(t) < 3 or t[2] for t in G.TV]), open(f'{V}/han_ham.json', 'w')); print(f'ucgen: ana {len(T[5])} (bolunmemis {len(T0[5])}), ince {len(Y[5])}, cati {len(C[4])}; engel {len(EP)}, ornek {len(So)}, lamba {len(L)}, esya {len(M)}, zemin noktasi {len(zp)}')
