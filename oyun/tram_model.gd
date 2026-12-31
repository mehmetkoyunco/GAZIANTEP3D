class_name TramModel
extends RefCounted
## Tramvay hattinin direkleri ve durak esyalari (foto: YG01, CC BY 4.0). Yerel +z: rayin ya da gelen yolcunun oldugu yon.
## Opak yuzler tram_esya, camlar tram_camlik, yazi ve panolar tram_pano golgelendiricisiyle cizilir.

const YESIL := Color(.125, .345, .270)
const ANTRASIT := Color(.185, .200, .215)
const GALVANIZ := Color(.40, .41, .41)
const CELIK := Color(.70, .71, .72)
const BEYAZ := Color(.88, .88, .86)
const CAM := Color(.62, .76, .71, .17)
const SUTLU := Color(.80, .87, .84, .82)
const ISIK := Color(1.0, .90, .70, 0.0)


## Dortgen: on yuzu n yonune bakar, kose sirasi onemsiz
static func _yuz(y: Yapi, a: Vector3, b: Vector3, d: Vector3, e: Vector3, r: Color, n: Vector3, nn := []) -> void:
	if (d - a).cross(b - a).dot(n) < 0.0:
		y.levha(e, d, b, a, r, [], [nn[3], nn[2], nn[1], nn[0]] if nn.size() == 4 else [n, n, n, n])
	else:
		y.levha(a, b, d, e, r, [], nn if nn.size() == 4 else [n, n, n, n])


## (z, y) duzleminde kivrilan dikdortgen kesitli kiris. P: orta cizgi, H: yari kalinlik, w: en
static func _kiris(y: Yapi, x: float, P: Array, H: Array, w: float, r: Color, s := 1.0) -> void:
	var n := P.size()
	var N: Array[Vector2] = []
	for i in n:
		var d: Vector2 = (P[mini(i + 1, n - 1)] - P[maxi(i - 1, 0)]).normalized()
		N.append(Vector2(-d.y, d.x))
	var k := func(i: int, t: float, e: float) -> Vector3:
		var q: Vector2 = P[i] + N[i] * H[i] * t
		return Vector3(x + e * w * .5, q.y, q.x * s)
	for i in n - 1:
		for t: float in [1.0, -1.0]:
			var a := Vector3(0, N[i].y * t, N[i].x * t * s)
			var b := Vector3(0, N[i + 1].y * t, N[i + 1].x * t * s)
			_yuz(y, k.call(i, t, -1.0), k.call(i, t, 1.0), k.call(i + 1, t, 1.0), k.call(i + 1, t, -1.0), r, (a + b).normalized(), [a, a, b, b])
			_yuz(y, k.call(i, 1.0, t), k.call(i + 1, 1.0, t), k.call(i + 1, -1.0, t), k.call(i, -1.0, t), r, Vector3(t, 0, 0))
	for i: int in [0, n - 1]:
		var d: Vector2 = (P[1] - P[0]) if i == 0 else (P[n - 2] - P[n - 1])
		_yuz(y, k.call(i, 1.0, -1.0), k.call(i, 1.0, 1.0), k.call(i, -1.0, 1.0), k.call(i, -1.0, -1.0), r, Vector3(0, -d.y, -d.x * s).normalized())


## Iki rayin arasindaki direk: kademeli yesil govde, iki yana konsollar, tepede cift kollu lamba.
## Kollar 1.9 m'ye gore kurulur, golgelendirici raya uzatir.
static func direk(m: Material, lod := 0, yan := false) -> ArrayMesh:
	var y := Yapi.new()
	y.puruz = .50
	y.metal = .15
	var sg := 6 if lod else 14
	y.boru(Vector3(0, .02, 0), Vector3(0, 3.28, 0), .137, .130, sg, YESIL, false)
	y.boru(Vector3(0, 3.28, 0), Vector3(0, 3.42, 0), .130, .096, sg, YESIL, false)
	y.boru(Vector3(0, 3.42, 0), Vector3(0, 8.95, 0), .096, .078, sg, YESIL)
	if not lod:
		y.boru(Vector3(0, .03, 0), Vector3(0, .062, 0), .235, .235, 16, YESIL)
		for k in 8:
			var a := TAU * k / 8
			y.boru(Vector3(cos(a) * .19, .06, sin(a) * .19), Vector3(cos(a) * .19, .115, sin(a) * .19), .019, .019, 6, GALVANIZ)
		y.kutu(Vector3(0, .80, .127), Vector3(.095, .27, .022), YESIL.darkened(.12))
		y.kutu(Vector3(0, .80, .139), Vector3(.022, .022, .006), GALVANIZ)
	y.puruz = .9
	y.metal = 0.0
	if not lod:
		y.kutu(Vector3(0, .005, 0), Vector3(.72, .05, .72), Color(.60, .57, .52))
	y.puruz = .5
	y.metal = .5
	var g := Color(.27, .28, .285)
	var iz := Color(.36, .22, .17)
	var s5 := 4 if lod else 7
	for h: float in [6.03, 7.05]:
		y.kutu(Vector3(0, h, 0), Vector3(.26, .16, .25), g)
		if not lod:
			for e: float in [-.055, .055]:
				for q: float in [-.095, .095]:
					y.boru(Vector3(-.20, h + e, q), Vector3(.20, h + e, q), .010, .010, 5, GALVANIZ)
	for s: float in ([1.0] if yan else [1.0, -1.0]):
		var kol := func(a: Vector2, b: Vector2, r: float, re: Color) -> void:
			y.boru(Vector3(a.x * s, a.y, 0), Vector3(b.x * s, b.y, 0), r, r, s5, re, not lod)
		if not lod: # yalitkanlar: kahverengi, bogumlu
			for q: Array in [[Vector2(.13, 7.05), Vector2(.42, 7.05)], [Vector2(.13, 6.06), Vector2(.38, 6.19)], [Vector2(.13, 5.99), Vector2(.44, 5.98)]]:
				kol.call(q[0], q[1], .021, iz)
				for t: float in [.35, .55, .75]:
					var o: Vector2 = (q[0] as Vector2).lerp(q[1], t)
					var d: Vector2 = ((q[1] - q[0]) as Vector2).normalized() * .016
					kol.call(o - d, o + d, .042, iz)
		kol.call(Vector2(.42 if not lod else .13, 7.05), Vector2(2.12, 6.985), .024, g)
		kol.call(Vector2(.38, 6.19) if not lod else Vector2(.13, 6.06), Vector2(1.84, 6.955), .021, g)
		kol.call(Vector2(.44 if not lod else .13, 5.98), Vector2(2.24, 5.905), .019, g)
		if not lod:
			kol.call(Vector2(1.98, 6.99), Vector2(2.02, 5.91), .004, g)
			kol.call(Vector2(2.17, 5.91), Vector2(2.17, 5.74), .012, g)
			kol.call(Vector2(2.18, 5.745), Vector2(1.90, 5.525), .010, g)
			kol.call(Vector2(1.90, 6.985), Vector2(1.90, 6.80), .013, g)
			y.kutu(Vector3(1.90 * s, 5.52, 0), Vector3(.03, .035, .06), GALVANIZ)
	# lamba kollari
	y.metal = .15
	for s: float in [1.0, -1.0]:
		var P := [Vector2(.02, 8.35), Vector2(.36, 8.76), Vector2(.78, 9.02), Vector2(1.22, 9.12), Vector2(1.52, 9.13)] if not lod else [Vector2(.02, 8.4), Vector2(.78, 9.02), Vector2(1.52, 9.13)]
		for i in P.size() - 1:
			y.boru(Vector3(P[i].x * s, P[i].y, 0), Vector3(P[i + 1].x * s, P[i + 1].y, 0), .034, .032, s5, YESIL, false)
		y.kure(Vector3(1.80 * s, 9.15, 0), Vector3(.38, .065, .135), 6 if lod else 12, 3 if lod else 5, Color(.46, .48, .48))
		y.kure(Vector3(1.80 * s, 9.108, 0), Vector3(.28, .072, .105), 6 if lod else 10, 2 if lod else 4, Color(1, .90, .72, 0.0)) # bombeli cam
	return y.ag(m)


const SAP := [Vector2(0, .10), Vector2(0, 2.34), Vector2(.022, 2.45), Vector2(.085, 2.545), Vector2(.18, 2.61), Vector2(.30, 2.645), Vector2(1.20, 2.76), Vector2(2.06, 2.87)]


## Durak siginagi, 3 m'lik bir bolum. ada: ortadan iki yana acilan cati
static func siginak(m: Material, cam: Material, lod := 0, ada := false) -> ArrayMesh:
	var y := Yapi.new()
	y.puruz = .42
	y.metal = .25
	var yan: Array = [1.0, -1.0] if ada else [1.0]
	for x: float in [-.98, .98]:
		if lod:
			y.kutu(Vector3(x, 1.25, 0), Vector3(.10, 2.5, .10), ANTRASIT)
		else:
			y.puruz = .55
			y.boru(Vector3(x, 0, 0), Vector3(x, .13, 0), .115, .085, 12, ANTRASIT.darkened(.15)) # dokum ayak
			y.puruz = .42
		for s: float in yan:
			if lod:
				_kiris(y, x, [Vector2(0, 2.45), Vector2(.30, 2.645), Vector2(2.06, 2.87)], [.05, .055, .035], .09, ANTRASIT, s)
			else:
				_kiris(y, x, SAP, [.05, .05, .052, .055, .058, .060, .050, .032], .092, ANTRASIT, s)
	if lod: # uzakta ve golgede: cati tek levha
		for s: float in yan:
			for t: float in [1.0, -1.0]:
				_yuz(y, Vector3(-1.5, 2.66, .10 * s), Vector3(1.5, 2.66, .10 * s), Vector3(1.5, 2.91, 2.0 * s), Vector3(-1.5, 2.91, 2.0 * s), Color(.72, .79, .76), Vector3(0, t, 0))
		return y.ag(m)
	y.kutu(Vector3(0, 2.32, 0), Vector3(3.0, .05, .05), ANTRASIT)
	y.kutu(Vector3(0, .17, 0), Vector3(3.0, .045, .045), ANTRASIT)
	for s: float in yan:
		y.boru(Vector3(0, 2.690, .22 * s), Vector3(0, 2.918, 2.0 * s), .007, .007, 4, ANTRASIT, false) # iki camin eki
		y.boru(Vector3(-1.5, 2.675, .16 * s), Vector3(1.5, 2.675, .16 * s), .012, .012, 5, ANTRASIT, false)
		y.boru(Vector3(-.95, 2.735, 1.18 * s), Vector3(.95, 2.735, 1.18 * s), .036, .036, 8, ANTRASIT) # isik borusu
		y.levha(Vector3(-.62, 2.697, 1.15 * s - .022), Vector3(.62, 2.697, 1.15 * s - .022), Vector3(.62, 2.697, 1.15 * s + .022), Vector3(-.62, 2.697, 1.15 * s + .022), ISIK)
	var me := y.ag(m)
	var c := Yapi.new()
	for s: float in yan:
		for e: float in [-1.0, 1.0]:
			_yuz(c, Vector3(e * .006, 2.695, .16 * s), Vector3(e * 1.497, 2.695, .16 * s), Vector3(e * 1.497, 2.932, 2.02 * s), Vector3(e * .006, 2.932, 2.02 * s), SUTLU, Vector3.UP)
	for q: Array in [[-1.5, -1.03], [-.93, -.01], [.01, .93], [1.03, 1.5]]:
		_yuz(c, Vector3(q[0], .20, 0), Vector3(q[1], .20, 0), Vector3(q[1], 2.29, 0), Vector3(q[0], 2.29, 0), CAM, Vector3.BACK)
	return c.ag(cam, me)


## Peronun girisi: kemerli yesil alin, cam yan duvarlar. Yerel x peronun eni (3 m'ye gore), +z disari
static func giris(m: Material, cam: Material, lod := 0) -> ArrayMesh:
	var y := Yapi.new()
	y.puruz = .42
	y.metal = .25
	for x: float in [-1.46, 1.46]:
		for z: float in [-1.56, 0.0, 1.56]:
			y.kutu(Vector3(x, 1.36, z), Vector3(.085, 2.72, .085), ANTRASIT)
			if not lod:
				y.kutu(Vector3(x, .012, z), Vector3(.20, .024, .20), ANTRASIT)
		y.kutu(Vector3(x, 2.70, 0), Vector3(.07, .09, 3.1), ANTRASIT)
		if not lod:
			for h: float in [.16, 2.36]:
				y.kutu(Vector3(x, h, 0), Vector3(.04, .045, 3.05), ANTRASIT)
	var alt := func(x: float) -> float: return 2.64 + .13 * (1.0 - pow(x / 1.74, 2.0))
	var ust := func(x: float) -> float: return 2.79 + .53 * (1.0 - pow(x / 1.74, 2.0))
	var n := 4 if lod else 14
	y.puruz = .38
	y.metal = 0.0
	var ys := Color(.075, .275, .185)
	var c := Yapi.new()
	for i in n:
		var a := lerpf(-1.74, 1.74, float(i) / n)
		var b := lerpf(-1.74, 1.74, float(i + 1) / n)
		for z: float in [1.60, -1.60]: # iki uctaki yesil alinlar
			for t: float in [1.0, -1.0]:
				_yuz(y, Vector3(a, alt.call(a), z + t * .035), Vector3(b, alt.call(b), z + t * .035), Vector3(b, ust.call(b), z + t * .035), Vector3(a, ust.call(a), z + t * .035), ys, Vector3(0, 0, t))
			_yuz(y, Vector3(a, ust.call(a), z - .035), Vector3(b, ust.call(b), z - .035), Vector3(b, ust.call(b), z + .035), Vector3(a, ust.call(a), z + .035), ys, Vector3.UP)
			_yuz(y, Vector3(a, alt.call(a), z - .035), Vector3(b, alt.call(b), z - .035), Vector3(b, alt.call(b), z + .035), Vector3(a, alt.call(a), z + .035), ys, Vector3.DOWN)
		var q := [Vector3(a, ust.call(a) - .07, -1.565), Vector3(b, ust.call(b) - .07, -1.565), Vector3(b, ust.call(b) - .07, 1.565), Vector3(a, ust.call(a) - .07, 1.565)]
		if lod:
			for t: float in [1.0, -1.0]:
				_yuz(y, q[0], q[1], q[2], q[3], Color(.72, .79, .76), Vector3(0, t, 0))
		else:
			_yuz(c, q[0], q[1], q[2], q[3], SUTLU, Vector3.UP)
	if lod:
		return y.ag(m)
	y.puruz = .42
	y.metal = .25
	y.kutu(Vector3(0, 3.215, 0), Vector3(.05, .05, 3.1), ANTRASIT)
	y.boru(Vector3(0, 3.13, -.62), Vector3(0, 3.13, .62), .036, .036, 8, ANTRASIT)
	y.levha(Vector3(-.024, 3.091, -.55), Vector3(.024, 3.091, -.55), Vector3(.024, 3.091, .55), Vector3(-.024, 3.091, .55), ISIK)
	for x: float in [-1.46, 1.46]:
		for q: Array in [[-1.51, -.05], [.05, 1.51]]:
			_yuz(c, Vector3(x, .19, q[0]), Vector3(x, .19, q[1]), Vector3(x, 2.33, q[1]), Vector3(x, 2.33, q[0]), CAM, Vector3.RIGHT)
	return c.ag(cam, y.ag(m))


## Cam korkuluk, 1.55 m: dokum ayakli dikmeler, parlak ust boru, arada cam. Golgelendirici rampanin egimine yatirir
static func korkuluk(m: Material, cam: Material, lod := 0) -> ArrayMesh:
	var y := Yapi.new()
	for x: float in [-.775, .775]:
		y.puruz = .45
		y.metal = .3
		y.boru(Vector3(x, .0, 0), Vector3(x, 1.05, 0), .026, .026, 5 if lod else 9, ANTRASIT, false)
		if not lod:
			y.metal = .75
			y.puruz = .38
			y.dondur([Vector2(.062, 0), Vector2(.060, .025), Vector2(.040, .06), Vector2(.034, .14), Vector2(.027, .15)], 10, CELIK.darkened(.12), Vector3(x, 0, 0))
			for h: float in [.20, 1.06]:
				y.boru(Vector3(x - .045, h, 0), Vector3(x + .045, h, 0), .038, .038, 8, CELIK.darkened(.1))
	y.metal = .85
	y.puruz = .24
	y.boru(Vector3(-.775, 1.06, 0), Vector3(.775, 1.06, 0), .027, .027, 5 if lod else 10, CELIK, false)
	if lod:
		return y.ag(m)
	y.boru(Vector3(-.775, .20, 0), Vector3(.775, .20, 0), .019, .019, 7, CELIK, false)
	y.boru(Vector3(-.775, .975, 0), Vector3(.775, .975, 0), .015, .015, 7, CELIK, false)
	var c := Yapi.new()
	_yuz(c, Vector3(-.735, .23, 0), Vector3(.735, .23, 0), Vector3(.735, .955, 0), Vector3(-.735, .955, 0), CAM, Vector3.BACK)
	return c.ag(cam, y.ag(m))


## Siginagin direklerine asili ahsap oturak
static func bank(m: Material) -> ArrayMesh:
	var y := Yapi.new()
	y.puruz = .5
	y.metal = .3
	for x: float in [-.62, .62]:
		_kiris(y, x, [Vector2(.0, .30), Vector2(.12, .37), Vector2(.30, .415), Vector2(.54, .425)], [.035, .030, .022, .014], .05, ANTRASIT)
		_kiris(y, x, [Vector2(.06, .38), Vector2(.075, .62), Vector2(.045, .92)], [.016, .014, .012], .04, ANTRASIT)
	y.puruz = .62
	y.metal = 0.0
	for k in 4:
		y.kutu(Vector3(0, .452, .165 + k * .112), Vector3(1.72, .032, .092), Color(.50, .335, .205).lightened(.03 * (k % 2)))
	for k in 2:
		y.kutu(Vector3(0, .665 + k * .125, .104 - k * .014), Vector3(1.72, .092, .026), Color(.50, .335, .205).lightened(.03 * (k % 2)), Basis(Vector3.RIGHT, -.10))
	return y.ag(m)


static func cop(m: Material) -> ArrayMesh:
	var y := Yapi.new()
	y.puruz = .42
	y.metal = .3
	y.boru(Vector3(0, 0, 0), Vector3(0, .05, 0), .12, .11, 12, ANTRASIT)
	y.boru(Vector3(0, .05, 0), Vector3(0, .24, 0), .03, .03, 8, ANTRASIT, false)
	y.boru(Vector3(0, .24, 0), Vector3(0, .84, 0), .175, .185, 18, ANTRASIT)
	y.metal = .8
	y.puruz = .28
	y.boru(Vector3(0, .80, 0), Vector3(0, .845, 0), .192, .192, 18, CELIK, false)
	y.metal = 0.0
	y.puruz = .95
	y.boru(Vector3(0, .843, 0), Vector3(0, .846, 0), .155, .155, 16, Color(.03, .03, .03))
	return y.ag(m)


## Tek birimlik yazi levhasi (x -0.5..0.5, y 0..1): on yuz yazi, arkasinda ince kutu
static func yazi(p: Material) -> ArrayMesh:
	var y := Yapi.new()
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	y.levha(Vector3(-.5, 1, 0), Vector3(.5, 1, 0), Vector3(.5, 0, 0), Vector3(-.5, 0, 0), Color(0, 0, 0), uv)
	var k := Color(.5, 0, 0)
	y.levha(Vector3(.5, 1, 0), Vector3(.5, 1, -.04), Vector3(.5, 0, -.04), Vector3(.5, 0, 0), k)
	y.levha(Vector3(-.5, 1, -.04), Vector3(-.5, 1, 0), Vector3(-.5, 0, 0), Vector3(-.5, 0, -.04), k)
	y.levha(Vector3(-.5, 1, -.04), Vector3(.5, 1, -.04), Vector3(.5, 1, 0), Vector3(-.5, 1, 0), k)
	y.levha(Vector3(-.5, 0, 0), Vector3(.5, 0, 0), Vector3(.5, 0, -.04), Vector3(-.5, 0, -.04), k)
	y.levha(Vector3(.5, 1, -.04), Vector3(-.5, 1, -.04), Vector3(-.5, 0, -.04), Vector3(.5, 0, -.04), k)
	return y.ag(p)


## Isikli pano (1.12 x 1.95 m'ye olceklenir): iki yuzunde resim, koyu cerceve
static func pano(p: Material, bx := 1.12, by := 1.95) -> ArrayMesh:
	var y := Yapi.new()
	var k := Color(.5, 0, 0)
	var cx := .035 / bx
	var cy := .035 / by
	for s: float in [1.0, -1.0]:
		var z := .030 * s - .03
		var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		var sol := -.5 * s
		var l := func(x0: float, x1: float, y0: float, y1: float, zz: float, r: Color, u: Array) -> void:
			y.levha(Vector3(x0, y1, zz), Vector3(x1, y1, zz), Vector3(x1, y0, zz), Vector3(x0, y0, zz), r, u)
		l.call(sol + cx * s, -sol - cx * s, cy, 1.0 - cy, z, Color(1, 0, 0), uv)
		var q := z + .008 * s
		l.call(sol, sol + cx * s, 0.0, 1.0, q, k, uv)
		l.call(-sol - cx * s, -sol, 0.0, 1.0, q, k, uv)
		l.call(sol + cx * s, -sol - cx * s, 1.0 - cy, 1.0, q, k, uv)
		l.call(sol + cx * s, -sol - cx * s, 0.0, cy, q, k, uv)
	var a := .008
	var b := -.068
	y.levha(Vector3(.5, 1, a), Vector3(.5, 1, b), Vector3(.5, 0, b), Vector3(.5, 0, a), k)
	y.levha(Vector3(-.5, 1, b), Vector3(-.5, 1, a), Vector3(-.5, 0, a), Vector3(-.5, 0, b), k)
	y.levha(Vector3(-.5, 1, b), Vector3(.5, 1, b), Vector3(.5, 1, a), Vector3(-.5, 1, a), k)
	y.levha(Vector3(-.5, 0, a), Vector3(.5, 0, a), Vector3(.5, 0, b), Vector3(-.5, 0, b), k)
	return y.ag(p)


## Hat girisindeki uyari levhasi: celik dikmede beyaz levha
static func levha(m: Material, p: Material) -> ArrayMesh:
	var y := Yapi.new()
	y.metal = .75
	y.puruz = .34
	for x: float in [-.285, .285]:
		y.boru(Vector3(x, -.02, -.02), Vector3(x, 1.52, -.02), .022, .022, 7, CELIK)
		y.dondur([Vector2(.055, 0), Vector2(.052, .02), Vector2(.034, .05), Vector2(.023, .11)], 9, CELIK, Vector3(x, 0, -.02))
		for h: float in [.62, 1.38]:
			y.kutu(Vector3(x * .95, h, -.004), Vector3(.05, .05, .05), CELIK)
	y.metal = 0.0
	y.puruz = .4
	y.levha(Vector3(.25, 1.47, -.012), Vector3(-.25, 1.47, -.012), Vector3(-.25, .53, -.012), Vector3(.25, .53, -.012), BEYAZ)
	var q := Yapi.new()
	q.levha(Vector3(-.25, 1.47, .004), Vector3(.25, 1.47, .004), Vector3(.25, .53, .004), Vector3(-.25, .53, .004), Color(1, 0, 0), [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	return q.ag(p, y.ag(m))


## Tramvay isigi: yesil direk, siyah kafa, siperlikli uc mercek (tram_isik). +z: tramvayin geldigi yon
static func isik(m: Material, mi: Material) -> ArrayMesh:
	var y := Yapi.new()
	var SIYAH := Color(.055, .058, .062)
	y.metal = .25
	y.puruz = .42
	y.boru(Vector3(0, -.02, 0), Vector3(0, 3.36, 0), .056, .050, 14, YESIL)
	y.dondur([Vector2(.15, 0), Vector2(.15, .025), Vector2(.075, .04), Vector2(.060, .10)], 14, YESIL)
	for k in 4:
		var a := TAU * k / 4.0 + PI * .25
		y.kutu(Vector3(cos(a) * .115, .035, sin(a) * .115), Vector3(.030, .035, .030), CELIK)
	y.kutu(Vector3(0, .85, .058), Vector3(.075, .22, .02), GALVANIZ)
	y.metal = .05
	y.puruz = .5
	for h: float in [2.52, 3.22]:
		y.boru(Vector3(0, h, -.02), Vector3(0, h, .16), .022, .022, 8, ANTRASIT)
	y.kutu(Vector3(0, 2.87, .235), Vector3(.27, .84, .17), SIYAH)
	y.kutu(Vector3(0, 2.87, .325), Vector3(.40, .97, .012), SIYAH) # arka plan levhasi
	var q := Yapi.new()
	for k in 3:
		var h := 3.135 - .265 * k
		var n := 18
		for i in n: # siperlik: ustte uzun, altta acik
			var a0 := lerpf(-.22, PI + .22, float(i) / n)
			var a1 := lerpf(-.22, PI + .22, float(i + 1) / n)
			var z0 := .335 + .15 * clampf(sin(a0) * 1.15 + .25, 0.0, 1.0)
			var z1 := .335 + .15 * clampf(sin(a1) * 1.15 + .25, 0.0, 1.0)
			var c0 := Vector3(cos(a0), sin(a0), 0)
			var c1 := Vector3(cos(a1), sin(a1), 0)
			var o := Vector3(0, h, 0)
			for t: float in [1.0, -1.0]:
				var r := .114 if t > 0.0 else .110
				_yuz(y, o + c0 * r + Vector3(0, 0, .33), o + c1 * r + Vector3(0, 0, .33), o + c1 * r + Vector3(0, 0, z1), o + c0 * r + Vector3(0, 0, z0), SIYAH, (c0 + c1).normalized() * t)
		q.levha(Vector3(-.108, h + .108, .334), Vector3(.108, h + .108, .334), Vector3(.108, h - .108, .334), Vector3(-.108, h - .108, .334), Color(k * .5, 0, 0), [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)])
	return q.ag(mi, y.ag(m))


## Uc kollu turnike: +z disari
static func turnike(m: Material) -> ArrayMesh:
	var y := Yapi.new()
	y.metal = .85
	y.puruz = .30
	y.kutu(Vector3(.30, .45, 0), Vector3(.17, .80, .26), CELIK)
	y.kutu(Vector3(.30, .03, 0), Vector3(.24, .06, .34), ANTRASIT)
	y.metal = .3
	y.boru(Vector3(.30, .86, -.17), Vector3(.30, .86, .17), .105, .105, 14, ANTRASIT)
	y.metal = .85
	for k in 3:
		var a := TAU * k / 3.0 + .52
		var d := Vector3(-.62, 0, 0).rotated(Vector3(0, .24, 1).normalized(), a)
		y.boru(Vector3(.20, .86, 0), Vector3(.20, .86, 0) + Vector3(minf(d.x * .8, -.16) if k else -.50, -absf(d.y) * .55 if k else 0.0, d.z * .5 if k else 0.0), .015, .015, 7, CELIK)
	y.metal = 0.0
	y.puruz = .2
	y.levha(Vector3(.265, .915, .172), Vector3(.335, .915, .172), Vector3(.335, .865, .172), Vector3(.265, .865, .172), Color(.10, .75, .22, 0.0))
	return y.ag(m)


## Tavana asili beyaz kubbe kamera
static func kamera(m: Material) -> ArrayMesh:
	var y := Yapi.new()
	y.puruz = .35
	y.boru(Vector3(0, .0, 0), Vector3(0, .10, 0), .02, .02, 6, BEYAZ, false)
	y.boru(Vector3(0, -.09, 0), Vector3(0, .0, 0), .085, .085, 14, BEYAZ)
	y.puruz = .12
	y.kure(Vector3(0, -.09, 0), Vector3(.075, .075, .075), 12, 5, Color(.03, .03, .035), Basis.IDENTITY, -90, 0)
	return y.ag(m)


## Beyaz cerceveli cam gise
static func gise(m: Material, cam: Material, p: Material) -> ArrayMesh:
	var y := Yapi.new()
	y.puruz = .45
	var w := 1.95
	var d := 1.55
	y.kutu(Vector3(0, .05, 0), Vector3(w, .10, d), Color(.50, .49, .47))
	for x: float in [-.5, .5]:
		for z: float in [-.5, .5]:
			y.kutu(Vector3(x * (w - .07), 1.18, z * (d - .07)), Vector3(.07, 2.26, .07), BEYAZ)
	for h: float in [.12, .98, 2.22]:
		for z: float in [-.5, .5]:
			y.kutu(Vector3(0, h, z * (d - .07)), Vector3(w, .06, .06), BEYAZ)
		for x: float in [-.5, .5]:
			y.kutu(Vector3(x * (w - .07), h, 0), Vector3(.06, .06, d), BEYAZ)
	for z: float in [-.5, .5]:
		y.kutu(Vector3(0, .55, z * (d - .10)), Vector3(w - .1, .84, .02), BEYAZ.darkened(.05))
	for x: float in [-.5, .5]:
		y.kutu(Vector3(x * (w - .10), .55, 0), Vector3(.02, .84, d - .1), BEYAZ.darkened(.05))
	y.kutu(Vector3(0, 2.33, 0), Vector3(w + .24, .14, d + .24), Color(.075, .275, .185))
	y.kutu(Vector3(0, 1.02, .40), Vector3(w - .2, .04, .55), Color(.45, .34, .24)) # banko
	y.levha(Vector3(-.4, 2.19, -.2), Vector3(.4, 2.19, -.2), Vector3(.4, 2.19, .2), Vector3(-.4, 2.19, .2), ISIK)
	var c := Yapi.new()
	for z: float in [-.5, .5]:
		_yuz(c, Vector3(-w * .47, 1.0, z * (d - .07)), Vector3(w * .47, 1.0, z * (d - .07)), Vector3(w * .47, 2.2, z * (d - .07)), Vector3(-w * .47, 2.2, z * (d - .07)), CAM, Vector3.BACK)
	for x: float in [-.5, .5]:
		_yuz(c, Vector3(x * (w - .07), 1.0, -d * .46), Vector3(x * (w - .07), 1.0, d * .46), Vector3(x * (w - .07), 2.2, d * .46), Vector3(x * (w - .07), 2.2, -d * .46), CAM, Vector3.RIGHT)
	var me := c.ag(cam, y.ag(m))
	var q := Yapi.new()
	var zz := d * .5 + .012
	q.levha(Vector3(-.22, 1.0, zz), Vector3(.22, 1.0, zz), Vector3(.22, .17, zz), Vector3(-.22, .17, zz), Color(1, 0, 0), [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	return q.ag(p, me)


## Yol kenarinda turuncu esnek duba, beyaz yansitici seritli
static func duba(m: Material) -> ArrayMesh:
	var y := Yapi.new()
	y.puruz = .55
	var t := Color(.93, .33, .07)
	y.boru(Vector3(0, 0, 0), Vector3(0, .035, 0), .11, .10, 12, Color(.07, .07, .07))
	y.boru(Vector3(0, .035, 0), Vector3(0, .75, 0), .040, .038, 10, t)
	for h: float in [.42, .58]:
		y.boru(Vector3(0, h, 0), Vector3(0, h + .07, 0), .0415, .041, 10, BEYAZ, false)
	return y.ag(m)
