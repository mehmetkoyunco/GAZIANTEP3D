class_name Kale
extends Node3D
## Gaziantep Kalesi. Bicimi harita planindan ve fotograflardan olculdu (araclar/8_kale.py kurar), burada yalniz yuklenir:
## surlar, 12 burc, hoyuk, kusak duvari, hendek, kopru, kapi, ustu ortulu gecit ve ic avlu.

const PARCA := Vector2i(27, 25) # kalenin bulundugu sehir parcasi
const YOK := -200.0

var rampa := PackedVector3Array() # sokaktan ic avluya giris yolu
var gezinti := PackedVector2Array() # ic avludaki ahsap yol
var arazi_ix := PackedInt32Array() # parcanin arazi ucgenleri; kalenin yeri bos birakilir
var halka := [] # araziyi kalenin sinirinda tamamlayan yuzey (parca ortasina gore)
var bas := 0.0
var n := 0
var alt: PackedByteArray # 0.5 m aralikli yukseklikler, santimetre: yurunen alt yuzey
var ust: PackedByteArray # kopru, kule dami, gecidin ustu
var tavan: PackedByteArray # bunlarin alt yuzu
var tepe: PackedByteArray # duvarlarin tepesi
var serit: PackedByteArray # 0 sokak, 1 tas, 2 toprak, 3 ahsap
var carp: PackedFloat32Array # ax az bx bz alt ust
var carp_iz := {}
var _d: PackedByteArray
var _yer: Dictionary


func _al(ad: String) -> PackedByteArray:
	var q: Array = _yer[ad]
	return _d.slice(int(q[0]), int(q[0]) + int(q[1]))


# ------------------------------------------------------------ sorgular
func icerde(x: float, z: float) -> bool:
	return x > bas + 1.0 and z > bas + 1.0 and x < bas + n * .5 - 2.0 and z < bas + n * .5 - 2.0


func _k(x: float, z: float) -> int: # en yakin ornek noktasi
	return roundi((z - bas) * 2.0) * n + roundi((x - bas) * 2.0)


func _ara(g: PackedByteArray, x: float, z: float, yedek := 0.0) -> float:
	var fx := (x - bas) * 2.0
	var fz := (z - bas) * 2.0
	var i := int(fx)
	var j := int(fz)
	var k := (j * n + i) * 2
	var a := g.decode_s16(k) * .01
	var b := g.decode_s16(k + 2) * .01
	var c := g.decode_s16(k + n * 2) * .01
	var e := g.decode_s16(k + n * 2 + 2) * .01
	return lerpf(lerpf(a if a > YOK else yedek, b if b > YOK else yedek, fx - i), lerpf(c if c > YOK else yedek, e if e > YOK else yedek, fx - i), fz - j)


## Basilan yuzey. y: soranin yuksekligi; koprunun altindaysa alttaki, ustundeyse ustteki zemin
func yuzey(x: float, z: float, y := INF) -> float:
	var u := ust.decode_s16(_k(x, z) * 2) * .01
	if u > YOK and y > u - 1.0:
		return _ara(ust, x, z, u)
	return _ara(alt, x, z)


func tepesi(x: float, z: float) -> float:
	return tepe.decode_s16(_k(x, z) * 2) * .01


func turu(x: float, z: float) -> int:
	return serit[_k(x, z)]


## Nokta tasin, topragin ya da damin icinde mi
func kati(q: Vector3, pay: float) -> bool:
	var k := _k(q.x, q.z) * 2
	if q.y < tepe.decode_s16(k) * .01 + .05:
		return true
	var u := ust.decode_s16(k) * .01
	if u > YOK and q.y < u + pay and q.y > tavan.decode_s16(k) * .01 - .15:
		return true
	return q.y < _ara(alt, q.x, q.z) + pay


var tas_mat: ShaderMaterial


# ------------------------------------------------------------ kurulum
func kur(d: Dunya) -> void:
	_d = FileAccess.get_file_as_bytes(Dunya.V + "kale.bin")
	var J: Dictionary = d._json("kale.json")
	_yer = J.yer
	bas = J.bas
	n = int(J.n)
	alt = _al("alt")
	ust = _al("ust")
	tavan = _al("tavan")
	tepe = _al("tepe")
	serit = _al("serit")
	for p: Array in J.yol:
		rampa.append(Vector3(p[0], p[2], p[1]))
	for p: Array in J.ic:
		gezinti.append(Vector2(p[0], p[1]))
	carp = _al("carp").to_float32_array()
	for s in range(0, carp.size(), 6):
		for j in range(floori((minf(carp[s + 1], carp[s + 3]) - 1.2) / 8.0), floori((maxf(carp[s + 1], carp[s + 3]) + 1.2) / 8.0) + 1):
			for i in range(floori((minf(carp[s], carp[s + 2]) - 1.2) / 8.0), floori((maxf(carp[s], carp[s + 2]) + 1.2) / 8.0) + 1):
				var k := Vector2i(i, j)
				if not carp_iz.has(k):
					carp_iz[k] = PackedInt32Array()
				carp_iz[k].append(s)
	_arazi(d, J.delik)
	var p := {"renk": load("res://doku/kale_renk.png"), "kabart": load("res://doku/kale_kabart.png"), "gurultu": Modeller.doku("gurultu"),
		"ince_n": Modeller.doku("siva_n"), "ince_t": Modeller.doku("toprak"), "ince_tn": Modeller.doku("toprak_n"), "ince_o": Modeller.doku("cimen"), "ince_on": Modeller.doku("cimen_n")}
	var tas := Modeller.mat("kale_tas", p)
	tas_mat = tas
	var top := Modeller.mat("hoyuk", p)
	for ad: String in ["tas", "yakin"]:
		_ag(ad, tas, true)
	for ad: String in ["zemin", "hendek"]:
		_ag(ad, top, false)
	_bayraklar(J)
	_bitkiler(d, J.agac)
	_otlar(d, J.ot)
	for q: Array in J.lamba:
		var o := OmniLight3D.new()
		o.position = Vector3(q[0], q[1], q[2])
		o.light_color = Color(1, .70, .40)
		o.light_energy = 1.5
		o.omni_range = 7.0
		o.distance_fade_enabled = true
		o.distance_fade_begin = 45.0
		o.distance_fade_length = 15.0
		add_child(o)
	_d = PackedByteArray()


## Sehir parcasinin arazisi kalenin altinda kesilir, kesik kareler hazir yuzeyle tamamlanir
func _arazi(d: Dunya, delik: Array) -> void:
	var yok := {}
	for q: float in delik: # 96x96, z ekseni -240'tan baslar; parca -300'den
		yok[int(q) + 12 * 96] = true
	for k in 96 * 96:
		if not yok.has(k):
			arazi_ix.append_array(d._zemin_ix.slice(k * 6, k * 6 + 6))
	arazi_ix.append_array(d._zemin_ix.slice(96 * 96 * 6))
	halka.resize(Mesh.ARRAY_MAX)
	var v := _al("halka_p").to_vector3_array()
	for i in v.size():
		v[i].z += 60.0
	halka[Mesh.ARRAY_VERTEX] = v
	halka[Mesh.ARRAY_NORMAL] = _al("halka_n").to_vector3_array()
	halka[Mesh.ARRAY_INDEX] = _al("halka_t").to_int32_array()


func _ag(ad: String, m: Material, uv: bool) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _al(ad + "_p").to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = _al(ad + "_n").to_vector3_array()
	if uv:
		a[Mesh.ARRAY_TEX_UV] = _al(ad + "_u").to_vector2_array()
	a[Mesh.ARRAY_CUSTOM0] = _al(ad + "_k")
	a[Mesh.ARRAY_CUSTOM1] = _al(ad + "_c")
	a[Mesh.ARRAY_INDEX] = _al(ad + "_t").to_int32_array()
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	me.surface_set_material(0, m)
	var o := MeshInstance3D.new()
	o.name = ad
	o.mesh = me
	add_child(o)


func _bayraklar(J: Dictionary) -> void:
	var bm := PlaneMesh.new()
	bm.orientation = PlaneMesh.FACE_Z
	bm.size = Vector2(10.5, 7)
	bm.subdivide_width = 26
	bm.subdivide_depth = 4
	bm.center_offset = Vector3(5.35, 0, 0)
	bm.material = Modeller.mat("bayrak")
	var bn := MeshInstance3D.new()
	bn.mesh = bm
	bn.position = Vector3(J.bayrak[0], J.bayrak[1] - 1.35, J.bayrak[2])
	bn.rotation.y = -.5
	bn.scale = Vector3.ONE * .36
	bn.extra_cull_margin = 3
	add_child(bn)
	var q := PlaneMesh.new() # koprunun korkulugundaki asili bayraklar
	q.orientation = PlaneMesh.FACE_Z
	q.size = Vector2.ONE
	q.material = Modeller.mat("bayrak", {"asili": true})
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = J.bayraklar.size()
	for i in J.bayraklar.size():
		var b: Array = J.bayraklar[i]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, b[3]).scaled_local(Vector3(b[4], b[5], 1)), Vector3(b[0], b[1] - b[5] * .5, b[2])))
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	o.visibility_range_end = 700.0
	add_child(o)


func _bitkiler(d: Dunya, L: Array) -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = 27
	var buf := {}
	for q: Array in L: # x z tur boy yukseklik
		var tur: int = {"selvi": 2, "agac": 0, "cali": 3, "cam": 1}[q[2]]
		var h: float = (d.agaclar[tur][0][0] as Mesh).get_aabb().end.y
		var o: float = q[3] / h
		var y: float = q[4] - .1
		var r := Color(rr.randf_range(.62, .80), rr.randf_range(.60, .72), rr.randf_range(.55, .75), rr.randf()) # olgun yaprak yesili
		if q[2] == "cali": # yalniz yaprakli ust kismi gorunur
			o *= 2.3
			y -= q[3] * 1.25
			r = Color(rr.randf_range(1.0, 1.3), rr.randf_range(.92, 1.08), rr.randf_range(.55, .8), rr.randf())
		var b := Basis(Vector3.UP, rr.randf() * TAU).scaled(Vector3.ONE * o)
		if not buf.has(tur):
			buf[tur] = PackedFloat32Array()
		buf[tur].append_array([b.x.x, b.y.x, b.z.x, q[0], b.x.y, b.y.y, b.z.y, y, b.x.z, b.y.z, b.z.z, q[1], r.r, r.g, r.b, r.a])
	for tur: int in buf:
		for q: Array in d.agaclar[tur]:
			d._mm(q[0], buf[tur], q[2], q[3], q[1])


## Yamactaki ve avludaki kuru ot obekleri
func _otlar(d: Dunya, L: Array) -> void:
	var y := Yapi.new()
	var rr := RandomNumberGenerator.new()
	rr.seed = 3
	for k in 16:
		var a := rr.randf() * TAU
		var yon := Vector3(cos(a), 0, sin(a))
		var yan := Vector3(-yon.z, 0, yon.x) * rr.randf_range(.007, .013)
		var h := rr.randf_range(.18, .42)
		var e := rr.randf_range(.06, .20) # disa yatma
		var p0 := yon * rr.randf_range(.0, .07)
		var p1 := p0 + yon * e * .35 + Vector3.UP * h * .6
		var p2 := p0 + yon * e + Vector3.UP * h
		var i := y.v.size()
		y.v.append_array([p0 - yan, p0 + yan, p1 + yan * .8, p1 - yan * .8, p2])
		for q in 5:
			y.n.append(Vector3.UP)
			y.c.append([Color(.36, .30, .17), Color(.36, .30, .17), Color(.66, .56, .33), Color(.66, .56, .33), Color(.80, .71, .47)][q])
			y.u.append(Vector2(.9, [0.0, 0.0, .7, .7, 1.0][q]))
		y.t.append_array([i, i + 1, i + 2, i, i + 2, i + 3, i + 3, i + 2, i + 4])
	var ag := y.ag(Modeller.mat("ot"))
	var b := _al("ot").to_float32_array()
	for q: Array in L:
		d._mm(ag, b.slice(int(q[0]) * 16, int(q[0] + q[1]) * 16), 80.0, false)
