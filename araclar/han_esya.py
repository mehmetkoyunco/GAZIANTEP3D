# Carsidaki mallar ve esyalar: her biri bir kez cizilir, oyunda cok kez dizilir. Yerel eksen: x sag, y yukari, z sokaga dogru; olculer metre.
# boya (CUSTOM1.a): 0 kendi rengi, 1 dizilirken verilen renkle carpilir
import math
import numpy as np
from han_ag import *
BAKIR, PIRINC, KALAY, KARARMIS = (.90, .53, .37), (.84, .64, .34), (.72, .71, .68), (.42, .24, .17)
UU = lambda u, v: (u / OLCEK, v / OLCEK)
KAL = {}
def kalip(uzak=26., yakin=11., golge=False):
    def f(fn): KAL[fn.__name__.strip('_')] = dict(fn=fn, uzak=uzak, yakin=yakin * .62, golge=golge); return fn
    return f


def torna(g, prof, seg, renk, kat=DUZ, boya=0., merkez=(0, 0, 0), ks='y', uv=None, puruz=.3, metal=0., ozel=0., oyn=0., toh=0, olc=(1., 1.)):
    """prof [(yaricap, boy)...] eksen cevresinde doner; uv: (cevrede tekrar, v0, v1) birim doku; verilmezse metre"""
    p = np.array(prof, float); m, n = len(p), seg + 1; a = np.linspace(0, 2 * np.pi, n); R = np.repeat(p[:, :1], n, 1); H = np.repeat(p[:, 1:], n, 1)
    if oyn: r = np.random.default_rng(toh); e = r.normal(0, oyn, (m, seg)); R = R * (1 + np.c_[e, e[:, :1]]); H = H + np.c_[e, e[:, :1]] * R * .5
    t = np.gradient(p, axis=0) if m > 2 else np.repeat(p[1:] - p[:1], 2, 0); nr, nh = t[:, 1], -t[:, 0]; l = np.hypot(nr, nh) + 1e-9; nr, nh = nr / l, nh / l
    c, s = np.cos(a), np.sin(a); X, Z = R * c * olc[0], R * s * olc[1]; NX, NZ, NY = nr[:, None] * c, nr[:, None] * s, np.repeat(nh[:, None], n, 1); y = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
    if uv: Us = np.stack([np.repeat((a / (2 * np.pi) * uv[0])[None], m, 0), np.repeat((uv[2] + (uv[1] - uv[2]) * y / y[-1])[:, None], n, 1)], -1) / OLCEK
    else: Us = np.stack([np.repeat((a * p[:, 0].max())[None], m, 0), -np.repeat(y[:, None], n, 1)], -1) / OLCEK
    P = np.stack([X, H, Z], -1).reshape(-1, 3); N = np.stack([NX, NY, NZ], -1).reshape(-1, 3)
    if ks == 'z': P = P[:, [0, 2, 1]] * [1, -1, 1]; N = N[:, [0, 2, 1]] * [1, -1, 1]
    if ks == 'x': P = P[:, [1, 0, 2]] * [1, -1, 1]; N = N[:, [1, 0, 2]] * [1, -1, 1]
    i = (np.arange(m - 1)[:, None] * n + np.arange(seg)[None]).ravel(); T = np.concatenate([np.stack([i, i + 1, i + n], -1), np.stack([i + 1, i + n + 1, i + n], -1)]); ham(g, P + np.asarray(merkez, float), N, Us.reshape(-1, 2), T, renk, kat, boya, puruz, metal, ozel)
def ham(g, P, N, U, T, renk, kat=DUZ, boya=0., puruz=.6, metal=0., ozel=0.):
    P, N, T = np.asarray(P, np.float32), np.asarray(N, np.float32), np.asarray(T, np.int64); w = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); ok = np.linalg.norm(w, axis=1) > 1e-10; T, w = T[ok], w[ok]; k = (w * N[T].sum(1)).sum(1) > 0; T[k] = T[k][:, [0, 2, 1]]
    m = len(P); C = np.zeros((m, 4), np.float32); C[:, :3] = np.asarray(renk, np.float32) * (1 if kat == DUZ else .8); C[:, 3] = boya; g.P.append(P); g.N.append(N); g.U.append(np.asarray(U, np.float32)); g.C.append(C); metal = g.kir if metal == 0 and kat != DUZ else metal
    g.K.append(np.tile(np.array([KAT.get(kat, kat), round(puruz * 255), round(metal * 255), round(ozel * 255)], np.uint8), (m, 1))); g.T.append(T + g.n); g.n += m
def hortum(g, nok, r, seg, renk, kat=DUZ, boya=0., puruz=.3, metal=0., ozel=0.):
    """egri boyunca yuvarlak boru; r: sayi ya da her nokta icin"""
    p = np.array(nok, float); m = len(p); r = np.broadcast_to(np.asarray(r, float), (m,)); t = np.gradient(p, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-9; y = np.array([0, 0, 1.]) if abs(t[:, 2]).max() < .9 else np.array([1., 0, 0]); A = np.cross(t, y); A /= np.linalg.norm(A, axis=1, keepdims=True) + 1e-9; B = np.cross(t, A); a = np.linspace(0, 2 * np.pi, seg + 1); N = A[:, None] * np.cos(a)[None, :, None] + B[:, None] * np.sin(a)[None, :, None]; P = p[:, None] + N * r[:, None, None]; n = seg + 1
    i = (np.arange(m - 1)[:, None] * n + np.arange(seg)[None]).ravel(); T = np.concatenate([np.stack([i, i + 1, i + n], -1), np.stack([i + 1, i + n + 1, i + n], -1)]); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]; U = np.stack([np.repeat((a * r.max())[None], m, 0), np.repeat(L[:, None], n, 1)], -1) / OLCEK; ham(g, P.reshape(-1, 3), N.reshape(-1, 3), U.reshape(-1, 2), T, renk, kat, boya, puruz, metal, ozel)
def kt(g, c, b, renk, kat=DUZ, X=(1, 0, 0), Y=(0, 1, 0), boya=0., puruz=.7, metal=0., ozel=0., boyuna=False):
    n0 = len(g.U); g.kutu(c, b, X=X, Y=Y, kat=kat, renk=renk, alt=True, ao=boya, puruz=puruz, metal=metal, isik=ozel)
    if boyuna: g.U[n0:] = [u[:, ::-1].copy() for u in g.U[n0:]]
def bez(g, w, h, renk, kat=DUZ, boya=0., dal=.03, nx=8, ny=6, say=2.5, uvs=None, y0=0., z0=0., puruz=.95, kiv=0., iki=True):
    """asili kumas: ustu y0'da, asagi h kadar iner; dalgali. uvs: (u0, v0, u1, v1) birim"""
    u, v = np.meshgrid(np.linspace(0, 1, nx + 1), np.linspace(0, 1, ny + 1)); f = say * 2 * np.pi; X = (u - .5) * w; Yy = y0 - v * h; Z = z0 + dal * np.sin(u * f + .6) * (.35 + .65 * v) + kiv * v * v; dx = np.cos(u * f + .6) * f / w * dal * (.35 + .65 * v); N = np.stack([-dx, np.zeros_like(X), np.ones_like(X)], -1); N /= np.linalg.norm(N, axis=-1, keepdims=True); q = uvs or (0, 0, w, h); U = np.stack([q[0] + (q[2] - q[0]) * u, q[1] + (q[3] - q[1]) * v], -1) / OLCEK; n = nx + 1; i = (np.arange(ny)[:, None] * n + np.arange(nx)[None]).ravel(); T = np.concatenate([np.stack([i, i + 1, i + n], -1), np.stack([i + 1, i + n + 1, i + n], -1)]); P = np.stack([X, Yy, Z], -1).reshape(-1, 3)
    for s in ((1, -1) if iki else (1,)): ham(g, P + [0, 0, .002 * s], N.reshape(-1, 3) * s, U.reshape(-1, 2), T, renk, kat, boya, puruz, 0., KUMAS)


# ---------------------------------------------------------------- bakir isleri
def _disk(g, seg, q, kad, boya=1.):                    # islemeli tepsi: ortadan kenara halkalar; q: cesit dokusundaki yeri
    R = [0, .45, .86, .93, 1.0, 1.0][:]; Z = [0, 0, 0, .012, .075, .06]; a = np.linspace(0, 2 * np.pi, seg + 1); P, N, U = [], [], []; nz = [(0, 1), (0, 1), (-.10, 1), (-.7, .7), (-.7, .7), (1, .1)]
    for r, z, (nr, nn) in zip(R, Z, nz): P.append(np.stack([r * np.cos(a), r * np.sin(a), np.full_like(a, z)], -1)); N.append(np.stack([nr * np.cos(a), nr * np.sin(a), np.full_like(a, nn)], -1)); U.append(np.stack([q[0] + .247 * r * np.cos(a), q[1] - .247 * r * np.sin(a)], -1) / OLCEK)
    n = seg + 1; i = (np.arange(len(R) - 1)[:, None] * n + np.arange(seg)[None]).ravel(); T = np.concatenate([np.stack([i, i + 1, i + n], -1), np.stack([i + 1, i + n + 1, i + n], -1)]); N = np.concatenate(N); N /= np.linalg.norm(N, axis=1, keepdims=True); ham(g, np.concatenate(P), N, np.concatenate(U), T, (1, 1, 1), 'cesit', boya, 1., .15)
@kalip(38, 14)
def tepsi(g, q): _disk(g, 28 if q else 12, (.75, .25), 1)
@kalip(38, 14)
def tepsi_(g, q): _disk(g, 28 if q else 12, (.25, .75), 1)
KAL['tepsi2'] = dict(fn=tepsi_, uzak=38, yakin=9, golge=False)
@kalip(24, 9)
def ibrik(g, q):
    s = 18 if q else 7; torna(g, [(0, 0), (.055, 0), (.06, .012), (.042, .03), (.05, .04)], s, (1, 1, 1), 'dovme', 1.); torna(g, [(.05, .04), (.078, .075), (.095, .12), (.09, .17), (.062, .215)], s, (1, 1, 1), 'oyma', 1., uv=(1.5, .24, .76)); torna(g, [(.062, .215), (.036, .25), (.03, .285), (.046, .315), (.048, .325), (.036, .34), (.018, .355), (.008, .365), (.013, .378), (0, .388)], s, (1, 1, 1), 'dovme', 1.)
    hortum(g, [(.085, .12, 0), (.125, .15, 0), (.145, .21, 0), (.175, .262, 0)], [.018, .014, .010, .008], 7 if q else 4, (1, 1, 1), 'dovme', 1.); hortum(g, [(-.044, .315, 0), (-.095, .315, 0), (-.128, .26, 0), (-.122, .18, 0), (-.088, .125, 0)], .008, 6 if q else 3, (1, 1, 1), 'dovme', 1.)
@kalip(28, 10)
def gugum(g, q):
    s = 20 if q else 8; torna(g, [(0, 0), (.115, 0), (.122, .02), (.135, .06)], s, (1, 1, 1), 'dovme', 1.); torna(g, [(.135, .06), (.158, .13), (.162, .19), (.138, .265), (.085, .325)], s, (1, 1, 1), 'oyma', 1., uv=(2, .0, .76)); torna(g, [(.085, .325), (.056, .36), (.052, .42), (.066, .47), (.078, .48), (.066, .475), (.045, .42), (0, .40)], s, (1, 1, 1), 'dovme', 1.)
    for i in (-1, 1): hortum(g, [(i * .05, .44, 0), (i * .12, .45, 0), (i * .175, .38, 0), (i * .165, .29, 0), (i * .135, .25, 0)], .010, 6 if q else 3, (1, 1, 1), 'dovme', 1.)
@kalip(20, 8)
def cezve(g, q): s = 16 if q else 7; torna(g, [(0, 0), (.05, 0), (.058, .012), (.056, .035), (.045, .062), (.038, .078)], s, (1, 1, 1), 'oyma', 1., uv=(1, .24, .74)); torna(g, [(.038, .078), (.044, .092), (.054, .102), (.05, .10), (.036, .08), (.05, .03), (0, .015)], s, (1, 1, 1), 'dovme', 1.); hortum(g, [(.045, .088, 0), (.10, .115, 0), (.21, .150, 0)], [.006, .007, .010], 6 if q else 3, (.86, .63, .30), 'dovme', 0.)
@kalip(22, 9)
def sahan(g, q): s = 20 if q else 8; torna(g, [(0, 0), (.045, 0), (.05, .014), (.088, .035), (.108, .062)], s, (1, 1, 1), 'dovme', 1.); torna(g, [(.108, .062), (.112, .068), (.104, .078), (.088, .102), (.055, .136), (.022, .152)], s, (1, 1, 1), 'oyma', 1., uv=(1.5, .24, .76)); torna(g, [(.022, .152), (.010, .160), (.019, .176), (.012, .190), (0, .194)], s, (1, 1, 1), 'dovme', 1.)
@kalip(20, 8)
def tas(g, q): s = 16 if q else 7; torna(g, [(0, 0), (.05, 0), (.06, .01), (.098, .048), (.116, .082)], s, (1, 1, 1), 'oyma', 1., uv=(1.5, .24, .74)); torna(g, [(.116, .082), (.109, .080), (.09, .046), (.05, .016), (0, .012)], s, (.80, .79, .76), 'dovme', 0.)
@kalip(26, 10)
def semaver(g, q):
    s = 20 if q else 8; torna(g, [(0, 0), (.115, 0), (.122, .022), (.075, .05), (.062, .09), (.10, .13)], s, (1, 1, 1), 'dovme', 1.); torna(g, [(.10, .13), (.130, .20), (.136, .30), (.126, .38), (.10, .42)], s, (1, 1, 1), 'oyma', 1., uv=(2, .24, .99)); torna(g, [(.10, .42), (.062, .44), (.05, .50), (.068, .53), (.058, .555), (0, .56)], s, (1, 1, 1), 'dovme', 1.); hortum(g, [(0, .20, .13), (0, .195, .185), (0, .165, .195)], [.012, .010, .007], 6 if q else 4, (1, 1, 1), 'dovme', 1.)
    for i in (-1, 1): hortum(g, [(i * .125, .36, 0), (i * .19, .36, 0), (i * .195, .28, 0), (i * .137, .27, 0)], .010, 6 if q else 3, (.35, .22, .14), DUZ, 0., .5)
    torna(g, [(0, .56), (.05, .56), (.072, .60), (.065, .65), (.03, .68), (.012, .70), (0, .705)], s, (1, 1, 1), 'dovme', 1.)
@kalip(34, 12, True)
def kazan(g, q):
    s = 24 if q else 10; torna(g, [(0, 0), (.18, .005), (.268, .06), (.30, .15), (.292, .24), (.272, .30), (.30, .325)], s, (1, 1, 1), 'dovme', 1., uv=(3, 0, 1)); torna(g, [(.30, .325), (.285, .318), (.262, .29), (.275, .2), (.25, .09), (.15, .03), (0, .025)], s, (.62, .60, .57), 'dovme', 0.)
    for i in (-1, 1): a = np.linspace(-.2, math.pi + .2, 8 if q else 4); hortum(g, [(i * (.29 + .035 * math.sin(t)), .265 + .02 * math.sin(t), .055 * math.cos(t)) for t in a], .010, 6 if q else 3, (.30, .20, .15), DUZ, 0., .45, .8)
@kalip(26, 10)
def vazo(g, q): s = 18 if q else 7; torna(g, [(0, 0), (.055, 0), (.06, .012), (.032, .04), (.05, .10)], s, (1, 1, 1), 'dovme', 1.); torna(g, [(.05, .10), (.074, .16), (.076, .22), (.05, .285)], s, (1, 1, 1), 'oyma', 1., uv=(1.5, .24, .99)); torna(g, [(.05, .285), (.030, .33), (.030, .375), (.055, .42), (.046, .418), (.02, .36), (0, .33)], s, (1, 1, 1), 'dovme', 1.)
@kalip(20, 8)
def havan(g, q): s = 16 if q else 7; torna(g, [(0, 0), (.05, 0), (.052, .012), (.036, .03), (.05, .07), (.062, .125), (.068, .13), (.058, .128), (.042, .06), (0, .05)], s, (1, 1, 1), 'dovme', 1.); hortum(g, [(0, .06, 0), (.045, .16, .01), (.06, .20, .015)], [.012, .008, .014], 6 if q else 4, (1, 1, 1), 'dovme', 1.)
@kalip(22, 8)
def caytakim(g, q):
    torna(g, [(0, 0), (.15, 0), (.165, .014), (.16, .016), (0, .006)], 20 if q else 8, (1, 1, 1), 'dovme', 1.)
    for k in range(5): a = k * 1.257; torna(g, [(0, .006), (.02, .008), (.027, .03), (.024, .048), (.029, .056), (.022, .05), (0, .02)] if q else [(.02, .006), (.028, .055), (0, .04)], 10 if q else 5, (1, 1, 1), 'oyma', 1., (.095 * math.cos(a), 0, .095 * math.sin(a)), uv=(1, .24, .5))
@kalip(26, 9)
def takipano(g, q):                                     # kadife pano ustunde gumus kolyeler
    e = -.20; Y = (0, math.cos(e), math.sin(e)); f = lambda x, y, z=0.: (x, .015 + y * Y[1] - z * Y[2], .06 + y * Y[2] + z * Y[1] - .02)
    kt(g, f(0, .18, 0), (.30, .36, .02), (1, 1, 1), DUZ, Y=Y, boya=1., puruz=.95); kt(g, (0, .012, .03), (.24, .024, .14), (.30, .19, .12), 'ahsap')
    for i in range(5):
        x = -.112 + i * .056; b = .20 + .06 * ((i * 7) % 3) / 2; m = [(.93, .92, .90), (.95, .80, .48), (.90, .89, .87)][i % 3]; t = np.linspace(0, math.pi, 9 if q else 4)
        if q: hortum(g, [f(x - .024 * math.cos(v), .335 - b * math.sin(v) ** 1.4, .014) for v in t], .0030, 4, m, DUZ, 0., .28, .9); torna(g, [(0, -.016), (.012, -.006), (.013, .004), (0, .014)], 6, m, DUZ, 0., f(x, .335 - b - .012, .016), puruz=.22, metal=.9); torna(g, [(0, -.006), (.006, 0), (0, .006)], 5, [(.10, .42, .52), (.62, .08, .10), (.12, .22, .58), (.10, .40, .22), (.55, .20, .52)][i], DUZ, 0., f(x, .335 - b - .012, .028), puruz=.15)
        else: kt(g, f(x, .335 - b * .5, .012), (.030, b, .004), tuple(.55 * v for v in m), DUZ, Y=Y, puruz=.4, metal=.5)
@kalip(26, 8)
def takitabla(g, q):                                    # kadife tablada sira sira yuzuk ve kupe
    e = .32; X, Z = (1, 0, 0), (0, math.sin(e), math.cos(e)); f = lambda x, z, y=0.: (x, .055 - z * math.sin(e) + y * math.cos(e), z * math.cos(e) + y * math.sin(e))
    kt(g, f(0, 0, 0), (.33, .022, .23), (1, 1, 1), DUZ, Y=(0, math.cos(e), math.sin(e)), boya=1., puruz=.95); [kt(g, f(s * .165, 0, .006), (.012, .036, .24), (.34, .22, .14), DUZ, Y=(0, math.cos(e), math.sin(e))) for s in (-1, 1)]; kt(g, (0, .02, -.06), (.28, .04, .08), (.30, .19, .12), DUZ)
    for r in range(4):
        z = -.080 + r * .053
        if not q: kt(g, f(0, z, .014), (.28, .010, .012), (.62, .60, .56), DUZ, Y=(0, math.cos(e), math.sin(e)), puruz=.4, metal=.6); continue
        for i in range(7):
            x = -.129 + i * .043; m = (.94, .93, .91) if (r + i) % 4 else (.95, .78, .42); t = np.linspace(-.5, math.pi + .5, 6); hortum(g, [f(x + .0105 * math.cos(v), z, .013 + .0105 * math.sin(v)) for v in t], .0022, 3, m, DUZ, 0., .25, .9); kt(g, f(x, z, .027), (.009, .007, .008), [(.62, .06, .08), (.08, .36, .46), (.92, .92, .92), (.08, .30, .16), (.10, .14, .46)][(r * 3 + i) % 5], DUZ, Y=(0, math.cos(e), math.sin(e)), puruz=.12)
@kalip(34, 12)
def mozaik(g, q):                                       # renkli camli kandil
    s = 14 if q else 7; a = np.linspace(-1.35, 1.25, 9 if q else 5)         # cam taneleri: kusak kusak koyu, acik, sicak
    for i, (t, u) in enumerate(zip(a, a[1:])): r = [(.50, .50, .50), (.36, .36, .36), (.62, .60, .52), (.30, .32, .36)][i % 4]; torna(g, [(.105 * math.cos(v), .15 + .115 * math.sin(v)) for v in (t, u)], s, r, DUZ, .9 if i % 4 != 2 else .35, puruz=.25, ozel=AMPUL)
    torna(g, [(.036, .262), (.045, .275), (.012, .30), (.004, .34), (.004, .60)], s, (.55, .40, .20), DUZ, 0., puruz=.35, metal=.9); torna(g, [(0, .0), (.02, .02), (.028, .042)], s, (.55, .40, .20), DUZ, 0., puruz=.35, metal=.9)
# ---------------------------------------------------------------- baharat, kuruyemis
def _yigin(g, r, y, h, s, kat, boya=1., oyn=.03): torna(g, [(r, y), (r * .82, y + h * .30), (r * .52, y + h * .68), (r * .22, y + h * .93), (0, y + h)], s, (1, 1, 1), kat, boya, oyn=oyn, toh=3)
def _cuval(g, q, kat):
    s = 14 if q else 7; torna(g, [(0, 0), (.20, 0), (.242, .05), (.262, .18), (.262, .34), (.245, .47), (.238, .52)], s, (1, 1, 1), 'cuval', 0., oyn=.035, toh=1); torna(g, [(.238, .52), (.272, .53), (.288, .565), (.272, .60), (.236, .60), (.214, .565)], s, (1.1, 1.08, 1.02), 'cuval', 0., oyn=.03, toh=2); _yigin(g, .246, .546, .135, s, kat)
@kalip(40, 13, True)
def cuval(g, q): _cuval(g, q, 'tane')
@kalip(40, 13, True)
def cuval_f(g, q): _cuval(g, q, 'fistik')
@kalip(34, 11)
def kova(g, q): s = 16 if q else 8; torna(g, [(0, 0), (.108, 0), (.112, .01), (.134, .235), (.146, .236), (.147, .256), (.134, .256), (.130, .235)], s, (.93, .93, .91), DUZ, 0., puruz=.35); _yigin(g, .130, .238, .095, s, 'tane')
@kalip(34, 11)
def kova_f(g, q): s = 16 if q else 8; torna(g, [(0, 0), (.108, 0), (.112, .01), (.134, .235), (.146, .236), (.147, .256), (.134, .256), (.130, .235)], s, (.93, .93, .91), DUZ, 0., puruz=.35); _yigin(g, .130, .238, .035, s, 'fistik')
def _kasa(g, q, kat, w=.46, d=.40, h=.15):
    for x, b in ((0, 0),): pass
    kt(g, (0, .012, 0), (w, .02, d), (.95, .80, .62), 'ahsap'); [kt(g, (i * (w / 2 - .009), h / 2 + .01, 0), (d, h, .018), (.98, .82, .64), 'ahsap', X=(0, 0, 1), boyuna=True) for i in (-1, 1)]; [kt(g, (0, h / 2 + .01, i * (d / 2 - .009)), (w, h, .018), (.98, .82, .64), 'ahsap', boyuna=True) for i in (-1, 1)]
    n = 8 if q else 3; x, z = np.meshgrid(np.linspace(-1, 1, n + 1), np.linspace(-1, 1, n + 1)); H = h - .015 + .07 * (1 - x * x) ** .7 * (1 - z * z) ** .7 + np.random.default_rng(5).normal(0, .004, x.shape) * (abs(x) < .99) * (abs(z) < .99); X, Z = x * (w / 2 - .02), z * (d / 2 - .02); gz, gx = np.gradient(H, Z[1, 0] - Z[0, 0], X[0, 1] - X[0, 0]); N = np.stack([-gx, np.ones_like(H), -gz], -1); N /= np.linalg.norm(N, axis=-1, keepdims=True); m = n + 1; i = (np.arange(n)[:, None] * m + np.arange(n)[None]).ravel(); ham(g, np.stack([X, H, Z], -1).reshape(-1, 3), N.reshape(-1, 3), np.stack([X, Z], -1).reshape(-1, 2) / OLCEK, np.concatenate([np.stack([i, i + 1, i + m], -1), np.stack([i + 1, i + m + 1, i + m], -1)]), (1, 1, 1), kat, 1.)
@kalip(36, 12)
def kasa(g, q): _kasa(g, q, 'tane')
@kalip(36, 12)
def kasa_f(g, q): _kasa(g, q, 'fistik')
def _dizi(g, q, kat, r0, tip, n=22, L=1.0):                 # ipe dizili kurutmalik: ortada dolu gobek, cevresinde kabuklar
    r = np.random.default_rng(len(kat)); m = 15 if q else 8; y = -np.linspace(.06, L, m); e = r0 * (.80 + .30 * r.random(m)); e[0] *= .3; e[-1] *= .35; torna(g, [(a, b) for a, b in zip(e, y)][::-1], 7 if q else 5, (.62, .60, .60) if q else (.95, .95, .95), kat, 0., oyn=.14, toh=4); hortum(g, [(0, .16, 0), (0, -.08, 0)], .004, 3, (.85, .82, .74), DUZ, 0., .9)
    if not q: return
    for i in range(n * 3):                                    # kabuk: agzi disa bakan kucuk kulah
        a, b = r.random() * 6.283, -.08 - (L - .12) * (i + r.random()) / (n * 3); D = dz(math.cos(a), r.uniform(-.75, .25), math.sin(a)); D /= np.linalg.norm(D); X = np.cross(D, (0, 1, 0)); X /= np.linalg.norm(X); Yy = np.cross(D, X); c = dz(0, b, 0) + D * r0 * .55; l, w = r0 * r.uniform(.75, 1.15), r0 * r.uniform(.40, .60); k = 6; t = np.linspace(0, 2 * np.pi, k + 1); u0, v0 = r.random(2); ag_ = [c + (X * math.cos(q_) + Yy * math.sin(q_)) * w * r.uniform(.8, 1.2) + D * l * (1 if tip else r.uniform(.8, 1.1)) for q_ in t[:-1]]; ag_.append(ag_[0])
        P = [c] + ag_; N = [-D] + [(p - c - D * ((p - c) @ D)) / (np.linalg.norm(p - c - D * ((p - c) @ D)) + 1e-9) for p in ag_]; U = [UU(u0 / 1.5 * 1.5, v0)] + [UU(u0 + .08 * math.cos(q_), v0 + .08 * math.sin(q_)) for q_ in t]; ham(g, P, N, U, [(0, j + 1, j + 2) for j in range(k)], (1.12, 1.08, 1.05), kat); ham(g, [c + D * l * .45] + ag_, [D] * (k + 2), U, [(0, j + 1, j + 2) for j in range(k)], (.55, .50, .46) if tip else (.95, .92, .88), kat)
@kalip(60, 9)
def dizi_biber(g, q): _dizi(g, q, 'biber', .062, 1)
@kalip(60, 9)
def dizi_patlican(g, q): _dizi(g, q, 'patlican', .066, 1)
@kalip(60, 9)
def dizi_kabak(g, q): _dizi(g, q, 'kabak', .072, 0)
@kalip(20, 8)
def kavanoz(g, q): s = 12 if q else 6; torna(g, [(0, 0), (.042, 0), (.046, .008), (.046, .105), (.036, .125)], s, (.80, .80, .80), DUZ, 1., puruz=.10); torna(g, [(.040, .122), (.040, .145), (0, .147)], s, (.62, .12, .08), DUZ, 0., puruz=.35, metal=.4)
@kalip(20, 8)
def sise(g, q): s = 10 if q else 6; torna(g, [(0, 0), (.034, 0), (.036, .006), (.036, .15), (.026, .185), (.013, .205), (.013, .245)], s, (.80, .80, .80), DUZ, 1., puruz=.08); torna(g, [(.015, .240), (.015, .265), (0, .266)], s, (.80, .66, .30), DUZ, 0., puruz=.35, metal=.5); torna(g, [(.0365, .045), (.0365, .115)], s, (.92, .88, .76), DUZ, 0., puruz=.8)
@kalip(20, 8)
def paket(g, q):
    kt(g, (0, .085, 0), (.11, .17, .06), (1, 1, 1), DUZ, boya=1., puruz=.55); dq = lambda x0, x1, y0, y1, r, z=.0304, b=0.: g.ekle(np.array([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)]), (0, 0, 1), [(0, 0)] * 4, DUZ, r, b, puruz=.6, isik=0.)
    dq(-.040, .040, .035, .125, (.92, .88, .76)); dq(-.055, .055, .138, .150, (.92, .88, .76))
    if q: dq(-.030, .030, .098, .112, (.16, .10, .07), .0308); dq(-.024, .024, .084, .090, (.30, .22, .16), .0308); dq(-.024, .018, .074, .079, (.30, .22, .16), .0308); dq(-.013, .013, .043, .066, (1, 1, 1), .0308, 1.)
@kalip(26, 10)
def zeytin(g, q): s = 18 if q else 8; torna(g, [(0, 0), (.15, 0), (.155, .01), (.165, .20), (.178, .202), (.178, .22), (.166, .22), (.162, .19)], s, (.20, .36, .62), DUZ, 0., puruz=.4); _yigin(g, .163, .188, .03, s, 'fistik', 1., .01)
@kalip(24, 10)
def peynir(g, q):
    s = 18 if q else 8; r = np.random.default_rng(6)
    for i in range(3): x, z = r.normal(0, .012, 2); torna(g, [(0, i * .072), (.118, i * .072), (.126, i * .072 + .012), (.126, i * .072 + .054), (.116, i * .072 + .068), (0, i * .072 + .068)], s, (.96, .93, .82), DUZ, 0., (x, 0, z), puruz=.55, oyn=.01, toh=i)
@kalip(26, 10)
def sabun(g, q):
    r = np.random.default_rng(7); n = (4, 3, 5) if q else (2, 1, 2)
    for k in range(n[2]):
        for i in range(n[0]):
            for j in range(n[1]):
                if k > 2 and r.random() < .35: continue
                a, b = .36 / n[0], .24 / n[1]; h = .25 / n[2]; kt(g, ((i - (n[0] - 1) / 2) * a + r.normal(0, .002), h * (k + .5), (j - (n[1] - 1) / 2) * b), (a * .93, h * .94, b * .93), tuple(np.array((1, 1, 1)) * r.uniform(.86, 1.)), DUZ, boya=1., puruz=.6)
@kalip(26, 10)
def teneke(g, q): kt(g, (0, .17, 0), (.23, .34, .23), (.80, .80, .78), 'sac', boya=1.); kt(g, (0, .17, .1165), (.17, .22, .002), (.90, .84, .60), DUZ, puruz=.5); torna(g, [(.035, .34), (.035, .355), (0, .356)], 10 if q else 5, (.75, .12, .08), DUZ, 0., puruz=.4)
# ---------------------------------------------------------------- yemeni, ahsap
def _ayak(g, q, x0, boya=1.):
    m, k = (10, 8) if q else (5, 4); t = np.linspace(0, 1, m); W = .042 * np.sin(np.pi * np.clip(t * .86 + .13, 0, 1)) ** .55 * (1 + .25 * np.sin(t * 5.2 - 1.4)); H = .072 - .036 * t + .010 * np.sin(t * 6); W[-1] = .004; H[-1] = .018; yk_ = .035 * np.clip(t - .72, 0, 1) ** 2 * 9; a = np.linspace(0, np.pi, k); P = np.stack([x0 + W[:, None] * np.cos(a), yk_[:, None] + H[:, None] * np.sin(a) ** .75, np.repeat((-.135 + .27 * t)[:, None], k, 1)], -1); gx = np.gradient(P, axis=0); gy = np.gradient(P, axis=1); N = np.cross(gx, gy); N /= np.linalg.norm(N, axis=-1, keepdims=True) + 1e-9; o = P.mean((0, 1)) - [0, .03, 0]; N *= np.sign((N * (P - o)).sum(-1, keepdims=True)); i = (np.arange(m - 1)[:, None] * k + np.arange(k - 1)[None]).ravel()
    ham(g, P.reshape(-1, 3), N.reshape(-1, 3), np.zeros((m * k, 2)), np.concatenate([np.stack([i, i + 1, i + k], -1), np.stack([i + 1, i + k + 1, i + k], -1)]), (1, 1, 1), DUZ, boya, .38); d = np.linspace(0, 2 * np.pi, 11 if q else 7)[:-1]; g.ekle([(x0 + .026 * math.cos(v), .0745 - .010 * math.sin(v) * 1. - (.012 if math.sin(v) > 0 else 0), -.075 + .052 * math.sin(v)) for v in d], (0, 1, .12), [(0, 0)] * len(d), DUZ, (.13, .08, .05), 0., puruz=.9)
    s = [(x0 + W[j] * 1.08, yk_[j] - .004, -.135 + .27 * t[j]) for j in range(m)] + [(x0 - W[j] * 1.08, yk_[j] - .004, -.135 + .27 * t[j]) for j in range(m)][::-1]; g.ekle(s, (0, -1, 0), [(0, 0)] * len(s), DUZ, (.52, .36, .22), 0., puruz=.8)
@kalip(26, 9)
def yemeni(g, q): _ayak(g, q, -.05); _ayak(g, q, .05)
@kalip(26, 9)
def yemeni_as(g, q):                                            # topugundan ipe asili cift
    n0 = len(g.P); _ayak(g, q, -.045); _ayak(g, q, .045)
    for i in range(n0, len(g.P)): p, n = g.P[i], g.N[i]; g.P[i] = np.stack([p[:, 0], -p[:, 2] - .15, p[:, 1] - .03], -1); g.N[i] = np.stack([n[:, 0], -n[:, 2], n[:, 1]], -1)
    for i in range(n0, len(g.T)): pass
    hortum(g, [(0, .03, 0), (0, -.02, 0)], .003, 3, (.85, .82, .75), DUZ)
@kalip(24, 9)
def kasiklar(g, q):
    s = 12 if q else 6; r = np.random.default_rng(8); torna(g, [(0, 0), (.06, 0), (.075, .05), (.07, .12), (.062, .16), (.056, .15), (0, .10)], s, (.72, .44, .30), DUZ, 0., puruz=.7)
    for k in range(12 if q else 5): a, e = r.random() * 6.283, r.uniform(.15, .42); D = dz(math.cos(a) * e, 1, math.sin(a) * e); D /= np.linalg.norm(D); o = dz(0, .08, 0); L = r.uniform(.24, .32); hortum(g, [o, o + D * L], .0055, 4 if q else 3, (.98, .80, .60), 'ahsap'); X = np.cross(D, (math.sin(a), 0, -math.cos(a))); torna(g, [(0, -.032), (.016, -.02), (.021, 0), (.015, .022), (0, .032)], 7 if q else 4, (1.0, .84, .64), 'ahsap', 0., tuple(o + D * (L + .025)), olc=(1., .55))
@kalip(24, 9)
def elek(g, q): s = 24 if q else 10; torna(g, [(.195, -.045), (.20, -.045), (.20, .045), (.195, .045), (.192, .045), (.192, -.045)], s, (1.0, .80, .58), 'ahsap', 0., ks='z'); torna(g, [(0, .02), (.192, .02)], s, (.80, .74, .60), 'cuval', 0., ks='z'); torna(g, [(.192, .0), (0, .0)], s, (.80, .74, .60), 'cuval', 0., ks='z')
@kalip(30, 11)
def davul(g, q):
    s = 24 if q else 10; torna(g, [(.235, -.15), (.24, 0), (.235, .15)], s, (1, 1, 1), DUZ, 1., ks='z', puruz=.35); [torna(g, p, s, (.93, .90, .82), DUZ, 0., ks='z', puruz=.6) for p in ([(.0, .162), (.225, .160), (.246, .150)], [(.246, -.150), (.225, -.160), (0, -.162)])]; [torna(g, [(.246, i * .15 - .012), (.250, i * .15), (.246, i * .15 + .012)], s, (.95, .74, .50), 'ahsap', 0., ks='z') for i in (-1, 1)]
    if q: n = 14; p = [(.249 * math.cos(k * math.pi / n), .249 * math.sin(k * math.pi / n), .14 * (-1) ** k) for k in range(2 * n + 1)]; [hortum(g, [u, v], .0035, 3, (.92, .90, .84), DUZ) for u, v in zip(p, p[1:])]
@kalip(26, 10)
def darbuka(g, q): s = 18 if q else 8; torna(g, [(.075, 0), (.062, .06), (.048, .14), (.055, .20), (.10, .27), (.118, .35), (.118, .40)], s, (1, 1, 1), 'oyma', 1., uv=(2, 0, 1)); torna(g, [(.118, .40), (.112, .408), (0, .405)], s, (.95, .93, .88), DUZ, 0., puruz=.5)
@kalip(34, 12, True)
def tabure(g, q):
    [kt(g, (i * .14, .17, j * .14), (.034, .34, .034), (.90, .66, .46), 'ahsap') for i in (-1, 1) for j in (-1, 1)]; [kt(g, (0, .12, i * .14), (.28, .026, .022), (.90, .66, .46), 'ahsap', boyuna=True) for i in (-1, 1)]; [kt(g, (i * .14, .18, 0), (.28, .026, .022), (.90, .66, .46), 'ahsap', X=(0, 0, 1), boyuna=True) for i in (-1, 1)]; kt(g, (0, .355, 0), (.35, .05, .35), (1, 1, 1), 'kilim2', boya=0.)
@kalip(34, 12, True)
def sehpa(g, q):                                                 # sekiz kose sedefli sehpa
    a = np.arange(8) * math.pi / 4 + .39
    for t in a: c = dz(math.cos(t), 0, math.sin(t)); X = (-c[2], 0, c[0]); kt(g, c * .185 + dz(0, .24, 0), (.142, .48, .016), (.55, .36, .24), 'ahsap', X=X); [kt(g, c * .194 + dz(0, y, 0), (.05, .05, .003), (.93, .90, .82), DUZ, X=tuple((dz(*X) + dz(0, 1, 0)) / 1.414), Y=tuple((dz(0, 1, 0) - dz(*X)) / 1.414), puruz=.2) for y in ((.14, .30, .40) if q else (.3,))]
    b = [(.26 * math.cos(t), .505, .26 * math.sin(t)) for t in a]; g.ekle(b, (0, 1, 0), [(p[0] / OLCEK, p[2] / OLCEK) for p in b], 'ahsap', (.55, .36, .24), 0.); [g.ekle([p, q_, (q_[0], .478, q_[2]), (p[0], .478, p[2])], (p[0] + q_[0], 0, p[2] + q_[2]), [(0, 0)] * 4, DUZ, (.30, .18, .11), 0.) for p, q_ in zip(b, b[1:] + b[:1])]; torna(g, [(.10, .507), (.20, .507)], 16 if q else 8, (.93, .90, .82), 'oyma', 0., uv=(3, .28, .42))
@kalip(28, 10)
def tahta(g, q): kt(g, (0, .17, 0), (.21, .30, .022), (1.05, .84, .62), 'ahsap'); kt(g, (0, .36, 0), (.05, .10, .022), (1.05, .84, .62), 'ahsap'); torna(g, [(.0, .0125), (.012, .0125)], 6, (.1, .08, .06), DUZ, 0., (0, .385, 0), 'z')
@kalip(28, 10)
def oklavalar(g, q):
    r = np.random.default_rng(9); torna(g, [(0, 0), (.15, 0), (.17, .30), (.18, .31), (.165, .30), (0, .1)], 14 if q else 7, (.86, .66, .46), 'hasir', 0.)
    for k in range(14 if q else 6): a, e = r.random() * 6.283, r.uniform(.02, .12); x, z = math.cos(a) * e, math.sin(a) * e; h = r.uniform(.55, .95); hortum(g, [(x, .05, z), (x * 1.9, h, z * 1.9)], r.uniform(.010, .022), 7 if q else 4, tuple(np.array((1.05, .84, .60)) * r.uniform(.85, 1.1)), 'ahsap')
@kalip(34, 12, True)
def sandik(g, q):
    kt(g, (0, .19, 0), (.72, .34, .42), (.60, .38, .24), 'ahsap', boyuna=True); a = np.linspace(0, math.pi, 9 if q else 5); P = [(.21 * math.cos(t), .36 + .13 * math.sin(t)) for t in a]
    for (z0, y0), (z1, y1) in zip(P, P[1:]): g.ekle([(-.36, y0, z0), (.36, y0, z0), (.36, y1, z1), (-.36, y1, z1)], (0, (y0 + y1) / 2 - .36, (z0 + z1) / 2), [(0, z0 / OLCEK), (0, z0 / OLCEK + .11), (.03, .11), (.03, 0)], 'ahsap', (.62, .40, .25), 0.)
    for i in (-1, 1): g.ekle([(i * .36, y, z) for z, y in P], (i, 0, 0), [(z / OLCEK, y / OLCEK) for z, y in P], 'ahsap', (.55, .35, .22), 0.)
    for x in (-.24, 0, .24): kt(g, (x, .19, .2125), (.035, .34, .005), (.80, .60, .28), 'dovme'); [g.ekle([(x - .0175, y0 + .003, z0 * 1.012), (x + .0175, y0 + .003, z0 * 1.012), (x + .0175, y1 + .003, z1 * 1.012), (x - .0175, y1 + .003, z1 * 1.012)], (0, (y0 + y1) / 2 - .36, (z0 + z1) / 2), [(0, 0)] * 4, DUZ, (.80, .60, .28), 0., puruz=.35, metal=.9) for (z0, y0), (z1, y1) in zip(P, P[1:])]
    kt(g, (0, .33, .216), (.08, .09, .012), (.86, .64, .30), 'dovme')
@kalip(28, 10)
def sepet(g, q):
    s = 16 if q else 8; torna(g, [(0, 0), (.13, 0), (.16, .06), (.18, .15), (.185, .17), (.172, .16), (.15, .06), (0, .02)], s, (1, 1, 1), 'hasir', 0.); a = np.linspace(0, math.pi, 9 if q else 5); hortum(g, [(.175 * math.cos(t), .16 + .20 * math.sin(t), 0) for t in a], .009, 5 if q else 3, (.95, .70, .42), 'hasir')
# ---------------------------------------------------------------- kumas
@kalip(48, 14, True)
def kilim_a(g, q): bez(g, 1., 1.6, (1.05, 1.05, 1.05), 'kilim1', 0., .022, 12 if q else 4, 6 if q else 2, 1.7); kt(g, (0, .01, 0), (1.06, .03, .03), (.6, .4, .28), 'ahsap')
@kalip(48, 14, True)
def kilim_b(g, q): bez(g, 1., 1.6, (1.35, 1.35, 1.35), 'kilim2', 0., .022, 12 if q else 4, 6 if q else 2, 1.7); kt(g, (0, .01, 0), (1.06, .03, .03), (.6, .4, .28), 'ahsap')
def _rulo(g, q, kat): s = 14 if q else 7; torna(g, [(0, 0), (.085, 0), (.092, .01), (.092, 1.49), (.085, 1.5), (0, 1.5)], s, (1.1, 1.1, 1.1), kat, 0.); torna(g, [(.0, 1.502), (.03, 1.502), (.06, 1.502), (.08, 1.502)], s, (.75, .62, .50), 'cuval', 0.)
@kalip(40, 12)
def rulo_a(g, q): _rulo(g, q, 'kilim1')
@kalip(40, 12)
def rulo_b(g, q): _rulo(g, q, 'kilim2')
@kalip(34, 12)
def yigin(g, q):
    r = np.random.default_rng(10); y = 0.
    for k in range(9 if q else 5): h = .055 if q else .1; kat = ['kilim1', 'kilim2', 'cuval'][k % 3]; e = r.normal(0, .012, 2); kt(g, (e[0], y + h / 2, e[1]), (.62, h * .92, .44), (1.15, 1.12, 1.08) if k % 3 < 2 else ((.85, .30, .26), (.35, .48, .66), (.85, .72, .42))[k // 3 % 3], kat); y += h
@kalip(34, 11)
def sal(g, q):                                                     # askida atki, sal
    bez(g, .34, 1.05, (1, 1, 1), DUZ, 1., .020, 10 if q else 4, 5 if q else 2, 2.6)
    if q: [kt(g, (-.16 + .02 * i, -1.07, 0), (.004, .05, .004), (1, 1, 1), DUZ, boya=1.) for i in range(17)]
@kalip(40, 13)
def kutnu(g, q): bez(g, .8, 1.5, (1, 1, 1), DUZ, 1., .028, 14 if q else 5, 5 if q else 2, 3.4, puruz=.42); [bez(g, .05, 1.5, c, DUZ, 0., .0, 1, 1, 1, z0=.030, puruz=.42) for c in ()]
# ---------------------------------------------------------------- donati
@kalip(60, 16, True)
def semsiye(g, q):
    n = 8; R, y0, y1 = 1.35, 2.15, 2.72; hortum(g, [(0, 0, 0), (0, 2.8, 0)], .022, 8 if q else 5, (.80, .78, .74), DUZ, puruz=.5); torna(g, [(0, 0), (.24, 0), (.24, .05), (.06, .09), (.03, .20)], 12 if q else 6, (.45, .45, .45), DUZ, puruz=.8); a = np.arange(n + 1) * 2 * np.pi / n
    for t, u in zip(a, a[1:]):
        p, q_ = dz(R * math.cos(t), y0, R * math.sin(t)), dz(R * math.cos(u), y0, R * math.sin(u)); c = dz(0, y1, 0); N = np.cross(p - c, q_ - c); N = N / np.linalg.norm(N) * np.sign(N[1] or 1); m = (p + q_) / 2; m = m * [.97, 1, .97] + [0, .03, 0]
        for s in (1, -1): ham(g, [c, p, m, q_], [N * s] * 4, [(0, 0)] * 4, [(0, 1, 2), (0, 2, 3)], (1, 1, 1) if s > 0 else (.80, .80, .80), DUZ, 1., .9, 0., KUMAS)
        d = dz(0, -.13, 0); o = (p + q_) / 2; [ham(g, [p, q_, q_ + d, p + d], [dz(o[0], 0, o[2]) / R * s] * 4, [(0, 0)] * 4, [(0, 1, 2), (0, 2, 3)], (.92, .92, .92), DUZ, 1., .9, 0., KUMAS) for s in (1, -1)]
        if q: hortum(g, [(0, 2.05, 0), (p[0] * .55, y0 + .22, p[2] * .55)], .007, 4, (.75, .74, .70), DUZ)
@kalip(70, 18)
def fener(g, q):                                                    # demir kollu sokak feneri; duvar z=0'da
    D = (.07, .065, .06); hortum(g, [(0, .10, .0), (0, .16, .10), (0, .17, .28), (0, .10, .40), (0, .02, .42)], .011, 5 if q else 3, D, DUZ, 0., .55, .5); kt(g, (0, .02, .008), (.05, .34, .016), D, puruz=.55, metal=.5)
    if q: t = np.linspace(0, 7.5, 16); hortum(g, [(0, .02 + .085 * math.cos(v) * (1 - v / 9), .11 + .085 * math.sin(v) * (1 - v / 9)) for v in t], .007, 4, D, DUZ, 0., .55, .5)
    c = (0, 0, .42); torna(g, [(0, -.30), (.05, -.30), (.055, -.285), (.055, -.275)], 6, D, DUZ, 0., c, puruz=.55, metal=.5); torna(g, [(.050, -.275), (.085, -.06)], 6, (1., .86, .62), DUZ, 0., c, puruz=.2, ozel=GECE); torna(g, [(.10, -.065), (.095, -.05), (.05, .0), (.018, .02), (.012, .05), (0, .055)], 6, D, DUZ, 0., c, puruz=.55, metal=.5)
    for k in range(6 if q else 0): a = k * math.pi / 3; hortum(g, [(.052 * math.cos(a), -.275, .42 + .052 * math.sin(a)), (.088 * math.cos(a), -.06, .42 + .088 * math.sin(a))], .005, 3, D, DUZ, 0., .55, .5)
@kalip(70, 20)
def bayrak(g, q):                                                      # sokagin ustune gerilen ipte asili bayrak: 1.05 x .70
    bez(g, 1.05, .70, (1, 1, 1), 'cesit', 0., .03, 10 if q else 3, 4 if q else 1, 1.3, uvs=(.002, .002, .498, .498))
@kalip(70, 20)
def bayrak_d(g, q):                                                    # dikine asili bayrak: 1.00 x 1.50, ay ustte
    n0 = len(g.U); bez(g, 1.0, 1.5, (1, 1, 1), 'cesit', 0., .035, 8 if q else 3, 6 if q else 1, 1.2, uvs=(.002, .002, .498, .498)); g.U[n0:] = [u[:, ::-1].copy() for u in g.U[n0:]]; hortum(g, [(-.52, .0, 0), (.52, .0, 0)], .012, 5 if q else 3, (.55, .5, .42), DUZ)
@kalip(70, 20)
def bayrak_g(g, q):                                                    # duvardan egik gonderde bayrak: z disari
    p0, e = dz(0, 0, 0), dz(0, .64, .77); hortum(g, [p0, p0 + e * 1.45], .016, 6 if q else 3, (.62, .44, .28), 'ahsap'); torna(g, [(0, 0), (.028, .01), (.03, .03), (.012, .06), (0, .08)], 8 if q else 4, (.80, .62, .26), DUZ, 0., tuple(p0 + e * 1.44), puruz=.3, metal=.8); nx, ny = (8, 8) if q else (2, 2)
    u, v = np.meshgrid(np.linspace(0, 1, nx + 1), np.linspace(0, 1, ny + 1)); k = np.sin(u * 9.4 + v * 1.6) * (.02 + .05 * v); P = (p0 + e * .66)[None, None] + e * (u * .74)[..., None]; P = P + np.stack([k, -v * 1.04 + .02 * np.sin(u * 6), -.10 * v * (u - .2)], -1); dxu, dxv = np.gradient(P, axis=1), np.gradient(P, axis=0); N = np.cross(dxu, dxv); N /= np.linalg.norm(N, axis=-1, keepdims=True); U = np.stack([.002 + .496 * v, .002 + .496 * u], -1) / OLCEK; n = nx + 1; i = (np.arange(ny)[:, None] * n + np.arange(nx)[None]).ravel(); T = np.concatenate([np.stack([i, i + 1, i + n], -1), np.stack([i + 1, i + n + 1, i + n], -1)])
    for s in (1, -1): ham(g, P.reshape(-1, 3) + N.reshape(-1, 3) * .002 * s, N.reshape(-1, 3) * s, U.reshape(-1, 2), T, (1, 1, 1), 'cesit', 0., .95, 0., KUMAS)
@kalip(60, 20)
def avize(g, q):                                                        # pirinc halka avize; asma noktasi y=0
    s = 24 if q else 10; B = (.80, .58, .26); hortum(g, [(0, 0, 0), (0, -.55, 0)], .008, 5 if q else 3, B, 'dovme'); torna(g, [(.36, -.62), (.385, -.60), (.385, -.55), (.36, -.53), (.34, -.55), (.34, -.60), (.36, -.62)], s, B, 'dovme', 0.); torna(g, [(0, -.72), (.03, -.70), (.05, -.64), (.02, -.58), (.03, -.5), (0, -.48)], 10 if q else 5, B, 'dovme', 0.)
    for k in range(6): a = k * math.pi / 3; p = dz(.36 * math.cos(a), 0, .36 * math.sin(a)); hortum(g, [(0, -.30, 0), p + dz(0, -.55, 0)], .005, 3, B, DUZ, 0., .3, .9); torna(g, [(.0, -.49), (.030, -.475), (.036, -.44), (.022, -.40), (0, -.385)], 8 if q else 5, (1., .84, .58), DUZ, 0., tuple(p), puruz=.3, ozel=AMPUL)
@kalip(70, 24)
def avize2(g, q):                                                       # iki katli pirinc avize, lale camli; asma noktasi y=0 (foto_sokak/209)
    B = (.88, .64, .27); s = 16 if q else 7; hortum(g, [(0, 0, 0), (0, -.56, 0)], .010, 5 if q else 3, B, 'dovme'); torna(g, [(0, 0), (.08, -.01), (.085, -.04), (.02, -.09)], s, B, 'dovme', 0.); torna(g, [(0, -1.44), (.02, -1.42), (.045, -1.36), (.10, -1.29), (.125, -1.20), (.075, -1.11), (.035, -1.02), (.05, -.95), (.08, -.88), (.04, -.80), (.025, -.66), (.05, -.60), (.02, -.54), (0, -.53)], s, B, 'dovme', 0.)
    for m, r, y0 in ((8, .58, -1.17), (4, .33, -.88)):
        for k in range(m):
            a = 2 * math.pi * (k + (.5 if m == 4 else 0)) / m; c = lambda x, y: dz(x * math.cos(a), y, x * math.sin(a)); hortum(g, [c(.08, y0), c(r * .45, y0 - .10), c(r * .82, y0 - .06), c(r, y0 + .06)], .012, 5 if q else 3, B, 'dovme'); p = tuple(c(r, y0 + .06)); torna(g, [(0, 0), (.045, .01), (.05, .03), (.02, .04)], 8 if q else 5, B, 'dovme', 0., p); torna(g, [(0, .035), (.03, .045), (.052, .08), (.056, .125), (.046, .165), (.062, .21), (.05, .20), (0, .17)], 9 if q else 5, (1., .86, .60), DUZ, 0., p, puruz=.3, ozel=AMPUL)
@kalip(60, 20)
def floresan(g, q): kt(g, (0, 0, 0), (1.24, .05, .09), (.90, .90, .88)); hortum(g, [(-.6, -.038, 0), (.6, -.038, 0)], .017, 6 if q else 4, (1., .97, .90), DUZ, 0., .3, 0., AMPUL)
@kalip(60, 18)
def ampul(g, q): hortum(g, [(0, 0, 0), (0, -.42, 0)], .004, 3, (.06, .06, .06), DUZ); torna(g, [(.02, -.42), (.022, -.47), (.04, -.50), (.042, -.535), (.025, -.565), (0, -.572)], 10 if q else 6, (1., .88, .64), DUZ, 0., puruz=.2, ozel=AMPUL); torna(g, [(.018, -.40), (.15, -.47), (.155, -.485), (.15, -.475), (.018, -.41)], 14 if q else 7, (.12, .30, .24), DUZ, 0., puruz=.35, metal=.2)
@kalip(40, 14)
def vantilator(g, q):
    D = (.86, .86, .84); hortum(g, [(0, 0, 0), (0, -.30, 0)], .012, 6 if q else 4, D, DUZ); torna(g, [(0, -.42), (.09, -.40), (.10, -.35), (.06, -.31), (0, -.30)], 14 if q else 7, D, DUZ, puruz=.35)
    for k in range(4): a = k * math.pi / 2 + .3; X = dz(math.cos(a), 0, math.sin(a)); kt(g, X * .38 + dz(0, -.36, 0), (.56, .008, .13), (.80, .79, .75), DUZ, X=tuple(X), Y=(-.12 * X[2], .99, .12 * X[0]), boyuna=True)
@kalip(44, 14, True)
def ors(g, q):                                                           # kutuk ustunde ors, uzerinde yarim kap ve cekic
    torna(g, [(0, 0), (.22, 0), (.20, .05), (.19, .40), (.195, .42), (0, .42)], 14 if q else 8, (.72, .54, .40), 'ahsap', 0., oyn=.03, toh=2); D = (.24, .23, .23); kt(g, (0, .45, 0), (.20, .06, .13), D, puruz=.42, metal=.85); kt(g, (0, .51, 0), (.12, .07, .08), D, puruz=.42, metal=.85); kt(g, (0, .575, 0), (.30, .07, .10), (.34, .33, .33), puruz=.28, metal=.95); torna(g, [(.048, .15), (.036, .22), (.018, .29), (0, .31)], 10 if q else 6, (.34, .33, .33), DUZ, 0., (0, .575, 0), 'x', puruz=.28, metal=.95)
    torna(g, [(0, 0), (.09, .0), (.12, .03), (.125, .10), (.12, .10), (.11, .035), (0, .012)], 16 if q else 8, BAKIR, 'dovme', 0., (.02, .612, .0)); hortum(g, [(-.05, .625, .06), (-.30, .66, .10)], .013, 6 if q else 4, (.9, .66, .46), 'ahsap'); kt(g, (-.05, .64, .06), (.035, .05, .12), (.30, .30, .30), puruz=.3, metal=.9)
@kalip(44, 14, True)
def ors_b(g, q):                                                         # basinda usta oturan ors: ustunde ters cevrilmis kap, cekic ustanin elinde
    torna(g, [(0, 0), (.22, 0), (.20, .05), (.19, .40), (.195, .42), (0, .42)], 14 if q else 8, (.72, .54, .40), 'ahsap', 0., oyn=.03, toh=2); D = (.24, .23, .23); kt(g, (0, .45, 0), (.20, .06, .13), D, puruz=.42, metal=.85); kt(g, (0, .51, 0), (.12, .07, .08), D, puruz=.42, metal=.85); kt(g, (0, .575, 0), (.30, .07, .10), (.34, .33, .33), puruz=.28, metal=.95); torna(g, [(.048, .15), (.036, .22), (.018, .29), (0, .31)], 10 if q else 6, (.34, .33, .33), DUZ, 0., (0, .575, 0), 'x', puruz=.28, metal=.95)
    torna(g, [(.150, .0), (.158, .004), (.150, .012), (.146, .045), (.128, .088), (.085, .116), (0, .124)], 20 if q else 9, BAKIR, 'dovme', 0., (.0, .611, .0))
@kalip(50, 16, True)
def masa(g, q):                                                             # alcak cay masasi: bakir sini, cay bardaklari
    [kt(g, (i * .20, .21, j * .20), (.035, .42, .035), (.72, .50, .34), 'ahsap') for i in (-1, 1) for j in (-1, 1)]; [kt(g, (0, .40, i * .20), (.40, .05, .02), (.72, .50, .34), 'ahsap', boyuna=True) for i in (-1, 1)]; [kt(g, (i * .20, .40, 0), (.40, .05, .02), (.72, .50, .34), 'ahsap', X=(0, 0, 1), boyuna=True) for i in (-1, 1)]; s = 24 if q else 10; torna(g, [(.0, .432), (.33, .432), (.35, .452), (.343, .452), (.325, .436), (0, .436)], s, BAKIR, 'dovme', 0.)
    for x, z in ((.14, .10), (-.12, .14), (.02, -.15)): torna(g, [(0, .438), (.045, .438), (.052, .446), (0, .444)], 10 if q else 5, (.94, .93, .90), DUZ, 0., (x, 0, z), puruz=.25); torna(g, [(.016, .446), (.020, .468), (.016, .490), (.023, .525)], 9 if q else 5, (.62, .20, .06), DUZ, 0., (x, 0, z), puruz=.08)
@kalip(50, 16, True)
def sandalye(g, q, W=(.98, .70, .40)):
    [kt(g, (i * .19, .225, .18), (.036, .45, .036), W, 'ahsap') for i in (-1, 1)]; [kt(g, (i * .19, .45, -.19), (.036, .90, .036), W, 'ahsap') for i in (-1, 1)]; kt(g, (0, .455, 0), (.42, .03, .41), W, 'ahsap'); [kt(g, (0, y, -.19), (.36, .06, .02), W, 'ahsap', boyuna=True) for y in ((.60, .70, .80, .88) if q else (.65, .85))]; [kt(g, (0, .22, i * .18), (.36, .03, .02), W, 'ahsap', boyuna=True) for i in (-1, 1)]
@kalip(50, 16, True)
def sandalye_k(g, q): sandalye(g, q, (.30, .21, .17))                                    # koyu cilali kahvehane sandalyesi
@kalip(50, 16, True)
def kahvemasa(g, q):                                                        # dokme ayakli yuvarlak mermer masa, ustunde kahve
    s = 24 if q else 10; torna(g, [(0, .72), (.36, .72), (.37, .73), (.37, .745), (.36, .752), (0, .752)], s, (1.05, 1.03, .98), 'mermer', 0.); torna(g, [(.20, 0), (.19, .03), (.05, .07), (.030, .16), (.030, .60), (.06, .69), (.16, .72)], 12 if q else 6, (.07, .065, .06), DUZ, 0., puruz=.5, metal=.4)
    for x, z in ((.15, .10), (-.16, -.08)): torna(g, [(.0, .754), (.055, .754), (.066, .766), (0, .762)], 12 if q else 6, (.95, .94, .91), DUZ, 0., (x, 0, z), puruz=.2); torna(g, [(.020, .764), (.031, .80), (.033, .815), (.028, .812), (0, .806)], 10 if q else 5, (.94, .93, .90), DUZ, 0., (x, 0, z), puruz=.2)
@kalip(50, 16, True)
def yemekmasa(g, q):                                                        # kirmizi ortulu lokanta masasi
    [kt(g, (i * .52, .36, j * .30), (.05, .72, .05), (.80, .56, .34), 'ahsap') for i in (-1, 1) for j in (-1, 1)]; kt(g, (0, .735, 0), (1.22, .025, .76), (.52, .06, .08), DUZ, puruz=.75); [bez(g, 1.22, .20, (.52, .06, .08), DUZ, 0., .010, 10 if q else 3, 2, 3., y0=.745, z0=0., iki=False) for _ in ()]
    for i in (-1, 1): kt(g, (0, .66, i * .381), (1.22, .15, .006), (.50, .055, .075), DUZ, puruz=.8); kt(g, (i * .611, .66, 0), (.76, .15, .006), (.50, .055, .075), DUZ, X=(0, 0, 1), puruz=.8)
    for x in (-.32, .32): [torna(g, [(0, .749), (.095, .749), (.115, .764), (0, .755)], 14 if q else 6, (.95, .94, .91), DUZ, 0., (x, 0, z), puruz=.2) for z in (-.2, .2)]
    torna(g, [(.0, .75), (.03, .75), (.032, .85), (0, .85)], 8 if q else 5, (.85, .84, .82), DUZ, 0., (0, 0, .05), puruz=.2, metal=.8); torna(g, [(0, .75), (.036, .75), (.04, .82), (.028, .86), (.03, .90)], 8 if q else 5, (.55, .70, .78), DUZ, 0., (.08, 0, -.05), puruz=.06)
@kalip(50, 16, True)
def sedir(g, q):                                                            # kilim minderli ahsap sedir, 1.6 m
    kt(g, (0, .20, 0), (1.6, .10, .62), (.55, .36, .24), 'ahsap', boyuna=True); [kt(g, (i * .74, .10, j * .26), (.07, .20, .07), (.55, .36, .24), 'ahsap') for i in (-1, 1) for j in (-1, 1)]; kt(g, (0, .33, .02), (1.56, .16, .58), (1.15, 1.12, 1.1), 'kilim1'); kt(g, (0, .58, -.27), (1.6, .62, .06), (.55, .36, .24), 'ahsap', boyuna=True); [kt(g, (i * .52, .58, -.17), (.48, .36, .13), (1.35, 1.32, 1.3), 'kilim2', Y=(0, .97, -.24)) for i in (-1, 0, 1)]
@kalip(50, 16, True)
def bank(g, q): [kt(g, (0, .44, z), (1.5, .03, .09), (.74, .50, .32), 'ahsap', boyuna=True) for z in (-.15, -.04, .07, .18)]; [kt(g, (0, y, -.21 - (y - .5) * .15), (1.5, .09, .03), (.74, .50, .32), 'ahsap', boyuna=True) for y in (.62, .75, .88)]; [hortum(g, [(i * .65, 0, .18), (i * .65, .42, .18), (i * .65, .42, -.18), (i * .65, .92, -.27)], .020, 5 if q else 3, (.10, .10, .10), DUZ, puruz=.5, metal=.5) for i in (-1, 1)]; [hortum(g, [(i * .65, .42, -.18), (i * .65, 0, -.24)], .020, 5 if q else 3, (.10, .10, .10), DUZ, puruz=.5, metal=.5) for i in (-1, 1)]
@kalip(60, 16, True)
def elarabasi(g, q):                                                          # iki tekerlekli yuk arabasi
    W = (.80, .60, .42); kt(g, (0, .62, 0), (.95, .05, 1.5), W, 'ahsap'); [kt(g, (i * .46, .78, 0), (1.5, .28, .03), W, 'ahsap', X=(0, 0, 1), boyuna=True) for i in (-1, 1)]; kt(g, (0, .78, -.74), (.95, .28, .03), W, 'ahsap', boyuna=True); [hortum(g, [(i * .30, .60, .70), (i * .28, .80, 1.45)], .022, 6 if q else 4, W, 'ahsap') for i in (-1, 1)]; hortum(g, [(-.28, .80, 1.45), (.28, .80, 1.45)], .020, 6 if q else 4, W, 'ahsap'); [hortum(g, [(i * .30, .60, .55), (i * .30, .0, .60)], .022, 5 if q else 3, (.2, .2, .2), DUZ) for i in (-1, 1)]
    for i in (-1, 1): torna(g, [(.27, -.02), (.30, -.018), (.31, 0), (.30, .018), (.27, .02), (.26, 0), (.27, -.02)], 20 if q else 10, (.07, .07, .07), DUZ, 0., (i * .52, .31, -.10), 'x', puruz=.8); torna(g, [(0, -.03), (.04, -.03), (.04, .03), (0, .03)], 8, (.3, .3, .3), DUZ, 0., (i * .52, .31, -.10), 'x', metal=.6); [hortum(g, [(i * .52, .31, -.10), (i * .52, .31 + .27 * math.cos(a), -.10 + .27 * math.sin(a))], .006, 3, (.45, .45, .45), DUZ, 0., .4, .7) for a in np.arange(8 if q else 4) * 2 * math.pi / (8 if q else 4)]
    hortum(g, [(-.52, .31, -.10), (.52, .31, -.10)], .016, 6 if q else 4, (.25, .25, .25), DUZ, 0., .4, .7)
@kalip(60, 18, True)
def saksi(g, q):                                                                # toprak saksida bitki
    torna(g, [(0, 0), (.13, 0), (.18, .28), (.20, .29), (.20, .33), (.17, .33), (.16, .29), (0, .28)], 14 if q else 7, (.68, .36, .24), DUZ, 0., puruz=.85); r = np.random.default_rng(11)
    for k in range(70 if q else 16):
        a, e = r.random() * 6.283, r.uniform(-.2, 1.35); R = r.uniform(.12, .30); c = dz(math.cos(a) * math.cos(e) * R, .50 + math.sin(e) * R * 1.2, math.sin(a) * math.cos(e) * R); D = c - dz(0, .42, 0); D /= np.linalg.norm(D); X = np.cross(D, (0, 1, 0)); X /= np.linalg.norm(X) + 1e-9; l = r.uniform(.05, .10) * (1 if q else 2.2); w = l * .42; N = np.cross(X, D); N = N / np.linalg.norm(N) * (1 if N[1] > 0 else -1); P = [c - D * l, c + X * w, c + D * l, c - X * w]; f = tuple(np.array((.22, .42, .14)) * r.uniform(.7, 1.25)); [ham(g, P, [N * s] * 4, [(0, 0)] * 4, [(0, 1, 2), (0, 2, 3)], f, DUZ, 0., .55, 0., KUMAS) for s in (1, -1)]
def yaprak_(g, q, m, uz, r, c0, ren, boy=(.05, .10), toh=5):
    """m yaprak: c0 cevresinde yumrulu yari kure"""
    for k in range(m if q else m // 5):
        a, e = r.random() * 6.283, math.asin(r.uniform(-.25, 1.)); y_ = r.uniform(.72, 1.06) * (1 + .13 * math.sin(3 * a + toh) * math.cos(2 * e)); D = dz(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)); c = dz(*c0) + D * np.array(uz) * y_; X = np.cross(D, (r.uniform(-.5, .5), 1, r.uniform(-.5, .5))); X /= np.linalg.norm(X) + 1e-9; T_ = np.cross(X, D); T_ = T_ + D * r.uniform(-.2, .9); T_ /= np.linalg.norm(T_); l = r.uniform(*boy) * (1 if q else 2.1); w = l * .5; N = np.cross(X, T_); N = N / np.linalg.norm(N) * (1 if N @ D > 0 else -1); P = [c - T_ * l, c + X * w, c + T_ * l, c - X * w]; f = tuple(np.array(ren) * r.uniform(.62, 1.3) * (.55 + .45 * max(0., D[1] * .6 + .5))); [ham(g, P, [N * s] * 4, [(0, 0)] * 4, [(0, 1, 2), (0, 2, 3)], f, DUZ, 0., .6, 0., KUMAS) for s in (1, -1)]
@kalip(80, 26, True)
def calisandik(g, q):                                                         # ahsap latali buyuk saksi, icinde yuvarlak calilar (foto_han/yem/01)
    A = (.42, .28, .20)
    for k in range(5): h = .07 + .125 * k; [kt(g, c_, b_, A, 'ahsap', X=x_, boyuna=True) for c_, b_, x_ in (((0, h, .43), (.92, .10, .035), (1, 0, 0)), ((0, h, -.43), (.92, .10, .035), (1, 0, 0)), ((.43, h, 0), (.88, .10, .035), (0, 0, 1)), ((-.43, h, 0), (.88, .10, .035), (0, 0, 1)))]
    kt(g, (0, .55, 0), (.84, .04, .84), (.16, .11, .08)); r = np.random.default_rng(3); yaprak_(g, q, 420, (.46, .40, .46), r, (0, .62, 0), (.20, .34, .12))
@kalip(80, 24, True)
def cali(g, q): r = np.random.default_rng(8); yaprak_(g, q, 360, (.60, .55, .60), r, (0, .10, 0), (.30, .38, .16), (.05, .13), 2)      # yabani cali
@kalip(80, 24)
def otlar(g, q):                                                              # kuru otlar
    r = np.random.default_rng(6)
    for k in range(90 if q else 20): a, b_ = r.random() * 6.283, r.random() * 6.283; R_ = .55 * math.sqrt(r.random()); p = dz(R_ * math.cos(a), 0, R_ * math.sin(a)); h = r.uniform(.18, .55); w = dz(math.cos(b_), 0, math.sin(b_)) * (.010 if q else .024); e = p + dz(r.uniform(-.15, .15), h, r.uniform(-.15, .15)); [ham(g, [p - w, p + w, e], [np.array((0, 1., 0))] * 3, [(0, 0)] * 3, [(0, 1, 2)] if s else [(0, 2, 1)], tuple(np.array((.72, .58, .32)) * r.uniform(.6, 1.15)), DUZ, 0., .9, 0., KUMAS) for s in (0, 1)]
@kalip(40, 14)
def terazi(g, q): D = PIRINC; kt(g, (0, .02, 0), (.24, .04, .14), (.45, .28, .18), 'ahsap'); hortum(g, [(0, .04, 0), (0, .36, 0)], .010, 6, D, 'dovme'); hortum(g, [(-.17, .33, 0), (0, .345, 0), (.17, .33, 0)], .006, 5, D, 'dovme'); [torna(g, [(0, 0), (.06, .006), (.082, .025), (.06, .010), (0, .004)], 14 if q else 7, D, 'dovme', 0., (i * .17, .12, 0)) for i in (-1, 1)]; [hortum(g, [(i * .17, .33, 0), (i * .17 + .075 * math.cos(a), .143, .075 * math.sin(a))], .0025, 3, D, DUZ, 0., .3, .8) for i in (-1, 1) for a in (.5, 2.6, 4.7)]
@kalip(40, 14)
def degirmen(g, q): kt(g, (0, .20, 0), (.26, .40, .24), (.62, .08, .06), puruz=.3); torna(g, [(.05, .40), (.13, .56), (.135, .58), (.12, .56), (0, .46)], 14 if q else 7, (.80, .80, .80), DUZ, 0., puruz=.25, metal=.9); kt(g, (0, .10, .16), (.10, .12, .08), (.15, .15, .15), puruz=.4); kt(g, (0, .28, .122), (.16, .07, .004), (.90, .82, .50), puruz=.4)


def kalip_yap():
    """butun kaliplari iki ayrintida kurar -> {ad: [yakin dizi, uzak dizi]}"""
    R = {}
    for ad, k in KAL.items():
        R[ad] = []
        for q in (1, 0): g = Ag(); g.kir = .12; k['fn'](g, q); R[ad].append(g.dizi())
    return R
if __name__ == '__main__':
    import time; t = time.time(); R = kalip_yap(); print(len(R), 'kalip', round(time.time() - t, 1), 'sn'); print({a: (len(v[0][5]) , len(v[1][5])) for a, v in R.items()})
