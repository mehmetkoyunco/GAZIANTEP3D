class_name Modeller
## Sokak esyalari, agaclar, arabalar ve cami parcalari. Hepsi kodla uretilir.


static var kayit := [] # olcum: [ad, malzeme] (yalniz --sure ile)


static func mat(ad: String, p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	if OS.get_cmdline_user_args().has("--sure"):
		kayit.append([ad, m])
	m.shader = load("res://golge/%s.gdshader" % ad)
	for k: String in p:
		m.set_shader_parameter(k, p[k])
	return m


static func doku(ad: String) -> Texture2D:
	return load("res://doku/%s.png" % ad)


## Katmanlara bolunmus buyuk kaplama. 4096 piksellik tek parca yuklenirse motor aktarma icin 256 MB ayirip birakmiyor
static func dizi(ad: String) -> TextureLayered:
	return load("res://doku/%s.png" % ad)


static func rk(r: int, g: int, b: int, a := 1.0) -> Color:
	return Color(r / 255.0, g / 255.0, b / 255.0, a)


## COLOR: r 0 doseme .5 ic yuz 1 dis yuz .8 tup, g yan yuz, b 1 ise 10 cm iceri cekilir (golgelendirici olcekten bagimsiz yapar)
static func balkon(m: Material, lod := 0) -> Mesh:
	var y := Yapi.new()
	y.kutu(Vector3(0, -0.08, 0.5), Vector3(1, 0.16, 1), Color(0, 0, 0))
	var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	y.levha(Vector3(-0.5, 1, 1), Vector3(0.5, 1, 1), Vector3(0.5, 0, 1), Vector3(-0.5, 0, 1), Color(1, 0, 0), uv)
	y.levha(Vector3(0.5, 1, 1), Vector3(0.5, 1, 0), Vector3(0.5, 0, 0), Vector3(0.5, 0, 1), Color(1, 1, 0), uv)
	y.levha(Vector3(-0.5, 1, 0), Vector3(-0.5, 1, 1), Vector3(-0.5, 0, 1), Vector3(-0.5, 0, 0), Color(1, 1, 0), uv)
	if lod > 0:
		return y.ag(m)
	y.levha(Vector3(0.5, 1, 1), Vector3(-0.5, 1, 1), Vector3(-0.5, 0, 1), Vector3(0.5, 0, 1), Color(.5, 0, 1), uv)
	y.levha(Vector3(0.5, 1, 0), Vector3(0.5, 1, 1), Vector3(0.5, 0, 1), Vector3(0.5, 0, 0), Color(.5, 1, 1), uv)
	y.levha(Vector3(-0.5, 1, 1), Vector3(-0.5, 1, 0), Vector3(-0.5, 0, 0), Vector3(-0.5, 0, 1), Color(.5, 1, 1), uv)
	for q: Array in [[Vector3(-0.5, 1, 1), Vector3(0.5, 1, 1)], [Vector3(0.5, 1, 1), Vector3(0.5, 1, 0)], [Vector3(-0.5, 1, 0), Vector3(-0.5, 1, 1)]]: # parapetin ustu
		var i := y.v.size()
		var g := 0.0 if q[0].z == q[1].z else 1.0
		y.levha(q[1], q[0], q[0], q[1], Color(.5, g, 0), [Vector2(1, 1), Vector2(0, 1), Vector2(0, 1), Vector2(1, 1)], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
		y.c[i] = Color(.5, g, 1)
		y.c[i + 1] = Color(.5, g, 1)
	for q: Array in [[Vector3(-0.5, 1, 1), Vector3(0.5, 1, 1)], [Vector3(0.5, 1, 1), Vector3(0.5, 1, 0)], [Vector3(-0.5, 1, 1), Vector3(-0.5, 1, 0)]]:
		y.boru(q[0], q[1], .00001, .00001, 6, Color(.8, 0, 0), false)
	return y.ag(m)


## Dukkan tabelasi: isikli kutu, olcegi ornekten gelir
static func tabela(m: Material) -> Mesh:
	var y := Yapi.new()
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	y.levha(Vector3(-0.5, 1, 1), Vector3(0.5, 1, 1), Vector3(0.5, 0, 1), Vector3(-0.5, 0, 1), Color(1, 0, 0), uv)
	y.levha(Vector3(0.5, 1, 1), Vector3(0.5, 1, 0), Vector3(0.5, 0, 0), Vector3(0.5, 0, 1), Color(0, 0, 0), uv)
	y.levha(Vector3(-0.5, 1, 0), Vector3(-0.5, 1, 1), Vector3(-0.5, 0, 1), Vector3(-0.5, 0, 0), Color(0, 0, 0), uv)
	y.levha(Vector3(-0.5, 1, 0), Vector3(0.5, 1, 0), Vector3(0.5, 1, 1), Vector3(-0.5, 1, 1), Color(0, 0, 0), uv)
	y.levha(Vector3(-0.5, 0, 1), Vector3(0.5, 0, 1), Vector3(0.5, 0, 0), Vector3(-0.5, 0, 0), Color(0, 0, 0), uv)
	return y.ag(m)


## Duvara dik asili iki yuzlu isikli tabela; yazi asagidan yukari okunur
static func dikey(m: Material) -> Mesh:
	var y := Yapi.new()
	var a := .28
	var b := 1.28
	y.levha(Vector3(0.5, 1, b), Vector3(0.5, 1, a), Vector3(0.5, 0, a), Vector3(0.5, 0, b), Color(1, 0, 0), [Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(0, 0)])
	y.levha(Vector3(-0.5, 1, a), Vector3(-0.5, 1, b), Vector3(-0.5, 0, b), Vector3(-0.5, 0, a), Color(1, 0, 0), [Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(0, 0)])
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	y.levha(Vector3(-0.5, 1, b), Vector3(0.5, 1, b), Vector3(0.5, 0, b), Vector3(-0.5, 0, b), Color(0, 0, 0), uv)
	y.levha(Vector3(0.5, 1, a), Vector3(-0.5, 1, a), Vector3(-0.5, 0, a), Vector3(0.5, 0, a), Color(0, 0, 0), uv)
	y.levha(Vector3(-0.5, 1, a), Vector3(0.5, 1, a), Vector3(0.5, 1, b), Vector3(-0.5, 1, b), Color(0, 0, 0), uv)
	y.levha(Vector3(-0.5, 0, b), Vector3(0.5, 0, b), Vector3(0.5, 0, a), Vector3(-0.5, 0, a), Color(0, 0, 0), uv)
	for h: float in [.12, .88]:
		y.kutu(Vector3(0, h, a * .5), Vector3(.2, .02, a), Color(0, 1, 0))
	return y.ag(m)


static func camasir(m: Material) -> Mesh:
	var y := Yapi.new()
	var x := -0.44
	var k := 0
	for g: float in [0.17, 0.11, 0.2, 0.13, 0.16]:
		var h: float = [0.72, 0.5, 0.85, 0.42, 0.66][k]
		var r := Color(k / 5.0, 0, 0)
		y.levha(Vector3(x, 0.03, 1.05), Vector3(x + g, 0.03, 1.05), Vector3(x + g, 0.03 - h, 1.05), Vector3(x, 0.03 - h, 1.05), r, [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
		x += g + 0.022
		k += 1
	return y.ag(m)


static func tente(m: Material) -> Mesh:
	var y := Yapi.new()
	var r := Color(0, 1, 0)
	y.levha(Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, -0.42, 1), Vector3(-0.5, -0.42, 1), r, [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	y.levha(Vector3(-0.5, -0.42, 1), Vector3(0.5, -0.42, 1), Vector3(0.5, -0.62, 1.01), Vector3(-0.5, -0.62, 1.01), r, [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	return y.ag(m)


static func saksi(m: Material, lod := 0) -> Mesh:
	var y := Yapi.new()
	if lod:
		for k in 3:
			var x := -0.32 + k * 0.32
			y.puruz = 0.85
			y.kutu(Vector3(x, -0.02, 1.12), Vector3(0.2, 0.2, 0.17), rk(168, 88, 56))
			y.kure(Vector3(x, 0.18, 1.12), Vector3(0.115, 0.17, 0.17), 5, 2, rk(74, 122, 48))
			y.kutu(Vector3(x, 0.29, 1.14), Vector3(0.10, 0.10, 0.20), [rk(222, 38, 60), rk(244, 120, 170), rk(250, 190, 40)][k])
		return y.ag(m)
	var rr := RandomNumberGenerator.new()
	rr.seed = 5
	for k in 3:
		var x := -0.32 + k * 0.32
		y.puruz = 0.85
		y.kutu(Vector3(x, -0.02, 1.12), Vector3(0.2, 0.2, 0.17), rk(168, 88, 56))
		y.kure(Vector3(x, 0.18, 1.12), Vector3(0.115, 0.17, 0.17), 6, 4, rk(74, 122, 48))
		for q in 7:
			var d := Vector3(rr.randf_range(-0.1, 0.1), rr.randf_range(0.2, 0.36), 1.12 + rr.randf_range(-0.14, 0.18))
			y.kutu(Vector3(x, 0, 0) + d, Vector3(0.022, 0.07, 0.07), [rk(222, 38, 60), rk(244, 120, 170), rk(250, 240, 235), rk(250, 190, 40)][(k + q / 5) % 4], Basis(Vector3.UP, rr.randf() * 3))
	return y.ag(m)


static func klima(m: Material, lod := 0) -> Mesh:
	var y := Yapi.new()
	y.puruz = 0.45
	y.kutu(Vector3(0, 0, 0.21), Vector3(0.80, 0.54, 0.27), rk(222, 221, 214))
	if lod:
		y.puruz = 0.7
		y.boru(Vector3(-0.13, 0, 0.30), Vector3(-0.13, 0, 0.349), 0.225, 0.225, 8, rk(92, 94, 96)) # izgarasiyla birlikte ortalama renk
		return y.ag(m)
	y.puruz = 0.7
	y.boru(Vector3(-0.13, 0, 0.30), Vector3(-0.13, 0, 0.3465), 0.225, 0.225, 14, rk(58, 60, 63))
	for k in 3: # pervane kanatlari
		y.kutu(Vector3(-0.13, 0, 0.3468) + Vector3(cos(k * 2.0944 + .5), sin(k * 2.0944 + .5), 0) * .105, Vector3(0.20, 0.085, 0.002), rk(104, 107, 110), Basis(Vector3.BACK, k * 2.0944 + .5) * Basis(Vector3.RIGHT, .35))
	y.boru(Vector3(-0.13, 0, 0.30), Vector3(-0.13, 0, 0.3495), 0.045, 0.045, 8, rk(84, 86, 89))
	y.puruz = 0.5
	for r: float in [0.07, 0.11, 0.15, 0.19, 0.225]: # pervane izgarasi
		y.dondur([Vector2(r - .006, .348), Vector2(r + .006, .352)], 14, rk(190, 190, 184), Vector3(-0.13, 0, 0), Vector3.ONE, Basis(Vector3.RIGHT, PI * .5), false)
	for k in 4:
		y.kutu(Vector3(-0.13, 0, 0.351), Vector3(0.45, 0.009, 0.006), rk(190, 190, 184), Basis(Vector3.BACK, PI * k / 4.0))
	y.kutu(Vector3(0.27, 0, 0.3475), Vector3(0.012, 0.50, 0.006), rk(150, 150, 146))
	y.kutu(Vector3(0.405, -0.08, 0.20), Vector3(0.014, 0.20, 0.14), rk(120, 120, 118))
	for x: float in [-0.27, 0.27]: # duvar ayaklari
		y.kutu(Vector3(x, -0.29, 0.18), Vector3(0.035, 0.035, 0.36), rk(150, 150, 148))
	y.puruz = 0.8
	y.boru(Vector3(0.37, -0.18, 0.10), Vector3(0.47, -0.24, 0.02), 0.022, 0.022, 5, rk(214, 212, 205), false)
	y.boru(Vector3(0.47, -0.24, 0.02), Vector3(0.47, 0.75, 0.015), 0.022, 0.022, 5, rk(214, 212, 205), false)
	return y.ag(m)


static func gunes(m: Material, lod := 0) -> Mesh: # cati ustu gunes enerjisi: guneye (+z) bakar
	var y := Yapi.new()
	if lod == 1:
		y.puruz = .12
		y.levha(Vector3(-.98, 1.45, -.42), Vector3(.98, 1.45, -.42), Vector3(.98, .11, .92), Vector3(-.98, .11, .92), rk(26, 40, 70))
		y.puruz = .5
		y.boru(Vector3(-0.9, 1.68, -0.55), Vector3(0.9, 1.68, -0.55), 0.29, 0.29, 5, rk(226, 226, 222), false)
		y.boru(Vector3(1.55, 0, -0.45), Vector3(1.55, 1.4, -0.45), 0.44, 0.44, 6, rk(222, 222, 216))
		return y.ag(m)
	var b := Basis(Vector3.RIGHT, Vector3(0, 0.707, -0.707), Vector3(0, 0.707, 0.707))
	for s: float in [-0.5, 0.5]:
		y.puruz = 0.45; y.metal = 0.7
		y.kutu(Vector3(s, 0.78, 0.25), Vector3(0.96, 1.9, 0.07), rk(170, 172, 174), b)
		y.puruz = 0.1; y.metal = 0.0
		y.kutu(Vector3(s, 0.79, 0.26), Vector3(0.88, 1.8, 0.075), rk(22, 36, 66), b)
	y.puruz = 0.35; y.metal = 0.35
	y.boru(Vector3(-0.9, 1.68, -0.55), Vector3(0.9, 1.68, -0.55), 0.29, 0.29, 14, rk(226, 226, 222))
	y.puruz = 0.6; y.metal = 0.4
	for s: float in [-0.75, 0.75]:
		y.boru(Vector3(s, 0, -0.55), Vector3(s, 1.45, -0.55), 0.025, 0.025, 5, rk(120, 118, 114), false)
		y.boru(Vector3(s, 0, 0.95), Vector3(s, 1.42, -0.5), 0.022, 0.022, 5, rk(120, 118, 114), false)
	y.puruz = 0.4; y.metal = 0.1
	y.boru(Vector3(1.55, 0.25, -0.45), Vector3(1.55, 1.35, -0.45), 0.44, 0.44, 14, rk(236, 236, 230))
	y.boru(Vector3(1.55, 1.35, -0.45), Vector3(1.55, 1.46, -0.45), 0.44, 0.16, 14, rk(70, 120, 170))
	y.kutu(Vector3(1.55, 0.12, -0.45), Vector3(0.8, 0.24, 0.8), rk(140, 136, 128))
	return y.ag(m)


static func canak(m: Material, lod := 0) -> Mesh:
	var y := Yapi.new()
	y.puruz = 0.5
	var b := Basis(Vector3.RIGHT, deg_to_rad(-38))
	if lod:
		y.boru(Vector3.ZERO, Vector3(0, 0.62, 0), 0.025, 0.025, 3, rk(110, 110, 110), false)
		y.kure(Vector3(0, 0.78, 0.08), Vector3(0.44, 0.44, 0.07), 8, 2, rk(214, 214, 210), b)
		return y.ag(m)
	y.boru(Vector3.ZERO, Vector3(0, 0.62, 0), 0.025, 0.025, 6, rk(110, 110, 110), false)
	y.kure(Vector3(0, 0.78, 0.08), Vector3(0.44, 0.44, 0.07), 14, 6, rk(214, 214, 210), b)
	y.boru(Vector3(0, 0.45, 0.14), Vector3(0, 0.98, 0.52), 0.014, 0.014, 5, rk(90, 90, 90), false)
	y.kutu(Vector3(0, 1.0, 0.54), Vector3(0.07, 0.07, 0.1), rk(60, 60, 64))
	return y.ag(m)


static func merdiven(m: Material) -> Mesh:
	var y := Yapi.new()
	y.puruz = 0.9
	y.kutu(Vector3(0, 0.5, 0), Vector3(1, 1, 1), Color(0.95, 0.95, 0.95, 0.5))
	y.kutu(Vector3(0, 1.03, 0), Vector3(1.1, 0.06, 1.1), rk(176, 172, 164))
	y.kutu(Vector3(0.1, 0.42, 0.5), Vector3(0.28, 0.84, 0.02), rk(86, 74, 66))
	return y.ag(m)


static func lamba(m: Material) -> Mesh:
	var y := Yapi.new()
	y.puruz = 0.45; y.metal = 0.6
	var r := rk(74, 80, 84)
	y.boru(Vector3.ZERO, Vector3(0, 0.9, 0), 0.13, 0.12, 10, r)
	y.boru(Vector3(0, 0.9, 0), Vector3(0, 7.6, 0), 0.085, 0.055, 8, r)
	y.boru(Vector3(0, 7.55, 0), Vector3(0, 8.0, 1.5), 0.045, 0.035, 6, r)
	y.kutu(Vector3(0, 8.02, 1.85), Vector3(0.26, 0.09, 0.75), r)
	y.metal = 0.0
	y.puruz = .2
	y.kure(Vector3(0, 7.985, 1.86), Vector3(.10, .085, .30), 8, 4, Color(1, 0.86, 0.62, 0.0)) # bombeli cam: asagidan ve yandan parlar
	return y.ag(m)


## Gece yanan lambalarin cevresindeki isik (golge/hale.gdshader). P: camlarin yeri
static func hale(m: Material, P: Array) -> Mesh:
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var s := PackedInt32Array()
	for p: Vector3 in P:
		var i := v.size()
		v.append_array([p, p, p, p])
		u.append_array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
		s.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = s
	var g := ArrayMesh.new()
	g.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	g.surface_set_material(0, m)
	g.custom_aabb = AABB(Vector3(-4, 4, -4), Vector3(8, 8, 8))
	return g


## Ara sokak diregi: beton govde, kisa kollu lamba, izolatorlu travers, kablo rulosu
static func direk(m: Material, lod := 0) -> Mesh:
	var y := Yapi.new()
	var b := rk(150, 147, 140)
	var d := rk(92, 96, 98)
	y.puruz = .9
	y.boru(Vector3(0, -.3, 0), Vector3(0, 8.3, 0), .155, .085, 8 if lod else 14, b)
	y.puruz = .5
	y.metal = .5
	y.boru(Vector3(0, 7.25, 0), Vector3(0, 7.75, 1.25), .028, .026, 6, d)
	y.kutu(Vector3(0, 7.79, 1.55), Vector3(.20, .08, .62), d, Basis(Vector3.RIGHT, -.10))
	if not lod:
		y.boru(Vector3(0, 6.9, 0), Vector3(0, 7.55, .72), .016, .016, 5, d)
		y.kutu(Vector3(0, 8.02, 0), Vector3(.86, .07, .07), rk(104, 104, 100))
		for x: float in [-.36, -.13, .13, .36]:
			y.metal = 0.0
			y.boru(Vector3(x, 8.05, 0), Vector3(x, 8.17, 0), .032, .022, 7, rk(176, 170, 160))
		y.kutu(Vector3(.0, 1.75, .17), Vector3(.30, .42, .16), rk(126, 130, 130)) # sayac kutusu
		y.boru(Vector3(.05, 1.96, .15), Vector3(.05, 7.4, .10), .014, .014, 5, rk(30, 30, 32), false)
		y.puruz = .7
		for k in 7: # sarilmis fazla kablo
			var a := TAU * k / 7
			y.boru(Vector3(cos(a) * .15 - .12, 6.6 + sin(a) * .15, .15), Vector3(cos(a + TAU / 7) * .15 - .12, 6.6 + sin(a + TAU / 7) * .15, .15), .022, .022, 5, rk(24, 24, 26), false)
		y.puruz = .8
		y.kutu(Vector3(0, 1.45, .165), Vector3(.17, .24, .005), rk(206, 200, 184)) # ilan
	y.metal = 0.0
	y.puruz = .2
	y.kure(Vector3(0, 7.757, 1.56), Vector3(.078, .07, .24), 6 if lod else 8, 2 if lod else 4, Color(1, .86, .62, 0.0), Basis(Vector3.RIGHT, -.10)) # bombeli cam
	return y.ag(m)


## Eski sehir sokaklarinda dokme demir baba
static func baba(m: Material, lod := 0) -> Mesh:
	var y := Yapi.new()
	y.puruz = .48
	y.metal = .55
	var r := rk(34, 34, 36)
	if lod:
		y.dondur([Vector2(.10, 0), Vector2(.062, .16), Vector2(.056, .74), Vector2(.080, .83), Vector2(.0, .94)], 6, r)
		return y.ag(m)
	y.dondur([Vector2(.115, 0), Vector2(.115, .05), Vector2(.085, .08), Vector2(.075, .14), Vector2(.062, .18), Vector2(.056, .62), Vector2(.075, .65), Vector2(.075, .69), Vector2(.050, .72), Vector2(.045, .75), Vector2(.066, .78), Vector2(.082, .83), Vector2(.074, .89), Vector2(.045, .925), Vector2(.0, .94)], 12, r)
	return y.ag(m)


## Dort tekerlekli cop konteyneri (galvaniz ya da plastik; rengi ornekten)
static func cop(m: Material, lod := 0) -> Mesh:
	var y := Yapi.new()
	var r := Color(1, 1, 1, .5)
	var g := Color(.80, .80, .80, .5)
	y.puruz = .55
	y.metal = .25
	var a := [Vector3(-.56, .22, .38), Vector3(.56, .22, .38), Vector3(.68, 1.10, .47), Vector3(-.68, 1.10, .47)]
	var b := [Vector3(-.56, .22, -.38), Vector3(.56, .22, -.38), Vector3(.68, 1.10, -.47), Vector3(-.68, 1.10, -.47)]
	y.levha(a[3], a[2], a[1], a[0], r)
	y.levha(b[2], b[3], b[0], b[1], r)
	y.levha(a[2], b[2], b[1], a[1], r)
	y.levha(b[3], a[3], a[0], b[0], r)
	y.levha(a[0], a[1], b[1], b[0], g)
	y.kutu(Vector3(0, 1.10, 0), Vector3(1.44, .06, 1.02), g)
	if not lod:
		for x: float in [-.42, -.14, .14, .42]:
			y.kutu(Vector3(x, .64, .435), Vector3(.05, .84, .03), g, Basis(Vector3.RIGHT, .102))
		for e: float in [-1, 1]:
			y.boru(Vector3(e * .70, .92, -.16), Vector3(e * .70, .92, .16), .022, .022, 6, rk(60, 62, 62))
			for z: float in [-.28, .28]:
				y.boru(Vector3(e * .46 - .03, .09, z), Vector3(e * .46 + .03, .09, z), .09, .09, 10, rk(26, 26, 28))
				y.kutu(Vector3(e * .46, .19, z), Vector3(.05, .10, .08), rk(96, 98, 98))
	var n := 5 if not lod else 2 # yarim yuvarlak kapak
	for k in n:
		var p := PI * k / n
		var q := PI * (k + 1) / n
		var u := [Vector3(-.70, 1.13 + sin(p) * .27, cos(p) * .49), Vector3(.70, 1.13 + sin(p) * .27, cos(p) * .49), Vector3(.70, 1.13 + sin(q) * .27, cos(q) * .49), Vector3(-.70, 1.13 + sin(q) * .27, cos(q) * .49)]
		y.levha(u[3], u[2], u[1], u[0], r)
		y.levha(Vector3(.70, 1.13, 0), u[1], u[2], Vector3(.70, 1.13, 0), g)
		y.levha(Vector3(-.70, 1.13, 0), u[3], u[0], Vector3(-.70, 1.13, 0), g)
	return y.ag(m)


## Bahce duvari parcasi: eni 1 (ornek olcegi uzatir). COLOR.r parca: bahce.gdshader
static func bahce(m: Material, lod := 0) -> Mesh:
	var y := Yapi.new()
	y.kutu(Vector3(0, -.05, 0), Vector3(1, 1.20, .20), Color(0, 0, 0))
	y.kutu(Vector3(0, .825, 0), Vector3(1, .55, .20), Color(.2, 0, 0))
	y.kutu(Vector3(0, 1.13, 0), Vector3(1, .06, .27), Color(.4, 0, 0))
	y.kutu(Vector3(0, 1.34, 0), Vector3(1, .035, .04), Color(.8, 0, 0))
	if not lod:
		y.kutu(Vector3(0, .72, 0), Vector3(1, .03, .03), Color(.8, 0, 0))
		for k in 20:
			var x := -.5 + (k + .5) / 20
			y.kutu(Vector3(x, .99, 0), Vector3(.0075, .74, .017), Color(.6, 0, 0))
			if k % 2 == 0:
				y.kutu(Vector3(x, 1.40, 0), Vector3(.0075, .10, .017), Color(.6, 0, 0))
	return y.ag(m)


## Iki parsel arasindaki yuksek sivali duvar: eni ve boyu ornek olcegiyle verilir, tabani yokusta topraga gomulur
static func cduvar(m: Material) -> Mesh:
	var y := Yapi.new()
	y.kutu(Vector3(0, .19, 0), Vector3(1, 1.62, .18), Color(0, 0, 0))
	y.kutu(Vector3(0, 1.025, 0), Vector3(1, .05, .26), Color(.4, 0, 0))
	return y.ag(m)


static func _ara(k: Array, z: float) -> Array: # kesitler arasi yumusak gecis
	var i := 0
	while i < k.size() - 2 and z > k[i + 1][0]:
		i += 1
	var a: Array = k[i]
	var b: Array = k[i + 1]
	var p: Array = k[maxi(i - 1, 0)]
	var n: Array = k[mini(i + 2, k.size() - 1)]
	var h: float = b[0] - a[0]
	var t := clampf((z - a[0]) / h, 0, 1)
	var c := [z]
	for q in range(1, a.size()):
		var ma: float = (b[q] - p[q]) / maxf(b[0] - p[0], .001) * h
		var mb: float = (n[q] - a[q]) / maxf(n[0] - a[0], .001) * h
		c.append(cubic_interpolate(a[q], b[q], b[q] - ma, a[q] + mb, t) * 0.0 + (2 * t * t * t - 3 * t * t + 1) * a[q] + (t * t * t - 2 * t * t + t) * ma + (-2 * t * t * t + 3 * t * t) * b[q] + (t * t * t - t * t) * mb)
	return c


## tip 0 kucuk araba, 1 sedan, 2 hafif ticari.  lod 1: uzaktan gorunen sade hali
static func araba(tip: int, m: Material, lod := 0) -> Mesh:
	var y := Yapi.new()
	var B: Array = [ # z, yari genislik, alt, ust
		[[-1.95, .58, .50, .74], [-1.92, .74, .39, .88], [-1.80, .82, .31, .965], [-1.35, .85, .27, 1.0], [0, .86, .25, .98], [.75, .855, .25, .955], [1.20, .845, .26, .90], [1.58, .815, .28, .83], [1.82, .75, .31, .745], [1.94, .64, .38, .66], [1.98, .48, .45, .58]],
		[[-2.25, .58, .50, .76], [-2.21, .75, .39, .90], [-2.06, .83, .31, .965], [-1.5, .865, .27, .985], [0, .88, .25, .97], [.90, .87, .25, .94], [1.40, .86, .26, .885], [1.84, .825, .28, .81], [2.08, .76, .31, .735], [2.21, .65, .38, .65], [2.25, .48, .45, .58]],
		[[-2.15, .70, .46, 1.02], [-2.12, .85, .36, 1.09], [-1.95, .885, .30, 1.12], [-1.3, .90, .27, 1.12], [0, .91, .26, 1.10], [1.0, .905, .26, 1.06], [1.42, .89, .27, 1.0], [1.80, .855, .29, .91], [2.04, .79, .32, .81], [2.16, .68, .38, .71], [2.20, .50, .45, .62]]][tip]
	var G: Array = [ # z, alt yari genislik, ust yari genislik, alt y, ust y
		[[-1.74, .76, .72, .97, .99], [-1.52, .78, .68, .985, 1.27], [-1.24, .79, .645, .99, 1.43], [-.6, .797, .635, .985, 1.49], [0, .797, .635, .975, 1.50], [.24, .79, .64, .965, 1.465], [.64, .775, .66, .945, 1.21], [1.05, .75, .70, .915, .93]],
		[[-1.72, .74, .72, .965, .98], [-1.36, .775, .67, .97, 1.22], [-.98, .79, .625, .97, 1.385], [-.45, .80, .61, .968, 1.44], [.05, .80, .61, .96, 1.445], [.28, .795, .62, .952, 1.405], [.72, .78, .65, .935, 1.16], [1.16, .75, .70, .90, .915]],
		[[-2.10, .82, .78, 1.08, 1.12], [-2.03, .84, .75, 1.10, 1.72], [-1.85, .845, .74, 1.105, 1.80], [-.8, .85, .735, 1.095, 1.85], [.30, .845, .735, 1.075, 1.83], [.58, .84, .735, 1.06, 1.75], [.95, .82, .74, 1.035, 1.42], [1.34, .79, .75, .985, 1.0]]][tip]
	var boya := Color(1, 1, 1, .5)
	var cam := rk(16, 21, 27)
	var siy := rk(22, 22, 24)
	# --- govde
	var ng := 26 if lod == 0 else 9
	var P := []
	for i in ng + 1:
		var t := float(i) / ng
		t = lerpf(t, .5 - .5 * cos(t * PI), .62) # uclarda sik
		var s := _ara(B, lerpf(B[0][0], B[-1][0], t))
		var w: float = s[1]
		var a: float = s[2]
		var h: float = s[3] - a
		var ya := [Vector2(0, a), Vector2(w * .84, a), Vector2(w * .965, a + .07), Vector2(w, a + .30 * h), Vector2(w * .995, a + .60 * h), Vector2(w * .968, a + .86 * h), Vector2(w * .90, a + .965 * h), Vector2(w * .68, a + 1.0 * h), Vector2(0, a + 1.02 * h)] if lod == 0 else [Vector2(0, a), Vector2(w * .92, a), Vector2(w, a + .40 * h), Vector2(w * .95, a + .90 * h), Vector2(w * .70, a + h), Vector2(0, a + 1.02 * h)]
		var hl := []
		for q: Vector2 in ya:
			hl.append(Vector3(q.x, q.y, s[0]))
		for q in range(ya.size() - 2, -1, -1):
			hl.append(Vector3(-ya[q].x, ya[q].y, s[0]))
		P.append(hl)
	var nj: int = P[0].size() - 1
	var alt_n := 2 if lod == 0 else 1
	y.yuzey(P, func(_i: int, j: int) -> Array: return [siy, .8, 0.0] if j < alt_n or j >= nj - alt_n else [boya, .25, .1])
	for u: Array in [P[0], P[-1]]:
		var o := Vector3(0, (u[0].y + u[nj / 2].y) * .5, u[0].z + (.02 if u == P[-1] else -.02))
		for j in nj:
			var a: Vector3 = u[j]
			var b: Vector3 = u[j + 1]
			if (b - o).cross(a - o).z * (1.0 if u == P[-1] else -1.0) > 0:
				y.levha(o, a, b, o, boya)
			else:
				y.levha(o, b, a, o, boya)
	# --- kabin
	var nk := 18 if lod == 0 else 7
	var K := []
	var zk := []
	for i in nk + 1:
		var z := lerpf(G[0][0], G[-1][0], float(i) / nk)
		zk.append(z)
		var s := _ara(G, z)
		var w1: float = s[1]
		var w2: float = s[2]
		var y1: float = s[3] - .03
		var y2: float = maxf(s[4], s[3] - .02)
		var hl := []
		for q: Vector2 in [Vector2(w1, y1), Vector2(lerpf(w1, w2, .5) + .014, lerpf(y1, y2, .52)), Vector2(w2 + .008, y2 - .05 * minf(1, (y2 - y1) * 3)), Vector2(w2 - .05, y2 - .008), Vector2(w2 * .55, y2 + .016), Vector2(0, y2 + .022)]:
			hl.append(Vector3(q.x, q.y, z))
		for q in range(4, -1, -1):
			hl.append(Vector3(-hl[q].x, hl[q].y, z))
		K.append(hl)
	var on: float = G[4][0] + .06 # on cam baslangici
	var ark: float = G[2][0] - .08
	y.yuzey(K, func(i: int, j: int) -> Array:
		var z: float = (zk[i] + zk[i + 1]) * .5
		var yan := j < 2 or j > 7
		var kenar := j == 2 or j == 7
		if yan:
			return [cam, .05, 0.0] if z > ark - (.0 if tip < 2 else -.1) else [boya, .25, .1]
		if kenar:
			return [boya, .25, .1]
		return [cam, .05, 0.0] if z > on or z < ark else [boya, .25, .1])
	# --- direkler
	var ksay := 5 if lod == 0 else 3
	for s: float in [-1.0, 1.0]:
		for z: float in ([lerpf(ark, on, .46)] if tip < 2 else [lerpf(ark, on, .30), lerpf(ark, on, .66)]):
			var g := _ara(G, z)
			y.boru(Vector3(s * (g[1] + .004), g[3] - .02, z), Vector3(s * (g[2] + .012), g[4] - .03, z - .03), .036, .032, ksay, siy if lod == 0 else boya, false)
		if lod == 0:
			var u := _ara(G, on)
			var v := _ara(G, G[-1][0] - .06)
			var o := _ara(G, (on + G[-1][0]) * .5)
			y.boru(Vector3(s * (u[2] + .004), u[4] - .02, on), Vector3(s * (o[2] + .012), o[4] - .01, o[0]), .030, .032, 5, boya, false)
			y.boru(Vector3(s * (o[2] + .012), o[4] - .01, o[0]), Vector3(s * (v[2] + .03), v[4] - .01, v[0]), .032, .036, 5, boya, false)
			var ay := _ara(G, G[-1][0] - .22)
			y.puruz = .3; y.metal = .1
			y.kure(Vector3(s * (ay[1] + .14), ay[3] + .09, ay[0]), Vector3(.10, .068, .06), 10, 6, boya)
			y.boru(Vector3(s * (ay[1] - .02), ay[3] + .03, ay[0]), Vector3(s * (ay[1] + .08), ay[3] + .06, ay[0]), .02, .02, 5, siy, false)
			# kapi cizgileri ve kollar
			y.puruz = .7; y.metal = 0
			for z: float in ([lerpf(ark, on, .44), G[-1][0] - .16] if tip == 0 else [lerpf(ark, on, .02), lerpf(ark, on, .46), G[-1][0] - .16]):
				var g := _ara(B, z)
				y.kutu(Vector3(s * (g[1] - .004), (g[2] + g[3]) * .5 + .03, z), Vector3(.014, (g[3] - g[2]) * .72, .010), rk(8, 8, 9))
			for z: float in [lerpf(ark, on, .60), lerpf(ark, on, .14)]:
				var g := _ara(B, z)
				y.kutu(Vector3(s * (g[1] + .004), g[3] - .15, z), Vector3(.03, .028, .17), siy)
			var c := _ara(B, 0.0)
			y.kutu(Vector3(s * (c[1] - .012), c[2] + .10, 0.0), Vector3(.04, .11, 1.7), siy)
	# --- tekerlekler
	var zt: float = [1.22, 1.36, 1.37][tip]
	var sg := 22 if lod == 0 else 9
	for z: float in [-zt, zt]:
		for s: float in [-1.0, 1.0]:
			var x: float = s * (_ara(B, z)[1] - .115)
			y.puruz = .95; y.metal = 0
			y.boru(Vector3(x + s * .112, .335, z), Vector3(x + s * .121, .335, z), .392, .392, sg, rk(9, 9, 10))
			y.boru(Vector3(x - .1 * s, .32, z), Vector3(x + .125 * s, .32, z), .32, .312, sg, rk(24, 24, 25))
			if lod == 0:
				y.puruz = .5; y.metal = .4
				y.boru(Vector3(x + .118 * s, .32, z), Vector3(x + .128 * s, .32, z), .215, .205, 18, rk(46, 47, 50))
				y.puruz = .28; y.metal = .85
				y.boru(Vector3(x + .122 * s, .32, z), Vector3(x + .142 * s, .32, z), .052, .045, 10, rk(196, 198, 202))
				for q in 5:
					var a := TAU * q / 5.0
					y.kutu(Vector3(x + .131 * s, .32 + cos(a) * .118, z + sin(a) * .118), Vector3(.016, .165, .052), rk(188, 190, 195), Basis(Vector3.RIGHT, a))
			else:
				y.puruz = .3; y.metal = .8
				y.boru(Vector3(x + .12 * s, .32, z), Vector3(x + .13 * s, .32, z), .20, .19, 7, rk(150, 152, 156))
	# --- farlar, stoplar, tampon, plaka
	var zo: float = B[-1][0]
	var za: float = B[0][0]
	var fy: float = B[-3][3] - .065
	for s: float in [-1.0, 1.0]:
		y.puruz = .06; y.metal = .15
		y.kure(Vector3(s * (B[-3][1] - .17), fy, zo - .155), Vector3(.185, .070, .125), 12 if lod == 0 else 6, 6 if lod == 0 else 3, rk(226, 232, 238), Basis(Vector3.UP, s * .38))
		y.puruz = .12
		if tip == 2:
			y.kutu(Vector3(s * .765, .90, za + .045), Vector3(.13, .34, .07), rk(166, 12, 14))
		else:
			y.kure(Vector3(s * (B[2][1] - .16), B[2][3] - .125, za + .10), Vector3(.185, .075, .10), 10 if lod == 0 else 6, 6 if lod == 0 else 3, rk(172, 12, 14), Basis(Vector3.UP, -s * .35))
	y.puruz = .65; y.metal = 0
	y.kure(Vector3(0, .43, zo - .075), Vector3(.62, .095, .10), 14 if lod == 0 else 6, 6 if lod == 0 else 3, siy)
	y.kure(Vector3(0, .42, za + .075), Vector3(.62, .090, .10), 14 if lod == 0 else 6, 6 if lod == 0 else 3, siy)
	if lod == 0:
		y.kutu(Vector3(0, fy - .01, zo - .055), Vector3(.62, .055, .09), siy)
		for z: float in [zo + .022, za - .022]:
			y.kutu(Vector3(0, .52, z), Vector3(.52, .115, .025), rk(244, 244, 240))
			y.kutu(Vector3(-.235 * signf(z), .52, z + .001 * signf(z)), Vector3(.05, .115, .028), rk(20, 50, 150))
	return y.ag(m)


static func uzak_agac(m: Material) -> Mesh:
	var y := Yapi.new()
	y.puruz = .95
	y.kure(Vector3(0, .72, 0), Vector3(.53, .5, .53), 5, 2, rk(84, 112, 50, .5), Basis.IDENTITY, -60, 90) # 15 ucgen: 600 m oteden birkac nokta
	return y.ag(m)


static func kubbe(m: Material, uzak := false) -> Mesh:
	var y := Yapi.new()
	var s := 10 if uzak else 28
	if uzak: # en yakini 1 km otede
		y.puruz = .85
		y.dondur([Vector2(1.1, -.05), Vector2(1.13, .37), Vector2(1.0, .38)], 8, rk(250, 244, 230), Vector3.ZERO, Vector3.ONE, Basis.IDENTITY, false)
		y.puruz = .42; y.metal = .35
		y.dondur([Vector2(1.0, .37), Vector2(.90, .77), Vector2(.60, 1.106), Vector2(.0, 1.29)], 8, rk(126, 134, 140, .3))
		return y.ag(m)
	y.puruz = .85
	y.dondur([Vector2(1.1, -.05), Vector2(1.1, .30), Vector2(1.16, .32), Vector2(1.16, .37), Vector2(1.0, .38)], s, rk(250, 244, 230), Vector3.ZERO, Vector3.ONE, Basis.IDENTITY, false)
	y.puruz = .42; y.metal = .35
	var p := []
	for k in (6 if uzak else 14) + 1:
		var a := PI * .5 * k / (6 if uzak else 14)
		p.append(Vector2(cos(a), .37 + sin(a) * .92))
	y.dondur(p, s, rk(126, 134, 140, .3))
	y.puruz = .22; y.metal = .9
	y.boru(Vector3(0, 1.27, 0), Vector3(0, 1.62, 0), .022, .010, 6, rk(232, 184, 72, .3))
	y.kure(Vector3(0, 1.38, 0), Vector3.ONE * .055, 8, 6, rk(232, 184, 72, .3))
	y.kure(Vector3(0, 1.49, 0), Vector3.ONE * .038, 8, 6, rk(232, 184, 72, .3))
	return y.ag(m)


static func minare(m: Material, uzak := false) -> Mesh:
	var y := Yapi.new()
	var s := 6 if uzak else 16
	var r := rk(250, 242, 224)
	y.puruz = .9
	y.kutu(Vector3(0, .09, 0), Vector3(2.5, .18, 2.5), r)
	y.dondur([Vector2(1.25, .18), Vector2(.92, .225), Vector2(.86, .66), Vector2(.95, .67), Vector2(1.38, .705), Vector2(1.38, .75), Vector2(1.30, .75), Vector2(1.30, .712), Vector2(.76, .712), Vector2(.72, .865), Vector2(.88, .872), Vector2(.88, .882)], s, r, Vector3.ZERO, Vector3.ONE, Basis.IDENTITY, false)
	y.puruz = .42; y.metal = .35
	y.dondur([Vector2(.90, .882), Vector2(.40, .945), Vector2(.03, .985)], s, rk(116, 126, 134, .3))
	y.puruz = .22; y.metal = .9
	y.boru(Vector3(0, .98, 0), Vector3(0, 1.02, 0), .04, .02, 6, rk(232, 184, 72, .3))
	return y.ag(m)
