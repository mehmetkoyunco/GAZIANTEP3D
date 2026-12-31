# Trafik levhalari (4 x 4 kare, kare basina 256) -> oyun/doku/levha.png. Saydam zemin: levhanin bicimi alfadan gelir.
# Turkiye'deki resmi isaretlerin bicim ve renkleri: 0 girilmez, 1 tek yon, 2 yol ver, 3 dur, 4 donel kavsak, 5 yaya gecidi, 6-14 hiz siniri, 15 kirmizi isik denetimi
import os, sys, math
from PIL import Image, ImageDraw, ImageFont
OUT = sys.argv[1] if len(sys.argv) > 1 else 'oyun/doku'
S, K = 256, 4 # cizim 4 kat buyuk, sonra kucultulur
KIR, MAV, SIY, BEY = (196, 22, 30), (10, 74, 156), (18, 18, 20), (246, 246, 244)
F = 'C:/Windows/Fonts/arialbd.ttf'

def yeni():
    im = Image.new('RGBA', (S * K, S * K), (0, 0, 0, 0)); return im, ImageDraw.Draw(im)
def v(*a): return [round(q * S * K) for q in a]
def daire(d, r, c, x=.5, y=.5): d.ellipse(v(x - r, y - r, x + r, y + r), fill=c)
def cokgen(d, P, c): d.polygon([tuple(v(*p)) for p in P], fill=c)
def yuvarlak(P, r, n=9): # koseleri yuvarlatilmis cokgen
    O = []; m = len(P)
    for i in range(m):
        a, b, c = P[i - 1], P[i], P[(i + 1) % m]; u = ((a[0] - b[0]), (a[1] - b[1])); w = ((c[0] - b[0]), (c[1] - b[1])); lu, lw = math.hypot(*u), math.hypot(*w); u = (u[0] / lu, u[1] / lu); w = (w[0] / lw, w[1] / lw)
        ac = math.acos(max(-1, min(1, u[0] * w[0] + u[1] * w[1]))); t = r / math.tan(ac / 2); p0 = (b[0] + u[0] * t, b[1] + u[1] * t); p2 = (b[0] + w[0] * t, b[1] + w[1] * t)
        for k in range(n + 1):
            q = k / n; O.append(((1 - q) ** 2 * p0[0] + 2 * q * (1 - q) * b[0] + q * q * p2[0], (1 - q) ** 2 * p0[1] + 2 * q * (1 - q) * b[1] + q * q * p2[1]))
    return O
def yazi(d, m, boy, c, y=.5, en=.9):
    b = int(boy * S * K); f = ImageFont.truetype(F, b)
    while d.textlength(m, font=f) > en * S * K: b -= 4; f = ImageFont.truetype(F, b)
    x0, y0, x1, y1 = d.textbbox((0, 0), m, font=f); d.text((S * K / 2 - (x0 + x1) / 2, y * S * K - (y0 + y1) / 2), m, font=f, fill=c)
def kutu(d, m, r, c): d.rounded_rectangle(v(.5 - m, .5 - m, .5 + m, .5 + m), radius=r * S * K, fill=c)
def ok(d, a, b, w, bas, c): # a'dan b'ye ok
    ux, uy = b[0] - a[0], b[1] - a[1]; L = math.hypot(ux, uy); ux, uy = ux / L, uy / L; nx, ny = -uy, ux; k = (b[0] - ux * bas, b[1] - uy * bas)
    cokgen(d, [(a[0] + nx * w, a[1] + ny * w), (k[0] + nx * w, k[1] + ny * w), (k[0] + nx * bas * .72, k[1] + ny * bas * .72), b, (k[0] - nx * bas * .72, k[1] - ny * bas * .72), (k[0] - nx * w, k[1] - ny * w), (a[0] - nx * w, a[1] - ny * w)], c)

L = []
im, d = yeni(); daire(d, .49, BEY); daire(d, .475, KIR); d.rounded_rectangle(v(.13, .405, .87, .595), radius=.012 * S * K, fill=BEY); L.append(im) # girilmez
im, d = yeni(); kutu(d, .49, .05, BEY); kutu(d, .47, .04, MAV); ok(d, (.5, .86), (.5, .13), .075, .27, BEY); L.append(im) # tek yon
U = [(.5, .955), (.015, .115), (.985, .115)]; U2 = [(.5, .745), (.198, .222), (.802, .222)]
im, d = yeni(); cokgen(d, yuvarlak(U, .055), BEY); cokgen(d, yuvarlak([(.5, .935), (.035, .128), (.965, .128)], .05), KIR); cokgen(d, yuvarlak(U2, .02), BEY); L.append(im) # yol ver
sek = lambda r: [(.5 + r * math.cos(math.pi / 8 + k * math.pi / 4), .5 + r * math.sin(math.pi / 8 + k * math.pi / 4)) for k in range(8)]
im, d = yeni(); cokgen(d, sek(.525), BEY); cokgen(d, sek(.495), KIR); yazi(d, 'DUR', .36, BEY, .5, .74); L.append(im) # dur
im, d = yeni(); daire(d, .49, BEY); daire(d, .47, MAV) # donel kavsak: saat yonunun tersine uc ok
for k in range(3):
    a0 = math.radians(-90 + k * 120 + 34); a1 = a0 - math.radians(72); R, w = .262, .048; P = [(.5 + (R + w) * math.cos(a0 + (a1 - a0) * q / 20), .5 + (R + w) * math.sin(a0 + (a1 - a0) * q / 20)) for q in range(21)] + [(.5 + (R - w) * math.cos(a0 + (a1 - a0) * q / 20), .5 + (R - w) * math.sin(a0 + (a1 - a0) * q / 20)) for q in range(20, -1, -1)]; cokgen(d, P, BEY)
    e = (.5 + R * math.cos(a1), .5 + R * math.sin(a1)); t = (math.sin(a1), -math.cos(a1)); n = (math.cos(a1), math.sin(a1)); cokgen(d, [(e[0] + n[0] * .115, e[1] + n[1] * .115), (e[0] - n[0] * .115, e[1] - n[1] * .115), (e[0] + t[0] * .155 - n[0] * .02, e[1] + t[1] * .155 - n[1] * .02)], BEY)
L.append(im)
im, d = yeni(); kutu(d, .49, .05, BEY); kutu(d, .47, .04, MAV); cokgen(d, [(.5, .10), (.08, .86), (.92, .86)], BEY) # yaya gecidi
for k in range(5): x = .235 + k * .132; cokgen(d, [(x - .034 + (x - .5) * .0, .745), (x + .034, .745), (x + .045 + (x - .5) * .14, .83), (x - .045 + (x - .5) * .14, .83)], SIY)
daire(d, .042, SIY, .515, .325); cokgen(d, [(.485, .375), (.55, .378), (.560, .52), (.492, .53)], SIY); cokgen(d, [(.494, .505), (.553, .505), (.612, .705), (.560, .715), (.515, .575), (.452, .715), (.398, .703), (.470, .56)], SIY); cokgen(d, [(.548, .385), (.632, .49), (.606, .515), (.538, .445)], SIY); cokgen(d, [(.490, .385), (.408, .485), (.434, .512), (.502, .44)], SIY); L.append(im)
for h in (20, 30, 40, 50, 70, 80, 90, 110, 130): im, d = yeni(); daire(d, .49, BEY); daire(d, .478, KIR); daire(d, .372, BEY); yazi(d, str(h), .46 if h < 100 else .37, SIY, .5, .62); L.append(im) # hiz siniri
im, d = yeni(); d.rounded_rectangle(v(.05, .02, .95, .98), radius=.05 * S * K, fill=BEY); d.rounded_rectangle(v(.07, .04, .93, .96), radius=.04 * S * K, fill=MAV); d.rounded_rectangle(v(.16, .13, .40, .60), radius=.05 * S * K, fill=SIY) # kirmizi isik denetimi: isik ve kamera
for k, c in enumerate(((236, 30, 30), (92, 66, 16), (16, 70, 36))): daire(d, .058, c, .28, .215 + k * .147)
d.rounded_rectangle(v(.50, .24, .82, .46), radius=.03 * S * K, fill=BEY); daire(d, .072, SIY, .62, .35); daire(d, .040, BEY, .62, .35); cokgen(d, [(.70, .24), (.74, .18), (.80, .18), (.82, .24)], BEY); yazi(d, 'KIRMIZI IŞIK', .095, BEY, .72, .78); yazi(d, 'DENETİMİ', .095, BEY, .845, .78); L.append(im)

A = Image.new('RGBA', (S * 4, S * 4), (0, 0, 0, 0))
for i, im in enumerate(L):
    k = im.resize((S - 12, S - 12), Image.LANCZOS); x, y = (i % 4) * S + 6, (i // 4) * S + 6; A.paste(k, (x, y))
# saydam yerlere en yakin rengi yay: kucultulmus dokuda koyu cizgi cikmasin
import numpy as np, cv2
a = np.array(A).astype(np.float32); al = a[..., 3:4] / 255; c = a[..., :3] * al; w = al.copy(); son = a[..., :3].copy(); dolu = al[..., 0] > .5
for r in (3, 9, 27, 81):
    cb = cv2.GaussianBlur(c, (0, 0), r / 2); wb = cv2.GaussianBlur(w[..., 0], (0, 0), r / 2)[..., None]; y = (wb[..., 0] > 1e-4) & ~dolu; son[y] = (cb / np.maximum(wb, 1e-6))[y]; dolu |= y
a[..., :3] = np.where(al > .98, a[..., :3], son); Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA').save(os.path.join(OUT, 'levha.png')); print('levha.png', len(L))
z = Image.new('RGB', A.size, (120, 128, 134)); z.paste(A, (0, 0), A); z.save('goruntu/_z1.jpg', quality=92)
