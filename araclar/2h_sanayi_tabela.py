# Sanayi siteleri icin tabela dokusu: 2 sutun x 24 sira, her biri 512 x 85. Yalniz is adi yazar; gercek isletme ya da marka adi yoktur.
import os, re
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'oyun', 'doku')
AD = '''OTO TAMİR|OTO ELEKTRİK|KAPORTA BOYA|MOTOR YENİLEME|REKTEFİYE|TORNA FREZE|EGZOZ|LASTİK JANT|ROT BALANS|OTO DÖŞEME|OTO CAM|FREN BALATA
ŞANZIMAN TAMİRİ|RADYATÖR|AKÜ SATIŞ SERVİS|OTO YEDEK PARÇA|HİDROLİK PNÖMATİK|KAYNAK ATÖLYESİ|DEMİR DOĞRAMA|ALÜMİNYUM DOĞRAMA|PVC DOĞRAMA|MOBİLYA İMALATI|KERESTE|MARANGOZ
CNC İŞLEME|KALIP İMALATI|DÖKÜM|MAKİNA İMALATI|TEKSTİL MAKİNALARI|İPLİK|AYAKKABI İMALATI|PLASTİK ENJEKSİYON|AMBALAJ|OTO KLİMA|SOĞUTMA|LPG MONTAJ
TRAKTÖR SERVİSİ|TIR SERVİSİ|DORSE İMALATI|KAMYON PARÇALARI|OTO KURTARMA|HURDA METAL|BOBİNAJ|ELEKTRİK MOTORU|RULMAN KAYIŞ|CIVATA SOMUN|SAC LEVHA|TAKIM HIRDAVAT'''.replace('\n', '|').split('|')
assert len(AD) == 48, len(AD)
ALT = ['Her marka araca servis', 'Toptan & Perakende', 'Usta işi', 'Garantili işçilik', 'Yedek parça bulunur', 'İmalat ve montaj', 'Ölçüye göre yapılır', 'Küçük Sanayi Sitesi', 'Servis hizmeti', '1985\'ten beri']
PAL = [((22, 62, 132), (255, 255, 255)), ((186, 24, 30), (255, 255, 255)), ((240, 190, 28), (28, 28, 30)), ((244, 243, 238), (22, 66, 140)), ((244, 243, 238), (176, 22, 28)), ((26, 27, 30), (246, 204, 84)),
       ((40, 44, 50), (255, 255, 255)), ((212, 92, 24), (255, 255, 255)), ((18, 84, 52), (255, 255, 255)), ((60, 64, 70), (240, 200, 40)), ((244, 243, 238), (30, 32, 36)), ((12, 98, 134), (255, 236, 120))]
FN = [f for f in ('arialbd', 'impact', 'trebucbd', 'verdanab', 'seguisb', 'ariblk', 'framd', 'bahnschrift') if os.path.exists(f'C:/Windows/Fonts/{f}.ttf')]
r = np.random.default_rng(27); tw, th = 1024, 170; at = Image.new('RGB', (1024, 2048), (60, 60, 60))
kar = lambda a, b, t: tuple(int(x + (y - x) * t) for x, y in zip(a, b))
for i, ad in enumerate(AD):
    bg, fg = PAL[int(r.integers(len(PAL)))]; im = Image.new('RGB', (tw, th), bg); d = ImageDraw.Draw(im)
    for y in range(th): d.line((0, y, tw, y), fill=kar(bg, (255, 255, 255) if y < th * .5 else (0, 0, 0), abs(y / th - .5) * .18))
    st = int(r.integers(6)); x0, x1 = 26, tw - 26; al = r.random() < .5
    if st == 1: d.rectangle((9, 9, tw - 10, th - 10), outline=fg, width=5)
    elif st == 2: d.rectangle((0, th - 18, tw, th), fill=fg)
    elif st == 3:                                                        # disli carki
        x0 = 194; c = (88, 84); [d.polygon([(c[0] + np.cos(a + e) * q, c[1] + np.sin(a + e) * q) for e, q in ((-.16, 46), (-.11, 64), (.11, 64), (.16, 46))], fill=fg) for a in np.arange(10) * np.pi / 5]; d.ellipse((c[0] - 48, c[1] - 48, c[0] + 48, c[1] + 48), fill=fg); d.ellipse((c[0] - 20, c[1] - 20, c[0] + 20, c[1] + 20), fill=bg)
    elif st == 4:                                                        # ingiliz anahtari
        x0 = 194; d.line((52, 128, 126, 50), fill=fg, width=20); [d.ellipse((x - 27, y - 27, x + 27, y + 27), fill=fg) for x, y in ((48, 130), (130, 46))]; d.polygon([(130, 46), (146, 18), (160, 34)], fill=kar(bg, (255, 255, 255), .06)); d.ellipse((39, 121, 57, 139), fill=bg)
    elif st == 5: d.rectangle((0, 0, tw, 12), fill=fg); d.rectangle((0, th - 12, tw, th), fill=fg)
    fs = 128; fn = f'C:/Windows/Fonts/{FN[int(r.integers(len(FN)))]}.ttf'
    while True:
        f = ImageFont.truetype(fn, fs); b = d.textbbox((0, 0), ad, font=f)
        if b[2] - b[0] < x1 - x0 and b[3] - b[1] < th - (78 if al else 50): break
        fs -= 3
    x = x0 + (x1 - x0 - (b[2] - b[0])) / 2 - b[0]; y = (th - (34 if al else 0) - (b[3] - b[1])) / 2 - b[1]; d.text((x + 3, y + 4), ad, font=f, fill=kar(bg, (0, 0, 0), .4)); d.text((x, y), ad, font=f, fill=fg)
    if al: g = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 29); s = ALT[int(r.integers(len(ALT)))]; q = d.textlength(s, font=g); d.text((x0 + (x1 - x0 - q) / 2, th - 48), s, font=g, fill=kar(fg, bg, .15))
    d.rectangle((0, 0, tw - 1, th - 1), outline=kar(bg, (0, 0, 0), .45), width=5)
    k = np.asarray(im).astype(np.float32); n = np.asarray(Image.fromarray((r.random((3, 9)) * 255).astype(np.uint8)).resize((tw, th), Image.BICUBIC)).astype(np.float32) / 255; ak = np.asarray(Image.fromarray((r.random((1, 260)) * 255).astype(np.uint8)).resize((tw, th), Image.BICUBIC)).astype(np.float32) / 255; ince = np.asarray(Image.fromarray((r.random((th // 2, tw // 2)) * 255).astype(np.uint8)).resize((tw, th), Image.BILINEAR)).astype(np.float32) / 255; ken = np.clip(1 - np.minimum(np.minimum(np.arange(tw)[None, :], np.arange(tw)[None, ::-1]), np.minimum(np.arange(th)[:, None], np.arange(th)[::-1, None])) / 26.0, 0, 1)
    kir = np.clip((n - .35) * .16, 0, .09) + np.clip((ak - .70) * .5, 0, .11) * (np.arange(th)[:, None] / th) ** .7 + ken ** 2 * .16 + (ince - .5) * .035; kir = np.clip(kir, 0, .3); k = k * (1 - kir[..., None]) + np.array([96, 88, 76]) * kir[..., None] * .8       # sanayi tozu ve yagmur izi
    at.paste(Image.fromarray(k.clip(0, 255).astype(np.uint8)).resize((512, 85), Image.LANCZOS), ((i % 2) * 512, (i // 2) * 85))
at.save(f'{OUT}/tabela2.png', compress_level=4)
q = open(f'{OUT}/tabela.png.import', encoding='utf8').read()
if not os.path.exists(f'{OUT}/tabela2.png.import'): open(f'{OUT}/tabela2.png.import', 'w', encoding='utf8').write(re.sub(r'\[remap\][\s\S]*?\[params\]', '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]', q))
print('sanayi tabelasi', len(AD), 'yazi tipi', len(FN))
