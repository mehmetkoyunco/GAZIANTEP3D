class_name Hava
extends Node3D
## Hava durumu: gokyuzu, isik, sis, yagmur, kar, islaklik ve kar ortusu. V tusuyla ya da menuden degisir; "kendiliginden" secenginde zamanla doner.

enum { GUNES, PARCALI, KAPALI, YAGMUR, SAGANAK, SIS, KAR }
const AD := ["Güneşli", "Parçalı bulutlu", "Kapalı", "Yağmurlu", "Sağanak yağış", "Sisli", "Karlı"]
# bulut ortusu, koyuluk, gunes payi, yagmur, kar, sis, ruzgar, tul bulut
const D := [
	[.24, .0, 1.0, .0, .0, .0, .3, .45],
	[.46, .0, 1.0, .0, .0, .02, .5, .35],
	[1.0, .30, .13, .0, .0, .06, .5, .0],
	[1.0, .58, .06, .55, .0, .13, .6, .0],
	[1.0, .92, .02, 1.0, .0, .24, 1.0, .0],
	[.80, .10, .10, .0, .0, 1.0, .1, .0],
	[1.0, .16, .10, .0, .85, .24, .35, .0]]
# kendiliginden: bir havadan sonra hangileri gelir
const SONRA := [[1, 1, 1, 5], [0, 0, 2, 2], [1, 3, 3, 6], [2, 2, 4, 1], [3, 2], [0, 1], [2, 2]]

var secim := -1 # -1 kendiliginden
var soguk := false
var tur := GUNES
var d: PackedFloat32Array = D[0]
var islak := 0.0
var kar_ort := 0.0
var kay := Vector2.ZERO # bulutlarin kaymasi (m)
var ruz := Vector2(-3.0, 1.2)
var golge_pay := 1.0 # gunesin onunden gecen bulut
var simsek := 0.0
var degisti := true # gokyuzu ve isik yeniden ayarlanmali
var _sure := 200.0
var _hizli := 0.0
var _iri: PackedByteArray
var _gur: Image
var _rs := RandomNumberGenerator.new()
var _sims := 6.0
var _zaman := 0.0
var far := 0.0 # farlar ve isiklar yanar: yagis, sis
var ortu := 1.0 # 1 acik gok, 0 tunelde
var _dam: Array[MultiMeshInstance3D] = [] # yakin yagmur, uzak yagmur, yakin kar, uzak kar
var _sic: MultiMeshInstance3D
var _sk := 0
var _sb := 0.0
var _kay := Vector3.ZERO
var _kark := Vector3.ZERO
var _goz := Vector3.INF
var _ghiz := Vector3.ZERO

const KUTU := [Vector3(24, 14, 24), Vector3(64, 30, 64), Vector3(22, 13, 22), Vector3(58, 28, 58)]
const ADET := [5200, 6500, 6000, 9000]
const SN := 460 # ayni anda gorunen sicrama


func yagis_kur() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	for i in 4:
		var b := PackedFloat32Array()
		b.resize(int(ADET[i]) * 12)
		for k in int(ADET[i]):
			b[k * 12] = 1.0
			b[k * 12 + 5] = 1.0
			b[k * 12 + 10] = 1.0
		_dam.append(_mm(q, int(ADET[i]), Modeller.mat("yagis", {"kutu": KUTU[i], "kar": i > 1, "kalin": [.0011, .0016, .0052, .0075][i]})))
		_dam[i].multimesh.buffer = b
	_sic = _mm(q, SN, Modeller.mat("sicra"), true)
	for k in SN:
		_sic.multimesh.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3(0, -9000, 0)))
		_sic.multimesh.set_instance_custom_data(k, Color(-99, 0, 0, 0))


func _mm(ag: Mesh, n: int, m: ShaderMaterial, oz := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = oz
	mm.mesh = ag
	mm.instance_count = n
	mm.custom_aabb = AABB(Vector3(-60000, -9999, -60000), Vector3(120000, 20000, 120000))
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.visible = false
	add_child(i)
	return i


## Yagmur ve kar: bakanin cevresinde. acik: ustu acik mi (tunelde degil), renk: gogun aydinligi
func yagis(dt: float, goz: Vector3, on: Vector3, yer: float, acik: bool, renk: Color, dunya: Dunya) -> void:
	ortu = move_toward(ortu, 1.0 if acik else 0.0, dt * 2.5)
	var h := (goz - _goz) / maxf(dt, .001) if _goz.is_finite() else Vector3.ZERO
	_goz = goz
	_ghiz = _ghiz.lerp(h if h.length() < 90.0 else Vector3.ZERO, 1.0 - exp(-dt * 9.0))
	var yh := Vector3(ruz.x * .36, -7.6, ruz.y * .36)
	var kh := Vector3(ruz.x * .42, -1.15, ruz.y * .42)
	_kay += yh * dt
	_kark += kh * dt
	var yk := goz.y - yer
	var yuksek := 1.0 - smoothstep(700.0, 1100.0, yk) # bulutlarin ustunde yagmaz
	var c := Vector3(renk.r, renk.g, renk.b)
	for i in 4:
		var kar := i > 1
		var g: float = d[4 if kar else 3]
		var n := int(float(ADET[i]) * clampf(g, 0.0, 1.0)) if ortu * yuksek > .01 else 0
		_dam[i].visible = n > 0
		if n == 0:
			continue
		_dam[i].multimesh.visible_instance_count = n
		var m: ShaderMaterial = _dam[i].material_override
		var k: Vector3 = _kark if kar else _kay
		var kt: Vector3 = KUTU[i] * 16.0
		m.set_shader_parameter("kay", Vector3(fposmod(k.x, kt.x), fposmod(k.y, kt.y), fposmod(k.z, kt.z)))
		m.set_shader_parameter("hiz", kh if kar else yh)
		m.set_shader_parameter("goz_hiz", _ghiz)
		m.set_shader_parameter("renk", c)
		m.set_shader_parameter("zemin_y", yer)
		m.set_shader_parameter("gor", ortu * yuksek)
	_sic.visible = d[3] > .02 and ortu > .01 and yk < 25.0
	if not _sic.visible:
		return
	var m: ShaderMaterial = _sic.material_override
	m.set_shader_parameter("an", _zaman)
	m.set_shader_parameter("renk", c * 1.1)
	m.set_shader_parameter("gor", ortu)
	_sb = minf(_sb + SN * d[3] * dt / .27, 60.0)
	var il := Vector2(on.x, on.z).normalized() * 6.0
	while _sb >= 1.0:
		_sb -= 1.0
		var a := _rs.randf() * TAU
		var r := 10.5 * sqrt(_rs.randf())
		var x := goz.x + il.x + cos(a) * r
		var z := goz.z + il.y + sin(a) * r
		_sic.multimesh.set_instance_transform(_sk, Transform3D(Basis.IDENTITY, Vector3(x, dunya.yukseklik(x, z, goz.y), z)))
		_sic.multimesh.set_instance_custom_data(_sk, Color(_zaman + _rs.randf() * dt, _rs.randf(), 0, 0))
		_sk = (_sk + 1) % SN


func dokular() -> Dictionary: # gokyuzu golgelendiricisinin uc boyutlu gurultuleri
	var b := FileAccess.get_file_as_bytes("res://veri/bulut.bin")
	_iri = b.slice(0, 128 * 32 * 128)
	var yap := func(o: int, w: int, h: int, n: int) -> ImageTexture3D:
		var l: Array[Image] = []
		for z in n:
			l.append(Image.create_from_data(w, h, false, Image.FORMAT_R8, b.slice(o + z * w * h, o + (z + 1) * w * h)))
		var t := ImageTexture3D.new()
		t.create(Image.FORMAT_R8, w, h, n, false, l)
		return t
	_gur = Modeller.doku("gurultu").get_image()
	if _gur.is_compressed():
		_gur.decompress()
	_gur.convert(Image.FORMAT_RGBA8)
	_gur.resize(32, 32, Image.INTERPOLATE_TRILINEAR) # golgelendiricideki yumusak ornekle ayni
	return {"iri": yap.call(0, 128, 32, 128), "ince": yap.call(128 * 32 * 128, 32, 32, 32)}


func sec(n: int, hemen := false) -> void: # n: -1 kendiliginden
	secim = n
	_sure = _rs.randf_range(150.0, 330.0)
	if n >= 0:
		tur = n
	_hizli = 14.0
	if hemen:
		d = D[tur]
		islak = clampf(d[3] * 1.6, 0.0, 1.0)
		kar_ort = 1.0 if d[4] > 0.0 else 0.0
		_hizli = 0.0
	degisti = true


func ad(gece := false) -> String: # gece "gunesli" denmez
	return "Açık" if gece and tur == GUNES else AD[tur]


func sonraki() -> void: # V tusu ve menu dugmesi: sirayla butun havalar, en sonda kendiliginden
	sec(-1 if secim == KAR else secim + 1)


func guncelle(dt: float, gunes: Vector3) -> void:
	_zaman += dt
	if secim < 0:
		_sure -= dt
		if _sure < 0.0:
			var L: Array = SONRA[tur]
			tur = L[_rs.randi() % L.size()]
			if tur == KAR and not soguk: # yazin kendiliginden kar yagmaz
				tur = YAGMUR
			_sure = _rs.randf_range(170.0, 380.0)
	_hizli = maxf(_hizli - dt, 0.0)
	var h: Array = D[tur]
	var a := dt / (5.0 if _hizli > 0.0 else 16.0)
	for i in d.size():
		if absf(d[i] - h[i]) > .0005:
			d[i] = move_toward(d[i], h[i], a)
			degisti = true
	var i0 := islak
	var k0 := kar_ort
	islak = move_toward(islak, clampf(d[3] * 1.7 + d[4] * .25, 0.0, 1.0), dt / 11.0 if d[3] > .05 else dt / 75.0)
	kar_ort = move_toward(kar_ort, 1.0 if d[4] > .1 else 0.0, dt * d[4] / 34.0 if d[4] > .1 else dt / (30.0 if d[3] > .1 else 55.0))
	if islak != i0 or kar_ort != k0:
		degisti = true
	ruz = Vector2(-2.6, 1.0).normalized() * (1.5 + d[6] * 8.0)
	kay += ruz * dt * 5.0
	# simsek: saganakta arada bir gokyuzu iki uc kez parlar
	_sims -= dt * smoothstep(.75, .98, d[3])
	simsek = maxf(simsek - dt * 7.0, 0.0)
	if _sims < 0.0:
		_sims = _rs.randf_range(.07, .16) if _rs.randf() < .55 else _rs.randf_range(7.0, 22.0)
		simsek = _rs.randf_range(.5, 1.3)
	golge_pay = lerpf(golge_pay, _ortu(gunes), 1.0 - exp(-dt * 1.2))
	RenderingServer.global_shader_parameter_set("bulut_an", Vector4(kay.x, kay.y, simsek, 0.0))
	far = clampf(maxf(maxf(d[3] * 2.2, d[4] * 1.6), smoothstep(.25, .7, d[5])), 0.0, 1.0)
	RenderingServer.global_shader_parameter_set("hava", Vector4(islak, kar_ort, d[3], far))


func _g(k: Vector2, o: float, kan: int) -> float:
	var n := _gur.get_width()
	return _gur.get_pixel(posmod(int(floorf((k.x + o) * n)), n), posmod(int(floorf((k.y + o) * n)), n))[kan]


func _ortu(y: Vector3) -> float: # gokyuzundeki bulut gunesi ne kadar kapatiyor (golgelendiricideki yogunluk isleviyle ayni)
	if y.y < .06 or d[0] > .8 or _iri.is_empty():
		return 1.0
	var t := 0.0
	for q in 5:
		var h := .10 + q * .16
		var k := Vector2(y.x, y.z) * ((1050.0 + h * 1050.0) / y.y) + kay
		var o := _g(k / 23000.0, 0.0, 0) * .62 + _g(k / 7900.0, .37, 1) * .38
		var c := clampf(lerpf(-.34, 1.40, d[0]) + (o - .5) * 2.3, 0.0, 1.0)
		var pr := smoothstep(0.0, .10, h) * (1.0 - smoothstep(.30, 1.0, h / (.30 + .70 * c)))
		var s := _iri[posmod(int(k.y / 4600.0 * 128.0), 128) * 4096 + int((.12 + h * .76) * 32.0) * 128 + posmod(int(k.x / 4600.0 * 128.0), 128)] / 255.0
		t += clampf((s * (.40 + .60 * pr) - (1.0 - c * .74)) / (c * .74 + .001), 0.0, 1.0)
	return lerpf(1.0, .16, smoothstep(.02, .55, t))
