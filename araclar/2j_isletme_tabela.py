# Haritadaki gercek isletmelerin ve ogrenci sokaklarinin tabelalari: 2 sutun x 24 sira, her biri 512 x 85 (tabela3.png: no 144-191, tabela4.png: no 192-239).
# Yalniz is adi yazar; gercek isletme ya da marka adi yoktur. Sira araclar/isletme.mjs'deki TB listesiyle aynidir.
import os, re
import numpy as np
from PIL import Image, ImageDraw, ImageFont
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'oyun', 'doku')
AD = '''KAFE|COFFEE|KAHVE EVİ|KAFE & BİSTRO|BURGER|PİZZA|ÇİĞ KÖFTE|DÜRÜM|TANTUNİ|TOST & SANDVİÇ|WAFFLE|KUMPİR
MİDYE DOLMA|TAVUK DÖNER|OCAKBAŞI|EV YEMEKLERİ|RESTORAN|KAHVALTI EVİ|LAHMACUN|MAKARNA & SALATA|BANKA|BANKAMATİK|POSTANE|DÖVİZ BÜROSU
FOTOKOPİ|KİTABEVİ|ÖĞRENCİ YURDU|ETÜT MERKEZİ|DİL KURSU|İNTERNET KAFE|OYUN KAFE|SPOR SALONU|OTEL|TIP MERKEZİ|DİŞ KLİNİĞİ|GÜZELLİK SALONU
SÜPERMARKET|KASAP|TATLI & BAKLAVA|KURU TEMİZLEME|TURİZM ACENTESİ|ÇİÇEKÇİ|AYAKKABI|PETSHOP|GÖZLÜK|ERKEK KUAFÖRÜ|BUZ GİBİ MEYVE SUYU|KURUYEMİŞ'''.replace('\n', '|').split('|')
AD4 = '''OTO GALERİ|OTO TAMİR|TOPTAN GIDA|MOTOSİKLET|TELEFON AKSESUAR|NAKLİYAT|ÇOCUK GİYİM|KOMBİ & KLİMA|OTO YIKAMA|BUTİK|ARAÇ KİRALAMA|MEDİKAL
REKLAM TABELA|PVC PENCERE|BALIK EVİ|YAPI MARKET|KARGO|MUTFAK & DOLAP|AVİZE|ERKEK GİYİM|KADIN GİYİM|YATAK|ÇİKOLATA|BİJUTERİ
MÜZİK ALETLERİ|TAVUKÇU|ÇANTA|SERAMİK|ORGANİZASYON|ÇELİK KAPI|NARGİLE KAFE|SPOT EŞYA|KÖFTECİ|GÜVENLİK KAMERA|BÖREKÇİ|SÜT ÜRÜNLERİ
NOTER|PARFÜM|TESETTÜR GİYİM|PİLATES|İŞ ELBİSELERİ|ROT BALANS|PARKE & LAMİNAT|KOKOREÇ|LOKMA TATLISI|AKÜ|TERCÜME BÜROSU|SU BAYİİ'''.replace('\n', '|').split('|')
assert len(AD) == 48 and len(AD4) == 48, (len(AD), len(AD4))
# kendi rengi olanlar: (zemin, yazi)
OZ = {'KAFE': ((30, 34, 33), (238, 214, 168)), 'COFFEE': ((22, 74, 58), (244, 240, 226)), 'KAHVE EVİ': ((74, 46, 30), (244, 224, 186)), 'KAFE & BİSTRO': ((238, 232, 220), (58, 40, 30)), 'BURGER': ((196, 30, 28), (255, 212, 60)), 'PİZZA': ((24, 104, 56), (255, 255, 255)), 'ÇİĞ KÖFTE': ((190, 26, 30), (255, 255, 255)),
      'DÜRÜM': ((240, 186, 30), (120, 16, 18)), 'TANTUNİ': ((28, 28, 30), (250, 190, 50)), 'TOST & SANDVİÇ': ((232, 120, 32), (255, 255, 255)), 'WAFFLE': ((122, 58, 32), (255, 236, 200)), 'KUMPİR': ((250, 204, 60), (90, 40, 20)), 'MİDYE DOLMA': ((18, 60, 110), (255, 255, 255)), 'BANKA': ((20, 62, 128), (255, 255, 255)), 'BANKAMATİK': ((234, 236, 240), (20, 62, 128)),
      'POSTANE': ((248, 200, 30), (24, 44, 110)), 'ÖĞRENCİ YURDU': ((20, 84, 132), (255, 255, 255)), 'OTEL': ((40, 34, 32), (236, 204, 130)), 'TIP MERKEZİ': ((244, 246, 248), (18, 110, 140)), 'DİŞ KLİNİĞİ': ((236, 246, 250), (20, 120, 170)), 'KASAP': ((178, 22, 26), (255, 255, 255)), 'GÜZELLİK SALONU': ((206, 96, 140), (255, 255, 255)),
      'SÜPERMARKET': ((206, 26, 32), (255, 255, 255)), 'ÇİÇEKÇİ': ((236, 240, 228), (40, 110, 50)), 'KİTABEVİ': ((112, 28, 34), (248, 234, 206)), 'SPOR SALONU': ((24, 24, 26), (238, 226, 40)), 'TATLI & BAKLAVA': ((94, 22, 34), (246, 214, 130)),
      'OTO GALERİ': ((22, 24, 30), (236, 238, 242)), 'OTO TAMİR': ((228, 92, 20), (255, 255, 255)), 'MOTOSİKLET': ((26, 26, 28), (240, 60, 40)), 'TELEFON AKSESUAR': ((92, 40, 140), (255, 255, 255)), 'NAKLİYAT': ((240, 190, 24), (28, 40, 90)), 'ÇOCUK GİYİM': ((250, 214, 90), (206, 48, 100)), 'KOMBİ & KLİMA': ((10, 104, 168), (255, 255, 255)),
      'OTO YIKAMA': ((16, 132, 196), (255, 255, 255)), 'BUTİK': ((240, 226, 220), (60, 40, 44)), 'ARAÇ KİRALAMA': ((244, 244, 246), (200, 30, 34)), 'MEDİKAL': ((244, 248, 250), (10, 122, 130)), 'REKLAM TABELA': ((226, 28, 92), (255, 236, 60)), 'BALIK EVİ': ((14, 70, 122), (255, 255, 255)), 'YAPI MARKET': ((244, 128, 20), (20, 26, 40)), 'KARGO': ((250, 206, 30), (150, 20, 26)),
      'AVİZE': ((34, 30, 28), (250, 214, 120)), 'ERKEK GİYİM': ((28, 34, 48), (222, 214, 196)), 'KADIN GİYİM': ((196, 120, 132), (255, 255, 255)), 'YATAK': ((56, 74, 128), (255, 255, 255)), 'ÇİKOLATA': ((66, 36, 22), (240, 208, 160)), 'BİJUTERİ': ((236, 198, 206), (120, 26, 66)), 'TAVUKÇU': ((250, 226, 120), (186, 30, 24)), 'NARGİLE KAFE': ((34, 22, 44), (228, 176, 96)),
      'KÖFTECİ': ((150, 24, 26), (255, 240, 214)), 'GÜVENLİK KAMERA': ((24, 34, 52), (120, 210, 250)), 'SÜT ÜRÜNLERİ': ((240, 246, 250), (26, 90, 170)), 'NOTER': ((248, 248, 248), (190, 20, 26)), 'PARFÜM': ((38, 24, 40), (232, 200, 150)), 'TESETTÜR GİYİM': ((222, 208, 190), (92, 60, 50)), 'PİLATES': ((120, 170, 160), (255, 255, 255)), 'İŞ ELBİSELERİ': ((246, 196, 20), (24, 26, 34)),
      'KOKOREÇ': ((30, 28, 28), (246, 150, 40)), 'LOKMA TATLISI': ((236, 170, 60), (96, 36, 16)), 'AKÜ': ((196, 24, 28), (255, 255, 255)), 'SU BAYİİ': ((40, 140, 206), (255, 255, 255)), 'BÖREKÇİ': ((172, 86, 30), (255, 240, 210)), 'PVC PENCERE': ((244, 246, 248), (24, 96, 60))}
ALT = {'KAFE': 'Kahve · Tatlı · Kitap', 'COFFEE': 'Espresso · Filtre · Soğuk kahve', 'KAFE & BİSTRO': 'Kahvaltı · Öğle · Akşam', 'BURGER': 'Izgara lezzet', 'PİZZA': 'Paket servis', 'ÇİĞ KÖFTE': 'Etsiz · Acılı · Acısız', 'DÜRÜM': 'Öğrenciye indirim', 'TANTUNİ': 'Et · Tavuk', 'EV YEMEKLERİ': 'Her gün taze',
       'FOTOKOPİ': 'Çıktı · Tez · Ciltleme', 'KİTABEVİ': 'Ders kitapları', 'ÖĞRENCİ YURDU': 'Kız - Erkek', 'İNTERNET KAFE': 'Oyun · Çıktı', 'KAHVALTI EVİ': 'Serpme kahvaltı', 'SPOR SALONU': 'Fitness · Pilates', 'BANKAMATİK': '7 / 24', 'OTEL': '24 saat açık',
       'OTO GALERİ': 'Alım · Satım · Takas', 'OTO TAMİR': 'Motor · Mekanik · Bakım', 'TOPTAN GIDA': 'Toptan · Perakende', 'MOTOSİKLET': 'Satış · Servis · Yedek parça', 'TELEFON AKSESUAR': 'Kılıf · Şarj · Kulaklık', 'NAKLİYAT': 'Evden eve · Asansörlü', 'ÇOCUK GİYİM': '0 - 14 yaş', 'KOMBİ & KLİMA': 'Satış · Montaj · Servis', 'OTO YIKAMA': 'İç · Dış · Detaylı',
       'ARAÇ KİRALAMA': 'Günlük · Aylık', 'MEDİKAL': 'Ortopedi · Hasta bakım', 'REKLAM TABELA': 'Dijital baskı · Işıklı harf', 'PVC PENCERE': 'Cam balkon · Panjur', 'BALIK EVİ': 'Günlük taze balık', 'YAPI MARKET': 'Boya · Hırdavat · Tesisat', 'KARGO': 'Gönderi kabul', 'MUTFAK & DOLAP': 'Mutfak · Banyo · Vestiyer', 'AVİZE': 'Aydınlatma', 'ERKEK GİYİM': 'Takım elbise · Gömlek',
       'YATAK': 'Yatak · Baza · Başlık', 'ÇİKOLATA': 'El yapımı', 'BİJUTERİ': 'Takı · Toka', 'MÜZİK ALETLERİ': 'Bağlama · Gitar · Kurs', 'TAVUKÇU': 'Günlük tavuk · Yumurta', 'ÇANTA': 'Çanta · Valiz · Cüzdan', 'SERAMİK': 'Seramik · Vitrifiye', 'ORGANİZASYON': 'Nişan · Kına · Doğum günü', 'NARGİLE KAFE': 'Nargile · Çay · Kahve', 'SPOT EŞYA': 'İkinci el alım satım',
       'GÜVENLİK KAMERA': 'Kamera · Alarm', 'BÖREKÇİ': 'Su böreği · Poğaça', 'SÜT ÜRÜNLERİ': 'Peynir · Yoğurt · Tereyağı', 'TESETTÜR GİYİM': 'Eşarp · Ferace', 'ROT BALANS': 'Rot · Balans · Lastik', 'PARKE & LAMİNAT': 'Parke · Süpürgelik', 'KOKOREÇ': 'Yarım · Çeyrek', 'AKÜ': 'Satış · Şarj', 'TERCÜME BÜROSU': 'Yeminli tercüme', 'SU BAYİİ': 'Damacana · Eve servis'}
PAL = [((22, 62, 132), (255, 255, 255)), ((186, 24, 30), (255, 255, 255)), ((244, 243, 238), (22, 66, 140)), ((26, 27, 30), (246, 204, 84)), ((12, 98, 134), (255, 255, 255)), ((18, 84, 52), (255, 255, 255)), ((244, 243, 238), (176, 22, 28)), ((212, 92, 24), (255, 255, 255))]
FN = [f for f in ('arialbd', 'trebucbd', 'verdanab', 'seguisb', 'framd', 'georgiab', 'cambriab', 'constanb') if os.path.exists(f'C:/Windows/Fonts/{f}.ttf')]
tw, th = 1024, 170
kar = lambda a, b, t: tuple(int(x + (y - x) * t) for x, y in zip(a, b))


def simge(d, ad, cx, cy, fg, bg):                                        # solda is resmi: basit cizim
    if ad in ('KAFE', 'COFFEE', 'KAHVE EVİ', 'KAFE & BİSTRO', 'İNTERNET KAFE', 'KAHVALTI EVİ', 'OYUN KAFE'):
        d.pieslice((cx - 38, cy - 50, cx + 38, cy + 34), 0, 180, fill=fg); d.arc((cx + 22, cy - 14, cx + 58, cy + 20), -90, 110, fill=fg, width=8); d.ellipse((cx - 52, cy + 34, cx + 52, cy + 48), fill=fg)
        for k in (-16, 4, 24): d.line([(cx + k - 4, cy - 22), (cx + k + 5, cy - 34), (cx + k - 4, cy - 46), (cx + k + 4, cy - 58)], fill=fg, width=5, joint='curve')
    elif ad in ('BURGER',): d.pieslice((cx - 50, cy - 52, cx + 50, cy + 36), 180, 360, fill=fg); d.rectangle((cx - 54, cy - 2, cx + 54, cy + 10), fill=fg); d.rounded_rectangle((cx - 50, cy + 18, cx + 50, cy + 42), 10, fill=fg)
    elif ad in ('PİZZA',): d.polygon([(cx, cy + 54), (cx - 48, cy - 40), (cx + 48, cy - 40)], fill=fg); [d.ellipse((cx + a - 9, cy + b - 9, cx + a + 9, cy + b + 9), fill=bg) for a, b in ((-18, -22), (18, -20), (0, 8))]
    elif ad in ('ÇİĞ KÖFTE', 'DÜRÜM', 'TANTUNİ', 'TAVUK DÖNER', 'TOST & SANDVİÇ', 'LAHMACUN'): d.polygon([(cx - 54, cy + 24), (cx + 26, cy - 46), (cx + 54, cy - 14), (cx - 32, cy + 50)], fill=fg); d.ellipse((cx + 16, cy - 54, cx + 64, cy - 6), fill=bg); d.ellipse((cx + 24, cy - 46, cx + 56, cy - 14), fill=fg)
    elif ad in ('BANKA', 'BANKAMATİK', 'DÖVİZ BÜROSU', 'POSTANE'):
        if ad == 'POSTANE': d.rectangle((cx - 52, cy - 34, cx + 52, cy + 36), fill=fg); d.line([(cx - 50, cy - 32), (cx, cy + 8), (cx + 50, cy - 32)], fill=bg, width=7)
        else: d.polygon([(cx - 56, cy - 18), (cx, cy - 54), (cx + 56, cy - 18)], fill=fg); [d.rectangle((cx + k - 7, cy - 10, cx + k + 7, cy + 30), fill=fg) for k in (-38, -13, 13, 38)]; d.rectangle((cx - 56, cy + 36, cx + 56, cy + 48), fill=fg)
    elif ad in ('TIP MERKEZİ',): d.rectangle((cx - 15, cy - 50, cx + 15, cy + 50), fill=fg); d.rectangle((cx - 50, cy - 15, cx + 50, cy + 15), fill=fg)
    elif ad in ('KİTABEVİ', 'FOTOKOPİ', 'ETÜT MERKEZİ', 'DİL KURSU', 'ÖĞRENCİ YURDU'): d.polygon([(cx, cy - 30), (cx - 54, cy - 44), (cx - 54, cy + 36), (cx, cy + 48)], fill=fg); d.polygon([(cx + 5, cy - 30), (cx + 56, cy - 44), (cx + 56, cy + 36), (cx + 5, cy + 48)], fill=fg)
    elif ad in ('OTO GALERİ', 'ARAÇ KİRALAMA', 'OTO YIKAMA', 'OTO TAMİR'):   # araba
        d.polygon([(cx - 36, cy - 4), (cx - 22, cy - 34), (cx + 18, cy - 34), (cx + 38, cy - 4)], fill=fg); d.rounded_rectangle((cx - 62, cy - 8, cx + 62, cy + 24), 11, fill=fg); d.polygon([(cx - 24, cy - 6), (cx - 15, cy - 26), (cx - 3, cy - 26), (cx - 3, cy - 6)], fill=bg); d.polygon([(cx + 5, cy - 6), (cx + 5, cy - 26), (cx + 14, cy - 26), (cx + 26, cy - 6)], fill=bg)
        for k in (-34, 34): d.ellipse((cx + k - 18, cy + 8, cx + k + 18, cy + 44), fill=bg); d.ellipse((cx + k - 13, cy + 13, cx + k + 13, cy + 39), fill=fg)
        if ad == 'OTO YIKAMA': [d.ellipse((cx + a - 6, cy + b - 6, cx + a + 6, cy + b + 6), fill=fg) for a, b in ((-40, -46), (-14, -54), (14, -52), (42, -42))]
    elif ad == 'MOTOSİKLET':
        for k in (-36, 36): d.ellipse((cx + k - 24, cy - 2, cx + k + 24, cy + 46), outline=fg, width=9)
        d.line([(cx - 36, cy + 22), (cx - 8, cy - 8), (cx + 22, cy - 8), (cx + 36, cy + 22)], fill=fg, width=10, joint='curve'); d.line([(cx + 22, cy - 8), (cx + 12, cy - 38), (cx + 34, cy - 42)], fill=fg, width=8, joint='curve'); d.rounded_rectangle((cx - 40, cy - 24, cx + 6, cy - 10), 6, fill=fg)
    elif ad in ('NAKLİYAT', 'KARGO'):
        d.rectangle((cx - 62, cy - 38, cx + 16, cy + 24), fill=fg); d.polygon([(cx + 22, cy - 18), (cx + 44, cy - 18), (cx + 62, cy + 2), (cx + 62, cy + 24), (cx + 22, cy + 24)], fill=fg)
        for k in (-34, 36): d.ellipse((cx + k - 17, cy + 10, cx + k + 17, cy + 44), fill=bg); d.ellipse((cx + k - 12, cy + 15, cx + k + 12, cy + 39), fill=fg)
    elif ad == 'TELEFON AKSESUAR': d.rounded_rectangle((cx - 30, cy - 56, cx + 30, cy + 56), 11, fill=fg); d.rectangle((cx - 22, cy - 42, cx + 22, cy + 34), fill=bg); d.ellipse((cx - 6, cy + 39, cx + 6, cy + 51), fill=bg)
    elif ad in ('ERKEK GİYİM', 'ÇOCUK GİYİM', 'İŞ ELBİSELERİ', 'PİLATES'): d.polygon([(cx - 24, cy - 48), (cx - 60, cy - 24), (cx - 44, cy + 2), (cx - 30, cy - 6), (cx - 30, cy + 50), (cx + 30, cy + 50), (cx + 30, cy - 6), (cx + 44, cy + 2), (cx + 60, cy - 24), (cx + 24, cy - 48)], fill=fg); d.pieslice((cx - 18, cy - 64, cx + 18, cy - 32), 0, 180, fill=bg)
    elif ad in ('KADIN GİYİM', 'BUTİK', 'TESETTÜR GİYİM'): d.polygon([(cx - 20, cy - 54), (cx - 12, cy - 54), (cx, cy - 34), (cx + 12, cy - 54), (cx + 20, cy - 54), (cx + 24, cy - 26), (cx + 14, cy - 4), (cx + 46, cy + 52), (cx - 46, cy + 52), (cx - 14, cy - 4), (cx - 24, cy - 26)], fill=fg); d.line([(cx - 15, cy - 4), (cx + 15, cy - 4)], fill=bg, width=5)
    elif ad == 'BALIK EVİ': d.ellipse((cx - 56, cy - 28, cx + 34, cy + 28), fill=fg); d.polygon([(cx + 22, cy), (cx + 62, cy - 32), (cx + 62, cy + 32)], fill=fg); d.ellipse((cx - 40, cy - 12, cx - 28, cy), fill=bg); d.arc((cx - 40, cy - 24, cx - 8, cy + 24), -70, 70, fill=bg, width=5)
    elif ad == 'TAVUKÇU': d.ellipse((cx - 44, cy - 14, cx + 34, cy + 40), fill=fg); d.polygon([(cx - 40, cy + 6), (cx - 62, cy - 34), (cx - 18, cy - 8)], fill=fg); d.ellipse((cx + 8, cy - 48, cx + 46, cy - 10), fill=fg); d.polygon([(cx + 42, cy - 34), (cx + 62, cy - 26), (cx + 42, cy - 20)], fill=fg); d.ellipse((cx + 26, cy - 38, cx + 34, cy - 30), fill=bg); [d.line([(cx + k, cy + 36), (cx + k, cy + 56)], fill=fg, width=6) for k in (-12, 6)]
    elif ad == 'AVİZE': d.line([(cx, cy - 58), (cx, cy - 30)], fill=fg, width=6); d.pieslice((cx - 48, cy - 34, cx + 48, cy + 46), 180, 360, fill=fg); d.ellipse((cx - 14, cy + 2, cx + 14, cy + 30), fill=fg); [d.line([(cx + a, cy + 30), (cx + b, cy + 52)], fill=fg, width=5) for a, b in ((-20, -34), (0, 0), (20, 34))]
    elif ad in ('YATAK', 'MUTFAK & DOLAP', 'SPOT EŞYA'):
        if ad == 'YATAK': d.rectangle((cx - 62, cy - 36, cx - 52, cy + 44), fill=fg); d.rounded_rectangle((cx - 48, cy - 18, cx - 14, cy + 2), 7, fill=fg); d.rectangle((cx - 52, cy + 8, cx + 62, cy + 28), fill=fg); d.rectangle((cx + 52, cy + 8, cx + 62, cy + 44), fill=fg)
        else: d.rectangle((cx - 50, cy - 50, cx + 50, cy + 50), fill=fg); d.rectangle((cx - 42, cy - 42, cx - 4, cy + 42), outline=bg, width=5); d.rectangle((cx + 4, cy - 42, cx + 42, cy + 42), outline=bg, width=5); [d.ellipse((cx + k - 4, cy - 4, cx + k + 4, cy + 4), fill=bg) for k in (-13, 13)]
    elif ad == 'MÜZİK ALETLERİ': d.ellipse((cx - 44, cy + 14, cx - 10, cy + 44), fill=fg); d.ellipse((cx + 12, cy + 4, cx + 46, cy + 34), fill=fg); d.line([(cx - 14, cy + 30), (cx - 14, cy - 44), (cx + 42, cy - 54), (cx + 42, cy + 20)], fill=fg, width=9, joint='curve'); d.line([(cx - 14, cy - 28), (cx + 42, cy - 38)], fill=fg, width=9)
    elif ad == 'GÜVENLİK KAMERA': d.polygon([(cx - 54, cy - 28), (cx + 34, cy - 44), (cx + 44, cy - 6), (cx - 44, cy + 12)], fill=fg); d.ellipse((cx + 28, cy - 36, cx + 56, cy - 8), fill=fg); d.ellipse((cx + 35, cy - 29, cx + 49, cy - 15), fill=bg); d.line([(cx - 10, cy + 4), (cx - 18, cy + 42), (cx - 50, cy + 42)], fill=fg, width=10, joint='curve')
    elif ad in ('KOMBİ & KLİMA', 'KÖFTECİ', 'KOKOREÇ'): d.polygon([(cx - 4, cy - 58), (cx + 22, cy - 22), (cx + 30, cy - 34), (cx + 42, cy + 8), (cx + 28, cy + 44), (cx, cy + 54), (cx - 30, cy + 44), (cx - 42, cy + 8), (cx - 22, cy - 18)], fill=fg); d.polygon([(cx, cy - 6), (cx + 18, cy + 22), (cx + 8, cy + 44), (cx - 10, cy + 44), (cx - 18, cy + 22)], fill=bg)
    elif ad == 'MEDİKAL': d.rectangle((cx - 15, cy - 50, cx + 15, cy + 50), fill=fg); d.rectangle((cx - 50, cy - 15, cx + 50, cy + 15), fill=fg)
    elif ad in ('PVC PENCERE', 'ÇELİK KAPI', 'SERAMİK', 'PARKE & LAMİNAT'):
        if ad == 'ÇELİK KAPI': d.rectangle((cx - 34, cy - 56, cx + 34, cy + 54), fill=fg); d.rectangle((cx - 22, cy - 44, cx + 22, cy - 8), outline=bg, width=5); d.rectangle((cx - 22, cy + 4, cx + 22, cy + 42), outline=bg, width=5); d.ellipse((cx + 22, cy - 6, cx + 31, cy + 3), fill=bg)
        elif ad == 'PVC PENCERE': d.rectangle((cx - 52, cy - 50, cx + 52, cy + 50), fill=fg); [d.rectangle((cx + a, cy + b, cx + a + 38, cy + b + 36), fill=bg) for a in (-44, 6) for b in (-42, 6)]
        else: [d.rectangle((cx + a, cy + b, cx + a + 30, cy + b + 30), fill=fg) for a in (-52, -15, 22) for b in (-52, -15, 22)]
    elif ad in ('ÇANTA',): d.rounded_rectangle((cx - 50, cy - 18, cx + 50, cy + 48), 12, fill=fg); d.arc((cx - 28, cy - 56, cx + 28, cy + 10), 180, 360, fill=fg, width=9); d.rectangle((cx - 9, cy + 4, cx + 9, cy + 20), fill=bg)
    elif ad in ('BİJUTERİ',): d.polygon([(cx - 52, cy - 14), (cx - 28, cy - 44), (cx + 28, cy - 44), (cx + 52, cy - 14), (cx, cy + 52)], fill=fg); d.line([(cx - 50, cy - 13), (cx + 50, cy - 13)], fill=bg, width=5); d.line([(cx - 18, cy - 13), (cx, cy + 46), (cx + 18, cy - 13)], fill=bg, width=4)
    elif ad in ('SU BAYİİ',): d.polygon([(cx, cy - 58), (cx + 34, cy + 4), (cx - 34, cy + 4)], fill=fg); d.ellipse((cx - 38, cy - 22, cx + 38, cy + 52), fill=fg); d.arc((cx - 24, cy - 8, cx + 24, cy + 38), 100, 170, fill=bg, width=7)
    elif ad in ('PARFÜM', 'SÜT ÜRÜNLERİ'): d.rounded_rectangle((cx - 34, cy - 18, cx + 34, cy + 52), 9, fill=fg); d.rectangle((cx - 12, cy - 34, cx + 12, cy - 16), fill=fg); d.rounded_rectangle((cx - 18, cy - 54, cx + 18, cy - 36), 5, fill=fg); d.rectangle((cx - 20, cy + 6, cx + 20, cy + 30), fill=bg)
    elif ad in ('ÇİKOLATA', 'ORGANİZASYON'): d.ellipse((cx - 50, cy - 44, cx + 4, cy + 10), fill=fg); d.ellipse((cx - 4, cy - 44, cx + 50, cy + 10), fill=fg); d.polygon([(cx - 46, cy + 0), (cx + 46, cy + 0), (cx, cy + 54)], fill=fg)
    elif ad in ('NARGİLE KAFE',): d.ellipse((cx - 28, cy + 4, cx + 28, cy + 54), fill=fg); d.rectangle((cx - 6, cy - 36, cx + 6, cy + 10), fill=fg); d.polygon([(cx - 18, cy - 36), (cx + 18, cy - 36), (cx + 10, cy - 54), (cx - 10, cy - 54)], fill=fg); d.arc((cx - 4, cy - 26, cx + 62, cy + 40), -120, 80, fill=fg, width=7)
    elif ad in ('ROT BALANS',): d.ellipse((cx - 52, cy - 52, cx + 52, cy + 52), fill=fg); d.ellipse((cx - 32, cy - 32, cx + 32, cy + 32), fill=bg); d.ellipse((cx - 12, cy - 12, cx + 12, cy + 12), fill=fg); [d.line([(cx, cy), (cx + int(30 * np.cos(q)), cy + int(30 * np.sin(q)))], fill=fg, width=8) for q in (.3, 1.557, 2.81, 4.07, 5.33)]
    elif ad in ('AKÜ',): d.rectangle((cx - 52, cy - 26, cx + 52, cy + 42), fill=fg); [d.rectangle((cx + k - 11, cy - 42, cx + k + 11, cy - 24), fill=fg) for k in (-30, 30)]; d.rectangle((cx - 40, cy + 2, cx - 16, cy + 9), fill=bg); d.rectangle((cx + 16, cy + 2, cx + 40, cy + 9), fill=bg); d.rectangle((cx + 24, cy - 7, cx + 32, cy + 18), fill=bg)
    elif ad in ('BÖREKÇİ', 'LOKMA TATLISI', 'TOPTAN GIDA', 'YAPI MARKET', 'REKLAM TABELA', 'NOTER', 'TERCÜME BÜROSU') and ad in ('NOTER', 'TERCÜME BÜROSU'): d.rectangle((cx - 38, cy - 52, cx + 38, cy + 52), fill=fg); [d.rectangle((cx - 26, cy + k, cx + (26 if k < 20 else 2), cy + k + 7), fill=bg) for k in (-36, -18, 0, 18)]; d.ellipse((cx + 8, cy + 18, cx + 30, cy + 40), fill=bg)
    else: d.ellipse((cx - 48, cy - 48, cx + 48, cy + 48), fill=fg); f = ImageFont.truetype('C:/Windows/Fonts/georgiab.ttf', 72); b = d.textbbox((0, 0), ad[0], font=f); d.text((cx - (b[0] + b[2]) / 2, cy - (b[1] + b[3]) / 2), ad[0], font=f, fill=bg)


def sayfa(AD, tohum, cikti):
    r = np.random.default_rng(tohum); at = Image.new('RGB', (1024, 2048), (60, 60, 60))
    for i, ad in enumerate(AD):
        bg, fg = OZ.get(ad) or PAL[int(r.integers(len(PAL)))]; im = Image.new('RGB', (tw, th), bg); d = ImageDraw.Draw(im); mod = ad in OZ and r.random() < .55
        for y in range(th): d.line((0, y, tw, y), fill=kar(bg, (255, 255, 255) if y < th * .5 else (0, 0, 0), abs(y / th - .5) * (.06 if mod else .18)))
        st = int(r.integers(4)); al = ALT.get(ad); x0, x1 = 194, tw - 26; simge(d, ad, 100, 86, fg, bg)
        if st == 1: d.rectangle((9, 9, tw - 10, th - 10), outline=fg, width=4)
        elif st == 2: d.rectangle((0, th - 14, tw, th), fill=fg)
        fs = 124; fn = f'C:/Windows/Fonts/{FN[int(r.integers(len(FN)))]}.ttf'
        while True:
            f = ImageFont.truetype(fn, fs); b = d.textbbox((0, 0), ad, font=f)
            if b[2] - b[0] < x1 - x0 and b[3] - b[1] < th - (80 if al else 50): break
            fs -= 3
        x = x0 + (x1 - x0 - (b[2] - b[0])) / 2 - b[0]; y = (th - (36 if al else 0) - (b[3] - b[1])) / 2 - b[1]
        if not mod: d.text((x + 3, y + 4), ad, font=f, fill=kar(bg, (0, 0, 0), .4))
        d.text((x, y), ad, font=f, fill=fg)
        if al: g = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 30); q = d.textlength(al, font=g); d.text((x0 + (x1 - x0 - q) / 2, th - 50), al, font=g, fill=kar(fg, bg, .12))
        d.rectangle((0, 0, tw - 1, th - 1), outline=kar(bg, (0, 0, 0), .4), width=4); k = np.asarray(im).astype(np.float32)
        n = np.asarray(Image.fromarray((r.random((3, 9)) * 255).astype(np.uint8)).resize((tw, th), Image.BICUBIC)).astype(np.float32) / 255; k *= (1 - np.clip((n - .45) * .12, 0, .06))[..., None]
        at.paste(Image.fromarray(k.clip(0, 255).astype(np.uint8)).resize((512, 85), Image.LANCZOS), ((i % 2) * 512, (i // 2) * 85))
    at.save(f'{OUT}/{cikti}.png', compress_level=4); q = open(f'{OUT}/tabela.png.import', encoding='utf8').read()
    if not os.path.exists(f'{OUT}/{cikti}.png.import'): open(f'{OUT}/{cikti}.png.import', 'w', encoding='utf8').write(re.sub(r'\[remap\][\s\S]*?\[params\]', '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]', q))


sayfa(AD, 61, 'tabela3'); sayfa(AD4, 62, 'tabela4'); print('isletme tabelasi', len(AD) + len(AD4), 'yazi tipi', len(FN))
