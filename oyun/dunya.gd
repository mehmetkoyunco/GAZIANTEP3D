class_name Dunya
extends Node3D
## Butun sehir: oyuncunun cevresindeki 5x5 parca (480 m) ayrintili, gerisi uzaktan gorunen sade kopya.
## Parcalar surus sirasinda arka planda yuklenir. Oyuna yukseklik, carpisma, sokak adi gibi bilgileri verir.

const SX := -13200.0
const SZ := -12300.0
const BOY := 24000.0
const PB := 480.0
const PN := 50
const CEV := 2 # pencere: ortadaki parca +-2
const PEN := 5
const PAY := .12 # orta parca ancak sinir bu kadar (parca payi) asilinca degisir
const UH := 60.0
const UN := 401
const YN := 600 # sokak izgarasi: 40 m
const TABAN := 840.0
const V := "res://veri/"
const IS_SAYI := 3


class Parca:
	var i: int
	var j: int
	var x0: float
	var z0: float
	var yuk: PackedFloat32Array # 99x99 yukseklik, 5 m aralik, cevresinde bir sira pay
	var bina: PackedByteArray # 960x960, 0.5 m kare, bina yuksekligi x4
	var yol: PackedByteArray # 480x480x2: yol kenarina uzaklik, doseme
	var kaldirim: PackedByteArray # 480x480x2: kenar tasina uzaklik, kaldirim yuksekligi
	var sg: PackedFloat32Array # duvarlar: ax az bx bz (parca ortasina gore)
	var sb: PackedInt32Array # 8 m'lik kare -> sl icindeki yer
	var sl: PackedInt32Array
	var ns: PackedFloat32Array # carpilan esyalar: x z eksen(2) yari boy, yari en, yaricap
	var nb: PackedInt32Array
	var gor := false # ayrintili hali ekranda mi (degilse yerinde sade kopya gorunur)
	var ornek: Array[RID] = []
	var ad: PackedStringArray = [] # orneklerin turu (yalniz olcum icin)
	var simdi := ""
	var kaynak: Array[RID] = []
	var ort: Array = [] # gorus engeli: ornek, kaynak
	var kat: PackedByteArray = [] # orneklerin kati: 0 hep durur, 1 ve 2 ancak yakinda gorunen esya
	var skat := 0
	var durum := [2, 0, 0] # katlar: 0 kurulmadi, 1 yolda, 2 hazir; -1 parca birakildi
	var grup: PackedInt32Array # esyanin gruplari ve yerleri: ince katlar yaklasinca bunlardan kurulur
	var esya: PackedFloat32Array


var yu: PackedFloat32Array
var yol_s: PackedFloat32Array # sokak parcalari: ax az bx bz
var yol_sy: PackedInt32Array # parcanin sokagi
var yol_bl: PackedFloat32Array # sokak: ad no, yari genislik, doseme (0 asfalt 1 tas 2 toprak)
var yol_b: PackedInt32Array
var yol_l: PackedInt32Array
var adlar: Array = []
var mahalle: Array = []
var yerler: Array = []
var har_dizi: Texture2DArray
var bor_dizi: Texture2DArray
var gok_dizi: Texture2DArray
var isik_dizi: Texture2DArray
var malz := {}
## Esya modelleri gorundukleri en buyuk uzakliga gore uc kata ayrilir. Ince katlar yalniz yakindaki parcalarda durur:
## hepsi 25 parcada birden kurulunca 21 bin ornek, 200 MB kadar bellek ve her karede bosuna ayiklama demekti
const KAT_SON := [1e9, 440.0, 130.0]
const KAT_AC := [0.0, 470.0, 230.0] # parcaya bu kadar yaklasinca kurulur
const KAT_KAPA := [1e9, 560.0, 310.0] # bu kadar uzaklasinca silinir
var _kat_is: Array = [] # [parca, kat]: siradaki isler
var _kat_biten: Array = [] # [parca, kat, kurulan ornekler]
var _kat_say := 0 # istenip henuz yerine konmayan (yalniz ana is parcacigi degistirir)
var agaclar := {} # tur -> [[ag, baslangic, bitis, golge, kare], ...]
var turler: Array = [] # esya turu no -> ayni liste
var tur_ad := {} # ad -> ayni liste
var kale: Kale
var kent: Node3D
var kurum: Node3D # tek tek modellenen buyuk yapilar (araclar/21_kent.mjs)
var han: Han
var kopru: Kopru = Kopru.new() # kopruler, rampalar, alt gecitler, tuneller
var tram: Tramvay = Tramvay.new() # tramvay hatlari, duraklari, araclari

var merkez := Vector2i(-99, -99)
var acik := {} # Vector2i -> Parca
var _goz := Vector3.ZERO # kameranin yeri (y: zeminden yukseklik) ve ayrinti uzakligi
var _ayr := 1e9
var hizli := 2 # 0 surus (kareye az yuk), 1 inis, 2 yukleme ekrani
var _izg: Array = []
var _yuk_im: Image
var _yuk_dk: ImageTexture
var _sahne: RID
var _isler: Array[Thread] = []
var _sem := Semaphore.new()
var _kilit := Mutex.new()
var _kuyruk: Array = []
var _islenen := {}
var _yuva := {}
var _biten: Array = []
## Bos gorus engelleri. Godot bunlari iki is parcaciginda ayni anda yaratirken cokebiliyor (oteki cizim nesnelerinde sorun yok):
## hepsi acilista ana is parcaciginda yaratilir, parcalar arasinda dolasir, oyun kapanana kadar silinmez.
var _ortuculer: Array[RID] = []
var _cop: Array = []
var _dur := false
var _zemin_ix: PackedInt32Array
var han_kes := {} # parca -> dosemenin altinda kalan arazi ucgenleri
var _dort_ix: PackedInt32Array
var sayac := {"yuklenen": 0, "kur_ms": 0.0, "en_ms": 0.0, "goster_us": 0}

signal ilerleme(metin: String, oran: float)


# ------------------------------------------------------------ sorgular
func icinde(x: float, z: float, pay := 0.0) -> bool:
	return x >= SX + pay and z >= SZ + pay and x <= SX + BOY - pay and z <= SZ + BOY - pay


func parca(x: float, z: float) -> Parca: # bu noktanin yuklu parcasi ya da null
	var i := int((x - SX) / PB)
	var j := int((z - SZ) / PB)
	if x < SX or z < SZ or i >= PN or j >= PN:
		return null
	return _izg[j * PN + i]


func arazi(x: float, z: float) -> float:
	var p := parca(x, z)
	if p:
		return _uc(p.yuk, 99, (x - p.x0) * .2 + 1.0, (z - p.z0) * .2 + 1.0)
	return _uc(yu, UN, (x - SX) / UH, (z - SZ) / UH)


## Basilan zemin. y: soranin yuksekligi (kalede kopru alti ile ustu, gecit ile avlu ust uste durur)
func yukseklik(x: float, z: float, y := INF) -> float:
	if kale.icerde(x, z):
		return kale.yuzey(x, z, y)
	if kopru.bul(x, z, y):
		if kopru.tur == 3: # alt gecit cukuru: burada toprak yok
			return kopru.kot
		var a := arazi(x, z)
		return maxf(kopru.kot, a) if a < y + 1.2 else kopru.kot
	return arazi(x, z)


## Bu yukseklikteki biri kopru, rampa ya da tunel yolunun ustunde mi (kopru.kenar, kopru.bordur, kopru.tur doldurulur)
func yapida(x: float, z: float, y: float) -> bool:
	if not kopru.bul(x, z, y):
		return false
	return kopru.tur == 3 or kopru.kot > arazi(x, z) - .02 or arazi(x, z) > y + 1.2


## Nokta topragin, binanin ya da tasin icinde mi (kamera icin)
func kati(q: Vector3, pay: float) -> bool:
	if kale.icerde(q.x, q.z) and kale.kati(q, pay):
		return true
	if han and han.kati(q):
		return true
	var a := arazi(q.x, q.z)
	if kopru.kati(q, pay, a):
		return true
	var y := yukseklik(q.x, q.z, q.y)
	var ayri := absf(y - a) > 2.5 and not kale.icerde(q.x, q.z) # koprude ya da tunelde: yerdeki binalar sayilmaz
	return q.y - y < (pay if ayri else maxf(_bina(q.x, q.z), pay))


func _uc(g: PackedFloat32Array, n: int, fx: float, fz: float) -> float:
	var i := clampi(int(fx), 0, n - 2)
	var j := clampi(int(fz), 0, n - 2)
	var u := clampf(fx - i, 0, 1)
	var w := clampf(fz - j, 0, 1)
	var k := j * n + i
	if u + w <= 1.0:
		return g[k] + u * (g[k + 1] - g[k]) + w * (g[k + n] - g[k])
	return g[k + n + 1] + (1.0 - u) * (g[k + n] - g[k + n + 1]) + (1.0 - w) * (g[k + 1] - g[k + n + 1])


func bina_ust(x: float, z: float) -> float: # zeminden bina tepesine metre
	var h := _bina(x, z)
	return maxf(h, kale.tepesi(x, z) - kale.yuzey(x, z)) if kale.icerde(x, z) else h


func _bina(x: float, z: float) -> float:
	var p := parca(x, z)
	if p == null:
		return 0.0
	var h := p.bina[int((z - p.z0) * 2.0) * 960 + int((x - p.x0) * 2.0)]
	return h * .25 if h < 193 else 48.0 + (h - 192) * 2.0 # 48 m'ye dek 25 cm, sonrasi 2 m adimla (174 m)


func yol_uzak(x: float, z: float, y := INF) -> float: # yol kenarina isaretli uzaklik, yolda eksi
	if y != INF and yapida(x, z, y):
		return kopru.kenar
	if kale.icerde(x, z) and kale.turu(x, z) > 0:
		return -2.0
	var p := parca(x, z)
	if p == null:
		return 9.0
	return (p.yol[(int(z - p.z0) * 480 + int(x - p.x0)) * 2] / 255.0 - .5) * 16.0


## Kaldirimin yoldan yuksekligi: kenar tasinin uzakligi 1 m araliktan ara degerlenir
func kaldirim_y(x: float, z: float, y := INF) -> float:
	var t := tram.yuru.yatak(x, z, y) if tram.yuru else Vector3.ZERO
	if t.x > 0.0 and t.y > -1e8: # tabliyedeki ray yatagi
		return maxf(t.y, arazi(x, z)) + t.x - yukseklik(x, z, y)
	if y != INF and yapida(x, z, y):
		return kopru.bordur
	var p := parca(x, z)
	if p == null or (kale.icerde(x, z) and kale.turu(x, z) > 0):
		return 0.0
	if t.x > 0.0:
		return t.x
	var fx := clampf(x - p.x0 - .5, 0.0, 478.9)
	var fz := clampf(z - p.z0 - .5, 0.0, 478.9)
	var i := int(fx)
	var j := int(fz)
	var k := (j * 480 + i) * 2
	var g := p.kaldirim
	var u := fx - i
	var w := fz - j
	var h := maxi(maxi(g[k + 1], g[k + 3]), maxi(g[k + 961], g[k + 963])) / 255.0 * .2
	if h < .004:
		return 0.0
	var d := (lerpf(lerpf(g[k], g[k + 2], u), lerpf(g[k + 960], g[k + 962], u), w) / 255.0 - .5) * 5.3333333 # 5_zemin.py kodK: ilk 2 m ince basamakli
	return h * smoothstep(-.05, .05, d)


var _kas := {} # 16 m'lik kare -> kasisler [x, z, tx, tz, yari en]


## Kasisin tekeri kaldirdigi yukseklik (yol_esya.gd _kasis: 45 cm boy, 5 cm yukseklik)
func kasis_y(x: float, z: float) -> float:
	var l: Variant = _kas.get(Vector2i(floori(x / 16.0), floori(z / 16.0)))
	if l == null:
		return 0.0
	for k: PackedFloat32Array in l:
		var dx := x - k[0]
		var dz := z - k[1]
		var s := absf(dx * k[2] + dz * k[3])
		if s < .34 and absf(dz * k[2] - dx * k[3]) < k[4]:
			return .05 * smoothstep(.34, .10, s) # tekerin yaricapi kenari yumusatir
	return 0.0


func _kasis_oku() -> void:
	if not FileAccess.file_exists("res://veri/kasis.bin"):
		return
	var f := FileAccess.get_file_as_bytes("res://veri/kasis.bin").to_float32_array()
	for i in range(0, f.size() - 4, 5):
		var k := f.slice(i, i + 5)
		for a in range(floori((k[0] - 9.0) / 16.0), floori((k[0] + 9.0) / 16.0) + 1):
			for b in range(floori((k[1] - 9.0) / 16.0), floori((k[1] + 9.0) / 16.0) + 1):
				var an := Vector2i(a, b)
				if not _kas.has(an):
					_kas[an] = []
				(_kas[an] as Array).append(k)


func doseme(x: float, z: float, y := INF) -> int: # 0 asfalt, 1 tas, 2 toprak
	if tram.yuru:
		var t := tram.yuru.yatak(x, z, y)
		if t.x > 0.0 and (t.y > -1e8 or y == INF or not yapida(x, z, y)):
			return int(t.z)
	if y != INF and yapida(x, z, y):
		return 0
	if kale.icerde(x, z) and kale.turu(x, z) > 0:
		return 2 if kale.turu(x, z) == 2 else 1
	var p := parca(x, z)
	if p == null:
		return 0
	var g := p.yol[(int(z - p.z0) * 480 + int(x - p.x0)) * 2 + 1]
	return 1 if g > 124 else (2 if g > 70 and g != 85 else 0) # 255 tas sokak, 204 carsi, 130 meydan; 50-70 doseli bahce, 71-84 toprak bahce ve arsa, 85 dukkan onu, 100 toprak yol


## Daire (p, r) duvarlara girmisse disari iter. y: ayaklarin yuksekligi. [yeni konum, carpma normali]
func it(p: Vector2, r: float, y0 := INF) -> Array:
	var nr := Vector2.ZERO
	var kat := y0 != INF and absf(y0 - arazi(p.x, p.y)) > 2.5 and not kale.icerde(p.x, p.y) and kopru.bul(p.x, p.y, y0) # yerden ayri: kopruda ya da alt gecitte
	for tur in 2:
		if y0 != INF:
			var w := kopru.it(p, r, y0)
			p = w[0]
			nr += w[1]
		if kat:
			continue
		var P := parca(p.x, p.y)
		if P:
			var o := Vector2(P.x0 + PB * .5, P.z0 + PB * .5)
			var q := p - o # parcanin kendi ekseninde
			var k := mini(int((p.y - P.z0) / 8.0), 59) * 60 + mini(int((p.x - P.x0) / 8.0), 59)
			for e in range(P.sb[k], P.sb[k + 1]):
				var s := P.sl[e] * 4
				var c := Geometry2D.get_closest_point_to_segment(q, Vector2(P.sg[s], P.sg[s + 1]), Vector2(P.sg[s + 2], P.sg[s + 3]))
				var d := q - c
				var L := d.length()
				if L < r and L > .0001:
					q = c + d / L * r
					nr += d / L
			p = q + o
		var kl: PackedInt32Array = kale.carp_iz.get(Vector2i(floori(p.x / 8.0), floori(p.y / 8.0)), PackedInt32Array())
		var carp := kale.carp
		var ya := (yukseklik(p.x, p.y) if y0 == INF else y0) if kl.size() else 0.0
		for s in kl:
			if carp[s + 4] > ya + .5 or carp[s + 5] < ya + .3: # ayagin altinda ya da basin ustunde
				continue
			var c := Geometry2D.get_closest_point_to_segment(p, Vector2(carp[s], carp[s + 1]), Vector2(carp[s + 2], carp[s + 3]))
			var d := p - c
			var L := d.length()
			if L < r and L > .0001:
				p = c + d / L * r
				nr += d / L
		# arabalar, agaclar, direkler: merkezleri 3 m icindeki karelerde olabilir
		for cj in range(floori((p.y - SZ - 3.0) / 8.0), floori((p.y - SZ + 3.0) / 8.0) + 1):
			for ci in range(floori((p.x - SX - 3.0) / 8.0), floori((p.x - SX + 3.0) / 8.0) + 1):
				if ci < 0 or cj < 0 or ci >= PN * 60 or cj >= PN * 60:
					continue
				var Q: Parca = _izg[(cj / 60) * PN + ci / 60]
				if Q == null:
					continue
				var k := (cj % 60) * 60 + ci % 60
				var o := Vector2(Q.x0 + PB * .5, Q.z0 + PB * .5)
				for n in range(Q.nb[k] * 7, Q.nb[k + 1] * 7, 7):
					var m := Vector2(Q.ns[n], Q.ns[n + 1]) + o
					var d := p - m
					if absf(d.x) > 3.0 or absf(d.y) > 3.0:
						continue
					var u := Vector2(Q.ns[n + 2], Q.ns[n + 3])
					var v := Vector2(-u.y, u.x)
					var h := Vector2(Q.ns[n + 4], Q.ns[n + 5])
					var y := Vector2(d.dot(u), d.dot(v)) # nesnenin kendi ekseninde
					var c := y.clamp(-h, h)
					var q := y - c
					var L := q.length()
					var R := r + Q.ns[n + 6]
					if L >= R:
						continue
					if L > .0001:
						q /= L
					elif h.x - absf(y.x) < h.y - absf(y.y): # icinde kalmis: en yakin yandan cikar
						q = Vector2(1.0 if y.x >= 0 else -1.0, 0)
						c.x = h.x * q.x
					else:
						q = Vector2(0, 1.0 if y.y >= 0 else -1.0)
						c.y = h.y * q.y
					c += q * R
					p = m + u * c.x + v * c.y
					nr += u * q.x + v * q.y
	return [p, nr.normalized()]


## En yakin sokak: [nokta, yon, ad, uzaklik, doseme, yari genislik]. hal: kac halka (40 m) aranacak
func en_yakin_yol(x: float, z: float, adli := false, hal := 5, altta := false) -> Array:
	var p := Vector2(x, z)
	var en := 1e18
	var es := -1
	var eq := p
	var cx := floori((x - SX) / 40.0)
	var cz := floori((z - SZ) / 40.0)
	for halka in hal:
		for j in range(-halka, halka + 1):
			var cj := cz + j
			if cj < 0 or cj >= YN:
				continue
			var adim := 1 if absi(j) == halka else maxi(1, halka * 2)
			for i in range(-halka, halka + 1, adim):
				var ci := cx + i
				if ci < 0 or ci >= YN:
					continue
				var k := cj * YN + ci
				for e in range(yol_b[k], yol_b[k + 1]):
					var s := yol_l[e]
					if (adli and yol_bl[yol_sy[s] * 3] == 0.0) or (yol_bl[yol_sy[s] * 3 + 1] < 0.0) != altta:
						continue
					var q := Geometry2D.get_closest_point_to_segment(p, Vector2(yol_s[s * 4], yol_s[s * 4 + 1]), Vector2(yol_s[s * 4 + 2], yol_s[s * 4 + 3]))
					var d := q.distance_squared_to(p)
					if d < en:
						en = d
						es = s
						eq = q
		if en < pow(halka * 40.0, 2):
			break
	if es < 0:
		return [p, Vector2(0, -1), "", 1e9, 0, 0.0]
	var y := yol_sy[es] * 3
	return [eq, Vector2(yol_s[es * 4 + 2] - yol_s[es * 4], yol_s[es * 4 + 3] - yol_s[es * 4 + 1]).normalized(), adlar[int(yol_bl[y])], sqrt(en), int(yol_bl[y + 2]), absf(yol_bl[y + 1])]


func mahalle_adi(x: float, z: float) -> String:
	var en := 1500.0
	var ad := ""
	for m: Array in mahalle:
		var d := Vector2(m[1], m[2]).distance_to(Vector2(x, z))
		if d < en:
			en = d
			ad = m[0]
	return ad


## Isinin araziye veya binaya carptigi nokta
func isin(o: Vector3, d: Vector3, uzun := 9000.0) -> Vector3:
	var t := 0.0
	while t < uzun:
		var p := o + d * t
		if not icinde(p.x, p.z):
			return Vector3.INF
		var h := p.y - yukseklik(p.x, p.z)
		if h <= bina_ust(p.x, p.z):
			return p
		t += clampf(h * 0.35, 0.6, 30.0)
	return Vector3.INF


# ------------------------------------------------------------ pencere (ana is parcaciginda)
func pencerede(k: Vector2i) -> bool:
	return absi(k.x - merkez.x) <= CEV and absi(k.y - merkez.y) <= CEV


## Ayrintili bolgeyi bu noktanin cevresine tasir
func merkezle(x: float, z: float) -> void:
	var f := Vector2((x - SX) / PB, (z - SZ) / PB)
	var m := merkez
	if absf(f.x - m.x - .5) > .5 + PAY:
		m.x = floori(f.x)
	if absf(f.y - m.y - .5) > .5 + PAY:
		m.y = floori(f.y)
	m = m.clamp(Vector2i.ZERO, Vector2i(PN - 1, PN - 1))
	if m == merkez:
		return
	merkez = m
	RenderingServer.global_shader_parameter_set("bolge", Vector4(SX + (m.x - CEV) * PB, SZ + (m.y - CEV) * PB, PB * PEN, 1))
	var sil := []
	for k: Vector2i in acik.keys():
		if not pencerede(k):
			sil.append(_gizle(k))
	if not sil.is_empty():
		_yuk_dk.update(_yuk_im)
	var yeni := []
	_kilit.lock()
	_cop.append_array(sil)
	for j in range(maxi(0, m.y - CEV), mini(PN - 1, m.y + CEV) + 1):
		for i in range(maxi(0, m.x - CEV), mini(PN - 1, m.x + CEV) + 1):
			var k := Vector2i(i, j)
			if not acik.has(k) and not _islenen.has(k):
				yeni.append(k)
	yeni.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (Vector2(a) + Vector2(.5, .5)).distance_squared_to(f) < (Vector2(b) + Vector2(.5, .5)).distance_squared_to(f))
	_kuyruk = yeni
	_kilit.unlock()
	_uyandir()


func _uyandir() -> void:
	for t in IS_SAYI:
		_sem.post()


func _gizle(k: Vector2i) -> Parca:
	var p: Parca = acik[k]
	for r in p.ornek:
		RenderingServer.instance_set_visible(r, false)
	p.durum = [-1, -1, -1]
	acik.erase(k)
	_izg[k.y * PN + k.x] = null
	_yuk_im.set_pixel(k.x, k.y, Color.BLACK)
	if kopru.uzak.has(k):
		RenderingServer.instance_set_visible(kopru.uzak[k], true)
	return p


## Yuksekten bakarken uzaktaki parcalarin yerinde sehrin sade kopyasi gorunur: o uzaklikta fark secilmez, ekran karti rahatlar
func goster(goz: Vector3, uzaklik: float) -> void:
	_goz = goz
	_ayr = uzaklik
	var n := 0
	for k: Vector2i in acik:
		var p: Parca = acik[k]
		var v := _yakin(p)
		if v != p.gor:
			_ac(p, v)
			n += 1
		var u := _uzaklik(p)
		for kat in range(1, 3):
			if p.durum[kat] == 0 and u < KAT_AC[kat]:
				p.durum[kat] = 1
				_kat_say += 1
				_kilit.lock()
				_kat_is.append([p, kat])
				_kilit.unlock()
				_uyandir()
			elif p.durum[kat] == 2 and u > KAT_KAPA[kat]:
				_kat_kapat(p, kat)
	if n > 0:
		_yuk_dk.update(_yuk_im)


func _uzaklik(p: Parca) -> float: # goz ile parcanin en yakin yeri arasi
	var x := maxf(absf(_goz.x - p.x0 - PB * .5) - PB * .5, 0.0)
	var z := maxf(absf(_goz.z - p.z0 - PB * .5) - PB * .5, 0.0)
	return Vector3(x, _goz.y, z).length()


func _yakin(p: Parca) -> bool:
	return _uzaklik(p) < _ayr + (30.0 if p.gor else -30.0) # sinirda yanip sonmesin


func _kat_kapat(p: Parca, kat: int) -> void:
	var c := Parca.new()
	var y := 0
	for i in p.ornek.size():
		if p.kat[i] == kat:
			RenderingServer.instance_set_visible(p.ornek[i], false)
			c.ornek.append(p.ornek[i])
			c.kaynak.append(p.kaynak[i])
			continue
		p.ornek[y] = p.ornek[i]
		p.kaynak[y] = p.kaynak[i]
		p.ad[y] = p.ad[i]
		p.kat[y] = p.kat[i]
		y += 1
	p.ornek.resize(y)
	p.kaynak.resize(y)
	p.ad.resize(y)
	p.kat.resize(y)
	p.durum[kat] = 0
	_kilit.lock()
	_cop.append(c)
	_kilit.unlock()
	_uyandir()


func _kat_yerlestir() -> void: # arka planda kurulan ince katlari parcasina katar
	_kilit.lock()
	var l := _kat_biten
	_kat_biten = []
	_kilit.unlock()
	if l.is_empty():
		return
	for e: Array in l:
		var p: Parca = e[0]
		var t: Parca = e[2]
		_kat_say -= 1
		if p.durum[0] < 0: # bu sirada geride kaldi
			_kilit.lock()
			_cop.append(t)
			_kilit.unlock()
			_uyandir()
			continue
		p.ornek.append_array(t.ornek)
		p.kaynak.append_array(t.kaynak)
		p.ad.append_array(t.ad)
		p.kat.append_array(t.kat)
		p.durum[e[1]] = 2
		if p.gor:
			for r in t.ornek:
				RenderingServer.instance_set_visible(r, true)
	if tamam():
		hizli = 0


func _ac(p: Parca, v: bool) -> void:
	p.gor = v
	for r in p.ornek:
		RenderingServer.instance_set_visible(r, v)
	_yuk_im.set_pixel(p.i, p.j, Color.WHITE if v else Color.BLACK)
	var u: RID = kopru.uzak.get(Vector2i(p.i, p.j), RID())
	if u.is_valid():
		RenderingServer.instance_set_visible(u, not v)


## Yuklemesi biten parcayi gorunur yapar (karede en cok bir tane)
func _process(_dt: float) -> void:
	if _isler.is_empty():
		return
	_kat_yerlestir()
	while true:
		_kilit.lock()
		var p: Parca = null if _biten.is_empty() else _biten.pop_front()
		_kilit.unlock()
		if p == null:
			break
		var k := Vector2i(p.i, p.j)
		var t := Time.get_ticks_usec()
		if pencerede(k):
			_izg[k.y * PN + k.x] = p
			acik[k] = p
			if _yakin(p):
				_ac(p, true)
				_yuk_dk.update(_yuk_im)
			p = null
		_kilit.lock()
		if p:
			_cop.append(p)
		_yuva.erase(Vector2i(k.x % PEN, k.y % PEN))
		_islenen.erase(k)
		var bos := _kuyruk.is_empty() and _islenen.is_empty()
		_kilit.unlock()
		sayac.goster_us = maxi(sayac.goster_us, Time.get_ticks_usec() - t)
		if bos and _kat_say == 0:
			hizli = 0
		_uyandir()
		if hizli < 2:
			break


## Bu noktanin cevresi (3x3 parca) surulebilir durumda mi?
func hazir_mi(x: float, z: float) -> bool:
	var i := floori((x - SX) / PB)
	var j := floori((z - SZ) / PB)
	for b in range(maxi(0, j - 1), mini(PN - 1, j + 1) + 1):
		for a in range(maxi(0, i - 1), mini(PN - 1, i + 1) + 1):
			if _izg[b * PN + a] == null:
				return false
	return true


func tamam() -> bool: # pencerenin hepsi yuklendi mi
	_kilit.lock()
	var t := _kuyruk.is_empty() and _islenen.is_empty() and _kat_say == 0
	_kilit.unlock()
	return t


# ------------------------------------------------------------ yukleme (arka plandaki is parcaciklari)
var _agirlik: PackedFloat32Array = [0, 0, 0]


## Surus sirasinda ekran kartina bir karede az is dussun: payi dolunca sonraki kareyi bekler
func _nefes(no: int, a: float) -> void:
	if hizli == 2 or _dur:
		return
	_agirlik[no] += a
	if _agirlik[no] >= (1.0 if hizli == 0 else 5.0):
		_agirlik[no] = 0.0
		var k := Engine.get_process_frames()
		while Engine.get_process_frames() == k and not _dur:
			OS.delay_usec(600)


func _isci(no: int) -> void:
	while not _dur:
		_sem.wait()
		while not _dur:
			var c: Parca = null
			var e := []
			var k := Vector2i(-1, -1)
			_kilit.lock()
			if not _cop.is_empty():
				c = _cop.pop_back()
			elif not _kat_is.is_empty() and (no == 0 or hizli > 0):
				e = _kat_is.pop_front()
			elif no == 0 or hizli > 0: # suruste tek is parcacigi yeter
				for n in _kuyruk.size():
					var y := Vector2i(_kuyruk[n].x % PEN, _kuyruk[n].y % PEN)
					if not _yuva.has(y): # ayni doku katmanlarini kullanan parca bitmeden baslama
						k = _kuyruk[n]
						_kuyruk.remove_at(n)
						_yuva[y] = true
						_islenen[k] = true
						break
			_kilit.unlock()
			if c:
				for r in c.ornek:
					RenderingServer.free_rid(r)
					_nefes(no, .02)
				if not c.ort.is_empty():
					RenderingServer.free_rid(c.ort[0])
					_kilit.lock()
					_ortuculer.append(c.ort[1])
					_kilit.unlock()
				for r in c.kaynak:
					RenderingServer.free_rid(r)
					_nefes(no, .03)
			elif not e.is_empty():
				var p: Parca = e[0]
				var t := Parca.new()
				t.x0 = p.x0
				t.z0 = p.z0
				if p.durum[0] >= 0:
					_esya_kur(t, p.grup, p.esya, e[1], no)
				_kilit.lock()
				_kat_biten.append([p, e[1], t])
				_kilit.unlock()
			elif k.x >= 0:
				var t := Time.get_ticks_usec()
				var p := _parca_kur(k, no)
				var ms := (Time.get_ticks_usec() - t) / 1000.0
				_kilit.lock()
				_biten.append(p)
				sayac.yuklenen += 1
				sayac.kur_ms += ms
				sayac.en_ms = maxf(sayac.en_ms, ms)
				_kilit.unlock()
			else:
				break


func _ornek(p: Parca, taban: RID, golge: int) -> RID: # golge: 0 yok, 1 var, 3 yalniz golgesi
	var R := RenderingServer
	var o := R.instance_create()
	R.instance_set_visible(o, false)
	R.instance_set_base(o, taban)
	R.instance_set_transform(o, Transform3D(Basis.IDENTITY, Vector3(p.x0 + PB * .5, 0, p.z0 + PB * .5)))
	if golge != 1:
		R.instance_geometry_set_cast_shadows_setting(o, golge)
	R.instance_set_scenario(o, _sahne)
	p.ornek.append(o)
	p.ad.append(p.simdi)
	p.kat.append(p.skat)
	p.kaynak.append(taban)
	return o


## Duvar dortgenlerinden gorus engeli: 2.5 m'den kucukler atlanir
func _ortucu(p: Parca, v: PackedVector3Array) -> void:
	var R := RenderingServer
	var w := PackedVector3Array()
	for i in range(0, v.size(), 4):
		var e := v[i + 1] - v[i]
		var f := v[i + 3] - v[i]
		if e.length_squared() > 6.2 and f.length_squared() > 6.2:
			w.append(v[i])
			w.append(v[i + 1])
			w.append(v[i + 2])
			w.append(v[i + 3])
	if w.is_empty():
		return
	_kilit.lock()
	var b: RID = RID() if _ortuculer.is_empty() else _ortuculer.pop_back()
	_kilit.unlock()
	if not b.is_valid():
		return
	R.occluder_set_mesh(b, w, _dort_ix.slice(0, w.size() / 4 * 6))
	var o := R.instance_create()
	R.instance_set_base(o, b)
	R.instance_set_transform(o, Transform3D(Basis.IDENTITY, Vector3(p.x0 + PB * .5, 0, p.z0 + PB * .5)))
	R.instance_set_scenario(o, _sahne)
	p.ort = [o, b]


func _cok(p: Parca, q: Array, buf: PackedFloat32Array, no: int) -> void: # ayni modelden cok ornek
	var R := RenderingServer
	var m := R.multimesh_create()
	R.multimesh_allocate_data(m, buf.size() / 16, RenderingServer.MULTIMESH_TRANSFORM_3D, false, true)
	R.multimesh_set_mesh(m, (q[0] as Mesh).get_rid())
	R.multimesh_set_buffer(m, buf)
	var o := _ornek(p, m, int(q[3]))
	if q[1] > 0.0 or q[2] > 0.0:
		R.instance_geometry_set_visibility_range(o, q[1], q[2], 0, 0, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
	_nefes(no, .035 + buf.size() * 4 / 1.5e6)


func _parca_kur(k: Vector2i, no: int) -> Parca:
	var R := RenderingServer
	var p := Parca.new()
	p.i = k.x
	p.j = k.y
	p.x0 = SX + k.x * PB
	p.z0 = SZ + k.y * PB
	var D := FileAccess.get_file_as_bytes(V + "p/%d_%d.bin" % [k.x, k.y])
	var B := D.slice(0, 64).to_int32_array()
	var a0 := 64
	var geo := D.slice(a0, a0 + B[1]).decompress(B[2], FileAccess.COMPRESSION_ZSTD)
	a0 += B[1]
	var ham := D.slice(a0, a0 + B[3]).decompress(B[4], FileAccess.COMPRESSION_DEFLATE)
	a0 += B[3]
	var zim := Image.new()
	zim.load_webp_from_buffer(D.slice(a0, a0 + B[5]))
	a0 += B[5]
	var gim := Image.new()
	gim.load_webp_from_buffer(D.slice(a0, a0 + B[6]))
	a0 += B[6]
	var bim := Image.new()
	if B[10]:
		bim.load_webp_from_buffer(D.slice(a0, a0 + B[10]))
	else:
		bim = Image.create(992, 992, false, Image.FORMAT_RGBA8)
		bim.fill(Color(1, 0, 0, 0))
	D = PackedByteArray()
	# --- sayilar: yukseklik, esyalar, carpisma, isik, bina yukseklikleri
	var o := 99 * 99 * 4
	p.yuk = ham.slice(0, o).to_float32_array()
	var grup := ham.slice(o, o + B[7] * 24).to_int32_array()
	o += B[7] * 24
	var esya := ham.slice(o, o + B[8] * 64).to_float32_array()
	o += B[8] * 64
	p.ns = ham.slice(o, o + B[9] * 28).to_float32_array()
	o += B[9] * 28
	p.nb = ham.slice(o, o + 3601 * 4).to_int32_array()
	o += 3601 * 4
	var iim := Image.create_from_data(392, 392, false, Image.FORMAT_L8, ham.slice(o, o + 392 * 392))
	o += 392 * 392
	p.bina = ham.slice(o, o + 960 * 960)
	o += 960 * 960
	var kes_no := ham.slice(o, o + B[11] * 4).to_int32_array() # alt gecit cukurlari: araziden cikan ucgenler ve kesik parcalar
	o += B[11] * 4
	var kes_uc := ham.slice(o, o + B[12] * 4).to_float32_array()
	ham = PackedByteArray()
	# --- zemin, gokyuzu ve isik haritalari: 240 m'lik dort kare
	for im: Image in [zim, gim, bim]:
		if im.get_format() != Image.FORMAT_RGBA8:
			im.convert(Image.FORMAT_RGBA8)
	for b in 2:
		for a in 2:
			var kat := (k.x * 2 + a) % 10 + (k.y * 2 + b) % 10 * 10
			var q := zim.get_region(Rect2i(a * 480, b * 480, 512, 512))
			q.generate_mipmaps()
			har_dizi.update_layer(q, kat)
			_nefes(no, 1.0)
			q = bim.get_region(Rect2i(a * 480, b * 480, 512, 512))
			q.generate_mipmaps()
			bor_dizi.update_layer(q, kat)
			_nefes(no, 1.0)
			gok_dizi.update_layer(gim.get_region(Rect2i(a * 192, b * 192, 200, 200)), kat)
			isik_dizi.update_layer(iim.get_region(Rect2i(a * 192, b * 192, 200, 200)), kat)
			_nefes(no, .2)
	zim = zim.get_region(Rect2i(16, 16, 960, 960))
	zim.shrink_x2()
	zim.convert(Image.FORMAT_RG8)
	p.yol = zim.get_data()
	zim = null
	bim = bim.get_region(Rect2i(16, 16, 960, 960))
	bim.shrink_x2()
	bim.convert(Image.FORMAT_RG8)
	p.kaldirim = bim.get_data()
	bim = null
	# --- arazi
	var ag := R.mesh_create()
	var az := _arazi_dizi(p.yuk)
	if k == Kale.PARCA:
		az[Mesh.ARRAY_INDEX] = kale.arazi_ix
	elif not kes_no.is_empty() or kopru.yb[k.y * PN + k.x] >= 0 or han_kes.has(k):
		var ix := _zemin_ix.duplicate()
		for q in kes_no: # cikan ucgen tek noktaya buzulur
			ix[q * 3 + 1] = ix[q * 3]
			ix[q * 3 + 2] = ix[q * 3]
		for q: int in han_kes.get(k, []): # hanlarin ve carsinin tas dosemesi ortuyor
			ix[q * 3 + 1] = ix[q * 3]
			ix[q * 3 + 2] = ix[q * 3]
		var o0 := Vector2(SX + k.x * PB, SZ + k.y * PB)
		for e in 96: # parcanin kenar etegi, altindan gecen cukurun ya da tunelin icine sarkmasin
			for y in 4:
				var a: Vector2 = o0 + [Vector2(e, 0), Vector2(96, e), Vector2(96 - e, 96), Vector2(0, 96 - e)][y] * 5.0
				if kopru.oyuk(a, a + [Vector2(5, 0), Vector2(0, 5), Vector2(-5, 0), Vector2(0, -5)][y]):
					for q in 6:
						ix[(96 * 96 + e * 4 + y) * 6 + q] = 0
		az[Mesh.ARRAY_INDEX] = ix
	R.mesh_add_surface_from_arrays(ag, RenderingServer.PRIMITIVE_TRIANGLES, az)
	R.mesh_surface_set_material(ag, 0, malz.zemin.get_rid())
	if k == Kale.PARCA:
		R.mesh_add_surface_from_arrays(ag, RenderingServer.PRIMITIVE_TRIANGLES, kale.halka)
		R.mesh_surface_set_material(ag, 1, malz.zemin.get_rid())
	elif not kes_uc.is_empty():
		var kn := kes_uc.size() / 3
		var kv := PackedVector3Array()
		var kr := PackedVector3Array()
		kv.resize(kn)
		kr.resize(kn)
		for q in kn:
			var v := Vector3(kes_uc[q * 3], kes_uc[q * 3 + 1], kes_uc[q * 3 + 2])
			var fx := clampf(v.x * .2 + 48.0, 0.0, 95.999)
			var fz := clampf(v.z * .2 + 48.0, 0.0, 95.999)
			var m := int(fz) * 97 + int(fx)
			var nn: PackedVector3Array = az[Mesh.ARRAY_NORMAL]
			kv[q] = v
			kr[q] = nn[m].lerp(nn[m + 1], fx - int(fx)).lerp(nn[m + 97].lerp(nn[m + 98], fx - int(fx)), fz - int(fz)).normalized()
		var ka := []
		ka.resize(Mesh.ARRAY_MAX)
		ka[Mesh.ARRAY_VERTEX] = kv
		ka[Mesh.ARRAY_NORMAL] = kr
		R.mesh_add_surface_from_arrays(ag, RenderingServer.PRIMITIVE_TRIANGLES, ka)
		R.mesh_surface_set_material(ag, 1, malz.zemin.get_rid())
	p.simdi = "arazi"
	_ornek(p, ag, 1)
	_nefes(no, .5)
	ag = kopru.yakin(k)
	if ag.is_valid():
		_ornek(p, ag, 1)
		_nefes(no, .5)
	p.simdi = "tramvay"
	tram.parca(self, p, k, no)
	# --- binalar: 160 m'lik dokuz kare, duvar ve cati
	var bs := geo.slice(0, 128).to_int32_array()
	p.simdi = "bina"
	o = 128
	var ozs := PackedInt32Array() # ozel yapilarin (hastane, okul, kule, fabrika...) duvar dortgenleri
	if bs[31]:
		ozs = geo.slice(128, 164).to_int32_array()
		o = 164
	var f0 := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var ort := PackedVector3Array() # gorusu kesen duvarlar: arkasinda kalan hic cizilmez
	for c in 9:
		var nd := bs[c * 3] * 4
		var nv := bs[c * 3 + 1]
		var ni := bs[c * 3 + 2]
		var noz := ozs[c] * 4 if ozs.size() else 0
		if nd + ni + noz == 0:
			continue
		ag = R.mesh_create()
		var y := 0
		for tur in 2:
			if tur:
				nd = noz
			if nd == 0:
				continue
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = geo.slice(o, o + nd * 12).to_vector3_array()
			ort.append_array(a[Mesh.ARRAY_VERTEX])
			o += nd * 12
			a[Mesh.ARRAY_NORMAL] = geo.slice(o, o + nd * 12).to_vector3_array()
			o += nd * 12
			a[Mesh.ARRAY_TEX_UV] = geo.slice(o, o + nd * 8).to_vector2_array()
			o += nd * 8
			a[Mesh.ARRAY_TEX_UV2] = geo.slice(o, o + nd * 8).to_vector2_array()
			o += nd * 8
			a[Mesh.ARRAY_CUSTOM0] = geo.slice(o, o + nd * 16).to_float32_array()
			o += nd * 16
			a[Mesh.ARRAY_CUSTOM1] = geo.slice(o, o + nd * 4)
			o += nd * 4
			a[Mesh.ARRAY_INDEX] = _dort_ix.slice(0, nd / 4 * 6)
			R.mesh_add_surface_from_arrays(ag, RenderingServer.PRIMITIVE_TRIANGLES, a, [], {}, f0)
			R.mesh_surface_set_material(ag, y, (malz.ozel if tur else malz.cephe).get_rid())
			y += 1
			_nefes(no, nd * 60 / 1.5e6)
		if ni:
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = geo.slice(o, o + nv * 12).to_vector3_array()
			o += nv * 12
			a[Mesh.ARRAY_NORMAL] = geo.slice(o, o + nv * 12).to_vector3_array()
			o += nv * 12
			a[Mesh.ARRAY_TEX_UV] = geo.slice(o, o + nv * 8).to_vector2_array()
			o += nv * 8
			a[Mesh.ARRAY_CUSTOM1] = geo.slice(o, o + nv * 4)
			o += nv * 4
			a[Mesh.ARRAY_INDEX] = geo.slice(o, o + ni * 4).to_int32_array()
			o += ni * 4
			R.mesh_add_surface_from_arrays(ag, RenderingServer.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
			R.mesh_surface_set_material(ag, y, malz.cati.get_rid())
			_nefes(no, nv * 40 / 1.5e6)
		_ornek(p, ag, 1)
	if ort.size():
		_ortucu(p, ort)
	# --- yol cizgileri, raylar
	var sv := bs[27]
	p.simdi = "serit"
	var si := bs[28]
	if si:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = geo.slice(o, o + sv * 12).to_vector3_array()
		o += sv * 12
		a[Mesh.ARRAY_TEX_UV] = geo.slice(o, o + sv * 8).to_vector2_array()
		o += sv * 8
		a[Mesh.ARRAY_COLOR] = geo.slice(o, o + sv * 16).to_color_array()
		o += sv * 16
		a[Mesh.ARRAY_INDEX] = geo.slice(o, o + si * 4).to_int32_array()
		o += si * 4
		var nr := PackedVector3Array()
		nr.resize(sv)
		nr.fill(Vector3.UP)
		a[Mesh.ARRAY_NORMAL] = nr
		ag = R.mesh_create()
		R.mesh_add_surface_from_arrays(ag, RenderingServer.PRIMITIVE_TRIANGLES, a)
		R.mesh_surface_set_material(ag, 0, malz.serit.get_rid())
		_ornek(p, ag, 0)
		_nefes(no, .2)
	# --- duvar carpismasi
	p.sg = geo.slice(o, o + bs[29] * 16).to_float32_array()
	o += bs[29] * 16
	p.sb = geo.slice(o, o + 3601 * 4).to_int32_array()
	o += 3601 * 4
	p.sl = geo.slice(o, o + bs[30] * 4).to_int32_array()
	geo = PackedByteArray()
	# --- esyalar: ture ve 160 m'lik kareye gore sirali
	p.grup = grup
	p.esya = esya
	var uz := _uzaklik(p)
	for kat in 3:
		if kat == 0 or uz < KAT_AC[kat]:
			_esya_kur(p, grup, esya, kat, no)
			p.durum[kat] = 2
	return p


func _esya_kur(p: Parca, grup: PackedInt32Array, esya: PackedFloat32Array, kat: int, no: int) -> void:
	var s := 0
	var bas := 0
	var ng := int(grup.size() / 6.0)
	p.skat = kat
	for g in ng:
		var tur := grup[g * 6]
		var n := grup[g * 6 + 2] + grup[g * 6 + 3] + grup[g * 6 + 4] + grup[g * 6 + 5]
		if g == 0 or grup[g * 6 - 6] != tur:
			bas = s
		var l: Array = turler[tur]
		for y in l.size():
			var q: Array = l[y]
			var son: float = q[2]
			if kat != (0 if son <= 0.0 or son > KAT_SON[1] else (1 if son > KAT_SON[2] else 2)):
				continue
			p.simdi = "%d:%d" % [tur, y]
			if q[4] == 80.0: # en ayrintili model 80 m'lik karelerde
				var u := s
				for a in 4:
					var m := grup[g * 6 + 2 + a]
					if m:
						_cok(p, q, esya.slice(u * 16, (u + m) * 16), no)
					u += m
			elif q[4] == 0.0:
				_cok(p, q, esya.slice(s * 16, (s + n) * 16), no)
			elif g == ng - 1 or grup[g * 6 + 6] != tur: # uzak model: parcanin tamami bir arada
				_cok(p, q, esya.slice(bas * 16, (s + n) * 16), no)
		s += n


func _arazi_dizi(y: PackedFloat32Array) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	v.resize(97 * 97 + 388)
	n.resize(97 * 97 + 388)
	var k := 0
	for z in 97:
		var q := (z + 1) * 99 + 1
		for x in 97:
			v[k] = Vector3(x * 5.0 - 240.0, y[q], z * 5.0 - 240.0)
			n[k] = Vector3(y[q - 1] - y[q + 1], 10.0, y[q - 99] - y[q + 99]).normalized()
			k += 1
			q += 1
	for e in 97: # kenar etekleri: uzak araziyle arada bosluk kalmasin
		for w: int in [e, e * 97 + 96, 96 * 97 + 96 - e, (96 - e) * 97]:
			v[k] = v[w] - Vector3(0, 10, 0)
			n[k] = n[w]
			k += 1
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = _zemin_ix
	return a


# ------------------------------------------------------------ kurulum
func _oku(ad: String) -> PackedByteArray:
	var b := FileAccess.get_file_as_bytes(V + ad)
	if b.is_empty():
		push_error("Eksik veri: " + ad)
	return b


func _json(ad: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(V + ad))


func _mm(me: Mesh, buf: PackedFloat32Array, son: float, golge: bool, bas := 0.0) -> MultiMeshInstance3D: # hep duran modeller
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = me
	mm.instance_count = buf.size() / 16
	mm.buffer = buf
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	o.visibility_range_begin = bas
	o.visibility_range_end = son
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)
	return o


func _dizi(boy: int, bicim: Image.Format, mip: bool) -> Texture2DArray:
	var im := Image.create(boy, boy, mip, bicim)
	var l: Array[Image] = []
	for n in PEN * PEN * 4:
		l.append(im)
	var t := Texture2DArray.new()
	t.create_from_images(l)
	return t


## Acilista bellegin nereye gittigini yazar (yalniz --sure ile)
static func bellek(m: String) -> void:
	if not OS.get_cmdline_user_args().has("--sure"):
		return
	if DisplayServer.get_name() != "headless":
		for i in 2: # sayaclar kare sonunda yenilenir
			RenderingServer.force_draw(false)
	var r := func(q: RenderingServer.RenderingInfo) -> int: return RenderingServer.get_rendering_info(q) / 1048576
	var br := func(q: Performance.Monitor) -> int: return int(Performance.get_monitor(q))
	print("  [%5.2f sn] bos %5d  durgun %4d  doku %4d  tampon %4d  ekran karti %4d MB  oteki %3d  boru %d+%d+%d+%d | %s" % [Time.get_ticks_msec() / 1000.0, int(OS.get_memory_info().available) / 1048576, OS.get_static_memory_usage() / 1048576, r.call(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED), r.call(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED), r.call(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED), r.call(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) - r.call(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) - r.call(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED), br.call(Performance.PIPELINE_COMPILATIONS_SURFACE), br.call(Performance.PIPELINE_COMPILATIONS_MESH), br.call(Performance.PIPELINE_COMPILATIONS_DRAW), br.call(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION), m])


func kur(p0: Vector2) -> void:
	var tr := func(m: String, o: float) -> Signal:
		bellek("%s, yuklenen %d" % [m, acik.size()])
		ilerleme.emit(m, o)
		return get_tree().process_frame
	await tr.call("Arazi hazırlanıyor", .04)
	_sahne = get_world_3d().scenario
	_izg.resize(PN * PN)
	bellek("a0")
	yu = _oku("yuk_uzak.bin").to_float32_array()
	_yuk_im = Image.create(64, 64, false, Image.FORMAT_L8)
	_yuk_dk = ImageTexture.create_from_image(_yuk_im)
	har_dizi = _dizi(512, Image.FORMAT_RGBA8, true)
	bor_dizi = _dizi(512, Image.FORMAT_RGBA8, true)
	bellek("a1 har+bor")
	gok_dizi = _dizi(200, Image.FORMAT_RGBA8, false)
	isik_dizi = _dizi(200, Image.FORMAT_L8, false)
	RenderingServer.global_shader_parameter_set("yuklu", _yuk_dk)
	RenderingServer.global_shader_parameter_set("gok_gor", gok_dizi)
	RenderingServer.global_shader_parameter_set("isik_har", isik_dizi)
	bellek("a2 gok+isik")
	_malzemeler()
	bellek("a3 malzeme")
	_zemin_sira()
	_uzak_arazi()
	bellek("a4 arazi")
	await tr.call("Sokak adları okunuyor", .12)
	_sokak_bilgisi()
	await tr.call("Ağaçlar ve arabalar hazırlanıyor", .18)
	_turler()
	await tr.call("Kale kuruluyor", .25)
	kale = Kale.new()
	add_child(kale)
	kale.kur(self)
	for ad: String in ["cami"]:
		var y := Yapit.new()
		add_child(y)
		y.kur(self, ad)
	kurum = load("res://kurum.gd").new()
	add_child(kurum)
	kent = load("res://kent.gd").new()
	add_child(kent)
	kent.kur(malz.ozel, malz.cati, Modeller.mat("kent_tas", {"gurultu": Modeller.doku("gurultu")}))
	bellek("b1 kale+cami")
	han = Han.new()
	add_child(han)
	han.kur(self)
	bellek("b2 han")
	for a: String in han.J.get("kes", {}):
		var l := PackedInt32Array()
		for q: float in han.J.kes[a]:
			l.append(int(q))
		han_kes[Vector2i(int(a.get_slice("_", 0)), int(a.get_slice("_", 1)))] = l
	await tr.call("Köprüler ve tüneller kuruluyor", .27)
	kopru.kur(self)
	tram.kur(self)
	await tr.call("Uzak mahalleler kuruluyor", .28)
	_uzak()
	for t in 96:
		_ortuculer.append(RenderingServer.occluder_create())
	for t in IS_SAYI:
		var i := Thread.new()
		i.start(_isci.bind(t), Thread.PRIORITY_LOW)
		_isler.append(i)
	_goz = Vector3(p0.x, 2.0, p0.y)
	merkezle(p0.x, p0.y)
	while not tamam():
		await tr.call("Binalar ve sokaklar kuruluyor", lerpf(.36, .92, acik.size() / 25.0))
	hizli = 0
	await tr.call("Hazır", 1.0)


func _exit_tree() -> void:
	_dur = true
	_uyandir()
	for t in _isler:
		while t.is_alive():
			OS.delay_usec(500)
		t.wait_to_finish()
	_isler.clear()
	# parcalar, kullandiklari modellerden once silinmeli
	for p: Parca in acik.values() + _biten + _cop + _kat_biten.map(func(e: Array) -> Parca: return e[2]):
		for r in p.ornek:
			RenderingServer.free_rid(r)
		for r in p.kaynak:
			RenderingServer.free_rid(r)
		for r: RID in p.ort:
			RenderingServer.free_rid(r)
	for r in _ortuculer:
		RenderingServer.free_rid(r)
	acik.clear()
	_izg.clear()
	kopru.sil()
	tram.sil()


func _malzemeler() -> void:
	var D := Modeller
	var gur := D.doku("gurultu")
	var uz := D.dizi("uzak_harita")
	var p := {"harita": har_dizi, "harita2": bor_dizi, "uzak_harita": uz, "gurultu": gur}
	for a: String in ["asfalt", "parke", "karo", "kilit", "bazalt", "arnavut", "cimen", "toprak", "beton"]:
		p[a] = D.doku(a)
		p[a + "_n"] = D.doku(a + "_n")
	var av: Array = _json("cami.json").avlu # Kurtulus Camii'nin avlusu: koyu bazalt karolar
	p["avlu_yer"] = Vector4(av[0], av[1], av[2], av[3])
	p["avlu_yari"] = Vector2(av[4], av[5])
	malz.zemin = D.mat("zemin", p)
	malz.uzak_harita = uz
	malz.uzak_zemin = D.mat("uzak_zemin", {"harita": uz, "gurultu": gur, "toprak": D.doku("toprak"), "alan": Vector4(SX, SZ, BOY, BOY)})
	malz.cephe = D.mat("cephe", {"siva": D.doku("siva"), "siva_n": D.doku("siva_n"), "tas": D.doku("tas_duvar"), "tas_n": D.doku("tas_duvar_n"), "tugla": D.doku("tugla"), "tugla_n": D.doku("tugla_n"), "vitrin": D.dizi("vitrin"), "ic_resim": load("res://doku/dukkan.png"), "vit_no": PackedInt32Array(JSON.parse_string(FileAccess.get_file_as_string("res://doku/tabela.json"))), "gurultu": gur})
	var tsr := Image.create_from_data(8, 128, false, Image.FORMAT_RGBAF, FileAccess.get_file_as_bytes("res://veri/tasar.bin"))
	malz.ozel = D.mat("ozel", {"tasar": ImageTexture.create_from_image(tsr), "ic_resim": load("res://doku/dukkan.png"), "siva": D.doku("siva"), "siva_n": D.doku("siva_n"), "tugla": D.doku("tugla"), "tugla_n": D.doku("tugla_n"), "gurultu": gur})
	malz.tabela = D.mat("tabela", {"tabela": D.doku("tabela"), "tabela2": D.doku("tabela2"), "tabela3": D.doku("tabela3"), "tabela4": D.doku("tabela4"), "gurultu": gur})
	malz.cati = D.mat("cati", {"beton": D.doku("beton"), "beton_n": D.doku("beton_n"), "kiremit": D.doku("kiremit"), "kiremit_n": D.doku("kiremit_n"), "gurultu": gur})
	malz.serit = D.mat("serit", {"gurultu": gur, "yer": D.doku("yer")})
	malz.su = D.mat("su", {"gurultu": gur, "harita": har_dizi})
	malz.kutu = D.mat("uzak_bina")
	malz.esya = D.mat("esya")
	malz.hale = D.mat("hale")
	malz.bez = D.mat("bez")
	malz.tasli = D.mat("tasli", {"tas": D.doku("tas_duvar"), "tas_n": D.doku("tas_duvar_n"), "gurultu": gur})
	malz.uzak_tasli = malz.tasli.duplicate()
	malz.uzak_tasli.set_shader_parameter("uzak", true)
	malz.uzak_esya = D.mat("esya", {"uzak": true})


func _zemin_sira() -> void: # butun parcalarda ayni olan ucgen siralari
	var t := PackedInt32Array()
	for z in 96:
		for x in 96:
			var a := z * 97 + x
			t.append_array([a, a + 1, a + 97, a + 1, a + 98, a + 97])
	var m := 97 * 97
	for e in 96:
		var u := [e, e * 97 + 96, 96 * 97 + 96 - e, (96 - e) * 97]
		var w := [e + 1, e * 97 + 193, 96 * 97 + 95 - e, (95 - e) * 97]
		for k in 4:
			var a: int = m + e * 4 + k
			t.append_array([u[k], a, w[k], w[k], a, a + 4])
	_zemin_ix = t
	t = PackedInt32Array()
	t.resize(40000 * 6)
	for q in 40000:
		var a := q * 4
		var i := q * 6
		t[i] = a
		t[i + 1] = a + 1
		t[i + 2] = a + 2
		t[i + 3] = a
		t[i + 4] = a + 2
		t[i + 5] = a + 3
	_dort_ix = t


func _uzak_arazi() -> void:
	var f := FileAccess.open(V + "arazi.bin", FileAccess.READ)
	for e: Array in _json("arazi.json"):
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var n := int(e[1])
		f.seek(int(e[0]))
		a[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = f.get_buffer(n * 8).to_vector2_array()
		a[Mesh.ARRAY_INDEX] = f.get_buffer(int(e[2]) * 4).to_int32_array()
		_dur_ag(a, malz.uzak_zemin, true)
	var b := _oku("su.bin")
	var s := b.slice(0, 8).to_int32_array()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = b.slice(8, 8 + s[0] * 12).to_vector3_array()
	var nr := PackedVector3Array()
	nr.resize(s[0])
	nr.fill(Vector3.UP)
	a[Mesh.ARRAY_NORMAL] = nr
	a[Mesh.ARRAY_INDEX] = b.slice(8 + s[0] * 12).to_int32_array()
	_dur_ag(a, malz.su, false)


func _dur_ag(a: Array, m: Material, golge: bool) -> void:
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	me.surface_set_material(0, m)
	var o := MeshInstance3D.new()
	o.mesh = me
	if not golge:
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)


func _sokak_bilgisi() -> void:
	var b := _oku("yollar.bin")
	var s := b.slice(0, 16).to_int32_array() # parca, sokak, liste, izgara
	var o := 16
	yol_s = b.slice(o, o + s[0] * 16).to_float32_array()
	o += s[0] * 16
	yol_sy = b.slice(o, o + s[0] * 4).to_int32_array()
	o += s[0] * 4
	yol_bl = b.slice(o, o + s[1] * 12).to_float32_array()
	o += s[1] * 12
	yol_b = b.slice(o, o + (YN * YN + 1) * 4).to_int32_array()
	o += (YN * YN + 1) * 4
	yol_l = b.slice(o, o + s[2] * 4).to_int32_array()
	adlar = _json("adlar.json")
	var y: Dictionary = _json("yerler.json")
	mahalle = y.mahalle
	yerler = y.yer


func _turler() -> void:
	_kasis_oku()
	var M := Modeller
	var es: Material = malz.esya
	# tur: [[ag, baslangic, bitis, golge, kare], ...]  kare: 0 160 m, 80 daha kucuk, 480 parcanin tamami
	var T := {
		"tabela": [[M.tabela(malz.tabela), 0.0, 560.0, true, 0.0]], "dikey": [[M.dikey(malz.tabela), 0.0, 420.0, true, 0.0]], "camasir": [[M.camasir(malz.bez), 0.0, 240.0, false, 0.0]], "tente": [[M.tente(malz.bez), 0.0, 420.0, true, 0.0]],
		"merdiven": [[M.merdiven(es), 0.0, 1500.0, true, 0.0]], "lamba": [[M.lamba(es), 0.0, 420.0, true, 0.0], [M.hale(malz.hale, [Vector3(0, 7.93, 1.86)]), 0.0, 420.0, false, 0.0]],
		"kubbe": [[M.kubbe(malz.tasli), 0.0, 0.0, true, 480.0]], "minare": [[M.minare(malz.tasli), 0.0, 0.0, true, 480.0]],
	}
	# Ayrinti secimi ornek basina golgelendiricide yapilir; karelerin araliklari onu kapsar
	var uz := func(ad: String, p: Dictionary, a: float, b: float) -> Material:
		var q := M.mat(ad, p)
		q.set_shader_parameter("menzil", Vector2(a, b))
		return q
	var bp := {"siva": M.doku("siva"), "gurultu": M.doku("gurultu")}
	T["balkon"] = [[M.balkon(uz.call("balkon", bp, -1.0, 65.0), 0), 0.0, 185.0, false, 0.0], [M.balkon(uz.call("balkon", bp, 65.0, 1e9), 1), 0.0, 620.0, true, 0.0]]
	var hp := {"siva": M.doku("siva"), "tas": M.doku("tas_duvar"), "gurultu": M.doku("gurultu")}
	T["bahce"] = [[M.bahce(uz.call("bahce", hp, -1.0, 46.0), 0), 0.0, 106.0, false, 80.0], [M.bahce(uz.call("bahce", hp, 46.0, 1e9), 1), 0.0, 420.0, false, 0.0], [M.bahce(uz.call("bahce", hp, -1.0, 85.0), 1), 0.0, 145.0, 3, 80.0]]
	T["cduvar"] = [[M.cduvar(uz.call("bahce", hp, -1.0, 1e9)), 0.0, 480.0, false, 0.0], [M.cduvar(uz.call("bahce", hp, -1.0, 120.0)), 0.0, 180.0, 3, 80.0]]
	T["direk"] = [[M.direk(uz.call("esya", {}, -1.0, 55.0), 0), 0.0, 115.0, false, 80.0], [M.direk(uz.call("esya", {}, 55.0, 1e9), 1), 0.0, 420.0, true, 0.0], [M.hale(malz.hale, [Vector3(0, 7.71, 1.56)]), 0.0, 420.0, false, 0.0]]
	T["cop"] = [[M.cop(uz.call("esya", {}, -1.0, 45.0), 0), 0.0, 105.0, false, 80.0], [M.cop(uz.call("esya", {}, 45.0, 1e9), 1), 0.0, 320.0, true, 0.0]]
	T["baba"] = [[M.baba(uz.call("esya", {}, -1.0, 32.0), 0), 0.0, 92.0, false, 80.0], [M.baba(uz.call("esya", {}, 32.0, 1e9), 1), 0.0, 180.0, true, 80.0]]
	T["klima"] = [[M.klima(uz.call("esya", {}, -1.0, 48.0), 0), 0.0, 108.0, false, 80.0], [M.klima(uz.call("esya", {}, 48.0, 1e9), 1), 0.0, 230.0, false, 0.0]]
	T["canak"] = [[M.canak(uz.call("esya", {}, -1.0, 60.0), 0), 0.0, 120.0, false, 80.0], [M.canak(uz.call("esya", {}, 60.0, 1e9), 1), 0.0, 330.0, false, 0.0]]
	T["saksi"] = [[M.saksi(uz.call("esya", {}, -1.0, 42.0), 0), 0.0, 102.0, false, 80.0], [M.saksi(uz.call("esya", {}, 42.0, 1e9), 1), 0.0, 190.0, false, 0.0]]
	var ag := M.mat("arac_golge")
	for i in Araba.TIP.size():
		T["araba%d" % i] = [[Araba.model(i, Araba.malzeme(i, -1.0, 40.0), 0), 0.0, 100.0, false, 80.0], [Araba.model(i, Araba.malzeme(i, 40.0), 1), 0.0, 380.0, false, 0.0], [Araba.golge(i, ag), 0.0, 170.0, false, 80.0],
			[Araba.model(i, Araba.malzeme(i, -1.0, 45.0), 1), 0.0, 105.0, 3, 80.0], [Araba.kaba(i, Araba.malzeme(i, 45.0, 1e9, true)), 0.0, 380.0, 3, 0.0]] # son ikisi yalniz golge
	T["isik"] = [[Isik.model(uz.call("isik", {}, -1.0, 48.0), 0), 0.0, 108.0, false, 80.0], [Isik.model(uz.call("isik", {}, 48.0, 1e9), 1), 0.0, 440.0, true, 0.0]]
	T["gunes"] = [[M.gunes(uz.call("esya", {}, -1.0, 110.0), 0), 0.0, 240.0, false, 0.0], [M.gunes(uz.call("esya", {}, 110.0, 1e9), 1), 0.0, 900.0, true, 0.0]]
	var yp := {"yaprak": M.doku("yaprak"), "yaprak_n": M.doku("yaprak_n"), "kabuk": M.doku("kabuk"), "kabuk_n": M.doku("kabuk_n")}
	for i in 6:
		var L := []
		for l in 3:
			var a: float = [-1.0, 58.0, 200.0][l]
			var b: float = [58.0, 200.0, 1e9][l]
			L.append([Agac.model(i, l, uz.call("yaprak", yp, a, b)), 0.0, [118.0, 315.0, 0.0][l], false, [80.0, 0.0, 480.0][l]])
		# golgeyi ayri ve sade modeller duserir: yakinda orta, uzakta en sade agac
		L.append([Agac.model(i, 1, uz.call("yaprak", yp, -1.0, 64.0)), 0.0, 124.0, 3, 80.0])
		L.append([Agac.model(i, 2, uz.call("yaprak", yp, 64.0, 240.0)), 0.0, 370.0, 3, 0.0])
		agaclar[i] = L
		T["agac%d" % i] = L
	T["calilik"] = [[Agac.calilik(0, uz.call("yaprak", yp, -1.0, 32.0)), 0.0, 92.0, false, 80.0], [Agac.calilik(1, uz.call("yaprak", yp, 32.0, 105.0)), 0.0, 165.0, false, 80.0], [Agac.calilik(2, uz.call("yaprak", yp, 105.0, 1e9)), 0.0, 250.0, false, 0.0], [Agac.calilik(1, uz.call("yaprak", yp, -1.0, 55.0)), 0.0, 115.0, 3, 80.0]]
	# park ve saha esyalari: [ad, yakin modelin bittigi yer, gorunme uzakligi]
	for q: Array in [["bank", 34.0, 210.0], ["plamba", 46.0, 400.0], ["copk", 30.0, 130.0], ["kamelya", 60.0, 420.0], ["oyun", 60.0, 420.0], ["salincak", 48.0, 300.0], ["fitnes", 44.0, 200.0], ["palmiye", 58.0, 640.0], ["cicek", 34.0, 260.0],
			["cali", 34.0, 260.0], ["kale", 46.0, 330.0], ["pota", 46.0, 300.0], ["telcit", 30.0, 230.0], ["masa", 40.0, 180.0], ["parktas", 60.0, 380.0], ["superagac", 60.0, 640.0], ["top", 30.0, 220.0], ["sarmasik", 40.0, 300.0]]:
		var y1: float = q[1]
		T[q[0]] = [[ParkEsya.model(q[0], uz.call("esya", {}, -1.0, y1), 0), 0.0, y1 + 60.0, false, 80.0], [ParkEsya.model(q[0], uz.call("esya", {}, y1, 1e9), 1), 0.0, q[2], true, 0.0]]
	# dukkan onu esyalari (esnaf.gd): kafe masasi, semsiye, manav tezgahi, para makinesi, eczane isareti...
	for q: Array in [["kmasa", 26.0, 150.0], ["semsiye", 40.0, 340.0], ["tabure", 24.0, 120.0], ["manavt", 24.0, 160.0], ["askilik", 26.0, 140.0], ["apano", 22.0, 110.0], ["atm", 1e9, 150.0], ["eczane", 1e9, 260.0], ["dolapb", 24.0, 150.0], ["golgelik", 34.0, 380.0], ["takisik", 60.0, 460.0], ["asma", 26.0, 170.0], ["tezgah", 24.0, 140.0]]:
		var y1: float = q[1]
		if y1 > 1e8:
			T[q[0]] = [[Esnaf.model(q[0], uz.call("esya", {}, -1.0, 1e9), 0), 0.0, q[2], true, 0.0]]
		else:
			T[q[0]] = [[Esnaf.model(q[0], uz.call("esya", {}, -1.0, y1), 0), 0.0, y1 + 60.0, false, 80.0], [Esnaf.model(q[0], uz.call("esya", {}, y1, 1e9), 1), 0.0, q[2], true, 0.0]]
	T["plamba"].append([M.hale(malz.hale, [Vector3(0, 3.98, 0)]), 0.0, 400.0, false, 0.0])
	# yol esyalari (yol_esya.gd): korkuluk, levhalar, duraklar, kasis, GaziBis
	var YE := preload("res://yol_esya.gd")
	for q: Array in [["otokor", 55.0, 460.0], ["otlevha", 80.0, 900.0], ["tlevha", 34.0, 190.0], ["sdirek", 34.0, 170.0], ["durak", 52.0, 420.0], ["dlevha", 36.0, 210.0], ["kasis", 30.0, 170.0], ["gbdok", 30.0, 200.0], ["gbbis", 30.0, 220.0], ["btamir", 36.0, 200.0], ["edskam", 50.0, 380.0]]:
		var y1: float = q[1]
		T[q[0]] = [[YE.model(q[0], uz.call("esya", {}, -1.0, y1), 0), 0.0, y1 + 60.0, false, 80.0], [YE.model(q[0], uz.call("esya", {}, y1, 1e9), 1), 0.0, q[2], q[0] != "kasis", 0.0]]
	T["tlevha"].append([YE.sac(M.mat("levha", {"levha": M.doku("levha")})), 0.0, 260.0, false, 0.0])
	T["slevha"] = [[YE.model("slevha", es), 0.0, 150.0, false, 80.0]]
	T["gbkule"] = [[YE.model("gbkule", es), 0.0, 220.0, true, 0.0]]
	T["durak"].append([YE.durak_cam(M.mat("tram_camlik", {"bitis": 150.0, "kip": 0})), 0.0, 210.0, false, 80.0])
	for ad: String in _json("tur.json"):
		turler.append(T.get(ad, []))
	tur_ad = T


var _uzak_min: Array[MultiMeshInstance3D] = []


## En yakin uzak minare 1 km otede: golgesi ancak yuksekten bakinca gorunur
func uzak_golge(v: bool) -> void:
	for o in _uzak_min:
		var g := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if v else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if o.cast_shadow != g:
			o.cast_shadow = g


var _uzak_ag := [] # [MultiMesh, agac sayisi, kumenin ortasi, yari boyu]
var _uzak_no := 0


## Uc kilometre otede bir agac tek piksele iner: uzak kumelerin agaci seyreltilir (sirasi karisik yazildi). Her cagrida iki kume
func uzak_sik(kam: Vector3) -> void:
	for q in mini(2, _uzak_ag.size()):
		_uzak_no = (_uzak_no + 1) % _uzak_ag.size()
		var e: Array = _uzak_ag[_uzak_no]
		var d := maxf(kam.distance_to(e[2]) - float(e[3]) * .5, 1.0)
		var n := ceili(int(e[1]) * clampf(2600.0 * 2600.0 / (d * d), .25, 1.0))
		var m: MultiMesh = e[0]
		if absi(m.visible_instance_count - n) > int(e[1]) / 40 or (n == int(e[1])) != (m.visible_instance_count == n):
			m.visible_instance_count = n


func _uzak() -> void: # butun sehrin sade kopyasi; ayrintisi yuklenen parcada golgelendirici gizler
	var M := Modeller
	var kutu := Yapi.new()
	for f: Array in [[Vector3.BACK, Vector3.UP], [Vector3.RIGHT, Vector3.UP], [Vector3.UP, Vector3.FORWARD]]: # oteki iki yani golgelendirici cevirir
		var N: Vector3 = f[0]
		var U: Vector3 = f[1]
		var R := U.cross(N)
		var m := Vector3(0, .5, 0) + N * .5
		kutu.levha(m + (U - R) * .5, m + (U + R) * .5, m + (R - U) * .5, m - (U + R) * .5, Color.WHITE)
	var T := {"kutu": [kutu.ag(malz.kutu), 0.0, true], "uzak_agac": [M.uzak_agac(malz.uzak_esya), 5200.0, false], "uzak_kubbe": [M.kubbe(malz.uzak_tasli, true), 0.0, false], "uzak_minare": [M.minare(malz.uzak_tasli, true), 0.0, false]}
	var f := FileAccess.open(V + "uzak.bin", FileAccess.READ)
	for e: Array in _json("uzak.json"):
		var q: Array = T[e[0]]
		f.seek(int(e[3]))
		var o := _mm(q[0], f.get_buffer(int(e[2]) * 64).to_float32_array(), q[1], q[2])
		o.set_meta("tur", e[0])
		if e[0] == "uzak_minare":
			_uzak_min.append(o)
		elif e[0] == "uzak_agac":
			var k := o.multimesh.get_aabb()
			_uzak_ag.append([o.multimesh, int(e[2]), k.get_center(), k.size.length() * .5])
