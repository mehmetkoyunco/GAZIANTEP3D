extends Node3D
## Okul, hastane, fakulte, belediye ve benzeri kamu binalarinin uzerindeki adlar (araclar/4_sehir.mjs -> veri/kurum.json). Yalniz yakindakiler yaratilir, her adimda en cok bir tane.
const GOR := 320.0
const H := 200.0
const RENK := [Color(.80, .10, .12), Color(.66, .12, .13), Color(.15, .22, .38), Color(.17, .19, .23), Color(.95, .95, .93)] # hastane, okul, universite, kamu, park
const ISIK := [2.0, .5, .6, .6, .8]
var L: Array = []
var kova := {} # 200 m'lik kare -> buyuk yazilar
var kucuk := {} # 50 m'lik kare -> sokak adi, durak adi gibi 100 m'den yakinda okunan yazilar
var G := PackedFloat32Array() # yazinin yaratilacagi en buyuk uzaklik
var K := PackedFloat32Array() # x, z, yuzun yonu (x, z)
var var_olan := {}
var mal: Array = []
var _sayac := 0.0
var _gece := -1.0


func _ready() -> void:
	name = "kurum"
	for i in RENK.size():
		var m := StandardMaterial3D.new()
		m.albedo_color = RENK[i]
		m.roughness = .5
		m.metallic = .15
		m.emission_enabled = true
		m.emission = RENK[i]
		m.emission_energy_multiplier = 0.0
		mal.append(m)
	for d: String in ["kurum", "kurum_park", "kurum_tunel", "kurum_yol"]:
		var y := "res://veri/%s.json" % d
		if FileAccess.file_exists(y):
			L.append_array(JSON.parse_string(FileAccess.get_file_as_string(y)))
	G.resize(L.size())
	K.resize(L.size() * 4)
	for i in L.size():
		var y: Array = L[i]
		var g := clampf(float(y[6]) * 480.0, 40.0, GOR) # harf boyuna gore
		G[i] = g
		K[i * 4] = y[1]
		K[i * 4 + 1] = y[3]
		K[i * 4 + 2] = y[4]
		K[i * 4 + 3] = y[5]
		var h := 50.0 if g <= 100.0 else H
		var m := kucuk if g <= 100.0 else kova
		var k := Vector2i(floori(float(y[1]) / h), floori(float(y[3]) / h))
		if not m.has(k):
			m[k] = PackedInt32Array()
		m[k].append(i)


func gece_ver(g: float) -> void:
	if absf(g - _gece) < .02:
		return
	_gece = g
	for i in mal.size():
		(mal[i] as StandardMaterial3D).emission_energy_multiplier = float(ISIK[i]) * g


func _process(dt: float) -> void:
	_sayac += dt
	if _sayac < .04:
		return
	_sayac = 0.0
	var k := get_viewport().get_camera_3d()
	if not k:
		return
	var p := k.global_position
	for i: int in var_olan.keys():
		var dx := K[i * 4] - p.x
		var dz := K[i * 4 + 1] - p.z
		if dx * dx + dz * dz > G[i] * G[i] * 1.9:
			(var_olan[i] as Node).queue_free()
			var_olan.erase(i)
	_en = -1
	_uz = 1.0
	_ara(kova, H, p)
	_ara(kucuk, 50.0, p)
	if _en >= 0:
		_yarat(_en)


var _en := -1
var _uz := 1.0


func _ara(m: Dictionary, h: float, p: Vector3) -> void: # gorunecek en yakin yazi (uzakligi kendi sinirina oranla)
	var c := Vector2i(floori(p.x / h), floori(p.z / h))
	for a in range(-2, 3):
		for b in range(-2, 3):
			var l: Variant = m.get(c + Vector2i(a, b))
			if l == null:
				continue
			for i: int in (l as PackedInt32Array):
				var dx := p.x - K[i * 4]
				var dz := p.z - K[i * 4 + 1]
				var g := G[i]
				var d := (dx * dx + dz * dz) / (g * g)
				if d < _uz and (g > 200.0 or dx * K[i * 4 + 2] + dz * K[i * 4 + 3] > -.5) and not var_olan.has(i):
					_uz = d
					_en = i


func _yarat(i: int) -> void:
	var y: Array = L[i]
	var t := TextMesh.new()
	t.text = y[0]
	t.font_size = 32
	t.pixel_size = float(y[6]) / 22.9
	t.depth = .07 if float(y[6]) > .5 else (.03 if float(y[6]) > .2 else .006)
	t.curve_step = 5.0
	t.material = mal[int(y[7])]
	var o := MeshInstance3D.new()
	o.mesh = t
	o.position = Vector3(y[1], y[2], y[3])
	o.rotation.y = atan2(float(y[4]), float(y[5]))
	o.visibility_range_end = clampf(float(y[6]) * 480.0, 40.0, 400.0) + 6.0
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)
	var_olan[i] = o
