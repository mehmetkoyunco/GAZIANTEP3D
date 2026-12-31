extends SceneTree
## Modern dukkanlarin icini 3B kurar ve gercek isikla cizer; 2c_vitrin.py bu resimleri vitrin dokusuna koyar.
##   motor --path oyun --script <bu dosya> -- <urun.png> <cikis klasoru> [no,no]
## x saga, y yukari, z bakana dogru; vitrin cami z = 0, 3.2 x 2.56 m. Her dukkan 5 acidan cizilir (goz camin 8 m onunde, yana kayik; cam duzlemi hep resmin kendisi),
## her acinin derinligi (camdan uzaklik / 3.2 m) ayri resme yazilir: <no>_<aci>.png, <no>_<aci>_d.png
const W := 3.2
const H := 2.56
const D := 3.2
const UZ := 8.0
const AHSAP := .5
const KARO := .3
const KUMAS := .7
const ISIK := .1
const ACI := [-1.55, -.60, 0.0, .60, 1.55] # bakis: 1 m derinde yana kac metre

class Ic extends Yapi:
	var w := PackedVector2Array()

	func dol() -> void:
		var k := w.size()
		if k < v.size():
			w.resize(v.size())
			for i in range(k, v.size()):
				w[i] = Vector2(-1, -1)

	static func huc(k: int) -> Rect2: # 2048 x 3072'lik etiket dokusunda yer
		if k >= 300: # menu panolari 512 x 256
			return Rect2((k - 300) / 4.0 + .001, 2818 / 3072.0, .248, 252 / 3072.0)
		if k < 128:
			return Rect2(k % 16 / 16.0 + .001, (k / 16 * 128 + 2) / 3072.0, .0605, 124 / 3072.0)
		if k < 136:
			return Rect2((k - 128) % 4 / 4.0 + .002, (1024 + (k - 128) / 4 * 512 + 4) / 3072.0, .246, 504 / 3072.0)
		return Rect2((k - 136) % 16 / 16.0 + .001, (2048 + (k - 136) / 16 * 128 + 2) / 3072.0, .0605, 124 / 3072.0)

	## on yuzu etiketli kutu; m: alt orta
	func paket(m: Vector3, b: Vector3, k: int, yan: Color, ba := Basis.IDENTITY) -> void:
		dol()
		kutu(m + ba * Vector3(0, b.y * .5, 0), b, yan, ba)
		var h := huc(k)
		w.append_array([h.position, Vector2(h.end.x, h.position.y), h.end, Vector2(h.position.x, h.end.y)])
		dol()

	## etiketli levha: sol ust, sag ust, sag alt, sol alt
	func resim(a: Vector3, b: Vector3, d: Vector3, e: Vector3, k: int, kes := Rect2(0, 0, 1, 1)) -> void:
		dol()
		levha(a, b, d, e, Color.WHITE)
		var h := huc(k)
		h = Rect2(h.position + kes.position * h.size, kes.size * h.size)
		w.append_array([h.position, Vector2(h.end.x, h.position.y), h.end, Vector2(h.position.x, h.end.y)])

	## etiketli silindir; m: alt orta
	func teneke(m: Vector3, yr: float, by: float, k: int, kapak: Color) -> void:
		dol()
		var h := huc(k)
		var i := v.size()
		for s in 17:
			var q := lerpf(-PI, PI, s / 16.0)
			var d := Vector3(sin(q), 0, cos(q))
			v.append_array([m + d * yr, m + d * yr + Vector3.UP * by])
			n.append_array([d, d])
			c.append_array([Color.WHITE, Color.WHITE])
			u.append_array([Vector2(.35, 0), Vector2(.35, 0)])
			var x := h.position.x + h.size.x * clampf(.5 + q / PI * .8, 0, 1)
			w.append_array([Vector2(x, h.end.y), Vector2(x, h.position.y)])
		for s in 16:
			var j := i + s * 2
			t.append_array([j + 1, j + 3, j + 2, j + 1, j + 2, j])
		var p0 := puruz
		var m0 := metal
		puruz = .3; metal = .8
		boru(m + Vector3.UP * by, m + Vector3.UP * (by + .006), yr * .98, yr * .95, 16, kapak)
		puruz = p0; metal = m0
		dol()

	func ekle(s: Ic, q: Transform3D) -> void:
		dol()
		s.dol()
		var i := v.size()
		for k in s.v.size():
			v.append(q * s.v[k])
			n.append((q.basis * s.n[k]).normalized())
		c.append_array(s.c)
		u.append_array(s.u)
		w.append_array(s.w)
		for k in s.t:
			t.append(k + i)

	func simit(m: Vector3, R: float, yr: float, renk: Color, ba := Basis.IDENTITY, seg := 22, sek := 8) -> void:
		var P := []
		for a in seg + 1:
			var q := TAU * a / seg
			var s := []
			for b in sek + 1:
				var e := TAU * b / sek
				s.append(m + ba * Vector3(cos(q) * (R + cos(e) * yr), sin(e) * yr, sin(q) * (R + cos(e) * yr)))
			P.append(s)
		var i := v.size()
		for a in seg + 1:
			var q := TAU * a / seg
			for b in sek + 1:
				var e := TAU * b / sek
				v.append(P[a][b]); n.append(ba * Vector3(cos(q) * cos(e), sin(e), sin(q) * cos(e))); c.append(renk); u.append(Vector2(puruz, metal))
		for a in seg:
			for b in sek:
				var j := i + a * (sek + 1) + b
				t.append_array([j, j + sek + 1, j + sek + 2, j, j + sek + 2, j + 1])

	func son(mat: Material) -> ArrayMesh:
		dol()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = w; a[Mesh.ARRAY_INDEX] = t
		var me := ArrayMesh.new()
		me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		me.surface_set_material(0, mat)
		return me

var r := RandomNumberGenerator.new()
var ur: Image
var o: Ic
var cam: Ic
var sahne: Node3D
var cev: Environment


func rk(a: int, b: int, d: int, al := 1.0) -> Color:
	return Color(a / 255.0, b / 255.0, d / 255.0, al)


func al(k: Color, a: float) -> Color:
	return Color(k.r, k.g, k.b, a)


func yan(k: int) -> Color: # ambalajin yan yuzu: etiketin kenar rengi
	var h := Ic.huc(k)
	return ur.get_pixel(int((h.position.x + .003) * 2048), int((h.position.y + h.size.y * .62) * 3072)).darkened(.12)


func kon(x: float, y: float, z: float, d := 0.0, eg := 0.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(eg), deg_to_rad(d), 0)), Vector3(x, y, z))


func oda(duvar: Color, zemin: Color, tavan := Color(.93, .92, .89)) -> void:
	var a := W * .5
	o.puruz = .22 if absf(zemin.a - KARO) < .05 else .45
	o.levha(Vector3(-a, 0, -D), Vector3(a, 0, -D), Vector3(a, 0, 0), Vector3(-a, 0, 0), zemin)
	o.puruz = .9
	o.levha(Vector3(-a, H, -D), Vector3(a, H, -D), Vector3(a, 0, -D), Vector3(-a, 0, -D), duvar)
	o.levha(Vector3(-a, H, 0), Vector3(-a, H, -D), Vector3(-a, 0, -D), Vector3(-a, 0, 0), duvar)
	o.levha(Vector3(a, H, -D), Vector3(a, H, 0), Vector3(a, 0, 0), Vector3(a, 0, -D), duvar)
	o.levha(Vector3(-a, H, 0), Vector3(a, H, 0), Vector3(a, H, -D), Vector3(-a, H, -D), tavan)
	for s: Array in [[Vector3(0, .04, -D + .008), Vector3(W, .08, .016)], [Vector3(-a + .008, .04, -D * .5), Vector3(.016, .08, D)], [Vector3(a - .008, .04, -D * .5), Vector3(.016, .08, D)]]:
		o.kutu(s[0], s[1], duvar.darkened(.45))


func isik(renk: Color, guc: float, yer: Array, panel := Vector2(.62, .16)) -> void:
	for p: Vector2 in yer:
		if panel.x > 0:
			o.kutu(Vector3(p.x, H - .012, p.y), Vector3(panel.x, .022, panel.y), al(renk, ISIK))
		var q := OmniLight3D.new()
		q.position = Vector3(p.x, H - .22, p.y)
		q.light_color = renk; q.light_energy = guc / yer.size(); q.omni_range = 5.5; q.omni_attenuation = 1.1; q.light_size = .12
		q.shadow_enabled = true; q.shadow_bias = .02; q.shadow_blur = 1.6
		sahne.add_child(q)


func spot(p: Vector3, hedef: Vector3, renk: Color, guc: float, aci := 38.0) -> void:
	var q := SpotLight3D.new()
	q.light_color = renk; q.light_energy = guc; q.spot_range = 5.0; q.spot_angle = aci; q.shadow_enabled = true; q.shadow_bias = .02
	sahne.add_child(q)
	q.look_at_from_position(p, hedef, Vector3.RIGHT if absf((hedef - p).normalized().y) > .98 else Vector3.UP)


## raf: x 0..en, y 0..boy, z -der..0; mal(hedef, x0, x1, y, yukseklik, derinlik)
func raf(q: Transform3D, en: float, boy: float, der: float, sira: int, mal: Callable, tahta: Color, arka: Color, on := .035) -> void:
	var s := Ic.new()
	s.puruz = .6
	s.kutu(Vector3(en * .5, boy * .5, -der + .006), Vector3(en, boy, .012), arka)
	for x: float in [.012, en - .012]:
		s.kutu(Vector3(x, boy * .5, -der * .5), Vector3(.024, boy, der), tahta)
	for k in sira + 1:
		var y := boy * k / sira
		s.kutu(Vector3(en * .5, minf(y + .011, boy), -der * .5), Vector3(en, .022, der), tahta)
		s.kutu(Vector3(en * .5, minf(y + .011, boy), .002), Vector3(en, on, .006), tahta.lightened(.12))
		if k < sira:
			s.puruz = .38
			mal.call(s, .03, en - .03, y + .023, boy / sira - .05, der)
			s.puruz = .6
	o.ekle(s, q)


func kutular(h0: int, h1: int, g0: float, g1: float, dol := .92, adet := 4) -> Callable:
	return func(s: Ic, x0: float, x1: float, y: float, hh: float, der: float) -> void:
		var x := x0
		while x < x1 - g0:
			var g := minf(r.randf_range(g0, g1), x1 - x)
			var b := hh * r.randf_range(.58, dol)
			var k := r.randi_range(h0, h1)
			var gd := clampf(g * .6, .05, der * .45)
			for i in r.randi_range(1, adet):
				if x + g > x1 + .002:
					break
				if r.randf() > .05:
					for z in (2 if der > .24 else 1):
						s.paket(Vector3(x + g * .5, y, -.03 - gd * .5 - z * (gd + .008) - r.randf() * .012), Vector3(g * .95, b, gd), k, yan(k), Basis(Vector3.UP, r.randf_range(-.05, .05)))
				x += g
			x += r.randf_range(0, .012)


func tenekeler(h0: int, h1: int, g0 := .07, g1 := .10) -> Callable:
	return func(s: Ic, x0: float, x1: float, y: float, hh: float, der: float) -> void:
		var x := x0
		while x < x1 - g0:
			var g := r.randf_range(g0, g1)
			var k := r.randi_range(h0, h1)
			var b := minf(hh * r.randf_range(.6, .9), g * 1.7)
			for i in r.randi_range(2, 5):
				if x + g > x1:
					break
				for z in (2 if der > g * 2.3 else 1):
					s.teneke(Vector3(x + g * .5, y, -.03 - g * (.5 + z)), g * .47, b, k, rk(190, 192, 196))
				x += g


const SISE := [Vector2(0, 0), Vector2(.92, 0), Vector2(1, .03), Vector2(1, .56), Vector2(.86, .68), Vector2(.42, .80), Vector2(.36, .92)]
func sise(s: Ic, m: Vector3, yr: float, by: float, renk: Color, k := -1, kapak := Color(.8, .1, .1), bant := Color(0, 0, 0, 0)) -> void:
	s.puruz = .10
	var p := []
	for q: Vector2 in SISE:
		p.append(Vector2(q.x * yr, q.y * by))
	s.dondur(p, 14, renk, m)
	s.puruz = .4
	s.boru(m + Vector3.UP * by * .91, m + Vector3.UP * by, yr * .44, yr * .44, 10, kapak)
	if k >= 0:
		s.teneke(m + Vector3.UP * by * .20, yr * 1.015, by * .30, k, renk)
	elif bant.a > 0:
		s.boru(m + Vector3.UP * by * .22, m + Vector3.UP * by * .50, yr * 1.02, yr * 1.02, 14, bant)
		s.boru(m + Vector3.UP * by * .30, m + Vector3.UP * by * .36, yr * 1.03, yr * 1.03, 14, bant.lightened(.75))


func siseler(pal: Array, g := .075) -> Callable:
	return func(s: Ic, x0: float, x1: float, y: float, hh: float, der: float) -> void:
		var x := x0
		while x < x1 - g:
			var renk: Color = pal[r.randi() % pal.size()]
			var kp := Color.from_hsv(r.randf(), .8, .7)
			var bt := Color.from_hsv(r.randf(), r.randf_range(.5, .95), r.randf_range(.45, .95))
			var b := hh * r.randf_range(.78, .95)
			for i in r.randi_range(2, 5):
				if x + g > x1:
					break
				for z in (2 if der > .22 else 1):
					sise(s, Vector3(x + g * .5, y, -.04 - g * (.5 + z)), g * .46, b, renk, -1, kp, bt)
				x += g


func iskemle(q: Transform3D, renk: Color, minder := Color(0, 0, 0, 0)) -> void:
	var s := Ic.new()
	s.puruz = .45
	s.kutu(Vector3(0, .45, 0), Vector3(.40, .03, .40), renk)
	if minder.a > 0:
		s.puruz = .85
		s.kutu(Vector3(0, .485, 0), Vector3(.37, .045, .37), minder)
		s.puruz = .45
	for x: float in [-.18, .18]:
		s.boru(Vector3(x * 1.06, 0, .19), Vector3(x, .45, .18), .014, .018, 8, renk)
		s.boru(Vector3(x * 1.06, 0, -.21), Vector3(x, .45, -.18), .014, .018, 8, renk)
		s.boru(Vector3(x, .45, -.18), Vector3(x * .98, .92, -.24), .018, .015, 8, renk)
	for y: float in [.62, .74, .87]:
		s.kutu(Vector3(0, y, -.20 - (y - .45) * .10), Vector3(.35, .055, .016), renk)
	o.ekle(s, q)


func masa(q: Transform3D, en: float, der: float, ortu: Color, ayak: Color, kahve := false) -> void:
	var s := Ic.new()
	s.puruz = .5
	s.kutu(Vector3(0, .725, 0), Vector3(en, .03, der), ayak)
	for x: float in [-1, 1]:
		for z: float in [-1, 1]:
			s.boru(Vector3(x * (en * .5 - .05), 0, z * (der * .5 - .05)), Vector3(x * (en * .5 - .05), .72, z * (der * .5 - .05)), .018, .024, 8, ayak)
	if ortu.a > 0: # sarkan ortu, etegi dalgali
		s.puruz = .85
		s.kutu(Vector3(0, .745, 0), Vector3(en + .02, .012, der + .02), ortu)
		for f in 4:
			var ba := Basis(Vector3.UP, f * PI / 2)
			var e := en if f % 2 == 0 else der
			var dd := der if f % 2 == 0 else en
			var P := []
			for i in 3:
				var l := []
				for j in 25:
					var x := lerpf(-e * .5 - .01, e * .5 + .01, j / 24.0)
					l.append(ba * Vector3(x, .75 - .11 * i, dd * .5 + .011 + i * (.006 + .008 * sin(j * 1.7 + f))))
				P.append(l)
			for i in 2:
				for j in 24:
					s.levha(P[i][j], P[i][j + 1], P[i + 1][j + 1], P[i + 1][j], ortu)
	s.puruz = .25; s.metal = .8
	var y0 := .753
	if kahve:
		s.metal = 0
		for k in 3:
			var p := Vector3([-.16, .18, .02][k], y0, [.10, .02, -.16][k])
			s.boru(p, p + Vector3.UP * .008, .045, .055, 16, rk(240, 240, 238))
			s.puruz = .06
			s.dondur([Vector2(.018, .008), Vector2(.022, .03), Vector2(.017, .05), Vector2(.025, .085)], 12, rk(150, 40, 10), p)
			s.puruz = .25
		s.boru(Vector3(-.02, y0, .08), Vector3(-.02, y0 + .05, .08), .035, .04, 14, rk(235, 235, 232))
	else:
		s.kutu(Vector3(.02, y0 + .055, -.05), Vector3(.11, .11, .05), rk(200, 202, 206))
		s.metal = 0
		s.puruz = .9
		s.kutu(Vector3(.02, y0 + .115, -.05), Vector3(.09, .05, .035), rk(250, 250, 248))
		s.puruz = .2
		for k in 2:
			s.boru(Vector3(.13 + k * .05, y0, -.06), Vector3(.13 + k * .05, y0 + .07, -.06), .017, .015, 10, [rk(240, 240, 240), rk(60, 40, 30)][k])
		sise(s, Vector3(-.12, y0, -.08), .034, .22, rk(186, 214, 230), -1, rk(30, 90, 190), rk(40, 110, 200))
		for k in 2:
			var p := Vector3([-.20, .20][k] * en, y0, .14)
			s.boru(p, p + Vector3.UP * .012, .07, .105, 22, rk(246, 246, 244))
			s.boru(p + Vector3(.14, 0, -.10), p + Vector3(.14, .10, -.10), .026, .032, 12, rk(205, 225, 232))
	o.ekle(s, q)


func meyve(s: Ic, m: Vector3, tur: int) -> void:
	var b := Basis.from_euler(Vector3(r.randf_range(-.5, .5), r.randf() * TAU, r.randf_range(-.5, .5)))
	var t := r.randf_range(-.10, .10)
	var k := r.randf_range(.88, 1.08)
	s.puruz = .30
	match tur:
		0: # domates
			s.kure(m, Vector3(.040, .034, .040) * k, 12, 7, rk(206, 34, 22).lightened(maxf(t, 0)).darkened(maxf(-t, 0)), b)
			s.kure(m + b * Vector3(0, .033 * k, 0), Vector3(.016, .004, .016), 6, 3, rk(50, 110, 36), b)
		1: s.puruz = .5; s.kure(m, Vector3.ONE * .042 * k, 12, 7, rk(240, 130, 16).lightened(maxf(t, 0)), b) # portakal
		2: s.puruz = .4; s.kure(m, Vector3(.032, .032, .044) * k, 12, 7, rk(246, 210, 40).lightened(maxf(t, 0)), b)
		3: # elma
			s.kure(m, Vector3(.041, .037, .041) * k, 12, 7, (rk(170, 24, 30) if r.randf() < .7 else rk(206, 90, 50)).lightened(maxf(t, 0)), b)
			s.boru(m + b * Vector3(0, .03, 0), m + b * Vector3(.004, .05, 0), .002, .002, 5, rk(80, 60, 40))
		4: # patlican
			var y := Basis.from_euler(Vector3(r.randf_range(-.15, .15), r.randf_range(-.25, .25), 0))
			s.puruz = .12
			s.kure(m, Vector3(.034, .032, .095) * k, 12, 8, rk(44, 16, 54), y)
			s.kure(m + y * Vector3(0, 0, -.085 * k), Vector3(.022, .022, .018), 8, 4, rk(74, 120, 50), y)
		5: # yesil biber
			var y := Basis.from_euler(Vector3(PI / 2 + r.randf_range(-.15, .15), r.randf_range(-.3, .3), 0))
			s.dondur([Vector2(0, -.09), Vector2(.008, -.07), Vector2(.017, -.02), Vector2(.021, .04), Vector2(.014, .06), Vector2(.004, .065), Vector2(.003, .085)], 9, rk(110, 160, 40).darkened(maxf(-t, 0) * 2), m, Vector3.ONE * k, y)
		6: s.puruz = .45; s.kure(m, Vector3(.020, .020, .085) * k, 10, 7, rk(40, 90, 34), Basis(Vector3.UP, r.randf_range(-.2, .2)))
		7: s.puruz = .9; s.kure(m, Vector3(.046, .034, .038) * k, 11, 7, rk(178, 134, 84).darkened(maxf(-t, 0) * 2), b)
		8: s.puruz = .35; s.dondur([Vector2(0, -.036), Vector2(.026, -.030), Vector2(.040, -.006), Vector2(.034, .020), Vector2(.012, .036), Vector2(.004, .052)], 12, rk(196, 120, 50).lightened(maxf(t, 0)), m, Vector3.ONE * k, b)
		9: s.puruz = .3; s.kure(m, Vector3(.040, .036, .040) * k, 12, 7, rk(130, 176, 50).lightened(maxf(t, 0)), b)


func kasa(q: Transform3D, en: float, tur: int) -> void:
	var s := Ic.new()
	var tah := al(rk(176, 134, 84), AHSAP)
	s.puruz = .8
	for y: float in [.03, .085]:
		s.kutu(Vector3(0, y, .20), Vector3(en - .02, .045, .012), tah)
		s.kutu(Vector3(0, y, -.20), Vector3(en - .02, .045, .012), tah)
		for x: float in [-1, 1]:
			s.kutu(Vector3(x * (en * .5 - .012), y, 0), Vector3(.012, .045, .40), tah)
	s.kutu(Vector3(0, .008, 0), Vector3(en - .02, .012, .40), tah.darkened(.4))
	var a := .078 if tur in [0, 1, 3, 9] else .072
	var uzun := tur in [4, 5, 6]
	var dz := .15 if uzun else a
	var dx := .052 if uzun else a
	for kat in 3:
		var y := .05 + kat * (.040 if uzun else .052)
		var nx := int((en - .05) / dx) - (kat % 2)
		var nz := int(.38 / dz) - (kat % 2 if not uzun else 0)
		for i in nx:
			for j in nz:
				if kat == 2 and r.randf() < .28:
					continue
				meyve(s, Vector3((i - (nx - 1) * .5) * dx + r.randf_range(-.008, .008), y + r.randf_range(-.006, .006), (j - (nz - 1) * .5) * dz + r.randf_range(-.008, .008)), tur)
	s.puruz = .5
	s.paket(Vector3(en * .22, .10, .212), Vector3(.12, .10, .006), 108 + r.randi() % 4, Color(.9, .9, .85), Basis(Vector3.RIGHT, -.1))
	o.ekle(s, q)


func giysi_yan(s: Ic, m: Vector3, l: float, renk: Color) -> void: # askida, yandan
	var g := r.randf_range(.022, .036)
	s.puruz = .9
	var p := []
	for q: Vector2 in [Vector2(1.0, -l), Vector2(.97, -l * .72), Vector2(.90, -l * .45), Vector2(.96, -.20), Vector2(1.0, -.09), Vector2(.62, -.03), Vector2(.14, 0)]:
		p.append(Vector2(q.x, q.y))
	s.dondur(p, 14, al(renk, KUMAS), m, Vector3(g, 1, .21), Basis(Vector3.UP, r.randf_range(-.12, .12)))
	s.puruz = .3; s.metal = .9
	s.boru(m, m + Vector3.UP * .06, .003, .003, 5, rk(190, 190, 194))
	s.metal = 0


func aski(x0: float, x1: float, y: float, z: float, l: float, pal: Array, d := 0.0) -> void:
	var s := Ic.new()
	s.puruz = .25; s.metal = .9
	s.boru(Vector3(0, .06, 0), Vector3(x1 - x0, .06, 0), .012, .012, 10, rk(200, 202, 206))
	for x: float in [.02, x1 - x0 - .02]:
		s.boru(Vector3(x, .06, 0), Vector3(x, .06, -.25), .008, .008, 8, rk(200, 202, 206))
	s.metal = 0
	var x := .04
	while x < x1 - x0 - .05:
		var renk: Color = pal[r.randi() % pal.size()]
		var b := l * r.randf_range(.82, 1.0)
		for i in r.randi_range(1, 4):
			if x > x1 - x0 - .05:
				break
			giysi_yan(s, Vector3(x, 0, 0), b, renk)
			x += r.randf_range(.045, .062)
	o.ekle(s, kon(x0, y, z, d))


func manken(m: Vector3, d: float, renk: Color, kadin: bool, alt := Color(.12, .14, .2)) -> void:
	var s := Ic.new()
	var ten := rk(226, 214, 200)
	s.puruz = .25; s.metal = .7
	s.boru(Vector3.ZERO, Vector3(0, .012, 0), .17, .16, 26, rk(170, 172, 176))
	s.metal = 0; s.puruz = .35
	s.kure(Vector3(0, 1.64, .01), Vector3(.075, .108, .092), 18, 12, ten)
	s.boru(Vector3(0, 1.44, -.005), Vector3(0, 1.58, .005), .050, .045, 12, ten)
	if kadin:
		for x: float in [-1, 1]:
			s.boru(Vector3(x * .055, .08, 0), Vector3(x * .075, .48, .01), .030, .050, 12, ten)
			s.boru(Vector3(x * .075, .48, .01), Vector3(x * .080, .82, 0), .050, .070, 12, ten)
			s.kure(Vector3(x * .052, .05, .04), Vector3(.032, .040, .085), 10, 6, rk(30, 24, 26))
			s.boru(Vector3(x * .165, 1.38, 0), Vector3(x * .215, 1.10, -.01), .036, .030, 10, ten)
			s.boru(Vector3(x * .215, 1.10, -.01), Vector3(x * .205, .86, .06), .030, .022, 10, ten)
			s.kure(Vector3(x * .203, .80, .08), Vector3(.020, .048, .030), 8, 6, ten)
		var P := []
		for i in 15: # elbise: etegi pileli
			var y := lerpf(.56, 1.46, i / 14.0)
			var yr: float = lerpf(.265, .125, smoothstep(.56, 1.08, y)) if y < 1.08 else (lerpf(.125, .165, smoothstep(1.08, 1.28, y)) if y < 1.28 else lerpf(.165, .070, smoothstep(1.34, 1.48, y)))
			var l := []
			for j in 73:
				var q := TAU * j / 72.0
				var e := yr * (1.0 + .07 * sin(q * 14.0) * smoothstep(1.05, .60, y))
				l.append(Vector3(cos(q) * e * 1.08, y, sin(q) * e * .74))
			P.append(l)
		var kr := al(renk, KUMAS)
		s.yuzey(P, func(_i: int, _j: int) -> Array: return [kr, .85, 0.0])
		s.puruz = .4
		s.dondur([Vector2(.128, 1.055), Vector2(.133, 1.08), Vector2(.128, 1.105)], 30, renk.darkened(.6), Vector3.ZERO, Vector3(1.08, 1, .76))
	else:
		s.puruz = .85
		for x: float in [-1, 1]:
			s.boru(Vector3(x * .095, .06, .01), Vector3(x * .090, .50, .01), .062, .072, 14, al(alt, KUMAS))
			s.boru(Vector3(x * .090, .50, .01), Vector3(x * .072, .92, 0), .072, .098, 14, al(alt, KUMAS))
			s.kure(Vector3(x * .098, .045, .06), Vector3(.045, .045, .125), 12, 6, rk(50, 32, 24))
			s.boru(Vector3(x * .195, 1.41, 0), Vector3(x * .262, 1.12, -.01), .060, .050, 12, al(renk, KUMAS))
			s.boru(Vector3(x * .262, 1.12, -.01), Vector3(x * .252, .88, .06), .050, .040, 12, al(renk, KUMAS))
			s.kure(Vector3(x * .250, .82, .08), Vector3(.026, .050, .036), 8, 6, ten)
		s.dondur([Vector2(.170, .84), Vector2(.172, .95), Vector2(.165, 1.08), Vector2(.185, 1.25), Vector2(.205, 1.36), Vector2(.190, 1.43), Vector2(.09, 1.48), Vector2(.055, 1.50)], 28, al(renk, KUMAS), Vector3.ZERO, Vector3(1.05, 1, .68))
		s.dondur([Vector2(.052, 1.47), Vector2(.066, 1.52), Vector2(.050, 1.525)], 18, renk.lightened(.2))
		s.kutu(Vector3(0, 1.17, .128), Vector3(.026, .60, .012), renk.darkened(.2), Basis(Vector3.RIGHT, -.03))
		for y: float in [.95, 1.07, 1.19, 1.31, 1.42]:
			s.kure(Vector3(0, y, .137 - absf(y - 1.3) * .03), Vector3(.007, .007, .004), 8, 4, rk(240, 240, 236))
	o.ekle(s, kon(m.x, m.y, m.z, d))


## yumusak kenarli kutu (minder, koltuk)
func minder(s: Ic, m: Vector3, b: Vector3, renk: Color, us := .30, ba := Basis.IDENTITY) -> void:
	var P := []
	for i in 13:
		var a := lerpf(-PI / 2, PI / 2, i / 12.0)
		var l := []
		for j in 33:
			var q := TAU * j / 32.0
			var g := func(x: float) -> float: return signf(x) * pow(absf(x), us)
			l.append(m + ba * (Vector3(g.call(cos(a)) * g.call(cos(q)), g.call(sin(a)), g.call(cos(a)) * g.call(sin(q))) * b * .5))
		P.append(l)
	s.yuzey(P, func(_i: int, _j: int) -> Array: return [al(renk, KUMAS), .92, 0.0])


func koltuk(q: Transform3D, en: float, renk: Color, kir: Color) -> void:
	var s := Ic.new()
	minder(s, Vector3(0, .20, 0), Vector3(en, .26, .82), renk.darkened(.15), .18)
	minder(s, Vector3(0, .56, -.33), Vector3(en, .66, .24), renk, .22, Basis(Vector3.RIGHT, -.12))
	for x: float in [-1, 1]:
		minder(s, Vector3(x * (en * .5 - .09), .40, .02), Vector3(.20, .50, .84), renk, .25)
	var n := maxi(1, roundi((en - .4) / .62))
	for i in n:
		var g := (en - .40) / n
		var x := -en * .5 + .20 + g * (i + .5)
		minder(s, Vector3(x, .40, .06), Vector3(g * .985, .18, .66), renk.lightened(.05), .24)
		minder(s, Vector3(x, .66, -.18), Vector3(g * .96, .42, .18), renk.lightened(.05), .30, Basis(Vector3.RIGHT, -.18))
		if i % 2 == 0:
			minder(s, Vector3(x - .06, .62, -.02), Vector3(.38, .36, .13), kir, .42, Basis.from_euler(Vector3(-.35, .2, .12)))
	for x: float in [-1, 1]:
		s.boru(Vector3(x * (en * .5 - .1), 0, .33), Vector3(x * (en * .5 - .1), .08, .33), .018, .026, 8, rk(60, 38, 24))
	o.ekle(s, q)


func perde(x: float, y0: float, y1: float, z: float, en: float, renk: Color, d := 0.0) -> void:
	var s := Ic.new()
	var P := []
	var f := r.randf() * 6.0
	for i in 9:
		var l := []
		for j in 61:
			var q := j / 60.0
			var k := lerpf(.72, 1.0, i / 8.0)
			l.append(Vector3((q - .5) * en * lerpf(1.0, .96, i / 8.0), lerpf(y1, y0, i / 8.0), (.034 * sin(q * en * 48.0 + f) + .012 * sin(q * en * 21.0 + f * 2.0)) * k))
		P.append(l)
	for i in 8:
		for j in 60:
			var a: Vector3 = P[i][mini(j + 1, 60)] - P[i][maxi(j - 1, 0)]
			var b: Vector3 = P[i][mini(j + 2, 60)] - P[i][j]
			var na := Vector3(-a.z, 0, a.x).normalized()
			var nb := Vector3(-b.z, 0, b.x).normalized()
			s.levha(P[i][j], P[i][j + 1], P[i + 1][j + 1], P[i + 1][j], al(renk, KUMAS), [Vector2(.9, 0), Vector2(.9, 0), Vector2(.9, 0), Vector2(.9, 0)], [na, nb, nb, na])
	o.ekle(s, kon(x, 0, z, d))


func cerceve(m: Vector3, en: float, boy: float, k: int, renk: Color, d := 0.0, kes := Rect2(0, 0, 1, 1), mat_ := .3) -> void:
	var s := Ic.new()
	s.puruz = .4
	for x: float in [-1, 1]:
		s.kutu(Vector3(x * en * .5, 0, .012), Vector3(.026, boy + .026, .024), renk)
		s.kutu(Vector3(0, x * boy * .5, .012), Vector3(en + .026, .026, .024), renk)
	s.puruz = mat_
	s.resim(Vector3(-en * .5, boy * .5, .004), Vector3(en * .5, boy * .5, .004), Vector3(en * .5, -boy * .5, .004), Vector3(-en * .5, -boy * .5, .004), k, kes)
	o.ekle(s, kon(m.x, m.y, m.z, d))


func tezgah(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, govde: Color, icl: Callable) -> void: # camli tezgah: altta dolap, ustte cam
	var x := (x0 + x1) * .5
	var z := (z0 + z1) * .5
	var b := Vector3(x1 - x0, y0, z0 - z1)
	o.puruz = .35
	o.kutu(Vector3(x, y0 * .5, z), b, govde)
	o.kutu(Vector3(x, .05, z0 + .004), Vector3(b.x, .10, .01), govde.darkened(.6))
	o.metal = .85; o.puruz = .25
	for e: float in [x0 + .01, x1 - .01]:
		for f: float in [z0 - .01, z1 + .01]:
			o.kutu(Vector3(e, (y0 + y1) * .5, f), Vector3(.018, y1 - y0, .018), rk(200, 202, 206))
	for f: float in [z0 - .01, z1 + .01]:
		o.kutu(Vector3(x, y1, f), Vector3(b.x, .018, .018), rk(200, 202, 206))
	o.metal = 0
	o.kutu(Vector3(x, y1 - .015, z0 - .03), Vector3(b.x - .06, .010, .020), al(Color(1, .96, .88), ISIK))
	cam.levha(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y0, z0), Vector3(x0, y0, z0), Color(.8, .92, .95, .10))
	cam.levha(Vector3(x0, y1 + .01, z1), Vector3(x1, y1 + .01, z1), Vector3(x1, y1 + .01, z0), Vector3(x0, y1 + .01, z0), Color(.8, .92, .95, .16))
	icl.call()


func ekmek(s: Ic, m: Vector3, l: float, d: float) -> void:
	var ba := Basis(Vector3.UP, d)
	var k := r.randf_range(-.06, .06)
	s.puruz = .7
	s.kure(m, Vector3(l * .5, .045, .055), 16, 9, rk(196, 132, 66).lightened(maxf(k, 0)).darkened(maxf(-k, 0)), ba)
	for i in 3:
		s.kure(m + ba * Vector3((i - 1) * l * .22, .036, 0), Vector3(.012, .012, .040), 8, 5, rk(232, 190, 126), ba * Basis(Vector3.UP, .5))


# ------------------------------------------------------------------ dukkanlar
func s8() -> void: # market
	oda(rk(222, 220, 212), rk(206, 200, 188, KARO))
	isik(Color(1, .98, .94), 6.0, [Vector2(-.75, -.7), Vector2(.75, -.7), Vector2(-.75, -2.2), Vector2(.75, -2.2)])
	var g := rk(214, 216, 218)
	var a := rk(150, 146, 138)
	raf(kon(-1.0, .10, -D + .42), 2.0, 2.05, .40, 6, kutular(0, 47, .08, .17), g, a)
	raf(kon(-W * .5 + .02 + .36, .10, -.45, 90), 2.55, 2.05, .36, 6, kutular(0, 47, .08, .16), g, a)
	var x := W * .5 - .55 # sag yanda icecek dolaplari
	for k in 3:
		raf(kon(x + .53 - .53, .16, -D + .10 + k * .84, -90), .80, 1.78, .50, 5, siseler([rk(120, 40, 14), rk(214, 90, 20), rk(40, 120, 50), rk(190, 220, 236), rk(200, 30, 40), rk(236, 190, 40)], .072), rk(236, 238, 240), rk(228, 232, 236))
		var z := -D + .10 + k * .84 + .40
		o.puruz = .4
		o.kutu(Vector3(x + .26, 2.05, z), Vector3(.54, .20, .84), [rk(180, 24, 30), rk(20, 80, 160), rk(24, 120, 60)][k])
		o.kutu(Vector3(x + .26, .08, z), Vector3(.54, .16, .84), rk(60, 62, 66))
		o.kutu(Vector3(x + .02, 1.90, z), Vector3(.012, .02, .74), Color(.95, .98, 1, ISIK))
		for e: float in [-.41, .41]:
			o.kutu(Vector3(x - .005, 1.05, z + e), Vector3(.02, 1.80, .03), rk(40, 42, 46))
		cam.levha(Vector3(x - .01, 1.95, z + .4), Vector3(x - .01, 1.95, z - .4), Vector3(x - .01, .16, z - .4), Vector3(x - .01, .16, z + .4), Color(.85, .95, 1, .10))
	raf(kon(-1.57, .10, -.36), .40, 2.05, .10, 7, kutular(0, 47, .09, .13, .9, 3), g, a)
	raf(kon(1.05, .16, -.42), .53, 1.80, .12, 6, tenekeler(0, 47, .08, .11), rk(196, 40, 44), rk(120, 24, 30))
	raf(kon(-1.05, .04, -.42), 1.05, .98, .34, 3, kutular(0, 47, .13, .20, .95, 3), rk(190, 40, 40), a)
	for k in 4: # su paketleri
		for i in 3:
			for j in 2:
				sise(o, Vector3(.42 + i * .095, .02 + (k % 2) * .30, -.35 - j * .095 - (k / 2) * .22), .044, .29, rk(170, 210, 236), -1, rk(30, 100, 200), rk(30, 100, 200))
	kisi("kot", .02, -2.15, 165, .35, "bak", .3)


func s9() -> void: # manav
	oda(rk(206, 200, 176), rk(150, 146, 138, KARO))
	isik(Color(1, .95, .84), 6.0, [Vector2(-.8, -.6), Vector2(.8, -.6), Vector2(0, -1.7), Vector2(0, -2.8)], Vector2(.9, .05))
	raf(kon(-1.55, 1.18, -D + .34), 3.1, 1.2, .32, 3, tenekeler(16, 47, .09, .13), al(rk(150, 108, 66), AHSAP), al(rk(110, 80, 50), AHSAP))
	var sr := [[0, 5, 2, 4, 9, 1], [7, 0, 6, 3, 8, 5], [1, 4, 0, 5, 2, 7], [8, 3, 9, 6, 0, 1]]
	for k in 4:
		var y := .30 + .27 * k
		var z := -.34 - .43 * k
		o.puruz = .8
		o.kutu(Vector3(0, y * .5 - .04, z), Vector3(W - .04, y, .40), al(rk(56, 110, 60), AHSAP))
		for i in 6:
			kasa(kon(-1.32 + .528 * i, y - .02, z, 0, 20), .515, sr[k][i])
	for i in 26: # tavandan sarkan kuru biber ve patlican dizileri
		var x := -1.5 + 3.0 * i / 25.0
		var z := -2.55 + .12 * (i % 3)
		o.boru(Vector3(x, H, z), Vector3(x, H - .15, z), .002, .002, 4, rk(200, 190, 160))
		for q in r.randi_range(9, 15):
			o.puruz = .35
			o.kure(Vector3(x + r.randf_range(-.012, .012), H - .10 - q * .032, z + r.randf_range(-.02, .02)), Vector3(.026, .018, .030), 7, 5, (rk(120, 16, 12) if i % 4 else rk(60, 30, 44)).lightened(r.randf() * .12), Basis.from_euler(Vector3(r.randf(), r.randf() * 6, r.randf())))
	for i in 5: # karpuz
		o.puruz = .25
		o.kure(Vector3(-1.2 + i * .24, .13, -.10), Vector3(.115, .115, .130), 20, 14, rk(40, 96, 40).darkened(r.randf() * .3), Basis.from_euler(Vector3(r.randf(), r.randf() * 6, 0)))
	for x: float in [-1, 1]:
		raf(kon(x * (W * .5 - .21), 1.46, -.30 if x < 0 else -1.75, -90 * x), 1.45, .74, .19, 2, tenekeler(16, 47, .09, .12), al(rk(150, 108, 66), AHSAP), al(rk(110, 80, 50), AHSAP))
		cerceve(Vector3(x * (W * .5 - .01), 1.98, -2.35), .54, .40, 134 if x < 0 else 131, rk(90, 56, 30), -90 * x)


func s10() -> void: # giyim
	oda(rk(226, 222, 214), al(rk(170, 136, 98), AHSAP))
	var pal := [rk(34, 40, 62), rk(146, 32, 42), rk(222, 214, 200), rk(58, 84, 68), rk(196, 156, 110), rk(30, 30, 34), rk(116, 130, 150), rk(214, 180, 60), rk(120, 60, 90), rk(240, 240, 238)]
	isik(Color(1, .96, .90), 4.2, [Vector2(-.8, -1.0), Vector2(.8, -1.0), Vector2(0, -2.3)], Vector2(0, 0))
	for x: float in [-1.1, -.35, .35, 1.1]:
		o.puruz = .4
		o.boru(Vector3(x, H, -.55), Vector3(x, H - .10, -.55), .045, .055, 14, rk(30, 30, 32))
		o.kutu(Vector3(x, H - .105, -.55), Vector3(.07, .012, .07), al(Color(1, .95, .86), ISIK))
		spot(Vector3(x, H - .13, -.35), Vector3(x * .8, .9, -.9), Color(1, .95, .86), 3.2, 32)
	aski(-1.45, 1.45, 2.10, -D + .32, .78, pal)
	aski(-1.45, 1.45, 1.12, -D + .32, .80, pal)
	aski(-1.27, 1.03, 1.72, -.42, .95, pal, 90)
	for k in 2:
		var s := Ic.new() # sag duvarda katli kazaklar
		for y in 4:
			for i in 4:
				var h := .0
				var c: Color = pal[r.randi() % pal.size()]
				for q in r.randi_range(3, 6):
					minder(s, Vector3(.17 + i * .30, .06 + y * .46 + h, -.18), Vector3(.27, .055, .30), c if r.randf() < .6 else pal[r.randi() % pal.size()], .25)
					h += .050
			s.puruz = .5
			s.kutu(Vector3(.62, .02 + y * .46, -.18), Vector3(1.26, .022, .36), rk(240, 238, 234))
		o.ekle(s, kon(W * .5 - .37, .30, -1.75 + k * 1.28 - .55, -90))
	o.puruz = .4
	o.kutu(Vector3(0, .05, -.62), Vector3(2.5, .10, .80), rk(238, 236, 230))
	manken(Vector3(-.72, .10, -.62), 14, rk(160, 26, 40), true)
	manken(Vector3(.02, .10, -.72), -4, rk(60, 76, 104), false, rk(40, 42, 50))
	manken(Vector3(.76, .10, -.60), -16, rk(206, 168, 116), true)
	kisi("tunik", .42, -1.95, 200, .62, "bak", .2)


func s11() -> void: # eczane
	oda(rk(240, 243, 243), rk(222, 226, 226, KARO), Color(.97, .98, .98))
	isik(Color(.96, .99, 1), 6.4, [Vector2(-.75, -.8), Vector2(.75, -.8), Vector2(-.75, -2.2), Vector2(.75, -2.2)], Vector2(.58, .58))
	var b := rk(244, 246, 247)
	var a := rk(226, 232, 235)
	raf(kon(-1.15, .10, -D + .30), 2.3, 1.95, .28, 8, kutular(48, 71, .05, .12, .85, 5), b, a, .028)
	raf(kon(-W * .5 + .30, .10, -.30, 90), 2.6, 1.95, .28, 6, kutular(48, 71, .06, .13, .9, 4), b, a, .028)
	raf(kon(W * .5 - .30, .10, -2.9, -90), 2.6, 1.95, .28, 6, siseler([rk(236, 238, 240), rk(120, 190, 200), rk(230, 170, 180), rk(150, 90, 40), rk(200, 220, 170)], .062), b, a, .028)
	for x: float in [-1.59, 1.25]:
		raf(kon(x, .10, -.20), .34, 1.95, .09, 8, kutular(48, 71, .06, .10, .85, 3), b, a, .028)
	o.puruz = .6
	o.kutu(Vector3(0, 2.20, -D + .30), Vector3(3.1, .26, .10), rk(28, 140, 110))
	o.paket(Vector3(0, 1.99, -D + .40), Vector3(.40, .40, .08), 116, rk(200, 20, 28))
	tezgah(-1.05, 1.05, -1.15, -1.70, .74, 1.02, rk(246, 248, 249), func() -> void:
		for i in 15:
			var k := r.randi_range(48, 71)
			o.paket(Vector3(-.92 + i * .132, .745, -1.30 - (i % 2) * .12), Vector3(.10, .13, .05), k, yan(k), Basis(Vector3.UP, r.randf_range(-.2, .2))))
	o.puruz = .3
	o.kutu(Vector3(0, .40, -1.142), Vector3(2.1, .05, .012), rk(28, 140, 110))
	ekran(Vector3(.62, 1.04, -1.45), 190, .42, .27, 126)
	for i in 3:
		o.paket(Vector3(-.75 + i * .16, 1.04, -1.42), Vector3(.12, .20, .08), 48 + i * 5, Color(.95, .95, .95))
	kisi("bluz", -.38, -2.20, 4, .12, "dur", .5)
	kisi("yasli", .42, -.72, 172, .44, "dur", .2)


func ekran(m: Vector3, d: float, en: float, boy: float, k: int) -> void:
	var s := Ic.new()
	s.puruz = .3
	s.boru(Vector3.ZERO, Vector3(0, .012, 0), .10, .09, 18, rk(30, 31, 34))
	s.boru(Vector3(0, .01, 0), Vector3(0, .14, -.01), .016, .016, 8, rk(30, 31, 34))
	s.kutu(Vector3(0, .12 + boy * .5, 0), Vector3(en + .02, boy + .02, .028), rk(24, 25, 28))
	s.resim(Vector3(-en * .5, .12 + boy, .016), Vector3(en * .5, .12 + boy, .016), Vector3(en * .5, .12, .016), Vector3(-en * .5, .12, .016), k)
	o.ekle(s, kon(m.x, m.y, m.z, d))


func s12() -> void: # lokanta
	oda(rk(232, 214, 182), rk(196, 176, 150, KARO))
	isik(Color(1, .92, .78), 5.2, [Vector2(-.8, -.8), Vector2(.8, -.8), Vector2(0, -2.4)], Vector2(.30, .30))
	o.puruz = .35 # arka: ocakbasi, davlumbaz, camli tezgah
	for x in 16: # beyaz fayans
		for y in 11:
			o.kutu(Vector3(-1.0 + x * .152 - .32, .95 + y * .10, -D + .012), Vector3(.146, .094, .012), rk(238, 236, 230).darkened(r.randf() * .05))
	o.metal = .9; o.puruz = .32
	o.levha(Vector3(-1.25, 2.50, -D + .10), Vector3(.35, 2.50, -D + .10), Vector3(.55, 1.98, -D + .75), Vector3(-1.45, 1.98, -D + .75), rk(196, 130, 90))
	o.kutu(Vector3(-.45, 1.94, -D + .74), Vector3(2.0, .10, .03), rk(196, 130, 90))
	o.metal = 0
	tezgah(-1.5, .75, -D + .95, -D + .35, .86, 1.24, rk(214, 210, 202), func() -> void:
		for i in 7: # tepsilerde sebze ve et
			var x := -1.32 + i * .31
			o.puruz = .3; o.metal = .85
			o.kutu(Vector3(x, .885, -D + .66), Vector3(.28, .04, .40), rk(190, 192, 196))
			o.metal = 0; o.puruz = .5
			for q in 34:
				o.kure(Vector3(x + r.randf_range(-.12, .12), .915 + r.randf_range(0, .03), -D + .66 + r.randf_range(-.17, .17)), Vector3(.022, .016, .026), 7, 5, [rk(150, 50, 36), rk(196, 40, 26), rk(90, 140, 50), rk(236, 226, 200), rk(130, 60, 36), rk(60, 26, 60), rk(226, 160, 60)][i].darkened(r.randf() * .25), Basis(Vector3.UP, r.randf() * 6)))
	for k in 2: # doner
		var x := .98 + k * .36
		o.metal = .8; o.puruz = .3
		o.kutu(Vector3(x, 1.0, -D + .20), Vector3(.30, .95, .06), rk(180, 182, 186))
		o.boru(Vector3(x, .60, -D + .45), Vector3(x, 1.62, -D + .45), .010, .010, 8, rk(210, 212, 216))
		o.metal = 0; o.puruz = .6
		for q in 46:
			var y := .72 + q * .0155
			var yr := lerpf(.070, .150, smoothstep(.70, 1.30, y)) * (1.0 if y < 1.38 else .86)
			o.kure(Vector3(x + r.randf_range(-.006, .006), y, -D + .45 + r.randf_range(-.006, .006)), Vector3(yr * r.randf_range(.93, 1.05), .013, yr * r.randf_range(.93, 1.05)), 18, 5, (rk(124, 58, 28) if k else rk(200, 140, 78)).lightened(r.randf() * .16).darkened(r.randf() * .22), Basis(Vector3.UP, r.randf() * 6))
	o.puruz = .4
	o.kutu(Vector3(1.16, .30, -D + .40), Vector3(.80, .60, .55), rk(206, 208, 212))
	cerceve(Vector3(-W * .5 + .02, 1.60, -1.0), .52, .40, 128, rk(90, 56, 30), 90)
	cerceve(Vector3(-W * .5 + .02, 1.60, -1.75), .52, .40, 131, rk(90, 56, 30), 90)
	cerceve(Vector3(W * .5 - .02, 1.60, -1.0), .52, .40, 134, rk(90, 56, 30), -90)
	cerceve(Vector3(W * .5 - .02, 1.60, -1.75), .52, .40, 129, rk(90, 56, 30), -90)
	for p: Array in [[-.98, -.62, 4], [.02, -.72, -6], [1.02, -.60, 5], [-.55, -1.62, 0], [.62, -1.62, 0]]:
		masa(kon(p[0], 0, p[1], p[2]), .74, .70, rk(244, 242, 236), rk(90, 58, 34))
		for q in 2:
			iskemle(kon(p[0] + [-.56, .56][q], 0, p[1] + .02, [90, -90][q] + p[2] * 2.0), al(rk(110, 66, 36), AHSAP), rk(150, 30, 34))
	kisi("gomlek", -.30, -2.62, 0, .08, "dur", .5)
	kisi("genc", 1.32, -2.05, -20, .52, "dur", .1)


func s13() -> void: # kahve
	oda(al(rk(150, 108, 70), AHSAP), rk(150, 120, 92, KARO), Color(.86, .82, .74))
	for x in 16: # lambri
		o.puruz = .5
		o.kutu(Vector3(-1.5 + x * .2, .55, -D + .012), Vector3(.188, 1.0, .018), al(rk(120, 76, 42), AHSAP))
	o.kutu(Vector3(0, 1.07, -D + .02), Vector3(W, .05, .04), al(rk(100, 60, 32), AHSAP))
	isik(Color(1, .88, .68), 4.6, [Vector2(-.7, -.9), Vector2(.7, -.9), Vector2(0, -2.3)], Vector2(0, 0))
	for p: Vector2 in [Vector2(-.7, -.9), Vector2(.7, -.9), Vector2(0, -2.3)]:
		o.boru(Vector3(p.x, H, p.y), Vector3(p.x, H - .22, p.y), .006, .006, 6, rk(40, 30, 20))
		o.puruz = .4
		o.dondur([Vector2(.16, -.10), Vector2(.13, -.03), Vector2(.05, .03), Vector2(.02, .05)], 22, rk(40, 90, 60), Vector3(p.x, H - .26, p.y))
		o.kure(Vector3(p.x, H - .33, p.y), Vector3.ONE * .045, 12, 8, Color(1, .92, .76, ISIK))
	o.puruz = .45 # ocak: semaver, demlikler, bardak rafi
	o.kutu(Vector3(.75, .50, -D + .42), Vector3(1.6, 1.0, .55), al(rk(110, 66, 36), AHSAP))
	o.kutu(Vector3(.75, 1.02, -D + .42), Vector3(1.66, .04, .60), rk(210, 206, 198))
	o.metal = .95; o.puruz = .18
	o.dondur([Vector2(.09, 0), Vector2(.10, .03), Vector2(.05, .06), Vector2(.07, .10), Vector2(.13, .20), Vector2(.14, .34), Vector2(.10, .43), Vector2(.05, .46), Vector2(.05, .52), Vector2(.09, .53), Vector2(.02, .58)], 26, rk(214, 176, 90), Vector3(.35, 1.04, -D + .42))
	for k in 3:
		var p := Vector3(.78 + k * .24, 1.04, -D + .42)
		o.dondur([Vector2(.075, 0), Vector2(.085, .05), Vector2(.075, .13), Vector2(.05, .16), Vector2(.055, .17), Vector2(.065, .24), Vector2(.05, .30), Vector2(.012, .32), Vector2(.014, .345), Vector2(0, .35)], 20, rk(206, 208, 212), p)
		o.boru(p + Vector3(-.06, .20, 0), p + Vector3(-.13, .27, 0), .014, .008, 8, rk(206, 208, 212))
	o.metal = 0
	raf(kon(.05, 1.52, -D + .24), 1.45, .62, .22, 2, tenekeler(0, 47, .08, .11), al(rk(120, 74, 40), AHSAP), al(rk(90, 54, 28), AHSAP))
	cerceve(Vector3(-.95, 1.72, -D + .03), .86, .50, 127, rk(18, 18, 20))
	cerceve(Vector3(-W * .5 + .02, 1.62, -.85), .46, .36, 117, rk(80, 50, 26), 90)
	cerceve(Vector3(-W * .5 + .02, 1.62, -1.65), .46, .36, 118, rk(80, 50, 26), 90)
	cerceve(Vector3(W * .5 - .02, 1.62, -.85), .46, .36, 119, rk(80, 50, 26), -90)
	cerceve(Vector3(W * .5 - .02, 1.62, -1.65), .46, .36, 134, rk(80, 50, 26), -90)
	for p: Array in [[-.95, -.60, 6], [.10, -.80, -8], [1.08, -.58, 4], [-.80, -1.75, 0], [.45, -1.80, 5]]:
		masa(kon(p[0], 0, p[1], p[2]), .66, .66, rk(130, 24, 30) if int(p[2]) % 3 else rk(28, 80, 56), rk(80, 48, 26), true)
		for q in 3:
			var d: float = [90, -90, 180][q] + p[2]
			var v := Vector3(0, 0, -.50).rotated(Vector3.UP, deg_to_rad(d))
			iskemle(kon(p[0] + v.x, 0, p[1] + v.z, d), al(rk(130, 80, 42), AHSAP))
	kisi("yasli", -.18, -2.35, 12, .33, "dur", .4)


func s14() -> void: # telefoncu, saatci, fotografci
	oda(rk(214, 220, 228), rk(176, 180, 186, KARO), Color(.95, .96, .97))
	isik(Color(.95, .98, 1), 5.8, [Vector2(-.8, -.8), Vector2(.8, -.8), Vector2(0, -2.2)], Vector2(1.0, .08))
	o.puruz = .6
	o.kutu(Vector3(0, 1.30, -D + .04), Vector3(2.7, 1.75, .03), rk(236, 238, 242))
	for y in 5: # askili aksesuarlar
		var x := -1.26
		while x < 1.24:
			var k := r.randi_range(72, 87)
			for i in r.randi_range(2, 4):
				if x > 1.24:
					break
				for z in 3:
					o.puruz = .25
					o.paket(Vector3(x, .60 + y * .325, -D + .10 + z * .035), Vector3(.115, .235, .022), k, yan(k))
				o.puruz = .3; o.metal = .9
				o.boru(Vector3(x, .855 + y * .325, -D + .05), Vector3(x, .855 + y * .325, -D + .24), .004, .004, 5, rk(200, 200, 204))
				o.metal = 0
				x += .132
	for k in 2:
		var x := (W * .5 - .03) * (1 if k else -1)
		for q in 3:
			var s := Ic.new() # isikli pano
			s.kutu(Vector3(0, 0, .02), Vector3(.62, .92, .04), rk(40, 42, 48))
			s.resim(Vector3(-.29, .44, .042), Vector3(.29, .44, .042), Vector3(.29, -.44, .042), Vector3(-.29, -.44, .042), 120 + (k * 3 + q) % 6)
			o.ekle(s, kon(x, 1.62, -.65 - q * .82, -90 if k else 90))
	tezgah(-1.30, 1.30, -.75, -1.25, .52, .98, rk(240, 242, 245), func() -> void:
		o.puruz = .2
		o.kutu(Vector3(0, .76, -1.0), Vector3(2.5, .012, .42), rk(206, 224, 230))
		for kat in 2:
			for i in 17:
				var y: float = [.53, .77][kat]
				var c: Color = [rk(16, 17, 20), rk(232, 232, 236), rk(30, 60, 120), rk(190, 160, 130), rk(90, 40, 50)][r.randi() % 5]
				var ba := Basis(Vector3.RIGHT, -.45)
				o.puruz = .3
				o.kutu(Vector3(-1.20 + i * .15, y + .055, -.95), Vector3(.074, .155, .009), c, ba)
				o.puruz = .05
				if i % 3 == 0:
					o.resim(Vector3(-1.234 + i * .15, y + .055, -.95) + ba * Vector3(0, .070, .006), Vector3(-1.166 + i * .15, y + .055, -.95) + ba * Vector3(0, .070, .006), Vector3(-1.166 + i * .15, y + .055, -.95) + ba * Vector3(0, -.070, .006), Vector3(-1.234 + i * .15, y + .055, -.95) + ba * Vector3(0, -.070, .006), 120 + i % 6, Rect2(.2, 0, .5, 1))
				else:
					o.kutu(Vector3(-1.20 + i * .15, y + .055, -.95) + ba * Vector3(0, 0, .005), Vector3(.068, .143, .003), rk(10, 11, 14), ba)
				o.puruz = .4
				o.paket(Vector3(-1.20 + i * .15, y, -.84), Vector3(.05, .028, .004), 224 + i % 4, Color.WHITE))
	ekran(Vector3(.85, .99, -1.02), 195, .40, .26, 126)
	kisi("genc", -.10, -1.85, 3, .21, "tel", .3)


func s15() -> void: # mobilya, perde
	oda(rk(226, 218, 204), al(rk(150, 108, 70), AHSAP))
	isik(Color(1, .93, .82), 4.6, [Vector2(-.8, -.9), Vector2(.8, -.9), Vector2(0, -2.3)], Vector2(.22, .22))
	for i in 6: # arka duvarda perde ornekleri
		perde(-1.30 + i * .52, .30, 2.34, -D + .12, .48, [rk(130, 34, 44), rk(218, 206, 182), rk(66, 92, 106), rk(196, 158, 84), rk(236, 232, 224), rk(96, 78, 112)][i])
	o.metal = .8; o.puruz = .3
	o.boru(Vector3(-1.56, 2.36, -D + .12), Vector3(1.56, 2.36, -D + .12), .016, .016, 12, rk(176, 140, 80))
	o.metal = 0; o.puruz = .95
	o.levha(Vector3(-1.05, .012, -1.75), Vector3(1.15, .012, -1.75), Vector3(1.15, .012, -.25), Vector3(-1.05, .012, -.25), Color(1, 1, 1, .9))
	koltuk(kon(-.35, 0, -2.05, 4), 1.90, rk(126, 118, 108), rk(196, 150, 60))
	koltuk(kon(1.12, 0, -1.05, -62), .95, rk(150, 58, 54), rk(236, 226, 206))
	koltuk(kon(-1.16, 0, -.85, 58), .90, rk(60, 86, 98), rk(224, 190, 110))
	o.puruz = .3 # orta sehpa
	o.kutu(Vector3(.02, .40, -.95), Vector3(.85, .035, .50), al(rk(110, 70, 40), AHSAP))
	for x: float in [-.36, .40]:
		for z: float in [-1.14, -.76]:
			o.boru(Vector3(x, 0, z), Vector3(x, .39, z), .014, .02, 8, rk(70, 44, 26))
	o.puruz = .15
	o.dondur([Vector2(.04, 0), Vector2(.07, .06), Vector2(.05, .16), Vector2(.028, .22), Vector2(.036, .25)], 18, rk(230, 232, 236), Vector3(.05, .42, -.98))
	bitki(Vector3(.05, .64, -.98), .16, 16)
	for x: float in [-1.42, 1.42]: # ayakli lamba
		o.puruz = .4
		o.boru(Vector3(x, 0, -2.65), Vector3(x, .02, -2.65), .13, .12, 18, rk(50, 44, 38))
		o.boru(Vector3(x, .02, -2.65), Vector3(x, 1.45, -2.65), .012, .012, 8, rk(170, 136, 80))
		o.dondur([Vector2(.19, 1.42), Vector2(.13, 1.70)], 26, Color(1, .86, .62, ISIK), Vector3(x, 0, -2.65))
	kisi("takim", 1.30, -2.35, -24, .47, "dur", .2)
	cerceve(Vector3(-W * .5 + .02, 1.62, -.75), .74, .54, 118, rk(170, 136, 80), 90)
	cerceve(Vector3(-W * .5 + .02, 1.62, -1.65), .46, .54, 119, rk(170, 136, 80), 90)
	cerceve(Vector3(W * .5 - .02, 1.66, -1.75), .50, .62, 117, rk(170, 136, 80), -90)
	ayna(Vector3(W * .5 - .015, 1.60, -.78), .56, .92, -90)


func bitki(m: Vector3, yr: float, n: int) -> void: # yaprakli sus bitkisi
	for i in n:
		var a := TAU * i * .381966 * 1.0
		var y := lerpf(1.1, .1, float(i) / n)
		var d := Vector3(cos(a) * cos(y), sin(y), sin(a) * cos(y))
		var l := yr * r.randf_range(1.0, 1.6)
		var s := d.cross(Vector3.UP).normalized() * yr * .24
		o.puruz = .4
		var c := rk(44, 104, 46).lightened(r.randf() * .15)
		var p1 := m + d * l * .55 + Vector3.DOWN * l * .02
		var p2 := m + d * l + Vector3.DOWN * l * .22
		o.levha(m - s * .2, m + s * .2, p1 + s, p1 - s, c)
		o.levha(p1 - s, p1 + s, p2 + s * .1, p2 - s * .1, c)


func s16() -> void: # firin, pastane
	oda(rk(236, 220, 190), rk(190, 168, 140, KARO))
	isik(Color(1, .90, .74), 5.4, [Vector2(-.8, -.9), Vector2(.8, -.9), Vector2(0, -2.3)], Vector2(.24, .24))
	var t := al(rk(170, 122, 74), AHSAP)
	for y in 4: # egik ekmek raflari
		var s := Ic.new()
		s.puruz = .6
		s.kutu(Vector3(0, 0, 0), Vector3(2.9, .02, .42), t, Basis(Vector3.RIGHT, .32))
		s.kutu(Vector3(0, -.045, .20), Vector3(2.9, .07, .018), t)
		var x := -1.32
		var tur := r.randi() % 2
		while x < 1.36:
			for z in 2:
				if tur == 0:
					ekmek(s, Vector3(x, .055 + z * .062, .08 - z * .19), .30, r.randf_range(-.12, .12))
				else:
					s.puruz = .7
					s.kure(Vector3(x - .05, .06 + z * .062, .08 - z * .19), Vector3(.095, .060, .090), 14, 9, rk(178, 112, 54).lightened(r.randf() * .12))
			x += .325 if tur == 0 else .205
			if tur == 1 and r.randf() < .06:
				tur = 0
		o.ekle(s, kon(0, .98 + y * .37, -D + .24))
	for x: float in [-1.47, 1.47]:
		o.puruz = .6
		o.kutu(Vector3(x, 1.25, -D + .22), Vector3(.03, 2.5, .44), t)
	tezgah(-1.52, .62, -.80, -1.42, .50, 1.12, rk(232, 222, 204), func() -> void:
		o.puruz = .2
		o.kutu(Vector3(-.45, .80, -1.18), Vector3(2.08, .010, .40), rk(216, 230, 232))
		for i in 4: # tepsiler: gercek baklava ve lokum fotograflari
			for kat in 2:
				var x := -1.26 + i * .535
				var y: float = [.53, .82][kat]
				var z: float = [-1.06, -1.14][kat]
				o.puruz = .3; o.metal = .85
				o.kutu(Vector3(x, y, z), Vector3(.50, .03, .44), rk(196, 198, 202), Basis(Vector3.RIGHT, .22))
				o.metal = 0; o.puruz = .35
				var ba := Basis(Vector3.RIGHT, .22)
				var k: int = [128, 129][(i + kat) % 2]
				var c := Rect2(.44, .08, .50, .50) if k == 128 else Rect2(.02, .34, .56, .50)
				o.resim(Vector3(x, y, z) + ba * Vector3(-.235, .020, -.205), Vector3(x, y, z) + ba * Vector3(.235, .020, -.205), Vector3(x, y, z) + ba * Vector3(.235, .020, .205), Vector3(x, y, z) + ba * Vector3(-.235, .020, .205), k, c))
	for k in 2: # simit tepsisi ve cubuklarda simit
		var p := Vector3(.92 + k * .36, .0, -1.0)
		o.puruz = .5
		o.boru(p, p + Vector3.UP * 1.45, .014, .012, 8, t)
		o.kutu(p + Vector3.UP * .03, Vector3(.30, .06, .30), t)
		for q in 17:
			o.puruz = .75
			o.simit(p + Vector3(r.randf_range(-.012, .012), .10 + q * .052, r.randf_range(-.012, .012)), .088, .027, rk(176, 104, 44).lightened(r.randf() * .12), Basis.from_euler(Vector3(r.randf_range(-.08, .08), r.randf() * 6, r.randf_range(-.08, .08))))
	for i in 5: # pastalar tezgah ustunde
		var p := Vector3(-1.25 + i * .40, 1.14, -1.18)
		o.puruz = .4
		o.boru(p, p + Vector3.UP * .012, .13, .14, 24, rk(240, 240, 240))
		o.boru(p + Vector3.UP * .012, p + Vector3.UP * .10, .105, .105, 28, [rk(250, 244, 232), rk(84, 44, 24), rk(236, 150, 160), rk(250, 244, 232), rk(120, 150, 60)][i])
		for q in 9:
			var a := TAU * q / 9.0
			o.kure(p + Vector3(cos(a) * .082, .112, sin(a) * .082), Vector3.ONE * .016, 8, 6, [rk(190, 20, 30), rk(250, 240, 220), rk(250, 250, 250), rk(230, 140, 30), rk(250, 244, 220)][i])
	kisi("gomlek", -.42, -2.05, 5, .05, "dur", .3)
	kisi("pardosu", .28, -.45, 190, .74, "bak", .6)
	cerceve(Vector3(-W * .5 + .02, 1.72, -.62), .62, .46, 128, rk(120, 78, 40), 90)
	cerceve(Vector3(-W * .5 + .02, 1.72, -1.42), .62, .46, 129, rk(120, 78, 40), 90)
	raf(kon(W * .5 - .21, 1.02, -2.62, -90), 1.55, 1.05, .19, 3, kutular(0, 47, .10, .15, .85, 4), t, t.darkened(.35))
	cerceve(Vector3(W * .5 - .02, 1.72, -.55), .46, .46, 129, rk(120, 78, 40), -90, Rect2(.02, .34, .56, .50))


func s17() -> void: # ofis: emlak, sigorta, avukat, dis hekimi
	oda(rk(230, 229, 224), rk(140, 136, 132, KARO), Color(.96, .96, .95))
	isik(Color(1, .98, .95), 5.6, [Vector2(-.8, -.8), Vector2(.8, -.8), Vector2(-.8, -2.2), Vector2(.8, -2.2)], Vector2(.58, .58))
	var t := al(rk(132, 92, 58), AHSAP)
	raf(kon(-1.50, .02, -D + .40), 1.35, 1.95, .38, 5, func(s: Ic, x0: float, x1: float, y: float, hh: float, _d: float) -> void:
		var x := x0
		while x < x1 - .08:
			var k := r.randi_range(100, 107)
			for i in r.randi_range(2, 6):
				if x > x1 - .07:
					break
				s.paket(Vector3(x + .035, y, -.17), Vector3(.066, hh * .92, .28), k, yan(k))
				x += .070
			if r.randf() < .4:
				x += .12, t, t.darkened(.3))
	for k in 4:
		cerceve(Vector3(.16 + (k % 2) * .44, 1.86 - (k / 2) * .40, -D + .02), .34, .29, 112 + k, rk(110, 76, 40))
	cerceve(Vector3(1.18, 1.65, -D + .02), .52, .70, 117, rk(236, 236, 234))
	cerceve(Vector3(W * .5 - .02, 1.60, -1.2), .80, .56, 118, rk(40, 40, 44), -90)
	o.puruz = .35 # masa
	o.kutu(Vector3(.20, .74, -1.75), Vector3(1.70, .045, .78), t)
	o.kutu(Vector3(.20, .38, -1.42), Vector3(1.56, .66, .02), t.darkened(.12))
	for x: float in [-.60, 1.0]:
		o.kutu(Vector3(x, .36, -1.75), Vector3(.05, .72, .72), t.darkened(.12))
	ekran(Vector3(.62, .765, -1.72), 168, .52, .32, 126)
	o.puruz = .8
	for k in 5:
		o.kutu(Vector3(-.12 + (k % 2) * .04, .768 + k * .006, -1.62), Vector3(.21, .006, .29), rk(250, 250, 248), Basis(Vector3.UP, r.randf_range(-.3, .3)))
	o.paket(Vector3(-.42, .765, -1.58), Vector3(.30, .08, .06), 113, rk(220, 210, 180))
	o.puruz = .5 # deri makam koltugu
	var s := Ic.new()
	s.puruz = .35
	for q: Array in [[Vector3(0, .50, 0), Vector3(.52, .13, .50), 0.0], [Vector3(0, .92, -.22), Vector3(.50, .82, .14), -.16]]:
		minder(s, q[0], q[1], rk(32, 28, 28), .30, Basis(Vector3.RIGHT, q[2]))
	for x: float in [-.29, .29]:
		s.kutu(Vector3(x, .70, 0), Vector3(.05, .04, .36), rk(30, 30, 32))
		s.kutu(Vector3(x, .60, .02), Vector3(.03, .18, .05), rk(150, 152, 156))
	s.boru(Vector3(0, .10, 0), Vector3(0, .45, 0), .03, .03, 10, rk(150, 152, 156))
	for a in 5:
		s.boru(Vector3(0, .08, 0), Vector3(cos(a * TAU / 5) * .28, .04, sin(a * TAU / 5) * .28), .02, .016, 8, rk(60, 60, 64))
	o.ekle(s, kon(.25, 0, -2.40, 8))
	for k in 2: # konuk koltuklari
		var g := Ic.new()
		minder(g, Vector3(0, .42, 0), Vector3(.56, .16, .54), rk(70, 84, 104), .30)
		minder(g, Vector3(0, .72, -.22), Vector3(.56, .52, .13), rk(70, 84, 104), .30, Basis(Vector3.RIGHT, -.18))
		g.puruz = .3; g.metal = .9
		for x: float in [-.30, .30]:
			g.boru(Vector3(x, 0, .24), Vector3(x, .60, .24), .012, .012, 8, rk(200, 202, 206))
			g.boru(Vector3(x, 0, -.26), Vector3(x, .60, -.24), .012, .012, 8, rk(200, 202, 206))
			g.boru(Vector3(x, .60, .24), Vector3(x, .60, -.24), .014, .014, 8, rk(40, 40, 44))
		o.ekle(g, kon([-.62, .95][k], 0, -.72, [148, 212][k]))
	o.puruz = .6
	o.dondur([Vector2(.11, 0), Vector2(.15, .30), Vector2(.16, .32), Vector2(.13, .32)], 20, rk(180, 92, 54), Vector3(1.32, 0, -2.75))
	bitki(Vector3(1.32, .42, -2.75), .42, 26)
	bitki(Vector3(1.32, .62, -2.75), .34, 18)
	kisi("takim", -.95, -2.35, 22, .36, "tel", .4)
	cerceve(Vector3(-W * .5 + .02, 1.62, -.72), .84, .58, 119, rk(110, 76, 40), 90)
	cerceve(Vector3(-W * .5 + .02, 1.62, -1.62), .40, .50, 112, rk(110, 76, 40), 90)
	o.puruz = .4 # alcak dolap ve ustunde cicek
	o.kutu(Vector3(-1.40, .40, -1.50), Vector3(.36, .80, 1.10), al(rk(132, 92, 58), AHSAP))
	o.dondur([Vector2(.07, 0), Vector2(.10, .16), Vector2(.105, .17), Vector2(.09, .17)], 18, rk(236, 234, 228), Vector3(-1.40, .80, -1.25))
	bitki(Vector3(-1.40, 1.00, -1.25), .22, 22)


func s18() -> void: # kuyumcu
	oda(rk(96, 28, 38), rk(120, 96, 80, KARO), Color(.92, .86, .74))
	var al_ := rk(255, 196, 84)
	isik(Color(1, .90, .72), 4.6, [Vector2(-.8, -.9), Vector2(.8, -.9)], Vector2(.20, .20))
	for x: float in [-1.2, -.4, .4, 1.2]:
		spot(Vector3(x, H - .05, .1), Vector3(x, .9, -1.1), Color(1, .92, .78), 8.0, 34)
	var kad := rk(86, 14, 28)
	for k in 6: # basamakli kadife sergi: bilezikler
		var y := .34 + .29 * k
		var z := -.30 - .20 * k
		o.puruz = .95
		o.kutu(Vector3(0, y * .5, z), Vector3(W - .04, y, .22), al(kad, KUMAS))
		o.puruz = .22; o.metal = 1.0
		o.kutu(Vector3(0, y - .004, z + .112), Vector3(W - .04, .016, .006), al_)
		var tur := k % 3
		for i in 15 if tur != 1 else 9:
			var x := -1.47 + 2.94 * i / (14.0 if tur != 1 else 8.0)
			if tur != 1: # rulo uzerinde bilezik dizisi
				o.metal = 0; o.puruz = .95
				o.boru(Vector3(x - .094, y + .060, z + .02), Vector3(x + .094, y + .060, z + .02), .040, .040, 12, al(rk(60, 10, 22), KUMAS))
				o.metal = .72; o.puruz = .24
				for q in 9:
					o.simit(Vector3(x - .080 + q * .020, y + .060, z + .02), .047 + .003 * (q % 3), .0066 + .002 * (q % 2), al_.darkened(r.randf() * .14), Basis(Vector3.BACK, PI / 2), 28, 7)
			else: # boyunda kolye
				o.metal = 0; o.puruz = .95
				o.dondur([Vector2(.10, 0), Vector2(.11, .05), Vector2(.085, .13), Vector2(.045, .18), Vector2(.036, .24), Vector2(.030, .25)], 20, al(rk(70, 12, 26), KUMAS), Vector3(x, y, z), Vector3(1, 1, .6))
				o.metal = .72; o.puruz = .24
				for q in 3:
					o.simit(Vector3(x, y + .140 - q * .028, z + .036 + q * .004), .062 + q * .016, .0062, al_, Basis(Vector3.RIGHT, 1.12), 34, 7)
				o.kure(Vector3(x, y + .048, z + .092), Vector3(.022, .027, .008), 14, 9, al_)
		o.metal = 0
	o.puruz = .4


func alet(s: Ic, m: Vector3, tur: int) -> void: # duvarda asili el aleti
	s.metal = .85; s.puruz = .32
	match tur:
		0: # cekic
			s.kutu(m + Vector3(0, .13, 0), Vector3(.13, .035, .035), rk(150, 152, 158))
			s.metal = 0; s.boru(m + Vector3(0, -.16, 0), m + Vector3(0, .12, 0), .014, .011, 8, rk(200, 150, 80))
		1: # pense
			for x: float in [-1, 1]:
				s.metal = 0; s.boru(m + Vector3(x * .040, -.13, 0), m + Vector3(x * .008, .03, 0), .011, .010, 8, rk(200, 30, 30))
			s.metal = .85; s.kutu(m + Vector3(0, .07, 0), Vector3(.034, .09, .016), rk(120, 122, 128))
		2: # testere
			s.levha(m + Vector3(-.045, .16, 0), m + Vector3(.02, .16, 0), m + Vector3(.05, -.12, 0), m + Vector3(-.05, -.12, 0), rk(190, 192, 198))
			s.metal = 0; s.kutu(m + Vector3(0, -.15, 0), Vector3(.11, .07, .02), rk(220, 90, 20))
		3: # anahtar takimi
			for i in 4:
				s.boru(m + Vector3(-.06 + i * .04, -.10 + i * .015, 0), m + Vector3(-.06 + i * .04, .10 - i * .015, 0), .006, .006, 6, rk(176, 178, 184))
				s.simit(m + Vector3(-.06 + i * .04, .112 - i * .015, 0), .013, .005, rk(176, 178, 184), Basis(Vector3.RIGHT, PI / 2), 12, 6)
		4: # tornavida
			for i in 3:
				s.metal = .85; s.boru(m + Vector3(-.05 + i * .05, -.12, 0), m + Vector3(-.05 + i * .05, .02, 0), .004, .004, 6, rk(190, 192, 196))
				s.metal = 0; s.boru(m + Vector3(-.05 + i * .05, .02, 0), m + Vector3(-.05 + i * .05, .13, 0), .014, .012, 10, [rk(220, 180, 20), rk(200, 30, 30), rk(20, 80, 160)][i])
	s.metal = 0


func s19() -> void: # nalbur, yedek parca
	oda(rk(200, 198, 190), rk(136, 134, 130, KARO))
	isik(Color(1, .98, .92), 5.6, [Vector2(-.8, -.9), Vector2(.8, -.9), Vector2(0, -2.3)], Vector2(1.1, .07))
	var g := rk(120, 124, 132)
	raf(kon(-1.10, .10, -D + .42), 2.2, 2.05, .40, 6, func(s: Ic, x0: float, x1: float, y: float, hh: float, d: float) -> void:
		var x := (x0 + x1) * .5
		kutular(88, 99, .10, .20).call(s, x0, x - .02, y, hh, d)
		tenekeler(88, 99, .11, .16).call(s, x + .02, x1, y, hh, d), g, rk(96, 98, 104))
	var s := Ic.new() # sol duvar: alet panosu
	s.puruz = .7
	s.kutu(Vector3(1.2, 1.35, .01), Vector3(2.4, 1.5, .02), al(rk(196, 150, 96), AHSAP))
	for y in 4:
		for x in 11:
			alet(s, Vector3(.14 + x * .212, .82 + y * .36, .04), (x + y * 2) % 5)
	o.ekle(s, kon(-W * .5 + .01, 0, -.35, 90))
	raf(kon(W * .5 - .34, .10, -2.75, -90), 2.4, 2.05, .32, 5, tenekeler(88, 99, .13, .19), g, rk(96, 98, 104))
	raf(kon(W * .5 - .35, .10, -.30), .34, 2.05, .12, 6, kutular(88, 99, .08, .13, .9, 3), g, rk(96, 98, 104))
	for k in 3: # lastikler
		for q in 4:
			o.puruz = .85
			o.simit(Vector3(-1.12 + k * .62, .10 + q * .165, -.75 - (k % 2) * .12), .215, .085, rk(28, 28, 30), Basis.IDENTITY, 36, 12)
			o.puruz = .3; o.metal = .8
			if q == 3:
				o.simit(Vector3(-1.12 + k * .62, .10 + q * .165, -.75 - (k % 2) * .12), .140, .018, rk(186, 188, 194), Basis.IDENTITY, 30, 8)
			o.metal = 0
	for k in 3: # kovalar
		o.puruz = .4
		for q in 3:
			o.dondur([Vector2(.10, 0), Vector2(.135, .24), Vector2(.142, .25), Vector2(.130, .24), Vector2(.10, .02)], 20, [rk(30, 90, 170), rk(190, 34, 36), rk(236, 200, 40)][k], Vector3(.40 + k * .30, .0 + q * .055, -.30 - (k % 2) * .16))
	for k in 5: # supurge, kurek saplari
		o.puruz = .6
		o.boru(Vector3(1.0 + k * .09, .30, -1.35), Vector3(1.06 + k * .09, 1.55, -1.62), .012, .012, 8, al(rk(206, 164, 104), AHSAP))
		o.kutu(Vector3(.985 + k * .09, .20, -1.33), Vector3(.075, .26, .05), [rk(180, 40, 40), rk(40, 120, 70), rk(60, 60, 66), rk(40, 90, 160), rk(210, 170, 50)][k])
	for k in 3: # hortum kangallari
		o.puruz = .4
		for q in 5:
			o.simit(Vector3(-.30 + k * .55, 2.12, -1.60 + q * .022), .17 - (q % 2) * .02, .012, [rk(40, 130, 60), rk(220, 170, 30), rk(30, 80, 160)][k], Basis(Vector3.RIGHT, PI / 2), 34, 7)
		o.boru(Vector3(-.30 + k * .55, H, -1.55), Vector3(-.30 + k * .55, 2.28, -1.55), .004, .004, 5, rk(150, 150, 150))


## Insan: tur, yer, donus (0: cama bakar), renk tohumu, durus
	kisi("mont", .42, -1.75, 14, .58, "dur", .3)


func kisi(tur: String, x: float, z: float, d: float, tohum: float, klip := "dur", evre := .2) -> void:
	if not Insan.yukle():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = Insan.model(tur, 0); mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, deg_to_rad(d)).scaled(Vector3.ONE * float(Insan.boy.get(tur, 1.0))), Vector3(x, 0, z)))
	mm.set_instance_custom_data(0, Color(tohum, Insan.kl("yuru_e", evre), Insan.kl(klip, evre), 1.0))
	var q := MultiMeshInstance3D.new()
	q.multimesh = mm; q.material_override = Insan.malzeme(); q.custom_aabb = AABB(Vector3(x - 1, 0, z - 1), Vector3(2, 2.2, 2))
	sahne.add_child(q)


func ayna(m: Vector3, en: float, boy: float, d: float) -> void:
	var s := Ic.new()
	s.puruz = .4
	s.kutu(Vector3(0, 0, .012), Vector3(en + .06, boy + .06, .024), rk(40, 38, 38))
	s.puruz = .15
	s.levha(Vector3(-en * .5, boy * .5, .026), Vector3(en * .5, boy * .5, .026), Vector3(en * .5, -boy * .5, .026), Vector3(-en * .5, -boy * .5, .026), Color(1, 1, 1, .8))
	for x: float in [-1, 1]:
		s.kutu(Vector3(x * (en * .5 + .012), 0, .034), Vector3(.022, boy, .018), Color(1, .97, .92, ISIK))
	o.ekle(s, kon(m.x, m.y, m.z, d))


func berber_koltugu(x: float, z: float, d: float, renk: Color) -> void:
	var s := Ic.new()
	s.puruz = .22; s.metal = .9
	s.boru(Vector3.ZERO, Vector3(0, .035, 0), .30, .27, 30, rk(196, 198, 202))
	s.boru(Vector3(0, .03, 0), Vector3(0, .42, 0), .055, .055, 16, rk(190, 192, 196))
	s.kutu(Vector3(0, .17, .46), Vector3(.40, .025, .16), rk(190, 192, 196), Basis(Vector3.RIGHT, -.35))
	for a: float in [-1, 1]:
		s.boru(Vector3(a * .14, .40, .20), Vector3(a * .14, .18, .44), .016, .016, 8, rk(190, 192, 196))
		s.boru(Vector3(a * .31, .48, -.12), Vector3(a * .31, .70, -.12), .018, .018, 8, rk(190, 192, 196))
		s.boru(Vector3(a * .31, .48, .16), Vector3(a * .31, .70, .16), .018, .018, 8, rk(190, 192, 196))
	s.metal = 0
	minder(s, Vector3(0, .50, .02), Vector3(.56, .17, .56), renk, .28)
	minder(s, Vector3(0, .86, -.26), Vector3(.52, .66, .15), renk, .26, Basis(Vector3.RIGHT, -.16))
	minder(s, Vector3(0, 1.30, -.33), Vector3(.28, .17, .11), renk, .32, Basis(Vector3.RIGHT, -.10))
	for a: float in [-1, 1]:
		minder(s, Vector3(a * .31, .72, .02), Vector3(.085, .06, .42), renk.darkened(.2), .3)
	o.ekle(s, kon(x, 0, z, d))


func s20() -> void: # berber, kuafor
	oda(rk(214, 218, 222), rk(60, 60, 64, KARO), Color(.95, .95, .94))
	isik(Color(1, .98, .95), 6.0, [Vector2(-.75, -.7), Vector2(.75, -.7), Vector2(-.75, -2.2), Vector2(.75, -2.2)], Vector2(.16, .62))
	o.puruz = .2
	for i in 8: # damali zemin
		for j in 8:
			if (i + j) % 2 == 0:
				o.levha(Vector3(-1.6 + i * .4, .003, -.4 - j * .4), Vector3(-1.2 + i * .4, .003, -.4 - j * .4), Vector3(-1.2 + i * .4, .003, -j * .4), Vector3(-1.6 + i * .4, .003, -j * .4), rk(232, 230, 224))
	var t := al(rk(116, 78, 48), AHSAP)
	o.puruz = .35 # sol duvar boyunca tezgah, aynalar
	o.kutu(Vector3(-1.42, .84, -1.65), Vector3(.36, .045, 2.7), rk(236, 234, 230))
	o.kutu(Vector3(-1.45, .42, -1.65), Vector3(.28, .80, 2.66), t)
	for k in 3:
		ayna(Vector3(-1.585, 1.52, -.78 - k * .88), .62, .98, 90)
		for i in 6:
			var b := r.randf_range(.12, .22)
			sise(o, Vector3(-1.50 + (i % 2) * .09, .863, -.50 - k * .88 - i * .075), .026, b, [rk(40, 90, 170), rk(236, 236, 230), rk(30, 30, 34), rk(200, 160, 60), rk(60, 150, 110)][r.randi() % 5], -1, rk(20, 20, 22), rk(240, 240, 240))
	berber_koltugu(-.62, -.92, -72, rk(120, 20, 26))
	berber_koltugu(-.62, -2.05, -78, rk(120, 20, 26))
	raf(kon(-.55, 1.30, -D + .24), 1.15, .92, .22, 3, siseler([rk(236, 236, 232), rk(30, 30, 36), rk(180, 60, 90), rk(60, 110, 160), rk(206, 170, 90)], .066), rk(238, 236, 232), rk(220, 218, 214))
	cerceve(Vector3(1.05, 1.62, -D + .02), .54, .66, 208, rk(30, 30, 32))
	o.puruz = .15 # sac yikama teknesi
	minder(o, Vector3(.02, .86, -2.92), Vector3(.52, .20, .46), rk(244, 244, 244), .25)
	o.kutu(Vector3(.02, .38, -2.98), Vector3(.40, .76, .34), rk(60, 60, 64))
	for k in 3:
		cerceve(Vector3(W * .5 - .02, 1.66, -.62 - k * .78), .50, .62, [210, 211, 209][k], rk(24, 24, 26), -90)
	for k in 3: # bekleme koltuklari
		var g := Ic.new()
		minder(g, Vector3(0, .42, 0), Vector3(.54, .16, .52), rk(40, 42, 48), .28)
		minder(g, Vector3(0, .72, -.22), Vector3(.54, .50, .13), rk(40, 42, 48), .30, Basis(Vector3.RIGHT, -.16))
		g.puruz = .25; g.metal = .9
		for x: float in [-.22, .22]:
			g.boru(Vector3(x, 0, .20), Vector3(x, .36, .18), .013, .013, 8, rk(200, 202, 206))
			g.boru(Vector3(x, 0, -.22), Vector3(x, .36, -.20), .013, .013, 8, rk(200, 202, 206))
		o.ekle(g, kon(1.27, 0, -.75 - k * .64, -90))
	kisi("gomlek", -.10, -1.42, -110, .37, "dur", .4)
	kisi("genc", .72, -2.55, 20, .71, "tel", .3)


func ayicik(s: Ic, m: Vector3, k: float, renk: Color) -> void:
	s.puruz = .95
	var c := al(renk, KUMAS)
	s.kure(m + Vector3(0, .10, 0) * k, Vector3(.085, .10, .075) * k, 14, 10, c)
	s.kure(m + Vector3(0, .245, .01) * k, Vector3(.072, .068, .066) * k, 14, 10, c)
	s.kure(m + Vector3(0, .232, .066) * k, Vector3(.032, .026, .024) * k, 10, 6, c.lightened(.35))
	for a: float in [-1, 1]:
		s.kure(m + Vector3(a * .056, .305, .0) * k, Vector3(.026, .026, .016) * k, 10, 6, c)
		s.kure(m + Vector3(a * .092, .13, .03) * k, Vector3(.030, .058, .032) * k, 10, 6, c, Basis(Vector3.BACK, a * .5))
		s.kure(m + Vector3(a * .055, .03, .075) * k, Vector3(.036, .034, .062) * k, 10, 6, c)
		s.kure(m + Vector3(a * .024, .258, .070) * k, Vector3.ONE * .008 * k, 8, 5, rk(16, 14, 14))


func s21() -> void: # kirtasiye, oyuncak
	oda(rk(236, 230, 214), rk(180, 172, 158, KARO))
	isik(Color(1, .98, .94), 6.0, [Vector2(-.75, -.7), Vector2(.75, -.7), Vector2(-.75, -2.2), Vector2(.75, -2.2)])
	var t := al(rk(206, 172, 126), AHSAP)
	raf(kon(-1.05, .08, -D + .32), 2.1, 2.10, .30, 6, func(s: Ic, x0: float, x1: float, y: float, hh: float, _d: float) -> void:
		var x := x0
		while x < x1 - .05: # sirti donuk kitaplar, arada kapagi gorunenler
			if r.randf() < .16 and x < x1 - .2:
				var k := r.randi_range(136, 167)
				s.paket(Vector3(x + .085, y, -.10), Vector3(.16, hh * .82, .02), k, yan(k), Basis(Vector3.RIGHT, -.14))
				x += .18
			else:
				var g := r.randf_range(.018, .042)
				var b := hh * r.randf_range(.62, .92)
				s.kutu(Vector3(x + g * .5, y + b * .5, -.11), Vector3(g * .96, b, .16), yan(r.randi_range(136, 167)))
				s.kutu(Vector3(x + g * .5, y + b * .74, -.029), Vector3(g * .7, b * .10, .002), rk(240, 226, 180))
				x += g, t, t.darkened(.35))
	raf(kon(-W * .5 + .34, .08, -.42, 90), 2.5, 2.05, .32, 5, kutular(212, 223, .10, .18, .8, 4), t, t.darkened(.35))
	raf(kon(W * .5 - .36, .08, -2.92, -90), 2.5, 2.05, .34, 5, kutular(168, 183, .16, .26, .92, 3), rk(240, 240, 240), rk(210, 214, 220))
	o.puruz = .4 # on masa: kitap yiginlari, dunya kuresi, kalemlik, ayiciklar
	o.kutu(Vector3(-.12, .60, -.62), Vector3(1.9, .04, .62), t)
	o.kutu(Vector3(-.12, .29, -.62), Vector3(1.84, .58, .56), rk(40, 110, 160))
	for i in 6:
		var y := .622
		for q in r.randi_range(3, 7):
			var k := r.randi_range(136, 167)
			o.kutu(Vector3(-.90 + i * .22, y + .013, -.72), Vector3(.17, .024, .23), yan(k), Basis(Vector3.UP, r.randf_range(-.15, .15)))
			y += .026
		var k2 := r.randi_range(136, 167)
		o.paket(Vector3(-.90 + i * .22, .622, -.46), Vector3(.15, .20, .016), k2, yan(k2), Basis(Vector3.RIGHT, -.25))
	o.metal = .7; o.puruz = .3
	o.boru(Vector3(.56, .622, -.62), Vector3(.56, .64, -.62), .09, .08, 18, rk(170, 140, 70)); o.simit(Vector3(.56, .80, -.62), .145, .006, rk(170, 140, 70), Basis(Vector3.RIGHT, PI / 2), 30, 6)
	o.metal = 0; o.puruz = .25
	o.kure(Vector3(.56, .80, -.62), Vector3.ONE * .13, 26, 18, rk(40, 110, 180))
	for q in 9:
		var d := Vector3(r.randf_range(-1, 1), r.randf_range(-.8, .8), r.randf_range(-.2, 1)).normalized()
		o.kure(Vector3(.56, .80, -.62) + d * .112, Vector3(.045, .040, .028), 10, 6, [rk(110, 150, 70), rk(200, 170, 90), rk(150, 130, 70)][q % 3], Basis.looking_at(d, Vector3.UP))
	for k in 3:
		var p := Vector3(-.98 + k * .13, .622, -.96)
		o.boru(p, p + Vector3.UP * .11, .038, .042, 14, [rk(200, 50, 50), rk(40, 90, 170), rk(60, 60, 64)][k])
		for q in 9:
			var a := TAU * q / 9.0
			o.boru(p + Vector3(cos(a) * .02, .03, sin(a) * .02), p + Vector3(cos(a) * .040, .20 + r.randf() * .03, sin(a) * .040), .004, .004, 6, Color.from_hsv(q / 9.0, .8, .85))
	ayicik(o, Vector3(.98, .0, -.40), 1.9, rk(176, 122, 70)); ayicik(o, Vector3(1.22, 0, -.62), 1.5, rk(236, 206, 214))
	ayicik(o, Vector3(-1.32, 0, -.22), 1.4, rk(150, 160, 176))
	for k in 9: # tavandan sarkan file icinde toplar
		var p := Vector3(-.85 + (k % 5) * .42, 2.20 - (k / 5) * .18, -1.35 - (k / 5) * .30)
		o.puruz = .3
		o.boru(p, Vector3(p.x, H, p.z), .002, .002, 4, rk(230, 230, 230))
		o.kure(p, Vector3.ONE * .105, 20, 14, [rk(230, 40, 50), rk(250, 200, 30), rk(40, 120, 210), rk(250, 250, 250), rk(60, 170, 80)][k % 5])
		o.simit(p, .102, .006, rk(250, 250, 250), Basis.from_euler(Vector3(r.randf() * 3, r.randf() * 3, 0)), 26, 5)
	kisi("oglan", .42, -1.60, 160, .23, "bak", .1)
	kisi("bluz", -.35, -1.95, 25, .55, "dur", .6)


func gozluk(s: Ic, m: Vector3, renk: Color, koyu: Color) -> void:
	s.puruz = .25
	for a: float in [-1, 1]:
		s.simit(m + Vector3(a * .033, 0, 0), .025, .0035, renk, Basis(Vector3.RIGHT, PI / 2), 18, 5)
		s.puruz = .08
		s.kure(m + Vector3(a * .033, 0, 0), Vector3(.024, .024, .004), 14, 6, koyu)
		s.puruz = .25
		s.boru(m + Vector3(a * .058, .008, 0), m + Vector3(a * .062, .008, -.11), .003, .003, 5, renk)
	s.boru(m + Vector3(-.010, .006, 0), m + Vector3(.010, .006, 0), .003, .003, 5, renk)


func s22() -> void: # kozmetik, optik
	oda(rk(246, 236, 238), rk(226, 218, 214, KARO), Color(.98, .97, .97))
	isik(Color(1, .97, .95), 5.4, [Vector2(-.75, -.8), Vector2(.75, -.8), Vector2(0, -2.2)], Vector2(.40, .40))
	var b := rk(250, 246, 246)
	raf(kon(-1.15, .30, -D + .30), 2.3, 1.75, .28, 6, func(s: Ic, x0: float, x1: float, y: float, hh: float, d: float) -> void:
		s.kutu(Vector3((x0 + x1) * .5, y + hh + .010, -.04), Vector3(x1 - x0, .008, .02), Color(1, .95, .92, ISIK))
		var x := x0
		while x < x1 - .2:
			var e := minf(x + r.randf_range(.3, .6), x1)
			(kutular(184, 199, .06, .11, .72, 4) if r.randf() < .5 else siseler([rk(236, 190, 200), rk(230, 200, 140), rk(250, 250, 250), rk(60, 40, 70), rk(170, 210, 220)], .055)).call(s, x, e, y, hh * .82, d)
			x = e, b, rk(244, 222, 228), .024)
	o.puruz = .6
	o.kutu(Vector3(0, 2.26, -D + .28), Vector3(2.6, .22, .08), rk(190, 60, 110))
	var s := Ic.new() # sol duvarda gozluk panosu
	s.puruz = .5
	s.kutu(Vector3(1.25, 1.40, .012), Vector3(2.5, 1.35, .024), rk(252, 252, 252))
	for y in 6:
		s.puruz = .3
		s.kutu(Vector3(1.25, .86 + y * .21, .05), Vector3(2.44, .008, .07), rk(220, 230, 236))
		for x in 13:
			gozluk(s, Vector3(.10 + x * .19, .90 + y * .21, .085), [rk(20, 20, 24), rk(150, 90, 40), rk(200, 170, 90), rk(170, 30, 50), rk(40, 70, 130)][r.randi() % 5], [rk(30, 34, 40), rk(70, 50, 40), rk(190, 210, 220)][r.randi() % 3])
	o.ekle(s, kon(-W * .5 + .01, 0, -.30, 90))
	raf(kon(W * .5 - .30, .30, -2.85, -90), 2.45, 1.75, .28, 5, siseler([rk(236, 190, 200), rk(230, 200, 140), rk(250, 250, 250), rk(170, 210, 220), rk(120, 60, 110)], .058), b, rk(244, 222, 228), .024)
	for k in 2: # yuvarlak sergi masalari
		var p := Vector3([-.52, .55][k], 0, [-.68, -.85][k])
		o.puruz = .25
		o.boru(p, p + Vector3.UP * .74, .24, .24, 36, rk(240, 232, 232)); o.boru(p + Vector3.UP * .74, p + Vector3.UP * .78, .32, .32, 40, rk(252, 250, 250))
		o.boru(p + Vector3.UP * .78, p + Vector3.UP * .86, .20, .20, 36, rk(196, 70, 118)); o.boru(p + Vector3.UP * .86, p + Vector3.UP * .94, .11, .11, 30, rk(252, 250, 250))
		for kat in 3:
			var n: int = [14, 9, 3][kat]
			for q in n:
				var a := TAU * q / n
				var yr: float = [.265, .155, .055][kat]
				var c: Color = [rk(236, 180, 196), rk(236, 206, 140), rk(250, 250, 250), rk(90, 50, 100)][(q + kat) % 4]
				sise(o, p + Vector3(cos(a) * yr, [.78, .86, .94][kat], sin(a) * yr), .021, .11 + .05 * r.randf(), c, -1, rk(214, 180, 100))
	kisi("tunik", .10, -1.75, -8, .42, "dur", .3)


func s23() -> void: # beyaz esya, elektrik, bilgisayar
	oda(rk(222, 226, 230), rk(188, 190, 194, KARO), Color(.96, .97, .98))
	isik(Color(.98, .99, 1), 6.0, [Vector2(-.75, -.7), Vector2(.75, -.7), Vector2(-.75, -2.2), Vector2(.75, -2.2)], Vector2(1.0, .07))
	for k in 3: # duvarda televizyonlar
		var m := Vector3(-1.0 + k * .98, 1.78, -D + .06)
		o.puruz = .2
		o.kutu(m, Vector3(.92, .54, .04), rk(14, 14, 16))
		o.dol()
		o.resim(m + Vector3(-.445, .255, .022), m + Vector3(.445, .255, .022), m + Vector3(.445, -.245, .022), m + Vector3(-.445, -.245, .022), 200 + k * 2, Rect2(0, .15, 1, .6))
		var i0 := o.c.size() - 4
		for q in 4:
			o.c[i0 + q].a = .2 # isikli ekran
	raf(kon(-1.45, .06, -D + .44), 2.9, 1.28, .42, 2, func(s: Ic, x0: float, x1: float, y: float, hh: float, _d: float) -> void:
		for i in 5:
			var x := x0 + .28 + i * (x1 - x0 - .4) / 4.0
			if y > .5: # dizustu bilgisayarlar
				s.puruz = .35; s.metal = .5
				s.kutu(Vector3(x, y + .010, -.18), Vector3(.34, .018, .24), rk(150, 152, 158))
				var ba := Basis(Vector3.RIGHT, -.28)
				s.kutu(Vector3(x, y + .13, -.33), Vector3(.34, .23, .010), rk(60, 62, 66), ba)
				s.metal = 0
				s.dol()
				var c := Vector3(x, y + .13, -.33)
				s.resim(c + ba * Vector3(-.16, .105, .006), c + ba * Vector3(.16, .105, .006), c + ba * Vector3(.16, -.105, .006), c + ba * Vector3(-.16, -.105, .006), 201 + i % 7, Rect2(0, .1, 1, .7))
			else: # mikrodalga ve firinlar
				var c: Color = [rk(236, 236, 238), rk(36, 36, 40), rk(170, 172, 176)][i % 3]
				s.puruz = .3
				s.kutu(Vector3(x, y + hh * .36, -.21), Vector3(.48, hh * .70, .38), c)
				s.puruz = .06
				s.kutu(Vector3(x - .06, y + hh * .36, -.018), Vector3(.30, hh * .50, .008), rk(16, 18, 22))
				s.puruz = .4
				s.kutu(Vector3(x + .175, y + hh * .50, -.018), Vector3(.07, hh * .10, .006), rk(60, 200, 150, ISIK))
				for q in 2:
					s.boru(Vector3(x + .175, y + hh * (.16 + .16 * q), -.02), Vector3(x + .175, y + hh * (.16 + .16 * q), .0), .022, .020, 14, rk(190, 192, 196)), rk(240, 240, 242), rk(200, 204, 210))
	for k in 3: # solda camasir makineleri
		var s := Ic.new()
		var c: Color = [rk(246, 247, 248), rk(120, 122, 128), rk(246, 247, 248)][k]
		s.puruz = .3
		s.kutu(Vector3(0, .43, -.29), Vector3(.60, .84, .56), c)
		s.kutu(Vector3(0, .775, -.006), Vector3(.60, .13, .012), c.darkened(.08))
		s.puruz = .25; s.metal = .6
		s.simit(Vector3(0, .40, .0), .185, .030, rk(206, 208, 212), Basis(Vector3.RIGHT, PI / 2), 40, 10)
		s.metal = 0; s.puruz = .05
		s.kure(Vector3(0, .40, -.02), Vector3(.165, .165, .05), 26, 12, rk(26, 30, 38))
		s.puruz = .3
		s.boru(Vector3(.0, .775, .0), Vector3(.0, .775, .030), .036, .032, 18, rk(214, 216, 220))
		s.kutu(Vector3(.17, .775, .004), Vector3(.12, .045, .006), rk(40, 160, 220, ISIK))
		s.kutu(Vector3(-.19, .775, .004), Vector3(.16, .07, .006), c.darkened(.18))
		s.paket(Vector3(.19, .86, -.04), Vector3(.13, .13, .008), 224 + k, Color.WHITE)
		o.ekle(s, kon(-W * .5 + .60, .02, -.72 - k * .66, 90))
	for k in 2: # sagda buzdolaplari
		var s := Ic.new()
		var c: Color = [rk(176, 180, 186), rk(248, 249, 250)][k]
		s.puruz = .3; s.metal = .5 if k == 0 else 0.0
		s.kutu(Vector3(0, .94, -.33), Vector3(.72, 1.84, .60), c.darkened(.06))
		for q in 2:
			s.kutu(Vector3(0, [.62, 1.50][q], -.015), Vector3(.71, [1.12, .60][q], .05), c)
		s.metal = .8
		s.boru(Vector3(-.29, .78, .035), Vector3(-.29, 1.12, .035), .012, .012, 10, rk(200, 202, 206)); s.boru(Vector3(-.29, 1.28, .035), Vector3(-.29, 1.58, .035), .012, .012, 10, rk(200, 202, 206))
		s.metal = 0
		s.kutu(Vector3(.16, 1.60, .012), Vector3(.16, .07, .004), rk(60, 190, 240, ISIK))
		s.paket(Vector3(.20, 1.28, .012), Vector3(.17, .17, .006), 225 + k, Color.WHITE)
		o.ekle(s, kon(W * .5 - .66, .02, -.86 - k * .80, -90))
	for k in 3: # yerde supurgeler ve kutular
		var p := Vector3(-.50 + k * .46, 0, -.62 - (k % 2) * .16)
		o.puruz = .25
		o.kure(p + Vector3(0, .15, 0), Vector3(.13, .13, .19), 20, 12, [rk(190, 30, 36), rk(30, 70, 150), rk(40, 40, 44)][k])
		for a: float in [-1, 1]:
			o.simit(p + Vector3(a * .12, .09, -.05), .06, .025, rk(24, 24, 26), Basis(Vector3.BACK, PI / 2), 20, 8)
		o.boru(p + Vector3(0, .20, .12), p + Vector3(.16, .62, .16), .018, .018, 10, rk(40, 40, 42)); o.boru(p + Vector3(.16, .62, .16), p + Vector3(.18, 1.05, -.06), .014, .014, 10, rk(190, 192, 196))
	kisi("takim", .30, -1.75, 12, .31, "dur", .3)


func tabak(s: Ic, m: Vector3, yr: float, renk: Color, serit: Color, ba: Basis) -> void:
	s.puruz = .12
	s.dondur([Vector2(0, .004), Vector2(.55, .004), Vector2(.66, .010), Vector2(1.0, .045), Vector2(1.0, .052), Vector2(.64, .018), Vector2(0, .012)], 30, renk, m, Vector3(yr, .8, yr), ba)
	s.simit(m + ba * Vector3(0, .034, 0), yr * .86, .0035, serit, ba, 30, 5)
	s.simit(m + ba * Vector3(0, .014, 0), yr * .50, .003, serit, ba, 26, 5)


func s24() -> void: # zuccaciye, ceyiz
	oda(rk(232, 224, 210), al(rk(160, 122, 84), AHSAP))
	isik(Color(1, .95, .87), 5.4, [Vector2(-.75, -.8), Vector2(.75, -.8), Vector2(0, -2.2)], Vector2(.26, .26))
	var b := rk(246, 243, 238)
	var ren := [rk(40, 80, 160), rk(190, 150, 60), rk(170, 40, 50), rk(50, 120, 90)]
	raf(kon(-1.2, .10, -D + .34), 2.4, 2.05, .32, 5, func(s: Ic, x0: float, x1: float, y: float, hh: float, _d: float) -> void:
		s.kutu(Vector3((x0 + x1) * .5, y + hh + .012, -.05), Vector3(x1 - x0, .008, .02), Color(1, .93, .82, ISIK))
		var x := x0
		while x < x1 - .24:
			var e: Color = ren[r.randi() % 4]
			if r.randf() < .5: # dik duran tabaklar
				for i in 2:
					if x < x1 - .22:
						tabak(s, Vector3(x + .12, y + .128, -.16), .118, rk(250, 249, 246), e, Basis(Vector3.RIGHT, 1.30)); x += .245
			else: # fincan, demlik, kase
				s.puruz = .12
				s.dondur([Vector2(.04, 0), Vector2(.075, .03), Vector2(.085, .07), Vector2(.070, .12), Vector2(.030, .15), Vector2(.032, .16), Vector2(.012, .185), Vector2(0, .19)], 22, rk(248, 247, 244), Vector3(x + .10, y, -.17))
				s.simit(Vector3(x + .10, y + .072, -.17), .0855, .004, e, Basis.IDENTITY, 26, 5)
				s.boru(Vector3(x + .16, y + .05, -.16), Vector3(x + .235, y + .12, -.15), .013, .008, 9, rk(248, 247, 244))
				x += .26
				for i in 3:
					if x < x1 - .1:
						s.puruz = .12
						s.dondur([Vector2(.018, 0), Vector2(.030, .012), Vector2(.036, .05), Vector2(.032, .05), Vector2(.02, .015)], 16, rk(250, 249, 246), Vector3(x + .045, y, -.12 - .06 * (i % 2))); s.simit(Vector3(x + .045, y + .040, -.12 - .06 * (i % 2)), .0345, .002, e, Basis.IDENTITY, 18, 4)
						x += .092, b, rk(228, 220, 206))
	var s := Ic.new() # sol duvarda asili tava ve tencereler
	s.puruz = .5
	for y in 3:
		s.metal = .8; s.puruz = .3
		s.boru(Vector3(.05, 1.02 + y * .52, .06), Vector3(2.45, 1.02 + y * .52, .06), .010, .010, 8, rk(190, 192, 196))
		for x in 9:
			var c: Color = [rk(40, 40, 44), rk(170, 40, 40), rk(196, 120, 70), rk(186, 188, 194)][(x + y) % 4]
			s.metal = .7 if (x + y) % 4 > 1 else 0.0; s.puruz = .28
			var yr := .115 - .010 * (x % 3)
			s.dondur([Vector2(0, 0), Vector2(yr * .86, 0), Vector2(yr, .045), Vector2(yr * 1.02, .047), Vector2(yr * .84, .008), Vector2(0, .006)], 24, c, Vector3(.18 + x * .26, .80 + y * .52, .07), Vector3.ONE, Basis(Vector3.RIGHT, 1.50))
			s.metal = 0
			s.boru(Vector3(.18 + x * .26, .80 + y * .52 + yr, .08), Vector3(.18 + x * .26, 1.02 + y * .52, .07), .010, .008, 8, rk(30, 30, 32))
	o.ekle(s, kon(-W * .5 + .01, 0, -.35, 90))
	raf(kon(W * .5 - .40, .10, -2.85, -90), 2.4, 2.05, .38, 5, func(q: Ic, x0: float, x1: float, y: float, _hh: float, _d: float) -> void:
		var x := x0
		while x < x1 - .30: # katli havlu, nevresim
			var c := Color.from_hsv(r.randf(), r.randf_range(.12, .55), r.randf_range(.65, .97))
			for k in r.randi_range(3, 5):
				minder(q, Vector3(x + .16, y + .035 + k * .062, -.19), Vector3(.30, .068, .30), c if k % 2 == 0 else c.lightened(.3), .22)
			x += .33, b, rk(228, 220, 206))
	o.puruz = .5 # on masa: yemek takimi
	o.kutu(Vector3(0, .70, -.80), Vector3(1.7, .04, .80), al(rk(120, 78, 46), AHSAP))
	for x: float in [-.78, .78]:
		for z: float in [-1.12, -.48]:
			o.boru(Vector3(x, 0, z), Vector3(x, .69, z), .022, .034, 10, rk(90, 56, 32))
	o.puruz = .9
	o.kutu(Vector3(0, .724, -.80), Vector3(1.74, .008, .46), al(rk(170, 40, 50), KUMAS))
	for i in 4:
		for j in 2:
			var p := Vector3(-.62 + i * .41, .73, -.60 - j * .38)
			tabak(o, p, .135, rk(250, 249, 246), ren[1], Basis.IDENTITY); tabak(o, p + Vector3.UP * .020, .095, rk(250, 249, 246), ren[1], Basis.IDENTITY)
			o.puruz = .06
			o.dondur([Vector2(.028, 0), Vector2(.030, .004), Vector2(.004, .010), Vector2(.004, .07), Vector2(.026, .095), Vector2(.034, .14), Vector2(.029, .175)], 18, rk(206, 222, 230), p + Vector3(.155, 0, .02))
	o.puruz = .12
	o.dondur([Vector2(.05, 0), Vector2(.10, .06), Vector2(.12, .14), Vector2(.07, .24), Vector2(.045, .30), Vector2(.07, .34)], 26, ren[0], Vector3(0, .73, -.80))
	bitki(Vector3(0, 1.07, -.80), .15, 18)
	kisi("pardosu", .62, -1.80, 200, .66, "bak", .5)
	kisi("kot", -.62, -2.25, 15, .27, "dur", .2)



func sarkit(p: Vector2, boy: float, renk: Color) -> void: # tavandan sarkan lamba
	o.puruz = .4
	o.boru(Vector3(p.x, H, p.y), Vector3(p.x, H - boy, p.y), .004, .004, 6, rk(20, 20, 22))
	o.dondur([Vector2(.135, -.12), Vector2(.12, -.05), Vector2(.05, .01), Vector2(.02, .05)], 22, renk, Vector3(p.x, H - boy, p.y))
	o.kure(Vector3(p.x, H - boy - .09, p.y), Vector3.ONE * .045, 12, 8, Color(1, .90, .72, ISIK))


func yuvarlak_masa(x: float, z: float, yr: float, ust: Color, boy := .74) -> void: # tek ayakli masa, ustunde fincanlar
	o.puruz = .32
	o.boru(Vector3(x, boy - .03, z), Vector3(x, boy, z), yr, yr, 30, ust)
	o.metal = .6
	o.boru(Vector3(x, .02, z), Vector3(x, boy - .03, z), .028, .028, 12, rk(26, 27, 30))
	o.boru(Vector3(x, 0, z), Vector3(x, .025, z), .21, .20, 24, rk(26, 27, 30))
	o.metal = 0
	for k in 2:
		var p := Vector3(x + [-.13, .14][k], boy, z + [.08, -.06][k])
		o.puruz = .2
		o.boru(p, p + Vector3.UP * .010, .055, .075, 20, rk(244, 242, 236))
		o.dondur([Vector2(.022, .010), Vector2(.036, .03), Vector2(.040, .07), Vector2(.036, .07), Vector2(.030, .055), Vector2(0, .055)], 16, rk(244, 242, 236), p)
		o.kure(p + Vector3.UP * .058, Vector3(.031, .003, .031), 12, 4, rk(92, 54, 28))
	o.puruz = .9
	o.kutu(Vector3(x, boy + .035, z - .13), Vector3(.10, .07, .05), rk(250, 250, 248))


func bar_tabure(x: float, z: float, renk: Color) -> void:
	o.metal = .7; o.puruz = .35
	o.boru(Vector3(x, 0, z), Vector3(x, .02, z), .19, .18, 22, rk(40, 41, 44))
	o.boru(Vector3(x, .02, z), Vector3(x, .70, z), .022, .022, 10, rk(190, 192, 196))
	o.simit(Vector3(x, .26, z), .13, .010, rk(190, 192, 196))
	o.metal = 0; o.puruz = .6
	o.boru(Vector3(x, .70, z), Vector3(x, .765, z), .165, .175, 24, renk)


func espresso(m: Vector3, d := 0.0) -> void:
	var s := Ic.new()
	s.metal = .9; s.puruz = .24
	s.kutu(Vector3(0, .06, 0), Vector3(.72, .10, .48), rk(196, 198, 202))
	s.kutu(Vector3(0, .34, -.05), Vector3(.72, .22, .38), rk(206, 208, 212))
	s.kutu(Vector3(0, .20, -.17), Vector3(.72, .12, .12), rk(120, 122, 126))
	s.kutu(Vector3(0, .47, -.05), Vector3(.76, .025, .42), rk(170, 172, 176))
	for x: float in [-.20, .20]:
		s.boru(Vector3(x, .22, .12), Vector3(x, .27, .12), .040, .040, 14, rk(150, 152, 156))
		s.metal = 0
		s.boru(Vector3(x, .22, .14), Vector3(x, .205, .30), .013, .016, 8, rk(20, 20, 20))
		s.metal = .9
	s.metal = 0; s.puruz = .3
	s.kutu(Vector3(0, .36, .145), Vector3(.60, .06, .008), rk(24, 26, 30))
	for k in 5:
		s.kure(Vector3(-.24 + k * .12, .36, .152), Vector3(.012, .012, .006), 8, 6, Color(.4, 1, .6, ISIK) if k % 2 else Color(1, .5, .3, ISIK))
	for k in 12: # ustunde fincanlar
		s.dondur([Vector2(.020, 0), Vector2(.034, .025), Vector2(.038, .055), Vector2(.034, .055), Vector2(0, .050)], 12, rk(246, 244, 240), Vector3(-.30 + (k % 6) * .12, .483, -.14 + (k / 6) * .13))
	o.ekle(s, kon(m.x, m.y, m.z, d))


func tugla_duvar(x0: float, x1: float, y0: float, y1: float, z: float, renk: Color) -> void:
	o.puruz = .75
	var j := 0
	var y := y0
	while y < y1:
		var x := x0 - (.11 if j % 2 else 0.0)
		while x < x1:
			var a := maxf(x, x0)
			var b := minf(x + .212, x1)
			if b - a > .02:
				o.kutu(Vector3((a + b) * .5, y + .032, z + .006), Vector3(b - a, .064, .012), renk.darkened(r.randf() * .10))
			x += .22
		y += .072
		j += 1


func s25() -> void: # kafe
	oda(rk(58, 84, 74), al(rk(168, 128, 88), AHSAP), Color(.30, .30, .31))
	isik(Color(1, .87, .68), 5.6, [Vector2(-.95, -.75), Vector2(.75, -.85), Vector2(-.55, -2.35), Vector2(.65, -2.35)], Vector2(0, 0))
	for p: Vector2 in [Vector2(-.95, -.75), Vector2(.75, -.85), Vector2(-.55, -2.05), Vector2(.05, -2.05), Vector2(.65, -2.05)]:
		sarkit(p, .36 if p.y > -1.5 else .50, rk(24, 25, 27))
	tugla_duvar(-1.6, 1.6, .95, 2.56, -D, rk(236, 232, 224))
	cerceve(Vector3(-.62, 2.02, -D + .05), 1.10, .55, 300, rk(22, 22, 22), 0.0, Rect2(0, 0, 1, 1), .97)
	cerceve(Vector3(.62, 2.02, -D + .05), 1.10, .55, 301, rk(22, 22, 22), 0.0, Rect2(0, 0, 1, 1), .97)
	var t := al(rk(150, 104, 64), AHSAP)
	o.puruz = .5 # arka tezgah ve bardak rafi
	o.kutu(Vector3(0, .46, -D + .25), Vector3(3.1, .92, .46), t.darkened(.25))
	o.kutu(Vector3(0, .935, -D + .25), Vector3(3.12, .03, .50), rk(226, 224, 218))
	espresso(Vector3(-.72, .95, -D + .27))
	o.kutu(Vector3(.10, 1.18, -D + .24), Vector3(.20, .46, .28), rk(28, 28, 30)) # ogutucu
	o.dondur([Vector2(.05, 0), Vector2(.10, .20), Vector2(.10, .22), Vector2(0, .22)], 18, rk(120, 80, 50), Vector3(.10, 1.41, -D + .24))
	for k in 7: # surup siseleri
		sise(o, Vector3(.38 + k * .095, .95, -D + .22), .034, .29, [rk(150, 70, 20), rk(210, 170, 80), rk(120, 30, 30), rk(80, 120, 50), rk(230, 190, 150), rk(90, 50, 30), rk(200, 60, 80)][k], -1, rk(30, 30, 30), rk(240, 236, 226))
	raf(kon(-1.55, 1.36, -D + .20), 3.1, .30, .18, 1, tenekeler(6, 6, .09, .12), t, rk(236, 232, 224))
	o.puruz = .4 # on tezgah: ahsap lata yuz, mermer ust
	for k in 26:
		o.kutu(Vector3(-1.02 + k * .092, .50, -D + 1.42), Vector3(.074, .98, .03), t.lightened(.06 * float(k % 3)))
	o.kutu(Vector3(.12, .50, -D + 1.16), Vector3(2.40, 1.0, .48), t.darkened(.35))
	o.puruz = .2
	o.kutu(Vector3(.12, 1.02, -D + 1.18), Vector3(2.48, .04, .60), rk(238, 236, 230))
	tezgah(.02, 1.22, -D + 1.44, -D + .96, 1.04, 1.40, rk(40, 40, 42), func() -> void: # pasta dolabi
		for i in 7:
			var p := Vector3(.12 + i * .165, 1.055, -D + 1.20 + (i % 2) * .07)
			o.puruz = .4
			o.boru(p, p + Vector3.UP * .010, .062, .066, 20, rk(246, 246, 244))
			var c: Color = [rk(84, 44, 24), rk(250, 240, 222), rk(200, 40, 60), rk(222, 170, 90), rk(130, 160, 70), rk(250, 236, 216), rk(96, 54, 30)][i]
			o.kutu(p + Vector3(0, .045, 0), Vector3(.085, .068, .055), c, Basis(Vector3.UP, .5))
			o.kutu(p + Vector3(0, .083, 0), Vector3(.087, .010, .057), c.lightened(.35), Basis(Vector3.UP, .5))
			o.kure(p + Vector3(0, .098, 0), Vector3.ONE * .012, 8, 6, rk(190, 20, 30)))
	ekran(Vector3(-.62, 1.04, -D + 1.14), 180, .30, .20, 126)
	o.puruz = .5 # sol duvar boyunca sedir ve minderler
	o.kutu(Vector3(-1.38, .22, -1.05), Vector3(.42, .44, 1.75), t)
	for k in 3:
		minder(o, Vector3(-1.38, .49, -.48 - k * .57), Vector3(.42, .11, .55), rk(190, 118, 52), .30)
		minder(o, Vector3(-1.53, .78, -.48 - k * .57), Vector3(.12, .42, .52), [rk(222, 208, 180), rk(60, 96, 88), rk(222, 208, 180)][k], .35)
	cerceve(Vector3(-W * .5 + .02, 1.66, -.62), .46, .46, 202, rk(20, 20, 20), 90)
	cerceve(Vector3(-W * .5 + .02, 1.66, -1.20), .46, .46, 205, rk(20, 20, 20), 90)
	cerceve(Vector3(-W * .5 + .02, 1.66, -1.78), .46, .46, 200, rk(20, 20, 20), 90)
	for p: Array in [[-.86, -.62, 0], [.62, -.60, 1], [-.86, -1.40, 2]]:
		yuvarlak_masa(p[0], p[1], .33, al(rk(186, 144, 98), AHSAP))
	for p: Array in [[-.42, -.55, -95], [-.44, -1.42, -88], [.16, -.52, 92], [1.10, -.66, -84], [.66, -1.12, 4]]:
		iskemle(kon(p[0], 0, p[1], p[2]), rk(30, 31, 33) if int(p[2]) % 2 else al(rk(176, 126, 78), AHSAP))
	o.puruz = .6 # saksili buyuk bitki ve raftaki sarmasiklar
	o.dondur([Vector2(.13, 0), Vector2(.17, .34), Vector2(.18, .36), Vector2(.15, .36)], 22, rk(226, 222, 214), Vector3(1.32, 0, -.34))
	bitki(Vector3(1.32, .50, -.34), .50, 30)
	bitki(Vector3(1.32, .74, -.34), .40, 22)
	for k in 3:
		o.dondur([Vector2(.05, 0), Vector2(.075, .10), Vector2(.06, .10)], 14, rk(190, 104, 66), Vector3(1.50, 1.62, -1.0 - k * .5))
		bitki(Vector3(1.48, 1.74, -1.0 - k * .5), .20, 18)
	o.kutu(Vector3(1.50, 1.60, -1.5), Vector3(.18, .03, 1.5), t)
	kisi("gomlek", -.20, -2.52, 4, .62, "dur", .3)
	kisi("genc", .78, -1.42, 176, .21, "bak", .5)
	kisi("genc", -.12, -1.50, 164, .83, "tel", .2)


func s26() -> void: # hizli yemek: burger, pizza, durum, tost
	oda(rk(244, 240, 230), rk(206, 200, 190, KARO), Color(.97, .97, .96))
	isik(Color(1, .96, .88), 6.6, [Vector2(-.8, -.8), Vector2(.8, -.8), Vector2(-.8, -2.0), Vector2(.8, -2.0)], Vector2(.60, .60))
	o.puruz = .25 # beyaz fayans, altta kirmizi kusak
	for x in 21:
		for y in 14:
			o.kutu(Vector3(-1.525 + x * .1525, .80 + y * .1025, -D + .010), Vector3(.146, .096, .012), rk(242, 240, 234).darkened(r.randf() * .04) if y > 1 else rk(196, 28, 32))
	for k in 2: # isikli menu panolari
		o.puruz = .97
		o.kutu(Vector3(-.79 + k * 1.58, 2.10, -D + 1.02), Vector3(1.50, .76, .06), rk(26, 26, 28))
		o.resim(Vector3(-1.51 + k * 1.58, 2.45, -D + 1.056), Vector3(-.07 + k * 1.58, 2.45, -D + 1.056), Vector3(-.07 + k * 1.58, 1.75, -D + 1.056), Vector3(-1.51 + k * 1.58, 1.75, -D + 1.056), 302 + k)
		spot(Vector3(-.79 + k * 1.58, 2.44, -D + 1.9), Vector3(-.79 + k * 1.58, 2.05, -D + 1.06), Color(1, .97, .9), 1.7, 50)
	o.metal = .9; o.puruz = .30 # mutfak: davlumbaz, ocak, fritoz
	o.levha(Vector3(-1.5, 2.5, -D + .10), Vector3(.5, 2.5, -D + .10), Vector3(.6, 1.86, -D + .66), Vector3(-1.6, 1.86, -D + .66), rk(196, 198, 202))
	o.kutu(Vector3(-.5, 1.83, -D + .65), Vector3(2.2, .08, .03), rk(206, 208, 212))
	o.kutu(Vector3(-.45, .46, -D + .34), Vector3(2.2, .92, .62), rk(200, 202, 206))
	o.kutu(Vector3(-.95, .95, -D + .34), Vector3(.86, .05, .54), rk(70, 70, 72))
	o.metal = 0; o.puruz = .6
	for k in 8: # izgarada kofteler
		o.kure(Vector3(-1.26 + (k % 4) * .20, .985, -D + .22 + (k / 4) * .20), Vector3(.062, .018, .062), 14, 6, rk(104, 54, 30).lightened(r.randf() * .10))
	o.metal = .9; o.puruz = .3
	for k in 2: # patates sepetleri
		o.kutu(Vector3(.05 + k * .34, .98, -D + .34), Vector3(.24, .10, .36), rk(170, 172, 176))
		o.metal = 0
		for q in 40:
			o.kutu(Vector3(.05 + k * .34 + r.randf_range(-.09, .09), 1.035 + r.randf() * .02, -D + .34 + r.randf_range(-.15, .15)), Vector3(.010, .010, .07), rk(244, 200, 84).darkened(r.randf() * .14), Basis.from_euler(Vector3(r.randf_range(-.3, .3), r.randf() * 3, 0)))
		o.metal = .9
	o.metal = 0; o.puruz = .35 # buzdolabi: icecekler
	o.kutu(Vector3(1.26, .98, -D + .34), Vector3(.62, 1.96, .60), rk(206, 30, 34))
	o.kutu(Vector3(1.26, 1.00, -D + .635), Vector3(.52, 1.60, .02), rk(30, 32, 36))
	raf(kon(1.02, .26, -D + .67), .48, 1.46, .05, 5, siseler([rk(110, 20, 16), rk(230, 120, 20), rk(60, 130, 50), rk(236, 236, 240), rk(200, 170, 40)], .072), rk(210, 214, 218), rk(210, 226, 232))
	o.puruz = .3 # on tezgah
	o.kutu(Vector3(-.12, .52, -D + 1.36), Vector3(2.72, 1.04, .50), rk(200, 28, 32))
	o.kutu(Vector3(-.12, .60, -D + 1.615), Vector3(2.72, .10, .012), rk(250, 200, 50))
	o.kutu(Vector3(-.12, 1.06, -D + 1.38), Vector3(2.80, .045, .62), rk(240, 238, 232))
	ekran(Vector3(-.95, 1.08, -D + 1.32), 180, .32, .22, 126)
	ekran(Vector3(.35, 1.08, -D + 1.32), 176, .32, .22, 126)
	for k in 2: # tepside menu: burger, patates, bardak
		var p := Vector3(-.42 + k * 1.24, 1.085, -D + 1.46)
		o.puruz = .5
		o.kutu(p + Vector3.UP * .008, Vector3(.40, .016, .29), rk(60, 40, 30))
		o.puruz = .6
		o.kure(p + Vector3(-.10, .045, .02), Vector3(.058, .026, .058), 16, 6, rk(206, 134, 60))
		o.boru(p + Vector3(-.10, .040, .02), p + Vector3(-.10, .054, .02), .060, .060, 16, rk(96, 150, 56))
		o.boru(p + Vector3(-.10, .054, .02), p + Vector3(-.10, .070, .02), .056, .056, 16, rk(92, 48, 28))
		o.kure(p + Vector3(-.10, .076, .02), Vector3(.060, .042, .060), 16, 8, rk(214, 142, 64))
		o.kutu(p + Vector3(.05, .055, .03), Vector3(.075, .09, .035), rk(204, 26, 30))
		for q in 12:
			o.kutu(p + Vector3(.05 + r.randf_range(-.03, .03), .105 + r.randf() * .03, .03), Vector3(.009, .07, .009), rk(246, 204, 88), Basis(Vector3.BACK, r.randf_range(-.25, .25)))
		o.puruz = .35
		o.boru(p + Vector3(.14, .016, -.05), p + Vector3(.14, .15, -.05), .030, .040, 16, rk(236, 236, 232))
		o.boru(p + Vector3(.14, .15, -.05), p + Vector3(.15, .22, -.05), .004, .004, 6, rk(210, 30, 30))
	for p: Array in [[-.92, -.62], [.92, -.62]]: # yuksek masalar ve tabureler
		yuvarlak_masa(p[0], p[1], .32, rk(250, 202, 60), 1.04)
		for a in 3:
			var d := Vector3(0, 0, .50).rotated(Vector3.UP, a * TAU / 3.0 + 1.1 + p[0])
			bar_tabure(p[0] + d.x, p[1] + d.z, rk(196, 28, 32))
	cerceve(Vector3(-W * .5 + .02, 1.60, -.85), 1.0, .50, 303, rk(200, 30, 34), 90)
	cerceve(Vector3(W * .5 - .02, 1.60, -.85), 1.0, .50, 302, rk(250, 200, 50), -90)
	kisi("gomlek", -.60, -2.20, 6, .16, "dur", .2)
	kisi("genc", .30, -1.12, 172, .44, "bak", .3)
	kisi("genc", -.24, -1.02, 188, .91, "dur", .7)


func s27() -> void: # banka, postane
	oda(rk(240, 241, 242), rk(178, 178, 176, KARO), Color(.98, .98, .98))
	isik(Color(.98, .99, 1), 6.4, [Vector2(-.8, -.8), Vector2(.8, -.8), Vector2(-.8, -2.2), Vector2(.8, -2.2)], Vector2(.60, .60))
	var mv := rk(24, 74, 140)
	o.puruz = .92 # arka duvar: mavi kusak ve sira numarasi ekranlari
	o.kutu(Vector3(0, 2.16, -D + .02), Vector3(W, .44, .03), mv)
	o.kutu(Vector3(0, 1.91, -D + .025), Vector3(W, .04, .035), rk(240, 176, 40))
	for k in 3:
		var x := -1.04 + k * 1.04
		o.puruz = .9
		o.kutu(Vector3(x, 2.16, -D + .06), Vector3(.44, .24, .05), rk(20, 22, 26))
		for q in 3: # kirmizi rakamlar: yedi cubuk (ust, orta, alt, sol ust, sag ust, sol alt, sag alt)
			var cu: String = {0: "1011111", 2: "1110110", 4: "0101101", 7: "1000101", 9: "1111101"}[[[0, 4, 2], [0, 4, 7], [0, 4, 9]][k][q]]
			var c0 := Vector3(x - .13 + q * .13, 2.16, -D + .09)
			for g in 7:
				if cu[g] == "1":
					o.kutu(c0 + ([Vector3(0, .07, 0), Vector3.ZERO, Vector3(0, -.07, 0), Vector3(-.035, .035, 0), Vector3(.035, .035, 0), Vector3(-.035, -.035, 0), Vector3(.035, -.035, 0)][g] as Vector3), Vector3(.058, .012, .006) if g < 3 else Vector3(.012, .058, .006), Color(1, .16, .10, ISIK))
		o.puruz = .4 # gise masasi
		o.kutu(Vector3(x, .52, -D + 1.05), Vector3(.98, 1.04, .10), rk(232, 232, 230))
		o.kutu(Vector3(x, .74, -D + 1.108), Vector3(.98, .08, .012), mv)
		o.kutu(Vector3(x, 1.05, -D + 1.06), Vector3(1.0, .035, .34), al(rk(150, 110, 76), AHSAP))
		o.kutu(Vector3(x, .73, -D + .72), Vector3(.98, .035, .58), rk(222, 220, 214))
		o.metal = .8; o.puruz = .25
		o.kutu(Vector3(x + .50, 1.36, -D + 1.06), Vector3(.025, .62, .34), rk(196, 198, 202))
		o.metal = 0
		cam.levha(Vector3(x - .34, 1.72, -D + 1.12), Vector3(x + .34, 1.72, -D + 1.12), Vector3(x + .34, 1.20, -D + 1.12), Vector3(x - .34, 1.20, -D + 1.12), Color(.82, .92, .95, .13))
		ekran(Vector3(x + .24, .75, -D + .74), 196, .42, .27, 126)
		o.puruz = .8
		for q in 3:
			o.kutu(Vector3(x - .28, .755 + q * .012, -D + .74), Vector3(.21, .012, .29), [rk(250, 250, 248), rk(230, 236, 244), rk(250, 250, 248)][q], Basis(Vector3.UP, r.randf_range(-.2, .2)))
	raf(kon(-1.50, .02, -D + .32), 1.1, 1.62, .28, 4, func(s: Ic, x0: float, x1: float, y: float, hh: float, _d: float) -> void:
		var x := x0
		while x < x1 - .08:
			var k := r.randi_range(100, 107)
			s.paket(Vector3(x + .035, y, -.12), Vector3(.066, hh * .86, .22), k, yan(k))
			x += .070, rk(214, 214, 212), rk(200, 200, 198))
	for k in 4: # bekleme koltuklari
		var s := Ic.new()
		s.metal = .3; s.puruz = .35
		s.kutu(Vector3(0, .44, 0), Vector3(.46, .035, .44), mv, Basis(Vector3.RIGHT, -.06))
		s.kutu(Vector3(0, .72, -.23), Vector3(.46, .42, .030), mv, Basis(Vector3.RIGHT, -.22))
		o.ekle(s, kon(-1.22, 0, -.48 - k * .50, 90))
	o.metal = .85; o.puruz = .3
	o.kutu(Vector3(-1.24, .36, -1.23), Vector3(.05, .05, 2.0), rk(180, 182, 186))
	for z: float in [-.45, -2.0]:
		o.kutu(Vector3(-1.24, .18, z), Vector3(.40, .04, .05), rk(180, 182, 186))
		o.boru(Vector3(-1.24, 0, z), Vector3(-1.24, .36, z), .025, .025, 10, rk(180, 182, 186))
	o.metal = 0; o.puruz = .4 # siramatik
	o.kutu(Vector3(1.22, .60, -.62), Vector3(.40, 1.20, .24), rk(236, 236, 234), Basis(Vector3.UP, -.5))
	o.kutu(Vector3(1.22, 1.32, -.62), Vector3(.40, .30, .08), mv, Basis.from_euler(Vector3(-.35, -.5, 0)))
	o.kutu(Vector3(1.20, 1.33, -.575), Vector3(.30, .20, .01), Color(.55, .80, 1, .2), Basis.from_euler(Vector3(-.35, -.5, 0)))
	for z: float in [-.75, -1.55]: # serit dubalari
		o.metal = .85; o.puruz = .25
		o.boru(Vector3(.42, 0, z), Vector3(.42, .02, z), .16, .16, 22, rk(60, 62, 66))
		o.boru(Vector3(.42, .02, z), Vector3(.42, .92, z), .024, .024, 12, rk(200, 202, 206))
		o.metal = 0
	o.kutu(Vector3(.42, .88, -1.15), Vector3(.006, .05, .80), mv)
	cerceve(Vector3(-W * .5 + .02, 1.62, -.80), .56, .56, 124, rk(230, 230, 230), 90)
	cerceve(Vector3(-W * .5 + .02, 1.62, -1.60), .56, .56, 122, rk(230, 230, 230), 90)
	cerceve(Vector3(W * .5 - .02, 1.62, -1.20), .56, .56, 123, rk(230, 230, 230), -90)
	o.puruz = .6
	o.dondur([Vector2(.12, 0), Vector2(.15, .32), Vector2(.16, .34), Vector2(.13, .34)], 20, rk(236, 236, 234), Vector3(1.36, 0, -1.75))
	bitki(Vector3(1.36, .46, -1.75), .42, 28)
	bitki(Vector3(1.36, .70, -1.75), .32, 18)
	kisi("takim", -1.0, -2.72, 6, .30, "dur", .3)
	kisi("takim", .06, -2.72, -4, .71, "dur", .6)
	kisi("pardosu", .12, -1.55, 176, .42, "bak", .2)
	kisi("yasli", 1.0, -1.45, 186, .12, "dur", .8)


## ---------------------------------------------------------------- sanayi sitesi: acik kapidan gorunen atolyeler (28-34). Olculer gercek metre (5 x 4 x 5 m), ayni odaya .64 ile kucultulur
const AT := .64
const BETON := .6


func kat(x: float, y: float, z: float, d := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(d)).scaled(Vector3.ONE * AT), Vector3(x, y, z) * AT)


func atolye(ust: Color, alt: Color, zemin: Color, guc := 4.4) -> void: # altta yagli boya, ustte isli badana, beton zemin, putrelli tavan, arkada yuksek pencere
	var a := W * .5
	oda(al(ust, BETON), al(zemin, BETON), al(rk(168, 166, 160), BETON))
	o.puruz = .5
	for s: Array in [[Vector3(0, .46, -D + .005), Vector3(W, .92, .01)], [Vector3(-a + .005, .46, -D * .5), Vector3(.01, .92, D)], [Vector3(a - .005, .46, -D * .5), Vector3(.01, .92, D)]]:
		o.kutu(s[0], s[1], al(alt, BETON))
	o.puruz = .6
	for z: float in [-.75, -1.65, -2.55]:
		o.kutu(Vector3(0, H - .035, z), Vector3(W, .07, .035), rk(122, 126, 128))
		o.kutu(Vector3(0, H - .072, z), Vector3(W, .010, .085), rk(134, 138, 140))
	for x: float in [-.80, .80]: # arkadaki yuksek pencereler
		o.kutu(Vector3(x, 2.02, -D + .01), Vector3(1.06, .46, .03), rk(92, 96, 98))
		for q in 4:
			o.kutu(Vector3(x - .39 + q * .26, 2.02, -D + .03), Vector3(.235, .40, .008), Color(.62, .72, .82, .2))
	isik(Color(1, .985, .94), guc, [Vector2(-.75, -.45), Vector2(.75, -.45), Vector2(-.75, -2.05), Vector2(.75, -2.05)], Vector2(.78, .045))


func usta(tur: String, x: float, z: float, d: float, tohum: float, klip := "dur", evre := .2) -> void: # atolye olceginde insan
	if not Insan.yukle():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = Insan.model(tur, 0); mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, deg_to_rad(d)).scaled(Vector3.ONE * AT * float(Insan.boy.get(tur, 1.0))), Vector3(x * AT, 0, z * AT)))
	mm.set_instance_custom_data(0, Color(tohum, Insan.kl("yuru_e", evre), Insan.kl(klip, evre), 1.0))
	var q := MultiMeshInstance3D.new()
	q.multimesh = mm; q.material_override = Insan.malzeme(); q.custom_aabb = AABB(Vector3(x * AT - 1, 0, z * AT - 1), Vector3(2, 2.2, 2))
	sahne.add_child(q)
	if klip == "cekic": # oturarak calisir: altinda alcak tabure
		var s := Ic.new()
		s.puruz = .6; s.boru(Vector3(0, .40, 0), Vector3(0, .445, 0), .17, .17, 20, al(rk(150, 108, 66), AHSAP))
		for k in 4:
			var e := Vector3(cos(PI * .25 + PI * .5 * k), 0, sin(PI * .25 + PI * .5 * k))
			s.boru(e * .17, e * .12 + Vector3(0, .41, 0), .014, .014, 8, rk(80, 84, 90))
		o.ekle(s, kat(x, 0, z, d) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -.10)))


func oto(tip: int, x: float, y: float, z: float, d: float, renk: float) -> void: # oyundaki araba modeli
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = Araba.model(tip, Araba.malzeme(tip), 0); mm.instance_count = 1
	mm.set_instance_transform(0, kat(x, y, z, d)); mm.set_instance_custom_data(0, Color(renk, .35, .3, 0))
	var q := MultiMeshInstance3D.new()
	q.multimesh = mm; q.custom_aabb = AABB(Vector3(-2, 0, -4), Vector3(4, 3, 4.5))
	sahne.add_child(q)


func lastik(s: Ic, m: Vector3, R: float, ba := Basis.IDENTITY, jant := false) -> void: # ekseni ba * yukari
	s.puruz = .88; s.metal = 0
	s.dondur([Vector2(R * .62, -.085), Vector2(R * .80, -.105), Vector2(R * .95, -.095), Vector2(R, -.070), Vector2(R, .070), Vector2(R * .95, .095), Vector2(R * .80, .105), Vector2(R * .62, .085)], 34, rk(27, 27, 29), m, Vector3.ONE, ba)
	for k: float in [-.045, 0, .045]: # dis oluklari
		s.simit(m + ba * Vector3(0, k, 0), R * .998, .006, rk(12, 12, 13), ba, 34, 5)
	if not jant:
		s.dondur([Vector2(R * .62, .085), Vector2(R * .60, 0), Vector2(R * .62, -.085)], 30, rk(16, 16, 17), m, Vector3.ONE, ba); return
	s.puruz = .28; s.metal = .85
	s.dondur([Vector2(R * .63, -.09), Vector2(R * .60, -.05), Vector2(R * .60, .05), Vector2(R * .63, .09)], 30, rk(186, 188, 194), m, Vector3.ONE, ba)
	for k in 5:
		var q := ba * Vector3(cos(TAU * k / 5), 0, sin(TAU * k / 5))
		s.boru(m + ba * Vector3(0, .05, 0), m + ba * Vector3(0, .06, 0) + q * R * .60, .036, .022, 8, rk(196, 198, 204))
	s.boru(m + ba * Vector3(0, .02, 0), m + ba * Vector3(0, .075, 0), .05, .045, 14, rk(170, 172, 178)); s.metal = 0


func varil(s: Ic, m: Vector3, renk: Color, by := .88, yr := .285) -> void:
	s.puruz = .42; s.metal = .25
	s.boru(m, m + Vector3.UP * by, yr, yr, 28, renk)
	for y: float in [.02, by * .34, by * .67, by - .015]:
		s.simit(m + Vector3.UP * y, yr, .011, renk.darkened(.12), Basis.IDENTITY, 28, 6)
	s.metal = 0


func tup(s: Ic, m: Vector3, renk: Color, omuz: Color) -> void: # oksijen ya da asetilen tupu
	s.puruz = .38
	s.dondur([Vector2(0, 0), Vector2(.112, 0), Vector2(.115, .02), Vector2(.115, 1.16)], 22, renk, m)
	s.dondur([Vector2(.115, 1.16), Vector2(.108, 1.25), Vector2(.075, 1.34), Vector2(.035, 1.38), Vector2(.035, 1.44)], 22, omuz, m)
	s.metal = .8; s.boru(m + Vector3(0, 1.44, 0), m + Vector3(0, 1.52, 0), .018, .018, 8, rk(196, 160, 80)); s.kutu(m + Vector3(.03, 1.50, 0), Vector3(.10, .02, .02), rk(196, 160, 80)); s.metal = 0


func is_tezgahi(q: Transform3D, en: float) -> void: # tahta tezgah, altinda raf, ustunde mengene ve ufak tefek
	var s := Ic.new()
	s.puruz = .7
	s.kutu(Vector3(0, .87, 0), Vector3(en, .06, .62), al(rk(150, 112, 74), AHSAP))
	s.kutu(Vector3(0, .28, 0), Vector3(en - .1, .03, .54), rk(104, 108, 112))
	for x: float in [-en * .5 + .06, 0, en * .5 - .06]:
		for z: float in [-.26, .26]:
			s.kutu(Vector3(x, .42, z), Vector3(.05, .84, .05), rk(70, 78, 88))
	s.metal = .6; s.puruz = .4
	s.kutu(Vector3(-en * .32, .97, .16), Vector3(.16, .13, .26), rk(30, 74, 140)); s.kutu(Vector3(-en * .32, 1.04, .32), Vector3(.17, .06, .05), rk(150, 152, 156)); s.boru(Vector3(-en * .32, .96, .30), Vector3(-en * .32, .96, .52), .014, .014, 8, rk(160, 162, 166))
	s.metal = 0
	for k in int(en * 5):
		var x := r.randf_range(-en * .22, en * .46); var h := r.randf_range(.04, .2)
		s.puruz = r.randf_range(.3, .8)
		if r.randf() < .5: s.kutu(Vector3(x, .90 + h * .5, r.randf_range(-.22, .18)), Vector3(r.randf_range(.06, .22), h, r.randf_range(.05, .2)), Color.from_hsv(r.randf(), r.randf_range(0, .7), r.randf_range(.2, .7)), Basis(Vector3.UP, r.randf() * 3))
		else: s.boru(Vector3(x, .90, r.randf_range(-.22, .18)), Vector3(x, .90 + h, 0), .035, .035, 12, Color.from_hsv(r.randf(), r.randf_range(0, .8), r.randf_range(.25, .7)))
	for k in int(en * 3):
		var g := r.randf_range(.18, .38)
		s.kutu(Vector3(-en * .5 + .22 + k * .33, .295 + g * .4, r.randf_range(-.08, .08)), Vector3(.28, g * .8, .34), [rk(182, 142, 96), rk(60, 90, 130), rk(120, 40, 34), rk(90, 94, 98)][r.randi() % 4], Basis(Vector3.UP, r.randf_range(-.15, .15)))
	o.ekle(s, q)


func alet_panosu(q: Transform3D, nx: int, ny: int) -> void:
	var s := Ic.new()
	s.puruz = .7
	s.kutu(Vector3(0, 0, .01), Vector3(nx * .26 + .1, ny * .42 + .06, .02), rk(214, 210, 198))
	for y in ny:
		for x in nx:
			alet(s, Vector3((x - (nx - 1) * .5) * .26, (y - (ny - 1) * .5) * .42, .04), (x * 3 + y * 2) % 5)
	o.ekle(s, q)


func dolap_kirmizi(q: Transform3D) -> void: # tekerlekli takim dolabi
	var s := Ic.new()
	s.puruz = .3; s.metal = .2
	s.kutu(Vector3(0, .56, 0), Vector3(.72, .84, .46), rk(178, 24, 26))
	for y in 6:
		s.kutu(Vector3(0, .22 + y * .125, .235), Vector3(.66, .108, .012), rk(196, 32, 32)); s.metal = .8; s.kutu(Vector3(0, .255 + y * .125, .246), Vector3(.52, .014, .016), rk(190, 192, 196)); s.metal = .2
	s.metal = 0; s.kutu(Vector3(0, .99, 0), Vector3(.74, .02, .48), rk(34, 34, 36))
	for x: float in [-.29, .29]: s.boru(Vector3(x - .02, .07, .16), Vector3(x + .02, .07, .16), .07, .07, 14, rk(30, 30, 32))
	for k in 5: s.kutu(Vector3(-.26 + k * .13, 1.03, r.randf_range(-.12, .12)), Vector3(.09, .05, .16), Color.from_hsv(r.randf(), .5, r.randf_range(.3, .7)), Basis(Vector3.UP, r.randf() * 3))
	o.ekle(s, q)


func s28() -> void: # oto tamir: iki direkli liftte araba
	atolye(rk(206, 204, 194), rk(74, 100, 134), rk(116, 114, 110))
	var s := Ic.new()
	s.puruz = .35; s.metal = .2
	for x: float in [-1.36, 1.36]: # lift
		s.kutu(Vector3(x, 1.42, -2.75), Vector3(.22, 2.84, .32), rk(20, 74, 158)); s.kutu(Vector3(x, .02, -2.75), Vector3(.46, .04, .62), rk(18, 62, 136)); s.kutu(Vector3(x * .92, 1.62, -2.75), Vector3(.16, .5, .40), rk(230, 176, 24))
		for z: float in [-1, 1]: s.kutu(Vector3(x * .74, 1.64, -2.75 + z * .52), Vector3(.86, .09, .11), rk(230, 176, 24), Basis(Vector3.UP, z * signf(x) * .85))
	s.metal = 0; s.puruz = .8
	s.kutu(Vector3(0, 1.80, -2.75), Vector3(1.36, .10, 3.4), rk(26, 26, 28)); s.metal = .7; s.puruz = .5
	s.boru(Vector3(.22, 1.73, -1.7), Vector3(.22, 1.73, -4.3), .035, .035, 10, rk(120, 104, 90)); s.boru(Vector3(.22, 1.73, -3.2), Vector3(.22, 1.73, -3.9), .10, .10, 14, rk(136, 126, 114)); s.kutu(Vector3(-.05, 1.70, -1.55), Vector3(.5, .14, .42), rk(80, 80, 84)); s.metal = 0
	varil(s, Vector3(-2.12, 0, -4.55), rk(26, 74, 142)); varil(s, Vector3(-1.52, 0, -4.62), rk(168, 40, 34)); varil(s, Vector3(2.14, 0, -.62), rk(40, 92, 58))
	for k in 2:
		for q in 4 - k: lastik(s, Vector3(-2.12 + k * .06, .11 + q * .215, -3.42 + k * .66), .305)
	s.puruz = .2; s.kutu(Vector3(.5, .003, -1.5), Vector3(.62, .004, .40), rk(34, 32, 32), Basis(Vector3.UP, .5)); s.kutu(Vector3(-.5, .003, -3.0), Vector3(.8, .004, .5), rk(40, 38, 37), Basis(Vector3.UP, -.4))
	s.puruz = .4; s.boru(Vector3(.0, .0, -2.6), Vector3(.0, 1.05, -2.6), .03, .03, 10, rk(170, 40, 34)); s.dondur([Vector2(.05, 1.05), Vector2(.22, 1.16), Vector2(.24, 1.18), Vector2(.04, 1.07)], 22, rk(170, 40, 34), Vector3(0, 0, -2.6)) # yag toplama hunisi
	o.ekle(s, kat(0, 0, 0)); oto(0, 0, 1.63, -2.75, 0, .80)
	dolap_kirmizi(kat(-2.16, 0, -1.75, 90)); is_tezgahi(kat(2.14, 0, -3.0, -90), 2.6); alet_panosu(kat(2.47, 2.0, -3.0, -90), 9, 3)
	raf(kat(-.95, .0, -4.52), 3.2, 1.9, .42, 4, tenekeler(88, 99, .14, .20), rk(96, 104, 116), rk(120, 118, 112))
	usta("usta", .86, -1.05, 196, .41, "cekic", .1); usta("mont", -.92, -1.35, 24, .77, "dur", .4)


func s29() -> void: # lastikci
	atolye(rk(214, 208, 190), rk(120, 36, 34), rk(108, 107, 104))
	var s := Ic.new()
	var yan_ := Basis(Vector3.FORWARD, PI * .5) # ekseni x boyunca: raflarda dik duran lastik
	for y in 4: # arka ve sol raflar
		var yk := .12 + y * .88
		s.puruz = .5; s.metal = .5
		for z: float in [-4.86, -4.52]: s.kutu(Vector3(0, yk, z), Vector3(4.9, .045, .045), rk(210, 150, 30))
		for x: float in [-2.42, -2.08]: s.kutu(Vector3(x, yk, -2.9), Vector3(.045, .045, 3.2), rk(210, 150, 30))
		s.metal = 0
		for k in 19: if r.randf() > .06: lastik(s, Vector3(-2.02 + k * .232, yk + .33, -4.69), r.randf_range(.29, .335), yan_)
		for k in 11: if r.randf() > .08: lastik(s, Vector3(-2.25, yk + .33, -4.10 + k * .232), r.randf_range(.29, .335), Basis(Vector3.RIGHT, PI * .5))
	s.puruz = .5; s.metal = .4
	for x: float in [-2.42, -.8, .8, 2.42]: s.kutu(Vector3(x, 1.75, -4.50), Vector3(.06, 3.5, .06), rk(24, 66, 140))
	s.metal = 0
	for k in 3:
		for q in [5, 6, 4][k]: lastik(s, Vector3(-2.0 + k * .70, .11 + q * .215, -.62 - (k % 2) * .10), .32, Basis.IDENTITY, k == 1 and q == 5)
	for y in 3: # sag duvarda jantlar
		for k in 5: lastik(s, Vector3(2.38, 1.30 + y * .78, -.75 - k * .74), .30, Basis(Vector3.FORWARD, -PI * .5) * Basis(Vector3.UP, r.randf() * 6), true)
	s.puruz = .35; s.metal = .15 # lastik sokme makinesi
	s.kutu(Vector3(1.0, .34, -2.6), Vector3(.86, .68, .62), rk(190, 28, 28)); s.boru(Vector3(.86, .68, -2.42), Vector3(.86, .76, -2.42), .30, .30, 26, rk(120, 122, 126)); s.kutu(Vector3(1.32, 1.18, -2.78), Vector3(.17, 1.75, .17), rk(190, 28, 28)); s.kutu(Vector3(1.06, 1.98, -2.66), Vector3(.66, .11, .11), rk(150, 152, 156)); s.boru(Vector3(.80, 1.02, -2.56), Vector3(.80, 2.06, -2.56), .032, .032, 10, rk(200, 202, 206))
	s.metal = 0; lastik(s, Vector3(.86, .88, -2.42), .30, Basis.IDENTITY, true)
	s.puruz = .35; s.kutu(Vector3(1.98, .48, -3.75), Vector3(.62, .96, .78), rk(36, 84, 156)); s.kutu(Vector3(1.98, 1.22, -3.95), Vector3(.50, .40, .10), rk(30, 32, 36)); s.kutu(Vector3(1.98, 1.24, -3.895), Vector3(.40, .24, .01), Color(.3, .75, .55, .2)) # balans makinesi
	s.metal = .2; s.boru(Vector3(-.95, .52, -3.72), Vector3(.35, .52, -3.72), .26, .26, 26, rk(178, 30, 30)); s.kure(Vector3(-.95, .52, -3.72), Vector3(.10, .26, .26), 20, 10, rk(178, 30, 30)); s.kure(Vector3(.35, .52, -3.72), Vector3(.10, .26, .26), 20, 10, rk(178, 30, 30)); s.kutu(Vector3(-.3, .93, -3.72), Vector3(.62, .30, .30), rk(44, 46, 50)); s.metal = 0 # kompresor
	for q in 4: s.simit(Vector3(1.95, .85 + q * .02, -2.0), .17, .014, rk(214, 120, 24), Basis.IDENTITY, 30, 7)
	o.ekle(s, kat(0, 0, 0)); usta("usta", .28, -2.05, 118, .18, "cekic", .55); usta("kot", -.25, -1.35, 150, .52, "dur", .3)


func s30() -> void: # yedek parca, hirdavat: tezgah ve tavana kadar raf
	atolye(rk(222, 220, 212), rk(150, 152, 150), rk(142, 138, 130, KARO), 5.2)
	var g := rk(108, 116, 128); var ar := rk(150, 148, 142)
	raf(kat(-2.46, .06, -4.52), 4.92, 3.4, .42, 8, func(s: Ic, x0: float, x1: float, y: float, hh: float, d: float) -> void:
		var m := lerpf(x0, x1, r.randf_range(.3, .7))
		kutular(88, 99, .16, .36).call(s, x0, m - .02, y, hh, d); tenekeler(88, 99, .13, .20).call(s, m + .02, x1, y, hh, d), g, ar)
	raf(kat(-2.02, .06, -.55, 90), 3.6, 3.2, .42, 7, kutular(88, 99, .18, .40), g, ar)
	raf(kat(2.02, .06, -4.05, -90), 3.4, 3.2, .42, 7, kutular(88, 99, .14, .34), g, ar)
	var s := Ic.new()
	s.puruz = .4; s.kutu(Vector3(.05, .50, -2.05), Vector3(3.1, 1.0, .58), rk(44, 74, 118)); s.kutu(Vector3(.05, 1.02, -2.05), Vector3(3.2, .05, .68), al(rk(176, 138, 92), AHSAP))
	for k in 5: s.kutu(Vector3(-1.22 + k * .62, .52, -1.752), Vector3(.56, .80, .012), rk(56, 90, 138))
	s.puruz = .3; s.kutu(Vector3(1.10, 1.27, -2.10), Vector3(.48, .32, .04), rk(26, 27, 30), Basis(Vector3.UP, .5)); s.kutu(Vector3(1.10, 1.08, -2.10), Vector3(.10, .10, .08), rk(30, 31, 34)); s.kutu(Vector3(.30, 1.06, -1.92), Vector3(.40, .03, .16), rk(40, 42, 46))
	for k in 3: s.kutu(Vector3(-1.05 + k * .30, 1.05 + .09 * (k + 1) * .5, -2.02), Vector3(.24, .09 * (k + 1), .20), [rk(184, 144, 98), rk(196, 40, 34), rk(240, 200, 40)][k], Basis(Vector3.UP, k * .3))
	for k in 9: # tavandan sarkan kayislar ve hortumlar
		var x := -1.7 + k * .42; s.puruz = .6
		s.simit(Vector3(x, 3.05, -2.75), .24 + (k % 3) * .04, .014, [rk(24, 24, 26), rk(24, 24, 26), rk(170, 60, 30)][k % 3], Basis(Vector3.UP, .4) * Basis(Vector3.RIGHT, PI * .5), 30, 6); s.boru(Vector3(x, 3.30, -2.75), Vector3(x, 4.0, -2.75), .005, .005, 5, rk(120, 120, 120))
	for k in 4: s.kutu(Vector3(1.55 + (k % 2) * .44, .20 + (k / 2) * .40, -.72), Vector3(.42, .38, .40), rk(188, 146, 98), Basis(Vector3.UP, (k - 1) * .08)); s.kutu(Vector3(1.55 + (k % 2) * .44, .20 + (k / 2) * .40, -.72), Vector3(.425, .385, .05), rk(212, 182, 138), Basis(Vector3.UP, (k - 1) * .08))
	varil(s, Vector3(-1.25, 0, -.75), rk(28, 30, 34), .62, .20)
	o.ekle(s, kat(0, 0, 0)); usta("gomlek", -.35, -2.85, 4, .22, "dur", .4); usta("mont", .42, -1.32, 176, .63, "bak", .3)


func s31() -> void: # tornaci, makine imalati
	atolye(rk(210, 212, 204), rk(70, 112, 96), rk(110, 110, 108))
	var s := Ic.new(); var ye := rk(66, 112, 94); var ce := rk(172, 174, 178)
	s.puruz = .38; s.metal = .15 # torna
	s.kutu(Vector3(-1.95, .40, -3.0), Vector3(.62, .80, .62), ye); s.kutu(Vector3(.10, .40, -3.0), Vector3(.52, .80, .58), ye); s.kutu(Vector3(-.92, .74, -3.0), Vector3(2.60, .14, .50), ye); s.kutu(Vector3(-1.92, 1.14, -3.0), Vector3(.66, .66, .56), ye); s.kutu(Vector3(-.92, .60, -3.28), Vector3(2.6, 1.2, .02), rk(74, 122, 104))
	s.metal = .85; s.puruz = .26
	s.kutu(Vector3(-.62, .85, -3.0), Vector3(2.0, .08, .32), ce); s.boru(Vector3(-1.58, 1.18, -3.0), Vector3(-1.38, 1.18, -3.0), .19, .19, 28, ce); s.boru(Vector3(-1.38, 1.18, -3.0), Vector3(-.10, 1.18, -3.0), .055, .055, 20, rk(206, 208, 212))
	for k in 3: s.kutu(Vector3(-1.35, 1.18 + cos(TAU * k / 3) * .11, -3.0 + sin(TAU * k / 3) * .11), Vector3(.08, .06, .06), rk(120, 122, 126))
	s.metal = .3; s.kutu(Vector3(.06, 1.08, -3.0), Vector3(.40, .36, .28), ye); s.kutu(Vector3(-.72, .98, -2.92), Vector3(.36, .20, .52), ye); s.metal = .85; s.kutu(Vector3(-.72, 1.13, -2.90), Vector3(.13, .12, .13), ce)
	for q: Vector3 in [Vector3(-.72, .84, -2.62), Vector3(.30, 1.08, -2.98)]: s.simit(q, .10, .012, ce, Basis(Vector3.RIGHT, PI * .5) if q.x < 0 else Basis(Vector3.FORWARD, PI * .5), 24, 6)
	s.metal = .15 # freze ve matkap
	for k in 2:
		var x := 1.0 + k * .98; var z := -3.55 + k * .25; var rn: Color = [rk(52, 96, 150), rk(176, 178, 172)][k]
		s.kutu(Vector3(x, .18, z), Vector3(.66, .36, .80), rn); s.kutu(Vector3(x, 1.10, z - .22), Vector3(.36, 1.6, .34), rn); s.kutu(Vector3(x, 1.86, z + .04), Vector3(.40, .46, .82), rn)
		s.metal = .85; s.kutu(Vector3(x, .92, z + .16), Vector3(.96, .07, .30), ce); s.boru(Vector3(x, 1.63, z + .28), Vector3(x, 1.24, z + .28), .06, .035, 16, ce); s.boru(Vector3(x, 1.24, z + .28), Vector3(x, 1.02, z + .28), .014, .010, 10, ce); s.metal = .15
	for x: float in [-2.44, 2.44]: s.kutu(Vector3(x, 3.18, -2.5), Vector3(.10, .22, 5), rk(186, 132, 12)) # vinc
	s.kutu(Vector3(0, 3.30, -1.85), Vector3(4.9, .24, .20), rk(186, 132, 12)); s.kutu(Vector3(.55, 3.10, -1.85), Vector3(.40, .24, .32), rk(128, 20, 18)); s.boru(Vector3(.55, 3.0, -1.85), Vector3(.55, 2.35, -1.85), .010, .010, 6, rk(110, 112, 116)); s.simit(Vector3(.55, 2.27, -1.85), .06, .014, rk(190, 40, 30), Basis(Vector3.RIGHT, PI * .5), 16, 6)
	for k in 2: # paletlerde islenmis parca
		var px := 1.65 - k * 3.4; s.metal = 0; s.puruz = .8
		for q in 5: s.kutu(Vector3(px - .5 + q * .25, .13, -.85), Vector3(.12, .03, .92), al(rk(186, 150, 104), AHSAP))
		for q: float in [-.38, 0, .38]: s.kutu(Vector3(px, .06, -.85 + q), Vector3(1.12, .11, .10), al(rk(176, 140, 96), AHSAP))
		s.metal = .85; s.puruz = .3
		for a in 4: for b in 3: for y in (2 if (a + b + k) % 3 else 1): s.boru(Vector3(px - .40 + a * .27, .15 + y * .17, -1.13 + b * .28), Vector3(px - .40 + a * .27, .31 + y * .17, -1.13 + b * .28), .115 - k * .02, .115 - k * .02, 18, [rk(150, 152, 156), rk(176, 150, 96)][k])
	s.metal = 0; varil(s, Vector3(-2.15, 0, -4.5), rk(170, 90, 30)); varil(s, Vector3(-1.5, 0, -4.55), rk(40, 84, 140))
	o.ekle(s, kat(0, 0, 0)); is_tezgahi(kat(2.14, 0, -1.95, -90), 1.5); alet_panosu(kat(-2.47, 2.05, -3.0, 90), 8, 3)
	raf(kat(-.9, 0, -4.52), 3.3, 1.8, .40, 4, tenekeler(88, 99, .14, .22), rk(90, 100, 112), rk(130, 130, 124))
	usta("usta", -.66, -2.28, 186, .33, "bak", .7); usta("mont", 1.02, -2.55, 170, .12, "bak", .5)


func s32() -> void: # demir dograma, sac, kaynak
	atolye(rk(192, 188, 178), rk(104, 106, 108), rk(96, 95, 93), 3.6)
	var s := Ic.new()
	for y in 5: # sol duvarda konsol raf: kapidan uclari gorunen profiller
		var yk := .22 + y * .62; s.puruz = .5; s.metal = .3
		for z: float in [-.7, -2.4, -4.2]: s.kutu(Vector3(-1.95, yk - .05, z), Vector3(1.0, .08, .08), rk(200, 120, 24))
		var x := -2.42
		while x < -1.52:
			var g := r.randf_range(.035, .085); var rn: Color = [rk(120, 122, 126), rk(98, 72, 56), rk(140, 54, 42), rk(176, 178, 182)][r.randi() % 4]
			for q in r.randi_range(1, 4): s.metal = .6; s.kutu(Vector3(x + g * .5, yk + g * (.5 + q), -2.55 + r.randf_range(-.2, .2)), Vector3(g * .92, g * .92, 4.3), rn)
			x += g + .008
	s.metal = .3
	for z: float in [-.7, -2.4, -4.2]: s.kutu(Vector3(-2.44, 1.7, z), Vector3(.10, 3.4, .10), rk(200, 120, 24))
	for k in 6: # saga yaslanmis saclar
		s.metal = .75; s.puruz = .34; s.kutu(Vector3(2.30 - k * .045, 1.02, -2.2 - (k % 3) * .22), Vector3(.008, 2.0, 2.3), [rk(150, 152, 156), rk(176, 178, 182), rk(124, 96, 78)][k % 3], Basis(Vector3.FORWARD, .13))
	s.metal = .55; s.puruz = .55 # yarim kalmis bahce kapisi, arkada
	for x in 13: s.kutu(Vector3(-.35 + x * .19, 1.45, -4.55), Vector3(.022, 2.3, .022), rk(44, 44, 47))
	for y: float in [.32, 1.15, 2.28, 2.60]: s.kutu(Vector3(.79, y, -4.55), Vector3(2.4, .05, .04), rk(44, 44, 47))
	for k in 6: s.simit(Vector3(-.16 + k * .38, 2.44, -4.55), .115, .012, rk(44, 44, 47), Basis(Vector3.RIGHT, PI * .5), 22, 6)
	s.kutu(Vector3(.55, .82, -2.45), Vector3(2.0, .04, 1.0), rk(84, 82, 82)) # kaynak masasi, ustunde pencere korkulugu
	for x: float in [-.36, 1.46]: for z: float in [-2.88, -2.02]: s.kutu(Vector3(x, .40, z), Vector3(.07, .80, .07), rk(70, 72, 76))
	for x in 7: s.kutu(Vector3(-.15 + x * .23, .87, -2.45), Vector3(.03, .03, .86), rk(120, 74, 56))
	for z: float in [-2.86, -2.04]: s.kutu(Vector3(.54, .87, z), Vector3(1.5, .035, .035), rk(120, 74, 56))
	s.metal = 0; tup(s, Vector3(2.02, 0, -4.35), rk(36, 88, 158), rk(238, 238, 234)); tup(s, Vector3(1.72, 0, -4.40), rk(150, 50, 36), rk(150, 50, 36)); s.puruz = .3; s.kutu(Vector3(1.62, .42, -1.55), Vector3(.40, .56, .62), rk(216, 96, 20)); s.kutu(Vector3(1.62, .56, -1.235), Vector3(.30, .18, .012), rk(28, 28, 30)) # kaynak makinesi
	for q in 5: s.simit(Vector3(1.60, .74 + q * .022, -1.55), .17, .013, rk(26, 26, 28), Basis.IDENTITY, 28, 6)
	for k in 7: s.kutu(Vector3(-.55 + k * .16, .06 + r.randf() * .04, -.65 + r.randf_range(-.12, .12)), Vector3(.05, .05, r.randf_range(.3, .9)), rk(112, 88, 74), Basis(Vector3.UP, r.randf_range(-.9, .9)))
	s.kure(Vector3(.10, .93, -2.12), Vector3.ONE * .055, 12, 8, Color(.80, .92, 1.0, ISIK)) # kaynak arki ve kivilcimlar
	for k in 60: var q := Vector3(r.randf_range(-1, 1), r.randf_range(-.6, 1), r.randf_range(-1, 1)).normalized() * r.randf_range(.08, .75); s.kutu(Vector3(.10, .93, -2.12) + q, Vector3(.012, .012, .012), Color(1, .72, .30, ISIK))
	o.ekle(s, kat(0, 0, 0))
	var kl := OmniLight3D.new(); kl.position = Vector3(.10, 1.02, -2.10) * AT; kl.light_color = Color(.62, .80, 1); kl.light_energy = 2.6; kl.omni_range = 2.4; kl.omni_attenuation = 1.6; kl.shadow_enabled = true; sahne.add_child(kl)
	alet_panosu(kat(2.47, 2.75, -3.6, -90), 6, 2); usta("usta", -.42, -1.62, 128, .58, "cekic", .5); usta("mont", 1.0, -3.35, 10, .26, "dur", .2)


func s33() -> void: # marangoz, mobilya imalati
	atolye(rk(220, 212, 194), rk(150, 136, 112), rk(150, 132, 108))
	var s := Ic.new(); var tl := [rk(212, 172, 116), rk(196, 150, 96), rk(224, 190, 138), rk(176, 128, 80)]
	for k in 2: # kereste istifleri
		for y in 11:
			for x in 4: s.puruz = .75; s.kutu(Vector3(-2.18 + x * .23 + k * .02, .14 + y * .072, -1.75 - k * 2.1 + r.randf_range(-.06, .06)), Vector3(.215, .042, 1.9), al(tl[(x + y * 3 + k) % 4], AHSAP))
			for z: float in [-.75, 0, .75]: s.kutu(Vector3(-1.83, .108 + y * .072, -1.75 - k * 2.1 + z), Vector3(.90, .028, .05), rk(170, 130, 86))
	for k in 7: s.puruz = .5; s.kutu(Vector3(2.32 - k * .05, 1.12, -3.35 - (k % 3) * .16), Vector3(.018, 2.2, 2.4), al([rk(236, 230, 216), rk(206, 166, 112), rk(120, 78, 48)][k % 3], AHSAP), Basis(Vector3.FORWARD, .10)) # yaslanmis levhalar
	s.puruz = .35; s.metal = .2 # yatar daire testere
	s.kutu(Vector3(.25, .42, -2.2), Vector3(.92, .82, .78), rk(78, 116, 128)); s.metal = .75; s.kutu(Vector3(.25, .86, -2.2), Vector3(1.9, .05, 1.15), rk(178, 180, 184)); s.kutu(Vector3(.62, .93, -2.2), Vector3(.06, .10, 1.15), rk(196, 198, 202)); s.boru(Vector3(.196, .90, -2.25), Vector3(.204, .90, -2.25), .17, .17, 40, rk(206, 208, 212)); s.metal = 0
	s.puruz = .75; s.kutu(Vector3(-.12, .90, -1.95), Vector3(.52, .03, 1.7), al(tl[2], AHSAP))
	for q: Vector3 in [Vector3(.25, 0, -1.65), Vector3(-.35, 0, -2.75), Vector3(.75, 0, -2.75)]: s.puruz = .95; s.dondur([Vector2(.62, .0), Vector2(.40, .05), Vector2(.18, .13), Vector2(0, .17)], 20, rk(226, 192, 138), q) # talas
	for k in 3: # arkada yarim dolaplar
		var x := -.95 + k * 1.12; var b := 1.9 + (k % 2) * .25; s.puruz = .6
		for a: float in [-.48, .48]: s.kutu(Vector3(x + a, b * .5, -4.55), Vector3(.02, b, .55), al(tl[k], AHSAP))
		for y in 5: s.kutu(Vector3(x, .03 + (b - .05) * y / 4.0, -4.55), Vector3(.96, .02, .55), al(tl[k], AHSAP))
		s.kutu(Vector3(x, b * .5, -4.82), Vector3(.96, b, .01), al(tl[(k + 1) % 4], AHSAP)); if k != 1: s.kutu(Vector3(x - .25, b * .5, -4.27), Vector3(.46, b - .04, .02), al(tl[k].lightened(.1), AHSAP)); s.kutu(Vector3(x - .06, b * .5, -4.25), Vector3(.02, .16, .02), rk(60, 60, 62))
	s.metal = .6; s.puruz = .35; s.boru(Vector3(-2.4, 3.25, -3.4), Vector3(2.4, 3.25, -3.4), .13, .13, 20, rk(118, 121, 125)); s.boru(Vector3(.25, 3.25, -3.4), Vector3(.25, .95, -2.75), .08, .08, 16, rk(104, 107, 112)); s.metal = 0
	for k in 4: s.puruz = .35; s.boru(Vector3(1.25 + k * .24, 0, -.62 - (k % 2) * .2), Vector3(1.25 + k * .24, .26, -.62 - (k % 2) * .2), .10, .11, 18, [rk(236, 234, 226), rk(160, 40, 36), rk(236, 234, 226), rk(60, 90, 130)][k])
	o.ekle(s, kat(0, 0, 0)); iskemle(kat(1.62, 0, -1.55, -30), al(tl[1], AHSAP)); iskemle(kat(1.15, 0, -1.30, 40), al(tl[0], AHSAP)); alet_panosu(kat(-2.47, 2.3, -3.3, 90), 9, 2)
	usta("usta", -.14, -1.42, 186, .72, "bak", .3); usta("gomlek", -.95, -3.35, 60, .38, "dur", .6)


func s34() -> void: # iplik, ayakkabi, ambalaj: bobin raflari, koliler, paketleme masasi
	atolye(rk(224, 222, 214), rk(170, 172, 170), rk(138, 134, 126), 5.0)
	raf(kat(-2.46, .06, -4.50), 4.92, 3.0, .44, 7, func(s: Ic, x0: float, x1: float, y: float, hh: float, _d: float) -> void:
		var x := x0 + .06; var rn := Color.from_hsv(r.randf(), .45, .7)
		while x < x1 - .1:
			if r.randf() < .16: rn = Color.from_hsv(r.randf(), r.randf_range(.08, .62), r.randf_range(.35, .92))
			for z in 2: s.puruz = .9; s.dondur([Vector2(.05, 0), Vector2(.085, .02), Vector2(.060, minf(hh, .27) - .02), Vector2(.03, minf(hh, .27))], 14, al(rn, KUMAS), Vector3(x, y, -.12 - z * .18))
			x += .178, rk(112, 118, 126), rk(206, 204, 198))
	var s := Ic.new(); var kt := [rk(190, 148, 100), rk(178, 136, 90), rk(200, 160, 112)]
	var koli := func(m: Vector3, b: Vector3, d: float) -> void:
		var ba := Basis(Vector3.UP, d); s.puruz = .85; s.kutu(m + Vector3.UP * b.y * .5, b, kt[r.randi() % 3], ba); s.puruz = .3; s.kutu(m + Vector3.UP * b.y * .5, Vector3(.055, b.y + .004, b.z + .004), rk(214, 184, 138), ba); s.puruz = .8; s.kutu(m + ba * Vector3(b.x * .26, b.y * .62, b.z * .5 + .003), Vector3(.13, .09, .002), rk(244, 244, 240), ba)
	for y in 5: for x in 2: for z in 3: if y < 4 or (x + z) % 2: koli.call(Vector3(-2.12 + x * .56, .14 + y * .40, -.95 - z * .52), Vector3(.54, .39, .50), r.randf_range(-.03, .03))
	for y in 4: for z in 4: if y < 3 or z > 1: koli.call(Vector3(2.12, .14 + y * .46, -1.9 - z * .56), Vector3(.62, .45, .54), r.randf_range(-.04, .04))
	for q: Vector3 in [Vector3(-1.84, 0, -1.47), Vector3(2.12, 0, -2.75)]:
		for k in 6: s.puruz = .8; s.kutu(q + Vector3(0, .12, -.95 + k * .38), Vector3(1.2 if q.x < 0 else .72, .03, .14), al(rk(186, 150, 104), AHSAP))
		for k: float in [-.42, 0, .42]: s.kutu(q + Vector3(k * (1.0 if q.x < 0 else .7), .055, 0), Vector3(.10, .10, 2.1), al(rk(170, 134, 92), AHSAP))
	s.puruz = .5; s.kutu(Vector3(.22, .86, -2.55), Vector3(2.1, .05, .95), rk(232, 230, 222)) # paketleme ve dikis masasi
	for x: float in [-.75, 1.18]: for z: float in [-2.95, -2.15]: s.kutu(Vector3(x, .42, z), Vector3(.05, .84, .05), rk(120, 124, 130))
	s.puruz = .3; s.kutu(Vector3(.75, .92, -2.55), Vector3(.52, .07, .20), rk(236, 236, 232)); s.kutu(Vector3(.96, 1.08, -2.55), Vector3(.13, .28, .16), rk(236, 236, 232)); s.kutu(Vector3(.72, 1.20, -2.55), Vector3(.56, .11, .14), rk(236, 236, 232)); s.boru(Vector3(1.03, 1.14, -2.55), Vector3(1.07, 1.14, -2.55), .085, .085, 20, rk(30, 30, 32)); s.metal = .8; s.boru(Vector3(.47, 1.16, -2.55), Vector3(.47, .96, -2.55), .010, .006, 8, ce_()); s.metal = 0
	for k in 7: s.puruz = .5; s.kutu(Vector3(-.50 + (k % 2) * .36, .94 + (k / 2) * .115, -2.62), Vector3(.33, .11, .20), [rk(196, 44, 38), rk(238, 236, 228), rk(40, 74, 130), rk(36, 36, 40)][k % 4], Basis(Vector3.UP, r.randf_range(-.06, .06)))
	for k in 9: s.puruz = .9; s.boru(Vector3(1.0 + (k % 5) * .19, 0, -.55 - (k / 5) * .20), Vector3(1.0 + (k % 5) * .19 + r.randf_range(-.03, .03), 1.35 + r.randf_range(-.1, .2), -.62 - (k / 5) * .20), .085, .085, 16, al(Color.from_hsv(r.randf(), r.randf_range(.2, .8), r.randf_range(.35, .85)), KUMAS)) # kumas toplari
	s.puruz = .4; s.kutu(Vector3(-.25, .10, -1.15), Vector3(.54, .05, 1.0), rk(222, 160, 24)); s.boru(Vector3(-.25, .10, -.62), Vector3(-.25, 1.18, -.42), .022, .022, 10, rk(222, 160, 24)); s.simit(Vector3(-.25, 1.24, -.41), .12, .017, rk(30, 30, 32), Basis(Vector3.RIGHT, PI * .5), 22, 6) # transpalet
	o.ekle(s, kat(0, 0, 0)); usta("bluz", .62, -3.35, 6, .48, "dur", .4); usta("gomlek", -.42, -3.30, -14, .19, "bak", .2)


func kopuk(s: Ic, m: Mesh, q: Transform3D, n: int) -> void: # arabanin yuzeyine alana gore dagitilmis kopuk topaklari
	var V := PackedVector3Array(); var A := PackedFloat32Array(); var t := 0.0
	for k in m.get_surface_count():
		var a := m.surface_get_arrays(k); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix := PackedInt32Array(); if a[Mesh.ARRAY_INDEX] != null: ix = a[Mesh.ARRAY_INDEX]
		var c := ix.size() if ix.size() else v.size()
		for j in range(0, c - 2, 3):
			var a0 := v[ix[j] if ix.size() else j]; var a1 := v[ix[j + 1] if ix.size() else j + 1]; var a2 := v[ix[j + 2] if ix.size() else j + 2]
			var nn := (a2 - a0).cross(a1 - a0); var o_ := (a0 + a1 + a2) / 3.0
			if o_.y < .34 or nn.y < -.2 * nn.length() or nn.dot(Vector3(o_.x, .3, o_.z * .3)) < 0.0: # yalniz disa ve yukari bakan yuzler
				continue
			t += nn.length() * (1.6 if o_.y > .8 else .7); A.append(t); V.append_array([a0, a1, a2])
	for k in n:
		var j := A.bsearch(r.randf() * t); if j >= A.size(): continue
		var u := r.randf(); var w := r.randf(); if u + w > 1.0: u = 1.0 - u; w = 1.0 - w
		var m_ := V[j * 3] + (V[j * 3 + 1] - V[j * 3]) * u + (V[j * 3 + 2] - V[j * 3]) * w; var nr := (V[j * 3 + 2] - V[j * 3]).cross(V[j * 3 + 1] - V[j * 3]).normalized(); var e1 := nr.cross(Vector3(.31, .22, .92)).normalized(); var e2 := nr.cross(e1); var R := r.randf_range(.05, .15)
		for i in 11: # her topak ic ice gecmis kucuk kabarciklardan olusur
			var h := r.randf() * TAU; var d := sqrt(r.randf()) * R; var g := lerpf(.040, .014, d / R) * r.randf_range(.8, 1.25)
			s.kure(q * (m_ + (e1 * cos(h) + e2 * sin(h)) * d + nr * g * .25), Vector3.ONE * g, 9, 5, Color(.90, .92, .94) if i % 3 else Color(.95, .97, .98))


func s35() -> void: # oto yikama: fayansli duvar, kopuklu araba, islak zemin, basincli yikama makinesi
	atolye(rk(226, 232, 236), rk(36, 96, 160), rk(112, 116, 118), 4.8)
	var s := Ic.new(); var ko := Color(.93, .95, .97)
	s.puruz = .25 # fayans kaplama
	for q: Array in [[Vector3(0, 1.10, -4.985), Vector3(5, 2.2, .01)], [Vector3(-2.485, 1.10, -2.5), Vector3(.01, 2.2, 5)], [Vector3(2.485, 1.10, -2.5), Vector3(.01, 2.2, 5)]]: s.kutu(q[0], q[1], al(rk(212, 226, 236), KARO))
	for q: Array in [[Vector3(0, 1.24, -4.975), Vector3(5, .16, .01)], [Vector3(-2.475, 1.24, -2.5), Vector3(.01, .16, 5)], [Vector3(2.475, 1.24, -2.5), Vector3(.01, .16, 5)]]: s.kutu(q[0], q[1], rk(26, 86, 160))
	s.puruz = .06; s.dondur([Vector2(1.0, .0), Vector2(.96, .004), Vector2(0, .005)], 40, rk(70, 76, 80), Vector3(0, 0, -2.4), Vector3(1.75, 1, 2.35)) # islak zemin
	for k in 5: s.dondur([Vector2(.5, .0), Vector2(.46, .004), Vector2(0, .005)], 24, rk(74, 80, 84), Vector3(r.randf_range(-1.9, 1.9), .001 * k, r.randf_range(-1.0, -.3)), Vector3(r.randf_range(.6, 1.2), 1, r.randf_range(.4, .8)))
	s.puruz = .45; s.metal = .5; s.kutu(Vector3(0, .008, -.36), Vector3(4.4, .010, .22), rk(52, 54, 56)) # gider izgarasi
	for k in 44: s.kutu(Vector3(-2.15 + k * .1, .015, -.36), Vector3(.030, .006, .18), rk(16, 17, 18))
	s.metal = 0; s.puruz = .5
	kopuk(s, Araba.model(0, Araba.malzeme(0), 0), Transform3D(Basis.IDENTITY, Vector3(0, 0, -2.45)), 190) # kopuk: arabanin ustu ve yanlari
	for k in 46: # yere akan kopuk
		var g := r.randf_range(.05, .16); s.kure(Vector3(r.randf_range(-1.45, 1.45), .008, r.randf_range(-1.2, -.42) if k % 3 else r.randf_range(-4.2, -1.2)), Vector3(g, g * .22, g * r.randf_range(.6, 1.0)), 12, 6, ko)
	s.puruz = .3; s.kutu(Vector3(1.86, .42, -3.55), Vector3(.52, .62, .78), rk(222, 170, 18)); s.kutu(Vector3(1.86, .80, -3.55), Vector3(.44, .16, .60), rk(30, 31, 34)) # basincli yikama makinesi
	for z: float in [-3.85, -3.25]: s.boru(Vector3(1.56, .14, z), Vector3(1.64, .14, z), .14, .14, 18, rk(26, 26, 28))
	for k in 7: s.simit(Vector3(2.44, 1.72, -2.55), .19 + (k % 3) * .022, .015, rk(28, 28, 30), Basis(Vector3.FORWARD, PI * .5), 30, 6) # duvarda sarili hortum
	s.boru(Vector3(2.40, 1.52, -2.55), Vector3(1.70, .03, -2.35), .014, .014, 7, rk(28, 28, 30)); s.boru(Vector3(1.70, .03, -2.35), Vector3(1.24, .95, -1.52), .014, .014, 7, rk(28, 28, 30))
	s.metal = .7; s.boru(Vector3(1.24, .95, -1.52), Vector3(1.02, .74, -1.80), .016, .010, 8, rk(180, 182, 186)); s.metal = 0
	s.puruz = .35; s.boru(Vector3(-2.02, .10, -1.35), Vector3(-2.02, .72, -1.35), .24, .24, 24, rk(186, 30, 30)); s.dondur([Vector2(.24, .72), Vector2(.22, .82), Vector2(.10, .90), Vector2(0, .91)], 24, rk(30, 31, 34), Vector3(-2.02, 0, -1.35)); s.simit(Vector3(-1.78, .14, -1.15), .20, .024, rk(36, 36, 40), Basis.IDENTITY, 26, 7) # supurge
	for k in 3: s.puruz = .4; s.boru(Vector3(-1.75 + k * .30, 0, -4.35 + (k % 2) * .2), Vector3(-1.75 + k * .30, .30, -4.35 + (k % 2) * .2), .115, .145, 20, [rk(200, 40, 36), rk(30, 90, 170), rk(236, 200, 40)][k]); s.kure(Vector3(-1.75 + k * .30, .30, -4.35 + (k % 2) * .2), Vector3(.13, .06, .13), 14, 7, ko)
	s.metal = .4; s.boru(Vector3(-2.44, 2.05, -4.6), Vector3(-2.44, 2.05, -1.7), .010, .010, 6, rk(150, 152, 156)); s.metal = 0 # asili bezler
	for k in 9: s.puruz = .95; s.kutu(Vector3(-2.42, 1.86 - (k % 2) * .03, -4.45 + k * .32), Vector3(.012, .40 - (k % 3) * .04, .26), al([rk(236, 190, 40), rk(40, 110, 190), rk(224, 226, 228), rk(206, 60, 50)][k % 4], KUMAS))
	o.ekle(s, kat(0, 0, 0)); oto(0, 0, 0, -2.45, 0, .80)
	raf(kat(.35, 1.30, -4.72), 1.9, 1.05, .24, 3, siseler([rk(236, 238, 240), rk(30, 100, 190), rk(214, 60, 40), rk(240, 196, 40), rk(50, 150, 90)], .085), rk(110, 116, 124), rk(196, 206, 214))
	usta("mont", 1.42, -1.22, 128, .30, "bak", .3); usta("usta", -1.30, -1.95, -78, .66, "bak", .6)


func ce_() -> Color:
	return rk(180, 182, 186)


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	ur = Image.load_from_file(a[0])
	var doku_ := ur.duplicate() as Image
	doku_.generate_mipmaps()
	var mt := ShaderMaterial.new()
	mt.shader = Shader.new()
	mt.shader.code = "shader_type spatial; render_mode cull_disabled; uniform sampler2D urun : source_color, filter_linear_mipmap_anisotropic, repeat_disable; varying vec3 P; varying vec3 NORMAL_W;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); } float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { P = VERTEX; NORMAL_W = NORMAL; }
void fragment() { vec3 a = pow(COLOR.rgb, vec3(2.2)); float k = COLOR.a, r = UV.x;
if (UV2.x >= 0.) a = texture(urun, UV2).rgb;
else if (abs(k - .5) < .05) { float y = P.y * 1.3 + P.z; float g = n(vec2(P.x * 1.7 + y * .4, y * 34.)) * .6 + n(vec2(P.x * 6., y * 130.)) * .4; a *= .62 + .62 * g; r = mix(r, r * 1.25, g); if (abs(NORMAL.y) > 2.) a *= 1.; }
else if (abs(k - .3) < .05) { vec2 c = P.xz / .40, f = fract(c); float e = min(min(f.x, 1. - f.x), min(f.y, 1. - f.y)), d = smoothstep(.006, .016, e); a *= (.90 + .14 * h(floor(c))) * (.86 + .22 * n(P.xz * 9.)) * mix(.5, 1., d); r = mix(.8, r, d); }
else if (abs(k - .9) < .05) { vec2 q = P.xz - vec2(.05, -1.), g = floor(q / .022) * .022; float bx = max(abs(q.x) / 1.1, abs(q.y) / .75), e = abs(fract(g.x / .44) - .5) * 2. + abs(fract(g.y / .375) - .5) * 2.;
vec3 c1 = vec3(.27, .022, .022), c2 = vec3(.018, .032, .085), c3 = vec3(.50, .37, .19), c4 = vec3(.03, .10, .06); a = c1; if (e < .95) a = c3; if (e < .80) a = c2; if (e < .52) a = c1; if (e < .32) a = c3; if (e < .16) a = c4;
if (bx > .80) { a = c2; if (abs(fract((abs(g.x) + abs(g.y)) / .15) - .5) < .22) a = c3; } if (bx > .93) a = c1; if (abs(bx - .80) < .014) a = c3; a *= .78 + .36 * n(P.xz * 320.); }
else if (abs(k - .8) < .03) { a = mix(vec3(.13, .14, .16), vec3(.50, .53, .56), smoothstep(1.06, 1.30, P.y + .05 * sin(P.z * 9.))); a *= .86 + .20 * smoothstep(1.2, 2.0, P.y); a += .16 * smoothstep(.16, .12, abs(fract((P.z + P.y * .4) / .9) - .5)); }
else if (abs(k - .6) < .04) { vec2 q = abs(NORMAL_W.y) > .6 ? P.xz : vec2(P.x + P.z, P.y); vec2 q2 = vec2(q.x * .8 - q.y * .6, q.x * .6 + q.y * .8), q3 = vec2(q.x * .5 + q.y * .87, q.y * .5 - q.x * .87); float b1 = n(q2 * 1.9 + 3.) * .55 + n(q3 * 3.7 + 9.) * .45, b2 = n(q3 * 7.3) * .6 + n(q2 * 13.1) * .4, b3 = n(q * 47.), le = smoothstep(.52, .80, b1 * .6 + b2 * .4); a *= (.80 + .30 * b2) * (.92 + .16 * b3) * mix(1., .55, le * (abs(NORMAL_W.y) > .6 ? 1. : .35)); if (abs(NORMAL_W.y) <= .6) a *= mix(.62, 1., smoothstep(-.05, .45, P.y + .22 * b1)); r = mix(r, .30, le * .8); }
else if (abs(k - .7) < .05) a *= .84 + .26 * n(vec2(P.x + P.z * .7, P.y) * 420.);
ALBEDO = a; ROUGHNESS = r; METALLIC = UV.y; SPECULAR = .5; if (k < .15) { ALBEDO = vec3(0.); EMISSION = a * 2.4; } else if (k < .25) { ALBEDO = vec3(0.); EMISSION = a * 1.6; } }"
	mt.set_shader_parameter("urun", ImageTexture.create_from_image(doku_))
	var mc := StandardMaterial3D.new()
	mc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mc.vertex_color_use_as_albedo = true; mc.roughness = .04; mc.cull_mode = BaseMaterial3D.CULL_DISABLED
	var sv := SubViewport.new()
	sv.size = Vector2i(1280, 1024); sv.own_world_3d = true; sv.msaa_3d = Viewport.MSAA_8X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; sv.positional_shadow_atlas_size = 8192; sv.mesh_lod_threshold = 0.0
	root.add_child(sv)
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_ULTRA, false, .5, 2, 50, 300)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_ULTRA, false, .5, 4, 50, 300)
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
	RenderingServer.environment_set_sdfgi_ray_count(RenderingServer.ENV_SDFGI_RAY_COUNT_128)
	RenderingServer.environment_set_sdfgi_frames_to_converge(RenderingServer.ENV_SDFGI_CONVERGE_IN_30_FRAMES)
	var kam := Camera3D.new()
	sv.add_child(kam)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var de := ShaderMaterial.new() # derinlik: camdan uzaklik / 3.2 m, dogrudan sRGB baytina
	de.shader = Shader.new()
	de.shader.code = "shader_type spatial; render_mode unshaded, cull_disabled, depth_test_disabled, fog_disabled; uniform sampler2D dd : hint_depth_texture, repeat_disable, filter_nearest; void vertex() { POSITION = vec4(VERTEX.xy, 1., 1.); } void fragment() { vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., texture(dd, SCREEN_UV).r, 1.); float d = clamp((-v.z / v.w - 8.) / 3.2, 0., 1.); ALBEDO = vec3(mix(d / 12.92, pow((d + .055) / 1.055, 2.4), step(.04045, d))); }"
	var dm := MeshInstance3D.new()
	dm.mesh = QuadMesh.new(); dm.mesh.size = Vector2(2, 2); dm.material_override = de; dm.custom_aabb = AABB(Vector3.ONE * -50, Vector3.ONE * 100); dm.visible = false; dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sv.add_child(dm)
	var duz := Environment.new()
	duz.background_mode = Environment.BG_COLOR; duz.background_color = Color.WHITE
	var no := []
	for q in (a[2].split(",") if a.size() > 2 else PackedStringArray(["8", "9", "10", "11", "12", "13", "14", "15", "16", "17", "18", "19", "20", "21", "22", "23", "24", "25", "26", "27"])):
		no.append(int(q))
	for k: int in no:
		r.seed = 100 + k
		sahne = Node3D.new()
		sv.add_child(sahne)
		cev = Environment.new()
		cev.background_mode = Environment.BG_COLOR; cev.background_color = Color(.70, .78, .88); cev.background_energy_multiplier = .7
		cev.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; cev.ambient_light_color = Color(1, .97, .93); cev.ambient_light_energy = .10
		cev.reflected_light_source = Environment.REFLECTION_SOURCE_BG
		cev.ssao_enabled = true; cev.ssao_radius = .35; cev.ssao_intensity = 2.6; cev.ssao_light_affect = .25
		cev.ssil_enabled = true; cev.ssil_radius = 1.6; cev.ssil_intensity = 1.0
		cev.sdfgi_enabled = true; cev.sdfgi_min_cell_size = .045; cev.sdfgi_cascades = 4; cev.sdfgi_use_occlusion = true; cev.sdfgi_bounce_feedback = .45; cev.sdfgi_energy = 1.0; cev.sdfgi_read_sky_light = true
		cev.tonemap_mode = Environment.TONE_MAPPER_FILMIC; cev.tonemap_white = 3.4; cev.tonemap_exposure = .62
		kam.environment = cev
		o = Ic.new()
		cam = Ic.new()
		var t0 := Time.get_ticks_msec()
		call("s%d" % k)
		var gun := SpotLight3D.new() # vitrinden giren gun isigi
		gun.light_color = Color(.86, .92, 1); gun.light_energy = 2.2; gun.spot_range = 12; gun.spot_angle = 40; gun.shadow_enabled = true; gun.light_size = .6
		sahne.add_child(gun)
		gun.look_at_from_position(Vector3(.8, 3.6, 4.2), Vector3(0, .7, -1.2))
		var mi := MeshInstance3D.new()
		mi.mesh = o.son(mt)
		sahne.add_child(mi)
		if cam.v.size():
			var ci := MeshInstance3D.new()
			ci.mesh = cam.son(mc)
			ci.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ci.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			sahne.add_child(ci)
		var yp := ReflectionProbe.new()
		yp.position = Vector3(0, H * .5, -D * .5); yp.size = Vector3(W + .3, H + .3, D + .3); yp.interior = true; yp.ambient_mode = ReflectionProbe.AMBIENT_COLOR; yp.ambient_color = Color(1, .97, .93); yp.ambient_color_energy = .55; yp.update_mode = ReflectionProbe.UPDATE_ALWAYS; yp.box_projection = true; yp.enable_shadows = true; yp.max_distance = 8; yp.origin_offset = Vector3(.15, .15, 0)
		sahne.add_child(yp)
		for q in ACI.size():
			if a.size() > 3 and str(q) not in a[3].split(","): # deneme: yalniz istenen acilar
				continue
			var cx: float = -UZ * ACI[q] # bakis +x'e ise goz solda
			kam.set_frustum(H * (UZ - .02) / UZ, Vector2(-cx, 0) * (UZ - .02) / UZ, UZ - .02, UZ + D + 1.0)
			kam.position = Vector3(cx, H * .5, UZ)
			for i in 60 if q == 0 or a.size() > 3 else 36:
				await process_frame
			sv.get_texture().get_image().save_jpg("%s/%d_%d.jpg" % [a[1], k, q], .97)
			dm.visible = true; kam.environment = duz; sv.msaa_3d = Viewport.MSAA_DISABLED
			for i in 3:
				await process_frame
			sv.get_texture().get_image().save_png("%s/%d_%d_d.png" % [a[1], k, q])
			dm.visible = false; kam.environment = cev; sv.msaa_3d = Viewport.MSAA_8X
		print("dukkan %d: %d nokta, %d ms" % [k, o.v.size(), Time.get_ticks_msec() - t0])
		sahne.queue_free()
		await process_frame
	quit()
