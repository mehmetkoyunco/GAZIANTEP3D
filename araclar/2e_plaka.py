# Uydurma plakalar (gercek plakalarda olmayan Turkce harflerle), taksi levhasi ve otobus yazilari -> plaka.png (4 x 8 kare, 256 x 57)
#   python 2e_plaka.py <cikis klasoru>
import sys, random
from PIL import Image, ImageDraw, ImageFont
OUT = sys.argv[1]; W, H = 256, 64; T = Image.new('RGB', (W * 4, H * 8)); r = random.Random(27); F = lambda b, f='bahnschrift.ttf': ImageFont.truetype(f'C:/Windows/Fonts/{f}', b)
def ort(d, k, s, f, c): d.text(((k[0] + k[2]) / 2, (k[1] + k[3]) / 2), s, c, f, anchor='mm')
# Plaka uc bolgeden olusur, golgelendirici her bolgeyi baska kareden alir (binlerce ayri plaka): il + harfler | ilk rakamlar | son iki rakam (405. noktadan sonra).
# 0-15: iki harf + dort rakam (ikinci bolge 307'den), 16-27: uc harf + uc rakam (353'ten); araba.gdshader ayni sayilari kullanir
Y = F(104, 'arialnb.ttf'); RW = Y.getlength('0')
for n in range(28):
    im = Image.new('RGB', (W * 2, H * 2), (236, 236, 232)); d = ImageDraw.Draw(im); d.rectangle((0, 0, 46, H * 2), (16, 48, 150)); ort(d, (0, 78, 46, 122), 'TR', F(30), (240, 240, 240)); d.rectangle((2, 2, W * 2 - 3, H * 2 - 3), outline=(20, 20, 20), width=4)
    uc = n > 15; il = '27' if r.random() < .86 else r.choice(['31', '46', '63', '02', '79', '80']); ha = ''.join(r.choice('ÖÜŞÇĞ') if i == 1 else r.choice('ABDEFGHKLMNPRSTVYZ') for i in range(3 if uc else 2)); no = str(r.randint(100, 999) if uc else r.randint(1000, 9999))
    q = f'{il} {ha}'; g = int(Y.getlength(q)) + 4; h = Image.new('L', (g, H * 2)); ImageDraw.Draw(h).text((2, H + 4), q, 255, Y, anchor='lm'); x0, x1 = 56, 348 if uc else 296
    if g > x1 - x0: h = h.resize((x1 - x0, H * 2), Image.LANCZOS)
    im.paste((12, 12, 12), ((x0 + x1 - h.width) // 2, 0), h); d.text((405 - RW * (len(no) - 2), H + 4), no, (12, 12, 12), Y, anchor='lm'); T.paste(im.resize((W, H), Image.LANCZOS), (n % 4 * W, n // 4 * H))
for i, s in enumerate(['TAKSİ', '27 KARATAŞ', '48 ÜNİVERSİTE', '33 İBRAHİMLİ']):
    im = Image.new('RGB', (W * 2, H * 2)); d = ImageDraw.Draw(im); b = 118
    while F(b).getlength(s) > W * 2 - 40: b -= 2
    ort(d, (0, 0, W * 2, H * 2 + 4), s, F(b), (255, 255, 255)); im = im.resize((W, H), Image.LANCZOS)
    if i:                                                               # nokta nokta yanan yazi
        q = im.resize((86, 21), Image.BOX).resize((W, H), Image.NEAREST); im = q
    T.paste(im, (i * W, 7 * H))
T.save(f'{OUT}/plaka.png'); print('plaka.png')
