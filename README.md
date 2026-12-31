# Gaziantep3D

Gaziantep'i bisikletle gez. Sokakları, binaları ve arazisi gerçek harita verisinden kurulan, Godot 4.8 ile yapılmış açık kaynak bir oyun.

*Ride a bicycle through Gaziantep, Türkiye: an open-source Godot 4.8 game built from real map data. The game and its documentation are in Turkish.*

![Bakırcılar Çarşısı](ekran/bakircilar.jpg)

| | |
|---|---|
| ![Gaziantep Kalesi](ekran/kale.jpg) | ![Gaziler Caddesi](ekran/gaziler.jpg) |
| ![Stadyum, kuş bakışı](ekran/stadyum.jpg) | ![Şahinbey Millet Camii, gece](ekran/cami_gece.jpg) |

## Neler var

- Gaziantep Kalesi, tarihî hanlar, Zincirli Bedesten ve Bakırcılar Çarşısı
- Trafik, yayalar, esnaf ve çalışan tramvay hattı
- Gerçek yerlerinde trafik ışıkları, duraklar, kasisler ve GaziBis istasyonları
- Günün saati, hava durumu ve kuş bakışı uçuş

## Oynamak için (Windows)

[Releases](../../releases) sayfasından oyun zip'ini indir, klasöre çıkar ve `Oyna.bat` dosyasını çalıştır.

## Tuşlar

| Tuş | İş |
|---|---|
| W A S D | Sür (kuş bakışında uç) |
| Shift | Hızlan |
| Boşluk | Fren (kuş bakışında yüksel) |
| Ctrl | Kuş bakışında alçal |
| F | Kuş bakışı / bisiklete dön |
| C | Kamera |
| T / V | Saat / hava |
| M | Ses |
| R | Yola dön |
| H | Yardım |
| F11 | Tam ekran / pencere |
| Esc | Menü |

## Kaynaktan çalıştırmak

1. Depoyu indir.
2. Releases sayfasındaki veri zip'ini depo klasörüne çıkar; dosyalar `oyun/veri/` içine gelmeli. Bu veri 1,2 GB olduğu için depoda durmuyor.
3. [Godot 4.8](https://godotengine.org/download)'i indirip `motor/Godot_v4.8-stable_win64.exe` olarak koy.
4. `Oyna.bat` dosyasını çalıştır. İlk açılışta dokular hazırlanır, bu biraz sürer.

## Klasörler

| Klasör | İçinde ne var |
|---|---|
| `oyun/` | Godot projesi: kod, gölgelendiriciler (`golge/`), dokular (`doku/`) |
| `araclar/` | Harita, bina, doku ve sesleri üreten betikler (Python ve Node.js) |
| `veri/` | Bakılan fotoğrafların künyeleri |

`araclar/` içindeki betikler ham haritayı ve fotoğrafları bekler; bunlar depoda yok. Oyunu çalıştırmak ya da kodunu değiştirmek için gerekmezler.

## İzinler

- **Kod:** MIT ([LICENSE](LICENSE))
- **Fotoğraftan üretilen dokular:** CC BY-SA 4.0
- **Harita verisi:** © OpenStreetMap katkıcıları, ODbL 1.0

Bütün kaynaklar, fotoğrafçılar ve izinleri [LISANSLAR.txt](LISANSLAR.txt) dosyasında. Bu bağımsız bir projedir; Gaziantep Büyükşehir Belediyesi'nin ya da oyunda adı geçen kurumların ortağı değildir ve onlarca onaylanmış sayılmaz.
