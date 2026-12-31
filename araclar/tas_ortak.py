# Duzlenmis duvar fotografindan tas siralarini ayirip kenarlari birbirine uyan doku diken yardimcilar.
import math
import numpy as np
import cv2


def gri(im):
    return im[..., 0] * .3 + im[..., 1] * .59 + im[..., 2] * .11


def bulanik(a, s):
    return cv2.GaussianBlur(a.astype(np.float32), (0, 0), s, borderType=cv2.BORDER_REFLECT)


def isik_duz(im, m, s, kalan=.3):
    """Buyuk olcekli isik/golge farkini alir (rengin tamamini degil, parlakligi)."""
    g = np.maximum(gri(im), 1); w = m.astype(np.float32); b = bulanik(np.log(g) * w, s) / np.maximum(bulanik(w, s), 1e-3)
    o = float((np.log(g) * w).sum() / w.sum()); return im * np.exp((o - b) * (1 - kalan))[..., None]


def derz(im, tur, ince=1.3):
    """derz olma olasiligi: 'kaba' taslarda puruzsuz serit, 'duz' taslarda ince cizgi"""
    g = gri(im)
    if tur == 'kaba':
        d = g - bulanik(g, 4); return -np.sqrt(np.maximum(cv2.blur(d * d, (31, 3)), 0))
    a = bulanik(g, ince); d = np.abs(np.roll(a, -2, 0) + np.roll(a, 2, 0) - 2 * a); return cv2.blur(np.minimum(d, 14), (25, 1))


def sira_bul(im, m, adim, tur, egim=.03, yel=.00006, oynama=.2, ince=1.3):
    """y = y0 + x*(a + b*y0) dogrulari boyunca derz izlerini en belirgin yapan a, b; sonra sira sinirlari"""
    J = derz(im, tur, ince); h, w = J.shape; X = np.arange(0, w, 6); Y = np.arange(h, dtype=np.float32); en = (-1,)
    def prof(a, b):
        yy = (Y[:, None] + X[None] * (a + b * Y[:, None])); yi = np.clip(np.rint(yy).astype(int), 0, h - 1); k = m[yi, X[None]] & (yy >= 0) & (yy < h); n = k.sum(1); v = (J[yi, X[None]] * k).sum(1) / np.maximum(n, 1)
        v[n < len(X) * .12] = np.nan; return v
    def puan(a, b):
        v = prof(a, b); k = ~np.isnan(v)
        if k.sum() < adim * 2: return -1
        q = v[k]; return float(np.std(q - bulanik(q[:, None], adim)[:, 0]))
    A, B = np.linspace(-egim, egim, 25), np.linspace(-yel, yel, 7)
    s, a, b = max((puan(a, b), a, b) for a in A for b in B); da, db = A[1] - A[0], B[1] - B[0]
    s, a, b = max((puan(x, y), x, y) for x in a + np.linspace(-da, da, 9) for y in b + np.linspace(-db, db, 5))
    v = prof(a, b); k = ~np.isnan(v); q = np.where(k, v, np.nanmin(v)); q = (q - np.nanmean(v)) / np.nanstd(v); q = bulanik(q[:, None], 1.0)[:, 0]
    lo, hi = int(adim * (1 - oynama)), int(adim * (1 + oynama)) + 1; E = np.full(h, -1e9); G = np.full(h, -1)
    for y in range(h):
        if not k[y]: continue
        E[y] = q[y]
        for d in range(lo, hi):
            if y - d >= 0 and E[y - d] > -1e8:
                e = E[y - d] + q[y] + 1.2 - 3 * (d / adim - 1) ** 2
                if e > E[y]: E[y] = e; G[y] = y - d
    y = int(np.argmax(E)); L = []
    while y >= 0: L.append(y); y = G[y]
    return a, b, L[::-1]


def seritler(im, m, a, b, L, H):
    """her siradan H px yuksekliginde serit ve gecerlilik"""
    X = np.arange(im.shape[1], dtype=np.float32); S = []
    for y0, y1 in zip(L[:-1], L[1:]):
        t = (np.arange(H, dtype=np.float32) + .5) / H; y = y0 + (y1 - y0) * t[:, None] - .5; yy = (y + X[None] * (a + b * y)).astype(np.float32); xx = np.broadcast_to(X, yy.shape).astype(np.float32)
        s = cv2.remap(im.astype(np.float32), xx, yy, cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REPLICATE); k = cv2.remap(m.astype(np.float32), xx, yy, cv2.INTER_NEAREST, borderMode=cv2.BORDER_CONSTANT).min(0) > .5
        i = 0
        while i < len(k):
            if not k[i]: i += 1; continue
            j = i
            while j < len(k) and k[j]: j += 1
            if j - i > 110: S.append(s[:, i:j])
            i = j
    return S


def dikis(A, B):
    """ayni boyda iki parcayi en az fark eden dusey yoldan birlestirir (A solda)"""
    d = ((A - B) ** 2).sum(2); h, w = d.shape; C = d.copy()
    for y in range(1, h):
        p = C[y - 1]; C[y] += np.minimum(np.minimum(p, np.r_[np.inf, p[:-1]]), np.r_[p[1:], np.inf])
    x = int(np.argmin(C[-1])); M = np.zeros((h, w), np.float32)
    for y in range(h - 1, -1, -1):
        M[y, :x] = 1
        if y: k = slice(max(0, x - 1), min(w, x + 2)); x = k.start + int(np.argmin(C[y - 1][k]))
    M = cv2.GaussianBlur(M, (0, 0), 1.2)[..., None]; return A * M + B * (1 - M)


def dikis_bedeli(A, B):
    d = cv2.resize(((A - B) ** 2).sum(2), (A.shape[1] // 2, 12), interpolation=cv2.INTER_AREA); return float(np.sort(np.minimum(d, cv2.blur(d, (3, 1)) * 1.5), 1)[:, :2].mean() + d.min(0).mean() * .0 + np.abs(A - B).mean(0).mean(1).min() ** 2)


def sirali_doku(S, sira, N, tohum, bind=56, bas=None):
    """seritleri rastgele secip N x N, kenarlari uyan duvar dokusu. S: (serit listesi) hepsi ayni H'de degilse yeniden boyutlanir"""
    r = np.random.default_rng(tohum); D = np.zeros((N, N, 3), np.float32); son = []; kul = np.zeros(len(S)); W = np.array([s.shape[1] for s in S], float)
    for i in range(sira):
        y0, y1 = round(i * N / sira), round((i + 1) * N / sira); P = None
        while P is None or P.shape[1] < N + bind + 90:
            p = W * np.exp(-1.6 * kul)
            for k in son[-6:]: p[k] *= .02
            j = int(r.choice(len(S), p=p / p.sum())); kul[j] += 1; son.append(j); s = S[j]; 
            if s.shape[0] != y1 - y0: s = cv2.resize(s, (s.shape[1], y1 - y0), interpolation=cv2.INTER_AREA)
            if P is None: P = s[:, r.integers(0, max(1, min(s.shape[1] // 3, s.shape[1] - 180))):]; continue
            q = min(bind, s.shape[1] - 20); yer = range(0, max(1, min(s.shape[1] // 2, s.shape[1] - 200)), 5); b = min(yer, key=lambda v: dikis_bedeli(P[:, -q:], s[:, v:v + q])); s = s[:, b:]      # dikisin en az belli oldugu yer
            P = np.hstack([P[:, :-q], dikis(P[:, -q:], s[:, :q]), s[:, q:]])
        # bas ve son: donguyu kapatan en iyi kaydirma
        bos = P.shape[1] - N - bind; b = min(range(0, bos + 1, 5), key=lambda v: dikis_bedeli(P[:, v + N:v + N + bind], P[:, v:v + bind])); P = P[:, b:b + N + bind].copy(); P[:, :bind] = dikis(P[:, N:], P[:, :bind]); D[y0:y1] = np.roll(P[:, :N], int(r.integers(N)), 1)
    # sira sinirlarinda 1 px yumusatma
    for i in range(sira):
        y = round(i * N / sira); a, b = D[y - 1].copy(), D[y % N].copy(); D[y - 1] = a * .72 + b * .28; D[y % N] = b * .72 + a * .28
    return D


def yorgan(im, m, N, P, O, tohum, deneme=260):
    """toprak/ot/kaya gibi duzensiz yuzeyler: parcalari dikerek N x N kenari uyan doku (Efros-Freeman)"""
    r = np.random.default_rng(tohum); a = im.astype(np.float32); I = cv2.integral(1 - m.astype(np.uint8)); h, w = m.shape; kul = []; T = P - O; ad = N // T; assert T * ad == N and T % 2 == O % 2 == 0, (N, P, O)
    ys, xs = np.nonzero((I[P:, P:] - I[:-P, P:] - I[P:, :-P] + I[:-P, :-P]) == 0); D = np.zeros((N + O, N + O, 3), np.float32); q = bulanik(a, 1.)[::2, ::2]
    for i in range(ad):
        for j in range(ad):
            y, x = i * T, j * T; k = r.integers(0, len(ys), deneme); en = (1e30, 0); E = D[y:y + P, x:x + P]
            M = np.zeros((P, P), np.float32)
            if i: M[:O] = 1
            if j: M[:, :O] = 1
            if i == ad - 1: M[-O:] = 1
            if j == ad - 1: M[:, -O:] = 1
            if i == ad - 1: E[-O:] = D[:O, x:x + P] if j < ad - 1 else np.hstack([D[:O, x:x + T], D[:O, :O]])
            if j == ad - 1: E[:, -O:][:P if i < ad - 1 else T] = D[y:y + P, :O][:P if i < ad - 1 else T]
            E2 = bulanik(E, 1.)[::2, ::2]; M2 = M[::2, ::2, None]
            for t in k if M.any() else k[:1]:
                y2, x2 = ys[t] // 2, xs[t] // 2; s = q[y2:y2 + P // 2, x2:x2 + P // 2]; e = float((((s - E2) ** 2) * M2).sum()) * (1 + .5 * sum(abs(ys[t] - u) + abs(xs[t] - v) < P * .5 for u, v in kul))
                if e < en[0]: en = (e, t)
            t = en[1]; kul.append((int(ys[t]), int(xs[t]))); s = a[ys[t]:ys[t] + P, xs[t]:xs[t] + P].copy()
            if j: s[:, :O] = dikis(E[:, :O], s[:, :O])
            if j == ad - 1: s[:, -O:] = dikis(s[:, -O:], E[:, -O:])
            if i: s[:O] = dikis(E[:O].transpose(1, 0, 2), s[:O].transpose(1, 0, 2)).transpose(1, 0, 2)
            if i == ad - 1: s[-O:] = dikis(s[-O:].transpose(1, 0, 2), E[-O:].transpose(1, 0, 2)).transpose(1, 0, 2)
            D[y:y + P, x:x + P] = s
    D[:O] = D[N:N + O]; D[:, :O] = D[:, N:N + O]; return D[:N, :N]


def golgeden_yukseklik(g, lx, ly, eps=.012, alt=3):
    """Yandan isik alan yuzeyin parlakligindan kabartma (dogrusal golgeden sekil, dongulu). lx, ly: resimde isigin geldigi yon (ly yukari +)"""
    n = g.shape[0]; F = np.fft.rfft2(g - g.mean()); fy = np.fft.fftfreq(n)[:, None]; fx = np.fft.rfftfreq(n)[None]; D = 2j * np.pi * (fx * lx - fy * ly)      # egim isiga dogru: yuzey isiga bakiyorsa parlak
    H = -F * np.conj(D) / (np.abs(D) ** 2 + eps); f = np.hypot(fx, fy) * n; H[f < alt] = 0; h = np.fft.irfft2(H, s=g.shape); return h / (h.std() + 1e-9)


def normal(h, guc):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * guc; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * guc; l = np.sqrt(dx * dx + dy * dy + 1); return np.dstack([-dx / l, dy / l, 1 / l])
