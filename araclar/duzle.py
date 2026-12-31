# Fotograftaki bir yuzeyi (duvar, yamac, zemin) tam karsidan ve gercek olcude gorunen duz resme cevirir.
import math
import numpy as np
import cv2
from PIL import Image


def oku(ad):
    return np.asarray(Image.open(f'indirilen/foto/{ad}.jpg').convert('RGB'))


def dogru(p):
    a, b = np.array([p[0], p[1], 1.]), np.array([p[2], p[3], 1.])
    return np.cross(a, b)


class Kamera:
    """f: odak (px). dusey: resimde dusey kenar parcalari [(x0,y0,x1,y1)...]"""
    def __init__(s, boy, f, dusey):
        s.h, s.w = boy[:2]; s.f = f; K = np.array([[f, 0, s.w / 2], [0, f, s.h / 2], [0, 0, 1.]]); s.K = K
        L = np.array([K.T @ dogru(p) / math.hypot(p[2] - p[0], p[3] - p[1]) for p in dusey])     # her dogrunun duzlem normali; yukari yon hepsine dik
        L /= np.linalg.norm(L, axis=1, keepdims=True); u = np.linalg.svd(L)[2][-1] if len(L) > 2 else np.cross(L[0], L[1])
        u /= np.linalg.norm(u); s.yuk = u if u[1] < 0 else -u; s.hata = np.degrees(np.arcsin(np.abs(L @ s.yuk)))
        e = np.array([0, 0, 1.]); e -= s.yuk * (e @ s.yuk); s.ileri = e / np.linalg.norm(e); s.sag = np.cross(s.ileri, s.yuk)
        if s.sag[0] < 0: s.sag = -s.sag
        s.egim = math.degrees(math.asin(-s.yuk[2])) if abs(s.yuk[2]) < 1 else 0

    def yon(s, yatay):
        """resimde yatay kenar parcalari -> duvarin yatay yonu (sagdan sola bakmadan)"""
        en = None
        L = np.array([s.K.T @ dogru(p) for p in yatay]); L /= np.linalg.norm(L, axis=1, keepdims=True)
        for a in np.radians(np.arange(-89.9, 90, .05)):
            h = math.cos(a) * s.sag + math.sin(a) * s.ileri; e = (np.arcsin(np.abs(L @ h)) ** 2).sum()
            if en is None or e < en[0]: en = (e, a, h)
        s.yatay_hata = math.degrees(math.sqrt(en[0] / len(L))); return en[2], math.degrees(en[1])


def duzlem(im, kam, h, uzaklik, a0, a1, b0, b1, ppm, egim=90., buyut=1):
    """h: yatay yon, uzaklik: kameradan duzleme dik uzaklik (m), a: h boyunca, b: yuzey boyunca yukari (m; 0 = kamera hizasinin duzleme izdusumu)"""
    al = math.radians(egim); n0 = np.cross(kam.yuk, h); n0 = n0 if n0 @ kam.ileri > 0 else -n0     # duvara dogru
    y = math.cos(al) * n0 + math.sin(al) * kam.yuk; n = math.sin(al) * n0 - math.cos(al) * kam.yuk
    A, B = np.meshgrid(np.arange(round((a1 - a0) * ppm)) / ppm + a0, b1 - np.arange(round((b1 - b0) * ppm)) / ppm)
    P = A[..., None] * h + B[..., None] * y + uzaklik * n
    q = P @ kam.K.T; u = (q[..., 0] / q[..., 2]).astype(np.float32); v = (q[..., 1] / q[..., 2]).astype(np.float32); v[q[..., 2] <= 0] = -1
    # kucultme varsa once yumusat (cift ornekleme yerine iki kat ornekle, sonra kucult)
    r = cv2.remap(im, u, v, cv2.INTER_LANCZOS4 if buyut == 1 else cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT); m = (u > 1) & (v > 1) & (u < im.shape[1] - 2) & (v < im.shape[0] - 2)
    return r, m


def yerini_bul(kam, h, uzaklik, px, py, egim=90.):
    """resim noktasinin duzlemdeki (a, b) yeri"""
    al = math.radians(egim); n0 = np.cross(kam.yuk, h); n0 = n0 if n0 @ kam.ileri > 0 else -n0
    y = math.cos(al) * n0 + math.sin(al) * kam.yuk; n = math.sin(al) * n0 - math.cos(al) * kam.yuk
    r = np.array([(px - kam.w / 2) / kam.f, (py - kam.h / 2) / kam.f, 1.]); r *= uzaklik / (r @ n); return float(r @ h), float(r @ y)


def aci_ara(im, kam, cokgen, a0=-80, a1=80, ppm=None):
    """Tas siralari yatay cikana kadar duvarin yonunu dener. cokgen: yuzun resimdeki koseleri"""
    g = cv2.GaussianBlur(cv2.cvtColor(im, cv2.COLOR_RGB2GRAY).astype(np.float32), (0, 0), 1.2); M = np.zeros(g.shape, np.uint8); cv2.fillPoly(M, [np.array(cokgen, np.int32)], 1)
    en = []
    def dene(a):
        h = math.cos(math.radians(a)) * kam.sag + math.sin(math.radians(a)) * kam.ileri; q = np.array([yerini_bul(kam, h, 1, *p) for p in cokgen]); s = np.ptp(q[:, 1])
        if s <= 0 or np.ptp(q[:, 0]) > 6 * s or np.ptp(q[:, 0]) < .02 * s: return -1
        pp = 420 / s; r, _ = duzlem(g, kam, h, 1, q[:, 0].min(), q[:, 0].max(), q[:, 1].min(), q[:, 1].max(), pp, buyut=0); m, _ = duzlem(M, kam, h, 1, q[:, 0].min(), q[:, 0].max(), q[:, 1].min(), q[:, 1].max(), pp, buyut=0)
        d = np.diff(r, axis=0); w = cv2.erode(m, np.ones((5, 5)))[1:] > 0; n = w.sum(1); k = n > w.shape[1] * .35
        if k.sum() < 80: return -1
        p = (np.clip(d, -25, 25) * w).sum(1)[k] / n[k]; return float((p ** 2).mean() / ((np.clip(d, -25, 25) ** 2 * w).sum() / w.sum()))
    L = [(dene(a), a) for a in np.arange(a0, a1, 1.)]; b = max(L)[1]; L = [(dene(a), a) for a in np.arange(b - 1.5, b + 1.5, .1)]; v, a = max(L)
    return math.cos(math.radians(a)) * kam.sag + math.sin(math.radians(a)) * kam.ileri, a, v
