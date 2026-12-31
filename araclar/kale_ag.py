# Kale modelini kuran geometri yardimcilari: duvar, kemer, kutu, izgara yuzeyi (x dogu, z guney, y yukari).
import math
import numpy as np

KAT = {k: i for i, k in enumerate(['galeri', 'burc', 'duvar', 'karma', 'yamac', 'kaya', 'toprak', 'kuru_ot', 'b_on', 'a_on', 'a_yan', 't1_on', 'cakil', 'tahta', 't1_yan', 'cami'])}
DUZ = 255          # dokusuz: rengin kendisi
OLCEK = 6.4        # bir karo kac metre


def alan2(p):
    p = np.asarray(p, float); q = np.roll(p, -1, 0); return float((p[:, 0] * q[:, 1] - q[:, 0] * p[:, 1]).sum())


def yonlu(p):      # bati > guney > dogu > kuzey sirasi: disi hep saginda
    p = [tuple(map(float, q)) for q in p]; return p if alan2([q[:2] for q in p]) < 0 else p[::-1]


def icinde(P, X, Z):
    """cift-tek kurali; X, Z herhangi boyda dizi"""
    r = np.zeros(np.shape(X), bool); P = np.asarray(P, float)[:, :2]
    for (ax, az), (bx, bz) in zip(P, np.roll(P, -1, 0)):
        if az == bz: continue
        r ^= ((az > Z) != (bz > Z)) & (X < (bx - ax) * (Z - az) / (bz - az) + ax)
    return r


def cizgiye(L, X, Z, kapali=False):
    """en yakin cizgi noktasi: [uzaklik, t'ye gore ara deger alinmis 3. sutun, parca no, parcada oran, isaretli yan]"""
    L = np.asarray(L, float); A, B = (L, np.roll(L, -1, 0)) if kapali else (L[:-1], L[1:]); en = np.full(np.shape(X), 1e18); v = np.zeros_like(en); no = np.zeros(en.shape, int); tt = np.zeros_like(en); yan = np.zeros_like(en)
    for i, (a, b) in enumerate(zip(A, B)):
        d = b[:2] - a[:2]; t = np.clip(((X - a[0]) * d[0] + (Z - a[1]) * d[1]) / max(d @ d, 1e-9), 0, 1); u = np.hypot(X - a[0] - d[0] * t, Z - a[1] - d[1] * t); k = u < en
        en = np.where(k, u, en); no = np.where(k, i, no); tt = np.where(k, t, tt); yan = np.where(k, d[0] * (Z - a[1]) - d[1] * (X - a[0]), yan)
        if L.shape[1] > 2: v = np.where(k, a[2] + (b[2] - a[2]) * t, v)
    return en, v, no, tt, yan


def kaydir(P, m, kapali=True):
    """cizgiyi disariya (saga) m kadar kaydirir, koseleri uzatir"""
    P = np.asarray(P, float)[:, :2]; n = len(P); r = []
    for i in range(n):
        a, b, c = P[i - 1] if kapali or i else None, P[i], P[(i + 1) % n] if kapali or i < n - 1 else None; N = []
        for u, w in ((a, b), (b, c)):
            if u is not None and w is not None: d = (w - u) / np.hypot(*(w - u)); N.append(np.array([-d[1], d[0]]))
        q = sum(N) / len(N); q = q / max(q @ N[0], .35); r.append(b + q * m)
    return np.array(r)


def ucgenle(P):
    """basit cokgeni kulak keserek ucgenlere boler (indis listesi)"""
    P = [np.asarray(p, float)[:2] for p in P]; ix = list(range(len(P))); s = 1 if alan2(P) > 0 else -1; T = []
    car = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    while len(ix) > 3:
        for k in range(len(ix)):
            a, b, c = ix[k - 1], ix[k], ix[(k + 1) % len(ix)]
            if car(P[a], P[b], P[c]) * s <= 1e-9: continue
            if any(car(P[a], P[b], P[q]) * s >= 0 and car(P[b], P[c], P[q]) * s >= 0 and car(P[c], P[a], P[q]) * s >= 0 for q in ix if q not in (a, b, c)): continue
            T.append((a, b, c)); ix.pop(k); break
        else: ix.pop(0)
    T.append(tuple(ix)); return T


class Ag:
    """dortgen/ucgen biriktirir. renk: 1 = dokunun kendi rengi; oz: (kat, puruz, metal, isildak).
    Tasta metal = kir miktari (verilmezse s.kir), puruz = eski/yeni tas siniri (yukseklik / 51; 1: sinir yok)"""
    def __init__(s): s.P, s.N, s.U, s.C, s.K, s.T, s.n, s.kir = [], [], [], [], [], [], 0, .3

    def ekle(s, P, n, U, kat, renk=(1, 1, 1), ao=1., puruz=1., metal=0., isik=1.):
        metal = s.kir if metal == 0 and kat != DUZ else metal; P = np.asarray(P, np.float32); m = len(P); n = np.asarray(n, np.float32); N = np.tile(n, (m, 1)) if n.ndim == 1 else n; q = N.mean(0)
        T = [(0, i, i + 1) for i in range(1, m - 1)]; c = sum(np.cross(P[b] - P[a], P[c] - P[a]) for a, b, c in T)
        if c @ q > 0: T = [(a, c, b) for a, b, c in T]      # Godot: onden bakinca saat yonu
        ao = np.broadcast_to(np.asarray(ao, np.float32), (m,)); s.P.append(P); s.N.append(N); s.U.append(np.asarray(U, np.float32)); C = np.zeros((m, 4), np.float32); C[:, :3] = np.asarray(renk, np.float32) * (1 if kat == DUZ else .8); C[:, 3] = ao; s.C.append(C)
        s.K.append(np.tile(np.array([KAT.get(kat, kat), round(puruz * 255), round(metal * 255), round(isik * 255)], np.uint8), (m, 1))); s.T.append(np.asarray(T) + s.n); s.n += m

    def dizi(s): return np.concatenate(s.P), np.concatenate(s.N), np.concatenate(s.U), (np.clip(np.concatenate(s.C), 0, 1) * 255 + .5).astype(np.uint8), np.concatenate(s.K), np.concatenate(s.T).astype(np.int32)

    # ---- duvar: a'dan b'ye giderken dis yuz sagda. delik: dict(s, g, alt, boy, kemer, derin)
    def duvar(s, a, b, ya, yb, ta, tb, kat, u0=0., renk=(1, 1, 1), delik=(), adim=3.2, yer=None, foto=None, ic=False, ust_uste=False, **o):
        """ya, yb: alt; ta, tb: ust; yer: gorunen zemin (dip golgesi); foto: (kat, ust y, boy, u0, u1); ic: normal ters (tunel ici)"""
        a, b = np.asarray(a, float)[:2], np.asarray(b, float)[:2]; L = float(np.hypot(*(b - a)))
        if L < 1e-3: return
        d = (b - a) / L; n = np.array([-d[1], 0, d[0]]); X = {0., L} | {L * i / max(1, round(L / adim)) for i in range(1, max(1, round(L / adim)))}; D = []
        for h in delik:
            g, t = h['g'] / 2, h.get('kemer'); k = np.sin(np.linspace(-np.pi / 2, np.pi / 2, h['dilim'])) if h.get('dilim') else np.linspace(-1, 1, 13 if t else 2); kb = h.get('kemer_boy', g * (1.15 if t == 'sivri' else 1.) if t else 0)
            ust = lambda q, g=g, t=t, h=h, kb=kb: h['alt'] + h['boy'] - (kb * (1 - (max(0., 1 - abs(q) ** 1.6) ** .62 if t == 'sivri' else math.sqrt(max(0., 1 - q * q)))) if t else 0)
            xs = [h['s'] + g * q for q in k]; X |= set(xs); D.append((h, xs, [ust(q) for q in k])); X -= set() if ust_uste else {x for x in X if xs[0] < x < xs[-1] and x not in xs}
        X = sorted(x for x in X if -1e-6 <= x <= L + 1e-6); y0 = lambda q: ya + (yb - ya) * q / L; y1 = lambda q: ta + (tb - ta) * q / L; zz = (lambda q: yer[0] + (yer[1] - yer[0]) * q / L) if yer else (lambda q: -1e9)
        pt = lambda q, y: (a[0] + d[0] * q, y, a[1] + d[1] * q); uv = lambda q, y: ((u0 + q) / OLCEK, -y / OLCEK); ao = lambda q, y: 1 - .30 * max(0., 1 - max(0., y - zz(q)) / 1.5)
        for x0, x1 in zip(X[:-1], X[1:]):
            if x1 - x0 < 1e-5: continue
            m = (x0 + x1) / 2; ara = [(y0(x0), y0(x1), y1(x0), y1(x1))]
            for h, xs, us in D:
                if not xs[0] < m < xs[-1]: continue
                ua, ub = np.interp([x0, x1], xs, us); yeni = []
                for p, q, r, t in ara:
                    if h['alt'] >= max(r, t) or max(ua, ub) <= min(p, q): yeni.append((p, q, r, t)); continue
                    if h['alt'] > min(p, q): yeni.append((p, q, h['alt'], h['alt']))
                    if max(ua, ub) < max(r, t): yeni.append((ua, ub, r, t))
                ara = yeni
            for p, q, r, t in ara:
                Y = [(p, q), (r, t)]
                if yer:
                    e = (zz(x0) + 1.5, zz(x1) + 1.5)
                    if e[0] > p + .2 and e[1] > q + .2 and e[0] < r - .2 and e[1] < t - .2: Y.insert(1, e)
                if foto:
                    f = foto[1] - foto[2]
                    if min(p, q) < f - .05 and f + .05 < max(r, t): Y = sorted(Y + [(f, f)], key=lambda v: v[0])
                for (p0, q0), (p1, q1) in zip(Y[:-1], Y[1:]):
                    K, U = kat, None
                    if foto and min(p0, q0) >= foto[1] - foto[2] - .06: K = foto[0]; U = [(foto[3] + (foto[4] - foto[3]) * x / L, (foto[1] - y) / foto[2]) for x, y in ((x0, p0), (x1, q0), (x1, q1), (x0, p1))]
                    s.ekle([pt(x0, p0), pt(x1, q0), pt(x1, q1), pt(x0, p1)], -n if ic else n, U or [uv(x0, p0), uv(x1, q0), uv(x1, q1), uv(x0, p1)], K, renk, [ao(x0, p0), ao(x1, q0), ao(x1, q1), ao(x0, p1)], **o)
        for h, xs, us in D:           # deliklerin ici
            if h.get('derin') == 0: continue
            de = h.get('derin', .8); g = -n * de; c = h.get('renk', (.62, .60, .58)); al = max(h['alt'], min(y0(xs[0]), y0(xs[-1]))); ka = h.get('kat', kat); q = lambda x, y: np.array(pt(x, y))
            for x, u, yo in ((xs[0], us[0], d), (xs[-1], us[-1], -d)): s.ekle([q(x, al), q(x, al) + g, q(x, u) + g, q(x, u)], (yo[0], 0, yo[1]), [(0, -al / OLCEK), (de / OLCEK, -al / OLCEK), (de / OLCEK, -u / OLCEK), (0, -u / OLCEK)], ka, c, [.8, .4, .4, .8], **o)
            for x0, x1, v0, v1 in zip(xs[:-1], xs[1:], us[:-1], us[1:]): nn = np.array([(v1 - v0) * d[0], -(x1 - x0), (v1 - v0) * d[1]]); nn /= np.linalg.norm(nn); s.ekle([q(x0, v0), q(x1, v1), q(x1, v1) + g, q(x0, v0) + g], nn, [(x0 / OLCEK, 0), (x1 / OLCEK, 0), (x1 / OLCEK, de / OLCEK), (x0 / OLCEK, de / OLCEK)], ka, c, [.7, .7, .4, .4], **o)
            if h['alt'] > min(y0(xs[0]), y0(xs[-1])): s.ekle([q(xs[0], al), q(xs[-1], al), q(xs[-1], al) + g, q(xs[0], al) + g], (0, 1, 0), [(xs[0] / OLCEK, 0), (xs[-1] / OLCEK, 0), (xs[-1] / OLCEK, de / OLCEK), (xs[0] / OLCEK, de / OLCEK)], ka, c, .8, **o)
            if not h.get('acik'): s.ekle([q(xs[0], al) + g] + [q(x, u) + g for x, u in zip(xs, us)] + [q(xs[-1], al) + g], n, [(0, 0)] * (len(xs) + 2), DUZ, h.get('dip', (.05, .045, .04)), puruz=1., isik=0.)

    def tepe(s, P, y, kat, renk=(1, 1, 1), **o):
        """duz ust yuz; P: [(x, z)] ya da [(x, z, y)]"""
        P = [tuple(p) for p in P]; Q = [(p[0], p[2] if len(p) > 2 else y, p[1]) for p in P]
        for t in ucgenle(P): p = [Q[i] for i in t]; s.ekle(p, (0, 1, 0), [(q[0] / OLCEK, q[2] / OLCEK) for q in p], kat, renk, **o)

    def prizma(s, P, ta, alt, kat, renk=(1, 1, 1), ozel=None, yer=None, ust=True, u0=0., egik=0., **o):
        """kapali kule: P [(x, z)], ta tepe, alt(x, z) taban; ozel {kenar no: duvar() ek ayarlari}; egik: tabanda disa tasma"""
        P = yonlu(P); u = u0; Q = kaydir(P, 0.) if not egik else kaydir(P, egik)
        for i, (a, b) in enumerate(zip(P, P[1:] + P[:1])):
            L = math.hypot(b[0] - a[0], b[1] - a[1]); e = dict((ozel or {}).get(i, {})); y = (yer(*a), yer(*b)) if yer else None
            if egik: j = (i + 1) % len(P); s.egik(a, b, Q[i], Q[j], ta, alt(*a), alt(*b), kat, u, renk, y, **o)
            else: s.duvar(a, b, alt(*a), alt(*b), ta, ta, e.pop('kat', kat), u, e.pop('renk', renk), yer=y, **e, **o)
            u += L
        if ust: s.tepe(P, ta, kat, tuple(.92 * c for c in renk), **o)

    def egik(s, a, b, qa, qb, ta, ya, yb, kat, u, renk, yer, **o):
        A, B = np.array([a[0], ta, a[1]]), np.array([b[0], ta, b[1]]); C, D = np.array([qb[0], yb, qb[1]]), np.array([qa[0], ya, qa[1]]); n = np.cross(B - A, D - A); n /= np.linalg.norm(n); L = np.linalg.norm(B - A)
        if n @ np.array([-(b[1] - a[1]), 0, b[0] - a[0]]) < 0: n = -n
        N = 5
        for k in range(N):
            t0, t1 = k / N, (k + 1) / N; p = [A + (D - A) * t0, B + (C - B) * t0, B + (C - B) * t1, A + (D - A) * t1]; s.ekle(p, n, [(u / OLCEK, -p[0][1] / OLCEK), ((u + L) / OLCEK, -p[1][1] / OLCEK), ((u + L) / OLCEK, -p[2][1] / OLCEK), (u / OLCEK, -p[3][1] / OLCEK)], kat, renk, [1 - .3 * max(0, 1 - max(0., q[1] - z) / 1.5) for q, z in zip(p, (yer[0], yer[1], yer[1], yer[0]))] if yer else 1., **o)

    def kutu(s, m, boy, X=(1, 0, 0), kat=DUZ, renk=(1, 1, 1), Y=(0, 1, 0), alt=False, **o):
        """m merkez, boy (en, yukseklik, derinlik), X: en yonu"""
        X, Y = np.asarray(X, float), np.asarray(Y, float); X /= np.linalg.norm(X); Z = np.cross(X, Y); Z /= np.linalg.norm(Z); m = np.asarray(m, float); w, h, d = np.asarray(boy, float) / 2
        N, M = np.cross(Z, X), np.cross(Y, Z); N /= np.linalg.norm(N); M /= np.linalg.norm(M)      # egik kiriste ust ve uc yuzlerin gercek normali
        for n, p, q, bp, bq, o_ in ((Z, X, Y, w, h, Z * d), (-Z, -X, Y, w, h, Z * -d), (M, -Z, Y, d, h, X * w), (-M, Z, Y, d, h, X * -w), (N, X, -Z, w, d, Y * h)) + (((-N, X, Z, w, d, Y * -h),) if alt else ()):
            c = m + o_; k = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
            s.ekle([c + p * bp * i + q * bq * j for i, j in k], n, [((m @ p + bp * i) / OLCEK, -(m @ q + bq * j) / OLCEK) for i, j in k], kat, renk, **o)

    def boru(s, a, b, r, renk, seg=6, r1=None, uc=False, **o):
        a, b = np.asarray(a, float), np.asarray(b, float); e = b - a; e /= np.linalg.norm(e); X = np.cross(e, (0, 1, 0) if abs(e[1]) < .9 else (1, 0, 0)); X /= np.linalg.norm(X); Y = np.cross(e, X); r1 = r if r1 is None else r1
        D = [X * math.cos(2 * math.pi * i / seg) + Y * math.sin(2 * math.pi * i / seg) for i in range(seg + 1)]
        for p, q in zip(D[:-1], D[1:]): s.ekle([a + p * r, a + q * r, b + q * r1, b + p * r1], np.array([p, q, q, p]), [(0, 0)] * 4, DUZ, renk, **o)
        if uc:                                       # uclari kapali
            for m, n, k in ((a, -e, r), (b, e, r1)): s.ekle([m + p * k for p in D[:-1]], n, [(0, 0)] * seg, DUZ, renk, **o)


def bolge_ag(halkalar, Y, x0, z0, h, sec=None):
    """Izgara (Y[z, x], h aralikli) yuzeyinin secilen parcasi; halkalarin kenarlari yuzeyi keser. sec(x, z): kalacak yerler, verilmezse cift-tek kurali.
    Oyundaki arazi ile ayni kosegen. Cikis: nokta (n,3), ucgen (m,3)"""
    nz, nx = Y.shape; X, Z = np.meshgrid(x0 + np.arange(nx) * h, z0 + np.arange(nz) * h); kar = np.zeros((nz - 1, nx - 1), bool); kes = {}; hl = [np.asarray(H, float)[:, :2] for H in halkalar]
    if sec is None: sec = lambda x, z: np.logical_xor.reduce([icinde(H, x, z) for H in hl])
    for H in halkalar:
        H = np.asarray(H, float)[:, :2]; G = icinde(H, X, Z); k = G[:-1, :-1].astype(int) + G[:-1, 1:] + G[1:, :-1] + G[1:, 1:]; kar |= (k > 0) & (k < 4)
        for a, b in zip(H, np.roll(H, -1, 0)):
            L = np.hypot(*(b - a)); m = max(2, int(L / h * 8)); t = np.linspace(0, 1, m + 1)[:, None]; q = a + (b - a) * t; k = np.floor((q - [x0, z0]) / h).astype(int)
            for i, j in set(map(tuple, k)):
                if 0 <= i < nx - 1 and 0 <= j < nz - 1: kes.setdefault((i, j), []).append((a, b))
    # koseleri karisik her kare ile ornekle bulunan kareler: icinden gecen butun kenarlar kesin hesapla
    jj, ii = np.nonzero(kar); KA = np.concatenate([np.asarray(H, float)[:, :2] for H in halkalar]); KB = np.concatenate([np.roll(np.asarray(H, float)[:, :2], -1, 0) for H in halkalar]); KD = KB - KA
    for i, j in set(kes) | set(zip(ii.tolist(), jj.tolist())):
        lo, hi = np.array([x0 + i * h, z0 + j * h]) - 1e-6, np.array([x0 + (i + 1) * h, z0 + (j + 1) * h]) + 1e-6; e = np.where(np.abs(KD) < 1e-12, 1e-12, KD); t0, t1 = (lo - KA) / e, (hi - KA) / e; g, c = np.minimum(t0, t1).max(1), np.maximum(t0, t1).min(1); k = np.nonzero((np.maximum(g, 0) <= np.minimum(c, 1)))[0]
        if len(k): kes[(i, j)] = [(KA[q], KB[q]) for q in k]
    dolu = sec(X[:-1, :-1] + h / 2, Z[:-1, :-1] + h / 2)
    for i, j in kes: dolu[j, i] = False
    no = np.full((nz, nx), -1); j, i = np.nonzero(dolu); kul = np.zeros((nz, nx), bool)
    for dj, di in ((0, 0), (0, 1), (1, 0), (1, 1)): kul[j + dj, i + di] = True
    no[kul] = np.arange(kul.sum()); P = [np.column_stack([X[kul], Y[kul], Z[kul]])]; T = [np.concatenate([np.stack([no[j, i], no[j, i + 1], no[j + 1, i]], -1), np.stack([no[j, i + 1], no[j + 1, i + 1], no[j + 1, i]], -1)])]; n = int(kul.sum()); ek, et, hep = [], [], []
    for (i, j), K in kes.items():
        c = lambda a, b: np.array([x0 + a * h, z0 + b * h, Y[b, a]]); par = [[c(i, j), c(i + 1, j), c(i, j + 1)], [c(i + 1, j), c(i + 1, j + 1), c(i, j + 1)]]
        for a, b in K:
            nn = np.array([-(b - a)[1], (b - a)[0]]); y = []
            if np.hypot(*nn) < 1e-9: continue
            nn /= np.hypot(*nn)
            for p in par:
                s = [float((q[:2] - a) @ nn) for q in p]
                if min(s) >= -1e-7 or max(s) <= 1e-7: y.append(p); continue
                A, B = [], []
                for q, r, u, v in zip(p, p[1:] + p[:1], s, s[1:] + s[:1]):
                    if u >= 0: A.append(q)
                    if u <= 0: B.append(q)
                    if u * v < 0: w = q + (r - q) * (u / (u - v)); A.append(w); B.append(w)
                y += [A, B]
            par = [p for p in y if len(p) > 2]
        if not par: continue
        hep += par
    m = np.array([np.mean(p, 0)[:2] for p in hep]).reshape(-1, 2)
    for p, k in zip(hep, sec(m[:, 0], m[:, 1])):
        if k: ek += [(q[0], q[2], q[1]) for q in p]; et += [(n, n + u, n + u + 1) for u in range(1, len(p) - 1)]; n += len(p)
    if ek: P.append(np.array(ek)); T.append(np.array(et))
    P, T = np.concatenate(P), np.concatenate(T); c = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])[:, 1]; T = T[np.abs(c) > 1e-7]; c = c[np.abs(c) > 1e-7]; T[c > 0] = T[c > 0][:, [0, 2, 1]]; return P.astype(np.float32), T.astype(np.int32), dolu, kes


def ornek(Y, x0, z0, h, X, Z):
    """izgaradan oyundaki gibi ucgen ara degeri"""
    fx, fz = (np.asarray(X, float) - x0) / h, (np.asarray(Z, float) - z0) / h; i, j = np.clip(fx.astype(int), 0, Y.shape[1] - 2), np.clip(fz.astype(int), 0, Y.shape[0] - 2); u, w = np.clip(fx - i, 0, 1), np.clip(fz - j, 0, 1); a, b, c, d = Y[j, i], Y[j, i + 1], Y[j + 1, i], Y[j + 1, i + 1]
    return np.where(u + w <= 1, a + u * (b - a) + w * (c - a), d + (1 - u) * (c - d) + (1 - w) * (b - d))


def coz(sabit, deger, alan, tur=1500, w=1.9):
    """Laplace: 'alan' icindeki 'sabit' olmayan noktalar komsularinin ortalamasi olur (alan disi komsu sayilmaz)"""
    u = deger.astype(np.float64).copy(); bil = alan & ~sabit; nz, nx = u.shape; jj, ii = np.nonzero(alan)
    if len(jj) == 0: return u
    # iyi bir baslangic: en yakin sabit degerlerin yayilmasi
    v = np.where(sabit & alan, u, 0.); k = (sabit & alan).astype(float); g = 64
    par = np.add.outer(np.arange(nz), np.arange(nx)) % 2; m = np.pad(alan, 1).astype(float); s = lambda a: a[:-2, 1:-1] + a[2:, 1:-1] + a[1:-1, :-2] + a[1:-1, 2:]; pay = np.maximum(s(m), 1); u[bil] = float((v.sum() / max(k.sum(), 1)))
    for olc in (8, 4, 2):
        q = lambda a, f: np.add.reduceat(np.add.reduceat(a, np.arange(0, nz, olc), 0), np.arange(0, nx, olc), 1); ks = q(k, 0); cs = np.where(ks > 0, q(v, 0) / np.maximum(ks, 1), 0); al = q(alan.astype(float), 0) > 0; b = al & (ks == 0); mm = np.pad(al, 1).astype(float); pp = np.maximum(s(mm), 1); c = u[::olc, ::olc].copy()[:ks.shape[0], :ks.shape[1]]; c = np.where(ks > 0, cs, c)
        for _ in range(160 if olc > 2 else 60): c = np.where(b, s(np.pad(np.where(al, c, 0), 1)) / pp, c)
        u = np.where(bil, np.repeat(np.repeat(c, olc, 0), olc, 1)[:nz, :nx], u)
    for t in range(tur):
        for r in (0, 1): e = bil & (par == r); y = s(np.pad(np.where(alan, u, 0), 1)) / pay; u = np.where(e, u + w * (y - u), u)
        if t % 40 == 39:
            y = s(np.pad(np.where(alan, u, 0), 1)) / pay
            if np.abs((y - u)[bil]).max() < .0002: break
    return u


def yay(u, var, adim=6):
    """gecerli noktalarin degerlerini disariya dogru uzatir"""
    u = np.where(var, u, 0.); v = var.copy()
    for _ in range(adim):
        s = np.zeros_like(u); k = np.zeros_like(u); p, q = np.pad(u, 1), np.pad(v, 1).astype(float)
        for a, b in ((0, 1), (2, 1), (1, 0), (1, 2), (0, 0), (0, 2), (2, 0), (2, 2)): s += p[a:a + u.shape[0], b:b + u.shape[1]] * q[a:a + u.shape[0], b:b + u.shape[1]]; k += q[a:a + u.shape[0], b:b + u.shape[1]]
        y = ~v & (k > 0); u = np.where(y, s / np.maximum(k, 1), u); v |= y
    return u, v
