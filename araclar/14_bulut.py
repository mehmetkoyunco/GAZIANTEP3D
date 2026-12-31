# Bulutlarin uc boyutlu gurultusu (kendiliginden doseli): oyun/veri/bulut.bin  = 128x32x128 iri bicim + 32x32x32 ince pay, tek bayt
#   python -I -X utf8 araclar/14_bulut.py oyun/veri
import sys, numpy as np
rng = np.random.default_rng(27)

def izgara(nx, ny, nz):
    return np.stack(np.meshgrid((np.arange(nx) + .5) / nx, (np.arange(ny) + .5) / nx, (np.arange(nz) + .5) / nx, indexing='ij'), -1).astype(np.float32)   # y de ayni olcekte

def perlin(P, f, py):
    q = P * f; i = np.floor(q).astype(int); t = q - i; u = t * t * t * (t * (t * 6 - 15) + 10); G = rng.normal(size=(f, py, f, 3)).astype(np.float32); G /= np.linalg.norm(G, axis=-1, keepdims=True); d = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                g = G[(i[..., 0] + a) % f, (i[..., 1] + b) % py, (i[..., 2] + c) % f]; e = ((t - np.float32([a, b, c])) * g).sum(-1)
                d = d + e * (u[..., 0] if a else 1 - u[..., 0]) * (u[..., 1] if b else 1 - u[..., 1]) * (u[..., 2] if c else 1 - u[..., 2])
    return d

def worley(P, f, py):
    q = P * f; i = np.floor(q).astype(int); t = q - i; G = rng.random((f, py, f, 3)).astype(np.float32); m = np.full(P.shape[:3], 9, np.float32)
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            for c in (-1, 0, 1):
                o = np.float32([a, b, c]); g = G[(i[..., 0] + a) % f, (i[..., 1] + b) % py, (i[..., 2] + c) % f] + o - t; m = np.minimum(m, (g * g).sum(-1))
    return 1 - np.clip(np.sqrt(m), 0, 1)

def olc(v, a, b): return (v - a) / (b - a)
P = izgara(128, 32, 128)
pe = sum(perlin(P, f, f) * w for f, w in ((4, 1), (8, .5), (16, .25), (32, .12))); pe = np.clip(olc(pe, -.75, .75), 0, 1)
wo = worley(P, 6, 6) * .6 + worley(P, 13, 13) * .27 + worley(P, 27, 27) * .13
a = np.clip(olc(pe, 0, 1) * (1 - wo) + wo, 0, 1); a = np.clip(olc(a, np.percentile(a, 1), np.percentile(a, 99.5)), 0, 1)
Q = izgara(32, 32, 32); b = worley(Q, 3, 3) * .55 + worley(Q, 6, 6) * .3 + worley(Q, 12, 12) * .15; b = np.clip(olc(b, np.percentile(b, 1), np.percentile(b, 99)), 0, 1)
yaz = lambda v: np.round(v * 255).astype(np.uint8).transpose(2, 1, 0).tobytes()      # sira: z dilimleri, icinde y satirlari, icinde x
open(sys.argv[1] + '/bulut.bin', 'wb').write(yaz(a) + yaz(b)); print('bulut.bin', a.shape, 'ort %.2f' % a.mean(), b.shape, 'ort %.2f' % b.mean())
from PIL import Image
Image.fromarray(np.round(np.hstack([a[:, 10], a[:, 22], np.kron(b[:, 5], np.ones((4, 4)))]) * 255).astype(np.uint8)).save('goruntu/_bulut.png')
