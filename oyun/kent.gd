extends Node3D
## Tek tek modellenmis buyuk yapilar: Ikonova, Millet Camii, stat... (araclar/21_kent.mjs -> veri/kent.bin). Hep gorunur; ince parcalari yalniz yakindan.
const V := "res://veri/"
var _kalin: SystemFont
var isikli: Array = []
var _gece := -1.0


func kur(ozel: Material, cati: Material, tas: Material = null) -> void:
	name = "kent"
	var f := FileAccess.open(V + "kent.bin", FileAccess.READ)
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(V + "kent.json"))
	for q: Dictionary in J.yer:
		var me := ArrayMesh.new()
		if q.has("oz"):
			_oz(me, f, q.oz, ozel)
		if q.has("ca"):
			_ca(me, f, q.ca, cati)
		if q.has("ts") and tas:
			_ts(me, f, q.ts, tas)
		var o := MeshInstance3D.new()
		o.name = "%s_%s" % [q.ad, q.bol]
		o.mesh = me
		o.position = Vector3(q.x, 0, q.z)
		if q.has("uzak"):
			o.visibility_range_begin = q.uzak[0]
			o.visibility_range_end = q.uzak[1]
			o.visibility_range_begin_margin = 0.0
		if q.get("golgesiz", false):
			o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(o)
	for y: Dictionary in J.get("yazi", []):
		_yazi(y)
	_su(J.get("su", []))


## Fiskiyeler: her havuz tek cizim. Kayit: x, y, z, boy, yaricap
func _su(L: Array) -> void:
	if L.is_empty():
		return
	var g := {}
	for q: Array in L:
		var a := Vector2i(floori(float(q[0]) / 70.0), floori(float(q[2]) / 70.0))
		if not g.has(a):
			g[a] = []
		(g[a] as Array).append(q)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var c := cos(k * PI / 3.0)
		var s := sin(k * PI / 3.0)
		for i: int in [0, 1, 2, 0, 2, 3]:
			var u := -1.0 if i == 0 or i == 3 else 1.0
			var v := 0.0 if i < 2 else 1.0
			st.set_normal(Vector3(0, 1, 0))
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(c * u, v, s * u))
	var me := st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://golge/fiskiye.gdshader")
	m.set_shader_parameter("gurultu", load("res://doku/gurultu.png"))
	me.surface_set_material(0, m)
	for a: Vector2i in g:
		var D: Array = g[a]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = me
		mm.instance_count = D.size()
		var o := Vector3(D[0][0], D[0][1], D[0][2])
		for i in D.size():
			var q: Array = D[i]
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3(q[4], q[3], q[4])), Vector3(q[0], q[1], q[2]) - o))
			mm.set_instance_custom_data(i, Color(fmod(i * .3719, 1.0), 0, 0, 0))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.position = o
		n.visibility_range_end = 420.0
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)


## Kurum adlari: kabartma harf. boy: buyuk harf yuksekligi (m), en: yazinin genisligi (m; 0: oldugu gibi), i: geceki parlaklik
func _yazi(y: Dictionary) -> void:
	var t := TextMesh.new()
	t.text = y.m
	t.font_size = 48
	if y.has("b"): # kalin harfli yazi
		if _kalin == null:
			_kalin = SystemFont.new()
			_kalin.font_names = PackedStringArray(["Segoe UI", "Arial"])
			_kalin.font_weight = 700
		t.font = _kalin
	t.pixel_size = float(y.boy) / 34.3
	t.depth = float(y.k)
	t.curve_step = 6.0
	var m := StandardMaterial3D.new()
	var c := Color(float(y.r[0]) / 255.0, float(y.r[1]) / 255.0, float(y.r[2]) / 255.0)
	m.albedo_color = c
	m.roughness = .55
	if float(y.i) > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.0
		isikli.append([m, float(y.i)])
	t.material = m
	var o := MeshInstance3D.new()
	o.mesh = t
	o.position = Vector3(y.x, y.y, y.z)
	o.rotation.y = atan2(float(y.n[0]), float(y.n[1]))
	o.rotation.z = float(y.get("d", 0.0)) # halka bicimli yazida harfin egimi
	o.visibility_range_end = clampf(float(y.boy) * 420.0, 160.0, 1400.0)
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if float(y.en) > 0.0:
		var g := t.get_aabb().size.x
		if g > 0.0:
			o.scale.x = float(y.en) / g
	add_child(o)


## 0 gunduz, 1 gece: isikli yazilar
func gece_ver(g: float) -> void:
	if absf(g - _gece) < .02:
		return
	_gece = g
	for q: Array in isikli:
		(q[0] as StandardMaterial3D).emission_energy_multiplier = float(q[1]) * g


func _al(f: FileAccess, y: Array) -> PackedByteArray:
	f.seek(int(y[0]))
	return f.get_buffer(int(y[1]))


func _oz(me: ArrayMesh, f: FileAccess, y: Array, m: Material) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _al(f, y[1]).to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = _al(f, y[2]).to_vector3_array()
	a[Mesh.ARRAY_TEX_UV] = _al(f, y[3]).to_vector2_array()
	a[Mesh.ARRAY_TEX_UV2] = _al(f, y[4]).to_vector2_array()
	a[Mesh.ARRAY_CUSTOM0] = _al(f, y[5]).to_float32_array()
	a[Mesh.ARRAY_CUSTOM1] = _al(f, y[6])
	var ix := PackedInt32Array()
	var n := int(y[0])
	ix.resize(n * 6)
	for i in n:
		for k in 6:
			ix[i * 6 + k] = i * 4 + [0, 1, 2, 0, 2, 3][k]
	a[Mesh.ARRAY_INDEX] = ix
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	me.surface_set_material(me.get_surface_count() - 1, m)


func _ca(me: ArrayMesh, f: FileAccess, y: Array, m: Material) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _al(f, y[1]).to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = _al(f, y[2]).to_vector3_array()
	a[Mesh.ARRAY_TEX_UV] = _al(f, y[3]).to_vector2_array()
	a[Mesh.ARRAY_CUSTOM1] = _al(f, y[4])
	a[Mesh.ARRAY_INDEX] = _al(f, y[5]).to_int32_array()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	me.surface_set_material(me.get_surface_count() - 1, m)


func _ts(me: ArrayMesh, f: FileAccess, y: Array, m: Material) -> void: # kesme tas yuzey (kale_tas.gdshader)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _al(f, y[1]).to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = _al(f, y[2]).to_vector3_array()
	a[Mesh.ARRAY_TEX_UV] = _al(f, y[3]).to_vector2_array()
	a[Mesh.ARRAY_CUSTOM0] = _al(f, y[4])
	a[Mesh.ARRAY_CUSTOM1] = _al(f, y[5])
	a[Mesh.ARRAY_INDEX] = _al(f, y[6]).to_int32_array()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	me.surface_set_material(me.get_surface_count() - 1, m)
