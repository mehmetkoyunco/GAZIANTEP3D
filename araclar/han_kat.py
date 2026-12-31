# Han ve carsi dokularinin sirasi (oyun/doku/han_renk.png, 8 x 4 karo) - golge/han.gdshader ile ayni olmali
HADLAR = ['kurkcu', 'pursefa', 'inceoglu', 'bazalt', 'mermer', 'doseme', 'arnavut', 'ahsap', 'lambri', 'sac', 'kilim1', 'kilim2', 'oyma', 'dovme', 'cesit', 'biber',
          'patlican', 'kabak', 'tane', 'fistik', 'cuval', 'hasir', 'yazi1', 'yazi2', 'raf_bakir', 'raf_baharat', 'raf_yemeni', 'raf_ahsap', 'raf_kumas', 'raf_kuru', 'raf_hediye', 'raf_peynir']
HKAT = {k: i for i, k in enumerate(HADLAR)}
HBOY = [2.24, 2.40, 4.48, 2.24, 2.60, 3.20, 1.60, 1.20, 1.00, 1.60, .84, .72, 1., 1., 1., 1.50, 1.50, 1.50, .50, .40, .50, .60, 1., 1., 1., 1., 1., 1., 1., 1., 1., 1.]      # bir karo kac metre (1: karo oranli)
HSIRA = [8, 8, 16, 8, 5, 8, 16] + [0] * 25                     # tas sirasi: siralar golgelendiricide karistirilir, desen tekrar etmez
YAZI = ['BAKIRCI', 'BAKIR İŞLEME', 'KALAYCI', 'BAHARATÇI', 'KURUYEMİŞ', 'YEMENİCİ', 'KUTNU KUMAŞ', 'SEDEF İŞLEME', 'HEDİYELİK EŞYA', 'AHŞAP İŞLERİ', 'KİLİM · HALI', 'ANTEP FISTIĞI', 'MENENGİÇ KAHVESİ', 'ZEYTİN · PEYNİR', 'SABUN · KESE', 'GÜMÜŞ · TAKI',
        'BAKIRCILAR ÇARŞISI', 'ZİNCİRLİ BEDESTEN', 'KÜRKÇÜ HANI  1890', 'TÜTÜN HANI', 'PÜRSEFA HANI  1886', 'YENİ HAN', 'GÜMRÜK HANI', 'BÜDEYRİ HANI', 'MECİDİYE HANI', 'TAHMİS KAHVESİ', 'ALMACI PAZARI', 'BAYAZHAN', 'EL YAPIMI', 'KAHVE · ÇAY', 'BAKIR ATÖLYESİ', 'SEMERCİ']
