class_name Yaya
extends Node3D
## Yayalar. Kaldirim aginda gezer (araclar/13_yaya.mjs -> veri/yaya.bin): koseyi doner, isikta ya da aralik bulunca karsiya gecer, birbirine ve bisiklete yol verir.
## Hesap Trafik ile ayni is parcaciginda, onun hemen ardindan yapilir; ana dongu yalniz biten tamponlari gosterir.

const SX := -13200.0
const SZ := -12300.0
const BF := 10 # bag: L h pay kent kose payi(a sol, a sag, b sol, b sag) gecit yeri(a, b)
const BI := 12 # bag: a b ilk bayrak kose(a sol, a sag, b sol, b sag) gecit evresi(a, b) refuj esi(a, b)
const NT := 12 # 0-10 sokaktakiler, 11 usta (yalniz carsida)
const YARICAP := 165.0
var LODU := [4.6, 13.0, 36.0]
var LODS := [3.8, 8.5, 22.0] # carsidaki sabit kisiler: cogu masa ve tezgah arkasinda, sayilari cok
var _sik := 1.0 # kalabalikta ayrinti basamaklari yaklasir
var _sik_say := 0
var golge_uz := Vector2(9.0, 46.0)
# yuruyus klibi -> rahat hiz (m/sn, 1.0 boyda)
const HIZ := {"yuru_e": 1.32, "yuru_k": 1.17, "yuru_y": .80, "yuru_tel": 1.12, "yuru_bak": .92, "yuru_h": 1.66}


const RAY := -9 # gecit turu: tramvay rayi


class Kisi:
	var tip := 0
	var toh := 0.0
	var boy := 1.0
	var hiz := 1.3
	var v := 0.0
	var s := 0.0
	var X := PackedFloat32Array() # izledigi yol
	var Z := PackedFloat32Array()
	var S := PackedFloat32Array()
	var G := PackedFloat32Array() # yanda bos yer, gidisin sagina arti
	var T := PackedByteArray() # 1 karsiya geciyor, 2 kaldirimsiz sokakta yolun kenarinda
	var k := 0
	var e := 0 # planlanan yolun ucu: bag, kaldirim, yon, yer
	var yan := 0
	var yon := 1
	var sk := 0.0
	var gec := [] # [baslangic, son, evre, boy, orta x, orta z]
	var yo0 := 0.0 # kaldirimin eninde yeri 0..1
	var yo := 0.0
	var kac := 0.0
	var x := 0.0
	var z := 0.0
	var y := 0.0
	var ux := 0.0
	var uz := 1.0
	var vx := 0.0
	var vz := 0.0
	var ix := 0.0 # itilme
	var iz := 0.0
	var ev := 0.0
	var ed := 0.0
	var dur := 0.0
	var ky := 0
	var kd := 0
	var cev := 1.4
	var cds := 5.0
	var uzak := 0.0
	var ayakta := false
	var bekle := 0.0
	var sikis := 0.0 # onunde duran ya da agir giden bisiklet: yan doner, dar kapida siyrilir gecer
	var onder: Kisi = null
	var grup: Array[Kisi] = []
	var gx := 0.0
	var gs := 0.0
	var sira := 0.0 # 1: oncunun ardinda yurur
	var yol := false
	var dar := false
	var tak := 0.0 # onunde duran arac: bekleme
	var dolan := 0.0 # aracin cevresinden dolanmak icin yana kayma
	var dyon := 1.0
	var o0 := 0.0 # dolanmasa olacagi yan
	var tx := 0.0 # yuruyus cizgisinin yonu
	var tz := 1.0
	var sem := false # yaninda semsiye var
	var kis := false # kislik giyinmis: uzun kol, atki, bere
	var otur := false # carsida oturan
	var sa := 0.0 # semsiyenin acikligi
	var mola := 0.0 # semsiyeyi acmak icin durdu
	var ky0 := 0 # semsiyesiz hareketleri
	var kd0 := 0
	var cev0 := 1.4
	var esya := 0 # carsidaki sabit kisi: elindeki 1 cekic, 2 cay bardagi
	var ac := 0.0 # dukkanin acilis ve kapanis saati
	var kap := 24.0
	var ort := false # ustu kapali
	var ort_t := 0.0
	var gor := false
	var acikta := true # kameranin durdugu yerden gorulebilir (duvar arkasinda degil)
	# --- tramvay yolcusu (tram_yolcu.gd)
	var bit := false # yolu bir yerde biter: ucunda durur, uzatilmaz
	var per: Variant = null # bulundugu peron; araçta oturuyorsa [parca, yer, yon, esik]
	var ic := false # aracin icinde
	var hal := 0
	var gt := 0.0
	var wr := -1 # bekledigi hat
	var yn := -1.0 # ada peronda hangi kenar
	var bnk := -1 # oturdugu bank
	var hx := 0.0 # varacagi yer ve orada bakacagi yon
	var hz := 0.0
	var hux := 0.0
	var huz := 1.0
	var kx := 0.0 # binecegi kapi
	var kz := 0.0
	var ty := -1e9 # aracin tabani
	var cs := 0.0 # yolunda kaldirima vardigi yer
	var ziy := -1
	var pi := 0 # perondaki dilimi (arama icin)
	var tram: TramYuru.Tram = null
	var sav := 0.0 # bisiklete yol verirken cekildigi yer
	var sav_t := 0.0
	var iste := false # isiksiz gecitte bekliyor: surucu yol verebilir


var P: PackedFloat32Array
var bas: PackedInt32Array
var bf: PackedFloat32Array
var bi: PackedInt32Array
var yb: PackedInt32Array
var yn: PackedByteArray
var ge: PackedByteArray
var yg: PackedByteArray
var ib: PackedInt32Array
var il: PackedInt32Array
var izn := 0
var izb := 120.0
var dug: PackedFloat32Array

var tr: Trafik
var acik := false
var kisiler: Array[Kisi] = [] # yalniz onderler ve ayaktakiler
var yolda: Array[Kisi] = [] # tasit yolundakiler (araclar yavaslar)
var yakin := PackedFloat32Array() # bisikletin carpismasi icin: x z y yaricap vx vz
var carpan := [] # [x, z, itme x, itme z]
var _carpan_ana := [] # ana dongude birikir, is bitince aktarilir
var g_azami := 150
var g_yog := 1.0
var g_saat := 12.0
var g_yagis := 0.0 # yagmur siddeti: semsiyeler acilir
var _yag_sure := 0.0 # yagmur basladigindan (dindiginden) beri gecen sure
var _yag := false
var _sem_mm := [] # semsiyeler: 4 basamak ve golge
var _sem_tam := []
var _sem_l := []
var _sem_n := PackedInt32Array([0, 0, 0, 0, 0])
var sabit: Array[Kisi] = [] # carsi ve hanlardakiler: calisan ustalar, saticilar, bakanlar, oturanlar (veri/han_kisi.json)
var vurus := [] # bu karede inen cekicler: [yer, tohum] (ses.gd okur ve bosaltir)
var _vurus_yeni := []
var _sab: Array[Kisi] = [] # yakindakiler
var sabit_acik := true # olcum icin kapatilir
var goz_yer := -1 # Han.goz_yeri; -1: gorunurluk bilinmiyor
var _goz_eski := -2
var _sab_yer := Vector2(1e9, 1e9)
var _el_mm := [] # cekic, bardak
var _el_tam := []
var g_serin := 0.0 # 0 sicak, 1 soguk: mont ve ceket artar
var g_kar := 0.0 # kar ortusu: acikta oturulmaz
var sure_us := 0
var sayi := 0
var bilgi := {}
var _rs := RandomNumberGenerator.new()
var _mm := [] # tur -> [4 basamak, yakin golge, uzak golge]
var _tam := []
var _kok := Vector3.ZERO
var _kok_yeni := Vector3.ZERO
var _yakin_yeni := PackedFloat32Array()
var _hucre := {}
var _bag := PackedInt32Array()
var _agr := PackedFloat32Array()
var _toplam := 0.0
var _bm := Vector2(1e9, 1e9)
var _son := Vector2(1e9, 1e9)
var _ilk := 5
var _rc := YARICAP # kisilerin dagildigi cevre
var _kare := 0
var _px := 0.0
var _pz := 0.0
var _pg := 0.0
var _pt := 0
var _cx := 0.0
var _cz := 0.0
var _nx := 0.0
var _nz := 0.0


func yukle(t: Trafik) -> bool:
	tr = t
	_rs.seed = 2727
	var f := FileAccess.open("res://veri/yaya.bin", FileAccess.READ)
	if f == null or not Insan.yukle():
		push_error("Eksik veri: yaya.bin")
		return false
	var n := f.get_32()
	var J: Dictionary = JSON.parse_string(f.get_buffer(n).get_string_from_utf8())
	var o := 4 + n
	var al := func(ad: String) -> PackedByteArray:
		var q: Array = J.par[ad]
		f.seek(o + int(q[0]))
		return f.get_buffer(int(q[1])).decompress(int(q[2]), FileAccess.COMPRESSION_ZSTD)
	P = (al.call("nok") as PackedByteArray).to_float32_array()
	bas = (al.call("bas") as PackedByteArray).to_int32_array()
	bf = (al.call("bag_f") as PackedByteArray).to_float32_array()
	bi = (al.call("bag_i") as PackedByteArray).to_int32_array()
	dug = (al.call("dug") as PackedByteArray).to_float32_array()
	yb = (al.call("yan_b") as PackedByteArray).to_int32_array()
	yn = al.call("yan")
	ge = al.call("gen")
	yg = al.call("yog")
	ib = (al.call("iz_b") as PackedByteArray).to_int32_array()
	il = (al.call("iz_l") as PackedByteArray).to_int32_array()
	izn = int(J.izgara)
	izb = float(J.izgara_boy)
	acik = true
	_sabit_al()
	return true


## Carsidaki sabit kisiler: [x, y, z, yon x, yon z, hareket, tur, elindeki, acilis, kapanis, ustu kapali]
func _sabit_al() -> void:
	if not FileAccess.file_exists("res://veri/han_kisi.json"):
		return
	var no := 0
	for q: Array in JSON.parse_string(FileAccess.get_file_as_string("res://veri/han_kisi.json")):
		var k := Kisi.new()
		no += 1
		k.toh = fposmod(no * .61803, 1.0)
		k.tip = int(q[6])
		k.boy = lerpf(.96, 1.035, fposmod(k.toh * 17.0, 1.0)) * (.94 if k.tip >= 5 and k.tip <= 8 else 1.0)
		k.x = q[0]
		k.y = q[1]
		k.z = q[2]
		k.ux = q[3]
		k.uz = q[4]
		k.ayakta = true
		k.dur = 1.0
		k.kd = Insan.klip[q[5]][0]
		k.kd0 = k.kd
		k.ed = fposmod(k.toh * 7.0, 1.0)
		k.cds = float(Insan.klip[q[5]][3]) * lerpf(.86, 1.22, fposmod(k.toh * 29.0, 1.0))
		k.esya = int(q[7])
		k.ac = q[8]
		k.kap = q[9]
		k.ort = q[10]
		k.otur = str(q[5]).begins_with("otur")
		sabit.append(k)


func kur(t: Trafik) -> bool:
	if not yukle(t):
		return false
	var ince := Insan.malzeme()
	var kaba := Insan.malzeme({"kaba": true})
	for i in NT:
		var l := []
		for q in 6: # dort ayrinti basamagi, iki golge (yakin, uzak)
			var m := MultiMesh.new()
			m.transform_format = MultiMesh.TRANSFORM_3D
			m.use_custom_data = true
			m.mesh = Insan.model(Insan.TUR[i if i < 11 else 13], q if q < 4 else q - 2)
			m.instance_count = 0
			m.custom_aabb = AABB(Vector3(-450, -200, -450), Vector3(900, 500, 900))
			var o := MultiMeshInstance3D.new()
			o.multimesh = m
			o.material_override = ince if q < 2 else kaba
			o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if q >= 4 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			o.visible = false
			add_child(o)
			l.append(o)
		_mm.append(l)
		_tam.append([PackedFloat32Array(), 0, PackedFloat32Array(), 0, PackedFloat32Array(), 0, PackedFloat32Array(), 0, PackedFloat32Array(), 0, PackedFloat32Array(), 0])
	for q in 5: # semsiye: dort basamak ve golge
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_custom_data = true
		m.mesh = Insan.model("semsiye", mini(q, 3) if q < 4 else 2)
		m.instance_count = 0
		m.custom_aabb = AABB(Vector3(-450, -200, -450), Vector3(900, 500, 900))
		var o := MultiMeshInstance3D.new()
		o.multimesh = m
		o.material_override = ince if q < 2 else kaba
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if q == 4 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.visible = false
		add_child(o)
		_sem_mm.append(o)
	_sem_tam = [PackedFloat32Array(), 0, PackedFloat32Array(), 0, PackedFloat32Array(), 0, PackedFloat32Array(), 0, PackedFloat32Array(), 0]
	for ad: String in ["cekic", "bardak"]:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_custom_data = true
		m.mesh = Insan.model(ad, 0)
		m.custom_aabb = AABB(Vector3(-450, -200, -450), Vector3(900, 500, 900))
		var o := MultiMeshInstance3D.new()
		o.multimesh = m
		o.material_override = ince
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.visible = false
		add_child(o)
		_el_mm.append(o)
	_el_tam = [PackedFloat32Array(), 0, PackedFloat32Array(), 0]
	return true


func goster() -> void: # ana dongude, is bittikten sonra
	_kok = _kok_yeni
	position = _kok
	yakin = _yakin_yeni
	carpan.append_array(_carpan_ana)
	_carpan_ana.clear()
	if vurus.size() > 40: # ses kapaliyken birikmesin
		vurus.clear()
	vurus.append_array(_vurus_yeni)
	_vurus_yeni = []
	for t in NT + 2:
		var q: Array = _tam[t] if t < NT else (_sem_tam if t == NT else _el_tam)
		for k in (6 if t < NT else (5 if t == NT else 2)):
			var i: MultiMeshInstance3D = _mm[t][k] if t < NT else (_sem_mm[k] if t == NT else _el_mm[k])
			var n: int = q[k * 2 + 1]
			i.visible = n > 0
			if n == 0:
				continue
			var b: PackedFloat32Array = q[k * 2]
			var m := i.multimesh
			var kap := int(b.size() / 16.0)
			if m.instance_count != kap:
				m.visible_instance_count = -1
				m.instance_count = kap
			m.buffer = b
			m.visible_instance_count = n


## Bisikletin carpismasi: [yeni yer, normal, kisinin hizi]
func it(p: Vector2, r: float, y0: float) -> Array:
	var nr := Vector2.ZERO
	var hz := Vector2.ZERO
	for i in range(0, yakin.size(), 6):
		var d := Vector2(p.x - yakin[i], p.y - yakin[i + 1])
		var m := r + yakin[i + 3]
		if absf(d.x) > m or absf(d.y) > m or absf(yakin[i + 2] - y0) > 1.8:
			continue
		var L := d.length()
		if L >= m or L < .001:
			continue
		d /= L
		p += d * (m - L)
		nr += d
		hz = Vector2(yakin[i + 4], yakin[i + 5])
		_carpan_ana.append([yakin[i], yakin[i + 1], -d.x, -d.y])
	return [p, nr, hz]


# ------------------------------------------------------------ bundan sonrasi is parcaciginda calisir
func _nok(e: int, s: float) -> void: # bagin orta cizgisi -> _cx, _cz
	var a := bas[e]
	var b := bas[e + 1] - 2
	while a < b: # s'yi iceren parca
		var m := (a + b + 1) >> 1
		if P[m * 3 + 2] <= s:
			a = m
		else:
			b = m - 1
	var q := a * 3
	var t := clampf((s - P[q + 2]) / maxf(P[q + 5] - P[q + 2], .00001), 0.0, 1.0)
	_cx = P[q] + (P[q + 3] - P[q]) * t
	_cz = P[q + 1] + (P[q + 4] - P[q + 1]) * t


func _nokta(e: int, y: int, s: float) -> void: # kaldirimdaki yurume cizgisi -> _px, _pz, _pg; _nx, _nz: yolun sagi
	var L := bf[e * BF]
	s = clampf(s, 0.0, L)
	_nok(e, maxf(s - 2.0, 0.0))
	var ax := _cx
	var az := _cz
	_nok(e, minf(s + 2.0, L))
	var dx := _cx - ax
	var dz := _cz - az
	var g := maxf(sqrt(dx * dx + dz * dz), .0001)
	_nx = -dz / g
	_nz = dx / g
	_nok(e, s)
	var i := yb[e]
	var n := yb[e + 1] - i - 1
	var f := minf(s * .5, n)
	var k := mini(int(f), maxi(n - 1, 0))
	f -= k
	k = (i + k) * 2 + y
	var o := lerpf(yn[k], yn[k + 2], f) * (.1 if y == 1 else -.1)
	_px = _cx + _nx * o
	_pz = _cz + _nz * o
	_pg = minf(ge[k], ge[k + 2]) * (.3 if y == 1 else -.3)


func _ek(k: Kisi, x: float, z: float, g: float, t: int) -> void:
	var n := k.X.size()
	var s := 0.0
	if n > 0:
		var dx := x - k.X[n - 1]
		var dz := z - k.Z[n - 1]
		var L := sqrt(dx * dx + dz * dz)
		if L < .22:
			return
		s = k.S[n - 1] + L
		if tr.tram:
			var q := tr.tram.kes(k.X[n - 1], k.Z[n - 1], 1e9, x, z, 1e9)
			for c in range(0, q.size(), 4):
				_ray_gec(k, k.S[n - 1] + L * q[c], q[c + 1], q[c + 2], minf(1.85 / maxf(q[c + 3], .3), 4.0), lerpf(k.X[n - 1], x, q[c]), lerpf(k.Z[n - 1], z, q[c]))
	k.X.append(x)
	k.Z.append(z)
	k.S.append(s)
	k.G.append(g)
	k.T.append(t)


## Tramvay rayi: gecmeden once iki yone bakilir. Yan yana iki ray tek gecis sayilir
func _ray_gec(k: Kisi, s: float, p: float, t: float, pay: float, x: float, z: float) -> void:
	if not k.gec.is_empty():
		var q: Array = k.gec[-1]
		if int(q[2]) == RAY and s - pay - float(q[1]) < 1.4:
			q[1] = s + pay
			q[3] = float(q[1]) - float(q[0])
			var R: PackedFloat32Array = q[6]
			R.append_array([s, p, t])
			q[6] = R
			return
	k.gec.append([s - pay, s + pay, RAY, pay * 2.0, x, z, PackedFloat32Array([s, p, t])])


func _kenar(k: Kisi, e: int, y: int, s0: float, s1: float) -> void:
	var n := maxi(1, ceili(absf(s1 - s0) / 1.7))
	var g := 1.0 if s1 >= s0 else -1.0
	var h := bf[e * BF + 1] - .1 if bi[e * BI + 3] & 1 else 0.0
	for i in n + 1:
		_nokta(e, y, lerpf(s0, s1, float(i) / n))
		_ek(k, _px, _pz, _pg * g, 2 if absf(_px - _cx) < h and absf(_pz - _cz) < h and Vector2(_px - _cx, _pz - _cz).length() < h else 0)


func _acik(e: int, y: int) -> bool: # bu kaldirimda yurunur mu
	return not (bi[e * BI + 3] & (8 if y else 4))


func _yonu(e: int, u: int) -> Vector2: # bagin ucundan ice dogru
	var L := bf[e * BF]
	var d := minf(7.0, L * .7)
	_nok(e, L if u else 0.0)
	var x := _cx
	var z := _cz
	_nok(e, L - d if u else d)
	return Vector2(_cx - x, _cz - z).normalized()


## e yolunu y kaldirimindan karsiya gec; donus: varilan [bag, kaldirim, yer, uc]
func _karsi(k: Kisi, e: int, y: int, u: int) -> Array:
	var gs := bf[e * BF + 8 + u]
	var s := bf[e * BF] - gs if u else gs
	var h := bf[e * BF + 1]
	var rf := bi[e * BI + 10 + u]
	_nokta(e, y, s)
	_ek(k, _px, _pz, 0.0, 0)
	var is_ := 1.0 if y else -1.0
	var o0 := Vector2(_px - _cx, _pz - _cz).length()
	var w0 := minf(o0, h + .40)
	var w1 := h + .40
	if rf < 0:
		var cx := _cx
		var cz := _cz
		_nokta(e, 1 - y, s)
		w1 = minf(Vector2(_px - cx, _pz - cz).length(), h + .40)
	_serit(k, e, s, _nx * is_, _nz * is_, w0, w1, bi[e * BI + 8 + u])
	if rf < 0:
		_nokta(e, 1 - y, s)
		_ek(k, _px, _pz, 0.0, 0)
		return [e, 1 - y, s, u]
	var e2 := rf >> 1
	var u2 := rf & 1
	var y2 := 1 if not _acik(e2, 0) else 0 # refujun karsi yani
	var g2 := bf[e2 * BF + 8 + u2]
	var s2 := bf[e2 * BF] - g2 if u2 else g2
	_nokta(e2, y2, s2)
	var is2 := 1.0 if y2 == 0 else -1.0
	var w3 := minf(Vector2(_px - _cx, _pz - _cz).length(), bf[e2 * BF + 1] + .40)
	_serit(k, e2, s2, _nx * is2, _nz * is2, bf[e2 * BF + 1] + .40, w3, bi[e2 * BI + 8 + u2])
	_nokta(e2, y2, s2)
	_ek(k, _px, _pz, 0.0, 0)
	return [e2, y2, s2, u2]


func _serit(k: Kisi, e: int, s: float, nx: float, nz: float, w0: float, w1: float, evre: int) -> void: # tasit yolunu gecen parca: n yonundeki kenardan karsiya
	_nok(e, s)
	var cx := _cx
	var cz := _cz
	_ek(k, cx + nx * w0, cz + nz * w0, 0.0, 0)
	var b := k.S[-1]
	if not (bi[e * BI + 3] & 1): # yaya yolu: bekleme yok
		_ek(k, cx - nx * w1, cz - nz * w1, 0.0, 0)
		return
	var n := maxi(2, ceili((w0 + w1) / 1.5))
	var n0 := k.gec.size()
	for i in range(1, n):
		var w := lerpf(w0, -w1, float(i) / n)
		_ek(k, cx + nx * w, cz + nz * w, 0.0, 1)
	_ek(k, cx - nx * w1, cz - nz * w1, 0.0, 0)
	var R := PackedFloat32Array() # yolun icindeki raylar: karar kaldirimda verilir
	while k.gec.size() > n0:
		R.append_array((k.gec.pop_back() as Array)[6])
	k.gec.append([b, k.S[-1], evre, w0 + w1, cx, cz, R])


func _kose(k: Kisi, e: int, u: int, y: int, e2: int, w: int, y2: int) -> void: # kaldirimdan komsu yolun kaldirimina
	var n := bi[e * BI + u] * 2
	var a := Vector2(k.X[-1] - dug[n], k.Z[-1] - dug[n + 1])
	var ke := bf[e2 * BF + 4 + w * 2 + y2]
	_nokta(e2, y2, bf[e2 * BF] - ke if w else ke)
	var b := Vector2(_px - dug[n], _pz - dug[n + 1])
	var p := Vector2(_px, _pz)
	var yol := bi[e * BI + 3] & (2048 << (u * 2 + y)) # arada tasit yolu var: bakip gecer
	var s0 := k.S[-1]
	var ax := k.X[-1]
	var az := k.Z[-1]
	var n0 := k.gec.size()
	if a.distance_to(b) > 1.8 and ke < .01: # distan donus: dugumun cevresinden dolan
		var o := a + b
		if o.length() > .3:
			o = o.normalized() * (a.length() + b.length()) * .5
			_ek(k, dug[n] + o.x, dug[n + 1] + o.y, 0.0, 1 if yol else 0)
	if yol:
		var x := k.X[-1]
		var z := k.Z[-1]
		var m := maxi(2, ceili(Vector2(x, z).distance_to(p) / 1.5))
		for i in range(1, m):
			_ek(k, lerpf(x, p.x, float(i) / m), lerpf(z, p.y, float(i) / m), 0.0, 1)
	_ek(k, p.x, p.y, 0.0, 0)
	if yol and k.S[-1] - s0 > 1.0:
		var R := PackedFloat32Array()
		while k.gec.size() > n0:
			R.append_array((k.gec.pop_back() as Array)[6])
		k.gec.append([s0, k.S[-1], -2, k.S[-1] - s0, (ax + p.x) * .5, (az + p.y) * .5, R])


## Yolu uzat: kaldirim boyunca, sonra kose ya da karsiya gecis
func _uzat(k: Kisi) -> void:
	var e := k.e
	var y := k.yan
	var u := 1 if k.yon > 0 else 0
	var L := bf[e * BF]
	var ke := bf[e * BF + 4 + u * 2 + y]
	var son := L - ke if u else ke
	if (son - k.sk) * k.yon > 46.0:
		_kenar(k, e, y, k.sk, k.sk + 36.0 * k.yon)
		k.sk += 36.0 * k.yon
		return
	var t := -_yonu(e, u)
	var W := PackedFloat32Array([0, 0, 0, .012])
	var ko := bi[e * BI + 4 + u * 2 + y]
	var e2 := ko >> 2
	var w := (ko >> 1) & 1
	var y2 := ko & 1
	var ar2 := bi[e2 * BI + 3] & 1
	if _acik(e2, y2): # koseyi don ya da duz devam et
		var c := maxf(t.dot(_yonu(e2, w)), 0.0)
		W[0] = (.35 + 3.2 * c * c) * (.25 + minf(yg[e2 * 2 + y2] * .05, 1.6)) if e2 != e else .06
		if bi[e * BI + 3] & (2048 << (u * 2 + y)) and (bi[e * BI + 3] | bi[e2 * BI + 3]) & 2: # ana yolu gecitsiz pek gecmez
			W[0] *= .12
	if bf[e2 * BF + 8 + w] >= 0.0 and e2 != e: # komsu yolu gecip duz git
		var e3 := e2
		var w3 := w
		var y3 := 1 - y2
		if bi[e2 * BI + 10 + w] >= 0:
			e3 = bi[e2 * BI + 10 + w] >> 1
			w3 = bi[e2 * BI + 10 + w] & 1
			y3 = 1 if not _acik(e3, 0) else 0
		if _acik(e3, y3) and (_acik(e2, y2) or bi[e2 * BI + 10 + w] < 0):
			var kg := bi[e3 * BI + 4 + w3 * 2 + y3]
			var c := maxf(t.dot(_yonu(kg >> 2, (kg >> 1) & 1)), 0.0)
			W[1] = (.18 + 3.4 * c * c) * (.25 + minf(maxf(yg[(kg >> 2) * 2 + (kg & 1)], yg[e3 * 2 + y3]) * .05, 1.6))
	var gs := bf[e * BF + 8 + u]
	var ger := L - gs if u else gs
	if gs >= 0.0 and (ger - k.sk) * k.yon > 1.0 and bi[e * BI + 3] & 1: # kendi yolunun karsisina
		var rf := bi[e * BI + 10 + u]
		if _acik(e, 1 - y) if rf < 0 else true:
			W[2] = .16
	var r := _rs.randf() * (W[0] + W[1] + W[2] + W[3])
	if r < W[0]:
		_kenar(k, e, y, k.sk, son)
		_kose(k, e, u, y, e2, w, y2)
		_gecti(k, e2, y2, w, false)
	elif r < W[0] + W[1]:
		_kenar(k, e, y, k.sk, son)
		_kose(k, e, u, y, e2, w, y2)
		var ke2 := bf[e2 * BF + 4 + w * 2 + y2]
		var g2 := bf[e2 * BF + 8 + w]
		var L2 := bf[e2 * BF]
		if ar2 and g2 > ke2 + .5:
			_kenar(k, e2, y2, L2 - ke2 if w else ke2, L2 - g2 if w else g2)
		var q := _karsi(k, e2, y2, w)
		k.e = q[0]
		k.yan = q[1]
		k.sk = q[2]
		k.yon = 1 if q[3] else -1
		if _rs.randf() < .14: # bazen o yolda uzaklasir
			k.yon = -k.yon
	elif r < W[0] + W[1] + W[2]:
		_kenar(k, e, y, k.sk, ger)
		var q := _karsi(k, e, y, u)
		k.e = q[0]
		k.yan = q[1]
		k.sk = q[2]
		k.yon = (1 if q[3] else -1) * (1 if _rs.randf() < .6 else -1)
	else: # geri don
		var m := clampf(k.sk + k.yon * _rs.randf_range(2.0, 14.0), minf(k.sk, son), maxf(k.sk, son))
		_kenar(k, e, y, k.sk, m)
		k.sk = m
		k.yon = -k.yon


func _gecti(k: Kisi, e: int, y: int, w: int, _g: bool) -> void:
	var ke := bf[e * BF + 4 + w * 2 + y]
	k.e = e
	k.yan = y
	k.yon = -1 if w else 1
	k.sk = bf[e * BF] - ke if w else ke


func _yer(k: Kisi, s: float) -> void: # izledigi yolda s -> _px, _pz, _pg, _pt
	var n := k.S.size()
	var i := k.k
	while i < n - 2 and k.S[i + 1] < s:
		i += 1
	k.k = i
	if n < 2:
		_px = k.X[0]
		_pz = k.Z[0]
		_pg = 0.0
		_pt = 0
		return
	var t := clampf((s - k.S[i]) / maxf(k.S[i + 1] - k.S[i], .001), 0.0, 1.0)
	_px = k.X[i] + (k.X[i + 1] - k.X[i]) * t
	_pz = k.Z[i] + (k.Z[i + 1] - k.Z[i]) * t
	_pg = k.G[i] + (k.G[i + 1] - k.G[i]) * t
	_pt = k.T[i] | k.T[i + 1]


## Gecitte karsiya gecilebilir mi
func _gecer(k: Kisi, q: Array) -> bool:
	var ev: int = q[2]
	var R: PackedFloat32Array = q[6]
	for c in range(0, R.size(), 3):
		if tr.tram.kapali_mi(int(R[c + 1]), R[c + 2]):
			return false
	if ev == RAY:
		return true
	if ev >= 0:
		var per := tr.ev[ev * 3]
		var u := fposmod(tr.saat_s - tr.ev[ev * 3 + 1], per)
		return u > tr.ev[ev * 3 + 2] + 5.0 and u < per - 6.5
	if k.bekle < .3:
		return false
	var gerek := (float(q[3]) / k.hiz + .9) * (1.0 if k.bekle < 5.0 else (.7 if k.bekle < 11.0 else .48))
	var mx: float = q[4]
	var mz: float = q[5]
	var ci := int((mx - SX) * .0625)
	var cj := int((mz - SZ) * .0625)
	for i in range(-3, 4):
		for j in range(-3, 4):
			var h := (ci + i) * 4096 + cj + j
			if not tr._hucre.has(h):
				continue
			for a: Trafik.Arac in tr._hucre[h]:
				var dx := mx - a.x
				var dz := mz - a.z
				var f := dx * a.ux + dz * a.uz
				if f < -a.hl - 1.5 or absf(-dx * a.uz + dz * a.ux) > float(q[3]) * .5 + 1.5:
					continue
				if tr.dunya != null and absf(a.y - k.y) > 2.6: # alttaki tunelde ya da ustteki koprude
					continue
				var m := f - a.hl - .8
				if m < .6:
					return false
				if a.v > .6 and m / a.v < gerek:
					return false
	return true


## Semsiye: yagmur baslayinca kisi durur, kolunu kaldirir, acar ve yuruyuse devam eder; dinince kapatir
func _semsiye(k: Kisi, dt: float) -> void:
	k.ort_t = k.ort_t + dt if k.ort else 0.0
	var yg := _yag and k.ort_t < 3.5 # ortulu carsiya girince kapatir, cikinca acar
	var ist := 1.0 if yg else 0.0
	if k.sa == ist and k.mola == 0.0:
		return
	if k.uzak > 60.0 or k.uzak > 14.0 and (k.x - tr.g_goz.x) * tr.g_bak.x + (k.z - tr.g_goz.z) * tr.g_bak.z < 0.0: # gorulmuyor: hemen
		k.sa = ist
		k.mola = 0.0
		_sem_klip(k, yg)
		if k.ayakta:
			k.dur = 0.0 if yg else 1.0
		return
	if k.mola == 0.0:
		if _yag_sure < k.toh * 8.0 + .5 or not k.ayakta and not k.gec.is_empty() and float(k.gec[0][0]) - k.s < 3.0: # karsiya gecerken acmaz
			return
		if yg:
			_sem_klip(k, true)
			if not k.ayakta: # once durur; yuruyusu o ana kadar eskisi gibi
				k.ky = k.ky0
				k.cev = k.cev0
	k.mola += dt
	var hazir := k.dur > .97 or k.mola > 6.0
	if k.ayakta:
		if yg:
			k.dur = move_toward(k.dur, 0.0, dt * 2.0)
			hazir = k.dur < .03
		else:
			hazir = true
	if not hazir:
		return
	k.sa = move_toward(k.sa, ist, dt * 2.1)
	if k.sa != ist:
		return
	if k.ayakta and not yg: # kolunu indirir
		k.dur = move_toward(k.dur, 1.0, dt * 2.0)
		if k.dur < 1.0:
			return
	_sem_klip(k, yg)
	if not yg and not k.ayakta: # yurumeye baslayinca eski durusuna doner
		k.kd = Insan.klip["dur_sem"][0]
	k.mola = 0.0


## Yagmurda ortulu carsinin, bedestenin icinde beliren kisinin semsiyesi bastan kapalidir
func _ortulu(k: Kisi) -> void:
	var H: Han = tr.dunya.han if tr.dunya else null
	k.ort = H != null and H.ustu(Vector3(k.x, k.y + 1.0, k.z)) < 1e8
	if k.ort and k.sa > 0.0:
		k.ort_t = 9.0
		k.sa = 0.0
		_sem_klip(k, false)
		if k.ayakta:
			k.dur = 1.0


func _sem_klip(k: Kisi, acik_: bool) -> void:
	if k.ayakta: # ayakta duranin semsiyeli durusu yurume klibinin yerinde
		k.ky = Insan.klip["dur_sem"][0] if acik_ else k.ky0
		return
	k.ky = Insan.klip["yuru_sem"][0] if acik_ else k.ky0
	k.kd = Insan.klip["dur_sem"][0] if acik_ else k.kd0
	k.cev = float(Insan.klip["yuru_sem"][3]) * k.boy if acik_ else k.cev0


func _yuru(k: Kisi, dt: float) -> void:
	if k.sem:
		_semsiye(k, dt)
		if k.sa == 0.0 and k.mola == 0.0 and k.dur < .02 and k.kd != k.kd0:
			k.kd = k.kd0
	var vh := k.hiz * (1.0 if k.sem else 1.0 + .22 * g_yagis) if k.mola == 0.0 else 0.0
	while not k.gec.is_empty() and k.s > float(k.gec[0][1]):
		k.gec.pop_front()
	var bek := false
	k.iste = false
	if not k.gec.is_empty():
		var q: Array = k.gec[0]
		var m := float(q[0]) - k.s
		if m > -.3:
			if m < 2.4:
				k.bekle += dt
				if not _gecer(k, q):
					vh = clampf((m - .12) * 1.5, 0.0, vh)
					bek = vh < .2
					k.iste = int(q[2]) < 0 and int(q[2]) != RAY and k.bekle > 2.2 and k.uzak < 130.0
			else:
				k.bekle = 0.0
		else:
			vh *= 1.14
			k.bekle = 0.0
	# --- otekiler ve bisiklet
	var kac := 0.0
	if k.uzak < 62.0 and (not bek or k.per):
		var ci := int((k.x - SX) * .5)
		var cj := int((k.z - SZ) * .5)
		for i in range(-1, 2):
			for j in range(-1, 2):
				var h := (ci + i) * 65536 + cj + j
				if not _hucre.has(h):
					continue
				for o: Kisi in _hucre[h]:
					if o == k or o.onder == k:
						continue
					var dx := o.x - k.x
					var dz := o.z - k.z
					var f := dx * k.ux + dz * k.uz
					if f < .05 or f > 2.2:
						continue
					var l := -dx * k.uz + dz * k.ux
					var gen := .66 + (.45 if not k.grup.is_empty() else 0.0)
					if absf(l) > gen:
						continue
					var ov := o.vx * k.ux + o.vz * k.uz
					var yn_ := (1.0 if ov < -.3 and l < .25 else (-1.0 if l > 0.0 else 1.0))
					kac += yn_ * (gen - absf(l) + .12) * (1.0 if ov < k.v - .1 else .2)
					if f < 1.0 and absf(l) < .40 and k.yol: # tasit yolunda durup kalmaz: onundekinin yanindan siyrilip kaldirima cikar
						vh = minf(vh, maxf(ov, .55))
						k.sikis = minf(k.sikis + dt * 2.4, .8)
					elif f < 1.0 and absf(l) < .40:
						vh = minf(vh, 0.0 if o.bekle > .4 and o.v < .15 and f < .75 and o.ux * k.ux + o.uz * k.uz > .5 and k.bekle < 20.0 else maxf(ov, .25 if f > .5 else .08)) # gecitte bekleyenin arkasinda durur
	if k.yol and k.uzak < 220.0: # karsiya gecerken onunde arac var: bekler, arac gitmiyorsa cevresinden dolanir
		var px := k.x + k.tx * .85
		var pz := k.z + k.tz * .85
		var ci := int((px - SX) * .0625)
		var cj := int((pz - SZ) * .0625)
		var engel := false
		for i in range(-1, 2):
			for j in range(-1, 2):
				var h := (ci + i) * 4096 + cj + j
				if engel or not tr._hucre.has(h):
					continue
				for a: Trafik.Arac in tr._hucre[h]:
					var dx := px - a.x
					var dz := pz - a.z
					if absf(dx * a.ux + dz * a.uz) > a.hl + .3 or absf(-dx * a.uz + dz * a.ux) > a.hw + .3 or tr.dunya != null and absf(a.y - k.y) > 2.6:
						continue
					engel = true
					vh = 0.0
					k.tak += dt
					dx = k.x - a.x
					dz = k.z - a.z
					if k.tak > 1.0 and a.v < .3: # aracin iki ucu, yuruyus cizgisinin neresine dusuyor
						var m := dx * k.tz - dz * k.tx + k.yo
						var ey := a.hl * (a.uz * k.tx - a.ux * k.tz)
						var en := absf(ey) + a.hw * absf(a.ux * k.tx + a.uz * k.tz) + (.55 if k.grup.is_empty() else 1.0)
						if k.dolan == 0.0: # yakin uctan; esitse aracin arkasindan
							k.dyon = 1.0 if absf(m + en - k.yo) + (.8 if ey > 0.0 else 0.0) < absf(m - en - k.yo) + (.8 if ey < 0.0 else 0.0) else -1.0
						var g := m + en * k.dyon - k.o0
						k.dolan = g if absf(g) < 5.2 else 0.0
					if absf(dx * a.ux + dz * a.uz) < a.hl + .35 and absf(-dx * a.uz + dz * a.ux) < a.hw + .38 and dx * k.tx + dz * k.tz < 0.0: # govdeye degmesin
						k.s = maxf(k.s - dt * .8, k.S[maxi(k.k - 1, 0)])
					break
		if not engel:
			k.tak = maxf(k.tak - dt * .7, 0.0)
	elif k.tak > 0.0:
		k.tak = maxf(k.tak - dt, 0.0)
	if k.tak <= 0.0 and k.dolan != 0.0:
		k.dolan = move_toward(k.dolan, 0.0, dt * .9)
	if k.dar or k.uzak < 90.0 and not k.yol: # kaldirimsiz sokak: araba gelince kenara cekil
		var ci := int((k.x - SX) * .0625)
		var cj := int((k.z - SZ) * .0625)
		for i in range(-1, 2):
			for j in range(-1, 2):
				var h := (ci + i) * 4096 + cj + j
				if not tr._hucre.has(h):
					continue
				for a: Trafik.Arac in tr._hucre[h]:
					var dx := k.x - a.x
					var dz := k.z - a.z
					var f := dx * a.ux + dz * a.uz
					var l := -dx * a.uz + dz * a.ux
					if absf(l) < a.hw + .34 and absf(f) < a.hl + .3 and (tr.dunya == null or absf(k.y - a.y) < 2.5): # koseyi yalayan arac: geri adim atar
						var g := 1.0 if l >= 0.0 else -1.0
						k.ix += -a.uz * g * dt * 7.0
						k.iz += a.ux * g * dt * 7.0
					if not k.dar or f < -a.hl - .5 or f > a.hl + 13.0 or absf(l) > a.hw + .75 or a.v < .2 and f > a.hl + 4.0:
						continue
					var disa := (1.0 if l >= 0.0 else -1.0) * (1.0 if a.ux * k.ux + a.uz * k.uz >= 0.0 else -1.0)
					kac += disa * 1.4
					vh *= .75
	if tr.g_bis[5] > 0.0 and k.uzak < 30.0:
		var bv := Vector2(tr.g_bis[3], tr.g_bis[4])
		var hz := bv.length()
		if hz > 1.2 and absf(k.y - tr.g_bis[2]) < 2.0:
			bv /= hz
			var dx := k.x - tr.g_bis[0]
			var dz := k.z - tr.g_bis[1]
			var f := dx * bv.x + dz * bv.y
			var l := -dx * bv.y + dz * bv.x
			if f > -.3 and f < hz * (1.15 if k.sav_t <= 0.0 else .55) + .8 and absf(l) < (1.05 if k.sav_t <= 0.0 else .72):
				var g := 1.0 if l >= 0.0 else -1.0 # bisiklet yolundan uzaklas
				k.ix += -bv.y * g * dt * 6.0
				k.iz += bv.x * g * dt * 6.0
				vh *= .35
		var bisli := false
		if hz <= 1.6 and absf(k.y - tr.g_bis[2]) < 2.0:
			var dx := tr.g_bis[0] - k.x
			var dz := tr.g_bis[1] - k.z
			var f := dx * k.ux + dz * k.uz
			var l := -dx * k.uz + dz * k.ux
			if f > -1.1 and f < 2.8 and absf(l) < 1.0:
				bisli = true
				kac += (-1.0 if l > 0.0 else 1.0) * (1.15 - absf(l)) * 1.4
				vh = maxf(vh, .6)
		k.sikis = clampf(k.sikis + dt * (.9 if bisli else -.7), 0.0, 1.6)
	elif k.sikis > 0.0:
		k.sikis = maxf(k.sikis - dt, 0.0)
	k.sav_t = maxf(k.sav_t - dt, 0.0)
	if tr.g_bis[5] > 0.0 and k.uzak < 30.0 and not k.per:
		vh *= _savul(k)
	if k.bit:
		vh = minf(vh, sqrt(maxf(k.S[-1] - k.s - .03, 0.0) * 2.6))
	k.v += clampf(vh - k.v, -3.5 * dt, 1.6 * dt)
	k.s += k.v * dt
	if k.bit:
		k.s = minf(k.s, k.S[-1])
	elif k.S[-1] - k.s < 20.0:
		_uzat(k)
		if k.k > 24: # gecilen yolu at
			var c := k.k - 2
			k.X = k.X.slice(c)
			k.Z = k.Z.slice(c)
			k.S = k.S.slice(c)
			k.G = k.G.slice(c)
			k.T = k.T.slice(c)
			k.k = 2
	k.kac = lerpf(k.kac, clampf(kac, -1.0, 1.0), minf(dt * 3.0, 1.0))
	_yerles(k, k, k.s, 0.0, dt)
	for o in k.grup:
		o.v = k.v
		var sg := k.G[mini(k.k, k.G.size() - 1)] # dar yerde yan yana degil art arda
		var yer := absf(sg) - absf(k.yo) - .12 if signf(o.gx) == signf(sg) else absf(k.yo) + .38
		var gx := o.gx * (1.0 - .26 * k.sa) # semsiyenin altina sokulur
		var ist := clampf((absf(gx) - yer) / .30, 0.0, 1.0) if k.sav_t <= 0.0 else 1.0
		o.sira = move_toward(o.sira, ist, dt * (.8 if k.sav_t <= 0.0 else 1.9))
		_yerles(o, k, k.s + o.gs - o.sira * .62, gx * (1.0 - .85 * o.sira), dt)
		o.vx = k.ux * k.v
		o.vz = k.uz * k.v
	k.vx = k.ux * k.v
	k.vz = k.uz * k.v


## Arkadan ya da karsidan bisiklet geliyor: erkenden duvara cekilir, yan yana yuruyenler tek sira olur. Donen: hiz carpani
func _savul(k: Kisi) -> float:
	var vx := tr.g_bis[3]
	var vz := tr.g_bis[4]
	var hz := sqrt(vx * vx + vz * vz)
	if hz < .9 or absf(k.y - tr.g_bis[2]) > 2.0:
		return 1.0
	vx /= hz
	vz /= hz
	var dx := k.x - tr.g_bis[0]
	var dz := k.z - tr.g_bis[1]
	var f := dx * vx + dz * vz
	var l := -dx * vz + dz * vx
	var c := k.ux * vx + k.uz * vz
	if f < -.8 or f > minf(hz * 2.4 + 3.5, 15.0) or absf(l) > 1.35 or absf(c) < .72:
		return 1.0
	var lp := l * signf(c) # yuruyus cizgisine gore bisikletin hangi yanindayim
	var b := k.yo - lp
	var g := k.G[mini(k.k, k.G.size() - 1)]
	var lo := minf(g, 0.0) - .34
	var hi := maxf(g, 0.0) + .34
	var yn := 1.0 if lp >= 0.0 else -1.0
	var y1 := clampf(b + 1.02 * yn, lo, hi)
	var y2 := clampf(b - 1.02 * yn, lo, hi)
	if k.sav_t > 0.0 and signf(k.sav - b) != yn: # secimini degistirmez
		if f > 1.2:
			y1 = y2
	elif absf(y1 - b) < .80 and absf(y2 - b) > absf(y1 - b) + .15 and (f - .7) / maxf(hz - k.v * c, .4) > absf(y2 - k.yo) / 1.15 + .15: # oteki yanda daha cok yer var, vakit de var
		y1 = y2
	k.sav = y1
	k.sav_t = 1.0
	return .55 if absf(y1 - b) < .95 or absf(l) < .8 else .85


func _yerles(k: Kisi, b: Kisi, s: float, gx: float, dt: float) -> void: # b'nin yolunda s'ye yerles
	var i := b.k
	if s < b.S[i]:
		b.k = maxi(i - 3, 0)
	_yer(b, s + .85)
	var x1 := _px
	var z1 := _pz
	b.k = maxi(i - 3, 0)
	_yer(b, s)
	var x0 := _px
	var z0 := _pz
	var g := _pg
	var t := _pt
	if k != b:
		b.k = i
	var tx := x1 - x0
	var tz := z1 - z0
	var L := sqrt(tx * tx + tz * tz)
	if L < .05:
		tx = k.ux
		tz = k.uz
	else:
		tx /= L
		tz /= L
	var ist := clampf(b.yo0 * signf(g) * maxf(absf(g) - .22, 0.0) + b.kac, minf(g, 0.0) - .30 - minf(b.sikis, .30), maxf(g, 0.0) + .30 + minf(b.sikis, .30)) + gx + b.dolan
	if b.sav_t > 0.0:
		ist = b.sav + gx * .5
	k.tx = tx
	k.tz = tz
	k.o0 = ist - b.dolan
	var oy := k.yo
	k.yo += clampf(ist - k.yo, -1.0, 1.0) * minf(dt * (1.8 if b.sav_t <= 0.0 else 2.8), 1.0) * clampf(maxf(k.v * 1.6, .8 if b.dolan != 0.0 else float(b.sav_t > 0.0)), .0, 1.0)
	k.ix *= exp(-dt * 3.2)
	k.iz *= exp(-dt * 3.2)
	var nx := x0 - tz * k.yo
	var nz := z0 + tx * k.yo
	if k.ix != 0.0 or k.iz != 0.0: # itildi: yana sapar, sonra yoluna doner
		nx += k.ix * .55
		nz += k.iz * .55
		if absf(k.ix) + absf(k.iz) < .02:
			k.ix = 0.0
			k.iz = 0.0
	k.x = nx
	k.z = nz
	k.yol = bool(t & 1)
	k.dar = t == 2
	# yuzunu gidise cevir
	var yan := 0.0
	if dt > 0.0:
		yan = absf(k.yo - oy) / maxf(dt, .001)
		var yk := (k.yo - oy) / maxf(dt, .001) * (.55 if b.dolan == 0.0 else 1.6)
		tx = tx * maxf(k.v, .4) - (z1 - z0) / maxf(L, .05) * yk * .5
		tz = tz * maxf(k.v, .4) + (x1 - x0) / maxf(L, .05) * yk * .5
		L = maxf(sqrt(tx * tx + tz * tz), .01)
		var a := atan2(k.ux * tz / L - k.uz * tx / L, (k.ux * tx + k.uz * tz) / L)
		a = clampf(a, -4.5 * dt, 4.5 * dt)
		var c := cos(a)
		var n := sin(a)
		var ux := k.ux * c - k.uz * n
		k.uz = k.ux * n + k.uz * c
		k.ux = ux
	else:
		k.ux = tx
		k.uz = tz
	var hz := maxf(k.v, yan if b.dolan != 0.0 or b.sav_t > 0.0 else 0.0) # yana cekilirken de adim atar
	k.ev = fposmod(k.ev + hz * dt / k.cev, 1.0)
	k.ed = fposmod(k.ed + dt / k.cds, 1.0)
	k.dur = move_toward(k.dur, clampf((.50 - hz) * 2.6, 0.0, 1.0), dt * 4.0)


func _yuksek(k: Kisi) -> void:
	if k.per and not k.ic:
		var h := tr.tram.yolcu.yuksek(k)
		if h > -1e8:
			k.y = h
			return
	if tr.dunya and tr.dunya.kale.icerde(k.x, k.z):
		k.y = tr.dunya.kale.yuzey(k.x, k.z, k.y + 1.0)
		return
	k.y = tr._zemin(k.x, k.z, k.y)
	if tr.tram:
		var h := tr.tram.yatak_y(k.x, k.z)
		if h > 0.0:
			k.y += h
			return
	var i := int((k.x - SX) / 480.0)
	var j := int((k.z - SZ) / 480.0)
	var q: Variant = tr.g_kal.get(j * 50 + i)
	if q == null:
		return
	var g: PackedByteArray = q
	var fx := clampf(k.x - SX - i * 480.0 - .5, 0.0, 478.9)
	var fz := clampf(k.z - SZ - j * 480.0 - .5, 0.0, 478.9)
	i = int(fx)
	j = int(fz)
	var o := (j * 480 + i) * 2
	var h := maxi(maxi(g[o + 1], g[o + 3]), maxi(g[o + 961], g[o + 963])) / 1275.0
	if h < .004:
		return
	var u := fx - i
	var d := (lerpf(lerpf(g[o], g[o + 2], u), lerpf(g[o + 960], g[o + 962], u), fz - j) / 255.0 - .5) * 5.3333333
	k.y += h * smoothstep(-.16, .16, d)


func hesap(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_kare += 1
	if tr.g_mer.distance_to(_son) > 120.0:
		kisiler.clear()
		_ilk = 5
		_bm = Vector2(1e9, 1e9)
	_son = tr.g_mer
	_hucre.clear()
	var R := _rc + 26.0
	var i := 0
	var top := 0
	while i < kisiler.size():
		var k := kisiler[i]
		if absf(k.x - _son.x) > R or absf(k.z - _son.y) > R or (k.bekle > 75.0 and k.uzak > 40.0):
			kisiler[i] = kisiler[-1]
			kisiler.pop_back()
			continue
		_hucrele(k)
		for o in k.grup:
			_hucrele(o)
		top += 1 + k.grup.size()
		i += 1
	_sabitler(dt)
	var yo: TramYolcu = tr.tram.yolcu if tr.tram else null
	if yo:
		yo.hucrele()
	for c: Array in carpan: # bisiklet degdi: yana sendeler
		for k in kisiler:
			_it(k, c)
			for o in k.grup:
				_it(o, c)
		if yo:
			for k in yo.ciz:
				if not k.ic:
					_it(k, c)
	carpan = []
	yolda.clear()
	if (g_yagis > .10) != _yag:
		_yag = not _yag
		_yag_sure = 0.0
	_yag_sure += dt
	top -= _degistir(top)
	for k in kisiler:
		if k.ayakta:
			k.ed = fposmod(k.ed + dt / k.cds, 1.0)
			if k.sem:
				k.ev = fposmod(k.ev + dt / 5.6, 1.0)
				_semsiye(k, dt)
			if k.ix != 0.0 or k.iz != 0.0:
				k.x += k.ix * dt * 1.6
				k.z += k.iz * dt * 1.6
				k.ix *= exp(-dt * 4.0)
				k.iz *= exp(-dt * 4.0)
				if absf(k.ix) + absf(k.iz) < .02:
					k.ix = 0.0
					k.iz = 0.0
			_uzaklik(k)
			continue
		if k.uzak > 70.0 and _kare > 30: # uzaktakiler iki karede bir
			if (_kare + k.ky + int(k.toh * 100.0)) % 2 == 0:
				continue
			_yuru(k, dt * 2.0)
		else:
			_yuru(k, dt)
		_uzaklik(k)
		if k.yol or k.iste or k.dar and k.uzak < 130.0 or not k.gec.is_empty() and k.s > float(k.gec[0][0]) - .2 and k.v > .3:
			yolda.append(k)
		for o in k.grup:
			_uzaklik(o)
			if o.yol or o.dar and k.uzak < 130.0:
				yolda.append(o)
	_ekle(top)
	if yo:
		yo.hesap(dt)
	sayi = top
	_tampon()
	sure_us = Time.get_ticks_usec() - t0


## Carsidaki sabit kisiler: evreleri ilerler, cekic indikce ses icin not dusulur. Dukkan kapanirken ve yagmurda gorulmezken cekilirler
func _sabitler(dt: float) -> void:
	var g := Vector2(tr.g_goz.x, tr.g_goz.z)
	var ilk := false
	if g.distance_squared_to(_sab_yer) > 144.0:
		ilk = g.distance_squared_to(_sab_yer) > 14400.0
		_sab_yer = g
		_sab.clear()
		for k in sabit:
			if absf(k.x - g.x) < 172.0 and absf(k.z - g.y) < 172.0:
				_sab.append(k)
		_goz_eski = -2
	var ge := goz_yer
	if ge != _goz_eski and tr.dunya and tr.dunya.han:
		_goz_eski = ge
		var H: Han = tr.dunya.han
		for k in _sab:
			k.acikta = ge < 0
		if ge >= 0:
			for i in range(H.gor_b[ge + 1] - 1, H.gor_b[ge] - 1, -1): # insanlar listenin sonunda
				var t := H.gor_l[i] - H.hucre_say
				if t < 0:
					break
				if t < sabit.size():
					sabit[t].acikta = true
	for k in _sab:
		k.uzak = Vector3(k.x - g.x, k.y + .9 - tr.g_goz.y, k.z - g.y).length()
		var ac := sabit_acik and g_saat > k.ac and g_saat < k.kap and (k.ort or g_yagis < .10 + .2 * k.toh and not (k.otur and g_kar > .25))
		if not sabit_acik:
			k.gor = false
		if ac != k.gor and (ilk or k.uzak > 60.0 or (k.x - g.x) * tr.g_bak.x + (k.y + .9 - tr.g_goz.y) * tr.g_bak.y + (k.z - g.y) * tr.g_bak.z < 0.0):
			k.gor = ac
		if k.kis != (g_serin > .6) and (ilk or k.uzak > 60.0 or (k.x - g.x) * tr.g_bak.x + (k.y + .9 - tr.g_goz.y) * tr.g_bak.y + (k.z - g.y) * tr.g_bak.z < 0.0):
			k.kis = g_serin > .6
		if not k.gor:
			continue
		var e := k.ed + dt / k.cds
		if k.esya == 1 and k.uzak < 30.0 and int(e * 2.0) != int(k.ed * 2.0):
			_vurus_yeni.append([Vector3(k.x + k.ux * .6, k.y + .74, k.z + k.uz * .6), k.toh])
		k.ed = fposmod(e, 1.0)
		if k.uzak < 60.0:
			_hucrele(k)


## Hava degisince: gorulmeyen kisiler seyrelir, soguksa kalin giyinenlerle degisir
func _degistir(top: int) -> int:
	if kisiler.is_empty():
		return 0
	var hedef := mini(int(_toplam * g_yog * _saat_yog(g_saat) + .5), int(g_azami * (1.35 if tr.g_kus else 1.0)))
	for n in 3:
		var i := _rs.randi() % kisiler.size()
		var k := kisiler[i]
		var on := (k.x - tr.g_goz.x) * tr.g_bak.x + (k.z - tr.g_goz.z) * tr.g_bak.z
		if k.uzak < 95.0 and (on > 0.0 or k.uzak < 18.0):
			continue
		if top > hedef * 1.12 + 2:
			kisiler[i] = kisiler[-1]
			kisiler.pop_back()
			return 1 + k.grup.size()
		if g_serin > .5 and k.tip in [0, 2, 7, 8, 9, 10] and _rs.randf() < .7:
			k.tip = [1, 1, 1, 3, 4, 5, 6, 5, 5, 1, 5][k.tip]
			if k.boy < .8:
				k.boy = 1.0
		k.kis = g_serin > .6
		for o in k.grup:
			o.kis = k.kis
	return 0


func _it(k: Kisi, c: Array) -> void:
	if absf(k.x - float(c[0])) < .06 and absf(k.z - float(c[1])) < .06:
		k.ix = clampf(k.ix + float(c[2]) * .9, -1.6, 1.6)
		k.iz = clampf(k.iz + float(c[3]) * .9, -1.6, 1.6)


func _hucrele(k: Kisi) -> void:
	var h := int((k.x - SX) * .5) * 65536 + int((k.z - SZ) * .5)
	if _hucre.has(h):
		(_hucre[h] as Array).append(k)
	else:
		_hucre[h] = [k]


func _uzaklik(k: Kisi) -> void:
	k.uzak = Vector3(k.x - tr.g_goz.x, k.y + .9 - tr.g_goz.y, k.z - tr.g_goz.z).length()
	if k.uzak < 45.0 or (_kare + int(k.toh * 64.0)) % 6 == 0:
		_yuksek(k)


# ------------------------------------------------------------ ekle
func _bolge() -> void:
	_bm = tr.g_mer
	_rc = YARICAP * (1.45 if tr.g_kus else 1.0)
	_tara(_rc)
	var ist := _toplam * g_yog * _saat_yog(g_saat)
	var az := g_azami * (1.35 if tr.g_kus else 1.0)
	if ist > az * 1.1: # kalabalik yer: kisiler yakin cevreye toplanir
		_rc = maxf(_rc * sqrt(az / ist), 82.0)
		_tara(_rc)


func _tara(R: float) -> void: # R metre icindeki kaldirimlar ve kalabaliklari
	_bag.clear()
	_agr.clear()
	_toplam = 0.0
	var i0 := maxi(0, int((_bm.x - R - SX) / izb))
	var i1 := mini(izn - 1, int((_bm.x + R - SX) / izb))
	var j0 := maxi(0, int((_bm.y - R - SZ) / izb))
	var j1 := mini(izn - 1, int((_bm.y + R - SZ) / izb))
	var gor := {}
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var c := j * izn + i
			for q in range(ib[c], ib[c + 1]):
				var e := il[q]
				if gor.has(e):
					continue
				gor[e] = true
				var L := bf[e * BF]
				if L < 5.0:
					continue
				# yolun ne kadari cevrede
				var a := bas[e]
				var b := bas[e + 1] - 1
				var mx := (P[a * 3] + P[b * 3]) * .5 - _bm.x
				var mz := (P[a * 3 + 1] + P[b * 3 + 1]) * .5 - _bm.y
				if sqrt(mx * mx + mz * mz) - L * .5 > R:
					continue
				for y in 2:
					var w := yg[e * 2 + y]
					if w == 0:
						continue
					_toplam += minf(L, R * 1.5) * w * .001
					_bag.append(e * 2 + y)
					_agr.append(_toplam)


func _saat_yog(h: float) -> float:
	var K := [0.0, .10, 1.5, .03, 5.0, .03, 7.0, .45, 8.5, .8, 11.0, .95, 13.0, 1.1, 17.0, 1.2, 19.5, 1.1, 21.5, .65, 24.0, .14]
	for i in range(0, K.size() - 2, 2):
		if h <= K[i + 2]:
			return lerpf(K[i + 1], K[i + 3], clampf((h - K[i]) / (K[i + 2] - K[i]), 0, 1))
	return .1


func _ekle(top: int) -> void:
	if _bm.distance_to(tr.g_mer) > 30.0:
		_bolge()
	if _bag.is_empty():
		return
	var hedef := mini(int(_toplam * g_yog * _saat_yog(g_saat) + .5), int(g_azami * (1.35 if tr.g_kus else 1.0)))
	var dene := 90 if _ilk > 0 else 5
	while dene > 0 and top < hedef:
		dene -= 1
		var b := _bag[_agr.bsearch(_rs.randf() * _toplam)]
		var e := b >> 1
		var y := b & 1
		var a0 := bf[e * BF + 4 + y]
		var a1 := bf[e * BF] - bf[e * BF + 6 + y]
		if a1 - a0 < 1.5:
			continue
		var s := _rs.randf_range(a0, a1)
		_nokta(e, y, s)
		var dx := _px - tr.g_mer.x
		var dz := _pz - tr.g_mer.y
		var uz := sqrt(dx * dx + dz * dz)
		if uz > _rc:
			continue
		var gx := _px - tr.g_goz.x
		var gz := _pz - tr.g_goz.z
		var gu := sqrt(gx * gx + gz * gz)
		if _ilk > 0:
			if tr.g_bis[5] > 0.0 and Vector2(_px - tr.g_bis[0], _pz - tr.g_bis[1]).length() < 3.5:
				continue
		elif gu < 26.0 or (gu < _rc * .76 and gx * tr.g_bak.x + gz * tr.g_bak.z > gu * .4 and not tr.g_kus) or (tr.g_kus and uz < _rc * .86):
			continue
		var h := int((_px - SX) * .5) * 65536 + int((_pz - SZ) * .5)
		if _hucre.has(h):
			continue
		var bos := absf(_pg)
		var r := _rs.randf()
		if r < .14 and bos >= .85 and yg[b] > 14: # ayakta duranlar: sohbet, telefon, bekleyen
			top += _ayakta(e, y, s, bos)
		else:
			top += _yuruyen(e, y, s)
	_ilk = maxi(_ilk - 1, 0)


func _tip_sec(cift: int) -> int: # cift: 0 tek, 1 kadinin yani, 2 erkegin yani, 3 cocuk
	if cift == 3 and g_serin < .5:
		return 9 if _rs.randf() < .5 else 10
	var gec_ := g_saat > 21.5 or g_saat < 6.5
	var A := [.20 * (1.0 - .55 * g_serin), .08 + .22 * g_serin, .16 * (1.0 - .4 * g_serin), .11, .06 + .03 * g_serin, .13 + .04 * g_serin, .11, .12 * (1.0 - .92 * g_serin), .07 * (1.0 - .97 * g_serin), .02 * (1.0 - g_serin), .02 * (1.0 - g_serin)]
	if gec_:
		A[3] *= .3
		A[5] *= .35
		A[6] *= .3
		A[9] = 0.0
		A[10] = 0.0
	if cift == 1:
		for i in 5:
			A[i] *= .22
	if cift == 2:
		for i in range(5, 9):
			A[i] *= .5
	if cift > 0:
		A[9] = 0.0
		A[10] = 0.0
	var t := 0.0
	for a: float in A:
		t += a
	t *= _rs.randf()
	for i in A.size():
		t -= A[i]
		if t <= 0.0:
			return i
	return 0


func _kisi(tip: int) -> Kisi:
	var k := Kisi.new()
	k.tip = tip
	k.toh = _rs.randf()
	k.kis = g_serin > .6
	k.boy = float(Insan.boy.get(Insan.TUR[tip], 1.0)) * _rs.randf_range(.955, 1.045) * (.94 if tip >= 5 and tip <= 8 else 1.0)
	var r := _rs.randf()
	var ad := "yuru_y" if tip == 3 else ("yuru_k" if tip >= 5 and tip <= 8 else "yuru_e")
	if tip != 3 and tip < 9:
		if r < .07:
			ad = "yuru_tel"
		elif r < .14:
			ad = "yuru_bak"
		elif r < .24 and tip < 5:
			ad = "yuru_h"
	var q: Array = Insan.klip[ad]
	k.ky = q[0]
	k.cev = float(q[3]) * k.boy
	k.hiz = float(HIZ[ad]) * _rs.randf_range(.9, 1.12) * (1.16 if tip >= 9 else 1.0) * k.boy
	k.ev = _rs.randf()
	k.ed = _rs.randf()
	q = Insan.klip["bak" if ad == "yuru_bak" else ("tel" if ad == "yuru_tel" else ("kavus" if r > .9 else "dur"))]
	k.kd = q[0]
	k.cds = float(q[3]) * _rs.randf_range(.85, 1.2)
	k.yo0 = _rs.randf()
	k.ky0 = k.ky
	k.kd0 = k.kd
	k.cev0 = k.cev
	return k


func _yuruyen(e: int, y: int, s: float) -> int:
	var k := _kisi(_tip_sec(0))
	k.e = e
	k.yan = y
	k.yon = 1 if _rs.randf() < .5 else -1
	k.sk = s
	var r := _rs.randf()
	var kac := 0
	if k.tip < 9 and r < .27: # yaninda biri
		var kadin := k.tip >= 5
		var o := _kisi(_tip_sec(3 if kadin and r < .09 else (1 if kadin else 2)))
		o.onder = k
		o.gx = (.62 if o.tip < 9 else .48) * (1.0 if _rs.randf() < .5 else -1.0)
		o.gs = _rs.randf_range(-.18, .18)
		k.grup.append(o)
		kac = 1
		if r < .03 and o.tip < 9:
			var c := _kisi(_tip_sec(3) if kadin else _tip_sec(2))
			c.onder = k
			c.gx = -o.gx
			c.gs = _rs.randf_range(-.25, .1)
			k.grup.append(c)
			kac = 2
	elif k.tip >= 9 and r < .6: # iki cocuk
		var o := _kisi(_tip_sec(3))
		o.onder = k
		o.gx = .5
		o.gs = _rs.randf_range(-.2, .2)
		k.grup.append(o)
		kac = 1
	for o in k.grup:
		k.hiz = minf(k.hiz, o.hiz)
	_uzat(k)
	var say := 0
	while k.S.size() > 0 and k.S[-1] < 20.0 and say < 6:
		_uzat(k)
		say += 1
	if k.S.size() < 3:
		return 0
	k.sem = k.tip < 9 and _rs.randf() < .72
	if k.sem and _yag:
		k.sa = 1.0
		_sem_klip(k, true)
	k.v = k.hiz
	k.yo = k.yo0 * k.G[0]
	for o in k.grup:
		o.yo = k.yo + o.gx
		o.v = k.v
		_yerles(o, k, k.s + o.gs, o.gx, 0.0)
		_yuksek(o)
	_yerles(k, k, k.s, 0.0, 0.0)
	_yuksek(k)
	_ortulu(k)
	_uzaklik(k)
	kisiler.append(k)
	_hucrele(k)
	return 1 + kac


func _ayakta(e: int, y: int, s: float, bos: float) -> int:
	var is_ := 1.0 if y else -1.0
	var dis := Vector2(_nx, _nz) * is_ # yoldan disari
	var o := minf(bos, 1.8)
	var p := Vector2(_px, _pz) + dis * (o - .25)
	var n := 1
	var r := _rs.randf()
	if r < .55 and bos >= 1.1:
		n = 2 if r < .42 else 3
	var a0 := _rs.randf() * TAU
	var m := p - dis * (.42 if n > 1 else 0.0)
	for i in n:
		var k := _kisi(_tip_sec(0) if i == 0 else _tip_sec(1 + int(kisiler[-1].tip < 5)))
		if k.tip >= 9 and n == 1:
			k.tip = 0
			k.boy = 1.0
		k.ayakta = true
		k.dur = 1.0
		var ad := "dur"
		if n > 1:
			var a := a0 + TAU * i / n
			var w := .46 if n == 2 else .58
			k.x = m.x + cos(a) * w
			k.z = m.y + sin(a) * w
			k.ux = -cos(a)
			k.uz = -sin(a)
			ad = "konus" if i == 0 or _rs.randf() < .35 else ("kavus" if _rs.randf() < .4 else "dur")
		else:
			k.x = p.x
			k.z = p.y
			var a := atan2(-dis.y, -dis.x) + _rs.randf_range(-.7, .7)
			k.ux = cos(a)
			k.uz = sin(a)
			r = _rs.randf()
			ad = "bak" if r < .35 else ("tel" if r < .52 else ("kavus" if r < .72 else "dur"))
		var q: Array = Insan.klip[ad]
		k.kd = q[0]
		k.kd0 = k.kd
		k.cds = float(q[3]) * _rs.randf_range(.9, 1.15)
		k.sem = k.tip < 9 and _rs.randf() < .8 and (n == 1 or i != 1)
		if k.sem and _yag:
			k.sa = 1.0
			_sem_klip(k, true)
			k.dur = 0.0
		k.y = 0.0
		_yuksek(k)
		_ortulu(k)
		_uzaklik(k)
		kisiler.append(k)
		_hucrele(k)
	return n


# ------------------------------------------------------------ tamponlar
func _tampon() -> void:
	_kok_yeni = Vector3(roundf(tr.g_goz.x / 32.0) * 32.0, 0, roundf(tr.g_goz.z / 32.0) * 32.0)
	_yakin_yeni = PackedFloat32Array()
	var L := []
	var n := PackedInt32Array()
	n.resize(NT * 6)
	for t in NT:
		L.append([])
	_sem_l = []
	_sem_n = PackedInt32Array([0, 0, 0, 0, 0])
	_sik = lerpf(_sik, clampf(26.0 / maxf(_sik_say, 1.0), .56, 1.0), .06)
	_sik_say = 0
	var H: Han = tr.dunya.han if tr.dunya else null
	for i in kisiler.size():
		var k := kisiler[i]
		if H and (i + _kare) % 12 == 0: # carsinin ortusu altinda gunes golgesi yok
			k.ort = H.ustu(Vector3(k.x, k.y + 1.0, k.z)) < 1e8
			for o in k.grup:
				o.ort = k.ort
		_sec(k, L, n)
		for o in k.grup:
			_sec(o, L, n)
	var el := [[], []]
	for k in _sab:
		if k.gor and k.acikta and k.uzak < 170.0:
			_sec(k, L, n)
			if k.esya > 0 and k.uzak < 24.0:
				(el[k.esya - 1] as Array).append(k)
	if tr.tram and tr.tram.yolcu:
		for k in tr.tram.yolcu.ciz:
			_sec(k, L, n)
	_el_tam = []
	for l: Array in el:
		var b := PackedFloat32Array()
		b.resize(ceili(l.size() / 8.0) * 128)
		var o := 0
		for k: Kisi in l:
			b[o] = k.uz * k.boy
			b[o + 2] = k.ux * k.boy
			b[o + 3] = k.x - _kok_yeni.x
			b[o + 5] = k.boy
			b[o + 7] = k.y
			b[o + 8] = -k.ux * k.boy
			b[o + 10] = k.uz * k.boy
			b[o + 11] = k.z - _kok_yeni.z
			b[o + 12] = k.toh + (2.0 if k.kis else 0.0)
			b[o + 13] = k.kd + minf(k.ed, .9999)
			b[o + 14] = b[o + 13]
			b[o + 15] = 1.0
			o += 16
		_el_tam.append_array([b, l.size()])
	var tam := []
	for t in NT:
		var q := []
		var w := PackedInt32Array([0, 0, 0, 0, 0, 0])
		var B: Array[PackedFloat32Array] = []
		for i in 6:
			var b := PackedFloat32Array()
			b.resize(ceili(n[t * 6 + i] / 8.0) * 128)
			B.append(b)
		for r: Array in L[t]:
			var k: Kisi = r[0]
			for i: int in [r[1], r[2]]:
				if i < 0:
					continue
				var o := w[i]
				var b := B[i]
				b[o] = k.uz * k.boy
				b[o + 1] = 0.0
				b[o + 2] = k.ux * k.boy
				b[o + 3] = k.x - _kok_yeni.x
				b[o + 5] = k.boy
				b[o + 7] = k.y
				b[o + 8] = -k.ux * k.boy
				b[o + 10] = k.uz * k.boy
				b[o + 11] = k.z - _kok_yeni.z
				b[o + 12] = k.toh + (2.0 if k.kis else 0.0) + (4.0 if k.ic else 0.0)
				b[o + 13] = k.ky + minf(k.ev, .9999)
				b[o + 14] = k.kd + minf(k.ed, .9999)
				b[o + 15] = k.dur
				B[i] = b
				w[i] = o + 16
		for i in 6:
			q.append(B[i])
			q.append(n[t * 6 + i])
		tam.append(q)
	_tam = tam
	var W := PackedInt32Array([0, 0, 0, 0, 0])
	var A: Array[PackedFloat32Array] = []
	for i in 5:
		var b := PackedFloat32Array()
		b.resize(ceili(_sem_n[i] / 8.0) * 128)
		A.append(b)
	for r: Array in _sem_l:
		var k: Kisi = r[0]
		for i: int in [r[1], r[2]]:
			if i < 0:
				continue
			var o := W[i]
			var b := A[i]
			b[o] = k.uz * k.boy
			b[o + 2] = k.ux * k.boy
			b[o + 3] = k.x - _kok_yeni.x
			b[o + 5] = k.boy
			b[o + 7] = k.y
			b[o + 8] = -k.ux * k.boy
			b[o + 10] = k.uz * k.boy
			b[o + 11] = k.z - _kok_yeni.z
			b[o + 12] = minf(fposmod(k.toh, 1.0), .999) + 2.0 * roundf(k.sa * 16.0)
			b[o + 13] = k.ky + minf(k.ev, .9999)
			b[o + 14] = k.kd + minf(k.ed, .9999)
			b[o + 15] = k.dur
			A[i] = b
			W[i] = o + 16
	_sem_tam = [A[0], _sem_n[0], A[1], _sem_n[1], A[2], _sem_n[2], A[3], _sem_n[3], A[4], _sem_n[4]]


func _sec(k: Kisi, L: Array, n: PackedInt32Array) -> void: # hangi ayrinti basamagi, golgesi var mi
	var u := k.uzak
	if u > 330.0:
		return
	if tr.g_bis[5] > 0.0 and not k.ic and absf(k.x - tr.g_bis[0]) < 6.0 and absf(k.z - tr.g_bis[1]) < 6.0:
		_yakin_yeni.append_array([k.x, k.z, k.y, .24 * k.boy * (1.0 - .8 * smoothstep(.7, 1.6, k.sikis if not k.onder else k.onder.sikis)), k.vx, k.vz])
	var g := -1 if u > golge_uz.y or k.ort else (4 if u < golge_uz.x else 5)
	var Q: Array = LODU if k.kap == 24.0 and not k.ic else LODS
	var i := 0 if u < Q[0] * _sik else (1 if u < Q[1] * _sik else (2 if u < Q[2] * _sik else 3))
	if u > 5.0 and (k.x - tr.g_goz.x) * tr.g_bak.x + (k.y + .9 - tr.g_goz.y) * tr.g_bak.y + (k.z - tr.g_goz.z) * tr.g_bak.z < u * .46: # goz onunde degil
		i = -1
		if g < 0:
			return
	(L[k.tip] as Array).append([k, i, g])
	if k.sa > .01:
		var sg := 4 if g >= 0 else -1
		_sem_l.append([k, i, sg])
		if i >= 0:
			_sem_n[i] += 1
		if sg >= 0:
			_sem_n[4] += 1
	if i >= 0:
		n[k.tip * 6 + i] += 1
		if u < 40.0:
			_sik_say += 1
	if g >= 0:
		n[k.tip * 6 + g] += 1
