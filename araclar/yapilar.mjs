// Adi bilinen yapilar. x, z: binanin icinden bir nokta (m; Kale 0,0). kay: olcunun kaynagi — harita: haritada yazili kat; kaynak: yayinlanmis olcu; foto: fotograftan sayildi; tahmin: bilinmiyor, benzerlerinden kestirildi
// t: araclar/tasar.mjs'deki cephe; kat ya da boy (m); renk duvar (sRGB); zem zemin kat boyu; kb kat boyu; cati: duz | kirma | besik | testere; ek: { makine, helikopter, sacak, tac, yazi }
export const YAPI = [
  // ---- Karatas merkez: avlulu alisveris merkezi (taban alani haritadan, turu ilanlardan; boyu ve cephesi tahmin)
  { ad: 'Uğur Center', x: -3482, z: 5624, S: 5000, tur: 'avm', t: 'avm2', boy: 12.5, renk: [220, 214, 202], kay: 'tahmin', ek: { makine: 1, sacak: 8 } },
  // ---- Gaziantep Universitesi (kampus taban alanlari ve cogu kat sayisi haritadan)
  { ad: 'GAÜN Kütüphanesi', x: -6360, z: 3396, tur: 'uni', t: 'uni1', kat: 4, renk: [222, 208, 182], kay: 'tahmin', ek: { sacak: 6, yazi: 'KÜTÜPHANE' } },
  { ad: 'GAÜN Elektrik-Elektronik Müh.', x: -6306, z: 3198, tur: 'uni', t: 'uni3', kat: 3, renk: [196, 190, 178], kay: 'harita' },
  { ad: 'GAÜN Makine Müh.', x: -6093, z: 3260, tur: 'uni', t: 'uni3', kat: 3, renk: [196, 190, 178], kay: 'harita' },
  { ad: 'GAÜN Mühendislik Dekanlığı', x: -6255, z: 3070, tur: 'uni', t: 'uni2', kat: 3, renk: [224, 214, 192], kay: 'tahmin', ek: { sacak: 5 } },
  { ad: 'GAÜN Eğitim Fakültesi', x: -6265, z: 3680, tur: 'uni', t: 'uni4', kat: 4, renk: [232, 218, 188], kay: 'harita', ek: { sacak: 5 } },
  { ad: 'GAÜN Mimarlık Fakültesi', x: -6479, z: 3790, tur: 'uni', t: 'uni1', kat: 4, renk: [226, 214, 190], kay: 'harita', ek: { sacak: 5 } },
  { ad: 'GAÜN İlahiyat Fakültesi', x: -6173, z: 3736, tur: 'uni', t: 'kamu4', kat: 4, renk: [226, 210, 180], kay: 'harita', ek: { sacak: 5 } },
  { ad: 'GAÜN Tıp Fakültesi Dekanlığı', x: -5857, z: 2995, tur: 'uni', t: 'uni2', kat: 4, renk: [230, 224, 210], kay: 'tahmin', ek: { sacak: 5 } },
  { ad: 'GAÜN Tıp Fakültesi Ek Bina', x: -5999, z: 2976, tur: 'uni', t: 'uni2', kat: 4, renk: [226, 220, 204], kay: 'tahmin' },
  { ad: 'GAÜN Atatürk Kültür Merkezi', x: -5969, z: 3120, tur: 'uni', t: 'uni3', boy: 14, renk: [206, 198, 182], kay: 'tahmin', ek: { sacak: 6 } },
  { ad: 'GAÜN spor salonu', x: -6260, z: 2857, S: 4000, tur: 'spor', t: 'spor', boy: 15, renk: [206, 210, 212], cati: 'besik', kay: 'tahmin' },
  { ad: 'GAÜN amfi tiyatro', x: -5975, z: 3580, S: 2000, tur: 'uni', t: 'uni3', boy: 6, renk: [196, 190, 180], kay: 'tahmin' },
  { ad: 'GAÜN Yemekhane', x: -6280, z: 3321, tur: 'uni', t: 'uni2', kat: 4, renk: [228, 216, 194], kay: 'harita' },
  { ad: 'Teknopark', x: -6749, z: 4308, tur: 'uni', t: 'ofis3', kat: 4, renk: [214, 216, 214], kay: 'tahmin', ek: { sacak: 6 } },
  // ---- Hasan Kalyoncu Universitesi, Islam Bilim ve Teknoloji Universitesi
  { ad: 'Hasan Kalyoncu Üniversitesi ana bina', x: 4902, z: 6639, tur: 'uni', t: 'kamu1', kat: 5, renk: [226, 212, 184], kay: 'tahmin', ek: { sacak: 10, yazi: 'HASAN KALYONCU ÜNİVERSİTESİ' } },
  { ad: 'HKÜ derslik', x: 4844, z: 6833, tur: 'uni', t: 'uni1', kat: 3, renk: [226, 212, 184], kay: 'harita' },
  { ad: 'Gaziantep İslam Bilim ve Teknoloji Üniversitesi kongre', x: -7407, z: 9708, tur: 'uni', t: 'kong1', boy: 18, renk: [220, 210, 192], kay: 'tahmin', ek: { sacak: 12 } },
  { ad: 'GİBTÜ kütüphane', x: -7258, z: 9639, tur: 'uni', t: 'uni1', kat: 4, renk: [226, 214, 190], kay: 'tahmin', ek: { sacak: 6 } },
  // ---- Hastaneler
  { ad: 'Abdulkadir Yüksel Devlet Hastanesi', x: 3019, z: 1155, S: 3000, tur: 'hastane', t: 'hast1', kat: 8, renk: [230, 228, 220], kay: 'tahmin', ek: { makine: 2, sacak: 12 } },
  // ---- Alisveris merkezleri
  { ad: 'Prime Cadde', x: -5875, z: 1682, S: 5000, tur: 'avm', t: 'avm3', boy: 11, renk: [206, 204, 198], kay: 'tahmin', ek: { makine: 1 } }, { ad: 'Prime Cadde 2', x: -5788, z: 1671, S: 1200, tur: 'avm', t: 'avm3', boy: 11, renk: [206, 204, 198], kay: 'tahmin' },
  // ---- Kamu yapilari
  { ad: 'İl Emniyet Müdürlüğü', x: -766, z: -28, tur: 'kamu', t: 'kamu2', kat: 7, renk: [222, 214, 196], kay: 'tahmin', ek: { sacak: 8, makine: 1, yazi: 'EMNİYET MÜDÜRLÜĞÜ', bayrak: 1 } },
  { ad: 'SGK İl Müdürlüğü', x: -1912, z: 274, S: 2000, tur: 'kamu', t: 'kamu3', kat: 7, renk: [214, 206, 190], kay: 'tahmin', ek: { sacak: 6, makine: 1, bayrak: 1 } },
  { ad: 'Novotel', x: -231, z: -486, S: 2000, tur: 'otel', t: 'ofis3', kat: 2, renk: [216, 212, 204], kay: 'harita' },
  // ---- Muzeler, kultur
  { ad: 'Şahinbey Kongre ve Sanat Merkezi', x: -2163, z: 5760, S: 3000, tur: 'kultur', t: 'kong1', boy: 26, renk: [208, 200, 184], kay: 'tahmin', ek: { sacak: 14, makine: 1, yazi: 'KONGRE VE SANAT MERKEZİ' } },
  // ---- Belediyeler, adliye, bilim ve sanat (kat sayisi yazmayanlar tahmin)
  { ad: 'Şehitkamil Belediyesi', x: -396, z: -656, tur: 'kamu', t: 'kamu3', kat: 7, renk: [222, 214, 198], kay: 'tahmin', ek: { sacak: 10, makine: 1, yazi: 'ŞEHİTKAMİL BELEDİYESİ', bayrak: 1 } },
  { ad: 'Gaziantep Adliyesi A', x: -2735, z: -2606, S: 2000, tur: 'kamu', t: 'kamu1', kat: 7, renk: [226, 214, 188], kay: 'tahmin', ek: { sacak: 14, makine: 1, yazi: 'GAZİANTEP ADLİYESİ', bayrak: 1 } }, { ad: 'Gaziantep Adliyesi B', x: -2745, z: -2551, S: 2000, tur: 'kamu', t: 'kamu1', kat: 7, renk: [226, 214, 188], kay: 'tahmin', ek: { makine: 1 } },
  { ad: 'Eski Adliye', x: -299, z: 499, S: 1200, tur: 'kamu', t: 'kamu4', kat: 5, renk: [224, 208, 176], kay: 'tahmin', ek: { sacak: 6 } }, { ad: 'Vergi Dairesi Başkanlığı', x: -889, z: -119, S: 800, tur: 'kamu', t: 'kamu3', kat: 9, renk: [212, 204, 190], kay: 'harita', ek: { sacak: 6, makine: 1, yazi: 'VERGİ DAİRESİ BAŞKANLIĞI', bayrak: 1 } },
  { ad: 'Şehitkamil Sanat Merkezi', x: -991, z: 7, S: 1500, tur: 'kultur', t: 'kong1', boy: 14, renk: [216, 204, 180], kay: 'tahmin', ek: { sacak: 10, yazi: 'ŞEHİTKAMİL SANAT MERKEZİ' } },
  { ad: 'Müzeyyen Erkul Gaziantep Bilim Merkezi', x: -6440, z: 4240, S: 3000, tur: 'kultur', t: 'muz1', boy: 15, renk: [206, 206, 202], kay: 'tahmin', ek: { sacak: 14, makine: 1, yazi: 'MÜZEYYEN ERKUL GAZİANTEP BİLİM MERKEZİ' } }, { ad: 'Gezegenevi ve Bilim Merkezi', x: -2743, z: 344, S: 800, tur: 'kultur', t: 'muz1', boy: 9, renk: [214, 208, 196], kay: 'tahmin', ek: { sacak: 6, kubbe: 9, yazi: 'GEZEGENEVİ VE BİLİM MERKEZİ' } },
  { ad: '25 Aralık Devlet Hastanesi', x: -2049, z: 167, S: 1500, tur: 'hastane', t: 'hast1', kat: 7, renk: [230, 228, 220], kay: 'tahmin', ek: { makine: 2, sacak: 10, yazi: '25 ARALIK DEVLET HASTANESİ', bayrak: 1 } }, { ad: 'Gaziantep Çocuk Hastanesi', x: -5850, z: 1125, S: 1500, tur: 'hastane', t: 'hast1', kat: 7, renk: [234, 230, 222], kay: 'tahmin', ek: { makine: 2, sacak: 10, yazi: 'GAZİANTEP ÇOCUK HASTANESİ', bayrak: 1 } }, { ad: 'Cengiz Gökçek Kadın Doğum ve Çocuk Hastanesi', x: -6019, z: 852, S: 1200, tur: 'hastane', t: 'hast1', kat: 6, renk: [232, 228, 218], kay: 'tahmin', ek: { makine: 2, sacak: 10, yazi: 'CENGİZ GÖKÇEK KADIN DOĞUM VE ÇOCUK HASTALIKLARI HASTANESİ', bayrak: 1 } },
];
