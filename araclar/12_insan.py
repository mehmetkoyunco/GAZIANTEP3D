# -*- coding: utf-8 -*-
"""Insan modelleri: govde ve giysiler isaretli uzaklik alaniyla (SDF) yontulur, aga cevrilir, kemiklere baglanir;
yurume, durma, konusma ve telefon hareketleri hesaplanir.
kullanim: python -I -X utf8 araclar/12_insan.py oyun/veri [tur,tur..] [--bak]   -> insan.bin (--bak: goruntu/_insan.jpg on izleme)
Olculer metre. y yukari, z on, x kisinin solu. Kemikler: 0 kalca 1 bel 2 gogus 3 bas 4-6 sol kol 7-9 sag kol 10-12 sol bacak 13-15 sag bacak"""
import sys, os, json, struct, math, zlib, time
import numpy as np
from multiprocessing import Pool
F = np.float32
NK = 18  # 16 etegin onu, 17 etegin arkasi
ANA = [-1, 0, 1, 2, 2, 4, 5, 2, 7, 8, 0, 10, 11, 0, 13, 14, 0, 0]  # bagli oldugu kemik
KOM = [[j for j in range(NK) if j == i or ANA[j] == i or ANA[i] == j] for i in range(NK)]
# malzemeler: 0 ten 1 sac 2 ust 3 alt 4 ayakkabi 5 canta/kemer 6 ic gomlek 7 basortusu 8 goz 9 taban 10 kask 11 kask siyahi 12 corap 13 eldiven 14 sort


def V(*a): return np.array(a, F)
def sm(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def kar(a, b, k): h = np.maximum(k - np.abs(a - b), 0) / k; return np.minimum(a, b) - h * h * k * .25  # yumusak birlesim
def kes(a, b, k): h = np.maximum(k - np.abs(a - b), 0) / k; return np.maximum(a, b) + h * h * k * .25  # yumusak kesisim


# ---------------------------------------------------------------- iskelet
def eklem(o):
    """o: oranlar (omuz, kalca eni ...). Duruyor halde, kollar hafif acik."""
    om, ka = o.get('omuz', 1.), o.get('kalca', 1.)
    J = dict(kalca=V(0, .955, 0), bel=V(0, 1.06, -.005), gogus=V(0, 1.22, -.01), boyun=V(0, 1.475, -.018), bas=V(0, 1.545, -.005))
    for s, k in ((1, 'L'), (-1, 'R')):
        J['om' + k] = V(s * .163 * om, 1.402, -.015); J['di' + k] = J['om' + k] + V(s * .122, -.257, -.006); J['bi' + k] = J['di' + k] + V(s * .082, -.235, .034); J['el' + k] = J['bi' + k] + V(s * .030, -.092, .018)
        J['ka' + k] = V(s * .088 * ka, .925, 0); J['dz' + k] = V(s * .128, .505, .012); J['ay' + k] = V(s * .160, .098, -.022); J['pa' + k] = V(s * .170, .03, .115)
    return J


def don(x=0., y=0., z=0.):
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    return np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])


def mat(R, t): M = np.eye(4); M[:3, :3] = R; M[:3, 3] = t; return M
def cevir(R, c): return mat(R, c - R @ c)  # c noktasi cevresinde donus
def cer(a, b, k):  # a'dan b'ye bakan cerceve, k: kutup yonu
    y = (b - a) / np.linalg.norm(b - a); z = k - y * (k @ y); z /= np.linalg.norm(z); return mat(np.stack([np.cross(y, z), y, z], 1), a)


def ik(a, b, l1, l2, k):
    d = b - a; L = min(max(np.linalg.norm(d), .01), l1 + l2 - .0008); u = d / np.linalg.norm(d); x = (l1 * l1 - l2 * l2 + L * L) / (2 * L)
    n = k - u * (k @ u); return a + u * x + n / np.linalg.norm(n) * math.sqrt(max(l1 * l1 - x * x, 0))


def poz(J, kok=(0, 0, 0), kalca=(0, 0, 0), bel=(0, 0, 0), gogus=(0, 0, 0), bas=(0, 0, 0), kol=None, bacak=None):
    """Kemik matrisleri: durusundaki yerden pozdaki yere. gogus, bas: mutlak donus. kol: {L:(omuz donusu xyz, dirsek, el xyz)}; bacak: {L:(bilek yeri, ayak yunuslamasi, disa donus)}"""
    M = [None] * NK; M[0] = mat(np.eye(3), np.array(kok, float)) @ cevir(don(*kalca), J['kalca']); g = lambda A, p: (A @ np.append(p, 1.))[:3]
    M[1] = mat(don(*bel), 0) ; M[1][:3, 3] = g(M[0], J['bel']) - M[1][:3, :3] @ J['bel']
    M[2] = mat(don(*gogus), 0); M[2][:3, 3] = g(M[1], J['gogus']) - M[2][:3, :3] @ J['gogus']
    M[3] = mat(don(*bas), 0); M[3][:3, 3] = g(M[2], J['boyun'] * .4 + J['bas'] * .6) - M[3][:3, :3] @ (J['boyun'] * .4 + J['bas'] * .6)
    for i, k in ((4, 'L'), (7, 'R')):
        q = (kol or {}).get(k, ((0, 0, 0), 0, (0, 0, 0))); M[i] = M[2] @ cevir(don(q[0][0], q[0][1], q[0][2] - (.33 if k == 'L' else -.33)), J['om' + k]); M[i + 1] = M[i] @ cevir(don(-q[1], 0, 0), J['di' + k]); M[i + 2] = M[i + 1] @ cevir(don(*q[2]), J['bi' + k])
    ac_ = []
    for i, k in ((10, 'L'), (13, 'R')):
        h = g(M[0], J['ka' + k]); s = 1 if k == 'L' else -1; q = (bacak or {}).get(k, (J['ay' + k], 0, 0)); ay = np.array(q[0], float); l1 = np.linalg.norm(J['dz' + k] - J['ka' + k]); l2 = np.linalg.norm(J['ay' + k] - J['dz' + k])
        yon = don(0, q[2], 0) @ np.array([s * .06, 0, 1.]); dz = ik(h, ay, l1, l2, yon); d = ay - h; L = np.linalg.norm(d); ay = h + d / L * min(L, l1 + l2 - .0008)
        M[i] = cer(h, dz, yon) @ np.linalg.inv(cer(J['ka' + k], J['dz' + k], V(0, 0, 1))); M[i + 1] = cer(dz, ay, yon) @ np.linalg.inv(cer(J['dz' + k], J['ay' + k], V(0, 0, 1)))
        R = don(0, q[2], 0) @ don(-q[1], 0, 0); M[i + 2] = mat(R, ay - R @ J['ay' + k]); d = ay - h; ac_.append(math.atan2(d[2], -d[1]))
    for i, a in ((16, max(ac_) * .86), (17, min(ac_) * .72)): M[i] = M[0] @ cevir(don(-a, 0, 0), np.array([0, .94, 0.]))
    return np.stack(M)


# ---------------------------------------------------------------- ilkel bicimler: (kemik, tur, ...)
class Bic:
    def __init__(s): s.L = []
    def kap(s, b, a, c, ra, rc=None): s.L.append((b, 0, V(*a), V(*c), ra, ra if rc is None else rc)); return s
    def eli(s, b, c, r, R=None): s.L.append((b, 1, V(*c), V(*r), R)); return s
    def kut(s, b, c, h, r, R=None): s.L.append((b, 2, V(*c), V(*h), r, R)); return s
    def iki(s, f): f(1, 4, 'L'); f(-1, 7, 'R'); return s


class Nok:  # noktalar ve kemik yerel yerleri (durus pozuna gore)
    def __init__(s, P, Mi): s.P, s.Mi, s.o = P, Mi, {}
    def y(s, b):
        if s.Mi is None: return s.P
        if b not in s.o: s.o[b] = (s.P @ s.Mi[b][:3, :3].T.astype(F) + s.Mi[b][:3, 3].astype(F))
        return s.o[b]


def ilkel(q, N):
    p = N.y(q[0])
    if q[1] == 0:
        a, c, ra, rc = q[2:]; d = c - a; w = p - a; h = np.clip((w @ d) / (d @ d), 0, 1); return np.sqrt(((w - h[:, None] * d) ** 2).sum(1)) - (ra + (rc - ra) * h)
    if q[1] == 1:
        c, r, R = q[2:]; w = p - c; w = w if R is None else w @ R.astype(F); k0 = np.sqrt(((w / r) ** 2).sum(1)); k1 = np.sqrt(((w / (r * r)) ** 2).sum(1)); return k0 * (k0 - 1) / np.maximum(k1, 1e-5)
    c, h, r, R = q[2:]; w = p - c; w = w if R is None else w @ R.astype(F); w = np.abs(w) - h + r; return np.sqrt((np.maximum(w, 0) ** 2).sum(1)) + np.minimum(w.max(1), 0) - r


def topla(B, N, k=.03, sis=0.):
    d = None
    for q in B.L: e = ilkel(q, N); d = e if d is None else kar(d, e, k)
    return d - sis


def dal(p, f, t, n=3):  # kivrim gurultusu -1..1
    r = np.random.default_rng(t); s = 0; w = 0
    for i in range(n):
        a = r.normal(size=3); a /= np.linalg.norm(a); b = r.normal(size=3); b /= np.linalg.norm(b); g = f * 1.75 ** i; s = s + np.sin(p @ (a * g).astype(F) + r.uniform(0, 6) + 1.7 * np.sin(p @ (b * g * .63).astype(F) + r.uniform(0, 6))) * .62 ** i; w += .62 ** i
    return (s / w).astype(F)


# ---------------------------------------------------------------- govde
def govde(J, o):
    """ciplak govde bicimleri; o: kadin, sis (kilo), oranlar"""
    k = o.get('kadin', 0); s = o.get('kilo', 0.); B = Bic()
    B.eli(0, (0, .955, -.004), (.152 + .012 * k + s, .098, .102 + s)); B.eli(1, (0, 1.08, .002 + s * .5), (.136 - .014 * k + s * 1.2, .15, .096 - .006 * k + s * 1.3)); B.eli(2, (0, 1.27, -.006), (.152 - .014 * k + s * .6, .17, .106 - .008 * k + s * .5))
    B.kap(2, (0, 1.39, -.03), (0, 1.50, -.018), .056 - .008 * k, .053 - .008 * k)
    for g in (1, -1):
        B.eli(0, (g * .068, .915, -.048), (.082 + .006 * k, .088, .072 + .006 * k)); B.kap(2, (g * .035, 1.425, -.022), (g * .126, 1.392, -.020), .050 - .007 * k, .044 - .007 * k); B.kap(2, (g * .085, 1.425, -.026), (g * .026, 1.490, -.024), .036 - .006 * k)
        if k: B.eli(2, (g * .066, 1.292, .074), (.058, .056, .052))
        else: B.eli(2, (g * .068, 1.325, .054), (.076, .058, .046))
    for g, b, c in ((1, 4, 'L'), (-1, 7, 'R')):
        om, di, bi = J['om' + c], J['di' + c], J['bi' + c]; f = 1 - .13 * k
        B.eli(b, om + V(g * .010, -.030, 0), (.050 * f, .068, .053 * f), don(0, 0, g * .3)); B.kap(b, om, di, .045 * f, .036 * f); B.eli(b, om * .5 + di * .5 + V(0, 0, .010), (.040 * f, .085, .042 * f), don(0, 0, g * .44)); B.kap(b + 1, di, bi, .037 * f, .0255 * f); B.eli(b + 1, di * .72 + bi * .28, (.040 * f, .075, .040 * f), don(0, 0, g * .33))
    for g, b, c in ((1, 10, 'L'), (-1, 13, 'R')):
        ka, dz, ay = J['ka' + c], J['dz' + c], J['ay' + c]; B.kap(b, ka, dz, .080 + .003 * k + s * .5, .051); B.eli(b, ka * .62 + dz * .38 + V(0, 0, .008), (.074 + s * .4, .17, .078 + s * .4)); B.kap(b + 1, dz, ay, .049, .034); B.eli(b + 1, dz * .68 + ay * .32 + V(0, 0, -.026), (.046, .105, .044))
    return B


def kafa(o):
    k = o.get('kadin', 0); B = Bic(); B.eli(3, (0, 1.672, -.012), (.0755, .102, .097)); B.eli(3, (0, 1.624, .020), (.0625 - .002 * k, .086, .073)); B.eli(3, (0, 1.582, .030), (.050 - .005 * k, .042, .056)); B.eli(3, (0, 1.563, .066), (.021 - .003 * k, .017, .018))
    for g in (1, -1): B.eli(3, (g * .041, 1.622, .055), (.023, .017, .021))
    return B


def ten_bas(N, o):
    k = o.get('kadin', 0); d = topla(kafa(o), N, .036); p = N.y(3); x = np.abs(p[:, 0]); q = p.copy(); q[:, 0] = x; W = Nok(q, None)
    I = lambda *a: ilkel(a, W)
    d = kar(d, I(3, 0, V(0, 1.670, .0785), V(.034, 1.667, .0725), .0100 - .003 * k, .0085 - .0025 * k), .016)  # kas kemeri
    d = kes(d, -I(3, 1, V(.0315, 1.6465, .0945), V(.0165, .0105, .0150), None), .010)  # goz cukuru
    d = kar(d, I(3, 1, V(.0315, 1.6465, .0735), V(.0135, .0105, .0115), None), .003)  # goz kapagi
    d = kar(d, I(3, 0, V(0, 1.660, .0865), V(0, 1.627, .1005), .0060, .0086), .010); d = kar(d, I(3, 1, V(0, 1.6195, .1012), V(.0108, .0094, .0108), None), .008); d = kar(d, I(3, 1, V(.0108, 1.6165, .0930), V(.0066, .0062, .0095), None), .006)  # burun
    d = kar(d, I(3, 0, V(0, 1.5915, .0905), V(.0165, 1.5880, .0830), .0052, .0030), .006); d = kar(d, I(3, 0, V(0, 1.5805, .0895), V(.0140, 1.5830, .0825), .0060, .0036), .006); d = kes(d, -I(3, 0, V(0, 1.5862, .0985), V(.0200, 1.5858, .0885), .0024, .0014), .004)  # dudaklar
    K = don(0, .30, .10); d = kar(d, I(3, 1, V(.0765, 1.6330, -.010), V(.0085, .0310, .0185), K), .006); d = kes(d, -I(3, 1, V(.0850, 1.6350, -.006), V(.0060, .0200, .0105), K), .005)  # kulak
    n = topla(Bic().kap(2, (0, 1.40, -.028), (0, 1.505, -.019), .054 - .008 * k, .052 - .008 * k).kap(3, (0, 1.505, -.019), (0, 1.60, -.008), .052 - .008 * k, .050 - .008 * k), N, .02); d = kar(d, n, .03)
    return d


def el(N, J, c, g, b, tut=0):
    """el: avuc bedene bakar. tut: gidonu ya da ipi kavrar"""
    R = don(-.10, 0, g * .33); H = lambda x, y, z: J['bi' + c] + R @ np.array([x * -g, y, z]); B = Bic(); B.kap(b, H(0, .005, 0), H(0, -.03, 0), .024, .025); B.L.append((b, 2, V(*H(.001, -.062, .004)), V(.0145, .043, .039), .013, R)); d = topla(B, N, .02)
    for i in range(4):
        z = (.0285, .0095, -.0100, -.0285)[i]; r = (.0082, .0086, .0083, .0074)[i]; L = (.070, .078, .073, .058)[i]; k1, k2 = (1.25, 2.6) if tut else (.34 + .07 * i, .98 + .09 * i); a = (0, -.098, z + .004); m = (math.sin(k1) * L * .5, a[1] - math.cos(k1) * L * .5, z + .005); e = (m[0] + math.sin(k2) * L * .5, m[1] - math.cos(k2) * L * .5, z + .005)
        d = kar(d, kar(ilkel((b, 0, V(*H(*a)), V(*H(*m)), r * 1.05, r), N), ilkel((b, 0, V(*H(*m)), V(*H(*e)), r, r * .84), N), .004), .007)
    a = (.004, -.034, .030); m = (a[0] + .010, a[1] - .030, a[2] + .021); e = (m[0] + .013, m[1] - .031, m[2] + .004 - .02 * tut); return kar(d, kar(ilkel((b, 0, V(*H(*a)), V(*H(*m)), .0125, .0105), N), ilkel((b, 0, V(*H(*m)), V(*H(*e)), .0100, .0082), N), .005), .014)


# ---------------------------------------------------------------- giysiler
def kivrim(N, b, a, c, yer, en, gen, sik, t):
    """a-c ekseni boyunca yer (0..1) cevresinde capraz kivrimlar"""
    p = N.y(b); d = c - a; L = np.linalg.norm(d); w = p - a; h = (w @ d) / (L * L); q = w - h[:, None] * d; th = np.arctan2(q[:, 2], q[:, 0]); m = np.exp(-((h - yer) / en) ** 2)
    return gen * m * np.sin(h * L * sik + t + 1.3 * np.sin(th + t * 1.7) + .5 * np.sin(2 * th + t)) * (.55 + .45 * np.sin(th * 1 + t * 3.1))


def ust(N, J, o, sis, etek, kolu, k=.045, bol=0., t=1, bele=0.):
    """Gomlek, tisort, ceket govdesi. sis: bedenden payi, etek: alt ucunun yuksekligi, kolu: kol boyu 0..2 (1 dirsek, 2 bilek)"""
    kd = o.get('kadin', 0); s = o.get('kilo', 0.) + sis; B = Bic()
    B.eli(2, (0, 1.275, 0), (.160 - .014 * kd + s * .9, .19, .112 - .006 * kd + s)); B.eli(1, (0, 1.10, .003), (.143 - .016 * kd + s * 1.1 + bol * .5 - bele, .17, .102 - .006 * kd + s * 1.15 + bol * .5 - bele * .6)); B.eli(0, (0, .965, 0), (.160 + .010 * kd + s + bol, .15, .112 + .004 * kd + s + bol)); B.eli(0, (0, .90, -.004), (.168 + .010 * kd + s + bol, .24, .122 + s + bol))
    for g in (1, -1):
        B.kap(2, (g * .035, 1.425, -.020), (g * .130, 1.392, -.018), .051 - .007 * kd + sis * .7, .045 - .007 * kd + sis * .6); B.kap(2, (g * .085, 1.425, -.025), (g * .040, 1.478, -.023), .036 - .006 * kd + sis * .6)
        if kd: B.eli(2, (g * .064, 1.290, .072 + sis * .6), (.060 + sis * .5, .060, .054 + sis * .5))
        else: B.eli(2, (g * .068, 1.322, .054 + sis * .5), (.078 + sis * .5, .062, .048 + sis * .5))
    d = topla(B, N, k); p0 = N.y(0); y = p0[:, 1]; p1 = N.y(1); th = np.arctan2(p1[:, 2], p1[:, 0])
    m = np.exp(-((p1[:, 1] - 1.04) / .075) ** 2); d = d + .0045 * m * np.sin(p1[:, 1] * 95 + 1.8 * np.sin(th * 2 + t) + t) + .0030 * dal(N.y(2), 26, t + 3) * sm(1.45, 1.30, N.y(2)[:, 1])
    d = np.maximum(d, etek + .008 * np.sin(th * 3 + t) - y); q = N.y(2); r = np.sqrt(q[:, 0] ** 2 + (q[:, 2] + .014) ** 2); d = kes(d, -np.maximum(r - .086, 1.474 - .30 * (q[:, 2] + .014) + sis * .3 - q[:, 1]), .008)
    for g, b, c in ((1, 4, 'L'), (-1, 7, 'R')):
        om, di, bi = J['om' + c], J['di' + c], J['bi' + c]; f = 1 - .12 * kd; e = kar(ilkel((b, 1, om + V(g * .010, -.032, 0), V(.050 * f + sis * .7, .070 + sis * .4, .055 * f + sis * .8), don(0, 0, g * .3)), N), ilkel((b, 0, om, di, .052 * f + sis, .043 * f + sis), N), .03)
        e = kar(e, ilkel((b, 1, om * .5 + di * .5 + V(0, 0, .010), V(.041 * f + sis, .09, .044 * f + sis), don(0, 0, g * .44)), N), .02); p = N.y(b); u = (di - om); L = np.linalg.norm(u); h = ((p - om) @ u) / (L * L)
        if kolu > 1: e = kar(e, ilkel((b + 1, 0, di, bi, .043 * f + sis, .031 * f + sis * .8), N), .03) + kivrim(N, b, om, di, 1., .22, .0042, 105, t + g) + kivrim(N, b + 1, di, bi, .1, .25, .0036, 110, t + g + 2) + kivrim(N, b + 1, di, bi, .92, .16, .0030, 170, t + g + 1); p2 = N.y(b + 1); u2 = bi - di; L2 = np.linalg.norm(u2); e = np.maximum(e, (((p2 - di) @ u2) / (L2 * L2) - (kolu - 1)) * L2)
        else: e = e + kivrim(N, b, om, di, .25, .2, .0026, 80, t + g); e = np.maximum(e, (h - kolu) * L)
        d = kar(d, e, k * .8)
    return d


def yaka(N, r, y0, y1, ac=0., kal=.0068, bas=.005):  # boyun cevresinde yaka; ac: onunun acikligi (radyan)
    p = N.y(2); q = p - V(0, 0, -.014); ro = np.sqrt((q[:, 0] / .96) ** 2 + (q[:, 2] / 1.04) ** 2); th = np.abs(np.arctan2(q[:, 0], q[:, 2])); e = y0 - .030 * sm(.9, 0, th); u = y1 - .030 * sm(1.1, 0, th) - .004
    d = np.abs(ro - (r + .003 - (p[:, 1] - y0) * .30)) - kal; d = kes(d, np.maximum(e - p[:, 1], p[:, 1] - u), bas); return np.maximum(d, (ac - th) * .07) if ac else d


def pantolon(N, J, o, sis=.014, paca=.070, bel=1.005, boy=.05, bol=0., t=5):
    kd = o.get('kadin', 0); s = o.get('kilo', 0.) + sis; B = Bic(); B.eli(0, (0, .960, -.002), (.155 + .012 * kd + s, .115, .104 + s)); B.kap(0, (0, .96, 0), (0, 1.02, 0), .112 + s * .8); d = topla(B, N, .04)
    for g, b, c in ((1, 10, 'L'), (-1, 13, 'R')):
        ka, dz, ay = J['ka' + c], J['dz' + c], J['ay' + c]; al = V(ay[0], boy, ay[2] + .012); e = kar(ilkel((b, 0, ka, dz, .083 + .003 * kd + s * .8 + bol, .055 + sis * 1.1 + bol * .7), N), ilkel((b, 1, ka * .62 + dz * .38 + V(0, 0, .008), V(.078 + s * .6 + bol, .18, .082 + s * .6 + bol), None), N), .03); e = kar(e, ilkel((0, 1, V(g * .068, .912, -.047), V(.086 + s * .5, .092, .076 + s * .5), None), N), .035)
        e = kar(e, ilkel((b + 1, 0, dz, al, .055 + sis * 1.1 + bol * .7, paca), N), .03); e = kar(e, ilkel((b + 1, 1, dz * .68 + ay * .32 + V(0, 0, -.024), V(.049 + sis, .11, .047 + sis), None), N), .03)
        e = e + kivrim(N, b, ka, dz, 1.0, .13, .0040, 95, t + g) + kivrim(N, b, ka, dz, .10, .16, .0045, 60, t + g + 1) + kivrim(N, b + 1, dz, al, .93, .16, .0050, 120, t + g * 2) + kivrim(N, b + 1, dz, al, .12, .16, .0035, 90, t + g + 4); e = np.maximum(e, boy - N.y(b + 1)[:, 1]); d = kar(d, e, .022)
    return np.maximum(d, N.y(0)[:, 1] - bel)


def etekli(N, o, ust_y, alt_y, g0, g1, kat=8, gen=.010, t=0):  # etek ya da uzun pardosu eteği: (en, derinlik) ustte ve altta
    p = N.y(0); y = p[:, 1]; u = np.clip((ust_y - y) / (ust_y - alt_y), 0, 1); uu = u ** .8; a = g0[0] + (g1[0] - g0[0]) * uu; b = g0[1] + (g1[1] - g0[1]) * uu; th = np.arctan2(p[:, 2], p[:, 0]); r = np.sqrt((p[:, 0] / a) ** 2 + (p[:, 2] / b) ** 2)
    d = (r - 1) * np.minimum(a, b) + gen * u * (np.cos(kat * th + t + 1.5 * np.sin(y * 5 + t)) + .4 * np.cos((kat * 2 - 3) * th + 2 * t)); return np.maximum(np.maximum(d, y - ust_y), alt_y + .006 * np.sin(3 * th) - y)


def ayakkabi(N, J, c, b, tip=0, taban=False):
    x = J['ay' + c][0]; g = 1 if c == 'L' else -1; p = N.y(b); B = Bic(); i = .92 if tip == 2 else 1.
    B.eli(b, (x, .046, -.052), (.0385 * i, .046, .044)); B.kap(b, (x, .046, -.03), (x + g * .006, .034, .075), .037 * i, .037 * i); B.eli(b, (x + g * .008, .029, .118), (.0445 * i, .033 if tip != 1 else .037, .070 if tip != 2 else .078))
    if tip != 2: B.kap(b, (x, .06, -.028), (x, .102 if tip == 0 else .118, -.032), .042, .040)
    d = topla(B, N, .03); y = p[:, 1]
    if tip == 1: d = d - .003 * np.exp(-((p[:, 2] - .035) / .045) ** 2) * (np.sin(p[:, 2] * 420) * .5 + .5) * sm(.03, .06, y)  # spor ayakkabi baglari
    if taban: return np.maximum(np.maximum(d - .0045, y - (.026 if tip == 1 else .015)), -y)
    return np.maximum(d, .004 - y)


def sac(N, o, tip):
    """0 kisa erkek, 1 gur erkek, 2 uzun kadin, 3 topuz, 4 at kuyrugu, 5 seyrek yasli"""
    p = N.y(3); x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]; kal = [.0105, .017, .017, .012, .012, .006][tip]; d = np.minimum(ilkel((3, 1, V(0, 1.672, -.012), V(.0755 + kal, .102 + kal * 1.1, .097 + kal), None), N), ilkel((3, 1, V(0, 1.632, -.006), V(.073 + kal * .8, .080, .082), None), N))
    tel = np.sin(np.arctan2(p[:, 0], z + .02) * 24 + 1.5 * np.sin(y * 40)) * .5 if tip in (2, 3, 4) else np.sin(p[:, 0] * 340 + 60 * z + 9 * np.sin(y * 34)) * .55 + np.sin(p[:, 0] * 190 - 90 * z + 5 * np.sin(y * 50 + z * 30)) * .45; d = d - (.0010 if tip in (0, 5) else .0017) * tel * sm(-.2, .3, 1 - np.abs(p[:, 0]) * 3)
    on = 1.7225 - .010 * np.cos(x * 70) if tip != 5 else 1.752; kn = 1.640 if tip in (0, 1, 5) else 1.600; ar = 1.572 if tip in (0, 5) else 1.555 if tip == 1 else 1.55
    h = np.where(z > .035, kn + (on - kn) * sm(.035, .075, z), np.where(z > -.03, kn + .012 * sm(-.03, .02, z) * 0, ar + (kn - ar) * sm(-.075, -.03, z))); d = np.maximum(d, (h - y) * .8)
    if tip in (0, 1, 5): f = np.maximum(np.maximum(d * 0 + x * 0 + (.058 - x), np.abs(z - .018) - .010), np.maximum(1.612 - y, y - 1.67)); d = np.minimum(d, np.maximum(f, ilkel((3, 1, V(0, 1.632, -.002), V(.0755, .09, .084), None), N) - .003))
    if tip == 2:
        a = topla(Bic().eli(3, (0, 1.60, -.045), (.092, .13, .070)).eli(3, (0, 1.47, -.070), (.095, .13, .045)), N, .05); s = Nok(np.stack([x, y, z], 1), None); a = kar(a, ilkel((3, 0, V(.070, 1.66, .012), V(.086, 1.45, .012), .020, .017), s), .03); ta = np.arctan2(p[:, 0], -z + .02); a = a - .0032 * np.sin(ta * 21 + 1.6 * np.sin(y * 16 + ta * 3)) - .0016 * np.sin(ta * 47 + 2 * np.sin(y * 23)); d = kar(d, np.maximum(a, 1.36 + .02 * np.sin(p[:, 0] * 60) - y), .02); d = np.maximum(d, -ilkel((3, 1, V(0, 1.615, .075), V(.066, .105, .072), None), N))
    if tip == 3: d = kar(d, ilkel((3, 1, V(0, 1.725, -.105), V(.040, .036, .036), None), N) - .003 * np.sin(p @ V(150, 210, 120)), .012)
    if tip == 4: d = kar(d, topla(Bic().eli(3, (0, 1.70, -.115), (.022, .022, .026)).kap(3, (0, 1.69, -.128), (0, 1.52, -.120), .024, .012), N, .02) - .0025 * np.sin(p[:, 0] * 380), .010)
    return d


def ortu(N, o, uzun=0):  # basortusu
    p = N.y(3); g = N.y(2); y = g[:, 1]; x, z = g[:, 0], g[:, 2]; d = kar(ilkel((3, 1, V(0, 1.672, -.014), V(.0905, .1165, .1130), None), N), ilkel((3, 1, V(0, 1.600, -.004), V(.0800, .085, .0920), None), N), .04)
    u = np.clip((1.585 - y) / .20, 0, 1); a = .074 + .135 * u ** 1.6 + uzun * .5; b = .080 + .062 * u ** 1.3 + uzun * .9; th = np.arctan2(z, x); r = np.sqrt((x / a) ** 2 + ((z - .012 * u) / b) ** 2); e = (r - 1) * np.minimum(a, b) + (.0065 * np.sin(y * 85 + 2.4 * np.sin(th + .8) + 1) + .004 * np.sin(y * 150 + 3 * np.sin(th * 2))) * sm(0, .3, u); alt = 1.385 - .045 * np.exp(-((th - 1.57) / .8) ** 2) - uzun; e = np.maximum(np.maximum(e, alt - y), y - 1.60); d = kar(d, e, .03)
    q = p; d = d - .0024 * np.sin(q[:, 1] * 95 + 30 * np.abs(q[:, 0]) + 3 * np.sin(q[:, 2] * 40)) * sm(.07, .0, q[:, 2]); d = kes(d, -ilkel((3, 1, V(0, 1.628, .105), V(.0565, .0800, .066), None), N), .008); return d


def kasket(N):
    d = topla(Bic().eli(3, (0, 1.728, -.008), (.094, .040, .118)).eli(3, (0, 1.738, .030), (.086, .034, .085)), N, .03); d = np.maximum(d, 1.700 - N.y(3)[:, 1] + .12 * np.maximum(-N.y(3)[:, 2], 0)); s = N.y(3); v = np.maximum(ilkel((3, 1, V(0, 1.700, .080), V(.072, .012, .062), None), N), .05 - s[:, 2]); return kar(d, v, .006) + .0010 * dal(s, 90, 4)


def canta(N, tip):
    """0 omuz cantasi (sagda, askisi capraz degil), 1 sirt cantasi, 2 elde poset"""
    if tip == 0: B = Bic().kut(0, (-.232, .93, .01), (.042, .098, .135), .030); d = topla(B, N); p = N.y(0); return d + .0025 * dal(p, 34, 9)
    if tip == 1: d = topla(Bic().kut(2, (0, 1.235, -.185), (.135, .195, .068), .050).kut(2, (0, 1.16, -.245), (.10, .095, .028), .025), N, .02); return d + .0020 * dal(N.y(2), 30, 8)
    p = N.y(9); return None


def aski(N, f, tip):
    """giysi yuzeyine oturan serit: 0 capraz canta askisi (sol omuzdan sag kalcaya), 1 sirt cantasi askilari"""
    p = N.y(2); x, y, z = p[:, 0], p[:, 1], p[:, 2]; d = f(N) - .0065
    if tip == 2: return kes(d - .001, np.maximum(np.abs(np.abs(x) - .066 - .05 * np.clip(1.46 - y, 0, .2)) - .0095, np.maximum(1.31 - y, -.06 - z)), .008)          # onluk askisi
    if tip == 0: q = (x + .195) * .80 - (y - 1.02) * .60; return kes(d - .001, np.maximum(np.abs(q) - .0135, np.maximum(1.00 - y, np.maximum(x - .13, y - 1.55))), .010)
    a = np.abs(np.abs(x) - (.078 + .10 * np.clip(1.36 - y, 0, .3))) - .019; return kes(d - .004, np.maximum(a, np.maximum(1.13 - y, -.09 - z)), .010)


def poset(N, J, c='R'):
    e = J['el' + c]; b = 9 if c == 'R' else 6; p = N.y(b); o = V(e[0] * 1.02, 0, e[2]); y = p[:, 1]; u = np.clip((.80 - y) / .30, 0, 1); a = .020 + .085 * np.sqrt(u) ; w = .030 + .125 * np.sqrt(u); q = p - o; d = (np.sqrt((q[:, 0] / a) ** 2 + (q[:, 2] / w) ** 2) - 1) * np.minimum(a, w) + .007 * dal(p, 38, 12) * u; return np.maximum(np.maximum(d, y - .80), kes(d, .50 - y, .05))


def kask(N, ic=False):
    p = N.y(3); d = ilkel((3, 1, V(0, 1.690, -.018), V(.094, .100, .128), None), N); alt = 1.690 + .10 * np.clip(p[:, 2] - .02, 0, 1) - .22 * np.clip(-p[:, 2] - .03, 0, 1)
    if ic: return np.maximum(d + .012, alt - .006 - p[:, 1])
    for x0 in (0., .030, .060):  # havalandirma oluklari
        w = np.abs(np.abs(p[:, 0]) - x0) / (.0085 if x0 else .0095); y = np.maximum((w - 1) * .009, np.abs(p[:, 2] + .012 + x0 * .2) - (.105 - x0 * .5)); seg = np.abs(((p[:, 2] + .15) % .062) - .031) - .023; d = kes(d, -np.maximum(np.maximum(y, seg), -(d + .022)), .006)
    return kes(d, alt - p[:, 1], .010)


# ---------------------------------------------------------------- ag cikarma (yuzey aglari)
def ag(f, v, kutu):
    """f(Nok) <0 icerisi. Dorduller ucgene bolunur; koseler yuzeye oturtulur. donus: P, n, T"""
    lo, hi = np.array(kutu[0], float), np.array(kutu[1], float); K = 4; n = np.maximum(np.ceil((hi - lo) / v / K).astype(int), 2) * K + 1
    ek = [lo[i] + np.arange(n[i]) * v for i in range(3)]; kb = [e[::K] for e in ek]; G = np.stack(np.meshgrid(*kb, indexing='ij'), -1).reshape(-1, 3).astype(F); Dk = f(G).reshape([len(e) for e in kb])
    yak = np.abs(Dk) < v * K * 1.9; m = np.zeros([len(e) - 1 for e in kb], bool)
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1): m |= yak[a:m.shape[0] + a, b:m.shape[1] + b, c:m.shape[2] + c]
    D = np.repeat(np.repeat(np.repeat(Dk[:-1, :-1, :-1], K, 0), K, 1), K, 2); D = np.pad(D, ((0, 1),) * 3, mode='edge').astype(F); M = np.zeros(D.shape, bool); I = np.argwhere(m)
    for a in range(K + 1):
        for b in range(K + 1):
            for c in range(K + 1): M[I[:, 0] * K + a, I[:, 1] * K + b, I[:, 2] * K + c] = True
    q = np.argwhere(M); P = np.stack([ek[i][q[:, i]] for i in range(3)], 1).astype(F); D[M] = np.concatenate([f(P[i:i + 200000]) for i in range(0, len(P), 200000)]) if len(P) else 0
    D[~M & (np.abs(D) < 1e-6)] = 1; S = D < 0; hs = [s - 1 for s in D.shape]; top = np.zeros(hs + [3], F); say = np.zeros(hs, F); dort = []
    for e in range(3):
        a = [slice(None)] * 3; b = [slice(None)] * 3; a[e] = slice(0, -1); b[e] = slice(1, None); A, B = D[tuple(a)], D[tuple(b)]; g = np.argwhere(S[tuple(a)] != S[tuple(b)]);
        if not len(g): continue
        t = A[g[:, 0], g[:, 1], g[:, 2]] / (A[g[:, 0], g[:, 1], g[:, 2]] - B[g[:, 0], g[:, 1], g[:, 2]]); p = g.astype(F); p[:, e] += t; u, w = (e + 1) % 3, (e + 2) % 3
        for du in (0, 1):
            for dw in (0, 1):
                c = g.copy(); c[:, u] -= du; c[:, w] -= dw; ok = (c >= 0).all(1) & (c < hs).all(1); np.add.at(top, tuple(c[ok].T), p[ok]); np.add.at(say, tuple(c[ok].T), 1)
        ok = (g[:, u] > 0) & (g[:, w] > 0) & (g[:, u] < hs[u]) & (g[:, w] < hs[w]); g = g[ok]; c = []
        for du, dw in ((0, 0), (1, 0), (1, 1), (0, 1)): h = g.copy(); h[:, u] -= du; h[:, w] -= dw; c.append(h)
        ters = ~S[tuple(g.T)]; c = np.stack(c, 1); c[ters] = c[ters][:, ::-1]; dort.append(c)
    if not dort: return np.zeros((0, 3), F), np.zeros((0, 3), F), np.zeros((0, 3), int)
    ak = np.argwhere(say > 0); no = -np.ones(hs, int); no[tuple(ak.T)] = np.arange(len(ak)); P = (top[tuple(ak.T)] / say[tuple(ak.T)][:, None]) * v + lo.astype(F); Q = np.concatenate(dort); Q = no[Q[..., 0], Q[..., 1], Q[..., 2]]
    def grad(P, h): return np.stack([f(P + V(h, 0, 0)) - f(P - V(h, 0, 0)), f(P + V(0, h, 0)) - f(P - V(0, h, 0)), f(P + V(0, 0, h)) - f(P - V(0, 0, h))], 1) / (2 * h)
    for _ in range(2): g = grad(P, v * .4); gg = np.maximum((g * g).sum(1), .2); a = np.clip(f(P) / gg, -v * .7, v * .7); P = P - g * a[:, None]
    g = grad(P, v * .55); g /= np.maximum(np.linalg.norm(g, axis=1), 1e-6)[:, None]
    k = np.linalg.norm(P[Q[:, 0]] - P[Q[:, 2]], axis=1) < np.linalg.norm(P[Q[:, 1]] - P[Q[:, 3]], axis=1); T = np.concatenate([Q[k][:, [0, 1, 2]], Q[k][:, [0, 2, 3]], Q[~k][:, [0, 1, 3]], Q[~k][:, [1, 2, 3]]])
    n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); ters = (n * g[T].mean(1)).sum(1) < 0; T[ters] = T[ters][:, ::-1]; return P.astype(F), g.astype(F), T


# ---------------------------------------------------------------- kisiler
def kisi(tur):
    """donus: oranlar, parcalar [(ad, malzeme, f(N), kemikler, inceltme)], durus pozu"""
    E = lambda **k: dict(k); L = []; ek = lambda m, f, b, v=1., ad='': L.append((m, f, b, v, ad))
    KOL = [2, 4, 5, 6, 7, 8, 9]; GOV = [0, 1, 2, 4, 5, 7, 8]; BAC = [0, 10, 11, 13, 14]
    T = dict(gomlek=(E(kilo=.004), 0), mont=(E(kilo=.004), 0), genc=(E(kilo=-.006), 0), yasli=(E(kilo=.014), 0), takim=(E(kilo=.006), 0), pardosu=(E(kadin=1, omuz=.90, kalca=1.02, kilo=.008), 0), tunik=(E(kadin=1, omuz=.90, kalca=1.04, kilo=.014), 0), kot=(E(kadin=1, omuz=.88, kalca=1.0, kilo=-.004), 0), bluz=(E(kadin=1, omuz=.89, kalca=1.02, kilo=.002), 0), oglan=(E(omuz=.90, kilo=-.002, bas=1.27, boy=.70), 0), kiz=(E(kadin=.35, omuz=.86, kalca=.95, kilo=-.004, bas=1.27, boy=.68), 0), surucu=(E(kilo=-.004), 1), usta=(E(kilo=.010), 0))
    o, surus = T[tur]; J = eklem(o); Mi = None; M0 = None
    if surus: M0 = surus_pozu(J); Mi = np.linalg.inv(M0)
    G = govde(J, o)
    def ten_gov(N): return topla(G, N, .035)
    def eller(tut):
        for g, b, c in ((1, 6, 'L'), (-1, 9, 'R')): ek(0 if not surus else 13, lambda N, g=g, b=b, c=c: el(N, J, c, g, b, tut), [b - 1, b], .5, 'el')
    ek(0, lambda N: ten_bas(N, o), [2, 3], .42, 'bas'); ek(8, lambda N: np.minimum(ilkel((3, 1, V(.0315, 1.6470, .0752), V(.0122, .0122, .0122), None), N), ilkel((3, 1, V(-.0315, 1.6470, .0752), V(.0122, .0122, .0122), None), N)), [3], .30, 'goz')
    def kollar(bas_, son=1.02):  # ciplak kol
        def f(N):
            d = None
            for g, b, c in ((1, 4, 'L'), (-1, 7, 'R')): B = Bic(); B.L = [q for q in G.L if q[0] in (b, b + 1)]; d = topla(B, N, .03) if d is None else np.minimum(d, topla(B, N, .03))
            return d
        ek(0, f, KOL, .8, 'kol')
    def bacaklar(ust_=9.):  # ust_: etegin ya da sortun altinda kalan kisim kesilir
        def f(N):
            d = None
            for b in (10, 13): B = Bic(); B.L = [q for q in G.L if q[0] in (b, b + 1)]; e = np.maximum(topla(B, N, .03), N.y(b)[:, 1] - ust_); d = e if d is None else np.minimum(d, e)
            return d
        ek(0, f, BAC + [12, 15], 1., 'bacak')
    def ayak(tip, m=4):
        for b, c in ((12, 'L'), (15, 'R')): ek(m, lambda N, b=b, c=c: ayakkabi(N, J, c, b, tip), [b], .55 if tip != 1 else .5, 'ayak'); ek(9, lambda N, b=b, c=c: ayakkabi(N, J, c, b, tip, True), [b], .5, 'taban')
    def kemer(bel): ek(5, lambda N: np.maximum(np.abs(N.y(0)[:, 1] - bel) - .017, pantolon(N, J, o, .0185, bel=1.2)), [0, 1], .55, 'kemer')
    def acik(f, w0, w1, y0, y1, kl=0.):  # onu acik ceket: gogusten asagi daralan ya da genisleyen yarik
        def g(N): p = N.y(2); u = np.clip((y1 - p[:, 1]) / (y1 - y0), 0, 1); w = w0 + (w1 - w0) * u; e = f(N); e = e - .006 * sm(w + kl, w + kl - .006, np.abs(p[:, 0])) * sm(y0 + .01, y0 + .06, p[:, 1]) * sm(0, .03, p[:, 2]) if kl else e; return kes(e, -np.maximum(np.abs(p[:, 0]) - w, .02 - p[:, 2]), .006)
        return g
    GOMY = lambda N: yaka(N, .066, 1.462, 1.512, .16)
    if tur == 'gomlek':
        ek(3, lambda N: pantolon(N, J, o), BAC, 1.); kemer(.985); ek(2, lambda N: ust(N, J, o, .015, 1.002, .66, bol=.008), GOV, 1.); ek(2, GOMY, [2], .40, 'yaka'); kollar(0); eller(0); ayak(0); ek(1, lambda N: sac(N, o, 0), [3], .45, 'sac')
    if tur == 'usta':  # dukkaninda calisan zanaatkar: kollari sivali gomlek, diz ustune inen deri onluk
        ek(3, lambda N: pantolon(N, J, o, .012, .066, t=5), BAC, 1.); ek(2, lambda N: ust(N, J, o, .015, .985, .74, bol=.010, t=6), GOV, 1.); ek(2, GOMY, [2], .40, 'yaka'); kollar(0); eller(0); ayak(0); ek(1, lambda N: sac(N, o, 0), [3], .45, 'sac')
        def onluk(N): p = N.P; d_ = kar(ust(N, J, o, .0225, .93, .1, t=6), etekli(N, o, 1.03, .60, (.172, .136), (.186, .160), 5, .006, 6), .05); w = .098 + .062 * sm(1.30, 1.10, p[:, 1]) + .010 * sm(1.0, .7, p[:, 1]); return kes(d_, np.maximum(np.abs(p[:, 0]) - w, np.maximum(.012 - p[:, 2], p[:, 1] - 1.335)), .010)
        ek(5, onluk, [0, 1, 2, 16], .8, 'onluk'); ek(5, lambda N: aski(N, lambda N: ust(N, J, o, .018, .93, .1, t=6), 2), [2], .40, 'aski')
    if tur == 'mont':
        ek(3, lambda N: pantolon(N, J, o, .015, .072, t=8), BAC, 1.); ic = lambda N: ust(N, J, o, .013, .93, 0.4, t=3); ek(6, ic, GOV, 1.2); di = lambda N: ust(N, J, o, .036, .845, 2.02, bol=.006, t=11) + .0022 * np.sin(N.y(2)[:, 1] * 78); ek(2, acik(di, .022, .045, .85, 1.45), GOV, 1.); ek(2, lambda N: yaka(N, .078, 1.455, 1.535, .45, .009, .008), [2], .7, 'yaka'); eller(0); ayak(1); ek(1, lambda N: sac(N, o, 1), [3], .45, 'sac')
    if tur == 'genc':
        ek(3, lambda N: pantolon(N, J, o, .010, .062, .985, t=2), BAC, 1.); ek(2, lambda N: ust(N, J, o, .017, .895, .72, bol=.010, t=7), GOV, 1.); ek(2, lambda N: yaka(N, .064, 1.462, 1.480, 0, .005), [2], .40, 'yaka'); kollar(0); eller(0); ayak(1); ek(1, lambda N: sac(N, o, 1), [3], .45, 'sac'); ek(5, lambda N: canta(N, 1), [2], 1.); ek(5, lambda N: aski(N, lambda N: ust(N, J, o, .017, .895, .72, bol=.010, t=7), 1), [2, 4, 7], .40, 'aski')
    if tur == 'yasli':
        ek(3, lambda N: pantolon(N, J, o, .018, .078, 1.0, bol=.022, t=9), BAC, 1.); ek(6, lambda N: ust(N, J, o, .010, .95, 1.0, t=5), GOV, 1.2); ek(6, GOMY, [2], .40, 'yaka'); di = lambda N: ust(N, J, o, .027, .835, 1.98, bol=.018, t=4); ek(2, acik(di, .055, .030, .86, 1.44, .030), GOV, 1.); ek(2, lambda N: yaka(N, .075, 1.450, 1.505, 1.0, .007), [2], .6, 'yaka'); eller(0); ayak(0); ek(1, lambda N: sac(N, o, 5), [3], .45, 'sac'); ek(7, kasket, [3], .6)
    if tur == 'takim':
        ek(3, lambda N: pantolon(N, J, o, .013, .069, t=3), BAC, 1.); ek(6, lambda N: ust(N, J, o, .010, .95, 1.0, t=5), GOV, 1.2); ek(6, GOMY, [2], .40, 'yaka'); di = lambda N: ust(N, J, o, .024, .815, 1.95, bol=.010, bele=.006, t=6); ek(2, acik(di, .062, .004, 1.08, 1.45, .050), GOV, 1.); ek(2, lambda N: yaka(N, .074, 1.450, 1.505, .95, .007), [2], .6, 'yaka'); ek(5, lambda N: np.maximum(ust(N, J, o, .0125, .95, .1, t=5), np.maximum(np.abs(N.y(2)[:, 0]) - (.016 + .020 * sm(1.40, 1.10, N.y(2)[:, 1])), np.maximum(N.y(2)[:, 1] - 1.45, -N.y(2)[:, 2]))), [1, 2], .5, 'kravat'); eller(0); ayak(0); ek(1, lambda N: sac(N, o, 0), [3], .45, 'sac')
    if tur == 'pardosu':
        ek(3, lambda N: pantolon(N, J, o, .010, .062, .60, t=2), BAC, 1.2); ek(2, lambda N: kar(ust(N, J, o, .024, .93, 1.98, t=3, bele=.012), etekli(N, o, 1.03, .27, (.176, .142), (.212, .182), 7, .011, 2), .06), [0, 1, 2, 4, 5, 7, 8], 1., 'etek'); eller(0); ayak(2); ek(7, lambda N: ortu(N, o), [2, 3], .55); ek(5, lambda N: canta(N, 0), [0], .9); ek(5, lambda N: aski(N, lambda N: ust(N, J, o, .024, .93, 1.98, t=3, bele=.012), 0), [0, 1, 2], .40, 'aski')
    if tur == 'tunik':
        ek(3, lambda N: etekli(N, o, 1.01, .085, (.176, .140), (.205, .180), 9, .013, 1), BAC, 1.1, 'etek'); ek(2, lambda N: kar(ust(N, J, o, .024, .90, 1.98, t=8), etekli(N, o, 1.0, .64, (.190, .160), (.222, .192), 6, .008, 4), .05), [0, 1, 2, 4, 5, 7, 8], 1., 'etek'); eller(0); ayak(2); ek(7, lambda N: ortu(N, o, .018), [2, 3], .55); ek(5, lambda N: poset(N, J), [9], .9, 'poset')
    if tur == 'kot':
        ek(3, lambda N: pantolon(N, J, o, .007, .050, .985, t=4), BAC, 1.); ek(2, lambda N: ust(N, J, o, .013, .905, 1.55, bol=.004, bele=.004, t=9), GOV, 1.); kollar(0); eller(0); ayak(1); ek(1, lambda N: sac(N, o, 2), [2, 3], .5, 'sac'); ek(5, lambda N: canta(N, 0), [0], .9); ek(5, lambda N: aski(N, lambda N: ust(N, J, o, .013, .905, 1.55, bol=.004, bele=.004, t=9), 0), [0, 1, 2], .40, 'aski')
    if tur == 'bluz':
        ek(3, lambda N: etekli(N, o, 1.00, .46, (.166, .118), (.212, .176), 8, .010, 3), BAC, 1., 'etek'); ek(2, lambda N: ust(N, J, o, .014, .955, .55, t=12, bele=.002), GOV, 1.); kollar(0); bacaklar(.60); eller(0); ayak(2); ek(1, lambda N: sac(N, o, 3), [3], .5, 'sac')
    if tur == 'oglan':
        ek(3, lambda N: pantolon(N, J, o, .018, .080, .985, .43, bol=.012, t=4), BAC, 1.); ek(2, lambda N: ust(N, J, o, .020, .88, .75, bol=.012, t=2), GOV, 1.); ek(2, lambda N: yaka(N, .064, 1.462, 1.480, 0, .005), [2], .6, 'yaka'); kollar(0); bacaklar(.56); eller(0); ayak(1); ek(1, lambda N: sac(N, o, 1), [3], .5, 'sac'); ek(5, lambda N: canta(N, 1), [2], 1.); ek(5, lambda N: aski(N, lambda N: ust(N, J, o, .020, .88, .75, bol=.012, t=2), 1), [2, 4, 7], .42, 'aski')
    if tur == 'kiz':
        ek(2, lambda N: kar(ust(N, J, o, .014, .95, .5, t=2, bele=.004), etekli(N, o, 1.05, .52, (.150, .115), (.250, .220), 9, .014, 2), .05), [0, 1, 2, 4, 5, 7, 8], 1., 'etek'); kollar(0); bacaklar(.66); eller(0); ayak(1); ek(1, lambda N: sac(N, o, 4), [3], .5, 'sac')
    if tur == 'surucu':
        ek(14, lambda N: np.maximum(pantolon(N, J, o, .0065, .060, 1.0, .05, t=1), np.maximum(np.maximum(.585 - N.y(10)[:, 1], .585 - N.y(13)[:, 1]) * 0 - 1, np.where(N.P[:, 0] > 0, .585 - N.y(10)[:, 1], .585 - N.y(13)[:, 1]))), BAC, .9); ek(2, lambda N: ust(N, J, o, .0085, .945, .74, t=7), GOV, .9); ek(2, lambda N: yaka(N, .062, 1.458, 1.492, .10, .0045), [2], .40, 'yaka'); kollar(0); bacaklar(.61); eller(1); ayak(1); ek(1, lambda N: sac(N, o, 0), [3], .45, 'sac'); ek(10, lambda N: kask(N), [3], .5); ek(11, lambda N: kask(N, True), [3], .8)
        for b, c in ((11, 'L'), (14, 'R')): ek(12, lambda N, b=b, c=c: np.maximum(topla(Bic().kap(b, J['dz' + c], J['ay' + c], .0525, .0385).eli(b, J['dz' + c] * .68 + J['ay' + c] * .32 + V(0, 0, -.026), (.049, .108, .047)), N, .03), np.maximum(N.y(b)[:, 1] - .235, .06 - N.y(b)[:, 1])), [b, b + 1], .7, 'corap')
    return o, J, G, L, Mi, M0


def surus_pozu(J):
    """Bisiklet ustunde ortalama durus: bacaklar yari bukuk, kollar gidona uzanmis (model bu pozda yontulur ki kivrimlar bozulmasin)"""
    eg = .80; kok = np.array([0, .10, 0.]); M = poz(J, kok, (eg * .8, 0, 0), (eg, 0, 0), (eg, 0, 0), (.10, 0, 0), {'L': ((-1.42, 0, -.02), .42, (0, 0, 0)), 'R': ((-1.42, 0, .02), .42, (0, 0, 0))}, {'L': ((.105, .43, .19), -.12, 0), 'R': ((-.105, .43, .19), -.12, 0)}); return M


# ---------------------------------------------------------------- ag, agirlik, ortam golgesi
def yap(ar):
    tur, lod = ar; o, J, G, L, Mi, M0 = kisi(tur); v0 = [.0140, .0340, .060, .094][lod]; hep = []; Mi_ = None if Mi is None else Mi
    lo, hi = (V(-.47, -.02, -.36), V(.47, 1.86, .30)) if Mi is None else (V(-.50, .20, -.45), V(.50, 1.75, .85))
    P_, n_, T_, m_, W_, K_, C_ = [], [], [], [], [], [], []; top = 0; F_ = []
    for m, f, b, inc, ad in L:
        if lod >= 2 and ad in ('goz', 'taban', 'aski', 'yaka', 'kemer', 'kravat'): continue
        if lod == 1 and ad in ('goz',): continue
        v = v0 * (inc * (.85 if ad == 'bas' else 1) if lod == 0 else max(inc, .52) if lod == 1 else max(inc, .62)); ff = lambda P, f=f: f(Nok(P.astype(F), Mi_)).astype(F)
        # sinir kutusu: seyrek tarama
        g = [np.arange(lo[i], hi[i] + .03, .03) for i in range(3)]; X = np.stack(np.meshgrid(*g, indexing='ij'), -1).reshape(-1, 3).astype(F); d = ff(X); y = X[d < .034]
        if not len(y): continue
        P, n, T = ag(ff, v, (y.min(0) - .02, y.max(0) + .02))
        if len(T): hep.append((m, P, n, T, b, ad)); F_.append((ff, ad, m))
    # gizli kalan yuzleri at: baska bir parcanin icinde kalanlar
    for i, (m, P, n, T, b, ad) in enumerate(hep):
        ic = np.zeros(len(P), bool)
        for j, (ff, ad2, m2) in enumerate(F_):
            if i != j and ad2 not in ('goz',): ic |= ff(P) < (-.030 if tur == 'surucu' else -.007 if lod < 2 else -.012)
        T = T[~ic[T].all(1)]; kul = np.unique(T); yeni = -np.ones(len(P), int); yeni[kul] = np.arange(len(kul)); hep[i] = (m, P[kul], n[kul], yeni[T], b, ad)
    for i, (m, P, n, T, b, ad) in enumerate(hep):
        if not len(T): continue
        N = Nok(P, Mi_); D = np.full((len(P), NK), 9., F)
        for q in G.L: D[:, q[0]] = np.minimum(D[:, q[0]], ilkel(q, N))
        for bb, c in ((12, 'L'), (15, 'R')): D[:, bb] = np.minimum(D[:, bb], ilkel((bb, 0, V(J['ay' + c][0], .03, -.05), V(J['pa' + c][0], .03, .13), .05, .05), N))
        for bb, c in ((6, 'L'), (9, 'R')): D[:, bb] = np.minimum(D[:, bb], ilkel((bb, 0, J['bi' + c] * .7 + J['el' + c] * .3, J['el' + c], .035, .035), N))
        D[:, 3] = np.minimum(D[:, 3], ilkel((3, 1, V(0, 1.665, -.01), V(.085, .125, .11), None), N)); iz = np.ones(NK, bool); iz[b] = False; D[:, iz] = 9
        if ad in ('etek', 'onluk'):  # etek: iki bacagin arasinda yumusak gecis
            p = P; W = np.zeros((len(P), NK), F); W0 = np.exp(-(D - D.min(1)[:, None]) / .020); u = sm(1.0, .78, p[:, 1]); s = sm(-.13, .13, p[:, 2]) if ad == 'etek' else np.ones(len(p), F)
            kol = np.isin(D.argmin(1), (4, 5, 7, 8)); W0 = W0 * np.array([1 if c < 10 else 0 for c in range(NK)], F); W0 /= W0.sum(1)[:, None]; E = np.zeros_like(W); E[:, 0] = .06; E[:, 16] = .94 * s; E[:, 17] = .94 * (1 - s); u = np.where(kol, 0, u); W = W0 * (1 - u[:, None]) + E * u[:, None]
        elif len(b) == 1: W = np.zeros((len(P), NK), F); W[:, b[0]] = 1
        else:
            en = D.argmin(1); izin = np.zeros((NK, NK), bool)
            for a in range(NK): izin[a, KOM[a]] = True
            izin[:, 16:] = False
            W = np.where(izin[en], np.exp(-(D - D.min(1)[:, None]) / .017), 0)
        W = W / W.sum(1)[:, None]; k = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, k, 1); w /= w.sum(1)[:, None]
        # ortam golgesi: normal boyunca bosluk
        ao = np.ones(len(P), F)
        for h, a in ((.018, .30), (.05, .32), (.11, .30)):
            q = P + n * h; e = np.full(len(P), 9., F)
            for ff, ad2, m2 in F_: e = np.minimum(e, ff(q))
            ao -= a * np.clip(1 - e / h, 0, 1)
        # desen icin durustaki yer
        en = k[:, 0]; C = P.copy() if Mi is None else np.stack([(Mi[en] @ np.append(P, np.ones((len(P), 1)), 1)[..., None])[:, i, 0] for i in range(3)], 1)
        P_.append(P); n_.append(n); T_.append(T + top); m_.append(np.full(len(P), m)); W_.append(w); K_.append(k); C_.append(np.concatenate([C, np.clip(ao, 0, 1)[:, None]], 1)); top += len(P)
    P, n, T, m, W, K, C = [np.concatenate(q) for q in (P_, n_, T_, m_, W_, K_, C_)]
    if 'bas' in o:  # cocuk: bas buyuk
        s = o['bas']; c = V(0, 1.50, -.01); a = (K == 3) * W; a = a.sum(1)[:, None]; P = P + (P - c) * (s - 1) * a
    return tur, lod, dict(P=P.astype(F), n=n.astype(F), T=T.astype(np.int32), m=m, W=W, K=K, C=C.astype(F)), M0


# ---------------------------------------------------------------- hareketler
def anahtar(t, K):  # dongusel yumusak ara deger
    X = np.array([k[0] for k in K]); Y = np.array([k[1] for k in K], float); n = len(X); i = np.searchsorted(X, t % 1., side='right') - 1; a, b = X[i], X[(i + 1) % n] + (1 if i + 1 >= n else 0); u = (t % 1. - a) / (b - a); y0, y1, y2, y3 = Y[i - 1], Y[i], Y[(i + 1) % n], Y[(i + 2) % n]
    x0 = X[i - 1] - (1 if i == 0 else 0); x3 = X[(i + 2) % n] + (1 if i + 2 >= n else 0); m1 = (y2 - y0) / (b - x0) * (b - a); m2 = (y3 - y1) / (x3 - a) * (b - a); u2, u3 = u * u, u * u * u; return (2 * u3 - 3 * u2 + 1) * y1 + (u3 - 2 * u2 + u) * m1 + (-2 * u3 + 3 * u2) * y2 + (u3 - u2) * m2


def yuru(J, t, S=1.40, kol=.33, dir_=.21, eg=.05, sal=.016, kd=0., ayak=0., yuk=1., tel=0, bas=0.):
    """Bir adim dongusu (iki adim) icinde t ani. S: dongude alinan yol"""
    PK = [(0, .30), (.09, .0), (.34, .0), (.50, -.36), (.62, -1.02), (.74, -.62), (.86, -.02), (.95, .27)]; bac = {}; dn = []
    for c, g, f in (('L', 1, t), ('R', -1, t + .5)):
        f %= 1.; th = anahtar(f, PK) * (.6 + .4 * yuk); zs = .100 + S * .305; ph = -th; hy = .175 * math.sin(ph); yb = max(0., -hy)  # topuk yeri
        if f < .62: zb = zs - S * f
        else:
            u = (f - .62) / .38; p0, p1, m0, m1 = zs - .62 * S, zs, -S * .38 * .9, -S * .38 * .8; zb = (2 * u ** 3 - 3 * u * u + 1) * p0 + (u ** 3 - 2 * u * u + u) * m0 + (-2 * u ** 3 + 3 * u * u) * p1 + (u ** 3 - u * u) * m1; yb += .038 * yuk * math.sin(math.pi * min(u * 1.12, 1.))
        a = np.array([0, .098, -.137]); ay = np.array([g * (.093 - .030 - .012 * kd), yb + a[1] * math.cos(ph) - a[2] * math.sin(ph), zb + a[1] * math.sin(ph) + a[2] * math.cos(ph)]); bac[c] = (ay, th, g * (.10 + ayak)); dn.append(f)
    c2 = math.cos(2 * math.pi * t); yaw = -.085 * (S / 1.4) * c2 * (1 + .35 * kd); sx = sal * math.cos(2 * math.pi * (t - .31)); lis = .040 * (1 + .6 * kd) * math.cos(2 * math.pi * (t - .20)); y = -.022 - .013 * (S / 1.4) * math.cos(4 * math.pi * (t - .055))
    for _ in range(12):  # bacaklar yetissin
        M = poz(J, (sx, y, 0), (eg * .5, yaw, lis)); ok = True
        for c in 'LR':
            h = (M[0] @ np.append(J['ka' + c], 1.))[:3]; L = np.linalg.norm(J['dz' + c] - J['ka' + c]) + np.linalg.norm(J['ay' + c] - J['dz' + c])
            if np.linalg.norm(bac[c][0] - h) > L - .003: ok = False
        if ok: break
        y -= .004
    aL, aR = -kol * c2 - .01, kol * c2 - .01; K = {'L': ((-aL, 0, .035 + .02 * kd), dir_ + max(aL, 0) * .75, (0, 0, 0)), 'R': ((-aR, 0, -.035 - .02 * kd), dir_ + max(aR, 0) * .75, (0, 0, 0))}
    if tel == 1: K['R'] = ((-.60, .25, .34), 2.38, (0, 0, 0))
    if tel == 2: K['R'] = ((-.42, .30, .02), 1.55, (-.2, 0, 0))
    if tel == 3: K['R'] = ((-.34 - .03 * c2, .10, .16), 1.92, (0, 0, 0))  # semsiye tutar
    return poz(J, (sx, y, 0), (eg * .5, yaw, lis), (eg * .8, yaw * .2, lis * .1), (eg, -yaw * .85, -lis * .35), (.02 + bas, 0, 0), K, bac)


def dur(J, t, tip=0):
    """Ayakta: agirlik tek bacakta, nefes, hafif salinim"""
    s, c = math.sin(2 * math.pi * t), math.cos(2 * math.pi * t); s2 = math.sin(4 * math.pi * t); yan = .032 + .008 * c; lis = -.055 - .01 * c; y = -.018; bac = {'L': ((.085, .098, -.03), 0, .16), 'R': ((-.125, .098, .035), 0, -.30)}
    K = {'L': ((-.02 - .015 * s, 0, .06), .22, (0, 0, 0)), 'R': ((-.05 + .015 * s, 0, -.07), .30, (0, 0, 0))}; bas = (.03 + .02 * s2, .10 * s, .02 * c); gg = (.03 + .006 * s2, .03 * s, .03)
    if tip == 1: K['R'] = ((-.42 - .16 * s, -.25 + .2 * c, -.10), 1.25 + .28 * s2, (.15 * s, 0, .2 * c)); K['L'] = ((-.10 - .05 * c, 0, .08), .55 + .12 * c, (0, 0, 0)); bas = (.02 + .05 * s2, .06 * c, .03 * s)  # konusur
    if tip == 2: K['R'] = ((-.60, .25, .34), 2.38, (0, 0, 0)); bas = (.05, .15 * s, -.05)  # telefonda
    if tip == 3: K['R'] = ((-.42, .30, .02), 1.60, (-.2, 0, 0)); bas = (.42, .05, 0); gg = (.07, 0, .02)  # telefona bakar
    if tip == 5: K['R'] = ((-.34, .10, .16), 1.92, (0, 0, 0)); bas = (.02, .22 * s, 0)  # semsiye tutar
    if tip == 4: K['L'] = ((-.55, -.95, .02), 1.62, (0, 0, 0)); K['R'] = ((-.62, .95, -.02), 1.70, (0, 0, 0)); bas = (.02, .16 * s, 0)  # kollar kavusuk
    return poz(J, (yan, y, 0), (.0, .03 * s, lis), (.01, .02 * s, lis * .2), gg, bas, K, bac)


def oturan(J, H, eg, bas, ayak, el, yan=0., don_=0.):
    """Oturan kisi. H: oturagin yuksekligi, eg: govdenin one egimi, ayak: {L,R: (bilek yeri, ayak egimi, disa donus)}, el: {L,R: (bilek yeri, elin donusu 3x3, dirsek yonu)}"""
    M = poz(J, (yan, H + .098 - J['kaL'][1], 0), (eg * .30, don_ * .3, 0), (eg * .7, don_ * .6, 0), (eg, don_, 0), bas, None, ayak); g = lambda A, p: (A @ np.append(p, 1.))[:3]
    for i, k in ((4, 'L'), (7, 'R')):
        bi, R, ku = el[k]; bi, ku = np.array(bi, float), np.array(ku, float); om = g(M[2], J['om' + k]); l1, l2 = np.linalg.norm(J['di' + k] - J['om' + k]), np.linalg.norm(J['bi' + k] - J['di' + k]); di = ik(om, bi, l1, l2, ku); u = bi - om; L = np.linalg.norm(u); u /= L; bi = om + u * min(L, l1 + l2 - .001); kn = di - om - u * ((di - om) @ u)
        M[i] = cer(om, di, kn) @ np.linalg.inv(cer(J['om' + k], J['di' + k], V(0, 0, -1))); M[i + 1] = cer(di, bi, kn) @ np.linalg.inv(cer(J['di' + k], J['bi' + k], V(0, 0, -1))); M[i + 2] = mat(R, bi - R @ J['bi' + k])
    uy = [g(M[a], J['dz' + k]) - g(M[a], J['ka' + k]) for a, k in ((10, 'L'), (13, 'R'))]; a = np.mean([math.atan2(d_[2], -d_[1]) for d_ in uy]); M[16] = M[0] @ cevir(don(eg * .30 - a, 0, 0), np.array([0, .94, 0.])); return M          # onluk dizlerin ustune yatar


VURUS = (0., .5)  # cekicin indigi anlar (dongu payi)
def cekic_vur(J, t):
    """Alcak taburede oturmus bakirci: sol eli kabi tutar, sag eli cekici indirir. Kap 0.60 m onde, tepesi 0.735 m"""
    u = (t * 2) % 1.; k = 0 if t < .5 else 1; h = sm(.02, .58, np.array(u)) if u < .62 else 1 - ((u - .62) / .38) ** 1.8; h = float(h); s = math.sin(2 * math.pi * t); yuk = .235 if k == 0 else .20; x0 = -.035 + (.03 if k else -.01)
    aci = .16 + 1.02 * h * (1. if k == 0 else .88); R = don(-aci, .10 + .10 * h, .06); c = J['biR'] * .30 + J['elR'] * .70; bas_ = np.array([x0 + .02 * h, .748 + yuk * h, .600 - .11 * h]); bi = bas_ - R @ (np.array([0, -.045, .235]) + c - J['biR'])  # cekicin yuzu bas_ noktasinda
    Rl = don(-1.05, -.55, .10 + .10 * s); sol = (.165, .705 + .006 * (1 - h), .50)
    return oturan(J, .33, .30 + .03 * h, (.60 - .05 * h, .02 * s, .03 * s), {'L': ((.235, .098, .46), 0, .30), 'R': ((-.245, .098, .40), 0, -.34)}, {'L': (sol, Rl, (.75, -.55, -.35)), 'R': (bi, R, (-.62, -.62, -.45))}, don_=-.05 + .05 * h)


def otur(J, t, cay=0):
    """Sandalyede: eller uylukta, bas agir agir doner; cay: sag eldeki bardak dizden agza gider gelir"""
    s, c = math.sin(2 * math.pi * t), math.cos(2 * math.pi * t); s2 = math.sin(4 * math.pi * t); eg = .07 + .012 * s2; bas = (.05 + .04 * s2, .30 * s, .02 * c)
    L = ((.150, .612 + .002 * s2, .300), don(-1.30, -.30, .10), (.80, -.50, -.40)); R = ((-.150, .612 + .002 * s2, .315), don(-1.30, .34, -.10), (-.80, -.50, -.40))
    if cay:
        q = anahtar(t, [(0, 0.), (.14, 0.), (.27, 1.), (.38, 1.), (.52, 0.), (.80, 0.)]); q = min(max(q, 0.), 1.); eg = .06 - .02 * q; bas = (.06 - .12 * q + .03 * s2 * (1 - q), (.26 * s) * (1 - q), 0); a = np.array([-.10, .745, .400]); b = np.array([-.004, 1.192, .150]); w = don(-.42 * q ** 3, 0, 0) @ don(-1.50, .60 + .50 * q, 0); agiz = a + (b - a) * q + np.array([-.03, 0, .05]) * math.sin(math.pi * q); R = (agiz - w @ (J['biR'] * .30 + J['elR'] * .70 + np.array([.018, -.030, .023]) - J['biR']), w, (-.80, -.62, -.20))  # bardagin agzi 'agiz' noktasinda
    return oturan(J, .45, eg, bas, {'L': ((.150, .098, .385), 0, .20), 'R': ((-.165, .098, .430), 0, -.22)}, {'L': L, 'R': R})


KLIP = [  # ad, kare, islev, dongude alinan yol ya da sure
    ('yuru_e', 32, lambda J, t: yuru(J, t), 1.40), ('yuru_k', 32, lambda J, t: yuru(J, t, 1.24, .26, .30, .03, .018, 1.), 1.24), ('yuru_y', 32, lambda J, t: yuru(J, t, .92, .16, .35, .17, .020, 0., .08, .6, 0, -.05), .92),
    ('yuru_tel', 32, lambda J, t: yuru(J, t, 1.28, .30, .28, .05, tel=1), 1.28), ('yuru_bak', 32, lambda J, t: yuru(J, t, 1.12, .24, .30, .07, tel=2, bas=.38), 1.12), ('yuru_h', 32, lambda J, t: yuru(J, t, 1.62, .55, .55, .09), 1.62),
    ('dur', 24, lambda J, t: dur(J, t, 0), 5.0), ('konus', 32, lambda J, t: dur(J, t, 1), 3.4), ('tel', 24, lambda J, t: dur(J, t, 2), 5.5), ('bak', 24, lambda J, t: dur(J, t, 3), 6.0), ('kavus', 24, lambda J, t: dur(J, t, 4), 6.5),
    ('yuru_sem', 32, lambda J, t: yuru(J, t, 1.26, .26, .28, .04, tel=3), 1.26), ('dur_sem', 24, lambda J, t: dur(J, t, 5), 5.6),
    ('cekic', 32, cekic_vur, .92), ('otur', 32, lambda J, t: otur(J, t), 7.5), ('otur_cay', 48, lambda J, t: otur(J, t, 1), 9.5)]  # en cok 16 klip (golgelendirici)


# ---------------------------------------------------------------- semsiye
def semsiye(J, lod):
    """Acik semsiye: sag elde durur, kemik 9 (el) ile oynar. Ag, ele gore durustaki yere cevrilir. UV: dilim (0..8), yaricap payi, 1 alt yuz"""
    A = np.mean([yuru(J, i / 8, 1.26, .26, .28, .04, tel=3)[9] for i in range(8)], 0); u, _, vt = np.linalg.svd(A[:3, :3]); A[:3, :3] = u @ vt; el = (A @ np.append(J['biR'] * .30 + J['elR'] * .70, 1.))[:3]
    tepe = el + V(.115, .84, -.120); eks = (tepe - el) / np.linalg.norm(tepe - el); e1 = np.cross(eks, V(0, 0, 1)); e1 /= np.linalg.norm(e1); e2 = np.cross(e1, eks); R = .53
    P, n, T, m, C = [], [], [], [], []; top = 0
    def koy(p, q, t, mm, c):
        nonlocal top
        P.append(p); n.append(q); T.append(np.asarray(t, int) + top); m.append(np.full(len(p), mm)); C.append(c); top += len(p)
    ns, nr = [(24, 6), (16, 3), (8, 2), (8, 1)][lod]; a = np.arange(ns + 1) / ns * 2 * np.pi; r = np.linspace(0, 1, nr + 1)
    def yuzey(r, a):
        d = np.sin(4 * a) ** 2; rr = r * R * (1 - .060 * d * r ** 2); h = -.235 * r ** 1.9 * (1 - .07 * d); return tepe + rr[..., None] * (np.cos(a)[..., None] * e1 + np.sin(a)[..., None] * e2) + h[..., None] * eks
    rr, aa = np.meshgrid(r, a, indexing='ij'); X = yuzey(rr, aa); dr = yuzey(rr + .01, aa) - yuzey(np.maximum(rr - .01, .001), aa); da = yuzey(np.maximum(rr, .02), aa + .02) - yuzey(np.maximum(rr, .02), aa - .02); N = np.cross(da, dr); N /= np.linalg.norm(N, axis=-1)[..., None]; N *= np.sign((N @ eks))[..., None]
    q = np.arange((nr + 1) * (ns + 1)).reshape(nr + 1, ns + 1); f = np.concatenate([np.stack([q[1:, :-1], q[1:, 1:], q[:-1, 1:]], -1).reshape(-1, 3), np.stack([q[1:, :-1], q[:-1, 1:], q[:-1, :-1]], -1).reshape(-1, 3)[ns:]])
    X, N = X.reshape(-1, 3), N.reshape(-1, 3); k = np.cross(X[f[:, 1]] - X[f[:, 0]], X[f[:, 2]] - X[f[:, 0]]); ters = (k * N[f[:, 0]]).sum(1).mean() < 0; f = f[:, ::-1] if ters else f; uv = np.stack([aa.ravel() / (2 * np.pi) * 8, rr.ravel()], 1)
    koy(X, N, f, 15, np.concatenate([uv, np.zeros((len(X), 1)), np.ones((len(X), 1))], 1)); koy(X - eks * .003, -N, f[:, ::-1], 15, np.concatenate([uv, np.ones((len(X), 1)), .34 + .30 * rr.ravel()[:, None]], 1))
    def boru(yol, cap, kn):  # cember kesitli boru
        yol = np.array(yol); d = np.gradient(yol, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]; b = np.cross(d, e2 + .31 * e1); b /= np.linalg.norm(b, axis=1)[:, None]; g = np.cross(d, b); w = np.arange(kn) / kn * 2 * np.pi; Q = np.cos(w)[None, :, None] * b[:, None] + np.sin(w)[None, :, None] * g[:, None]; X = (yol[:, None] + Q * cap).reshape(-1, 3); i = np.arange((len(yol) - 1) * kn).reshape(-1, kn); j = np.roll(i, -1, 1)
        f = np.concatenate([np.stack([i, i + kn, j], -1).reshape(-1, 3), np.stack([j, i + kn, j + kn], -1).reshape(-1, 3)]); k = np.cross(X[f[:, 1]] - X[f[:, 0]], X[f[:, 2]] - X[f[:, 0]]); f = f if (k * Q.reshape(-1, 3)[f[:, 0]]).sum() > 0 else f[:, ::-1]; return X, Q.reshape(-1, 3), f
    def cubuk(yol, cap, kn, z, ao): X, N, f = boru(yol, cap, kn); koy(X, N, f, 16, np.concatenate([np.zeros((len(X), 2)), np.full((len(X), 1), z), np.full((len(X), 1), ao)], 1))
    cubuk([el - eks * .02, tepe - eks * .01, tepe + eks * .05], [.0065, .0075, .009, .011][lod], [7, 4, 3, 3][lod], 0., .8)
    if lod < 2: w = np.linspace(0, np.pi, 7 if lod == 0 else 4); cubuk([el + eks * .035, el - eks * .10] + [el - eks * (.10 + .032 * math.sin(x)) + e2 * (.032 - .032 * math.cos(x)) for x in w[1:]], .0125, 7 if lod == 0 else 4, 1., .8)
    if lod == 0:
        for i in range(8): b = i / 8 * 2 * np.pi; cubuk([tepe - eks * .30, yuzey(np.array(.52), np.array(b)) - eks * .006], .0028, 3, 0., .5)
    P, n, T, m, C = [np.concatenate(q) for q in (P, n, T, m, C)]; B = np.linalg.inv(A); nk = len(P); K = np.zeros((nk, 4), int); K[:, 0] = 9; W = np.zeros((nk, 4), F); W[:, 0] = 1
    yer = dict(tepe=(B @ np.append(tepe, 1.))[:3].tolist(), eks=(B[:3, :3] @ eks).tolist()); return dict(P=(P @ B[:3, :3].T + B[:3, 3]).astype(F), n=(n @ B[:3, :3].T).astype(F), T=T.astype(np.int32), m=m, W=W, K=K, C=C.astype(F)), yer


def el_esya(J, ne, lod):
    """Sag eldeki esya (kemik 9 ile oynar, durustaki el duzeninde): cekic ya da ince belli cay bardagi. UV2.x: 0 celik 1 ahsap 2 cam 3 cay 4 tabak"""
    c = J['biR'] * .30 + J['elR'] * .70; P, n, T, C = [], [], [], []; top = 0; k = [12, 8, 5, 4][lod]
    def torna(ek, pr, z):  # ek: (merkez, eksen), pr: [(eksen boyunca, yaricap)]
        nonlocal top
        o, e = np.array(ek[0], float), np.array(ek[1], float); e /= np.linalg.norm(e); a = np.cross(e, (1., 0, 0) if abs(e[0]) < .8 else (0, 1., 0)); a /= np.linalg.norm(a); b = np.cross(e, a); w = np.arange(k + 1) / k * 2 * np.pi; D = np.cos(w)[:, None] * a + np.sin(w)[:, None] * b
        for (h0, r0), (h1, r1) in zip(pr, pr[1:]):
            N = D * (h1 - h0) - e * (r1 - r0); N = N / np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]; X = np.concatenate([o + e * h0 + D * r0, o + e * h1 + D * r1]); N = np.concatenate([N, N]); i = np.arange(k); f = np.concatenate([np.stack([i, i + 1, i + k + 2], 1), np.stack([i, i + k + 2, i + k + 1], 1)]); q = np.cross(X[f[:, 1]] - X[f[:, 0]], X[f[:, 2]] - X[f[:, 0]]); f = f if (q * N[f[:, 0]]).sum() > 0 else f[:, ::-1]
            P.append(X); n.append(N); T.append(f + top); C.append(np.concatenate([np.tile([h0, 0, z, .9], (k + 1, 1)), np.tile([h1, 0, z, .9], (k + 1, 1))])); top += len(X)
    if ne == 'cekic':
        torna((c - V(0, 0, .085), (0, 0, 1)), [(0, 0), (0, .0135), (.05, .0150), (.18, .0115), (.335, .0125), (.335, 0)], 1); m = c + V(0, 0, .235); torna((m - V(0, .062, 0), (0, 1, 0)), [(0, 0), (0, .0165), (.012, .0195), (.045, .0165), (.080, .0150), (.120, .0080), (.124, 0)], 0)
    else:
        m = c + V(.018, -.030, -.055); e = (0, 0, 1); torna((m, e), [(0, 0), (0, .0185), (.012, .0215), (.040, .0165), (.078, .0245), (.0775, .0235), (.066, .0205)], 2); torna((m, e), [(.004, .0170), (.012, .0200), (.040, .0150), (.066, .0205), (.066, 0)], 3)
    P, n, T, C = [np.concatenate(q) for q in (P, n, T, C)]; nk = len(P); K = np.zeros((nk, 4), int); K[:, 0] = 9; W = np.zeros((nk, 4), F); W[:, 0] = 1; return dict(P=P.astype(F), n=n.astype(F), T=T.astype(np.int32), m=np.full(nk, 17), W=W, K=K, C=C.astype(F))


# ---------------------------------------------------------------- on izleme
RENK = {0: (205, 160, 130), 1: (52, 38, 30), 2: (120, 140, 175), 3: (70, 78, 100), 4: (60, 45, 38), 5: (92, 60, 40), 6: (232, 232, 228), 7: (170, 110, 120), 8: (245, 245, 245), 9: (225, 225, 225), 10: (240, 200, 30), 11: (25, 25, 25), 12: (240, 240, 240), 13: (30, 30, 34), 14: (24, 24, 28), 15: (60, 70, 120), 16: (40, 40, 44), 17: (150, 110, 70)}
def deri(m, M):  # kemiklerle tasi
    A = (m['W'][..., None, None] * M[m['K']]).sum(1); P = (A[:, :3, :3] @ m['P'][..., None])[..., 0] + A[:, :3, 3]; n = (A[:, :3, :3] @ m['n'][..., None])[..., 0]; return P, n / np.linalg.norm(n, axis=1)[:, None]
def cizim(P, n, T, renk, ao, aci, olc=330, en=.95, y0=-.05, boy=2.0, orta=(0, 0)):
    R = don(0, aci, 0).astype(F); P = (P - V(orta[0], 0, orta[1])) @ R.T; n = n @ R.T; W, H = int(en * olc), int(boy * olc); im = np.full((H, W, 3), 214, F); zb = np.full((H, W), -9., F); a, b, c = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]; na, nb, nc = n[T[:, 0]], n[T[:, 1]], n[T[:, 2]]
    k = max(2, int(np.percentile(np.linalg.norm(b - a, axis=1), 95) * olc * 1.6)) ; isik = V(.45, .55, .70); isik /= np.linalg.norm(isik)
    for i in range(k + 1):
        for j in range(k + 1 - i):
            u, v = i / k, j / k; w = 1 - u - v; p = a * w + b * u + c * v; q = na * w + nb * u + nc * v; q /= np.maximum(np.linalg.norm(q, axis=1), 1e-6)[:, None]; x = ((p[:, 0] + en / 2) * olc).astype(int); y = ((y0 + boy - p[:, 1]) * olc).astype(int); ok = (x >= 0) & (x < W) & (y >= 0) & (y < H) & (q[:, 2] > -.05); x, y, z = x[ok], y[ok], p[ok, 2]; s = np.argsort(z); x, y, z = x[s], y[s], z[s]; on = z > zb[y, x] - 1e-5
            l = np.clip(q[ok][s] @ isik, 0, 1); t = T[ok][s][:, 0]; h = (.42 * ao[t] + .72 * l * (.6 + .4 * ao[t]))[:, None]; im[y[on], x[on]] = np.clip(renk[t] * h, 0, 255)[on]; zb[y[on], x[on]] = z[on]
    return im.astype(np.uint8)


if __name__ == '__main__':
    t0 = time.time(); CIK = sys.argv[1]; HEP = ['gomlek', 'mont', 'genc', 'yasli', 'takim', 'pardosu', 'tunik', 'kot', 'bluz', 'oglan', 'kiz', 'surucu', 'usta']; bak = '--bak' in sys.argv; ar = [a for a in sys.argv[2:] if not a.startswith('--')]; TUR = ar[0].split(',') if ar else HEP; LOD = [0, 1, 2, 3] if not bak else [int(ar[1])] if len(ar) > 1 else [0]
    with Pool(5) as H: S = H.map(yap, [(t, l) for t in TUR for l in LOD], 1)
    for t, l, m, _ in S: print(f'{t:8s} ayrinti {l}: {len(m["P"]):6d} kose {len(m["T"]):6d} ucgen')
    print(f'{time.time() - t0:.0f} sn')
    if bak and '--sem' in sys.argv:  # semsiyeyi elde goster
        from PIL import Image
        t, l, m, _ = S[0]; J = eklem({}); u, _ = semsiye(J, l); f = [k for k in KLIP if k[0] == 'yuru_sem'][0][2]; g = [k for k in KLIP if k[0] == 'dur_sem'][0][2]; sat = []
        for M, a in ((f(J, .02), .5), (f(J, .27), -1.57), (f(J, .6), 2.7), (g(J, .3), -.4)):
            (P1, n1), (P2, n2) = deri(m, M), deri(u, M); mm = np.concatenate([m['m'], u['m']]); sat.append(cizim(np.concatenate([P1, P2]), np.concatenate([n1, n2]), np.concatenate([m['T'], u['T'] + len(P1)]), np.array([RENK[q] for q in mm], F), np.concatenate([m['C'][:, 3], u['C'][:, 3]]), a, en=1.35, boy=2.35))
        Image.fromarray(np.concatenate(sat, 1)).save('goruntu/_insan.jpg', quality=88); print('semsiye', len(u['T']), 'ucgen'); sys.exit()
    if bak and '--otur' in sys.argv:  # oturan hareketler: her kisi icin birkac an, onden ve yandan
        from PIL import Image
        sat = []; J = eklem({}); KD = {k[0]: k[2] for k in KLIP}
        for t, l, m, _ in S:
            o_ = eklem(kisi(t)[0]); x = []
            for ad, an, es in ((('cekic', .5, 'cekic'), ('cekic', .30, 'cekic'), ('otur', .1, None), ('otur_cay', .32, 'bardak'))):
                M = KD[ad](J, an); L = [m] + ([el_esya(J, es, 0)] if es else []); X = [deri(q, M) for q in L]; P, n = np.concatenate([a for a, _ in X]), np.concatenate([b for _, b in X]); of = np.cumsum([0] + [len(a) for a, _ in X]); T = np.concatenate([q['T'] + o for q, o in zip(L, of)]); mm = np.concatenate([q['m'] for q in L]); ao = np.concatenate([q['C'][:, 3] for q in L]); x += [cizim(P, n, T, np.array([RENK[q] for q in mm], F), ao, a, en=1.15, boy=1.5, orta=(0, .25)) for a in (-.7, -1.57)]
            sat.append(np.concatenate(x, 1))
        Image.fromarray(np.concatenate(sat)).save('goruntu/_insan.jpg', quality=88); sys.exit()
    if bak:
        from PIL import Image
        sat = []
        for t, l, m, M0 in S:
            J = eklem({}); renk = np.array([RENK[q] for q in m['m']], F); ao = m['C'][:, 3]
            if M0 is not None: P, n = m['P'], m['n']; K = [cizim(P, n, m['T'], renk, ao, a, en=1.35, y0=.15, boy=1.6, orta=(0, .2)) for a in (0, -1.57, 2.6)]
            else: y_ = KLIP[1 if t in ('pardosu', 'tunik', 'kot', 'bluz') else 2 if t == 'yasli' else 0][2]; Q = [(KLIP[6][2](J, .3), 0), (y_(J, .02), -.6), (y_(J, .27), -1.57), (y_(J, .60), 2.7)]; K = [cizim(*((m['P'], m['n']) if M is None else deri(m, M)), m['T'], renk, ao, a) for M, a in Q]
            sat.append(np.concatenate(K, 1))
        w = max(s.shape[1] for s in sat); h = max(s.shape[0] for s in sat); sat = [np.pad(s, ((0, h - s.shape[0]), (0, w - s.shape[1]), (0, 0)), constant_values=214) for s in sat]; n = 2 if len(sat) > 1 else 1; Image.fromarray(np.concatenate([np.concatenate((sat[i:i + n] + [np.full_like(sat[0], 214)] * n)[:n], 1) for i in range(0, len(sat), n)])).save('goruntu/_insan.jpg', quality=88); sys.exit()
    J = eklem({}); A = []; bas = 0; KB = []
    for ad, n, f, s in KLIP: A.append(np.stack([f(J, i / n) for i in range(n)])); KB.append([ad, bas, n, s]); bas += n
    A = np.concatenate(A)[:, :, :3, :].astype(F)  # kare x kemik x 3 x 4
    par, govde_ = [], []; of = 0; SM = [semsiye(J, l) for l in range(4)]; S = list(S) + [('semsiye', l, SM[l][0], None) for l in range(4)] + [(a, l, el_esya(J, a, l), None) for a in ('cekic', 'bardak') for l in range(2)]
    for t, l, m, M0 in S:
        n = m['n']; o = n / np.abs(n).sum(1)[:, None]; W8 = np.round(m['W'] * 255).astype(int); W8[:, 0] += 255 - W8.sum(1); C = m['C']; ek = np.stack([m['m'], np.round(C[:, 3] * 255).astype(int), 0 * m['m'], 0 * m['m'] + 255], 1).astype(np.uint8)
        b = [m['P'].astype('<f4').tobytes(), n.astype('<f4').tobytes(), C[:, :2].astype('<f4').tobytes(), np.stack([C[:, 2], C[:, 3]], 1).astype('<f4').tobytes(), ek.tobytes(), m['K'].astype(np.uint8).tobytes(), W8.astype(np.uint8).tobytes(), m['T'].astype('<i4').tobytes()]; q = b''.join(b); z = zlib.compress(q, 9); par.append(dict(tur=t, lod=l, kose=len(m['P']), ucgen=len(m['T']), yer=of, boy=len(z), ham=len(q), m0=None if M0 is None else [float(x) for x in np.linalg.inv(M0)[:, :3].reshape(-1)])); govde_.append(z); of += len(z)
    az = zlib.compress(A.astype('<f4').tobytes(), 9); o_ = {t: kisi(t)[0] for t in TUR}
    baslik = json.dumps(dict(parca=par, klip=KB, kare=bas, hareket=[of, len(az), A.nbytes], eklem={k: [float(x) for x in v] for k, v in J.items()}, boy={t: o_[t].get('boy', 1.) for t in TUR}, semsiye=SM[0][1])).encode()
    open(os.path.join(CIK, 'insan.bin'), 'wb').write(struct.pack('<i', len(baslik)) + baslik + b''.join(govde_) + az); print(f'insan.bin {(of + len(az)) / 1048576:.1f} MB, {bas} kare; {time.time() - t0:.0f} sn')
