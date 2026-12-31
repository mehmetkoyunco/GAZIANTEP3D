class_name Insan
## Insan modelleri (veri/insan.bin, araclar/12_insan.py): govde ve giysi aglari, kemik hareketleri dokusu.
## Ornek degerleri (INSTANCE_CUSTOM): x renk tohumu, y yuruyus klibi + evre, z durus klibi + evre, w durusun payi (0 yurur, 1 durur)

const TUR := ["gomlek", "mont", "genc", "yasli", "takim", "pardosu", "tunik", "kot", "bluz", "oglan", "kiz", "surucu", "semsiye", "usta", "cekic", "bardak"]
const NK := 18 # kemik

static var _ag := {} # tur -> ayrinti basamaklari
static var hareket: ImageTexture
static var klip := {} # ad -> [sira, ilk kare, kare sayisi, dongude alinan yol (m) ya da sure (sn)]
static var eklem := {} # durustaki eklem yerleri
static var m0 := [] # surucu: yontuldugu pozun ters kemik matrisleri
static var sem := {} # semsiyenin tepesi ve ekseni (elin durustaki yerine gore)
static var boy := {} # tur -> boy carpani (cocuklar)


static func yukle() -> bool:
	if hareket:
		return true
	var f := FileAccess.open("res://veri/insan.bin", FileAccess.READ)
	if f == null:
		push_error("Eksik veri: insan.bin")
		return false
	var n := f.get_32()
	var J: Dictionary = JSON.parse_string(f.get_buffer(n).get_string_from_utf8())
	var o := 4 + n
	for q: Dictionary in J.parca:
		f.seek(o + int(q.yer))
		var b := f.get_buffer(int(q.boy)).decompress(int(q.ham), FileAccess.COMPRESSION_DEFLATE)
		var k := int(q.kose)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = b.slice(0, k * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = b.slice(k * 12, k * 24).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = b.slice(k * 24, k * 32).to_vector2_array()
		a[Mesh.ARRAY_TEX_UV2] = b.slice(k * 32, k * 40).to_vector2_array()
		var t := TUR.find(q.tur)
		var c := PackedColorArray()
		c.resize(k)
		for i in k:
			c[i] = Color8(b[k * 40 + i * 4], b[k * 40 + i * 4 + 1], t, 255)
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_CUSTOM0] = b.slice(k * 44, k * 48)
		a[Mesh.ARRAY_CUSTOM1] = b.slice(k * 48, k * 52)
		var u := b.slice(k * 52, k * 52 + int(q.ucgen) * 12).to_int32_array()
		u.reverse() # Godot'ta on yuz saat yonunde
		a[Mesh.ARRAY_INDEX] = u
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		m.custom_aabb = AABB(Vector3(-1.2, -.3, -1.2), Vector3(2.4, 2.6, 2.4))
		if not _ag.has(q.tur):
			_ag[q.tur] = []
		(_ag[q.tur] as Array).append(m)
		if q.m0 and m0.is_empty():
			for i in NK:
				m0.append(_mat(q.m0, i * 12))
	var h: Array = J.hareket
	f.seek(o + int(h[0]))
	var kare := int(J.kare)
	hareket = ImageTexture.create_from_image(Image.create_from_data(NK * 3, kare, false, Image.FORMAT_RGBAF, f.get_buffer(int(h[1])).decompress(int(h[2]), FileAccess.COMPRESSION_DEFLATE)))
	for i in J.klip.size():
		var q: Array = J.klip[i]
		klip[q[0]] = [i, int(q[1]), int(q[2]), float(q[3])]
	for k: String in J.eklem:
		eklem[k] = Vector3(J.eklem[k][0], J.eklem[k][1], J.eklem[k][2])
	boy = J.boy
	sem = J.semsiye
	return true


static func _mat(a: Array, o: int) -> Transform3D: # 3x4, satir satir
	return Transform3D(Vector3(a[o], a[o + 4], a[o + 8]), Vector3(a[o + 1], a[o + 5], a[o + 9]), Vector3(a[o + 2], a[o + 6], a[o + 10]), Vector3(a[o + 3], a[o + 7], a[o + 11]))


static func malzeme(p := {}) -> ShaderMaterial:
	yukle()
	var K := PackedVector2Array()
	K.resize(16)
	for ad: String in klip:
		K[klip[ad][0]] = Vector2(klip[ad][1], klip[ad][2])
	var m := Modeller.mat("insan", {"hareket": hareket, "klip": K, "gurultu": Modeller.doku("gurultu"), "forma": Modeller.doku("forma"),
		"sem_t": Vector3(sem.tepe[0], sem.tepe[1], sem.tepe[2]), "sem_e": Vector3(sem.eks[0], sem.eks[1], sem.eks[2])})
	for k: String in p:
		m.set_shader_parameter(k, p[k])
	return m


static func model(tur: String, lod: int) -> Mesh:
	yukle()
	var l: Array = _ag[tur]
	return l[mini(lod, l.size() - 1)]


## Klip adi ve evre (0..1) -> golgelendiriciye verilecek sayi
static func kl(ad: String, evre := 0.0) -> float:
	return float(klip[ad][0]) + clampf(fposmod(evre, 1.0), 0.0, .9999)


## b ekseni a'dan b'ye bakan cerceve; k: kutup (z ekseninin yonu)
static func cer(a: Vector3, b: Vector3, k: Vector3) -> Transform3D:
	var y := (b - a).normalized()
	var z := (k - y * k.dot(y)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), a)


static func _ik(a: Vector3, b: Vector3, l1: float, l2: float, k: Vector3) -> Vector3:
	var d := b - a
	var L := clampf(d.length(), absf(l1 - l2) + .01, l1 + l2 - .001)
	var u := d.normalized()
	var x := (l1 * l1 - l2 * l2 + L * L) / (2.0 * L)
	return a + u * x + (k - u * k.dot(u)).normalized() * sqrt(maxf(l1 * l1 - x * x, 0.0))


static func _cev(R: Basis, c: Vector3) -> Transform3D: # c noktasi cevresinde donus
	return Transform3D(R, c - R * c)


## Bisiklet surucusunun iskeleti. Model duzeni: on +z, sol +x (bisiklette dugum yarim tur doner)
class Surucu:
	var doku: ImageTexture
	var _b := PackedFloat32Array()
	var _M: Array[Transform3D] = []
	var _ters := {} # durustaki kemik cercevelerinin tersi
	var _m0: Array[Transform3D] = []

	func _init() -> void:
		Insan.yukle()
		_b.resize(NK * 12)
		for i in NK:
			_M.append(Transform3D.IDENTITY)
			_m0.append(Insan.m0[i])
		var e := Insan.eklem
		for k: String in ["L", "R"]:
			_ters["om" + k] = Insan.cer(e["om" + k], e["di" + k], Vector3(0, 0, -1)).affine_inverse()
			_ters["di" + k] = Insan.cer(e["di" + k], e["bi" + k], Vector3(0, 0, -1)).affine_inverse()
			_ters["ka" + k] = Insan.cer(e["ka" + k], e["dz" + k], Vector3(0, 0, 1)).affine_inverse()
			_ters["dz" + k] = Insan.cer(e["dz" + k], e["ay" + k], Vector3(0, 0, 1)).affine_inverse()
		doku = ImageTexture.create_from_image(Image.create_from_data(NK * 3, 1, false, Image.FORMAT_RGBAF, _b.to_byte_array()))

	## kal: kalca eklemlerinin ortasi, eg: govdenin one egimi, yat: govdenin yana yatisi, bas: basin donusu (mutlak), pedal: ayak topunun yeri (sol, sag), ayakeg: ayak egimi, tutak: gidon tutamaklari, bilek: elin egimi
	func poz(kal: Vector3, eg: float, yat: float, don: float, bas: Basis, pedal: Array[Vector3], ayakeg: Array[float], tutak: Array[Vector3], gidon: Basis, diz_ac: float) -> void:
		var e := Insan.eklem
		var R := Basis(Vector3.UP, don * .3) * Basis(Vector3.RIGHT, eg * .72) * Basis(Vector3.BACK, yat)
		var kaL: Vector3 = e.kaL
		var ort := Vector3(0, kaL.y, kaL.z)
		_M[0] = Transform3D(R, kal - R * ort)
		R = Basis(Vector3.UP, don * .6) * Basis(Vector3.RIGHT, eg * .95) * Basis(Vector3.BACK, yat * .5)
		_M[1] = Transform3D(R, _M[0] * (e.bel as Vector3) - R * (e.bel as Vector3))
		R = Basis(Vector3.UP, don) * Basis(Vector3.RIGHT, eg * 1.08) * Basis(Vector3.BACK, yat * .2)
		_M[2] = Transform3D(R, _M[1] * (e.gogus as Vector3) - R * (e.gogus as Vector3))
		var by: Vector3 = (e.boyun as Vector3) * .4 + (e.bas as Vector3) * .6
		_M[3] = Transform3D(bas, _M[2] * by - bas * by)
		for i in 2:
			var k := "L" if i == 0 else "R"
			var s := 1.0 if i == 0 else -1.0
			# kol: el tutamagi kavrar, bas parmak ortaya bakar
			var el := gidon * Basis(Vector3.RIGHT, .42) * Basis(Vector3(0, s, 0), Vector3(0, 0, -1), Vector3(-s, 0, 0))
			var bi: Vector3 = tutak[i] - el * Vector3(-s * .031, -.080, 0)
			var om: Vector3 = _M[2] * (e["om" + k] as Vector3)
			var l1 := ((e["di" + k] as Vector3) - (e["om" + k] as Vector3)).length()
			var l2 := ((e["bi" + k] as Vector3) - (e["di" + k] as Vector3)).length()
			var ku := Vector3(s * .80, -.75, -.35)
			var di := Insan._ik(om, bi, l1, l2, ku)
			var u := (bi - om).normalized()
			bi = om + u * minf((bi - om).length(), l1 + l2 - .001)
			var kn := di - om - u * (di - om).dot(u)
			_M[4 + i * 3] = Insan.cer(om, di, kn) * (_ters["om" + k] as Transform3D)
			_M[5 + i * 3] = Insan.cer(di, bi, kn) * (_ters["di" + k] as Transform3D)
			var ce := Basis(Vector3.RIGHT, -.10) * Basis(Vector3.BACK, s * .33)
			var eR := el * ce.inverse()
			_M[6 + i * 3] = Transform3D(eR, bi - eR * (e["bi" + k] as Vector3))
			# bacak: ayagin topu pedalda
			var aR := Basis(Vector3.UP, s * .10) * Basis(Vector3.RIGHT, ayakeg[i])
			var pa: Vector3 = e["pa" + k]
			var ay := pedal[i] - aR * Vector3(pa.x, 0.0, pa.z) + aR * (e["ay" + k] as Vector3)
			var h: Vector3 = _M[0] * (e["ka" + k] as Vector3)
			l1 = ((e["dz" + k] as Vector3) - (e["ka" + k] as Vector3)).length()
			l2 = ((e["ay" + k] as Vector3) - (e["dz" + k] as Vector3)).length()
			ku = Vector3(s * diz_ac, .35, 1.0)
			var dz := Insan._ik(h, ay, l1, l2, ku)
			u = (ay - h).normalized()
			ay = h + u * minf((ay - h).length(), l1 + l2 - .001)
			_M[10 + i * 3] = Insan.cer(h, dz, ku) * (_ters["ka" + k] as Transform3D)
			_M[11 + i * 3] = Insan.cer(dz, ay, ku) * (_ters["dz" + k] as Transform3D)
			_M[12 + i * 3] = Transform3D(aR, ay - aR * (e["ay" + k] as Vector3))
		_M[16] = _M[0]
		_M[17] = _M[0]
		for i in NK:
			var m := _M[i] * _m0[i]
			var o := i * 12
			for r in 3:
				_b[o + r * 4] = m.basis.x[r]
				_b[o + r * 4 + 1] = m.basis.y[r]
				_b[o + r * 4 + 2] = m.basis.z[r]
				_b[o + r * 4 + 3] = m.origin[r]
		doku.update(Image.create_from_data(NK * 3, 1, false, Image.FORMAT_RGBAF, _b.to_byte_array()))
