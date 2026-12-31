# Oyunun butun yuzey dokularini sifirdan uretir (dis kaynak kullanilmaz).
#   python 2_doku.py <cikis klasoru>
import sys, os
import numpy as np
import cv2
from PIL import Image, ImageDraw, ImageFont, ImageFilter

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
N = 1024


def noise(beta, lo=1, hi=None, seed=0, n=N):
    """Kenarlari birbirine uyan gurultu (ortalama 0, sapma 1)."""
    rng = np.random.default_rng(seed)
    F = np.fft.rfft2(rng.standard_normal((n, n)).astype(np.float32))
    fy = np.abs(np.fft.fftfreq(n)[:, None] * n)
    fx = np.fft.rfftfreq(n)[None, :] * n
    f = np.hypot(fx, fy)
    f[0, 0] = 1
    A = f ** (-beta)
    A[f < lo] = 0
    if hi:
        A[f > hi] = 0
    A[0, 0] = 0
    r = np.fft.irfft2(F * A, s=(n, n)).astype(np.float32)
    return (r - r.mean()) / (r.std() + 1e-9)


def normal(h, strength):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    l = np.sqrt(dx * dx + dy * dy + 1)
    return np.dstack([(-dx / l) * .5 + .5, (dy / l) * .5 + .5, (1 / l) * .5 + .5])


def save(name, rgb, h, strength, rough):
    a = np.dstack([np.clip(rgb, 0, 255), np.clip(np.broadcast_to(rough, h.shape), 0, 1) * 255]).astype(np.uint8)
    Image.fromarray(a, 'RGBA').save(f'{OUT}/{name}.png', compress_level=4)
    Image.fromarray((np.clip(normal(h, strength), 0, 1) * 255).astype(np.uint8), 'RGB').save(f'{OUT}/{name}_n.png', compress_level=4)


def col(*c):
    return np.array(c, np.float32)[None, None, :]


def ashlar(rows, wmin, wmax, tile_m, joint, seed, bevel=0.03):
    """Duzensiz genislikte tas siralari: tas numarasi, kenara uzaklik (m)."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N * tile_m
    ids = np.zeros((N, N), np.int32)
    d = np.zeros((N, N), np.float32)
    rh = tile_m / rows
    k = 0
    for r in range(rows):
        ws = []
        while sum(ws) < tile_m - wmin * .5:
            ws.append(rng.uniform(wmin, wmax))
        ws = np.array(ws) * tile_m / sum(ws)
        off = rng.uniform(0, tile_m)
        ed = np.concatenate([[0], np.cumsum(ws)])
        m = slice(int(round(r * N / rows)), int(round((r + 1) * N / rows)))
        xx = (x[m] + off) % tile_m
        j = np.clip(np.searchsorted(ed, xx, side='right') - 1, 0, len(ws) - 1)
        ids[m] = k + j
        dx = np.minimum(xx - ed[j], ed[j + 1] - xx)
        yy = y[m] - r * rh
        d[m] = np.minimum(dx, np.minimum(yy, rh - yy))
        k += len(ws)
    prof = np.clip((d - joint) / bevel, 0, 1)
    return ids, prof, rng.random((k, 4)).astype(np.float32)


# --- asfalt: 4 m
g1, g2, lowf = noise(0, 120, 400, 1), noise(0, 60, 200, 2), noise(1.4, 1, 24, 3)
stones = np.clip(g1 - 1.1, 0, 2)
v = 92 + g1 * 7 + g2 * 5 + lowf * 4 + stones * 34
save('asfalt', np.dstack([v * 1.01, v, v * .985]), g1 * .5 + g2 * .6 + stones, .55, .86 - stones * .08 + lowf * .02)

# --- kilit parke: 2 m, 20x10 cm
y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N * 2
row = np.floor(y / .1).astype(int)
xs = (x + (row % 2) * .1) % 2
cx = np.floor(xs / .2).astype(int)
d = np.minimum(np.minimum(xs % .2, .2 - xs % .2), np.minimum(y % .1, .1 - y % .1))
p = np.clip((d - .0025) / .007, 0, 1)
rnd = np.random.default_rng(4).random((20, 10, 3)).astype(np.float32)[row % 20, cx % 10]
n1, n2 = noise(.6, 30, 400, 5), noise(1.5, 1, 20, 6)
red = (rnd[..., 0] < .16)[..., None]
base = np.where(red, col(168, 112, 96), col(168, 163, 154)) * (.86 + rnd[..., 1:2] * .26)
rgb = base * (.42 + .58 * p[..., None]) + (n1 * 5 + n2 * 5)[..., None]
save('parke', rgb, p * 3 + n1 * .12, .55, .84)
del red, base, rgb, rnd

# --- eski carsi zemini, kesme bazalt/kirec tas: 3 m
ids, p, R = ashlar(9, .28, .62, 3.0, .006, 7, .022)
t = R[ids]
c = np.where((t[..., 0] < .4)[..., None], col(126, 122, 118), col(174, 160, 138)) * (.82 + t[..., 1:2] * .32)
n1, n2 = noise(1.0, 8, 300, 8), noise(1.5, 1, 16, 9)
save('tas_zemin', c * (.40 + .60 * p[..., None]) + (n1 * 6 + n2 * 5)[..., None], p * 3.2 + n1 * .28 + t[..., 2] * .5, .55, .66 + n1 * .04)

# --- Antep evi duvari, bal rengi kesme tas: 3 m
ids, p, R = ashlar(10, .42, .86, 3.0, .004, 11, .012)
t = R[ids]
c = col(226, 203, 160) * (.86 + t[..., 0:1] * .20) + (t[..., 1:2] - .5) * col(14, 4, -16)
n1, n2 = noise(.9, 10, 400, 12), noise(1.6, 1, 12, 13)
pit = np.clip(noise(.3, 50, 250, 14) - 1.7, 0, 1.5)
save('tas_duvar', c * (.60 + .40 * p[..., None]) + (n1 * 5 + n2 * 7 - pit * 46)[..., None], p * 2.2 + n1 * .35 - pit * 1.6 + t[..., 2] * .5, .6, .9)

# --- siva (duvar rengiyle carpilir): 4 m
n1, n2, n3 = noise(.35, 60, 420, 15), noise(1.4, 1, 30, 16), noise(1.8, 1, 6, 17)
v = 226 + n1 * 4.5 + n2 * 6 + n3 * 5
save('siva', np.dstack([v, v * .995, v * .985]), n1 * .5 + n2 * .1, .5, .92)

# --- kiremit: 2 m, 10 sutun x 6 sira
u = (x / .2) % 1
w = (y / (2 / 6)) % 1
r_i, c_i = np.floor(y / (2 / 6)).astype(int) % 6, np.floor(x / .2).astype(int) % 10
t = np.random.default_rng(18).random((6, 10, 3)).astype(np.float32)[r_i, c_i]
prof = np.sqrt(np.clip(1 - ((u - .5) * 2.05) ** 2, 0, 1))
h = prof * 5 + w * 2.6
n1 = noise(1.0, 6, 300, 19)
sh = (.52 + .48 * prof) * np.clip(.55 + w * 6, 0, 1) * np.clip(1.0 - np.clip(w - .93, 0, 1) * 3, 0, 1)
save('kiremit', col(196, 98, 62) * (.74 + t[..., :1] * .42) * sh[..., None] + (t[..., 1:2] - .5) * col(26, 14, 6) + n1[..., None] * 7, h + n1 * .15, .34, .84)

# --- cati betonu: 4 m
n1, n2, n3 = noise(.5, 40, 420, 20), noise(1.5, 1, 40, 21), noise(1.7, 1, 8, 22)
st = np.clip(n3 - .5, 0, 2)
v = 172 + n1 * 5 + n2 * 8 - st * 13
save('beton', np.dstack([v * 1.01, v, v * .965]), n1 * .5 + n2 * .3, .5, .9)

# --- toprak: 4 m
n1, n2, n3 = noise(.45, 30, 420, 23), noise(1.3, 1, 40, 24), np.clip(noise(0, 60, 160, 25) - 1.9, 0, 1.2)
save('toprak', col(168, 138, 102) + (n1 * 9 + n2 * 9 + n3 * 30)[..., None] * col(1, .98, .92), n1 * .7 + n2 * .8 + n3 * 2, .6, .95)

# --- cimen: 2 m
rng = np.random.default_rng(26)
g = np.zeros((N, N, 3), np.float32) + col(46, 74, 26)
hh = np.zeros((N, N), np.float32)
for layer in range(4):
    img = Image.fromarray(np.clip(g, 0, 255).astype(np.uint8))
    dr = ImageDraw.Draw(img)
    hi = Image.fromarray(hh)
    dh = ImageDraw.Draw(hi)
    for _ in range(13000):
        px, py = rng.random(2) * N
        a, L = rng.random() * 6.283, rng.uniform(9, 26)
        qx, qy = px + np.cos(a) * L, py + np.sin(a) * L
        k = .55 + layer * .17 + rng.random() * .34
        q = rng.random()
        c = (94, 142, 46) if q < .62 else ((128, 164, 62) if q < .9 else (172, 168, 92))
        f = tuple(int(min(255, z * k)) for z in c)
        for ox in (0, N if min(px, qx) < 0 else (-N if max(px, qx) > N else 0)):
            for oy in (0, N if min(py, qy) < 0 else (-N if max(py, qy) > N else 0)):
                dr.line((px + ox, py + oy, qx + ox, qy + oy), fill=f, width=2)
                dh.line((px + ox, py + oy, qx + ox, qy + oy), fill=float(layer + rng.random()), width=2)
    g, hh = np.asarray(img, np.float32), np.asarray(hi, np.float32).copy()
g = g + (noise(1.5, 1, 10, 27) * 7)[..., None]
save('cimen', g, cv2.GaussianBlur(hh, (0, 0), .8, borderType=cv2.BORDER_WRAP if False else cv2.BORDER_REFLECT), .55, .93)

# --- genel amacli gurultu: R genis, G orta, B ince, A hucre
rng = np.random.default_rng(28)
m = np.full((N * 3, N * 3), 255, np.uint8)
gy, gx = np.mgrid[0:16, 0:16]
sx = ((gx + rng.random((16, 16))) * 64).astype(int) % N
sy = ((gy + rng.random((16, 16))) * 64).astype(int) % N
for a in range(3):
    for b in range(3):
        m[sy + a * N, sx + b * N] = 0
cell = cv2.distanceTransform(m, cv2.DIST_L2, 5)[N:2 * N, N:2 * N]
q = lambda z, s=.19: np.clip(z * s + .5, 0, 1)
im = np.dstack([q(noise(1.7, 1, 60, 29)), q(noise(1.1, 4, 200, 30)), q(noise(.2, 60, 500, 31)), np.clip(cell / 62, 0, 1)])
Image.fromarray((im * 255).astype(np.uint8), 'RGBA').save(f'{OUT}/gurultu.png', compress_level=4)
del m, cell, im


# --- dukkan tabelalari: 4 sutun x 24 sira, her biri 512x85
NAMES = '''KEBAP SALONU|ANTEP BAKLAVASI|KATMERCİ|BEYRAN SALONU|LAHMACUN PİDE|CİĞERCİ|KÜNEFE|KURUYEMİŞ|FISTIK PAZARI|BAHARATÇI|BAKIRCI|KUYUMCU
SARRAF|ECZANE|BERBER|KUAFÖR|TERZİ|MANAV|MARKET|BAKKAL|KASAP|EKMEK FIRINI|PASTANE|KAHVEHANE|ÇAY OCAĞI|KIRAATHANE|DÖNER|BÜFE|KIRTASİYE|KİTABEVİ
AYAKKABI|GİYİM|TUHAFİYE|HALI KİLİM|KUTNU KUMAŞ|SEDEF İŞLERİ|YEMENİCİ|HIRDAVAT|NALBUR|ELEKTRİK|TELEFON TAMİR|BİLGİSAYAR|OPTİK|EMLAK|SİGORTA
DİŞ HEKİMİ|VETERİNER|ÇİÇEKÇİ|LASTİKÇİ|BİSİKLETÇİ|SPOR MALZEMELERİ|OYUNCAK|MOBİLYA|PERDE|ZÜCCACİYE|ÇEYİZ|GELİNLİK|FOTOĞRAF|MATBAA|OTEL|LOKANTA
ÇORBACI|BALIKÇI|TATLICI|DONDURMA|NOHUT DÜRÜM|MENENGİÇ KAHVESİ|ŞEKERCİ|TURŞUCU|PEYNİRCİ|YUFKACI|SİMİTÇİ|SALÇA NAR EKŞİSİ|KURU PATLICAN|ANTEP FISTIĞI
YUVALAMA EVİ|ALİ NAZİK|SAAT TAMİR|ANAHTARCI|DERİ ÇANTA|GÜMÜŞ|HEDİYELİK EŞYA|ÇANTA VALİZ|İPLİK DÜĞME|BEYAZ EŞYA|AV MALZEMELERİ|CAM AYNA|ÇERÇEVE
KUMAŞÇI|MÜZİK EVİ|TERLİKÇİ|KOZMETİK|ŞARKÜTERİ|PİDECİ|KAHVALTI SALONU|MEYVE SUYU'''.replace('\n', '|').split('|')
PAL = [((196, 22, 28), (255, 255, 255)), ((250, 200, 20), (170, 20, 20)), ((14, 92, 52), (255, 236, 150)), ((18, 62, 140), (255, 255, 255)), ((250, 250, 246), (190, 20, 24)),
       ((24, 24, 26), (250, 205, 70)), ((110, 52, 22), (255, 232, 180)), ((0, 134, 150), (255, 255, 255)), ((250, 250, 246), (16, 70, 150)), ((226, 96, 16), (255, 255, 255)), ((120, 16, 44), (250, 226, 170)), ((250, 250, 246), (10, 110, 60))]
FN = [f for f in ('arialbd', 'impact', 'georgiab', 'trebucbd', 'verdanab', 'timesbd', 'seguisb', 'ariblk', 'framd', 'cambriab', 'constanb') if os.path.exists(f'C:/Windows/Fonts/{f}.ttf')]
rng = np.random.default_rng(50)
W, H = 512, 85
at = Image.new('RGB', (2048, 2048), (60, 60, 60))
for i in range(96):
    bg, fg = PAL[rng.integers(len(PAL))]
    im = Image.new('RGB', (W * 2, H * 2), bg)
    d = ImageDraw.Draw(im)
    st = rng.integers(4)
    if st == 1:
        d.rectangle((8, 8, W * 2 - 9, H * 2 - 9), outline=fg, width=6)
    elif st == 2:
        d.rectangle((0, H * 2 - 22, W * 2, H * 2), fill=fg)
    elif st == 3:
        d.rectangle((0, 0, 150, H * 2), fill=fg)
        d.ellipse((35, 45, 115, 125), fill=bg)
    x0 = 165 if st == 3 else 20
    txt, fs = NAMES[i % len(NAMES)], 118
    fn = f'C:/Windows/Fonts/{FN[rng.integers(len(FN))]}.ttf'
    while True:
        f = ImageFont.truetype(fn, fs)
        b = d.textbbox((0, 0), txt, font=f)
        if b[2] - b[0] < W * 2 - x0 - 26 and b[3] - b[1] < H * 2 - 44:
            break
        fs -= 4
    d.text((x0 + (W * 2 - x0 - 20 - (b[2] - b[0])) / 2 - b[0], (H * 2 - (16 if st == 2 else 0) - (b[3] - b[1])) / 2 - b[1]), txt, font=f, fill=fg)
    at.paste(im.resize((W, H), Image.LANCZOS), ((i % 4) * W, (i // 4) * H))
at.save(f'{OUT}/tabela.png', compress_level=4)
print('dokular:', ', '.join(sorted(os.listdir(OUT))), '| yazi tipleri', len(FN), '| tabela', len(NAMES))
