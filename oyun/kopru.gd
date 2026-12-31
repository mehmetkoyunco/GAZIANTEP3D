class_name Kopru
extends RefCounted
## Kopruler, rampalar, alt gecitler ve tuneller (araclar/yapi.mjs uretir): basilan yuzeyler, duvarlar ve sehrin
## her yerinden gorunen sade hali. Yakindan gorunen ag oyun/veri/y/i_j.bin icinde, sehir parcasiyla birlikte yuklenir.

const YOK := -1e9
const SX := -13200.0 # Dunya ile ayni
const SZ := -12300.0
const PB := 480.0
const PN := 50
const KN := PN * 60 # 8 m'lik kareler
const V := "res://veri/"

var yz: PackedFloat32Array # ax az bx bz | a: sol, sag kenar kotu | b: sol, sag | yari en, sol ve sag yaya payi, sol ve sag bordur, tur
var yb: PackedInt32Array # parca -> blok
var yk: PackedInt32Array # blok * 3601 + kare -> yl icindeki yer
var yl: PackedInt32Array
var cr: PackedFloat32Array # duvarlar: ax az bx bz alt ust
var cb: PackedInt32Array
var ck: PackedInt32Array
var cl: PackedInt32Array
var mat: ShaderMaterial
var uzak := {} # Vector2i -> uzaktan gorunen ag (ornek)
var _kaynak: Array[RID] = []

# son sorgunun sonucu
var kot := YOK # yuzey
var bordur := 0.0 # yaya payinin yoldan yuksekligi
var kenar := 0.0 # yol kenarina isaretli uzaklik (yolda eksi)
var tur := 0 # 1 dolgu, 2 acik kopru, 3 cukur, 4 tunel


func kur(d: Dunya) -> void:
	var f := FileAccess.open(V + "yapi.bin", FileAccess.READ)
	if f == null:
		push_error("Eksik veri: yapi.bin")
		return
	var n := f.get_32()
	var J: Dictionary = JSON.parse_string(f.get_buffer(n).get_string_from_utf8())
	var o := 4 + n
	var al := func(q: Array, k := 0) -> PackedByteArray:
		f.seek(o + int(q[k]))
		return f.get_buffer(int(q[k + 1])).decompress(int(q[k + 2]), FileAccess.COMPRESSION_ZSTD)
	yz = (al.call(J.yuzey) as PackedByteArray).to_float32_array()
	cr = (al.call(J.carp) as PackedByteArray).to_float32_array()
	for ad: String in ["yuzey_iz", "carp_iz"]:
		var b: PackedByteArray = al.call(J[ad])
		var nb := b.decode_s32(0)
		var a1 := 8 + PN * PN * 4
		var bl := b.slice(8, a1).to_int32_array()
		var kr := b.slice(a1, a1 + nb * 4).to_int32_array()
		var li := b.slice(a1 + nb * 4).to_int32_array()
		if ad == "yuzey_iz":
			yb = bl; yk = kr; yl = li
		else:
			cb = bl; ck = kr; cl = li
	var D := Modeller
	var p := {"gurultu": D.doku("gurultu")}
	for a: String in ["asfalt", "beton", "kilit", "cimen"]:
		p[a] = D.doku(a)
		p[a + "_n"] = D.doku(a + "_n")
	mat = D.mat("kopru", p)
	var R := RenderingServer
	for q: Array in J.parca:
		var ag := yuzey_ag(al.call(q, 4), int(q[2]), int(q[3]))
		var orn := R.instance_create()
		R.instance_set_base(orn, ag)
		R.instance_set_transform(orn, Transform3D(Basis.IDENTITY, Vector3(SX + (q[0] + .5) * PB, 0, SZ + (q[1] + .5) * PB)))
		R.instance_geometry_set_cast_shadows_setting(orn, RenderingServer.SHADOW_CASTING_SETTING_OFF)
		R.instance_set_scenario(orn, d._sahne)
		uzak[Vector2i(int(q[0]), int(q[1]))] = orn
		_kaynak.append(ag)


func sil() -> void:
	for r: RID in uzak.values():
		RenderingServer.free_rid(r)
	for r in _kaynak:
		RenderingServer.free_rid(r)
	uzak.clear()
	_kaynak.clear()


## Dosyadaki ag: konum, normal, uv, uv2 (f32), renk (u8x4), sira (i32)
func yuzey_ag(b: PackedByteArray, nv: int, ni: int) -> RID:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var o := 0
	a[Mesh.ARRAY_VERTEX] = b.slice(o, o + nv * 12).to_vector3_array()
	o += nv * 12
	a[Mesh.ARRAY_NORMAL] = b.slice(o, o + nv * 12).to_vector3_array()
	o += nv * 12
	a[Mesh.ARRAY_TEX_UV] = b.slice(o, o + nv * 8).to_vector2_array()
	o += nv * 8
	a[Mesh.ARRAY_TEX_UV2] = b.slice(o, o + nv * 8).to_vector2_array()
	o += nv * 8
	a[Mesh.ARRAY_CUSTOM0] = b.slice(o, o + nv * 4)
	o += nv * 4
	a[Mesh.ARRAY_INDEX] = b.slice(o, o + ni * 4).to_int32_array()
	var ag := RenderingServer.mesh_create()
	RenderingServer.mesh_add_surface_from_arrays(ag, RenderingServer.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	RenderingServer.mesh_surface_set_material(ag, 0, mat.get_rid())
	return ag


## Yakin agin dosyasi (yoksa bos RID)
func yakin(k: Vector2i) -> RID:
	var b := FileAccess.get_file_as_bytes(V + "y/%d_%d.bin" % [k.x, k.y]) if FileAccess.file_exists(V + "y/%d_%d.bin" % [k.x, k.y]) else PackedByteArray()
	if b.is_empty():
		return RID()
	var h := b.slice(0, 16).to_int32_array()
	return yuzey_ag(b.slice(16).decompress(h[2], FileAccess.COMPRESSION_ZSTD), h[0], h[1])


func _kare(x: float, z: float, blok: PackedInt32Array) -> int: # bu yerin izgaradaki yeri ya da -1
	var i := int((x - SX) * .125)
	var j := int((z - SZ) * .125)
	if i < 0 or j < 0 or i >= KN or j >= KN or blok.is_empty():
		return -1
	var b := blok[(j / 60) * PN + i / 60]
	return -1 if b < 0 else b * 3601 + (j % 60) * 60 + i % 60


## Bu yerde ayagin basacagi yapi yuzeyi var mi? y: soranin yuksekligi, en cok 1.2 m yukaridaki yuzeye cikilir.
## Sonuc: kot, bordur, kenar, tur
func bul(x: float, z: float, y: float) -> bool:
	kot = YOK
	var c := _kare(x, z, yb)
	if c < 0:
		return false
	for e in range(yk[c], yk[c + 1]):
		var q := yl[e] * 14
		var ax := yz[q]
		var az := yz[q + 1]
		var vx := yz[q + 2] - ax
		var vz := yz[q + 3] - az
		var L := sqrt(vx * vx + vz * vz)
		if L < .001:
			continue
		vx /= L
		vz /= L
		var px := x - ax
		var pz := z - az
		var t := px * vx + pz * vz
		var o := pz * vx - px * vz # sagdan uzaklik
		var ta := .12 + absf(o) * .12 # donemecte iki parcanin arasindaki kama
		if t < -ta or t > L + ta:
			continue
		var h := yz[q + 8]
		if o < -h - yz[q + 9] or o > h + yz[q + 10]:
			continue
		var u := clampf((o / h + 1.0) * .5, 0.0, 1.0)
		t = clampf(t / L, 0.0, 1.0)
		var k := lerpf(lerpf(yz[q + 4], yz[q + 5], u), lerpf(yz[q + 6], yz[q + 7], u), t)
		if k > y + 1.2 or k < kot + .001:
			continue
		var d := absf(o) - h
		if kot > YOK and k - kot < .3 and d > 0.0 and kenar < 0.0: # ustteki yaya payi, alttaki ise yolun kendisi: yol gecerli
			continue
		kot = k
		kenar = d
		bordur = (yz[q + 11] if o < 0.0 else yz[q + 12]) * smoothstep(-.05, .05, d)
		tur = int(yz[q + 13])
	return kot > YOK


## a-b cizgisinin altindan cukur ya da tunel geciyor mu
func oyuk(a: Vector2, b: Vector2) -> bool:
	for k in 6:
		var p := a.lerp(b, k * .2)
		var c := _kare(p.x, p.y, yb)
		if c < 0:
			continue
		for e in range(yk[c], yk[c + 1]):
			var q := yl[e] * 14
			if yz[q + 13] < 2.5:
				continue
			var d := Vector2(yz[q + 2] - yz[q], yz[q + 3] - yz[q + 1])
			var L := d.length()
			if L < .001:
				continue
			d /= L
			var v := p - Vector2(yz[q], yz[q + 1])
			var t := v.dot(d)
			var o := v.y * d.x - v.x * d.y
			if t > -1.0 and t < L + 1.0 and o > -yz[q + 8] - yz[q + 9] - 1.0 and o < yz[q + 8] + yz[q + 10] + 1.0:
				return true
	return false


## Nokta kopru tabliyesinin, rampa dolgusunun ya da tunelin ustundeki topragin icinde mi (kamera icin)
func kati(p: Vector3, pay: float, zemin: float) -> bool:
	var c := _kare(p.x, p.z, yb)
	if c < 0:
		return false
	for e in range(yk[c], yk[c + 1]):
		var q := yl[e] * 14
		var ax := yz[q]
		var az := yz[q + 1]
		var vx := yz[q + 2] - ax
		var vz := yz[q + 3] - az
		var L := sqrt(vx * vx + vz * vz)
		if L < .001:
			continue
		var t := ((p.x - ax) * vx + (p.z - az) * vz) / L
		var o := ((p.z - az) * vx - (p.x - ax) * vz) / L
		var h := yz[q + 8]
		if t < -.3 or t > L + .3 or o < -h - yz[q + 9] - pay or o > h + yz[q + 10] + pay:
			continue
		var u := clampf((o / h + 1.0) * .5, 0.0, 1.0)
		var k := lerpf(lerpf(yz[q + 4], yz[q + 5], u), lerpf(yz[q + 6], yz[q + 7], u), clampf(t / L, 0.0, 1.0))
		var tr := int(yz[q + 13])
		var y := p.y - k
		if tr == 2:
			if y > -1.35 - pay and y < pay:
				return true
		elif tr == 1:
			if y < pay and p.y > zemin - 1.0:
				return true
		elif tr == 4 and p.y < zemin + pay and (y < pay or y > 4.3 - pay):
			return true
	return false


## Daire (p, r) korkuluga, istinat duvarina ya da ayaga girmisse disari iter; ya: ayaklarin yuksekligi
func it(p: Vector2, r: float, ya: float) -> Array:
	var nr := Vector2.ZERO
	var c := _kare(p.x, p.y, cb)
	if c >= 0:
		for e in range(ck[c], ck[c + 1]):
			var s := cl[e] * 6
			if cr[s + 4] > ya + .5 or cr[s + 5] < ya + .3:
				continue
			var k := Geometry2D.get_closest_point_to_segment(p, Vector2(cr[s], cr[s + 1]), Vector2(cr[s + 2], cr[s + 3]))
			var d := p - k
			var L := d.length()
			if L < r and L > .0001:
				p = k + d / L * r
				nr += d / L
	return [p, nr]
