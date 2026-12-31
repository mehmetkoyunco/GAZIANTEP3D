class_name Han
extends Node3D
## Tarihi hanlar, Zincirli Bedesten ve Bakircilar Carsisi (araclar/17_han.py, 18_han_isik.mjs, 19_han_yaz.py). Carpismasi sehir parcasinin duvar cizgilerindedir.
## Yapi 32 m'lik kareler halinde durur; mallar ve esyalar kameranin cevresinde toplanip her kaliptan en cok iki cizimle gorunur.

var J: Dictionary
var _d: PackedByteArray
var kal := [] # {yakin, uzak, n, m: PackedFloat32Array, y: MultiMesh, u: MultiMesh}
var _hm := PackedFloat32Array() # esya hucreleri (4 m): x, y, z, yaricap
var _hk := [] # hucre -> [kalip, ilk, sayi]...
var gor_l := PackedInt32Array() # goz karesinden gorunen hucreler ve (hucre sayisi + sira) insanlar
var gor_b := PackedInt32Array()
var hucre_say := 0
var _kap := Rect2()
var tavan := [] # [PackedVector2Array, Rect2, y]
var _is := -1
var _son := Vector3(1e9, 0, 0)
var _sony := Vector3.ZERO
var _yeni := []
var _dk := []
var mat: ShaderMaterial


func _al(ad: String) -> PackedByteArray:
	return _d.slice(int(J.yer[ad][0]), int(J.yer[ad][0] + J.yer[ad][1]))


func kur(d: Dunya) -> void:
	name = "han"
	if OS.get_cmdline_user_args().has("--hansiz"): # yalniz uzak yerlerin denemesinde: 200 MB yer kalir
		J = {"kes": {}, "gor": {"kare": [], "hucre": 0}, "esya": {}, "tavan": [], "kare": []}
		return
	_d = FileAccess.get_file_as_bytes(Dunya.V + "han.bin")
	J = d._json("han.json")
	var D := Modeller
	var p := {"renk": load("res://doku/han_renk.png"), "kabart": load("res://doku/han_kabart.png"), "k_renk": load("res://doku/kale_renk.png"), "k_kabart": load("res://doku/kale_kabart.png"), "gurultu": D.doku("gurultu"), "ince_n": D.doku("siva_n"), "beton": D.doku("beton"), "beton_n": D.doku("beton_n")}
	mat = D.mat("han", p)
	var em := D.mat("han_esya", p)
	for i in J.kare.size():
		var tur: String = J.kare[i][2]
		if tur.contains("T"):
			_koy(_ag("T%d" % i, mat, true), 0.0, false, "yapi")
			_golge("T%d" % i)
		if tur.contains("Y"):
			_koy(_ag("Y%d" % i, mat, false), 125.0, false, "ince")
		if tur.contains("C"):
			_koy(_ag("C%d" % i, d.malz.cati, false), 0.0, true, "cati")
	hucre_say = int(J.gor.hucre)
	_hm = _al("hucre").to_float32_array()
	gor_l = _al("gor_l").to_int32_array()
	gor_b = _al("gor_b").to_int32_array()
	for i in hucre_say:
		_hk.append(PackedInt32Array())
	for q: Array in J.gor.kare:
		var r := Rect2(q[0], q[1], q[2] * 5.0, q[3] * 5.0)
		_kap = r if _kap.size.x == 0.0 else _kap.merge(r)
	for ad: String in J.esya:
		var q: Array = J.esya[ad]
		var k := {"yakin": float(q[1]), "uzak": float(q[2]), "n": int(q[4]), "m": _al("E%d_m" % int(q[0])).to_float32_array()}
		var hu := _al("E%d_h" % int(q[0])).to_int32_array()
		for i in range(0, hu.size(), 3):
			var l: PackedInt32Array = _hk[hu[i]]
			l.append_array(PackedInt32Array([kal.size(), hu[i + 1], hu[i + 2]]))
			_hk[hu[i]] = l
		for t in 2:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = _ag("E%d_%d" % [int(q[0]), t], em, false)
			var o := MultiMeshInstance3D.new()
			o.multimesh = mm
			o.custom_aabb = AABB(Vector3(-2000, -200, -2000), Vector3(4000, 500, 4000))
			o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q[3] and t == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			o.set_meta("p", "yakin" if t == 0 else "uzak")
			add_child(o)
			k["y" if t == 0 else "u"] = mm
			if t == 1 and ad == "semsiye": # semsiyeler yuksekten de gorunur: her biri kendi basina, uzakta hep cizilir
				for i: int in k.n:
					var b := MultiMesh.new()
					b.transform_format = MultiMesh.TRANSFORM_3D
					b.use_colors = true
					b.use_custom_data = true
					b.mesh = mm.mesh
					b.instance_count = 1
					b.buffer = (k.m as PackedFloat32Array).slice(i * 20, i * 20 + 20)
					var s := MultiMeshInstance3D.new()
					s.multimesh = b
					s.visibility_range_begin = 45.0
					s.visibility_range_end = 900.0
					s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					s.set_meta("p", "uzak")
					add_child(s)
		kal.append(k)
	_ortucu()
	_zemin_isigi()
	for q: Array in J.tavan:
		var P := PackedVector2Array()
		for v: Array in q[0]:
			P.append(Vector2(v[0], v[1]))
		var r := Rect2(P[0], Vector2.ZERO)
		for v in P:
			r = r.expand(v)
		tavan.append([P, r, float(q[1])])
	_d = PackedByteArray()


## Yerdeki isik haritasi (0.5 m): zemin, insanlar ve bisiklet carsinin icinde bununla aydinlanir
func _zemin_isigi() -> void:
	var z: Dictionary = J.zemin
	var w := int(z.W)
	var h := int(z.H)
	var a := ImageTexture.create_from_image(Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, _al("zisik").slice(0, w * h * 4)))
	var b := ImageTexture.create_from_image(Image.create_from_data(w, h, false, Image.FORMAT_L8, _al("zmaske").slice(0, w * h)))
	var c := ImageTexture.create_from_image(Image.create_from_data(w, h, false, Image.FORMAT_RH, _al("zust").slice(0, w * h * 2)))
	_dk = [a, b, c]
	RenderingServer.global_shader_parameter_set("han_isik", a)
	RenderingServer.global_shader_parameter_set("han_maske", b)
	RenderingServer.global_shader_parameter_set("han_ust", c)
	RenderingServer.global_shader_parameter_set("han_yer", Vector4(z.yer[0], z.yer[1], 2.0 / w, 2.0 / h))
	RenderingServer.global_shader_parameter_set("han_yer2", Vector4(z.yer2[0], z.yer2[1], z.ayir, 0))


## Gorusu kesen govdeler: arkalarinda kalan sehir cizilmez
func _ortucu() -> void:
	var v := PackedVector3Array()
	var t := PackedInt32Array()
	for q: Array in J.ort:
		var P: Array = q[0]
		for i in range(0, P.size(), 2):
			var k := (i + 2) % P.size()
			var n := v.size()
			for a: Vector3 in [Vector3(P[i], q[1], P[i + 1]), Vector3(P[k], q[1], P[k + 1]), Vector3(P[k], q[2], P[k + 1]), Vector3(P[i], q[2], P[i + 1])]:
				v.append(a)
			t.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	if v.is_empty():
		return
	var a3 := ArrayOccluder3D.new()
	a3.set_arrays(v, t)
	var o := OccluderInstance3D.new()
	o.occluder = a3
	add_child(o)


## Golgeyi bolunmemis ucgenler dusurur: ayni bicim, beste bir ucgen
func _golge(ad: String) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := _al(ad + "_p").to_vector3_array()
	var t := _al(ad + "_l").to_int32_array()
	var yeni := PackedInt32Array()
	yeni.resize(v.size())
	yeni.fill(-1)
	var w := PackedVector3Array()
	for i in t.size():
		var k := t[i]
		if yeni[k] < 0:
			yeni[k] = w.size()
			w.append(v[k])
		t[i] = yeni[k]
	if w.is_empty():
		return
	a[Mesh.ARRAY_VERTEX] = w
	a[Mesh.ARRAY_INDEX] = t
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var o := MeshInstance3D.new()
	o.mesh = me
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	o.set_meta("p", "golge")
	add_child(o)


func _koy(me: Mesh, uzak: float, golge: bool, p: String) -> void:
	var o := MeshInstance3D.new()
	o.set_meta("p", p)
	o.mesh = me
	o.visibility_range_end = uzak
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)


func _ag(ad: String, m: Material, uzak: bool) -> Mesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _al(ad + "_p").to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = _al(ad + "_n").to_vector3_array()
	a[Mesh.ARRAY_TEX_UV] = _al(ad + "_u").to_vector2_array()
	a[Mesh.ARRAY_CUSTOM1] = _al(ad + "_c")
	a[Mesh.ARRAY_INDEX] = _al(ad + "_t").to_int32_array()
	var f := Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	if J.yer.has(ad + "_k"):
		a[Mesh.ARRAY_CUSTOM0] = _al(ad + "_k")
		f |= Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if J.yer.has(ad + "_i"):
		a[Mesh.ARRAY_CUSTOM2] = _al(ad + "_i")
		f |= Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT
	var lod := {}
	if uzak: # 90 m'den sonra bolunmemis ucgenler (yuzey ayni, yalniz isik daha kaba)
		var az := _al(ad + "_l").to_int32_array()
		if az.size() < (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size():
			lod[.10] = az
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lod, f)
	me.surface_set_material(0, m)
	return me


## Goz bir hanin ya da carsinin icinde mi (isik haritali yer)
func icinde(q: Vector3, yer: float) -> bool:
	if q.y > yer + 4.5:
		return false
	for k: Array in J.gor.kare:
		var i := floori((q.x - k[0]) / 5.0)
		var j := floori((q.z - k[1]) / 5.0)
		if i >= 0 and j >= 0 and i < k[2] and j < k[3]:
			var e := int(k[4]) + j * int(k[2]) + i
			return gor_b[e + 1] > gor_b[e]
	return false


## Gozun bulundugu kare; -1: gorunurluk bilinmiyor (carsinin disi, yuksekten bakis). yer: oradaki zeminin kotu
func goz_yeri(q: Vector3, yer: float) -> int:
	if q.y > yer + 4.5:
		return -1
	for k: Array in J.gor.kare:
		var i := floori((q.x - k[0]) / 5.0)
		var j := floori((q.z - k[1]) / 5.0)
		if i >= 0 and j >= 0 and i < k[2] and j < k[3]:
			var e := int(k[4]) + j * int(k[2]) + i
			return e if gor_b[e + 1] == gor_b[e] or gor_l[gor_b[e]] >= 0 else -1
	return -1


## Kameranin cevresinde, onunde ve gorus acikliginda kalan mallari secer; agir is arka planda. yon: bakis yonu, yer: kameranin altindaki zemin
func guncelle(kam: Vector3, yon: Vector3, yer: float) -> void:
	if _is >= 0:
		if not WorkerThreadPool.is_task_completed(_is):
			return
		WorkerThreadPool.wait_for_task_completion(_is)
		_is = -1
		for i in _yeni.size():
			var k: Dictionary = kal[i]
			for t in 2:
				var mm: MultiMesh = k.y if t == 0 else k.u
				var b: PackedFloat32Array = _yeni[i][t]
				var n := int(b.size() / 20.0)
				if mm.instance_count < n:
					mm.instance_count = n + 24
				if n > 0:
					b.resize(mm.instance_count * 20)
					mm.buffer = b
				mm.visible_instance_count = n
	if kam.distance_squared_to(_son) > 1.4 or yon.dot(_sony) < .985:
		_son = kam
		_sony = yon
		_is = WorkerThreadPool.add_task(_topla.bind(kam, yon, goz_yeri(kam, yer)), true)


func _topla(kam: Vector3, yon: Vector3, goz: int) -> void:
	var son := []
	for k in kal:
		son.append([[], []]) # parcalar; sonda birlestirilir (dizi icindeki sayi dizisi yerinde buyutulemez)
	if _kap.grow(75.0).has_point(Vector2(kam.x, kam.z)):
		var d2 := Vector2(yon.x, yon.z)
		var hep := d2.length() < .75 # asagi bakarken eleme yok
		d2 = d2.normalized()
		var sol := d2.rotated(deg_to_rad(-55.0)) # gorusun iki yani: yari aci 49 derece + donme payi
		var sag := d2.rotated(deg_to_rad(55.0))
		sol = Vector2(-sol.y, sol.x)
		sag = Vector2(sag.y, -sag.x)
		var a := 0
		var b := hucre_say
		if goz >= 0:
			a = gor_b[goz]
			b = gor_b[goz + 1]
		for s in range(a, b):
			var h := s if goz < 0 else gor_l[s]
			if h >= hucre_say:
				break # ardindan insanlar gelir
			var r := _hm[h * 4 + 3]
			var o := Vector3(_hm[h * 4], _hm[h * 4 + 1], _hm[h * 4 + 2]) - kam
			var u := o.length()
			if u > 90.0:
				continue
			if not hep and u > r + 1.5:
				var p := Vector2(o.x, o.z)
				if p.dot(sol) < -r or p.dot(sag) < -r:
					continue
			var l: PackedInt32Array = _hk[h]
			for i in range(0, l.size(), 3):
				var k: Dictionary = kal[l[i]]
				var ya: float = k.yakin
				if u - r > k.uzak:
					continue
				var m: PackedFloat32Array = k.m
				var x := l[i + 1]
				var q: Array = son[l[i]]
				if u + r < ya:
					(q[0] as Array).append(m.slice(x * 20, (x + l[i + 2]) * 20))
				elif u - r > ya:
					(q[1] as Array).append(m.slice(x * 20, (x + l[i + 2]) * 20))
				else:
					for j in range(x, x + l[i + 2]):
						var t := j * 20
						(q[0 if Vector3(m[t + 3], m[t + 7], m[t + 11]).distance_squared_to(kam) < ya * ya else 1] as Array).append(m.slice(t, t + 20))
	for q: Array in son:
		for t in 2:
			var b := PackedFloat32Array()
			for s: PackedFloat32Array in q[t]:
				b.append_array(s)
			q[t] = b
	_yeni = son


## Sokak ortusunun ve gecit tavaninin icinde mi (kus bakisinda kamera icinden gecmesin)
func kati(q: Vector3) -> bool:
	var v := Vector2(q.x, q.z)
	for t: Array in tavan:
		var r: Rect2 = t[1]
		if r.has_point(v) and q.y > t[2] - .2 and q.y < t[2] + 1.3 and Geometry2D.is_point_in_polygon(v, t[0]):
			return true
	return false


## Bu noktanin ustu kapali mi; tavanin kotu, degilse 1e9
func ustu(q: Vector3) -> float:
	var v := Vector2(q.x, q.z)
	for t: Array in tavan:
		var r: Rect2 = t[1]
		if r.has_point(v) and q.y < t[2] and Geometry2D.is_point_in_polygon(v, t[0]):
			return t[2]
	return 1e9


## Olcum icin: adi gecen parcalari gizler (yapi, ince, cati, golge, yakin, uzak)
func kapat(ne: String) -> void:
	for o in get_children():
		(o as Node3D).visible = not ne.contains(str(o.get_meta("p", "-")))


func _exit_tree() -> void:
	if _is >= 0:
		WorkerThreadPool.wait_for_task_completion(_is)
