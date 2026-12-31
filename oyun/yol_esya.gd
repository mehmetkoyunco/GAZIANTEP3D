extends RefCounted
## Yol esyalari: otokorkuluk, yon ve sokak levhalari, otobus duragi, kasis, GaziBis, bisiklet tamir noktasi, kamera (yerlerini araclar/levha.mjs belirler).
## lod 0 yakin, 1 uzak. Yerel +z: esyanin onu (levhada yazili yuz, durakta yol, korkulukta yol). Renk alfa: 1 sabit, .5 ornek rengi, 0 gece isigi

const GAL := Color(.58, .60, .615) # galvaniz
const KOYU := Color(.150, .162, .175)
const BEYAZ := Color(.93, .93, .91)
const YESIL := Color(0, .40, .235)
const MAVI := Color(.035, .28, .60)
const SARI := Color(.95, .72, .06)


static func model(ad: String, m: Material, lod := 0) -> Mesh:
	var y := Yapi.new()
	match ad:
		"otokor": _otokor(y, lod)
		"otlevha": _otlevha(y, lod)
		"tlevha": _direk(y, 2.70, .030, lod)
		"sdirek": _direk(y, 2.98, .034, lod)
		"slevha": _slevha(y)
		"durak": _durak(y, lod)
		"dlevha": _dlevha(y, lod)
		"kasis": _kasis(y, lod)
		"gbdok": _gbdok(y, lod)
		"gbbis": _gbbis(y, lod)
		"gbkule": _gbkule(y)
		"btamir": _btamir(y, lod)
		"edskam": _edskam(y, lod)
	return y.ag(m)


## Dortgen: on yuzu n yonune
static func _yz(y: Yapi, a: Vector3, b: Vector3, d: Vector3, e: Vector3, r: Color, n: Vector3) -> void:
	if (d - a).cross(b - a).dot(n) < 0.0:
		y.levha(e, d, b, a, r)
	else:
		y.levha(a, b, d, e, r)


## Iki dalgali celik kiris (yuzu +z), 2 m'de bir C dikme. Kirisin ustu 75 cm
static func _otokor(y: Yapi, lod: int) -> void:
	y.puruz = .42
	y.metal = .62
	var P: Array[Vector2] = [Vector2(.755, .034), Vector2(.730, .081), Vector2(.682, .081), Vector2(.626, .006), Vector2(.574, .006), Vector2(.518, .081), Vector2(.470, .081), Vector2(.445, .034)]
	if lod:
		P = [Vector2(.755, .034), Vector2(.705, .081), Vector2(.600, .006), Vector2(.495, .081), Vector2(.445, .034)]
	var N: Array[Vector3] = []
	for i in P.size():
		var d: Vector2 = P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]
		N.append(Vector3(0, d.y, -d.x).normalized())
	for i in P.size() - 1:
		var a := Vector3(-2, P[i + 1].x, P[i + 1].y)
		var b := Vector3(-2, P[i].x, P[i].y)
		var d := Vector3(2, P[i].x, P[i].y)
		var e := Vector3(2, P[i + 1].x, P[i + 1].y)
		var r := GAL.darkened(.16 if i == 2 or i == 4 else 0.0)
		y.levha(a, b, d, e, r, [], [N[i + 1], N[i], N[i], N[i + 1]])
		y.levha(e, d, b, a, GAL.darkened(.12), [], [-N[i + 1], -N[i], -N[i], -N[i + 1]])
	for x: float in [-1.0, 1.0]:
		if lod:
			y.kutu(Vector3(x, .22, -.11), Vector3(.10, .96, .06), GAL.darkened(.1))
			continue
		y.kutu(Vector3(x, .20, -.165), Vector3(.12, 1.0, .006), GAL.darkened(.06))
		y.kutu(Vector3(x - .057, .20, -.137), Vector3(.006, 1.0, .055), GAL.darkened(.10))
		y.kutu(Vector3(x + .057, .20, -.137), Vector3(.006, 1.0, .055), GAL.darkened(.10))
		y.kutu(Vector3(x, .60, -.055), Vector3(.10, .20, .115), GAL.darkened(.05))
		y.kutu(Vector3(x, .60, .010), Vector3(.030, .030, .010), GAL.darkened(.3))
	y.puruz = .25
	y.metal = 0.0
	y.kutu(Vector3(1.0, .60, .024), Vector3(.045, .075, .020), Color(.95, .95, .92)) # yansitici


## Yesil otoyol levhasi: sagda direk, sag serit ustune uzanan kol. Yazilari kurum.gd koyar
static func _otlevha(y: Yapi, lod: int) -> void:
	var sg := 14 if lod == 0 else 7
	y.puruz = .46
	y.metal = .5
	y.boru(Vector3(0, -.4, -.12), Vector3(0, 8.30, -.12), .165, .125, sg, GAL)
	y.metal = .0
	y.puruz = .85
	y.kutu(Vector3(0, .06, -.12), Vector3(.90, .34, .90), Color(.60, .59, .57))
	y.metal = .5
	y.puruz = .46
	for h: float in [6.55, 7.75]:
		y.boru(Vector3(0, h, -.12), Vector3(-9.10, h, -.12), .075, .060, sg / 2 + 1, GAL)
	if lod == 0:
		for i in 8:
			var x := -.6 - i * .42
			y.boru(Vector3(x, 6.55, -.12), Vector3(x - .42, 7.75, -.12) if i % 2 == 0 else Vector3(x - .42, 6.55, -.12), .028, .028, 5, GAL, false)
		for k in 9:
			y.kutu(Vector3(0, .9 + k * .32, .02), Vector3(.30, .022, .02), GAL.darkened(.1))
	y.puruz = .38
	y.metal = .0
	_pano(y, Vector3(-6.60, 7.13, 0), Vector2(5.20, 2.36), YESIL)
	_pano(y, Vector3(-5.10, 8.68, 0), Vector2(2.20, .58), YESIL)
	# saga ayrilan yolun oku
	var o := Vector3(-4.98, 6.52, .062)
	var b := Basis(Vector3(0, 0, 1), -PI * .25)
	_yz(y, o + b * Vector3(-.055, -.42, 0), o + b * Vector3(-.055, .10, 0), o + b * Vector3(.055, .10, 0), o + b * Vector3(.055, -.42, 0), BEYAZ, Vector3.BACK)
	_yz(y, o + b * Vector3(-.20, .08, 0), o + b * Vector3(0, .42, 0), o + b * Vector3(0, .42, 0), o + b * Vector3(.20, .08, 0), BEYAZ, Vector3.BACK)
	if lod == 0:
		for x: float in [-8.4, -6.6, -4.8]:
			y.kutu(Vector3(x, 7.13, -.045), Vector3(.06, 2.30, .05), GAL)


static func _pano(y: Yapi, m: Vector3, b: Vector2, r: Color) -> void: # beyaz kenarli levha, arkasi galvaniz
	y.kutu(m + Vector3(0, 0, .015), Vector3(b.x, b.y, .03), GAL.darkened(.08))
	for k in 2:
		var h := b * .5 - Vector2.ONE * (.055 if k else 0.0)
		var z := .034 + k * .014
		_yz(y, m + Vector3(-h.x, -h.y, z), m + Vector3(-h.x, h.y, z), m + Vector3(h.x, h.y, z), m + Vector3(h.x, -h.y, z), r if k else BEYAZ, Vector3.BACK)


static func _direk(y: Yapi, h: float, r: float, lod: int) -> void:
	y.puruz = .45
	y.metal = .55
	y.boru(Vector3(0, -.3, -.035), Vector3(0, h, -.035), r, r, 10 if lod == 0 else 5, GAL)
	if lod == 0:
		y.kutu(Vector3(0, h + .012, -.035), Vector3(r * 2.2, .024, r * 2.2), KOYU)


static func _slevha(y: Yapi) -> void: # sokak adi: mavi, beyaz kenarli, iki yuzu yazili
	y.puruz = .4
	y.kutu(Vector3.ZERO, Vector3(1.06, .24, .022), BEYAZ)
	for s: float in [1.0, -1.0]:
		var z := .0145 * s
		_yz(y, Vector3(-.516, -.106, z), Vector3(-.516, .106, z), Vector3(.516, .106, z), Vector3(.516, -.106, z), MAVI, Vector3(0, 0, s))


## Kapali otobus duragi: celik govde, arkasi ve yanlari cam (cam ayri ag), ahsap oturak, aln' ismin yeri
static func _durak(y: Yapi, lod: int) -> void:
	y.puruz = .42
	y.metal = .35
	for x: float in [-1.90, -.633, .633, 1.90]:
		y.kutu(Vector3(x, 1.12, -.62), Vector3(.07, 2.75, .07), KOYU)
	for x: float in [-1.90, 1.90]:
		y.kutu(Vector3(x, 1.12, .52), Vector3(.07, 2.75, .07), KOYU)
		y.kutu(Vector3(x, 2.36, -.05), Vector3(.06, .08, 1.10), KOYU)
	y.kutu(Vector3(0, 2.36, -.62), Vector3(3.80, .08, .06), KOYU)
	y.kutu(Vector3(0, .26, -.62), Vector3(3.80, .05, .05), KOYU)
	y.metal = .1
	y.kutu(Vector3(0, 2.60, .06), Vector3(4.16, .07, 1.62), Color(.80, .81, .82)) # cati
	y.kutu(Vector3(0, 2.475, .80), Vector3(4.16, .27, .045), MAVI.darkened(.22)) # alin: duragin adi
	y.kutu(Vector3(0, 2.475, -.72), Vector3(4.16, .27, .045), MAVI.darkened(.22))
	for x: float in [-2.06, 2.06]:
		y.kutu(Vector3(x, 2.475, .04), Vector3(.045, .27, 1.52), MAVI.darkened(.22))
	y.puruz = .7
	y.metal = 0.0
	for k in (4 if lod == 0 else 1):
		y.kutu(Vector3(-.32, .46, -.45 + k * .105 if lod == 0 else -.29), Vector3(2.42, .035, .09 if lod == 0 else .40), Color(.48, .32, .19).darkened(.07 * (k % 2)))
	y.puruz = .42
	y.metal = .35
	for x: float in [-1.35, -.32, .71]:
		y.kutu(Vector3(x, .21, -.29), Vector3(.05, .46, .34), KOYU)
	if lod == 0:
		y.kutu(Vector3(0, 2.555, .06), Vector3(1.20, .012, .10), Color(1.0, .95, .84, 0.0)) # gece yanan lamba
		_yz(y, Vector3(1.10, .95, -.582), Vector3(1.10, 1.95, -.582), Vector3(1.78, 1.95, -.582), Vector3(1.78, .95, -.582), Color(.90, .91, .90), Vector3.BACK) # hat cizelgesi
		for k in 7:
			_yz(y, Vector3(1.17, 1.72 - k * .10, -.579), Vector3(1.17, 1.76 - k * .10, -.579), Vector3(1.71 - (k * 7 % 4) * .06, 1.76 - k * .10, -.579), Vector3(1.71 - (k * 7 % 4) * .06, 1.72 - k * .10, -.579), Color(.30, .34, .40) if k else MAVI, Vector3.BACK)


static func durak_cam(m: Material) -> Mesh:
	var y := Yapi.new()
	var r := Color(.62, .76, .74, .20)
	for x: float in [-1.267, 0.0, 1.267]:
		y.levha(Vector3(x - .59, .29, -.62), Vector3(x - .59, 2.32, -.62), Vector3(x + .59, 2.32, -.62), Vector3(x + .59, .29, -.62), r)
	for x: float in [-1.90, 1.90]:
		y.levha(Vector3(x, .29, -.58), Vector3(x, 2.32, -.58), Vector3(x, 2.32, .48), Vector3(x, .29, .48), r)
	return y.ag(m)


## Otobus isareti: mavi levha, beyaz karede otobus; altta duragin adi (yaziyi kurum.gd koyar)
static func otobus_simge(y: Yapi, m: Vector3, b: float) -> void:
	var S := Color(.05, .05, .06)
	var k := func(x0: float, y0: float, x1: float, y1: float, z: float, r: Color) -> void:
		_yz(y, m + Vector3(x0, y0, z) * b, m + Vector3(x0, y1, z) * b, m + Vector3(x1, y1, z) * b, m + Vector3(x1, y0, z) * b, r, Vector3.BACK)
	k.call(-.5, -.5, .5, .5, 0.0, BEYAZ)
	k.call(-.36, -.20, .36, .30, .012, S)
	for i in 4:
		k.call(-.31 + i * .16, .02, -.18 + i * .16, .22, .024, BEYAZ)
	for x: float in [-.20, .20]:
		k.call(x - .075, -.30, x + .075, -.17, .024, S)
		k.call(x - .03, -.25, x + .03, -.20, .036, BEYAZ)


static func _dlevha(y: Yapi, lod: int) -> void:
	_direk(y, 2.95, .032, lod)
	y.puruz = .4
	y.metal = 0.0
	y.kutu(Vector3(0, 2.42, .012), Vector3(.56, .98, .024), GAL)
	_yz(y, Vector3(-.28, 1.93, .026), Vector3(-.28, 2.91, .026), Vector3(.28, 2.91, .026), Vector3(.28, 1.93, .026), MAVI, Vector3.BACK)
	otobus_simge(y, Vector3(0, 2.55, .032), .44)


## Yol kasisi: 1 m'lik kaucuk parca, yarisi siyah yarisi sari, 5 cm yuksek, 45 cm boyunda (yerel x yolun eni)
static func _kasis(y: Yapi, lod: int) -> void:
	y.puruz = .82
	var P: Array[Vector2] = [Vector2(-.225, .004), Vector2(-.150, .034), Vector2(-.055, .050), Vector2(.055, .050), Vector2(.150, .034), Vector2(.225, .004)]
	if lod:
		P = [Vector2(-.225, .004), Vector2(-.055, .050), Vector2(.055, .050), Vector2(.225, .004)]
	for q in 2:
		var x0 := -.5 + q * .5
		var r := SARI if q else Color(.075, .075, .078)
		for i in P.size() - 1:
			y.levha(Vector3(x0, P[i + 1].y, P[i + 1].x), Vector3(x0, P[i].y, P[i].x), Vector3(x0 + .5, P[i].y, P[i].x), Vector3(x0 + .5, P[i + 1].y, P[i + 1].x), r)
	if lod == 0:
		y.puruz = .2
		for z: float in [-.118, .118]:
			y.kutu(Vector3(-.25, .044, z), Vector3(.10, .012, .045), Color(.96, .94, .86), Basis(Vector3.RIGHT, .24 * signf(z)))


## GaziBis yuvasi: on tekeri tutan kisa dikme
static func _gbdok(y: Yapi, lod: int) -> void:
	y.puruz = .4
	y.metal = .3
	y.puruz = .85
	y.kutu(Vector3(0, -.065, .03), Vector3(.62, .17, 1.84), Color(.55, .545, .53)) # beton kaide
	y.puruz = .4
	y.kutu(Vector3(0, .43, -.62), Vector3(.17, .86, .13), Color(.83, .84, .85), Basis(Vector3.RIGHT, .12))
	y.metal = 0.0
	y.kutu(Vector3(0, .80, -.565), Vector3(.13, .13, .03), MAVI, Basis(Vector3.RIGHT, .12))
	if lod == 0:
		y.kutu(Vector3(0, .80, -.545), Vector3(.035, .035, .012), Color(.10, 1.0, .35, 0.0), Basis(Vector3.RIGHT, .12))
		for x: float in [-.045, .045]:
			y.kutu(Vector3(x, .16, -.42), Vector3(.018, .26, .42), KOYU)


## Yuvadaki sehir bisikleti: 26 inc teker, alcak kadro, sepet
static func _gbbis(y: Yapi, lod: int) -> void:
	var on := Vector3(0, .335, -.36)
	var ar := Vector3(0, .335, .70)
	var K := MAVI.lightened(.10)
	var sg := 18 if lod == 0 else 9
	for m: Vector3 in [on, ar]:
		y.puruz = .85
		y.metal = 0.0
		for i in sg:
			var a := TAU * i / sg
			var b := TAU * (i + 1) / sg
			y.boru(m + Vector3(0, cos(a), sin(a)) * .322, m + Vector3(0, cos(b), sin(b)) * .322, .020, .020, 5 if lod == 0 else 3, Color(.055, .055, .058), false)
		if lod == 0:
			y.puruz = .3
			y.metal = .8
			for i in 14:
				var a := TAU * i / 14
				y.boru(m, m + Vector3(0, cos(a), sin(a)) * .305, .0022, .0022, 3, Color(.72, .73, .74), false)
			y.boru(m + Vector3(-.05, 0, 0), m + Vector3(.05, 0, 0), .026, .026, 8, Color(.6, .61, .62))
	y.puruz = .32
	y.metal = .15
	var bas := Vector3(0, .84, -.12)
	var gob := Vector3(0, .30, .26)
	var sel := Vector3(0, .74, .44)
	var n := 7 if lod == 0 else 4
	y.boru(on, bas, .017, .021, n, K)
	y.boru(bas + Vector3(0, -.16, -.045), gob, .030, .030, n, K)
	y.boru(gob, sel, .022, .020, n, K)
	y.boru(gob, ar, .014, .012, n, K)
	y.boru(sel + Vector3(0, -.10, -.03), ar, .012, .012, n, K)
	y.boru(sel, sel + Vector3(0, .17, .045), .014, .014, n, Color(.70, .71, .72))
	y.puruz = .75
	y.metal = 0.0
	y.kutu(sel + Vector3(0, .195, .07), Vector3(.17, .055, .26), Color(.06, .06, .065))
	y.boru(bas, bas + Vector3(0, .20, .05), .015, .015, n, Color(.70, .71, .72))
	y.boru(bas + Vector3(-.29, .21, .09), bas + Vector3(.29, .21, .09), .013, .013, n, Color(.12, .12, .13))
	y.kutu(bas + Vector3(0, .06, -.19), Vector3(.34, .22, .24), Color(.17, .18, .19)) # sepet
	y.kutu(Vector3(0, .70, .72), Vector3(.075, .012, .46), Color(.12, .12, .13))
	if lod == 0:
		y.kutu(Vector3(.07, .30, .26), Vector3(.012, .16, .16), Color(.10, .10, .11))
		y.kutu(Vector3(.12, .30, .36), Vector3(.09, .02, .06), Color(.10, .10, .11))
		y.kutu(Vector3(-.12, .30, .16), Vector3(.09, .02, .06), Color(.10, .10, .11))
		y.kutu(Vector3(0, .60, .98), Vector3(.06, .05, .02), Color(.70, .04, .04))


static func _gbkule(y: Yapi) -> void: # kiralama ekrani
	y.puruz = .4
	y.metal = .15
	y.kutu(Vector3(0, 1.10, 0), Vector3(.62, 2.20, .20), Color(.86, .87, .88))
	y.kutu(Vector3(0, 2.02, .002), Vector3(.625, .30, .21), MAVI)
	y.kutu(Vector3(0, .03, 0), Vector3(.66, .36, .24), KOYU)
	y.kutu(Vector3(0, 1.36, .102), Vector3(.40, .30, .012), Color(.05, .06, .07))
	y.kutu(Vector3(0, 1.36, .110), Vector3(.34, .24, .004), Color(.22, .52, .80, 0.0))
	y.kutu(Vector3(0, 1.06, .102), Vector3(.22, .10, .012), KOYU)


static func _btamir(y: Yapi, lod: int) -> void: # bakim noktasi: takim dolabi, pompa, bisiklet asma kollari
	y.puruz = .42
	y.metal = .2
	var T := Color(.90, .42, .06)
	y.kutu(Vector3(0, .78, 0), Vector3(.30, 1.56, .22), T)
	y.kutu(Vector3(.06, -.06, 0), Vector3(.72, .20, .46), Color(.55, .545, .53))
	y.kutu(Vector3(0, 1.46, .002), Vector3(.302, .19, .235), MAVI)
	y.metal = .5
	for x: float in [-.09, .09]:
		y.boru(Vector3(x, 1.26, .10), Vector3(x, 1.32, .52), .016, .016, 7, KOYU)
		y.kutu(Vector3(x, 1.335, .50), Vector3(.045, .05, .10), Color(.08, .08, .09))
	if lod == 0:
		y.kutu(Vector3(0, .92, .108), Vector3(.22, .50, .012), Color(.10, .11, .12))
		for k in 6:
			y.boru(Vector3(-.085 + k * .034, 1.10, .125), Vector3(-.085 + k * .034, .82 + (k * 5 % 4) * .03, .125), .007, .005, 5, Color(.75, .76, .77))
	y.boru(Vector3(.30, .02, 0), Vector3(.30, .74, 0), .026, .026, 8, GAL)
	y.boru(Vector3(.30, .74, 0), Vector3(.30, .92, 0), .010, .010, 6, Color(.75, .76, .77))
	y.boru(Vector3(.19, .92, 0), Vector3(.41, .92, 0), .016, .016, 6, KOYU)


static func _edskam(y: Yapi, lod: int) -> void: # trafik denetim kamerasi: 6,4 m direk, serit ustune uzanan kol
	var sg := 12 if lod == 0 else 6
	y.puruz = .44
	y.metal = .5
	y.boru(Vector3(0, -.3, 0), Vector3(0, 6.40, 0), .092, .068, sg, GAL)
	y.boru(Vector3(0, 6.22, 0), Vector3(-3.60, 6.46, 0), .052, .038, sg, GAL)
	y.metal = .1
	y.kutu(Vector3(.0, 1.35, .13), Vector3(.42, .62, .20), Color(.72, .73, .74))
	for x: float in [-1.5, -3.3]:
		var o := Vector3(x, 6.22, .10)
		y.kutu(o, Vector3(.17, .17, .44), BEYAZ, Basis(Vector3.RIGHT, .22))
		if lod == 0:
			y.kutu(o + Vector3(0, .10, .04), Vector3(.21, .014, .52), BEYAZ.darkened(.08), Basis(Vector3.RIGHT, .22))
			y.kutu(o + Vector3(0, -.052, .224), Vector3(.12, .12, .012), Color(.03, .03, .035), Basis(Vector3.RIGHT, .22))
	y.kutu(Vector3(-2.4, 6.20, .08), Vector3(.30, .20, .16), Color(.12, .12, .13)) # flas


## Trafik levhasinin sac yuzu: on yuzu levha.png, arkasi gri (golge/levha.gdshader)
static func sac(m: Material) -> Mesh:
	var y := Yapi.new()
	y.levha(Vector3(-.31, 2.03, .006), Vector3(-.31, 2.65, .006), Vector3(.31, 2.65, .006), Vector3(.31, 2.03, .006), Color.WHITE, [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)])
	return y.ag(m)
