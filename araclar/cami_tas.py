# Kurtulus Camii'nin duvar taslari: foto 05'teki dort duvar yuzu duzlenir, taslar tek tek kesilir ve ayni olcude yeni bir orgu dizilir.
import cv2, numpy as np
from tas_ortak import *
from duzle import oku
PPM, SIRA_M = 1024 / 5.373, .2985; SP = 1024 / 18      # 18 sira = 5.373 m = 1024 px
# her yuz: sol kenar cizgisi, sag kenar cizgisi (x, y noktalari), ilk kose y'leri (sol ust, sag ust, sol alt, sag alt), gercek en (m), sira sayisi
YUZ = [([(1104, 0), (1092, 600), (1091, 860)], [(1354, 33), (1382, 600), (1386, 860)], (150, 65, 858, 848), 1.30, 10),
       ([(1360, 33), (1386, 600), (1386, 933)], [(1484, 87), (1496, 333), (1519, 667), (1533, 1000)], (68, 72, 935, 938), .60, 11),
       ([(643, 87), (620, 300), (593, 467), (576, 633), (553, 867)], [(741, 67), (731, 200), (708, 433), (685, 600), (671, 867)], (200, 140, 890, 880), .85, 12),
       ([(746, 67), (736, 200), (713, 433), (690, 600), (676, 867)], [(827, 67), (817, 220), (804, 400), (790, 600), (774, 767), (764, 933)], (130, 130, 880, 890), .60, 13)]


def dogru(L, y): L = np.array(L, float); a, b = np.polyfit(L[:, 1], L[:, 0], 1); return a * y + b


def duz(im, Y, y4, W, H):
    s, g = Y[0], Y[1]; a, b, c, d = y4; p = np.float32([(dogru(s, a) + 2, a), (dogru(g, b) - 2, b), (dogru(g, d) - 2, d), (dogru(s, c) + 2, c)])
    return cv2.warpPerspective(im, cv2.getPerspectiveTransform(p, np.float32([(0, 0), (W, 0), (W, H), (0, H)])), (W, H), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)


def hizala(im, Y):
    """yatay derzler tam yatay olana kadar dort kosenin yuksekligini kaydirir"""
    g = gri(im.astype(np.float32)); g = g - bulanik(g, 14); g = np.clip(g, -14, 22).astype(np.float32); W, H = 120, int(120 / Y[3] * Y[4] * SIRA_M); y = np.array(Y[2], float)
    def puan(y): b = duz(g, Y, y, W, H); p = b.mean(1); return float(np.std(p) + .5 * np.std(np.diff(p)))
    en = puan(y)
    for adim in (24, 12, 6, 3, 1.5, .8):
        for _ in range(12):
            eski = en
            for d in ([1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0], [0, 0, 0, 1], [1, -1, 0, 0], [0, 0, 1, -1], [1, 1, 0, 0], [0, 0, 1, 1]):
                for s in (-adim, adim):
                    q = y + np.array(d) * s
                    if q[2] - q[0] < 400 or q[3] - q[1] < 400 or max(abs(q - Y[2])) > 90: continue
                    v = puan(q)
                    if v > en: en, y = v, q
            if en == eski: break
    return y


def yuzler():
    im = oku('kurtulus/05'); S = []
    for Y in YUZ:
        y = hizala(im, Y); W, H = int(Y[3] * PPM), int(Y[4] * SP); b = duz(im, Y, y, W, H).astype(np.float32); S.append((b, y))
    return S


def tepeler(p, esik, ara):
    """1B profilde esigin ustundeki yerel tepeler, birbirine 'ara' pikselden yakin olmayan"""
    L = []
    for i in np.argsort(-p):
        if p[i] < esik: break
        if all(abs(i - j) >= ara for j in L): L.append(int(i))
    return sorted(L)


def taslar():
    """yuzlerdeki taslari derz ortasindan derz ortasina keser -> [57 x en x 3]; yuzun genel isigi alinir, tasin kendi rengi kalir"""
    T = []
    for b, _ in yuzler():
        H, W = b.shape[:2]; g = gri(b); yy, xx = np.mgrid[0:H, 0:W] / float(max(H, W)); M = np.stack([np.ones(H * W), xx.ravel(), yy.ravel()], 1); k = np.linalg.lstsq(M[::37], np.log(g.ravel()[::37] + 1), rcond=None)[0]; b = b / np.exp((M @ k).reshape(H, W))[..., None]
        g = gri(b); u = g - bulanik(g, 5); sat = tepeler(np.r_[u[:, 6:-6].mean(1)], .035, 46)
        for y0, y1 in zip(sat, sat[1:]):
            if not 48 <= y1 - y0 <= 74: continue
            v = u[y0 + 9:y1 - 9]; p = np.median(v, 0); sut = [x for x in tepeler(p, .03, 40) if 6 < x < W - 6]
            for x0, x1 in zip(sut, sut[1:]): T.append(b[y0:y1, x0:x1])
            if len(sut) == 0: T.append(b[y0:y1, 8:W - 8])
            else: T += [b[y0:y1, 8:sut[0]]] * (sut[0] > 60) + [b[y0:y1, sut[-1]:W - 8]] * (W - sut[-1] > 68)
    o = np.median(np.concatenate([t.reshape(-1, 3) for t in T]), 0); S = []
    for t in T:
        r = bulanik(t[..., 0] / np.maximum(t[..., 1], .01) / (o[0] / o[1]), .8); boya = (r > 1.13).mean()
        if boya > .16 or t.shape[1] < 42: continue                       # cogu kirmizi boya olan taslar alinmaz; kucuk lekeler tasin rengine cekilir
        k = np.clip((bulanik(np.clip((r - 1.045) * 14, 0, 1).astype(np.float32), 1.6) * 1.6), 0, 1)[..., None]; g = gri(t); q = np.median(t[r < 1.06], 0) if (r < 1.06).sum() > 200 else o; t = t * (1 - k) + q / q.mean() * (g * .4 + np.median(g) * .6)[..., None] * k; m = t[8:-8, 8:-8].reshape(-1, 3).mean(0)
        S.append(cv2.resize(t, (t.shape[1], 57), interpolation=cv2.INTER_AREA) / m * (o * (m / o) ** .90))      # taslar arasi fark biraz yumusar
    return S, o


def orgu(N=1024, sira=18, tohum=5):
    """gercek taslardan yeni duvar orgusu (N x N, kenarlari uyar): bir uzun bir kisa tas, dusey derzler ust uste gelmez -> renk (ort 1), derz maskesi"""
    S, o = taslar(); r = np.random.default_rng(tohum); D = np.zeros((N, N, 3), np.float32); Z = np.zeros((N, N), np.float32); kul = np.zeros(len(S)); onceki = []; W = np.array([s.shape[1] for s in S])
    for i in range(sira):
        y0, y1 = round(i * N / sira), round((i + 1) * N / sira)
        for _ in range(200):                                             # sira icin tas boylari
            L = []; uz = r.random() < .5
            while sum(L) < N: L.append(r.uniform(108, 146) if uz else r.uniform(56, 92)); uz = (not uz) if r.random() < .85 else uz
            L = np.array(L) * N / sum(L); x = (np.cumsum(L) + r.uniform(0, N)) % N
            if all(min(abs(a - b), N - abs(a - b)) > 13 for a in x for b in onceki): break
        onceki = x; x = np.sort(x)
        for a, b in zip(x, np.r_[x[1:], x[0] + N]):
            a, b = int(round(a)), int(round(b)); w = b - a; p = np.exp(-1.3 * kul - np.maximum(0, w / W - 1.18) * 14 - np.maximum(0, W / w - 2.2) * 2); j = int(r.choice(len(S), p=p / p.sum())); kul[j] += 1; s = S[j]
            if r.random() < .5: s = s[:, ::-1]
            if s.shape[1] > w + 4:                                       # iki ucu da kendi derziyle kalsin: ortadan eklenir
                q = min(26, w // 3); k = r.integers(w // 3, 2 * w // 3); A, B = s[:, :k + q], s[:, s.shape[1] - (w - k):]; c = np.linspace(0, 1, q)[None, :, None]; s = np.concatenate([A[:, :k], A[:, k:k + q] * (1 - c) + B[:, :q] * c, B[:, q:]], 1)
            s = cv2.resize(s, (w, y1 - y0), interpolation=cv2.INTER_LINEAR) * r.uniform(.965, 1.035); D[y0:y1, np.arange(a, b) % N] = s
        for v in x: Z[y0:y1, (int(round(v)) + np.array([-1, 0])) % N] = 1
        Z[[y0 - 1, y0]] = 1
    return D / D.reshape(-1, 3).mean(0), Z, o, S


if __name__ == '__main__':
    import sys, time; t = time.time(); D, Z, o, S = orgu(); print(len(S), 'tas, en', sorted(s.shape[1] for s in S), 'renk', (o / o.max()).round(3), 'sapma', gri(D).std().round(3), round(time.time() - t, 1), 's')
    cv2.imencode('.jpg', np.clip(D * [190, 180, 163], 0, 255)[..., ::-1])[1].tofile(sys.argv[1])
