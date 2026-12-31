class_name TramArac
extends RefCounted
## Bir tramvay: on, orta ve arka parca (veri/tram_arac.bin, araclar/20c_tram_ag.py). Yakinda ici, kapilari ve korugu olan model, uzakta sade govde.

const UZAK := 95.0 # yakin modelin bittigi yer
static var _ag := {} # "tfs uc 0 govde" -> ag
static var olcu := {} # tip -> uc, orta, boji, kapi, zemin
static var yer := {} # tip -> oturma yerleri [parca 0 uc 1 orta, x, y, z, bakis]
static var _tut := []

var tip := "tfs"
var no := 12
var satir := 0
var led := 32
var gor := true
var gyak := false # yakindaki aracin golgesini gercek govdesi dusurur (gunes camdan iceri girer), uzaktakininkini sade govde
var _o: Array[RID] = [] # 3 parca x (yakin govde, cam, uzak govde, yakinda golgeyi dusuren uzak govde)
var T: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY, Transform3D.IDENTITY]
var _son := [] # son yazilan degerler


static func yukle() -> bool:
	if not _ag.is_empty():
		return true
	var f := FileAccess.open("res://veri/tram_arac.bin", FileAccess.READ)
	if f == null:
		push_error("Eksik veri: tram_arac.bin")
		return false
	var n := f.get_32()
	var J: Dictionary = JSON.parse_string(f.get_buffer(n).get_string_from_utf8())
	var bas := f.get_position()
	var D := Modeller
	var p := {"kap": D.dizi("tram_arac"), "pano": D.doku("tram_pano"), "gurultu": D.doku("gurultu")}
	var mal := D.mat("tram_arac", p)
	p["uzak"] = true
	var uz := D.mat("tram_arac", p)
	var cam := D.mat("tram_arac_cam", {"kap": D.dizi("tram_arac")})
	_tut = [mal, uz, cam]
	for q: Array in J.ag:
		f.seek(bas + int(q[6]))
		var b := f.get_buffer(int(q[7])).decompress(int(q[8]), FileAccess.COMPRESSION_DEFLATE)
		var k := int(q[4])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = b.slice(0, k * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = b.slice(k * 12, k * 24).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = b.slice(k * 24, k * 32).to_vector2_array()
		var c := PackedColorArray()
		c.resize(k)
		for i in k:
			var o := k * 32 + i * 4
			c[i] = Color8(b[o], b[o + 1], b[o + 2], b[o + 3])
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_CUSTOM0] = b.slice(k * 36, k * 52).to_float32_array()
		a[Mesh.ARRAY_INDEX] = b.slice(k * 52, k * 52 + int(q[5]) * 4).to_int32_array()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.surface_set_material(0, cam if q[3] == "cam" else (uz if int(q[2]) else mal))
		m.custom_aabb = m.get_aabb().grow(.9) # kapilar ve koruk oynar
		_ag["%s %s %d %s" % [q[0], q[1], int(q[2]), q[3]]] = m
	for t: String in J.olcu:
		olcu[t] = J.olcu[t]
		yer[t] = J.yer[t]
	return true


func kur(senaryo: RID, tip_: String, satir_: int, no_: int, led_: int) -> void:
	yukle()
	tip = tip_
	satir = satir_
	no = no_
	led = led_
	var R := RenderingServer
	for i in 3:
		var ad := tip + (" orta " if i == 1 else " uc ")
		for y in 4:
			var o := R.instance_create2((_ag[ad + ["0 govde", "0 cam", "1 govde", "1 govde"][y]] as Mesh).get_rid(), senaryo)
			R.instance_geometry_set_visibility_range(o, UZAK if y == 2 else 0.0, 2600.0 if y == 2 else UZAK, 0.0, 0.0, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
			if y != 2:
				R.instance_geometry_set_cast_shadows_setting(o, RenderingServer.SHADOW_CASTING_SETTING_SHADOWS_ONLY if y == 3 else RenderingServer.SHADOW_CASTING_SETTING_OFF)
			_o.append(o)
	_son = [null, null, null, null, null, null, null, null, null]


func sil() -> void:
	for o in _o:
		RenderingServer.free_rid(o)
	_o.clear()


func gorunur(b: bool) -> void:
	gor = b
	for i in _o.size():
		RenderingServer.instance_set_visible(_o[i], b and not (gyak and i % 4 == 3))


func golge(yakin: bool) -> void:
	if yakin == gyak:
		return
	gyak = yakin
	for i in 3:
		RenderingServer.instance_geometry_set_cast_shadows_setting(_o[i * 4], RenderingServer.SHADOW_CASTING_SETTING_ON if yakin else RenderingServer.SHADOW_CASTING_SETTING_OFF)
		RenderingServer.instance_set_visible(_o[i * 4 + 3], gor and not yakin)


## Aracin toplam boyu (iki burun arasi)
static func boy(tip_: String) -> float:
	return 2.0 * (float(olcu[tip_].uc) + float(olcu[tip_].orta))


static func _taban(d: Vector3, ust: Vector3) -> Basis: # -z d'ye bakar
	var z := -d.normalized()
	var x := ust.cross(z).normalized()
	return Basis(x, z.cross(x), z)


## yol(s) -> [yer, yukari]: hattin s metresi (burun s'de, arac geriye uzanir). Eklemler gercek araclardaki gibi: TFS'de orta parca kendi bojisinde, Duwag'da eklemler raylarin ustunde
func koy(yol: Callable, s: float) -> void:
	var q: Dictionary = olcu[tip]
	var uc: float = q.uc
	var ort: float = q.orta
	var sm := s - uc - ort
	var a := .75 if tip == "tfs" else ort
	var p0: Array = yol.call(sm + a)
	var p1: Array = yol.call(sm - a)
	var o: Vector3 = ((p0[0] as Vector3) + (p1[0] as Vector3)) * .5
	var B := _taban((p0[0] as Vector3) - (p1[0] as Vector3), p0[1])
	T[1] = Transform3D(B, o)
	for y in 2:
		var g := 1.0 if y == 0 else -1.0
		var J := o - B.z * ort * g
		var b: Array = yol.call(s - float(q.boji) if y == 0 else s - boy(tip) + float(q.boji))
		var d := ((b[0] as Vector3) - J).normalized()
		T[y * 2] = Transform3D(_taban(d, b[1]), J + d * uc)


## Dugum yerlerini ve gorunus degerlerini cizime yazar. sol, sag: kapi acikligi; isik: ic aydinlatma; ters: arac geri yone gidiyor (farlar arkada)
func yaz(sol: float, sag: float, isik: float, teker: float, fren: bool, ters := false, acik := true) -> void:
	var R := RenderingServer
	var ek := Vector4.ZERO
	var Bi := T[1].basis.inverse()
	var d0 := Bi * (-T[0].basis.z)
	var d1 := Bi * (-T[2].basis.z)
	ek = Vector4(atan2(-d0.x, -d0.z), atan2(d1.x, d1.z), d0.y / maxf(absf(d0.z), .1), d1.y / maxf(absf(d1.z), .1))
	for i in 3:
		var on := (i == 0) != ters
		var bay := (0 if i == 1 or not acik else (1 if on else 2 + (4 if fren else 0))) + (8 if i == 2 else 0)
		var v := [Vector4(satir, no, led if acik and i != 1 else -1, bay), Vector4(sag, sol, isik, -teker) if i == 2 else Vector4(sol, sag, isik, teker), ek if i == 1 else Vector4.ZERO]
		for y in 4:
			var o := _o[i * 4 + y]
			R.instance_set_transform(o, T[i])
			for k in 3:
				if _son[i * 3 + k] != v[k]:
					R.instance_geometry_set_shader_parameter(o, ["oz", "kp", "ek"][k], v[k])
		for k in 3:
			_son[i * 3 + k] = v[k]
