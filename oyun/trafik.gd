class_name Trafik
extends Node3D
## Akan trafik. Araclar serit agi uzerinde gider: ondekini izler, isikta durur, kavsakta yol verir, bisikleti gecer.
## Ag: araclar/trafik.mjs -> veri/trafik.bin. Hesap ayri is parcaciginda yapilir, ana dongu yalniz biten sonucu gosterir.
## Yonlu bag = bag * 2 + (0 yolun cizildigi yon, 1 tersi). Yanal yerler gidis yonunun sagina arti.

const V := "res://veri/"
const SX := -13200.0
const SZ := -12300.0
const PB := 480.0
const PN := 50
const BF := 16 # bag: L h sol sag or hiz oncelik yogunluk kesA kesB durA durB kent zebA zebB -
const BI := 8 # bag: a b ilk nokta, serit ileri, serit geri, bayrak, isikA isikB
const HI := 10
const A0 := 1.7 # hizlanma
const FR := 2.3 # rahat fren
const S0 := 1.9 # dururken araya kalan bosluk
const NT := 8 # arac turu

# --- ag (yuklendikten sonra degismez; is parcacigi da okur)
var bf: PackedFloat32Array
var bi: PackedInt32Array
var nk: PackedFloat32Array # x z y(sol) y(sag) s
var nt: PackedByteArray # yapi turu: 0 yerde, 1 dolgu, 2 kopru, 3 cukur, 4 tunel
var dt_: PackedByteArray # dugum: 1 kavsak, 2 isikli
var lb: PackedInt32Array # dugume gelen yonlu baglar
var ll: PackedInt32Array
var ev: PackedFloat32Array # isik evresi: periyot, yesilin basi, suresi
var hb: PackedInt32Array # hamleler (HI'li): bag1 ... bag5, donus, agirlik, seridin ilki ve sonu, karsidaki serit
var hl: PackedInt32Array
var kyb: PackedInt32Array # yandan katilan yolun yanal kaymasi: [s, saga kayma]
var kyl: PackedFloat32Array
var ktb: PackedInt32Array # fermuar: [oteki yonlu bag, seridim, onun seridi, ilk ve son metre, onun yeri + bu = benimki]
var ktl: PackedFloat32Array
var ib: PackedInt32Array # izgara
var il: PackedInt32Array
var izn := 0
var izb := 120.0
var nbag := 0


class Bol: # aracin gectigi ya da gececegi bag
	var d := 0
	var q0 := 0 # girdigi serit
	var q1 := 0 # ciktigi serit
	var u0 := 0.0 # bagin kacinci metresinden baslar
	var s0 := 0.0 # yoldaki yeri
	var s1 := 1e9 # serit parcasinin sonu
	var ds0 := 0.0 # serit degistirme araligi
	var ds1 := 0.0
	var dur := 1e9 # dur cizgisi
	var don := 1 # sonundaki donus: 0 sol 1 duz 2 sag 3 geri
	var kav := false # sonunda kavsak var
	var ham := -2 # sonunda yapacagi hamle (onceden secildiyse)
	var isik := -1
	var izin := false # sonundaki kavsaga girebilir
	var gec: PackedInt32Array # sonundaki dugumler


class Arac:
	var no := 0
	var tip := 0
	var renk := 0.0
	var toh := 0.0
	var hl := 2.2 # yari boy
	var hw := .9
	var da := 1.4 # on ve arka dingil
	var db := 1.24
	var tr := .32 # teker yaricapi
	var huy := 1.0 # surucunun hiz carpani
	var s := 0.0
	var v := 0.0
	var iv := 0.0
	var kay := 0.0 # yana kayma (bisikleti gecerken), saga arti
	var kayh := 0.0
	var bt := 0.0 # onunde duran bisikleti bekledigi sure
	var geri := 0.0 # yer acmak icin geri gidecegi yol
	var gv := 0.0
	var ist := 0.0 # geri gitmek istiyor, arkasindaki yer acmali
	var tek := 0.0
	var bekle := 0.0
	var cikis := -1.0 # kavsagi bosalttigi yer; >= 0 ise kavsagin icinde sayilir
	var engel: Arac = null
	var neden: Arac = null # kavsaga girememesinin nedeni (sinama icin)
	var bol: Array[Bol] = []
	# izledigi yol
	var X: PackedFloat32Array
	var Z: PackedFloat32Array
	var Y: PackedFloat32Array
	var S: PackedFloat32Array
	var H: PackedFloat32Array # hiz siniri
	var T: PackedByteArray # yapi turu
	var ray := PackedFloat32Array() # yolunun kestigi tramvay raylari: S, parca, t, birakilan pay
	var ka := 0 # on ve arka dingilin son bulundugu parca
	var kb := 0
	# ekrandaki yeri
	var x := 0.0
	var z := 0.0
	var y := 0.0
	var ux := 0.0
	var uz := 1.0
	var eg := 0.0
	var ro := 0.0
	var tun := 0 # yapi turu
	var uzak := 0.0 # goze uzaklik
	var sin := 0 # sinyal: 2 sol, 4 sag


var dunya: Dunya
var acik := true
var saat_s := 0.0 # trafik saati (sn): isiklar buna gore
var araclar: Array[Arac] = []
var sure_us := 0 # son hesabin suresi (is parcaciginda)
var yakin := PackedFloat32Array() # carpisma icin: x z ux uz yari boy, yari en, y, hiz
var bilgi := {} # olcum
var _gorev := -1
var _mm := [] # tur -> [yakin, uzak, golge, huzme]
var _tam := [] # tur -> [tampon, adet] x 3
var _kok := Vector3.ZERO
var _kok_yeni := Vector3.ZERO
# is parcacigina verilen girdiler
var g_dt := .016
var g_goz := Vector3.ZERO
var g_bak := Vector3.FORWARD
var g_mer := Vector2.ZERO
var g_kus := false
var g_bis := PackedFloat32Array([0, 0, 0, 0, 0, 0]) # x z y vx vz var
var g_yog := 1.0
var g_azami := 170
var g_zem := {} # parca -> yukseklikler
var g_kal := {} # parca -> yol kenarina uzaklik ve kaldirim yuksekligi (metrede bir)
var yaya: Yaya
var tram: TramYuru
var g_saat := 12.0
var arada := Callable() # iki hesabin arasinda, ana is parcaciginda
var g_isl := 0.0 # islak yol
var gece := 0.0
var _zem_say := -1
# hesap durumu
var _rs := RandomNumberGenerator.new()
var _kare := 0
var _no := 0
var _ilk := 6 # yeni yere gelince ilk karelerde yolu doldur
var _son_mer := Vector2(1e9, 1e9)
var _bm := Vector2(1e9, 1e9)
var _bag_l := PackedInt32Array()
var _bag_w := PackedFloat32Array()
var _toplam := 0.0
var _liste := {} # yonlu bag -> araclar
var _hucre := {} # 16 m kare -> araclar
var _ic: Array[Arac] = [] # kavsagin icindekiler
var _yakin_yeni := PackedFloat32Array()
var _px := 0.0
var _pz := 0.0
var _py := 0.0
var _pt := 0
var _tx := 0.0
var _tz := 0.0

const YARICAP := 430.0


func yukle() -> bool:
	_rs.seed = 27
	var f := FileAccess.open(V + "trafik.bin", FileAccess.READ)
	if f == null:
		push_error("Eksik veri: trafik.bin")
		acik = false
		return false
	var n := f.get_32()
	var J: Dictionary = JSON.parse_string(f.get_buffer(n).get_string_from_utf8())
	var o := 4 + n
	var al := func(ad: String) -> PackedByteArray:
		var q: Array = J.par[ad]
		f.seek(o + int(q[0]))
		return f.get_buffer(int(q[1])).decompress(int(q[2]), FileAccess.COMPRESSION_ZSTD)
	bf = (al.call("bag_f") as PackedByteArray).to_float32_array()
	bi = (al.call("bag_i") as PackedByteArray).to_int32_array()
	nk = (al.call("nok") as PackedByteArray).to_float32_array()
	nt = al.call("nok_t")
	dt_ = al.call("dug_t")
	lb = (al.call("gel_b") as PackedByteArray).to_int32_array()
	ll = (al.call("gel_l") as PackedByteArray).to_int32_array()
	ev = (al.call("evre") as PackedByteArray).to_float32_array()
	hb = (al.call("ham_b") as PackedByteArray).to_int32_array()
	hl = (al.call("ham_l") as PackedByteArray).to_int32_array()
	kyb = (al.call("kay_b") as PackedByteArray).to_int32_array()
	kyl = (al.call("kay_l") as PackedByteArray).to_float32_array()
	ktb = (al.call("kt_b") as PackedByteArray).to_int32_array()
	ktl = (al.call("kt") as PackedByteArray).to_float32_array()
	ib = (al.call("iz_b") as PackedByteArray).to_int32_array()
	il = (al.call("iz_l") as PackedByteArray).to_int32_array()
	izn = int(J.izgara)
	izb = float(J.izgara_boy)
	nbag = int(J.bag)
	return true


func kur(d: Dunya) -> bool:
	dunya = d
	if not yukle():
		return false
	var hm := Modeller.mat("huzme")
	for t in NT:
		var K: Array = dunya.tur_ad["araba%d" % t]
		var l := []
		for q in 6: # yakin, uzak, yerdeki temas golgesi, far huzmesi; son ikisi yalniz gunes golgesi (yakinda tam, uzakta sade)
			var m := MultiMesh.new()
			m.transform_format = MultiMesh.TRANSFORM_3D
			m.use_custom_data = true
			m.mesh = Araba.huzme(t, hm) if q == 3 else K[q if q < 3 else q - 1][0]
			m.instance_count = 0
			m.custom_aabb = AABB(Vector3(-900, -200, -900), Vector3(1800, 500, 1800))
			var i := MultiMeshInstance3D.new()
			i.multimesh = m
			i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if q > 3 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			i.visible = false
			add_child(i)
			l.append(i)
		_mm.append(l)
		_tam.append([PackedFloat32Array(), 0, PackedFloat32Array(), 0, PackedFloat32Array(), 0])
	if not d.tram.J.is_empty():
		tram = TramYuru.new()
		tram.kur(d.tram, self, d._sahne, not "--test" in " ".join(OS.get_cmdline_user_args()))
		d.tram.yuru = tram
	return true


func _exit_tree() -> void:
	bekle_bitsin()


func bekle_bitsin() -> void:
	if _gorev >= 0:
		WorkerThreadPool.wait_for_task_completion(_gorev)
		_gorev = -1


## Ana dongu her karede cagirir: biten hesabi gosterir, yenisini baslatir
func guncelle(dt: float, goz: Vector3, bak: Vector3, merkez: Vector2, kus: bool, bis: Bisiklet, saat: float) -> void:
	if not acik:
		return
	if _gorev >= 0:
		bekle_bitsin()
		_goster()
	if arada.is_valid():
		arada.call()
	saat_s += dt
	RenderingServer.global_shader_parameter_set("trafik_saat", saat_s)
	g_dt = dt
	g_goz = goz
	g_bak = bak
	g_mer = merkez
	g_kus = kus
	var yo := Vector2(-sin(bis.yon), -cos(bis.yon)) * bis.hiz
	g_bis = PackedFloat32Array([bis.position.x, bis.position.z, bis.position.y, yo.x, yo.y, 0.0 if kus else 1.0])
	g_yog = _saat_yog(saat)
	g_saat = saat
	if _zem_say != dunya.sayac.yuklenen or _kare % 40 == 0:
		zemin_al()
	_gorev = WorkerThreadPool.add_task(_hesap, true, "trafik")


func zemin_al() -> void: # arazi: yuklu parcalarin 5 m'lik yukseklikleri
	_zem_say = dunya.sayac.yuklenen
	var y := {}
	var kl := {}
	for k: Vector2i in dunya.acik:
		var p: Dunya.Parca = dunya.acik[k]
		y[k.y * PN + k.x] = p.yuk
		kl[k.y * PN + k.x] = p.kaldirim
	g_zem = y
	g_kal = kl


func _saat_yog(h: float) -> float: # gunun saatine gore trafik
	var K := [0.0, .16, 5.0, .12, 6.5, .5, 8.0, 1.1, 9.5, .9, 16.0, .95, 17.5, 1.2, 19.5, 1.1, 21.5, .7, 24.0, .2]
	for i in range(0, K.size() - 2, 2):
		if h <= K[i + 2]:
			return lerpf(K[i + 1], K[i + 3], clampf((h - K[i]) / (K[i + 2] - K[i]), 0, 1))
	return .2


func _goster() -> void:
	if tram:
		tram.goster()
	if yaya:
		yaya.goster()
	_kok = _kok_yeni
	position = _kok
	yakin = _yakin_yeni
	for t in NT:
		var q: Array = _tam[t]
		for k in 6:
			var i: MultiMeshInstance3D = _mm[t][k]
			var kk: int = [0, 1, 2, 2, 1, 1][k]
			var n: int = q[kk * 2 + 1]
			if k == 3 and gece < .05:
				n = 0
			i.visible = n > 0
			if n == 0:
				continue
			var b: PackedFloat32Array = q[kk * 2]
			var m := i.multimesh
			var kap := int(b.size() / 16.0)
			if m.instance_count != kap:
				m.visible_instance_count = -1
				m.instance_count = kap
			m.buffer = b
			m.visible_instance_count = n


## Resim cekmeden once trafigi sn kadar ilerletir (sinama icin)
func isit(sn: float) -> void:
	bekle_bitsin()
	zemin_al()
	var dt := g_dt
	g_dt = 1.0 / 30.0
	for i in int(sn * 30.0):
		saat_s += g_dt
		_hesap()
	g_dt = dt


## Bisikletin carpismasi: daire (p, r) aracin icindeyse disari iter
func it(p: Vector2, r: float, y0: float) -> Array:
	var nr := Vector2.ZERO
	var hz := Vector2.ZERO
	for i in range(0, yakin.size(), 8):
		var dx := p.x - yakin[i]
		var dz := p.y - yakin[i + 1]
		var h := yakin[i + 4]
		if absf(dx) > h + 1.0 or absf(dz) > h + 1.0 or absf(yakin[i + 6] - y0) > 2.2:
			continue
		var u := Vector2(yakin[i + 2], yakin[i + 3])
		var w := Vector2(-u.y, u.x)
		var d := Vector2(dx, dz)
		var y := Vector2(d.dot(u), d.dot(w))
		var e := Vector2(h, yakin[i + 5])
		var c := y.clamp(-e, e)
		var g := y - c
		var L := g.length()
		if L >= r:
			continue
		if L < .0001: # merkez govdenin icinde: en yakin kenardan cikar
			var k := e - y.abs()
			if k.y < k.x:
				g = Vector2(0, signf(y.y) if y.y != 0 else 1.0)
				p += w * (g.y * (k.y + r))
			else:
				g = Vector2(signf(y.x) if y.x != 0 else 1.0, 0)
				p += u * (g.x * (k.x + r))
		else:
			g /= L
			p += (u * g.x + w * g.y) * (r - L)
		nr += u * g.x + w * g.y
		hz = u * yakin[i + 7]
	return [p, nr, hz]


# ------------------------------------------------------------ bundan sonrasi is parcaciginda calisir
func _hesap() -> void:
	var t0 := Time.get_ticks_usec()
	_kare += 1
	if g_mer.distance_to(_son_mer) > 260.0: # baska yere gidildi: bastan kur
		araclar.clear()
		_ic.clear()
		_ilk = 6
		_bm = Vector2(1e9, 1e9)
	_son_mer = g_mer
	_listele()
	if tram:
		tram.hesap(g_dt)
	for a in araclar:
		if (a.no + _kare) % 3 == 0:
			_karar(a, g_dt * 3.0)
	var i := 0
	while i < araclar.size():
		var a := araclar[i]
		_ilerle(a, g_dt)
		var u := Vector2(a.x - g_mer.x, a.z - g_mer.y).length()
		if u > YARICAP * (1.55 if g_kus else 1.12) or (a.bekle > 50.0 and a.uzak > 90.0) or a.bol.size() < 2 or (a.bekle > 14.0 and a.uzak > 60.0 and not _gorunur(a.x, a.z, a.uzak) and not a.bol[0].isik >= 0):
			_ic.erase(a)
			araclar[i] = araclar[-1]
			araclar.pop_back()
			continue
		i += 1
	_ekle()
	_tampon()
	sure_us = Time.get_ticks_usec() - t0
	if yaya:
		yaya.hesap(g_dt)


func _listele() -> void:
	_liste.clear()
	_hucre.clear()
	for a in araclar:
		var d := a.bol[0].d
		if _liste.has(d):
			(_liste[d] as Array).append(a)
		else:
			_liste[d] = [a]
		var h := int((a.x - SX) * .0625) * 4096 + int((a.z - SZ) * .0625)
		if _hucre.has(h):
			(_hucre[h] as Array).append(a)
		else:
			_hucre[h] = [a]


func _gorunur(x: float, z: float, uz: float) -> bool: # kameranin onunde ve goze carpacak yakinlikta mi
	if uz > (520.0 if g_kus else 270.0):
		return false
	return ((x - g_goz.x) * g_bak.x + (z - g_goz.z) * g_bak.z) > uz * .45


# --- ag yardimcilari
func _son_dugum(d: int) -> int:
	return bi[(d >> 1) * BI + (0 if d & 1 else 1)]


func _uc(d: int, k: int, son: bool) -> float: # kes (8) ya da dur (10) degeri, bagin basinda ya da sonunda
	return bf[(d >> 1) * BF + k + (1 if bool(d & 1) != son else 0)]


func _serit_say(d: int) -> int:
	return maxi(bi[(d >> 1) * BI + (4 if d & 1 else 3)], 1)


func _serit_yer(d: int, q: int) -> float: # serit ortasinin yanal yeri
	var e := (d >> 1) * BF
	var ters := d & 1
	if bi[(d >> 1) * BI + 5] & 1: # dar: ortadan
		var o := (bf[e + 2] + bf[e + 3]) * .5
		return -o if ters else o
	if ters:
		var w := (bf[e + 4] - bf[e + 2]) / maxi(bi[(d >> 1) * BI + 4], 1)
		return w * (q + .5) - bf[e + 4]
	var w2 := (bf[e + 3] - bf[e + 4]) / maxi(bi[(d >> 1) * BI + 3], 1)
	return bf[e + 4] + w2 * (q + .5)


func _kayma(d: int, s: float) -> float: # katilan yolun, ana yolun kenar seridine oturmasi icin saga kayma
	var a := kyb[d]
	var b := kyb[d + 1] - 1
	if s <= kyl[a * 2] - .1 or s >= kyl[b * 2] + .1:
		return 0.0
	while a < b - 1 and kyl[a * 2 + 2] < s:
		a += 1
	return lerpf(kyl[a * 2 + 1], kyl[a * 2 + 3], clampf((s - kyl[a * 2]) / maxf(kyl[a * 2 + 2] - kyl[a * 2], .01), 0, 1))


func _ortak(d: int, q: int, e: int, r: int) -> bool: # d'nin q. seridi ile e'nin r. seridi birlesiyor mu (fermuar)
	for i in range(ktb[d], ktb[d + 1]):
		if int(ktl[i * 6]) == e and int(ktl[i * 6 + 1]) == q and int(ktl[i * 6 + 2]) == r:
			return true
	return false


func _ekle_nokta(a: Arac, x: float, z: float, y: float, h: float, t: int) -> void:
	var n := a.X.size()
	var s := 0.0
	if n > 0:
		var dx := x - a.X[n - 1]
		var dz := z - a.Z[n - 1]
		var L := sqrt(dx * dx + dz * dz)
		if L < .02:
			return
		s = a.S[n - 1] + L
		if tram:
			var q := tram.kes(a.X[n - 1], a.Z[n - 1], a.Y[n - 1], x, z, y)
			for c in range(0, q.size(), 4):
				var sn := maxf(q[c + 3], .2)
				a.ray.append_array([a.S[n - 1] + L * q[c], q[c + 1], q[c + 2], minf((1.9 + a.hw * sqrt(maxf(1.0 - sn * sn, 0.0))) / sn, 9.0)])
	a.X.append(x)
	a.Z.append(z)
	a.Y.append(y)
	a.S.append(s)
	a.H.append(h)
	a.T.append(t)


## Bagin [b0, b1] arasini seride kaydirarak aracin yoluna ekler. o0 -> o1: serit degistirme (c0..c1 metreleri arasinda)
func _serit_ekle(a: Arac, d: int, o0: float, o1: float, b0: float, b1: float, c0: float, c1: float) -> void:
	var e := d >> 1
	var ters := d & 1
	var L := bf[e * BF]
	var h := bf[e * BF + 1]
	var hz := bf[e * BF + 5]
	var p0 := bi[e * BI + 2]
	var p1 := (bi[e * BI + BI + 2] if e + 1 < nbag else nt.size()) - 1
	var ad := -1 if ters else 1
	var k := p1 if ters else p0
	var son := p0 if ters else p1
	var kay := kyb[d + 1] > kyb[d]
	var deg := absf(o1 - o0) > .05 or kay
	var ilk := true
	while k != son:
		var A := k * 5
		var B := (k + ad) * 5
		var sa := L - nk[A + 4] if ters else nk[A + 4]
		var sb := L - nk[B + 4] if ters else nk[B + 4]
		if sb <= b0 and k + ad != son:
			k += ad
			continue
		if sa >= b1:
			break
		var lx := nk[B] - nk[A]
		var lz := nk[B + 1] - nk[A + 1]
		var g := maxf(sqrt(lx * lx + lz * lz), .001)
		var tx := lx / g
		var tz := lz / g
		var yt := (int(nt[k + ad]) if ters else int(nt[k])) & 7
		var kas := (int(nt[k + ad]) & 8) > 0 # sonraki nokta kasis
		var u0 := clampf((b0 - sa) / maxf(sb - sa, .001), 0, 1) if ilk else 0.0
		var u1 := clampf((b1 - sa) / maxf(sb - sa, .001), 0, 1)
		var n := maxi(1, ceili((u1 - u0) * g / 7.0)) if deg else 1
		for i in range(0 if ilk else 1, n + 1):
			var u := lerpf(u0, u1, float(i) / n)
			var s := lerpf(sa, sb, u)
			var o := o1
			if deg:
				o = lerpf(o0, o1, smoothstep(c0, c1, s))
				if kay:
					o += _kayma(d, s)
			var nx := -tz
			var nz := tx
			var ek := 1.0
			if i == n and u > .999 and k + ad != son: # kose: iki parcanin aciortayi
				var C := (k + ad + ad) * 5
				var mx := nk[C] - nk[B]
				var mz := nk[C + 1] - nk[B + 1]
				var mg := maxf(sqrt(mx * mx + mz * mz), .001)
				nx = -tz - mz / mg
				nz = tx + mx / mg
				var ng := sqrt(nx * nx + nz * nz)
				if ng > .3:
					nx /= ng
					nz /= ng
					ek = minf(1.0 / maxf(nx * -tz + nz * tx, .5), 1.6)
				else:
					nx = -tz
					nz = tx
			var f := clampf(((-o if ters else o) / h + 1.0) * .5, 0, 1)
			var yy := lerpf(lerpf(nk[A + 2], nk[A + 3], f), lerpf(nk[B + 2], nk[B + 3], f), u)
			_ekle_nokta(a, nk[A] + lx * u + nx * o * ek, nk[A + 1] + lz * u + nz * o * ek, yy, minf(hz, 4.7) if kas and i == n and u > .999 else hz, yt)
		ilk = false
		k += ad
	_tx = 0.0


func _yon_al(d: int, s: float) -> Vector2: # bagin s metresindeki gidis yonu
	var e := d >> 1
	var ters := d & 1
	var L := bf[e * BF]
	var p0 := bi[e * BI + 2]
	var p1 := (bi[e * BI + BI + 2] if e + 1 < nbag else nt.size()) - 1
	var q := L - s if ters else s
	var k := p0
	while k < p1 - 1 and nk[(k + 1) * 5 + 4] < q:
		k += 1
	var v := Vector2(nk[k * 5 + 5] - nk[k * 5], nk[k * 5 + 6] - nk[k * 5 + 1]).normalized()
	return -v if ters else v


## Yolun son noktasindan (yon t0) verilen noktaya (yon t1) yumusak donus
func _egri(a: Arac, P1: Vector2, y1: float, t0: Vector2, t1: Vector2, hz: float, tur: int, geri: bool) -> void:
	var n0 := a.X.size() - 1
	var P0 := Vector2(a.X[n0], a.Z[n0])
	var y0 := a.Y[n0]
	var L := P0.distance_to(P1)
	if L < .6:
		return
	var k := maxf(L * .39, 5.0) if geri else L * lerpf(.33, .40, clampf(1.0 - t0.dot(t1), 0, 1))
	var A := P0 + t0 * k
	var B := P1 - t1 * k
	var n := clampi(ceili(L / 2.0), 2, 9) if absf(t0.cross(P1 - P0)) > .12 or t0.dot(t1) < .995 else 1
	for i in range(1, n):
		var p := P0.bezier_interpolate(A, B, P1, float(i) / n)
		_ekle_nokta(a, p.x, p.y, lerpf(y0, y1, float(i) / n), hz, tur)


## Bagin sonunda ne yapilacagini secer: [bag1, bag2, bag3, donus]
func _hamle(a: Arac, d: int) -> int:
	var b := hb[d]
	var s := hb[d + 1]
	if b == s:
		return -1
	var t := 0.0
	var W := PackedFloat32Array()
	for i in range(b, s):
		var q := i * HI
		var e := hl[q]
		for k in range(1, 5):
			if hl[q + k] >= 0:
				e = hl[q + k]
		var w := float(hl[q + 6])
		if a.tip >= 5: # buyuk arac dar sokaga girmez
			var by := bi[(e >> 1) * BI + 5]
			if (by & 1) and (a.tip != 5):
				w *= .004
			if hl[q + 5] == 3 or (a.tip == 6 and not (by & 8)):
				w *= .002
			elif a.tip >= 6 and hl[q + 5] != 1 and mini(_serit_say(d), _serit_say(e)) < 2: # uzun arac tek seritli yola donerken karsi seride tasar
				w *= .01
		W.append(w)
		t += w
	var r := _rs.randf() * t
	for i in W.size():
		r -= W[i]
		if r <= 0.0:
			return b + i
	return s - 1


## Yolu, aracin bulundugu bagi ve sonrakini kapsayacak kadar uzatir
func _uzat(a: Arac) -> bool:
	var uz_g := bf[(a.bol[0].d >> 1) * BF + 5] * 3.2 # bu bagin otesinde de fren yolu kadar yol belli olmali
	while a.bol.size() < 3 or (a.bol.size() < 7 and (a.S[-1] - a.s < 75.0 or a.S[-1] - minf(a.bol[0].s1, a.S[-1]) < uz_g)):
		var b: Bol = a.bol[-1]
		var m := b.ham if b.ham > -2 else _hamle(a, b.d)
		if m < 0:
			return false
		var q := m * HI
		var ara := PackedInt32Array() # arada gecilen kisa baglar ve son bag
		for i in 5:
			if hl[q + i] >= 0:
				ara.append(hl[q + i])
		b.don = hl[q + 5]
		var L := bf[(b.d >> 1) * BF]
		var n := _serit_say(b.d)
		var sn := ara[-1]
		var ms := _serit_say(sn)
		var ham2 := _hamle(a, sn)
		var ist := -1 # sonraki yol kisaysa orada gereken serit
		var hzl := bf[(b.d >> 1) * BF + 5]
		var hizli := hzl > 18.0 # cevre yolu, sehir disi bolunmus yol: serit isi cok onceden halledilir
		if ms > 1 and ham2 >= 0 and bf[(sn >> 1) * BF] < (500.0 if hizli else 75.0):
			ist = hl[ham2 * HI + 7] if hl[ham2 * HI + 7] == hl[ham2 * HI + 8] else -1
		var qa := hl[q + 7] # bu yone hangi seritlerden gidilir
		var qb := hl[q + 8]
		var qk := hl[q + 9] - qa # karsidaki serit = bu serit + qk
		b.q1 = clampi(b.q0 if ist < 0 else ist - qk, qa, qb)
		if qb > qa and ist < 0 and bf[(b.d >> 1) * BF] - b.u0 > 60.0: # seritler dengeli dolsun: daha bos olana gecer
			var say := PackedInt32Array()
			say.resize(n + 1)
			for o: Arac in _liste.get(b.d, []):
				if o != a:
					say[mini(o.bol[0].q1, n)] += 1
			for y in range(qa, qb + 1):
				if say[y] + (2 if hizli else 1) < say[b.q1] and (not hizli or absi(y - b.q0) < 2):
					b.q1 = y
		var o0 := _serit_yer(b.d, b.q0)
		var o1 := _serit_yer(b.d, b.q1)
		b.isik = bi[(b.d >> 1) * BI + (6 if b.d & 1 else 7)]
		b.kav = false
		b.gec = PackedInt32Array([_son_dugum(b.d)])
		# bagin sonundaki kesme payi
		var k1 := _pay_son(b.d, ara[0], o1, 0)
		var son := maxf(L - k1, b.u0 + .5)
		var bas := b.u0
		var uz := son - bas
		var gl := clampf(bf[(b.d >> 1) * BF + 5] * 2.6, 16.0, 46.0)
		var c1 := son - minf(uz * .25, 28.0)
		var c0 := maxf(c1 - gl, bas + uz * .04)
		if hizli and uz > 150.0 and b.q0 != b.q1: # degistirme yeri yola yayilir, boyu hiza gore uzar
			gl = minf(hzl * 3.4 * absi(b.q1 - b.q0), uz * .55)
			c1 = son - 28.0 - (uz - gl - 40.0) * .85 * fposmod(a.no * .618, 1.0)
			c0 = c1 - gl
		if a.bol.size() == 1 and a.X.is_empty():
			b.s0 = 0.0
		_serit_ekle(a, b.d, o0, o1, bas, son, c0, c1)
		if a.X.is_empty():
			return false
		b.s1 = a.S[-1]
		b.ds0 = b.s0 + c0 - bas
		b.ds1 = b.s0 + c1 - bas
		b.dur = b.s1 - maxf(_uc(b.d, 10, true) - k1, 0.0)
		if b.dur < b.s0:
			b.dur = b.s0
		# kavsagin ici
		var d0 := b.d
		var qo := b.q1
		var no_ := n
		for i in ara.size():
			var e := ara[i]
			var dn := _son_dugum(d0)
			if dt_[dn] & 1:
				b.kav = true
			var me := _serit_say(e)
			var qe := 0 if b.don == 0 or b.don == 3 else (me - 1 if b.don == 2 else clampi(me - no_ + qo, 0, me - 1))
			if e == sn:
				qe = clampi(b.q1 + qk, 0, me - 1)
				if ist >= 0 and b.don != 1:
					qe = ist
			var oe := _serit_yer(e, qe)
			var kb := _pay_bas(d0, e, oe)
			var t0 := _yon_al(d0, bf[(d0 >> 1) * BF] - .3)
			var t1 := _yon_al(e, kb)
			var Le := bf[(e >> 1) * BF]
			# giris noktasi: gecici yola yaz, egriden sonra ekle
			var g := Arac.new()
			_serit_ekle(g, e, oe, oe, kb, minf(kb + .4, Le), 0, 1)
			if g.X.is_empty():
				return false
			_egri(a, Vector2(g.X[0], g.Z[0]), g.Y[0], t0, t1, minf(bf[(d0 >> 1) * BF + 5], bf[(e >> 1) * BF + 5]), maxi(a.T[-1], g.T[0]) if a.T[-1] > 0 and g.T[0] > 0 else 0, b.don == 3 and ara.size() == 1)
			_ekle_nokta(a, g.X[0], g.Z[0], g.Y[0], bf[(e >> 1) * BF + 5], g.T[0])
			if i < ara.size() - 1: # aradaki kisa bag
				var ks := _pay_son(e, ara[i + 1], oe, i + 1)
				if Le - ks > kb + .4:
					_serit_ekle(a, e, oe, oe, kb, Le - ks, 0, 1)
				b.gec.append(_son_dugum(e))
				d0 = e
				qo = qe
				no_ = me
			else:
				var y := Bol.new()
				y.d = e
				y.ham = ham2
				y.q0 = qe
				y.q1 = qe
				y.u0 = kb
				y.s0 = a.S[-1]
				a.bol.append(y)
	_hizla(a)
	return true


func _pay_son(d: int, e: int, o: float, _i: int) -> float: # bagin sonunda donuse ayrilan boy
	var L := bf[(d >> 1) * BF]
	var k := _uc(d, 8, true)
	var gd := bi[(d >> 1) * BI + 5] & 2
	var ge := bi[(e >> 1) * BI + 5] & 2
	if gd and not ge:
		return minf(4.5, L * .4)
	if k < 2.0: # duz devam: serit kaymasi varsa yumusat
		k = maxf(k, minf(absf(o - _serit_yer(e, mini(_serit_say(e) - 1, 0 if o < 0 else _serit_say(e) - 1))) * 4.0, L * .4))
	return minf(k, L * .45)


func _pay_bas(d: int, e: int, o: float) -> float:
	var L := bf[(e >> 1) * BF]
	var k := _uc(e, 8, false)
	var gd := bi[(d >> 1) * BI + 5] & 2
	var ge := bi[(e >> 1) * BI + 5] & 2
	if ge and not gd:
		return minf(4.5, L * .4)
	if k < 2.0:
		k = maxf(k, minf(absf(o - _serit_yer(d, mini(_serit_say(d) - 1, 0 if o < 0 else _serit_say(d) - 1))) * 4.0, L * .4))
	return minf(k, L * .45)


## Yolun egriligine gore hiz siniri ve onceden yavaslama
func _hizla(a: Arac) -> void:
	var n := a.X.size()
	for i in range(1, n - 1):
		var ax := a.X[i] - a.X[i - 1]
		var az := a.Z[i] - a.Z[i - 1]
		var bx := a.X[i + 1] - a.X[i]
		var bz := a.Z[i + 1] - a.Z[i]
		var la := sqrt(ax * ax + az * az)
		var l2 := sqrt(bx * bx + bz * bz)
		var c := absf(atan2(ax * bz - az * bx, ax * bx + az * bz))
		if c > .02:
			a.H[i] = minf(a.H[i], maxf(sqrt(2.3 * clampf((la + l2) * .5, 1.0, 9.0 + maxf(.25 - c, 0.0) * 160.0) / c), 2.4)) # hafif kivrimda noktalar seyrek de olsa gercek yaricap
	for i in range(n - 2, -1, -1):
		a.H[i] = minf(a.H[i], sqrt(a.H[i + 1] * a.H[i + 1] + 3.2 * (a.S[i + 1] - a.S[i])))


## Aracin yolundaki s metresi: _px _pz _py _pt; k: aramaya baslanacak parca, donus: bulunan parca
func _yer(a: Arac, s: float, k: int) -> int:
	var n := a.S.size()
	k = clampi(k, 0, n - 2)
	while k < n - 2 and a.S[k + 1] < s:
		k += 1
	while k > 0 and a.S[k] > s:
		k -= 1
	var u := clampf((s - a.S[k]) / maxf(a.S[k + 1] - a.S[k], .001), 0, 1)
	_px = a.X[k] + (a.X[k + 1] - a.X[k]) * u
	_pz = a.Z[k] + (a.Z[k + 1] - a.Z[k]) * u
	_py = a.Y[k] + (a.Y[k + 1] - a.Y[k]) * u
	_pt = a.T[k]
	return k


func _zemin(x: float, z: float, yok: float) -> float: # yuklu parcada arazinin tam yuksekligi
	var i := int((x - SX) / PB)
	var j := int((z - SZ) / PB)
	var g: Variant = g_zem.get(j * PN + i)
	if g == null:
		return yok
	var y: PackedFloat32Array = g
	var fx := (x - SX - i * PB) * .2 + 1.0
	var fz := (z - SZ - j * PB) * .2 + 1.0
	var a := int(fx)
	var b := int(fz)
	var u := fx - a
	var w := fz - b
	var k := b * 99 + a
	if u + w <= 1.0:
		return y[k] + u * (y[k + 1] - y[k]) + w * (y[k + 99] - y[k])
	return y[k + 100] + (1.0 - u) * (y[k + 99] - y[k + 100]) + (1.0 - w) * (y[k + 1] - y[k + 100])


static func _idm(v: float, v0: float, ara: float, vo: float) -> float: # Akilli Surucu Modeli
	var ist := S0 + maxf(0.0, v * 1.15 + v * (v - vo) / (2.0 * sqrt(A0 * FR)))
	var o := v / maxf(v0, .5)
	return A0 * (1.0 - o * o * o * o - (ist / maxf(ara, .15)) * (ist / maxf(ara, .15)))


static func _birles(v: float, v0: float, d0: float, g: float, vo: float) -> float: # d0 metre sonra ayni seride girecegim arac: oraya varinca arkasinda yer kalsin
	if d0 < 2.0 or v < 1.0:
		return maxf(_idm(v, v0, maxf(g, d0 * .5 + .2), vo), -6.0)
	var T := d0 / v
	return clampf(2.0 * (g + (vo - v) * T - S0 - minf(v, vo + 1.0) * .8) / (T * T), -3.6, A0)


func isik_rengi(i: int) -> int: # 0 yesil, 1 sari, 2 kirmizi
	var u := fposmod(saat_s - ev[i * 3 + 1], ev[i * 3])
	return 0 if u < ev[i * 3 + 2] else (1 if u < ev[i * 3 + 2] + 3.0 else 2)


func _karar(a: Arac, dt: float) -> void:
	var b := a.bol[0]
	var u := a.s - b.s0
	var v := a.v
	var hs := a.H[clampi(a.ka, 0, a.H.size() - 1)]
	if a.ka + 1 < a.H.size(): # onundeki noktanin siniri
		var ds := maxf(a.S[a.ka + 1] - a.s - a.da, 0.0)
		hs = minf(hs, sqrt(a.H[a.ka + 1] * a.H[a.ka + 1] + 3.2 * ds))
	var v0 := maxf(hs * a.huy * (1.0 - .2 * g_isl), 1.2)
	var iv := A0 * (1.0 - pow(v / v0, 4.0)) if v < v0 else maxf(-(v - v0) * 1.3, -3.5)
	a.engel = null
	# yerini ayirdigi halde giremeyen, ayirdigi yeri geri verir
	var onde := b.dur - a.s - a.hl
	if b.izin and (b.kav or b.isik >= 0) and onde > -.3:
		var birak := a.bekle > 2.0 and onde > .3
		if b.isik >= 0 and not birak:
			var r := isik_rengi(b.isik)
			if r == 1: # sari: rahatca durabilen durur
				birak = onde > v * v / 6.0 + v * .3
			elif r == 2:
				birak = onde > v * v / 9.0 or v < 2.5
		if birak:
			b.izin = false
			a.bol[1].izin = false
			if a.cikis >= 0.0:
				a.cikis = -1.0
				_ic.erase(a)
	# --- ondeki arac: ayni bagda
	var en := 1e9
	var lid: Arac = null
	var ln := _serit_araligi(a, b)
	var hd := a.bol[1].d
	for o: Arac in _liste[b.d]:
		if o == a:
			continue
		var ob := o.bol[0]
		var fa := (o.s - ob.s0 + ob.u0) - (u + b.u0)
		if fa < 0.0 or (fa == 0.0 and o.no > a.no):
			continue
		if o.bol[1].d != hd and o.s - o.hl > ob.s1 + 3.0: # kavsakta baska yone sapti
			continue
		var lo := _serit_araligi(o, ob)
		if lo.x > ln.y or lo.y < ln.x: # ayri seritteler; birazdan biri otekinin seridine gececekse yer acilir
			var d0 := 1e9
			if b.q0 != b.q1 and a.s < b.ds0 - 8.0 and mini(b.q0, b.q1) <= lo.y and maxi(b.q0, b.q1) >= lo.x:
				d0 = b.ds0 - a.s
			if ob.q0 != ob.q1 and o.s < ob.ds0 - 8.0 and mini(ob.q0, ob.q1) <= ln.y and maxi(ob.q0, ob.q1) >= ln.x:
				d0 = minf(d0, ob.ds0 - o.s)
			if d0 < 12.0 + v * 3.0 and fa - o.hl - a.hl < v + 10.0:
				iv = minf(iv, _birles(v, v0, d0, fa - o.hl - a.hl, o.v))
			continue
		var g := fa - o.hl - a.hl
		if g < en:
			en = g
			lid = o
			var x := _idm(v, v0, g, o.v)
			if g < .5 and absf((o.z - a.z) * a.ux - (o.x - a.x) * a.uz) > a.hw + o.hw - .1: # yan yanalar, seritleri birlesiyor: yumusakca yol ver
				x = maxf(x, -2.4)
			if x < iv:
				iv = x
				a.engel = o
	a.ist = maxf(a.ist - dt, 0.0)
	if lid and lid.ist > 0.0 and en < 3.2 and v < .1 and a.geri <= 0.0: # ondeki geri cekilmek istiyor
		var m := _geri_yer(a)
		if m > 1.2:
			a.geri = m
		else:
			a.ist = 1.0
	# --- sonraki baglardaki son arac
	if en > 1e8:
		for i in range(1, a.bol.size()):
			var c := a.bol[i]
			var yo := c.s0 - a.s
			if yo > v * 4.0 + 25.0:
				break
			var bul := false
			for o: Arac in _liste.get(c.d, []):
				if o == a:
					continue
				var ob := o.bol[0]
				var lo := _serit_araligi(o, ob)
				if lo.x > c.q0 or lo.y < c.q0:
					continue
				var g := yo + (o.s - ob.s0 + ob.u0 - c.u0) - o.hl - a.hl
				if g < en and g > -a.hl * 2.0:
					en = g
					lid = o
					bul = true
					var x := _idm(v, v0, g, o.v)
					if x < iv:
						iv = x
						a.engel = o
			if bul:
				break
	# --- fermuar: seridini paylasan yoldaki onundeki arac
	for i in 2:
		var c := a.bol[i]
		if ktb[c.d] == ktb[c.d + 1]:
			continue
		var sm := a.s - c.s0 + c.u0 # benim o bagdaki yerim
		for k in range(ktb[c.d], ktb[c.d + 1]):
			var o6 := k * 6
			var q := int(ktl[o6 + 1])
			if (i == 0 and (q < ln.x or q > ln.y)) or (i == 1 and q != c.q0) or sm > ktl[o6 + 4] or sm < ktl[o6 + 3] - v * 3.0 - 14.0:
				continue
			for o: Arac in _liste.get(int(ktl[o6]), []):
				var ob := o.bol[0]
				var lo := _serit_araligi(o, ob)
				if o == a or lo.x > int(ktl[o6 + 2]) or lo.y < int(ktl[o6 + 2]):
					continue
				var so := o.s - ob.s0 + ob.u0 + ktl[o6 + 5]
				var d0 := ktl[o6 + 3] - sm - a.hl # ortak yere kadar yan yana gidilebilir
				var fark := so - sm
				var d9 := ktl[o6 + 3] - so - o.hl
				if d0 > 10.0 and d9 > 10.0: # ikisi de uzakta: once varacak olan onde
					fark += (o.v - v) * (1.6 if minf(bf[(c.d >> 1) * BF + 5], bf[(int(ktl[o6]) >> 1) * BF + 5]) < 14.0 or maxf(bf[(c.d >> 1) * BF + 5], bf[(int(ktl[o6]) >> 1) * BF + 5]) < 18.0 else minf(d0, d9) / maxf(maxf(v, o.v), 6.0) + 1.6)
				if fark < 0.0 or (fark == 0.0 and o.no > a.no) or so - o.hl > ktl[o6 + 4] + 1.0:
					continue
				var g := so - sm - o.hl - a.hl
				var x := _birles(v, v0, d0, g, o.v) if d0 > 0.0 else _idm(v, v0, g, o.v)
				if x < iv:
					iv = x
					a.engel = o
			if ktl[o6 + 3] - ktl[o6 + 5] > 30.0:
				continue
			for o in _ic: # ortak yer kavsagin hemen ardindaysa kavsaktan o yola cikmakta olanlar da gorulur
				if o == a or o.bol.size() < 2 or o.bol[1].d != int(ktl[o6]) or o.bol[1].q0 != int(ktl[o6 + 2]) or o.bol[0].d == c.d:
					continue
				var ob := o.bol[1]
				var so := o.s - ob.s0 + ob.u0 + ktl[o6 + 5]
				var d0 := ktl[o6 + 3] - sm - a.hl
				var fark := so - sm
				if d0 > 10.0 and ktl[o6 + 3] - so - o.hl > 10.0:
					fark += (o.v - v) * 1.6
				if fark < 0.0 or (fark == 0.0 and o.no > a.no):
					continue
				var g := so - sm - o.hl - a.hl
				var x := _birles(v, v0, d0, g, o.v) if d0 > 0.0 else _idm(v, v0, g, o.v)
				if x < iv:
					iv = x
					a.engel = o
	# --- kavsaklar: bu bagin ve sonrakinin sonu
	var kal := 1e9 # gecilmesine izin olmayan dur cizgisine kalan
	for i in 2:
		var c := a.bol[i]
		if c.izin:
			continue
		var m := c.dur - a.s - a.hl
		if m > v * v / (2.0 * FR) + v * .8 + 7.0:
			break
		if lid and lid.bol[0].d == c.d and not lid.bol[0].izin and lid.s + lid.hl < lid.bol[0].dur + 3.0: # ondeki girmeden arkadaki siraya girmez
			break
		if _gecebilir(a, i, m):
			continue
		kal = m
		iv = minf(iv, _idm(v, v0, m + S0 - .4, 0.0))
		break
	# --- tramvay yolu: tramvay geliyorsa ya da raylarin otesinde yer yoksa raydan once durur
	if tram and not a.ray.is_empty():
		var m := _raylar(a, v, en, lid, kal)
		if m < 1e8:
			kal = minf(kal, m)
			iv = minf(iv, _idm(v, v0, m + S0 - .4, 0.0))
	# --- yolun ustundekiler: kesisen arac, bisiklet
	if a.uzak < 260.0:
		iv = _engeller(a, v, v0, iv, kal)
	a.iv = clampf(iv, -8.0, A0)
	if v < .25 and a.iv < .3:
		a.bekle += dt
	elif v > 1.5:
		a.bekle = 0.0
	# --- sinyal
	a.sin = 0
	if b.don != 1 and b.s1 - a.s < 38.0:
		a.sin = 4 if b.don == 2 else 2
	elif b.q0 != b.q1 and a.s > b.ds0 - 12.0 and a.s < b.ds1 - 4.0:
		a.sin = 4 if b.q1 > b.q0 else 2


## Durmasi gereken ray cizgisine kalan yol; gecebiliyorsa 1e9
## Burnu raylara kac metre kala durmali: on koseler hicbir raya 1.95 m'den yakin olmasin (ray orada kivrilabilir)
func _ray_pay(a: Arac, S: float) -> float:
	var k := a.ka
	var q := a.kb
	var son := 1.6
	var f := 14.0
	var bos := false
	while f > 1.6: # uzaktan yaklasir
		k = _yer(a, S - f - a.hl + a.da, k)
		var x := _px
		var z := _pz
		q = _yer(a, S - f - a.hl - a.db, q)
		var ux := x - _px
		var uz := z - _pz
		var g := maxf(sqrt(ux * ux + uz * uz), .01)
		ux /= g
		uz /= g
		x += ux * (a.hl - a.da)
		z += uz * (a.hl - a.da)
		var deg := false
		for y: float in [-a.hw, 0.0, a.hw]:
			if tram.ray_bul(x - uz * y, z + ux * y, 1.95).size() > 0:
				deg = true
				break
		if deg and bos: # ilk degdigi yer
			son = f + .4
			break
		bos = bos or not deg
		f -= .4
	return son


## Verev geciste ortasindan gecmedigi ama govdesiyle yaladigi komsu ray da listeye girer: orada da tramvaya yol verilir
func _ray_yan(a: Arac) -> void:
	var son := a.ray[0] + a.ray[3]
	var L := []
	var var_ := {}
	for c in range(0, a.ray.size(), 4):
		if a.ray[c] - a.ray[c + 3] - son <= a.hl * 2.0 + 1.5:
			son = maxf(son, a.ray[c] + a.ray[c + 3])
			var_[int(a.ray[c + 1])] = true
		L.append([a.ray[c], a.ray[c + 1], a.ray[c + 2], a.ray[c + 3]])
	var yeni := {} # parca -> [ilk, son, en yakin yanal, orada S, t]
	var k := a.ka
	var s := a.ray[0] - a.ray[3] - a.hl
	while s < son + a.hl:
		k = _yer(a, s, k)
		var q := tram.ray_bul(_px, _pz, 1.6 + a.hw)
		for c in range(0, q.size(), 3):
			var p := int(q[c])
			if var_.has(p):
				continue
			var y := absf(q[c + 2])
			if not yeni.has(p):
				yeni[p] = [s, s, y, s, q[c + 1]]
				continue
			var e: Array = yeni[p]
			e[1] = s
			if y < float(e[2]):
				e[2] = y
				e[3] = s
				e[4] = q[c + 1]
		s += 1.0
	if yeni.is_empty():
		return
	for p: int in yeni:
		var e: Array = yeni[p]
		L.append([float(e[3]), p + .5, float(e[4]), minf((float(e[1]) - float(e[0])) * .5 + a.hl + .4, 9.0)])
	L.sort_custom(func(m: Array, n: Array) -> bool: return m[0] < n[0])
	a.ray.clear()
	for e: Array in L:
		a.ray.append_array(e)


func _raylar(a: Arac, v: float, en: float, lid: Arac, kal: float) -> float:
	while a.ray.size() > 0 and a.ray[0] + a.ray[3] < a.s - a.hl:
		a.ray = a.ray.slice(4)
	if a.ray.is_empty():
		return 1e9
	var on := a.s + a.hl
	if a.ray[1] == floorf(a.ray[1]) and a.ray[0] - on < 45.0: # yaklasinca pay tam olculur (.5: olculdu)
		a.ray[3] = _ray_pay(a, a.ray[0])
		a.ray[1] += .5
		_ray_yan(a)
	var m := a.ray[0] - a.ray[3] - on
	if m < -.6 or m < v * v / 8.4 - .4 or m > v * v / (2.0 * FR) + v * .8 + 8.0: # raylarda, duramaz ya da daha uzak
		return 1e9
	var son := a.ray[0] + a.ray[3]
	var dolu := tram.kapali_mi(int(a.ray[1]), a.ray[2])
	for c in range(4, a.ray.size(), 4):
		if a.ray[c] - a.ray[c + 3] - son > a.hl * 2.0 + 1.5: # arada durulabilir
			break
		son = maxf(son, a.ray[c] + a.ray[c + 3])
		dolu = dolu or tram.kapali_mi(int(a.ray[c + 1]), a.ray[c + 2])
	if dolu:
		return m
	var cik := son + a.hl * 2.0 + .6 - on # burnun raylari bosaltmak icin gidecegi yol
	if lid and en + maxf(lid.v - .6, 0.0) * 2.5 < cik + 1.0:
		return m
	if kal < cik and kal > m:
		return m
	for i in 2:
		var c := a.bol[i]
		var k := c.dur - on
		if not c.izin and (c.kav or c.isik >= 0) and k > m and k < cik and not _gecebilir(a, i, k):
			return m
	return 1e9


func _serit_araligi(a: Arac, b: Bol) -> Vector2i:
	if b.q0 == b.q1 or a.s > b.ds1 - 3.0:
		return Vector2i(b.q1, b.q1)
	if a.s < b.ds0 - 8.0:
		return Vector2i(b.q0, b.q0)
	return Vector2i(mini(b.q0, b.q1), maxi(b.q0, b.q1))


## a araci i. baginin sonundaki kavsaga girebilir mi; girebilirse yerini ayirir. kal: dur cizgisine kalan
func _gecebilir(a: Arac, i: int, kal: float) -> bool:
	var b := a.bol[i]
	if b.kav or b.isik >= 0:
		if not _bos_mu(a, i, kal):
			return false
		# kavsaktan cikinca sigacak yer yoksa (kisa ara yol) sonraki kavsak da simdiden bos olmali
		var c := a.bol[i + 1]
		if i == 0 and c.kav and not c.izin and c.dur - c.s0 < a.hl * 2.0 + 1.0:
			if not _bos_mu(a, 1, c.dur - a.s - a.hl):
				return false
			c.izin = true
			a.cikis = a.bol[2].s0 + 1.0
		else:
			a.cikis = maxf(a.cikis, c.s0 + 1.0)
		if not _ic.has(a):
			_ic.append(a)
	b.izin = true
	return true


func _bos_mu(a: Arac, i: int, kal: float) -> bool:
	var b := a.bol[i]
	var c := a.bol[i + 1]
	if b.isik >= 0:
		var e := b.isik * 3
		var u := fposmod(saat_s - ev[e + 1], ev[e])
		var ye := ev[e + 2]
		if u > ye + 3.0 or (u > ye and kal > a.v * a.v / 6.0) or (u <= ye and u + kal / maxf(a.v, 3.0) > ye + 2.4):
			return false
	if not b.kav:
		return true
	# cikista yer var mi: oradaki kuyruk ve icerideki ayni yere gidenler
	var yer := 1e9
	for o: Arac in _liste.get(c.d, []):
		if o != a and o.v < 2.0 and o.bol[0].q0 == c.q0:
			yer = minf(yer, o.s - o.bol[0].s0 + o.bol[0].u0 - c.u0 - o.hl)
	if yer < 60.0:
		for o in _ic:
			if o != a and o.bol[0].d != c.d and o.bol.size() > 1 and o.bol[1].d == c.d and o.bol[1].q0 == c.q0:
				yer -= o.hl * 2.0 + 2.0
		if yer < a.hl * 2.0 + 1.6:
			a.neden = a
			return false
	# kavsagin icindekiler
	var kt_var := ktb[b.d] < ktb[b.d + 1]
	for o in _ic:
		if o == a or absf(o.x - a.x) > 160.0 or absf(o.z - a.z) > 160.0:
			continue
		if _bana_takili(o, a): # icerideki, cizgide bekleyen benim burnuma takilmis: once ben cikarim
			continue
		var od := o.bol[0].d
		if od == a.bol[0].d or od == b.d or (o.bol[1].d == b.d and o.s - o.hl < o.bol[1].s0) or (kt_var and _ortak(b.d, b.q1, od, o.bol[0].q1)):
			continue
		if _kesisir(a, maxf(b.dur - 9.0, a.s), c.s0 + 2.0, o, o.s - o.hl, maxf(o.cikis, o.s)):
			a.neden = o
			return false
	if b.isik >= 0 and not (bi[(c.d >> 1) * BI + 5] & 2): # isikli gobege giren, yesilde de halkadakine yol verir
		return true
	# yaklasanlar: yolu daha onemli olana ve cok beklemis olana yol ver
	var r0 := bf[(b.d >> 1) * BF + 6]
	var bos := (4.2 if a.bekle < 8.0 else (2.4 if a.bekle < 16.0 else 1.0)) + clampf(kal, 0.0, 60.0) / maxf(a.v, 4.0) # kendisinin de oraya varmasi zaman alir
	for n in b.gec:
		for q in range(lb[n], lb[n + 1]):
			var e := ll[q]
			if e == b.d:
				continue
			var ust := bf[(e >> 1) * BF + 6] > r0 + .4
			for o: Arac in _liste.get(e, []):
				if o != a and _yaklasan(a, b, c.s0 + 2.0, o, 0, ust, r0, bos, kt_var):
					return false
			if ust and bf[(e >> 1) * BF] < 30.0: # kisa ara yol (gobek dilimi): bir gerisindekiler de geliyor
				var g := _son_dugum(e ^ 1)
				for q2 in range(lb[g], lb[g + 1]):
					for o: Arac in _liste.get(ll[q2], []):
						if o != a and o.bol.size() > 2 and o.bol[1].d == e and _yaklasan(a, b, c.s0 + 2.0, o, 1, ust, r0, bos, kt_var):
							return false
	return true


## o duruyor ve onundeki zincir (en cok dort arac) a'ya dayaniyor
func _bana_takili(o: Arac, a: Arac) -> bool:
	for q in 4:
		if o.v > .1 or o.bekle < 3.0 or not o.engel:
			return false
		if o.engel == a:
			return true
		o = o.engel
	return false


## o, a'nin girecegi kavsaga once varacak ve yollari kesisiyor
func _yaklasan(a: Arac, b: Bol, son: float, o: Arac, i: int, ust: bool, r0: float, bos: float, kt_var: bool) -> bool:
	var ob := o.bol[i]
	if ob.izin or (ob.isik >= 0 and isik_rengi(ob.isik) != 0) or (kt_var and _ortak(b.d, b.q1, ob.d, ob.q0 if i == 0 else ob.q1)):
		return false
	var m := ob.dur - o.s - o.hl
	if m < -3.0:
		return false
	if (ust and (o.v > .8 or i == 1 and o.bol[0].izin and o.bekle < 6.0) and m / maxf(o.v, 2.5) < bos) or (r0 < 6.9 and o.bekle > 9.0 and o.bekle > a.bekle + 4.0 and m < 6.0):
		if _kesisir(a, b.dur, son, o, ob.dur, o.bol[i + 1].s0 + 2.0):
			a.neden = o
			return true
	return false


## a yolunda ilerlerken o'nun simdiki kutusuna kac metre sonra deger (degmezse 1e9)
func _deger(a: Arac, o: Arac, uz: float) -> float:
	var k := a.ka
	var q := a.kb
	var f := .3
	while f < uz:
		k = _yer(a, a.s + a.da + f, k)
		var x := _px
		var z := _pz
		q = _yer(a, a.s - a.db + f, q)
		var ux := x - _px
		var uz_ := z - _pz
		var g := maxf(sqrt(ux * ux + uz_ * uz_), .01)
		ux /= g
		uz_ /= g
		var dx := o.x - (x - ux * a.da - uz_ * a.kay)
		var dz := o.z - (z - uz_ * a.da + ux * a.kay)
		var c := absf(ux * o.ux + uz_ * o.uz)
		var s := absf(ux * o.uz - uz_ * o.ux)
		if absf(dx * ux + dz * uz_) < a.hl + o.hl * c + o.hw * s and absf(-dx * uz_ + dz * ux) < a.hw + o.hl * s + o.hw * c \
				and absf(dx * o.ux + dz * o.uz) < o.hl + a.hl * c + a.hw * s and absf(-dx * o.uz + dz * o.ux) < o.hw + a.hl * s + a.hw * c:
			return f
		f += .45
	return 1e9


func _kesisir(a: Arac, a0: float, a1: float, o: Arac, o0: float, o1: float) -> bool: # iki yolun verilen araliklari birbirine degiyor mu
	var P := PackedFloat32Array()
	var k := o.kb
	var n := clampi(ceili((o1 - o0) / 2.2), 1, 44)
	var ex0 := 1e9 # o'nun yolu: x z y
	var ex1 := -1e9
	var ez0 := 1e9
	var ez1 := -1e9
	for i in n + 1:
		k = _yer(o, lerpf(o0, o1, float(i) / n), k)
		if (_px - a.x) * (_px - a.x) + (_pz - a.z) * (_pz - a.z) < 3.0: # o benim arkamda, yolunun ustundeyim: beni bekler
			return false
		P.append(_px)
		P.append(_pz)
		P.append(_py)
		ex0 = minf(ex0, _px)
		ex1 = maxf(ex1, _px)
		ez0 = minf(ez0, _pz)
		ez1 = maxf(ez1, _pz)
	k = a.ka
	n = clampi(ceili((a1 - a0) / 2.2), 1, 44)
	var w := a.hw + o.hw + .5 + (.4 if a.tip == 6 or o.tip == 6 else 0.0)
	if a.hl > 3.6 and a.bol[0].don != 1 or o.hl > 3.6 and o.bol[0].don != 1: # donen uzun aracin burnu yan seride tasar
		w += .85
	w *= w
	for i in n + 1:
		k = _yer(a, lerpf(a0, a1, float(i) / n), k)
		if _px < ex0 - 3.2 or _px > ex1 + 3.2 or _pz < ez0 - 3.2 or _pz > ez1 + 3.2:
			continue
		for j in range(0, P.size(), 3):
			var dx := P[j] - _px
			var dz := P[j + 1] - _pz
			if dx * dx + dz * dz < w and absf(P[j + 2] - _py) < 3.0:
				return true
	return false


## Aracin on tamponunun gelecekte gececegi yerler: 1.5 m'de bir x z y
func _onu(a: Arac, bak: float) -> PackedFloat32Array:
	var P := PackedFloat32Array()
	var f := .5
	var k := a.ka
	var q := a.kb
	var cik := a.hl - a.da - a.hw * .5
	while f < bak:
		k = _yer(a, a.s + a.da + f, k)
		var x := _px
		var z := _pz
		var y := _py
		q = _yer(a, a.s - a.db + f, q)
		var ux := x - _px
		var uz := z - _pz
		var g := maxf(sqrt(ux * ux + uz * uz), .01)
		ux /= g
		uz /= g
		P.append(x + ux * cik - uz * a.kay)
		P.append(z + uz * cik + ux * a.kay)
		P.append(y)
		f += 1.5
	return P


func _engeller(a: Arac, v: float, v0: float, iv: float, kal: float) -> float:
	var bak := v * 1.9 + 6.0
	# --- bisiklet
	var hedef := 0.0
	if g_bis[5] > 0.0:
		var dx := g_bis[0] - a.x
		var dz := g_bis[1] - a.z
		var fw := dx * a.ux + dz * a.uz
		var yn := -dx * a.uz + dz * a.ux # saga arti
		if fw > -a.hl - 4.0 and fw < bak + a.hl + 14.0 and absf(yn) < 9.0 and absf(g_bis[2] - a.y) < 3.0:
			var bv := g_bis[3] * a.ux + g_bis[4] * a.uz
			# bisikletin izlenecek yola gore yeri
			var son := a.s + clampf(fw, 0.0, bak + a.hl + 14.0)
			_yer(a, son, a.ka)
			var x0 := _px
			var z0 := _pz
			_yer(a, son + 1.0, a.ka)
			var tx := _px - x0
			var tz := _pz - z0
			var g := maxf(sqrt(tx * tx + tz * tz), .01)
			var yan := (-(g_bis[0] - x0) * tz + (g_bis[1] - z0) * tx) / g
			var ac := a.hw + 1.25 # gecerken birakilan aralik
			if yan > -.5 and yan < ac + .1 and bv > -1.0: # sagda: soldan gec
				var ist := yan - ac
				if -ist <= _solda_yer(a, fw, bv):
					hedef = ist
			if fw > 0.0 and bv < 1.2: # karsidan gelene ya da durana dar sokakta yol ver: yavasla, sagina yanas
				var b0 := a.bol[0]
				var e2 := (b0.d >> 1) * BF
				if bf[e2 + 3] - bf[e2 + 2] < 5.4:
					var sag := -bf[e2 + 2] if b0.d & 1 else bf[e2 + 3]
					hedef = clampf(sag - _serit_yer(b0.d, b0.q1) - a.hw - .1, 0.0, .9)
					if fw < 18.0 + a.hl:
						iv = minf(iv, (2.4 - v) * 1.1)
			if absf(yan - a.kay) < a.hw + .55 and fw > 0.0:
				var ara := fw - a.hl - .9
				var goz := 0.0 # duran ya da yavas bisikletin arkasindaki arac kameranin da gerisinde durur: goruntuyu kapatmaz
				if ara > 4.4 and bv < 3.5 and not g_kus and g_bak.x * a.ux + g_bak.z * a.uz > .6:
					goz = 4.2 * clampf((3.5 - bv) / 1.5, 0.0, 1.0)
				if ara < v * 3.0 + 9.0 + goz:
					if v < .3 and ara - goz < 3.2 and absf(bv) < .8 and iv > .2: # onu yalniz bisiklet yuzunden kapali
						a.bt = 6.0 if a.bt > 2.2 else a.bt + g_dt
					if a.bt > 2.2 and absf(yan - a.kay) - a.hw > .36: # yaninda duruyor, sigiyor: yavasca gecer
						iv = minf(iv, (1.3 - v) * 1.1)
					else:
						iv = minf(iv, _idm(v, v0, maxf(ara - goz, .1), maxf(bv, 0.0)))
						if a.bt > 2.2 and a.geri <= 0.0 and ara < 2.6 and v < .1:
							var m := _geri_yer(a)
							if m > 1.2:
								a.geri = m
								a.bt = 0.0
							else:
								a.ist = 1.0
	a.bt = maxf(a.bt - g_dt * .5, 0.0)
	a.kayh = hedef
	# --- yoldaki yayalar
	if yaya and a.uzak < 190.0:
		for k in yaya.yolda:
			var dx := k.x - a.x
			var dz := k.z - a.z
			if absf(dx) > 34.0 or absf(dz) > 34.0:
				continue
			var fw := dx * a.ux + dz * a.uz
			if fw < a.hl - .35 or fw > bak + a.hl + 6.0:
				continue
			_yer(a, a.s + fw, a.ka)
			var x0 := _px
			var z0 := _pz
			_yer(a, a.s + fw + 1.0, a.ka)
			var tx := _px - x0
			var tz := _pz - z0
			var g := maxf(sqrt(tx * tx + tz * tz), .01)
			var yan := (-(k.x - x0) * tz + (k.z - z0) * tx) / g - a.kay
			if k.iste and not k.yol: # isiksiz gecitte bekleyene yol verir (her surucu degil, uzun sure de degil)
				if fposmod(a.no * .618, 1.0) > .62 or a.bekle > 12.0 or fw < a.hl + 1.0 or k.gec.is_empty():
					continue
				var u := yan + (-k.ux * tz + k.uz * tx) / g * float(k.gec[0][3])
				if minf(yan, u) < a.hw + .3 and maxf(yan, u) > -a.hw - .3:
					var x := _idm(v, v0, maxf(fw - a.hl - 1.5, .1), 0.0)
					if x > -2.4 or v < 1.5:
						iv = minf(iv, x)
				continue
			var yv := (-k.vx * tz + k.vz * tx) / g # yana hizi
			var son := yan + yv * clampf((fw - a.hl) / maxf(v, 2.0), 0.0, 3.0)
			var en := a.hw + (.30 if k.dar else .55)
			if minf(yan, son) < en and maxf(yan, son) > -en:
				var x := _idm(v, v0, maxf(fw - a.hl + (.9 if k.dar else -.8), .1), maxf(k.vx * a.ux + k.vz * a.uz, 0.0) if k.dar else 0.0)
				if x < iv:
					iv = x
	# --- oteki araclar: yalniz kavsak cevresinde
	if a.bol[0].s1 - a.s < 26.0 + a.hl or a.cikis >= 0.0 or a.bekle > 2.0:
		var ci := int((a.x - SX) * .0625)
		var cj := int((a.z - SZ) * .0625)
		var yb := bak + a.hl
		var P := PackedFloat32Array()
		for p in range(-2, 3):
			for q in range(-2, 3):
				var h := (ci + p) * 4096 + cj + q
				if not _hucre.has(h):
					continue
				for o: Arac in _hucre[h]:
					if o == a:
						continue
					var dx := o.x - a.x
					var dz := o.z - a.z
					if dx * dx + dz * dz > (yb + o.hl) * (yb + o.hl) or dx * a.ux + dz * a.uz < -1.0 or absf(o.y - a.y) > 3.0:
						continue
					var yo := o.ux * a.ux + o.uz * a.uz
					if kal < 1e8 and kal > 0.0 and yo < .5: # dur cizgisinin gerisinde: yalniz kendi yolu
						continue
					if o.engel == a and a.bekle > (1.5 if a.no < o.no else 5.0): # karsilikli bekleyis: once numarasi kucuk olan, sigmiyorsa oteki gecer
						var m := _deger(a, o, minf(bak + 2.0, 9.0))
						if m > 1e8 or a.bekle > 16.0:
							continue
						iv = minf(iv, _idm(v, v0, maxf(m - .4, .05), 0.0))
						a.engel = o
						continue
					if P.is_empty():
						P = _onu(a, bak)
					var w := a.hw + o.hw * .92
					w *= w
					var e := o.hl - o.hw * .7
					for i in range(0, P.size(), 3):
						var ex := o.x - P[i]
						var ez := o.z - P[i + 1]
						var t := clampf(-(ex * o.ux + ez * o.uz), -e, e)
						ex += o.ux * t
						ez += o.uz * t
						if ex * ex + ez * ez < w:
							var x := _idm(v, v0, i * .5 + .9, maxf(o.v * yo, 0.0))
							if x < iv:
								iv = x
								a.engel = o
							break
	return iv


## Onunu bisiklet kapatti: arkasi bossa kac metre geri cekilebilir
func _geri_yer(a: Arac) -> float:
	if a.cikis >= 0.0 or a.bol.is_empty():
		return 0.0
	var m := minf(3.8, a.s - maxf(a.bol[0].s0, a.S[0] + a.hl + 1.0) - .3)
	for i in range(0, a.ray.size(), 4):
		if a.ray[i] < a.s + a.hl:
			return 0.0
	var ci := int((a.x - SX) * .0625)
	var cj := int((a.z - SZ) * .0625)
	for p in range(-1, 2):
		for q in range(-1, 2):
			for o: Arac in _hucre.get((ci + p) * 4096 + cj + q, []):
				if o == a or absf(o.y - a.y) > 3.0:
					continue
				var f := (o.x - a.x) * a.ux + (o.z - a.z) * a.uz
				var l := -(o.x - a.x) * a.uz + (o.z - a.z) * a.ux
				var c := absf(o.ux * a.ux + o.uz * a.uz)
				var n := sqrt(maxf(1.0 - c * c, 0.0))
				if f < 0.0 and absf(l) < a.hw + o.hw * c + o.hl * n + .4:
					m = minf(m, -f - a.hl - o.hl * c - o.hw * n - 1.0)
	if yaya:
		for k in yaya.yolda:
			var f := (k.x - a.x) * a.ux + (k.z - a.z) * a.uz
			if f < 0.0 and f > -12.0 and absf(-(k.x - a.x) * a.uz + (k.z - a.z) * a.ux) < a.hw + .7:
				m = minf(m, -f - a.hl - 1.0)
	return m


## Bisikleti gecmek icin solda ne kadar yer var
func _solda_yer(a: Arac, fw: float, bv: float) -> float:
	var b := a.bol[0]
	if a.s > b.s1 - 8.0 and a.v > 2.0:
		return .3
	var e := (b.d >> 1) * BF
	var ters := b.d & 1
	var o := _serit_yer(b.d, b.q1 if a.s > b.ds1 else b.q0)
	var sol := -bf[e + 3] if ters else bf[e + 2]
	var yer := o - sol - a.hw - .15
	if yer < .4:
		return maxf(yer, 0.0)
	# karsidan gelen ya da sol seritte arac varsa kendi seridinde kal
	var uz := maxf(fw + 12.0, (fw + 8.0) / maxf(a.v - bv + 2.0, 2.0) * (a.v + 10.0))
	for o2: Arac in _liste.get(b.d ^ 1, []):
		var f := (o2.x - a.x) * a.ux + (o2.z - a.z) * a.uz
		if f > -6.0 and f < uz:
			return minf(yer, .55)
	for o2: Arac in _liste[b.d]:
		if o2 != a and o2.bol[0].q1 < b.q1:
			var f := (o2.x - a.x) * a.ux + (o2.z - a.z) * a.uz
			if f > -9.0 and f < 12.0:
				return minf(yer, .55)
	return yer


func _ilerle(a: Arac, dt: float) -> void:
	a.v = maxf(a.v + a.iv * dt, 0.0)
	if a.geri > 0.0: # yer acmak icin agir agir geri gider, saga yanasir
		a.v = 0.0
		if _geri_yer(a) < .15:
			a.geri = 0.0
		a.gv = move_toward(a.gv, minf(.85, sqrt(a.geri * 1.2) + .05), dt * .8)
		var g := minf(a.gv * dt, a.geri)
		a.geri -= g
		a.s -= g
		a.tek = fposmod(a.tek - g / (TAU * a.tr), 1.0)
		a.kay += clampf(a.kayh - a.kay, -1.0, 1.0) * minf(dt * 1.7, 1.0) * clampf(a.gv / .8, 0.0, 1.0)
		if a.geri < .01:
			a.geri = 0.0
			a.gv = 0.0
	a.s += a.v * dt
	a.kay += clampf(a.kayh - a.kay, -1.0, 1.0) * minf(dt * 1.7, 1.0) * clampf(a.v / (1.4 if a.kayh > 0.0 else 3.0), 0, 1)
	a.tek = fposmod(a.tek + a.v * dt / (TAU * a.tr), 1.0)
	if a.cikis >= 0.0 and a.s - a.hl > a.cikis:
		a.cikis = -1.0
		_ic.erase(a)
	if a.s >= a.bol[1].s0: # sonraki baga gecti
		a.bol.pop_front()
		if a.bol[0].s1 > 1e8 or not _uzat(a):
			if a.bol.size() < 2:
				return
		var k := 0
		while k < a.S.size() - 3 and a.S[k + 1] < a.s - 14.0:
			k += 1
		if k > 4:
			a.X = a.X.slice(k)
			a.Z = a.Z.slice(k)
			a.Y = a.Y.slice(k)
			a.S = a.S.slice(k)
			a.H = a.H.slice(k)
			a.T = a.T.slice(k)
			a.ka = maxi(a.ka - k, 0)
			a.kb = maxi(a.kb - k, 0)
	a.ka = _yer(a, a.s + a.da, a.ka)
	var x1 := _px
	var z1 := _pz
	var y1 := _py
	var t1 := _pt
	a.kb = _yer(a, a.s - a.db, a.kb)
	var x0 := _px
	var z0 := _pz
	var y0 := _py
	var gx := x1 - x0
	var gz := z1 - z0
	var L := maxf(sqrt(gx * gx + gz * gz), .01)
	a.ux = gx / L
	a.uz = gz / L
	if a.kay != 0.0:
		x0 -= a.uz * a.kay
		z0 += a.ux * a.kay
		x1 -= a.uz * a.kay
		z1 += a.ux * a.kay
	a.tun = maxi(t1, _pt)
	a.uzak = Vector3(x0 - g_goz.x, y0 - g_goz.y, z0 - g_goz.z).length()
	a.ro = 0.0
	if a.uzak < 150.0:
		var yb := y0
		var ya := y1
		if _pt == 0:
			yb = _zemin(x0, z0, y0)
		if t1 == 0:
			ya = _zemin(x1, z1, y1)
		y0 = yb
		y1 = ya
		if a.tun == 0:
			var mx := (x0 + x1) * .5
			var mz := (z0 + z1) * .5
			a.ro = (_zemin(mx + a.uz * .7, mz - a.ux * .7, 0.0) - _zemin(mx - a.uz * .7, mz + a.ux * .7, 0.0)) / 1.4 # sol - sag
	a.eg = (y1 - y0) / L
	var t := a.db / (a.da + a.db)
	a.x = x0 + (x1 - x0) * t
	a.z = z0 + (z1 - z0) * t
	a.y = y0 + (y1 - y0) * t


# ------------------------------------------------------------ ekle, cikar
func _bolge() -> void: # cevredeki baglar ve agirliklari
	_bm = g_mer
	_bag_l.clear()
	_bag_w.clear()
	_toplam = 0.0
	var R := YARICAP * (1.35 if g_kus else 1.0)
	var i0 := maxi(0, int((g_mer.x - R - SX) / izb))
	var i1 := mini(izn - 1, int((g_mer.x + R - SX) / izb))
	var j0 := maxi(0, int((g_mer.y - R - SZ) / izb))
	var j1 := mini(izn - 1, int((g_mer.y + R - SZ) / izb))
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
				if L < 14.0 or (L < 50.0 and dt_[bi[e * BI]] & 2 and dt_[bi[e * BI + 1]] & 2): # cok kisa ya da isikli kavsagin ici
					continue
				for r in 2:
					if bi[e * BI + 5] & (32 if r else 16):
						var w := minf(L, R * 1.6) * .001 * _serit_say(e * 2 + r) * bf[e * BF + 7]
						_toplam += w
						_bag_l.append(e * 2 + r)
						_bag_w.append(_toplam)


func _ekle() -> void:
	if _bm.distance_to(g_mer) > 45.0:
		_bolge()
	if _bag_l.is_empty():
		return
	var hedef := mini(int(_toplam * g_yog + .5), int(g_azami * (1.4 if g_kus else 1.0)))
	var dene := 75 if _ilk > 0 else 5
	while dene > 0 and araclar.size() < hedef:
		dene -= 1
		var d := _bag_l[_bag_w.bsearch(_rs.randf() * _toplam)]
		var e := d >> 1
		var L := bf[e * BF]
		var u := _rs.randf_range(6.0, L - 6.0)
		var by := bi[e * BI + 5]
		# yer
		var a := _yeni(d, by, u)
		if a == null:
			continue
		var uz := Vector2(a.x - g_mer.x, a.z - g_mer.y).length()
		if uz > YARICAP * (1.4 if g_kus else 1.05):
			continue
		if _ilk > 0:
			if g_bis[5] > 0.0 and Vector2(a.x - g_bis[0], a.z - g_bis[1]).length() < 16.0:
				continue
		elif a.uzak < 42.0 or _gorunur(a.x, a.z, a.uzak):
			continue
		var bos := true
		for c in range(0, a.ray.size(), 4): # raylarin ustune arac konmaz
			if a.s + a.hl > a.ray[c] - a.ray[c + 3] - 4.0 and a.s - a.hl < a.ray[c] + a.ray[c + 3]:
				bos = false
		for o in araclar:
			if absf(o.x - a.x) < 14.0 and absf(o.z - a.z) < 14.0 and Vector2(o.x - a.x, o.z - a.z).length() < a.hl + o.hl + 3.5 and absf(o.y - a.y) < 4.0:
				bos = false
				break
		if bos and yaya: # gecitte yuruyenin ustune ya da dibine konmaz
			for k in yaya.yolda:
				var f := (k.x - a.x) * a.ux + (k.z - a.z) * a.uz
				if f > -a.hl - 3.0 and f < a.hl + maxf(a.v * 2.2, 6.0) and absf(-(k.x - a.x) * a.uz + (k.z - a.z) * a.ux) < a.hw + 4.0:
					bos = false
					break
		if not bos or not _guvenli(a):
			continue
		araclar.append(a)
		var bd := a.bol[0].d
		if _liste.has(bd):
			(_liste[bd] as Array).append(a)
		else:
			_liste[bd] = [a]
	_ilk = maxi(_ilk - 1, 0)


func _guvenli(a: Arac) -> bool: # yeni aracin hizi onundekine uyar; arkasindan gelen de durabilmeli
	for o in araclar:
		var dx := o.x - a.x
		var dz := o.z - a.z
		if absf(dx) > 70.0 or absf(dz) > 70.0 or absf(o.y - a.y) > 4.0 or o.ux * a.ux + o.uz * a.uz < -.3:
			continue
		var fw := dx * a.ux + dz * a.uz
		if fw > 0.0 and absf(-dx * a.uz + dz * a.ux) < 2.6 + fw * .12:
			a.v = minf(a.v, sqrt(maxf(o.v * o.v + 3.0 * (fw - a.hl - o.hl - S0), 0.0)))
	for o in araclar:
		var dx := a.x - o.x
		var dz := a.z - o.z
		if absf(dx) > 70.0 or absf(dz) > 70.0 or absf(o.y - a.y) > 4.0 or o.ux * a.ux + o.uz * a.uz < -.3:
			continue
		var fw := dx * o.ux + dz * o.uz
		if fw > 0.0 and absf(-dx * o.uz + dz * o.ux) < 2.6 + fw * .12 and o.v * o.v > a.v * a.v + 4.0 * maxf(fw - a.hl - o.hl - S0, 0.0):
			return false
	return true


func _tip_sec(by: int, on: float) -> int:
	var r := _rs.randf()
	if by & 8 and on >= 4.0 and not (by & 1): # ana yol
		if r < .045:
			return 6
		if r < .105:
			return 5
		if r < .155:
			return 7
		r = (r - .155) / .845
	elif not (by & 1):
		if r < .05:
			return 5
		if r < .09:
			return 7
		r = (r - .09) / .91
	return 0 if r < .33 else (1 if r < .60 else (2 if r < .75 else (3 if r < .85 else 4)))


func _yeni(d: int, by: int, u: float) -> Arac:
	var a := Arac.new()
	_no += 1
	a.no = _no
	a.tip = _tip_sec(by, bf[(d >> 1) * BF + 6])
	a.renk = _rs.randf()
	a.toh = _rs.randf()
	if a.tip == 0 and _rs.randf() < .16: # taksi
		a.toh = .945 + _rs.randf() * .05
	var K: Array = Araba.KESIT[a.tip]
	var D: Array = Araba.DEGER[a.tip]
	a.hl = (float(K[-1][0]) - float(K[0][0])) * .5 + .12
	a.hw = float(D[8][2])
	a.da = D[1][0]
	a.db = -float(D[1][1])
	a.tr = D[1][2]
	a.huy = _rs.randf_range(.84, 1.10) * (.86 if a.tip >= 5 else 1.0)
	var b := Bol.new()
	b.d = d
	b.q0 = _rs.randi() % _serit_say(d)
	b.q1 = b.q0
	b.u0 = maxf(u - a.db - 2.5, 0.0)
	a.bol.append(b)
	if not _uzat(a):
		return null
	a.s = u - b.u0
	if a.s > b.dur - a.hl - 1.0 or a.s < a.db:
		return null
	a.v = bf[(d >> 1) * BF + 5] * .75
	_yer(a, a.s, 0)
	a.v = minf(minf(a.v, a.H[0]), sqrt(3.4 * maxf(b.dur - a.s - a.hl, 0.0))) # dur cizgisinde durabilecek hizda
	_ilerle(a, 0.0)
	return a


# ------------------------------------------------------------ ekran tamponlari
func _tampon() -> void:
	_kok_yeni = Vector3(roundf(g_goz.x / 64.0) * 64.0, 0, roundf(g_goz.z / 64.0) * 64.0)
	var n := PackedInt32Array()
	n.resize(NT * 3)
	for a in araclar:
		if a.uzak < 48.0:
			n[a.tip * 3] += 1
		n[a.tip * 3 + 1] += 1
		if a.uzak < 200.0:
			n[a.tip * 3 + 2] += 1
	_yakin_yeni = PackedFloat32Array()
	var L := []
	for t in NT:
		L.append([])
	if tram and g_bis[5] > 0.0:
		for t in tram.tramlar:
			if t.acik and t.uzak < 60.0:
				for a in t.par:
					if absf(a.x - g_bis[0]) < 14.0 and absf(a.z - g_bis[1]) < 14.0:
						_yakin_yeni.append_array([a.x, a.z, a.ux, a.uz, a.hl, a.hw, a.y, a.v])
	for a in araclar:
		(L[a.tip] as Array).append(a)
		if g_bis[5] > 0.0 and absf(a.x - g_bis[0]) < 14.0 and absf(a.z - g_bis[1]) < 14.0:
			_yakin_yeni.append_array([a.x, a.z, a.ux, a.uz, a.hl, a.hw, a.y, a.v])
	var tam := []
	for t in NT:
		var b0 := PackedFloat32Array()
		var b1 := PackedFloat32Array()
		var b2 := PackedFloat32Array()
		b0.resize(ceili(n[t * 3] / 16.0) * 256)
		b1.resize(ceili(n[t * 3 + 1] / 16.0) * 256)
		b2.resize(ceili(n[t * 3 + 2] / 16.0) * 256)
		var w0 := 0
		var w2 := 0
		var o := 0
		for a: Arac in L[t]:
			var z := Vector3(a.ux, a.eg - a.iv * .0035, a.uz).normalized()
			var x := Vector3(a.uz, a.ro, -a.ux)
			var y := z.cross(x).normalized()
			x = y.cross(z)
			b1[o] = x.x
			b1[o + 1] = y.x
			b1[o + 2] = z.x
			b1[o + 3] = a.x - _kok_yeni.x
			b1[o + 4] = x.y
			b1[o + 5] = y.y
			b1[o + 6] = z.y
			b1[o + 7] = a.y
			b1[o + 8] = x.z
			b1[o + 9] = y.z
			b1[o + 10] = z.z
			b1[o + 11] = a.z - _kok_yeni.z
			b1[o + 12] = a.renk
			b1[o + 13] = a.toh
			b1[o + 14] = 2.0 + (1.0 if a.iv < -.7 or a.v < .15 else 0.0) + a.sin + (8.0 if a.tun == 4 else 0.0)
			b1[o + 15] = a.tek
			if a.uzak < 48.0:
				for i in 16:
					b0[w0 + i] = b1[o + i]
				w0 += 16
			if a.uzak < 200.0:
				for i in 16:
					b2[w2 + i] = b1[o + i]
				w2 += 16
			o += 16
		tam.append([b0, n[t * 3], b1, n[t * 3 + 1], b2, n[t * 3 + 2]])
	_tam = tam
