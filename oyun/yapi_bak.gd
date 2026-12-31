extends SceneTree
## Yeni uretilen bina parcalarini (veri/p/*.geo) sehrin geri kalani olmadan goster (deneme araci).
## -- <veri klasoru> <cikti oneki> <gece 0/1> <parcalar 14_35,14_36> x z yuk yon egil fov  [x z yuk yon egil fov ...]   yon: 90 bati, 0 kuzey
const D := preload("res://modeller.gd")
var Y5: FileAccess
func _initialize() -> void:
	_calis()
func yer(x: float, z: float) -> float:
	var i := int((x + 13200.0) / 5.0)
	var j := int((z + 12300.0) / 5.0)
	Y5.seek((j * 4801 + i) * 2)
	var v := Y5.get_16()
	return (v - 65536 if v > 32767 else v) / 50.0
func _calis() -> void:
	var a := OS.get_cmdline_user_args()
	var R := RenderingServer
	var gece := float(a[2])
	root.size = Vector2i(1600, 900)
	root.positional_shadow_atlas_size = 0
	root.msaa_3d = Viewport.MSAA_DISABLED
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	R.global_shader_parameter_set("gece", gece)
	R.global_shader_parameter_set("bolge", Vector4(1e6, 1e6, 1, 1))
	var gd := Vector3(-.55, .62, .55).normalized()
	R.global_shader_parameter_set("gunes_yon", gd)
	R.global_shader_parameter_set("gunes_isik", Vector4(1.25, 1.12, .92, 1) if gece < .5 else Vector4(0, 0, 0, 1))
	var w := WorldEnvironment.new()
	var e := Environment.new()
	var sk := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	if gece > .5:
		sm.sky_top_color = Color(.01, .012, .03); sm.sky_horizon_color = Color(.05, .045, .06); sm.ground_bottom_color = Color(.02, .02, .02); sm.ground_horizon_color = Color(.05, .045, .05)
	else:
		sm.sky_top_color = Color(.18, .36, .66); sm.sky_horizon_color = Color(.62, .70, .78); sm.ground_bottom_color = Color(.24, .22, .20); sm.ground_horizon_color = Color(.55, .55, .54)
	sk.sky_material = sm
	sk.radiance_size = Sky.RADIANCE_SIZE_64
	sk.process_mode = Sky.PROCESS_MODE_QUALITY
	e.sky = sk
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_white = 7.0
	e.tonemap_exposure = 1.35 if gece > .5 else 1.0
	e.glow_enabled = true
	e.glow_intensity = .55
	e.glow_hdr_threshold = 1.25
	w.environment = e
	root.add_child(w)
	if gece < .5:
		var l := DirectionalLight3D.new()
		l.light_color = Color(1, .92, .80)
		l.light_energy = 1.9
		l.shadow_enabled = true
		l.directional_shadow_max_distance = 420
		root.add_child(l)
		l.look_at_from_position(gd * 50.0, Vector3.ZERO)
	Y5 = FileAccess.open(a[0] + "/yuk5.i16", FileAccess.READ)
	var gur := D.doku("gurultu")
	var tsr := Image.create_from_data(8, 128, false, Image.FORMAT_RGBAF, FileAccess.get_file_as_bytes("res://veri/tasar.bin"))
	var mo := D.mat("ozel", {"tasar": ImageTexture.create_from_image(tsr), "ic_resim": load("res://doku/dukkan.png"), "siva": D.doku("siva"), "siva_n": D.doku("siva_n"), "tugla": D.doku("tugla"), "tugla_n": D.doku("tugla_n"), "gurultu": gur})
	var hafif: bool = not (a[3] as String).split(",").has("tam") # tam: siradan binalarin dokulari da yuklensin
	var mc := mo if hafif else D.mat("cephe", {"siva": D.doku("siva"), "siva_n": D.doku("siva_n"), "tas": D.doku("tas_duvar"), "tas_n": D.doku("tas_duvar_n"), "tugla": D.doku("tugla"), "tugla_n": D.doku("tugla_n"), "vitrin": D.dizi("vitrin"), "ic_resim": load("res://doku/dukkan.png"), "vit_no": PackedInt32Array(JSON.parse_string(FileAccess.get_file_as_string("res://doku/tabela.json"))), "gurultu": gur})
	var mt := D.mat("cati", {"beton": D.doku("beton"), "beton_n": D.doku("beton_n"), "kiremit": D.doku("kiremit"), "kiremit_n": D.doku("kiremit_n"), "gurultu": gur})
	var ym := StandardMaterial3D.new()
	ym.albedo_color = Color(.36, .34, .30)
	ym.roughness = .95
	for k0 in a[3].split(","):
		if k0 == "tam":
			continue
		var yalin: bool = k0.begins_with("z") # z15_28: yalniz zemin
		var k: String = k0.trim_prefix("z")
		var ij := k.split("_")
		var ox := -13200.0 + int(ij[0]) * 480.0 + 240.0
		var oz := -12300.0 + int(ij[1]) * 480.0 + 240.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 97:
			for i in 97:
				st.add_vertex(Vector3(i * 5.0 - 240.0, yer(ox - 240.0 + i * 5.0 + .1, oz - 240.0 + j * 5.0 + .1), j * 5.0 - 240.0))
		for j in 96:
			for i in 96:
				var q := j * 97 + i
				for v: int in [q, q + 1, q + 97, q + 1, q + 98, q + 97]:
					st.add_index(v)
		st.generate_normals()
		var my := MeshInstance3D.new()
		my.mesh = st.commit()
		my.material_override = ym
		my.position = Vector3(ox, 0, oz)
		root.add_child(my)
		if yalin:
			continue
		var ham := FileAccess.get_file_as_bytes(a[0] + "/p/" + k + ".geo")
		var geo := ham.slice(4).decompress(ham.decode_s32(0), FileAccess.COMPRESSION_ZSTD)
		var bs := geo.slice(0, 128).to_int32_array()
		var o := 128
		var ozs := PackedInt32Array()
		if bs[31]:
			ozs = geo.slice(128, 164).to_int32_array()
			o = 164
		var f0 := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		for c in 9:
			var ag := ArrayMesh.new()
			for tur in 2:
				var nd := (ozs[c] * 4 if ozs.size() else 0) if tur else bs[c * 3] * 4
				if nd == 0:
					continue
				if hafif and tur == 0:
					o += nd * 60
					continue
				var b := []
				b.resize(Mesh.ARRAY_MAX)
				b[Mesh.ARRAY_VERTEX] = geo.slice(o, o + nd * 12).to_vector3_array(); o += nd * 12
				b[Mesh.ARRAY_NORMAL] = geo.slice(o, o + nd * 12).to_vector3_array(); o += nd * 12
				b[Mesh.ARRAY_TEX_UV] = geo.slice(o, o + nd * 8).to_vector2_array(); o += nd * 8
				b[Mesh.ARRAY_TEX_UV2] = geo.slice(o, o + nd * 8).to_vector2_array(); o += nd * 8
				b[Mesh.ARRAY_CUSTOM0] = geo.slice(o, o + nd * 16).to_float32_array(); o += nd * 16
				b[Mesh.ARRAY_CUSTOM1] = geo.slice(o, o + nd * 4); o += nd * 4
				var ix := PackedInt32Array()
				for q in range(0, nd, 4):
					ix.append_array([q, q + 1, q + 2, q, q + 2, q + 3])
				b[Mesh.ARRAY_INDEX] = ix
				ag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, f0)
				ag.surface_set_material(ag.get_surface_count() - 1, mo if tur else mc)
			var nv := bs[c * 3 + 1]
			var ni := bs[c * 3 + 2]
			if ni:
				var b := []
				b.resize(Mesh.ARRAY_MAX)
				b[Mesh.ARRAY_VERTEX] = geo.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12
				b[Mesh.ARRAY_NORMAL] = geo.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12
				b[Mesh.ARRAY_TEX_UV] = geo.slice(o, o + nv * 8).to_vector2_array(); o += nv * 8
				b[Mesh.ARRAY_CUSTOM1] = geo.slice(o, o + nv * 4); o += nv * 4
				b[Mesh.ARRAY_INDEX] = geo.slice(o, o + ni * 4).to_int32_array(); o += ni * 4
				ag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
				ag.surface_set_material(ag.get_surface_count() - 1, mt)
			if ag.get_surface_count():
				var mi := MeshInstance3D.new()
				mi.mesh = ag
				mi.position = Vector3(ox, 0, oz)
				root.add_child(mi)
	if FileAccess.file_exists("res://veri/kent.bin"):
		var kt: Node3D = load("res://kent.gd").new()
		root.add_child(kt)
		kt.kur(mo, mt, D.mat("kent_tas", {"gurultu": gur}))
	var c := Camera3D.new()
	c.far = 4000
	root.add_child(c)
	c.current = true
	for i in 4:
		await process_frame
	var n := 0
	var k := 4
	while k + 5 < a.size():
		c.fov = float(a[k + 5])
		c.position = Vector3(float(a[k]), yer(float(a[k]), float(a[k + 1])) + float(a[k + 2]), float(a[k + 1]))
		c.rotation = Vector3(deg_to_rad(float(a[k + 4])), deg_to_rad(float(a[k + 3])), 0)
		for i in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s%d.jpg" % [a[1], n], .92)
		n += 1
		k += 6
	quit()
