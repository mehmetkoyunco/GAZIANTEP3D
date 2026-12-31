# Tramvay araclarinin aglari: uc govdeli TFS ve korkuklu Duwag (olculer Gaziantep fotograflarindan ve uretici verilerinden).
#   python -I -X utf8 20c_tram_ag.py <oyun/veri>   ->  tram_arac.bin
# Yerel eksen: raylarin ustu y 0, burun z 0, govde +z'ye uzanir (surucu -z'ye bakar), surucunun sagi +x.  Orta parca: ortasi z 0.
# COLOR.a tur: 0 boya (r panel: 0 yan, .25 orta yan, .5 on; g 0 sol 1 sag yan; UV metre), 1 duz dis (rgb; UV puruz, metal), 2 ic (rgb), 3 lamba (r no/16, UV -1..1), 4 tabela (r 0 yon, .5 numara), 5 koruk
# CUSTOM0: x hareket: 1 kayar kapi kanadi (yan, yon, en), 2 katlanir kanat (yan, yon, mentese z), 3 eklem (hangisi, pay, eksen z), 4 teker (dingil z, y), 5 eklemdeki teker (dingil z, y, eklem)
import sys, json, zlib, struct, numpy as np
OUT = sys.argv[1]; BOYA, DUZ, IC, LAMBA, LED, KORUK = range(6)
V = lambda *a: np.array(a, float)
def bir(a): return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)

class Ag:
    def __init__(s): s.v, s.n, s.u, s.c, s.q, s.t, s.k = [], [], [], [], [], [], 0
    def ek(s, P, N, U, C, T, q=(0, 0, 0, 0)):                                            # T: ucgenler; yuzu normale bakacak bicimde cevrilir (Godot: saat yonu)
        P, N, U = np.asarray(P, float).reshape(-1, 3), bir(np.asarray(N, float).reshape(-1, 3)), np.asarray(U, float).reshape(-1, 2); T = np.asarray(T, int).reshape(-1, 3); m = len(P); C = np.broadcast_to(np.asarray(C, float), (m, 4)); q = np.broadcast_to(np.asarray(q, float), (m, 4))
        a, b, c = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]; w = np.cross(c - a, b - a); d = (w * (N[T[:, 0]] + N[T[:, 1]] + N[T[:, 2]])).sum(1); T = np.where((d < 0)[:, None], T[:, ::-1], T); T = T[np.linalg.norm(w, axis=1) > 1e-9]
        s.v.append(P); s.n.append(N); s.u.append(U); s.c.append(C); s.q.append(q); s.t.append(T + s.k); s.k += m
    def izgara(s, P, U, C, N=None, var=None, q=(0, 0, 0, 0), dis=None):                   # P[i][j] yumusak yuzey; var[i][j] dortgen var mi; dis: normalin bakacagi yon ya da nokta
        P = np.asarray(P, float); a, b = P.shape[:2]; N = norm(P) if N is None else np.asarray(N, float)
        if dis is not None: N = N * np.where((N * (P - dis)).sum(-1, keepdims=True) < 0, -1, 1)
        i, j = np.meshgrid(np.arange(a - 1), np.arange(b - 1), indexing='ij'); o = (i * b + j)
        if var is not None: o = o[np.asarray(var, bool)]
        o = o.ravel(); s.ek(P, N, U, np.asarray(C, float).reshape(-1, 4) if np.ndim(C) > 1 else C, np.concatenate([np.stack([o, o + 1, o + b + 1], 1), np.stack([o, o + b + 1, o + b], 1)]), q if np.ndim(q) == 1 else np.asarray(q, float).reshape(-1, 4))
    def dort(s, a, b, c, d, n, C, uv=None, q=(0, 0, 0, 0), r=.6, m=0.): s.ek([a, b, c, d], [n] * 4, uv if uv is not None else [(r, m)] * 4, C, [(0, 1, 2), (0, 2, 3)], q)
    def kutu(s, m, b, rgb, t=DUZ, r=.6, me=0., R=np.eye(3), yok='', q=(0, 0, 0, 0)):       # yok: cizilmeyen yuzler (x X y Y z Z)
        m, h = np.asarray(m, float), np.asarray(b, float) / 2
        for e, k in enumerate('xyz'):
            for g in (-1, 1):
                if (k.upper() if g > 0 else k) in yok: continue
                n = np.zeros(3); n[e] = g; u, w = np.zeros(3), np.zeros(3); u[(e + 1) % 3] = h[(e + 1) % 3]; w[(e + 2) % 3] = h[(e + 2) % 3]; o = n * h[e]
                s.dort(*[m + R @ (o + i * u + j * w) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))], R @ n, renk(rgb, t), r=r, m=me, q=q)
    def pah(s, m, b, rgb, p=.05, r=.6, me=0.):                                             # ust kenarlari pahli, alti acik kutu (cati donanimi); m: tabaninin ortasi
        (x, y, z), (w, h, l) = m, np.asarray(b, float) / (2, 1, 2); A = [V(x + i * w, y, z + j * l) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; B = [q + V(0, h - p, 0) for q in A]; C = [V(x + i * (w - p), y + h, z + j * (l - p)) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; n = [V(0, 0, -1), V(1, 0, 0), V(0, 0, 1), V(-1, 0, 0)]
        for i in range(4): k = (i + 1) % 4; s.dort(A[i], A[k], B[k], B[i], n[i], renk(rgb, DUZ), r=r, m=me); s.dort(B[i], B[k], C[k], C[i], n[i] + V(0, 1, 0), renk(rgb, DUZ), r=r, m=me)
        s.dort(*C, V(0, 1, 0), renk(rgb, DUZ), r=r, m=me)
    def boru(s, a, b, r0, rgb, seg=6, t=DUZ, r=.4, me=.0, r1=None, kapak=False, q=(0, 0, 0, 0)):
        a, b = np.asarray(a, float), np.asarray(b, float); r1 = r0 if r1 is None else r1; e = bir(b - a); X = bir(np.cross(e, V(0, 1, 0) if abs(e[1]) < .95 else V(1, 0, 0))); Y = np.cross(e, X); w = np.linspace(0, 2 * np.pi, seg + 1); d = np.cos(w)[:, None] * X + np.sin(w)[:, None] * Y
        s.izgara(np.stack([a + d * r0, b + d * r1]), np.full((2 * (seg + 1), 2), (r, me)), renk(rgb, t), N=np.stack([d, d]), q=q)
        if kapak:
            for p, rr, g in ((a, r0, -1), (b, r1, 1)): s.ek(np.vstack([p, p + d * rr]), [e * g] * (seg + 2), [(r, me)] * (seg + 2), renk(rgb, t), [(0, i + 1, i + 2) for i in range(seg)], q)
    def daire(s, m, n, X, Y, C, seg=16, q=(0, 0, 0, 0)):                                   # X, Y: yari eksenler; UV -1..1
        w = np.linspace(0, 2 * np.pi, seg + 1); m = np.asarray(m, float); s.ek(np.vstack([m, m + np.cos(w)[:, None] * X + np.sin(w)[:, None] * Y]), [n] * (seg + 2), np.vstack([[0, 0], np.stack([np.cos(w), np.sin(w)], 1)]), C, [(0, i + 1, i + 2) for i in range(seg)], q)
    def bitir(s):
        P, N, U, C, Q, T = [np.concatenate(x) for x in (s.v, s.n, s.u, s.c, s.q, s.t)]; return P.astype('<f4').tobytes() + N.astype('<f4').tobytes() + U.astype('<f4').tobytes() + (C * 255 + .5).clip(0, 255).astype(np.uint8).tobytes() + Q.astype('<f4').tobytes() + T.astype('<i4').tobytes(), len(P), T.size

def renk(rgb, t): return (rgb[0] / 255, rgb[1] / 255, rgb[2] / 255, t / 8)
def norm(P):
    a = np.empty_like(P); b = np.empty_like(P)
    for y, k in ((a, 0), (b, 1)):
        Q = np.moveaxis(P, k, 0); D = np.empty_like(Q); f = np.diff(Q, axis=0); L = np.linalg.norm(f, axis=-1, keepdims=True) + 1e-6; g = f / L; D[0], D[-1] = g[0], g[-1]; D[1:-1] = (g[:-1] * L[1:] + g[1:] * L[:-1]) / (L[1:] + L[:-1]); y[...] = np.moveaxis(D, 0, k)
    return bir(np.cross(a, b))
def boya(panel, yan): return (panel * .25, yan, 0, 0)

KREM, SIY, GRI, KOYU, CEL, MAVI, IKREM, IZEM = (212, 206, 190), (16, 17, 19), (92, 95, 98), (38, 39, 41), (120, 122, 124), (30, 52, 116), (206, 200, 184), (92, 94, 98)

class Tip: pass
def tfs():
    t = Tip(); t.ad = 'tfs'; t.w0, t.L, t.Lo, t.zc = 1.15, 12.55, 3.4, 1.9
    t.yl = [.12, .30, .45, .60, .70, .82, .93, 1.15, 1.40, 1.80, 2.20, 2.57, 2.88, 2.945, 3.05, 3.15, 3.24, 3.32]
    t.hw = lambda y: np.interp(y, [.12, .30, .45, 2.88, 2.945, 3.05, 3.15, 3.24, 3.32], [1.09, 1.13, 1.15, 1.15, 1.14, 1.10, 1.03, .94, .80]); t.F = lambda y: np.interp(y, [.12, .30, .45, .60, .82, .93, 1.40, 2.20, 3.0, 3.12, 3.22, 3.28, 3.32], [.30, .15, .05, .0, .0, .035, .085, .19, .33, .42, .60, .82, 1.10])
    q = np.radians([15, 32, 50, 66, 80, 90]); t.plan = [(x, .05 * (x / .72) ** 2) for x in (0, .24, .48, .72)] + [(.72 + .43 * np.sin(a), .05 + .57 * (1 - np.cos(a))) for a in q] + [(1.15, 1.2)]; t.dikis = 6
    t.kapi = [(5.86, 7.52, .30, 2.57), (10.52, 12.18, .30, 2.57)]; t.kip = 1; t.delik = [(2.55, 5.75, .12, .70)]; t.odelik = [(-1.40, 1.40, .12, .70)]; t.tavan = 2.90; t.zemin = [(1.85, 5.62, .875), (5.62, 5.86, .61), (5.86, 12.73, .345)]; t.ozemin = [(-1.875, 1.875, .345)]; t.ince = [3.0, 4.2, 8.6, 9.6]; return t
def duwag():
    t = Tip(); t.ad = 'duwag'; t.w0, t.L, t.Lo, t.zc = 1.175, 10.2, 7.3, 2.2
    t.yl = [.12, .40, .60, .90, 1.05, 1.42, 1.90, 2.35, 2.66, 2.80, 2.95, 3.03, 3.12, 3.20, 3.27, 3.32]
    t.hw = lambda y: np.interp(y, [.12, .40, 2.80, 2.95, 3.03, 3.12, 3.20, 3.27, 3.32], [1.12, 1.175, 1.175, 1.13, 1.07, .97, .84, .68, .50]); t.F = lambda y: np.interp(y, [.12, .40, .90, 1.05, 1.42, 2.95, 3.03, 3.12, 3.20, 3.27, 3.32], [.20, .08, .04, .06, .13, .50, .56, .66, .80, 1.0, 1.25])
    t.plan = [(x, .03 * (x / .84) ** 2) for x in (0, .28, .56, .84)] + [(.905, .045), (.945, .085), (.965, .15), (1.02, .50), (1.075, .92), (1.125, 1.42), (1.16, 1.85), (1.175, 2.2)]; t.dikis = 5
    t.kapi = [(6.32, 7.92, .42, 2.66)]; t.kip = 2; t.yl = sorted(set(t.yl) | {.42}); t.delik = [(1.55, 3.95, .12, .40)]; t.odelik = []; t.tavan = 2.88; t.zemin = [(1.80, 6.30, .90), (7.94, 10.4, .90)]; t.ozemin = [(-3.825, 3.825, .90)]; t.ince = [3.2, 4.4, 8.9]; return t

def kabuk(t, ag, cam, orta, far):                                                        # dis kabuk; cam: ayri saydam ag
    yl = np.array([.12, .40, .90, 1.40, 2.88, 3.05, 3.24, 3.32] if far else t.yl)
    if orta: P = [(None, z) for z in sorted({-t.Lo / 2, t.Lo / 2} | ({-1.40, 1.40} if t.odelik and not far else set()) | (set() if far else {-t.Lo / 4, 0., t.Lo / 4}))]
    else:
        pl = [t.plan[i] for i in (range(len(t.plan)) if not far else ([0, 3, 5, 6, 8, len(t.plan) - 1] if t.kip == 1 else [0, 3, 5, 8, len(t.plan) - 1]))]; dk = (3 if t.kip == 1 else 2) if far else t.dikis
        zl = {t.L} if far else {t.L, *t.ince}
        if not far: [zl.update((a, (a + b) / 2, b)) for a, b, *_ in t.kapi]; [zl.update((a, b)) for a, b, *_ in t.delik]
        P = pl + [(None, z) for z in sorted(zl) if z >= t.zc - .7 or z > t.zc]; P = [p for i, p in enumerate(P) if p[0] is None or i < len(pl)]
        zs = [p for p in P if p[0] is None and p[1] > t.zc] ; ara = [p for p in P if p[0] is None and p[1] <= t.zc]; P = pl + sorted(ara + [(None, t.zc)], key=lambda p: p[1]) + zs if ara else pl + [(None, t.zc)] + zs
        if t.plan[-1][1] >= t.zc: P = [p for i, p in enumerate(P) if i < len(pl) or p[1] > t.zc]
    G = np.zeros((len(P), len(yl), 3)); hw = t.hw(yl); F = 0 if orta else t.F(yl)
    for i, (x, z) in enumerate(P):
        if x is None: G[i, :, 0], G[i, :, 2] = hw, z
        else: G[i, :, 0], G[i, :, 2] = x * hw / t.w0, F + z * (t.zc - F) / t.zc
        G[i, :, 1] = yl
    if orta: N = norm(G)
    else: tam = np.concatenate([(G[:0:-1]) * (-1, 1, 1), G]); N = norm(tam)[len(P) - 1:]     # simetrik tamamlanir: ortada dikis olmasin
    N = N * np.where((N[..., 0:1] * G[..., 0:1] + (0 if orta else 1e-3)) < 0, -1, 1) if orta else N * (-1 if N[len(P) - 1, 5 if not far else 3, 0] < 0 else 1)
    if not orta: N[0, :, 0] = 0
    i0 = 0 if orta else dk; pan = 1 if orta else 0; Z = G[i0:, :, 2]; zz = (Z[:-1, :-1] + Z[1:, 1:]) / 2; yy = (yl[:-1] + yl[1:]) / 2; var = np.ones((len(P) - i0 - 1, len(yl) - 1), bool)
    if not far:
        for a, b, c, d in (t.odelik if orta else t.delik + t.kapi): var &= ~((zz > a) & (zz < b) & (yy[None] > c) & (yy[None] < d))
    for yan in (1, 0):
        s = V(1 if yan else -1, 1, 1); H = G[i0:] * s; uv = np.stack([G[i0:, :, 2] + (t.Lo / 2 if orta else 0), G[i0:, :, 1]], -1); M = N[i0:] * s; ag.izgara(H, uv, boya(pan, yan), N=M, var=var)
        if cam is not None:                                                              # camlar kabugun 2 cm icinde; kaplamadaki boyali yer onlari orter
            for a, b, c, d in cam_yer(t, orta):
                if a < G[i0:, :, 2].min() + 1.6 and not orta: v2 = (zz > a - .55) & (zz < b + .3) & (yy[None] > c - .12) & (yy[None] < d + .12); cam.izgara(H - M * .02, uv, boya(pan, yan), N=M, var=v2)
                else: x = (1 if yan else -1) * (t.w0 - .02); cam.dort(V(x, c, a), V(x, c, b), V(x, d, b), V(x, d, a), V(1 if yan else -1, 0, 0), boya(pan, yan), uv=[(a + (t.Lo / 2 if orta else 0), c), (b + (t.Lo / 2 if orta else 0), c), (b + (t.Lo / 2 if orta else 0), d), (a + (t.Lo / 2 if orta else 0), d)])
    if not orta:
        H = np.concatenate([G[dk:0:-1] * (-1, 1, 1), G[:dk + 1]]); M = np.concatenate([N[dk:0:-1] * (-1, 1, 1), N[:dk + 1]]); uv = np.stack([H[..., 0] + 1.2, H[..., 1]], -1); ag.izgara(H, uv, boya(2, 1), N=M)
        if cam is not None: v2 = np.broadcast_to((yy > 1.3) & (yy < 3.0), (len(H) - 1, len(yl) - 1)); cam.izgara(H - M * .02, uv, boya(2, 1), N=M, var=v2)
    kes = np.linspace(-1, 1, 5 if not far else 3); T = G[:, -1]; R = np.stack([np.stack([T[:, 0] * k, T[:, 1] + .05 * (1 - k * k) * (T[:, 0] / hw[-1]), T[:, 2]], -1) for k in kes], 1); ag.izgara(R, np.full((R.shape[0] * R.shape[1], 2), (.62, 0)), renk((186, 181, 168) if t.kip == 1 else (70, 72, 74), DUZ), dis=V(0, 0, 0), N=np.tile(V(0, 1, 0), (*R.shape[:2], 1)))
    a, b = (-t.Lo / 2, t.Lo / 2) if orta else (.7, t.L); ag.dort(V(-1.08, .26, a), V(1.08, .26, a), V(1.08, .26, b), V(-1.08, .26, b), V(0, -1, 0), renk(KOYU, DUZ), r=.9)
    return lambda x, y: np.interp(abs(x), [np.interp(y, yl, G[i, :, 0]) for i in range(len(pl))], [np.interp(y, yl, G[i, :, 2]) for i in range(len(pl))]) if not orta else 0

def cam_yer(t, orta):
    if t.kip == 1: return [(-1.70 + .40, -1.70 + 1.44, 1.23, 2.48), (-1.70 + 1.96, -1.70 + 3.0, 1.23, 2.48)] if orta else [(.55, 1.30, 1.38, 2.76), (2.10, 2.52, 1.64, 2.84), (2.98, 5.62, 1.64, 2.89), (7.70, 10.36, 1.17, 2.44)]
    return [(z - 3.65, z + 1.54 - 3.65, 1.49, 2.55) for z in (.42, 2.06, 3.70, 5.34)] if orta else [(.45, 1.62, 1.36, 2.78), (1.92, 2.44, 1.02, 2.52), *[(z, z + 1.06, 1.49, 2.55) for z in (2.72, 3.86, 5.0)], (8.22, 9.52, 1.49, 2.55)]
def kapi_cam(t): return (.98, 2.42) if t.kip == 1 else (1.02, 2.52)

def kapilar(t, ag, cam):
    for a, b, c, d in t.kapi:
        o = (a + b) / 2; e0, e1 = kapi_cam(t)
        for yan in (1, 0):
            s = 1 if yan else -1; x = s * t.w0
            for z0, z1, yon in ((a, o, -1), (o, b, 1)):                                  # iki kanat: kayar kapida kanat disina dogru kayar; katlanirda dis kenarindan katlanir
                L = [(z0, z1)] if t.kip == 1 else [(z0, (z0 + z1) / 2), ((z0 + z1) / 2, z1)]
                for u0, u1 in L:
                    q = (1, s, yon, z1 - z0) if t.kip == 1 else (2, s, -yon, z0 if yon < 0 else z1); X = x - s * .004; ag.dort(V(X, c, u0), V(X, c, u1), V(X, d, u1), V(X, d, u0), V(s, 0, 0), boya(0, yan), uv=[(u0, c), (u1, c), (u1, d), (u0, d)], q=q)
                    for z, g in ((u0, -1), (u1, 1)): ag.dort(V(X, c, z), V(X, d, z), V(X - s * .035, d, z), V(X - s * .035, c, z), V(0, 0, g), renk(SIY, DUZ), q=q)
                    ag.dort(V(X, d, u0), V(X, d, u1), V(X - s * .035, d, u1), V(X - s * .035, d, u0), V(0, 1, 0), renk(SIY, DUZ), q=q); Y = X - s * .018; cam.dort(V(Y, e0, u0 + .03), V(Y, e0, u1 - .03), V(Y, e1, u1 - .03), V(Y, e1, u0 + .03), V(s, 0, 0), boya(0, yan), uv=[(u0 + .03, e0), (u1 - .03, e0), (u1 - .03, e1), (u0 + .03, e1)], q=q)
            ic = x - s * .11                                                              # kapi boslugunun kenarlari, esigi, ust kutusu ve ic basamak isigi
            for z, g in ((a, 1), (b, -1)): ag.dort(V(x, c, z), V(x, d, z), V(ic, d, z), V(ic, c, z), V(0, 0, g), renk(KOYU, DUZ), r=.5)
            ag.dort(V(x, d, a), V(x, d, b), V(ic, d, b), V(ic, d, a), V(0, -1, 0), renk(KOYU, DUZ)); ag.dort(V(x, c + .045 if t.kip == 1 else c, a), V(x, c + .045 if t.kip == 1 else c, b), V(ic, c + .045 if t.kip == 1 else c, b), V(ic, c + .045 if t.kip == 1 else c, a), V(0, 1, 0), renk((206, 150, 30), IC), r=.6)
            ag.kutu(V(s * (t.w0 - .16), d + .13, o), V(.22, .25, b - a + .1), IKREM, IC, r=.5); ag.daire(V(s * (t.w0 - .275), d + .12, o), V(-s, 0, 0), V(0, 0, .035), V(0, .035, 0), (6 / 16, 0, 0, LAMBA / 8), 10)
            if t.kip == 2:                                                               # basamaklar: .42'den .90'a
                for k, (y, x1) in enumerate(((.42, 1.10), (.66, .82))): ag.dort(V(s * x1, y, a), V(s * x1, y, b), V(s * (x1 - .30), y, b), V(s * (x1 - .30), y, a), V(0, 1, 0), renk(IZEM, IC), r=.8); ag.dort(V(s * (x1 - .28), y, a), V(s * (x1 - .28), y, b), V(s * (x1 - .28), y + .24, b), V(s * (x1 - .28), y + .24, a), V(s, 0, 0), renk((206, 150, 30), IC), r=.8)
                ag.dort(V(-s * 0, .90, a), V(0, .90, b), V(s * .54, .90, b), V(s * .54, .90, a), V(0, 1, 0), renk(IZEM, IC), r=.8); [ag.dort(V(s * 1.12, .42, z), V(s * .54, .42, z), V(s * .54, .90, z), V(s * 1.12, .90, z), V(0, 0, g), renk((70, 72, 76), IC), r=.8) for z, g in ((a, 1), (b, -1))]

def koltuk(ag, x, y, z, yon, yer, sec, kaba=False, renkli=MAVI):                          # yon +1: +z'ye bakar (geriye), -1 one bakar
    R = np.diag([1., 1., 1.]); ag.kutu(V(x, y + .43, z), V(.44, .07, .42), renkli, IC, r=.85); a = np.radians(9) * yon; B = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]]); ag.kutu(V(x, y + .75, z - yon * .235), V(.43, .62, .06), renkli, IC, r=.85, R=B); ag.kutu(V(x, y + .74, z - yon * .282), V(.45, .66, .03), (72, 74, 78), IC, r=.5, R=B, yok='xXyY'); ag.kutu(V(x, y + .20, z - yon * .02), V(.30, .40, .10), (74, 76, 80), IC, yok='yY'); yer.append([sec, round(float(x), 3), round(float(y), 3), round(float(z), 3), 1 if yon < 0 else -1, 0])
def ic_mekan(t, ag, orta, yer):
    w = t.w0 - .05; bol = 1 if orta else 0; zem = t.ozemin if orta else t.zemin; a0, a1 = (-t.Lo / 2 - .1, t.Lo / 2 + .1) if orta else (1.85, t.L + .06); tb = 0
    for i, (a, b, y) in enumerate(zem):
        ag.dort(V(-w, y, a), V(w, y, a), V(w, y, b), V(-w, y, b), V(0, 1, 0), renk(IZEM, IC), r=.75)
        if i and abs(zem[i - 1][2] - y) > .01: ag.dort(V(-w, y, a), V(w, y, a), V(w, zem[i - 1][2], a), V(-w, zem[i - 1][2], a), V(0, 0, 1), renk((206, 150, 30), IC), r=.75)
    if t.kip == 2 and not orta: a, b = t.kapi[0][:2]
    n = max(2, int((a1 - a0) / .6)); y = t.tavan                                          # tavan: iki yanda egim, ortada isik seridi
    for z0, z1 in zip(np.linspace(a0, a1, n)[:-1], np.linspace(a0, a1, n)[1:]):
        for s in (-1, 1): ag.dort(V(s * .30, y, z0), V(s * .30, y, z1 - .012), V(s * w, y - .16, z1 - .012), V(s * w, y - .16, z0), V(-s * .15, -1, 0), renk(IKREM, IC), r=.45); ag.dort(V(s * .30, y, z0), V(s * .30, y, z1), V(s * .20, y, z1), V(s * .20, y, z0), V(0, -1, 0), (5 / 16, 0, 0, LAMBA / 8), uv=[(-1, -.9), (1, -.9), (1, .9), (-1, .9)])
        ag.dort(V(-.20, y, z0), V(-.20, y, z1), V(.20, y, z1), V(.20, y, z0), V(0, -1, 0), renk((150, 148, 140), IC), r=.4)
    d = lambda x, z, y0: ag.boru(V(x, y0, z), V(x, y - .10, z), .0165, MAVI, 6, IC, r=.3)
    if t.kip == 1:
        if orta:
            for s in (-1, 1):
                ag.kutu(V(s * .86, .60, 0), V(.46, .52, 2.7), (176, 172, 160), IC); [koltuk(ag, s * .84, .43, z, g, yer, 1) for z, g in ((-1.02, 1), (.05, -1), (.52, 1), (1.32, -1))]; d(s * .55, -1.45, .345); d(s * .55, 1.45, .345)
        else:
            for s in (-1, 1):
                for x in (.34, .82): [koltuk(ag, s * x, .875, z, g, yer, 0) for z, g in ((2.75, 1), (3.80, -1), (4.30, 1), (5.35, -1))]
                for z, g in ((7.95, 1), (9.02, -1), (9.42, 1), (10.18, -1)): koltuk(ag, s * .84, .345, z, g, yer, 0)
                if s > 0: [koltuk(ag, .36, .345, z, g, yer, 0) for z, g in ((7.95, 1), (9.02, -1))]
                for z in (5.80, 7.60, 10.44, 12.26): d(s * .74, z, .345); ag.dort(V(s * .74, .75, z), V(s * w, .75, z), V(s * w, 1.75, z), V(s * .74, 1.75, z), V(0, 0, 1), renk((150, 160, 160), IC), r=.2)
                ag.kutu(V(s * .74, 1.45, 7.60 if s > 0 else 10.44), V(.13, .24, .10), (226, 176, 36), IC, r=.4)
            for s in (-1, 1): ag.boru(V(s * .52, 2.12, 5.8), V(s * .52, 2.12, 12.4), .014, MAVI, 5, IC, r=.3); [ag.kutu(V(s * .52, 2.00, z), V(.03, .16, .07), (40, 42, 46), IC) for z in np.arange(6.1, 12.3, .62)]
    else:
        if orta:
            for s in (-1, 1):
                for x in (.36, .86): [koltuk(ag, s * x, .90, z, g, yer, 1, renkli=(132, 34, 40)) for z, g in ((-3.05, 1), (-1.75, -1), (-1.30, 1), (.0, -1), (.45, 1), (1.75, -1), (2.20, 1), (3.30, -1))]
                [d(s * .60, z, .90) for z in (-3.5, -1.52, .22, 1.98, 3.6)]
        else:
            for s in (-1, 1):
                for x in (.36, .86): [koltuk(ag, s * x, .90, z, g, yer, 0, renkli=(132, 34, 40)) for z, g in ((2.90, 1), (4.15, -1), (4.62, 1), (5.80, -1), (8.42, 1), (9.55, -1))]
                for z in (6.24, 8.0): d(s * .56, z, .90); ag.dort(V(s * .56, 1.0, z), V(s * w, 1.0, z), V(s * w, 1.95, z), V(s * .56, 1.95, z), V(0, 0, 1), renk((150, 160, 160), IC), r=.2)
                ag.kutu(V(s * .56, 1.95, 8.0), V(.13, .24, .10), (226, 176, 36), IC, r=.4)
        ln = (-3.5, 3.5) if orta else (2.6, 9.9); [ag.boru(V(s * .60, 2.35, ln[0]), V(s * .60, 2.35, ln[1]), .014, (150, 152, 154), 5, IC, r=.25, me=.7) for s in (-1, 1)]
    if not orta:                                                                         # surucu yeri: bolme, masa, koltuk
        yz = .875 if t.kip == 1 else .90; pz = 1.86; ag.dort(V(-w, yz, pz), V(-.36, yz, pz), V(-.36, y, pz), V(-w, y - .16, pz), V(0, 0, 1), renk((120, 122, 124), IC), r=.5); ag.dort(V(.36, yz, pz), V(w, yz, pz), V(w, y - .16, pz), V(.36, y, pz), V(0, 0, 1), renk((120, 122, 124), IC), r=.5); ag.dort(V(-.36, yz, pz), V(.36, yz, pz), V(.36, 1.75, pz), V(-.36, 1.75, pz), V(0, 0, 1), renk((96, 98, 100), IC), r=.4); ag.dort(V(-w, .80, .5), V(w, .80, .5), V(w, .80, pz), V(-w, .80, pz), V(0, 1, 0), renk((44, 46, 48), IC), r=.9)
        ag.ek([(-1.02, 1.36, .24), (1.02, 1.36, .24), (1.02, 1.52, .62), (-1.02, 1.52, .62), (.92, 1.50, .86), (-.92, 1.50, .86), (.92, .85, .90), (-.92, .85, .90)], [(0, 1, -.3)] * 4 + [(0, 1, .2)] * 2 + [(0, .1, 1)] * 2, [(.8, 0)] * 8, renk((30, 32, 34), IC), [(0, 1, 2), (0, 2, 3), (3, 2, 4), (3, 4, 5), (5, 4, 6), (5, 6, 7)]); ag.kutu(V(.25, 1.60, .66), V(.34, .20, .05), (24, 26, 28), IC, r=.3); ag.kutu(V(0, yz + .42, 1.42), V(.50, .10, .46), (32, 34, 40), IC, r=.9); ag.kutu(V(0, yz + .82, 1.68), V(.48, .72, .09), (32, 34, 40), IC, r=.9); ag.kutu(V(0, yz + .20, 1.44), V(.16, .40, .16), (50, 52, 54), IC)

def teker(ag, z, r, xs=.735, q=None, saydam=False):                                      # raylar uzerinde teker takimi
    q = (4, z, r, 0) if q is None else q
    for s in (-1, 1):
        x = s * xs; ag.boru(V(x - s * .065, r, z), V(x + s * .065, r, z), r, (96, 92, 88), 20, r=.32, me=.75, q=q); ag.daire(V(x + s * .065, r, z), V(s, 0, 0), V(0, 0, r), V(0, r, 0), renk((62, 60, 58), DUZ), 20, q=q); ag.daire(V(x + s * .069, r, z), V(s, 0, 0), V(0, 0, r * .62), V(0, r * .62, 0), renk((44, 43, 42), DUZ), 14, q=q)
        for k in range(6): w = k * np.pi / 3; ag.boru(V(x + s * .06, r + np.cos(w) * r * .42, z + np.sin(w) * r * .42), V(x + s * .085, r + np.cos(w) * r * .42, z + np.sin(w) * r * .42), .022, (110, 108, 104), 6, me=.5, kapak=True, q=q)
def boji(ag, z, r, ara, q0=None, eklem=None):
    for g in (-1, 1): teker(ag, z + g * ara / 2, r, q=None if eklem is None else (5, z + g * ara / 2, r, eklem))
    q = (0, 0, 0, 0) if eklem is None else (3, 1 if eklem > 0 else 0, .5, eklem)
    for s in (-1, 1): ag.kutu(V(s * .87, r + .03, z), V(.09, .16, ara + .35), (46, 45, 44), r=.7, q=q); ag.kutu(V(s * .86, r - .10, z), V(.05, .07, ara * .45), (112, 102, 84), r=.7, q=q); [ag.boru(V(s * .88, r + .02, z + g * .28), V(s * .88, r + .30, z + g * .28), .07, (58, 57, 56), 8, r=.6, q=q) for g in (-1, 1)]
    ag.kutu(V(0, r + .02, z), V(1.4, .22, .34), (44, 43, 42), r=.8, q=q)
def ayna_cubuk(ag, t):
    for s in (-1, 1): ag.boru(V(s * .92, 2.62, .46), V(s * 1.33, 2.52, .10), .016, SIY, 6); ag.kutu(V(s * 1.36, 2.28, .08), V(.20, .40, .09), SIY, r=.35); ag.dort(V(s * 1.36 - .085, 2.10, .127), V(s * 1.36 + .085, 2.10, .127), V(s * 1.36 + .085, 2.46, .127), V(s * 1.36 - .085, 2.46, .127), V(0, 0, 1), renk((150, 158, 164), DUZ), r=.05, m=.9)
def lens(ag, no, x, y, zf, a, b, seg=18, cik=.012, kosesi=False):                          # yuzeye oturan lamba; no: 0 far 1 kuyruk 2 fren 3 sol 4 sag sinyal
    e = .02; zx = (zf(abs(x) + e, y) - zf(abs(x) - e, y)) / (2 * e) * np.sign(x); zy = (zf(abs(x), y + e) - zf(abs(x), y - e)) / (2 * e); n = bir(V(zx, zy, -1)); X = bir(V(1, 0, zx)); Y = np.cross(X, n); Y = Y if Y[1] > 0 else -Y; m = V(x, y, zf(abs(x), y)) + n * cik
    ag.daire(m - n * .004, n, X * (a + .022), Y * (b + .022), renk((34, 35, 37), DUZ), seg); ag.daire(m, n, X * a, Y * b, (no / 16, 0, 0, LAMBA / 8), seg)

def pantograf(ag, z, y0, tip, far=False):
    r = (64, 66, 68); T = 5.485; ag.kutu(V(0, y0 + .10, z), V(1.3, .07, .10), r, yok='xX'); ag.kutu(V(0, y0 + .10, z + .75), V(1.3, .07, .10), r, yok='xX')
    for s in (-1, 1): ag.kutu(V(s * .5, y0 + .13, z + .37), V(.07, .07, .85), r); [ag.boru(V(s * .5, y0, z + q), V(s * .5, y0 + .10, z + q), .05, (126, 62, 40), 8, r=.3) for q in (0, .75)]
    if tip == 1:                                                                        # tek kollu
        k = V(0, y0 + (T - y0) * .47, z + 1.05); a = V(0, y0 + .18, z + .05); u = V(0, T - .10, z + .02); ag.boru(a, k, .042, r, 8, r1=.034); ag.boru(a + V(0, .02, .22), k + V(0, -.12, .05), .016, r, 6)
        for s in (-1, 1): ag.boru(k, u + V(s * .32, 0, 0), .022, r, 6, r1=.016)
        ag.boru(k - V(.1, 0, 0), k + V(.1, 0, 0), .05, r, 8, kapak=True); bz = z + .02
    else:                                                                               # makas (elmas) kollu
        for g in (-1, 1):
            for s in (-1, 1): a = V(s * .50, y0 + .18, z + .37 + g * .18); k = V(s * .56, y0 + (T - y0) * .50, z + .37 + g * .98); u = V(s * .40, T - .10, z + .37 + g * .10); ag.boru(a, k, .024, r, 6); ag.boru(k, u, .018, r, 6)
            ag.boru(V(-.56, y0 + (T - y0) * .5, z + .37 + g * .98), V(.56, y0 + (T - y0) * .5, z + .37 + g * .98), .020, r, 6); ag.boru(V(-.50, y0 + .18, z + .37 + g * .18), V(.56, y0 + (T - y0) * .5, z + .37 + g * .98), .012, r, 5)
        bz = z + .37
    for g in (-1, 1): ag.kutu(V(0, T, bz + g * .14), V(1.0, .035, .05), (40, 40, 42), r=.5); [ag.boru(V(s * .5, T, bz + g * .14), V(s * .80, T - .17, bz + g * .14), .016, r, 5) for s in (-1, 1)]
    for s in (-1, 1): ag.boru(V(s * .38, T - .08, bz - .14), V(s * .38, T - .08, bz + .14), .014, r, 5)

def cati(t, ag, orta, far):
    y = 3.35; g, k = (178, 174, 162), (104, 106, 108)
    if t.kip == 1:
        if orta: pantograf(ag, -.55, y + .02, 1, far); ag.pah(V(0, y - .03, 0), V(1.35, .10, 3.1), g, p=.03)
        else:
            ag.pah(V(0, y - .03, 3.9), V(1.30, .17, 1.5), g); ag.pah(V(0, y - .03, 5.9), V(1.26, .13, 1.9), k, r=.7); ag.pah(V(0, y - .03, 8.4), V(1.30, .18, 2.4), g); ag.pah(V(0, y - .03, 11.0), V(1.26, .13, 1.9), k, r=.7)
            if not far: [ag.kutu(V(0, y + .105, z), V(1.10, .02, .05), (60, 62, 64), yok='y') for z in np.arange(5.1, 6.75, .12)]; [ag.boru(V(s * .32, y + .14, 8.4 + q * .6), V(s * .32, y + .170, 8.4 + q * .6), .24, (70, 72, 74), 14, kapak=True) for s in (-1, 1) for q in (-1, 1)]
    else:
        y = 3.34
        if orta: pantograf(ag, -1.1, y + .02, 2, far); ag.pah(V(0, y - .03, 2.1), V(1.25, .32, 1.7), (118, 120, 122), p=.09); ag.pah(V(0, y - .03, -2.7), V(1.1, .20, 1.1), (66, 68, 70))
        else: ag.pah(V(0, y - .03, 3.4), V(1.25, .32, 1.9), (118, 120, 122), p=.09); ag.pah(V(0, y - .03, 6.4), V(1.15, .25, 2.1), (66, 68, 70), p=.07); ag.pah(V(0, y - .03, 9.0), V(1.0, .20, .9), (118, 120, 122), p=.07); (0 if far else [ag.kutu(V(s * .632, y + .13, z), V(.012, .13, .05), (58, 60, 62), yok='x' if s > 0 else 'X') for s in (-1, 1) for z in np.arange(2.7, 4.2, .11)])
        if not far: [ag.boru(V(s * .36, 3.32, z), V(s * .36, 3.40, z), .10, (60, 62, 64), 8, kapak=True) for s in (-1, 1) for z in ((-.0, 3.2) if orta else (1.9, 5.0))]

def koruk(t, ag, seg=9):                                                                 # orta parcanin iki ucunda
    h = t.hw(np.array([.35, .60, 2.80, 3.02, 3.18])) - .05; pr = [(-h[0], .38), (-h[1], .60), (-h[2], 2.80), (-h[3], 3.0), (-h[4] + .12, 3.13), (h[4] - .12, 3.13), (h[3], 3.0), (h[2], 2.80), (h[1], .60), (h[0], .38)]; pr = np.array(pr); o = V(0, 1.7); dn = bir(pr - o)
    for e, g in ((0, -1), (1, 1)):
        ez = g * (t.Lo / 2 + .175); P, N, Q = [], [], []
        for k in np.linspace(0, 1, seg * 2 + 1): i = int(round(k * seg * 2)); a = .0 if i % 2 else -.045; q = pr + dn * a; P.append([(x, y, ez + g * (k - .5) * .37) for x, y in q]); N.append([(d[0], d[1], 0) for d in dn]); Q.append([(3, e, k, ez)] * len(pr))
        P = np.array(P); M = norm(P); M = M * np.where((M * np.array(N)).sum(-1, keepdims=True) < 0, -1, 1); ag.izgara(P, np.tile(np.linspace(0, 1, seg * 2 + 1)[:, None, None], (1, len(pr), 2)), renk((20, 21, 23), KORUK), N=M, q=np.array(Q))
        zy = t.ozemin[0][2]; ag.dort(V(-.62, zy + .012, ez - .32), V(.62, zy + .012, ez - .32), V(.62, zy + .012, ez + .32), V(-.62, zy + .012, ez + .32), V(0, 1, 0), renk((120, 122, 124), IC), r=.4, m=.4, q=(3, e, .5, ez))

def uc(t, far):
    ag, cam, yer = Ag(), None if far else Ag(), []; zf = kabuk(t, ag, cam, False, far); cati(t, ag, False, far)
    if t.kip == 1:
        for s in (-1, 1): lens(ag, 0, s * .80, 1.035, zf, .155, .085, 8 if far else 22); lens(ag, 1, s * .545, 1.00, zf, .045, .045, 6 if far else 14)
        z = zf(.4, 2.82) + .055; ag.ek([(-.82, 2.71, z - .02), (.82, 2.71, z - .02), (.82, 2.925, z + .02), (-.82, 2.925, z + .02)], [(0, .1, -1)] * 4, [(1, 1), (0, 1), (0, 0), (1, 0)], (0, 0, 0, LED / 8), [(0, 1, 2), (0, 2, 3)])
        if not far:
            for s in (-1, 1): a = V(s * .10, 1.32, zf(.1, 1.32) - .02); b = V(s * .42, 2.12, zf(.42, 2.12) - .025); ag.boru(a, b, .010, SIY, 5); ag.boru(b + V(-s * .10, -.34, zf(.32, 1.78) - zf(.42, 2.12)), b + V(s * .08, .34, zf(.5, 2.46) - zf(.42, 2.12)), .012, SIY, 5)
            for s in (-1, 1): ag.kutu(V(s * 1.10, .40, 3.86), V(.035, .50, 2.26), (196, 189, 172), r=.55, yok='x' if s > 0 else 'X'); ag.kutu(V(s * .80, .45, 4.1), V(.40, .10, 3.1), KOYU)
            boji(ag, 4.1, .33, 1.8)
    else:
        for s in (-1, 1): lens(ag, 0, s * .70, 1.20, zf, .095, .095, 8 if far else 20); lens(ag, 1, s * .50, 1.17, zf, .04, .04, 6 if far else 12); ag.boru(V(s * .72, 3.20, .92), V(s * .72, 3.36, .92), .075, SIY, 8 if far else 14, kapak=True)
        z = zf(.4, 2.74) + .055; ag.ek([(-.36, 2.63, z - .02), (.74, 2.63, z - .02), (.74, 2.86, z + .02), (-.36, 2.86, z + .02)], [(0, .2, -1)] * 4, [(1, 1), (0, 1), (0, 0), (1, 0)], (0, 0, 0, LED / 8), [(0, 1, 2), (0, 2, 3)]); ag.ek([(-.74, 2.64, z - .02), (-.42, 2.64, z - .02), (-.42, 2.85, z + .02), (-.74, 2.85, z + .02)], [(0, .2, -1)] * 4, [(1, 1), (0, 1), (0, 0), (1, 0)], (.5, 0, 0, LED / 8), [(0, 1, 2), (0, 2, 3)])
        xs = np.linspace(-1.03, 1.03, 5 if far else 13); ty = ((.21, .06), (.25, .015), (.32, 0.), (.60, .0), (.78, .012), (.84, .04), (.875, .10), (.885, .19)); P = np.array([[(x, y, -.13 + .10 * (abs(x) / 1.03) ** 3 + e) for y, e in ty] for x in xs]); ag.izgara(P, np.full((P.shape[0] * len(ty), 2), (.50, 0)), renk((132, 134, 136), DUZ), dis=V(0, .5, 3.)); (0 if far else [ag.kutu(V(0, .56, -.135), V(.30, .012, .012), (70, 72, 74)), ag.kutu(V(0, .33, -.128), V(.42, .10, .02), (60, 62, 64))])
        for y, n in ((.22, -1),): ag.izgara(np.array([[(x, y, -.10 + .10 * (abs(x) / 1.03) ** 3), (x, y, .22)] for x in xs]), np.full((len(xs) * 2, 2), (.6, 0)), renk((118, 120, 122), DUZ), N=np.tile(V(0, n, 0), (len(xs), 2, 1)))
        for s in (-1, 1): ag.ek([(s * 1.03, .21, .03), (s * 1.03, .32, -.03), (s * 1.03, .60, -.03), (s * 1.03, .84, .01), (s * 1.03, .885, .16), (s * 1.045, .885, .20), (s * 1.045, .21, .42)], [(s, 0, 0)] * 7, [(.55, 0)] * 7, renk((126, 128, 130), DUZ), [(0, 1, 6), (1, 2, 6), (2, 3, 6), (3, 4, 6), (4, 5, 6)])
        if not far: ayna_cubuk(ag, t); a = V(.05, 1.44, zf(.05, 1.44) - .02); b = V(-.42, 2.05, zf(.42, 2.05) - .025); ag.boru(a, b, .010, SIY, 5); ag.boru(b + V(.10, -.36, zf(.32, 1.69) - zf(.42, 2.05)), b + V(-.06, .36, zf(.48, 2.41) - zf(.42, 2.05)), .012, SIY, 5); boji(ag, 2.75, .34, 1.8)
    if not far: kapilar(t, ag, cam); ic_mekan(t, ag, False, yer)
    return ag, cam, yer
def ortasi(t, far):
    ag, cam, yer = Ag(), None if far else Ag(), []; kabuk(t, ag, cam, True, far); cati(t, ag, True, far); koruk(t, ag, 2 if far else 9)
    if not far:
        ic_mekan(t, ag, True, yer)
        if t.kip == 1: [ag.kutu(V(s * 1.10, .40, 0), V(.035, .50, 2.55), (200, 193, 176), r=.55, yok='x' if s > 0 else 'X') for s in (-1, 1)]; boji(ag, 0, .33, 1.5)
        else: [boji(ag, g * (t.Lo / 2 + .175), .34, 1.8, eklem=g * (t.Lo / 2 + .175)) for g in (-1, 1)]
    return ag, cam, yer

B, J, o = b'', {'ag': [], 'yer': {}, 'olcu': {}}, 0
for t in (tfs(), duwag()):
    Y = []
    for ad, f in (('uc', uc), ('orta', ortasi)):
        for far in (0, 1):
            ag, cam, yer = f(t, far); Y += yer
            for k, a in (('govde', ag), ('cam', cam)):
                if a is None: continue
                b, nv, ni = a.bitir(); z = zlib.compress(b, 9); J['ag'].append([t.ad, ad, far, k, nv, ni, o, len(z), len(b)]); B += z; o += len(z); print(t.ad, ad, 'uzak' if far else 'yakin', k, nv, 'kose', ni // 3, 'ucgen')
    J['yer'][t.ad] = Y; J['olcu'][t.ad] = {'uc': t.L + .175, 'orta': t.Lo / 2 + .175, 'boji': 4.1 if t.kip == 1 else 2.75, 'kapi': [[a, b] for a, b, *_ in t.kapi], 'zemin': t.kapi[0][2], 'en': t.w0}
s = json.dumps(J, separators=(',', ':')).encode(); s += b' ' * (-len(s) % 4)
open(f'{OUT}/tram_arac.bin', 'wb').write(struct.pack('<i', len(s)) + s + B); print('tram_arac.bin', round((len(s) + len(B)) / 1024), 'KB, oturacak yer', {k: len(v) for k, v in J['yer'].items()})
