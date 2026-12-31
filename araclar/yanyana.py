# Gercek fotograf (sol) ile oyunun ayni noktadan goruntusu (sag):  python -I -X utf8 araclar/yanyana.py cikti.jpg f46 [c08 ...]
import sys, os
from PIL import Image, ImageDraw, ImageFont
FOTO = {**{f'f{k}': f'kale/{k}' for k in ('05', '37', '46', '41', '31', '53')}, **{f'c{k}': f'kurtulus/{k}' for k in ('01', '07', '08', '09')}}
CEKEN = {'kurtulus/01': 'Orhan Erkılıç / VOA, kamu malı'}
yazi = lambda b: ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf', b); R = []; W = 950
def etiket(im, y, b, k):
    d = ImageDraw.Draw(im, 'RGBA'); f = yazi(b); x0, y0, x1, y1 = d.textbbox((0, 0), y, font=f); p = b // 2; w, h = x1 - x0, y1 - y0; X, Y = (10, 10) if k == 'ust' else (im.width - w - 2 * p - 6, im.height - h - 2 * p - 6)
    d.rounded_rectangle((X, Y, X + w + 2 * p, Y + h + 2 * p), p, fill=(0, 0, 0, 150)); d.text((X + p - x0, Y + p - y0), y, font=f, fill=(255, 255, 255, 255))
for ad in sys.argv[2:]:
    k = FOTO[ad]; a = Image.open(f'indirilen/foto/{k}.jpg').convert('RGB'); b = Image.open(f'goruntu/{ad}.jpg').convert('RGB'); en = round(b.height * a.width / a.height); b = b.crop(((b.width - en) // 2, 0, (b.width - en) // 2 + en, b.height)) if en < b.width else b
    h = round(W * a.height / a.width); a, b = a.resize((W, h), 3), b.resize((W, round(W * b.height / b.width)), 3); etiket(a, 'FOTOĞRAF', 22, 'ust'); etiket(b, 'OYUN', 22, 'ust'); etiket(a, CEKEN.get(k, 'Dosseman, CC BY-SA 4.0') + ' (Wikimedia Commons)', 12, 'alt')
    c = Image.new('RGB', (W * 2 + 8, h), 'white'); c.paste(a, (0, 0)); c.paste(b, (W + 8, (h - b.height) // 2)); R.append(c)
S = Image.new('RGB', (R[0].width, sum(r.height + 8 for r in R) - 8), 'white'); y = 0
for r in R: S.paste(r, (0, y)); y += r.height + 8
S.save(sys.argv[1], quality=90); print(sys.argv[1], S.size)
