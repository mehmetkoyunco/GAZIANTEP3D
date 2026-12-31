class_name ParkEsya
extends RefCounted
## Park ve spor sahasi esyalari (yerlerini araclar/park.mjs belirler). lod 0 yakin, 1 uzak. Yerel +z esyanin onu.
## Renk alfa: 1 sabit, .5 ornek rengiyle carpilir, 0 gece isigi (golge/esya.gdshader)

const TIP := ["bank", "plamba", "copk", "kamelya", "oyun", "salincak", "fitnes", "palmiye", "cicek", "cali", "kale", "pota", "telcit", "masa", "parktas", "superagac", "top", "sarmasik"]


static func rk(r: int, g: int, b: int, a := 1.0) -> Color:
	return Color(r / 255.0, g / 255.0, b / 255.0, a)


static func iki(y: Yapi, a: Vector3, b: Vector3, d: Vector3, e: Vector3, r: Color) -> void: # iki yuzu de gorunen levha
	y.levha(a, b, d, e, r)
	y.levha(e, d, b, a, r)


static func model(ad: String, m: Material, lod := 0) -> Mesh:
	var y := Yapi.new()
	match ad:
		"bank": _bank(y, lod)
		"plamba": _plamba(y, lod)
		"copk": _copk(y)
		"kamelya": _kamelya(y, lod)
		"oyun": _oyun(y, lod)
		"salincak": _salincak(y, lod)
		"fitnes": _fitnes(y)
		"palmiye": _palmiye(y, lod)
		"cicek": _cicek(y, lod)
		"cali": _cali(y, lod)
		"kale": _kale(y, lod)
		"pota": _pota(y, lod)
		"telcit": _telcit(y, lod)
		"masa": _masa(y)
		"parktas": _parktas(y)
		"superagac": _superagac(y, lod)
		"top": _top(y, lod)
		"sarmasik": _sarmasik(y, lod)
	return y.ag(m)


static func _bank(y: Yapi, lod: int) -> void: # 1,8 m ahsap latali, dokum ayakli
	var ah := rk(142, 92, 54)
	var de := rk(34, 36, 38)
	y.puruz = .62
	if lod:
		y.kutu(Vector3(0, .44, 0), Vector3(1.8, .035, .46), ah)
		y.kutu(Vector3(0, .72, -.27), Vector3(1.8, .30, .03), ah, Basis(Vector3.RIGHT, -.20))
		for x: float in [-.72, .72]:
			y.kutu(Vector3(x, .22, 0), Vector3(.05, .44, .42), de)
		return
	for k in 5:
		y.kutu(Vector3(0, .44, -.19 + k * .095), Vector3(1.8, .032, .078), ah.darkened(.10 * (k % 2)))
	for k in 3:
		y.kutu(Vector3(0, .60 + k * .12, -.245 - k * .026), Vector3(1.8, .092, .028), ah.darkened(.08 * (k % 2)), Basis(Vector3.RIGHT, -.21))
	y.puruz = .45
	y.metal = .5
	for x: float in [-.72, .72]:
		y.kutu(Vector3(x, .41, 0), Vector3(.05, .035, .50), de)
		y.boru(Vector3(x, 0, .21), Vector3(x, .41, .17), .026, .022, 6, de)
		y.boru(Vector3(x, 0, -.25), Vector3(x, .41, -.19), .026, .022, 6, de)
		y.boru(Vector3(x, .41, -.23), Vector3(x, .92, -.33), .022, .016, 6, de)
		y.boru(Vector3(x, .41, .20), Vector3(x, .64, .16), .018, .018, 6, de)
		y.boru(Vector3(x, .64, .18), Vector3(x, .66, -.27), .020, .018, 6, de)


static func _plamba(y: Yapi, lod: int) -> void: # park lambasi: siyah dokum direk, altigen fener (Masal Parki)
	var s := rk(26, 28, 30)
	y.puruz = .42
	y.metal = .55
	var seg := 5 if lod else 10
	if lod:
		y.boru(Vector3.ZERO, Vector3(0, 3.7, 0), .085, .045, seg, s, false)
	else:
		y.dondur([Vector2(.19, 0), Vector2(.19, .10), Vector2(.13, .16), Vector2(.12, .55), Vector2(.15, .60), Vector2(.10, .68), Vector2(.062, .80), Vector2(.050, 2.9), Vector2(.075, 2.95), Vector2(.05, 3.02), Vector2(.045, 3.6), Vector2(.10, 3.68), Vector2(.13, 3.74)], seg, s)
		y.boru(Vector3(-.30, 3.2, 0), Vector3(.30, 3.2, 0), .018, .018, 6, s)
	y.metal = 0.0
	y.puruz = .3
	y.dondur([Vector2(.11, 3.74), Vector2(.20, 4.22)], 6, Color(1.0, .88, .66, 0.0), Vector3.ZERO, Vector3.ONE, Basis.IDENTITY, false)
	y.puruz = .42
	y.dondur([Vector2(.25, 4.22), Vector2(.20, 4.30), Vector2(.07, 4.44), Vector2(.02, 4.60)], 6, s, Vector3.ZERO, Vector3.ONE, Basis.IDENTITY, false)
	if not lod:
		for k in 6:
			var a := TAU * k / 6
			y.boru(Vector3(cos(a) * .115, 3.74, -sin(a) * .115), Vector3(cos(a) * .207, 4.23, -sin(a) * .207), .010, .010, 4, s, false)


static func _copk(y: Yapi) -> void:
	var s := rk(44, 50, 48)
	y.puruz = .5
	y.boru(Vector3.ZERO, Vector3(0, 1.0, 0), .025, .025, 6, s)
	y.dondur([Vector2(.14, .38), Vector2(.17, .86), Vector2(.18, .88)], 10, Color(1, 1, 1, .5), Vector3(0, 0, .19))
	y.dondur([Vector2(.185, .92), Vector2(.10, 1.0), Vector2(.0, 1.02)], 10, s, Vector3(0, 0, .19))


static func _kamelya(y: Yapi, lod: int) -> void: # 3,6 m ahsap kamelya: kirma cati, uc yanda oturak, masa
	var ah := rk(126, 80, 46)
	var ko := rk(92, 58, 36)
	var ca := rk(134, 62, 46)
	y.puruz = .72
	var h := 1.7
	for a: float in [-1, 1]:
		for b: float in [-1, 1]:
			y.kutu(Vector3(a * h, 1.2, b * h), Vector3(.14, 2.4, .14), ah)
	var e := 2.15
	var t := Vector3(0, 3.45, 0)
	for k in 4:
		var u := Basis(Vector3.UP, k * PI / 2)
		var p := u * Vector3(-e, 2.32, e)
		var q := u * Vector3(e, 2.32, e)
		y.levha(t, t, q, p, ca)
		y.levha(p, q, t, t, ko)
		y.kutu(u * Vector3(0, 2.36, h), Vector3(h * 2 + .3, .16, .10), ko, u)
		y.levha(p, q, q - Vector3(0, .13, 0), p - Vector3(0, .13, 0), ko)
	y.kutu(Vector3(0, .06, 0), Vector3(3.9, .12, 3.9), rk(170, 160, 146))
	for k in 3:
		var u := Basis(Vector3.UP, (k + 1) * PI / 2)
		y.kutu(u * Vector3(0, .54, h - .22), Vector3(h * 2 - .2, .05, .42), ah, u)
		y.kutu(u * Vector3(0, .84, h), Vector3(h * 2, .30, .05), ah, u)
		if not lod:
			for x: float in [-1.3, 0, 1.3]:
				y.kutu(u * Vector3(x, .30, h - .22), Vector3(.08, .46, .34), ko, u)
	y.kutu(Vector3(0, .82, 0), Vector3(1.5, .06, .85), ah)
	for x: float in [-.55, .55]:
		y.kutu(Vector3(x, .46, 0), Vector3(.10, .70, .55), ko)


static func _oyun(y: Yapi, lod: int) -> void: # oyun grubu: iki kule, kopru, kaydirak, tirmanma
	var di := rk(74, 80, 84)
	var sa := rk(232, 178, 28)
	var ki := rk(196, 44, 38)
	var ma := rk(34, 98, 168)
	var ye := rk(60, 142, 72)
	var or_ := Color(1, 1, 1, .5)
	y.puruz = .38
	for K: Array in [[Vector3(-1.9, 0, 0), 1.35, ki], [Vector3(1.6, 0, 0), 1.05, ma]]:
		var o: Vector3 = K[0]
		var pl: float = K[1]
		for a: float in [-.6, .6]:
			for b: float in [-.6, .6]:
				y.boru(o + Vector3(a, 0, b), o + Vector3(a, pl + 1.75, b), .052, .052, 5 if lod else 8, di if K[2] == ma else ma)
		y.kutu(o + Vector3(0, pl, 0), Vector3(1.24, .08, 1.24), rk(120, 74, 44))
		var t := o + Vector3(0, pl + 2.45, 0)
		for k in 4:
			var u := Basis(Vector3.UP, k * PI / 2)
			var p := o + Vector3(0, pl + 1.72, 0) + u * Vector3(-.82, 0, .82)
			var q := o + Vector3(0, pl + 1.72, 0) + u * Vector3(.82, 0, .82)
			iki(y, t, t, q, p, K[2])
			if k != 0 and k != (1 if o.x < 0 else 3) and k != (3 if o.x < 0 else 2):
				y.kutu(o + Vector3(0, pl + .42, 0) + u * Vector3(0, 0, .6), Vector3(1.1, .68, .04), or_, u)
	# kopru: egik tahtalar ve yan tup
	for k in (3 if lod else 8):
		var n := 3 if lod else 8
		var f := (k + .5) / n
		y.kutu(Vector3(lerpf(-1.28, .98, f), lerpf(1.35, 1.05, f) - .10 * sin(f * PI), 0), Vector3(2.2 / n - .03, .05, .95), rk(150, 98, 58))
	for z: float in [-.5, .5]:
		y.boru(Vector3(-1.3, 2.05, z), Vector3(1.0, 1.75, z), .025, .025, 5, sa)
		y.boru(Vector3(-1.3, 1.70, z), Vector3(1.0, 1.40, z), .018, .018, 5, sa)
	# kaydirak: ondeki kivrimli oluk
	var P := []
	var n2 := 4 if lod else 10
	for i in n2 + 1:
		var f := float(i) / n2
		var h := 1.38 * (1.0 - smoothstep(0.0, .93, f)) + .22
		var z := .62 + f * 2.75
		var s := []
		for w: Array in [[-.32, .24], [-.27, .03], [0.0, 0.0], [.27, .03], [.32, .24]]:
			s.append(Vector3(-1.9 + float(w[0]), h + float(w[1]), z))
		P.append(s)
	for i in n2:
		for j in 4:
			iki(y, P[i][j], P[i][j + 1], P[i + 1][j + 1], P[i + 1][j], sa)
	y.boru(Vector3(-1.9, 0, 2.2), Vector3(-1.9, .75, 2.2), .04, .04, 5, di)
	# ikinci kulede kisa kaydirak, arkada merdiven ve tirmanma agi
	for e: float in [-.26, .26]:
		y.boru(Vector3(1.6 + e, 1.06, .62), Vector3(1.6 + e, .16, 2.2), .035, .035, 5, ki)
	iki(y, Vector3(1.34, 1.05, .62), Vector3(1.86, 1.05, .62), Vector3(1.86, .15, 2.2), Vector3(1.34, .15, 2.2), ki)
	for e: float in [-.3, .3]:
		y.boru(Vector3(-1.9 + e, 0, -1.25), Vector3(-1.9 + e, 1.38, -.62), .028, .028, 5, ye)
		y.boru(Vector3(2.22, 1.02, e * 1.6), Vector3(3.05, 0, e * 1.6), .028, .028, 5, ye)
	for k in 5:
		var f := (k + .5) / 5.0
		y.boru(Vector3(-2.2, 1.38 * f, lerpf(-1.25, -.62, f)), Vector3(-1.6, 1.38 * f, lerpf(-1.25, -.62, f)), .020, .020, 5, sa)
		y.boru(Vector3(lerpf(3.05, 2.22, f), 1.02 * f, -.48), Vector3(lerpf(3.05, 2.22, f), 1.02 * f, .48), .018, .018, 5, sa)


static func _salincak(y: Yapi, lod: int) -> void: # iki oturakli salincak, A ayaklar
	var ki := Color(1, 1, 1, .5)
	var di := rk(70, 74, 78)
	y.puruz = .4
	y.boru(Vector3(-1.75, 2.25, 0), Vector3(1.75, 2.25, 0), .045, .045, 6, ki)
	for x: float in [-1.75, 1.75]:
		for z: float in [-.85, .85]:
			y.boru(Vector3(x, 0, z), Vector3(x, 2.27, 0), .042, .038, 6, ki)
		y.boru(Vector3(x, .75, -.57), Vector3(x, .75, .57), .025, .025, 5, ki)
	for x: float in [-.8, .8]:
		for e: float in [-.21, .21]:
			y.kutu(Vector3(x + e, 1.35, 0), Vector3(.014, 1.78, .014), di)
		y.kutu(Vector3(x, .46, 0), Vector3(.46, .035, .20), rk(30, 30, 32))
		if not lod:
			y.boru(Vector3(x - .21, 2.25, -.06), Vector3(x - .21, 2.25, .06), .06, .06, 6, di)
			y.boru(Vector3(x + .21, 2.25, -.06), Vector3(x + .21, 2.25, .06), .06, .06, 6, di)


static func _fitnes(y: Yapi) -> void: # acik hava spor aleti: iki kisilik yuruyus aleti
	var sa := rk(226, 176, 34)
	var gr := rk(82, 88, 92)
	y.puruz = .4
	y.metal = .2
	for x: float in [-.75, .75]:
		y.boru(Vector3(x, 0, 0), Vector3(x, 1.42, 0), .057, .057, 8, gr)
		y.kutu(Vector3(x, .01, 0), Vector3(.26, .02, .26), gr)
	y.boru(Vector3(-.78, 1.36, 0), Vector3(.78, 1.36, 0), .035, .035, 6, sa)
	y.boru(Vector3(-.75, .98, 0), Vector3(.75, .98, 0), .025, .025, 6, gr)
	for q: Array in [[-.42, .20], [-.16, -.20], [.16, .16], [.42, -.16]]:
		var x: float = q[0]
		var z: float = q[1]
		y.boru(Vector3(x, .98, 0), Vector3(x, .24, z), .024, .024, 6, sa)
		y.kutu(Vector3(x, .22, z), Vector3(.14, .03, .34), rk(34, 36, 38))
	y.boru(Vector3(-.60, 1.36, .02), Vector3(-.02, 1.36, .22), .018, .018, 5, sa)
	y.boru(Vector3(.60, 1.36, .02), Vector3(.02, 1.36, .22), .018, .018, 5, sa)


static func _palmiye(y: Yapi, lod: int) -> void: # kalin lifli govdeli yelpaze palmiye (Masal Parki yolu)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	y.puruz = .95
	var h := 4.4
	var seg := 6 if lod else 11
	y.dondur([Vector2(.37, -.1), Vector2(.335, .22), Vector2(.30, 1.0), Vector2(.29, 2.6), Vector2(.34, 3.2), Vector2(.40, 3.7), Vector2(.28, 4.2), Vector2(.10, h + .1)], seg, rk(92, 72, 54))
	if not lod: # govdeyi saran kuru yaprak dipleri
		for k in 290:
			var a := k * 2.399963
			var f := k / 290.0
			var yy := -.04 + f * 3.94
			var rr := .30 + .09 * smoothstep(.70, .95, f) + .045 * smoothstep(.12, .0, f)
			var d := Vector3(cos(a), 0, sin(a))
			var s := Vector3(-d.z, 0, d.x) * (.055 + .03 * r.randf())
			var p := d * rr + Vector3(0, yy, 0)
			iki(y, p - s, p + s, p + s * .4 + d * .10 + Vector3(0, .24, 0), p - s * .4 + d * .10 + Vector3(0, .24, 0), rk(134, 104, 74).lerp(rk(104, 88, 70), r.randf()).darkened(r.randf() * .42))
	y.puruz = .72
	var nf := 22 if lod else 52
	for k in nf:
		var f := (k + .5) / nf # ust yapraklar dik, alttakiler sarkik ve sararmis
		var a := k * 2.399963 + r.randf() * .2
		var yuk := lerpf(1.35, -.72, pow(f, .85))
		var d := Vector3(cos(a) * cos(yuk), sin(yuk), sin(a) * cos(yuk)).normalized()
		var kok := Vector3(cos(a) * .16, h - .10 - f * .55, sin(a) * .16)
		var sap := 1.05 + r.randf() * .25
		var uc := kok + d * sap + Vector3(0, -.10 * f, 0)
		var yan := d.cross(Vector3.UP).normalized()
		var ust := yan.cross(d).normalized()
		var re := rk(82, 108, 50).lerp(rk(148, 132, 78), smoothstep(.66, 1.0, f)).darkened(.34 * r.randf())
		if not lod:
			iki(y, kok - yan * .022, kok + yan * .022, uc + yan * .016, uc - yan * .016, rk(122, 128, 70))
		var nb := 5 if lod else 17
		var L := .96 + r.randf() * .22
		for b in nb:
			var g := lerpf(-1.32, 1.32, (b + .5) / nb)
			var yo := (d * cos(g) + yan * sin(g)).normalized()
			var ge := yo.cross(ust).normalized() * (.17 if lod else .044)
			var bo := L * (1.0 - .16 * absf(g))
			var orta := uc + yo * bo * .55 + ust * .05
			var son := uc + yo * bo + Vector3(0, -.16 - .22 * absf(g) * .5, 0)
			var rr := re.darkened(.16 * (b % 2))
			iki(y, uc - ge * .25, uc + ge * .25, orta + ge, orta - ge, rr)
			iki(y, orta - ge, orta + ge, son + ge * .12, son - ge * .12, rr)


static func _cicek(y: Yapi, lod: int) -> void: # 2,6 x 1,3 m ciceklik; ornek rengi cicegin rengi
	var r := RandomNumberGenerator.new()
	r.seed = 5
	y.puruz = .95
	var olc := Vector3(1.3, 1, .65)
	y.dondur([Vector2(1.0, 0), Vector2(.96, .07), Vector2(.80, .14), Vector2(0, .19)], 8 if lod else 16, rk(74, 92, 46), Vector3.ZERO, olc)
	y.puruz = .7
	for k in (26 if lod else 130):
		var a := k * 2.399963
		var q := sqrt((k + .5) / (26.0 if lod else 130.0)) * .92
		var p := Vector3(cos(a) * q * 1.3, .17 - q * q * .08 + r.randf() * .06, sin(a) * q * .65)
		var b := (.16 if lod else .055) * (.8 + .5 * r.randf())
		var u := Basis(Vector3.UP, r.randf() * TAU)
		var c := Color(1, 1, 1, .5) if k % 5 else rk(236, 206, 70)
		var e := r.randf() * .5
		y.levha(p + u * Vector3(-b, .03, -b), p + u * Vector3(b, .03 + b * e, -b), p + u * Vector3(b, .03, b), p + u * Vector3(-b, .03 - b * e, b), c)
		if not lod and k % 2:
			iki(y, p + u * Vector3(-.015, -.10, 0), p + u * Vector3(.015, -.10, 0), p + u * Vector3(.03, .02, .02), p + u * Vector3(-.03, .02, .02), rk(66, 104, 44))


static func _cali(y: Yapi, lod: int) -> void: # budanmis cali cit, 2 m
	var r := RandomNumberGenerator.new()
	r.seed = 9
	y.puruz = .95
	var ni := 3 if lod else 11
	var P := []
	var kes := [Vector2(-.36, 0), Vector2(-.40, .40), Vector2(-.36, .78), Vector2(-.16, .88), Vector2(.16, .88), Vector2(.36, .78), Vector2(.40, .40), Vector2(.36, 0)]
	for i in ni:
		var s := []
		for k: Vector2 in kes:
			var g := .0 if lod else .05
			s.append(Vector3(lerpf(-1.02, 1.02, float(i) / (ni - 1)), maxf(0.0, k.y + r.randf_range(-g, g)), k.x + r.randf_range(-g, g)))
		P.append(s)
	y.yuzey(P, func(i: int, j: int) -> Array: return [Color(1, 1, 1, .5).darkened(.28 * fmod(i * 7.3 + j * 3.7, 1.0) + (.22 if j == 0 or j == 6 else 0.0)), .95, 0.0])
	for e: int in [0, ni - 1]:
		var a: Array = P[e]
		for k in 3:
			if e:
				y.levha(a[7 - k], a[k], a[k + 1], a[6 - k], Color(.86, .86, .86, .5))
			else:
				y.levha(a[k], a[7 - k], a[6 - k], a[k + 1], Color(.86, .86, .86, .5))


static func _kale(y: Yapi, lod: int) -> void: # futbol kalesi 7,32 x 2,44; ornek olcegi kucultur. Ag +z'nin arkasinda
	var b := rk(236, 236, 232)
	y.puruz = .35
	var w := 3.66
	y.boru(Vector3(-w, 0, 0), Vector3(-w, 2.44, 0), .06, .06, 8, b)
	y.boru(Vector3(w, 0, 0), Vector3(w, 2.44, 0), .06, .06, 8, b)
	y.boru(Vector3(-w - .06, 2.44, 0), Vector3(w + .06, 2.44, 0), .06, .06, 8, b)
	for x: float in [-w, w]:
		y.boru(Vector3(x, 2.44, 0), Vector3(x, 2.35, -.8), .025, .025, 5, b)
		y.boru(Vector3(x, 2.35, -.8), Vector3(x, 0, -1.9), .025, .025, 5, b)
		y.boru(Vector3(x, 0, 0), Vector3(x, 0, -1.9), .025, .025, 5, b)
	y.boru(Vector3(-w, .02, -1.9), Vector3(w, .02, -1.9), .025, .025, 5, b)
	var ag_ := rk(214, 214, 210)
	var n := 10 if lod else 36
	var k2 := .012 if lod else .005
	for i in n + 1:
		var x := lerpf(-w, w, float(i) / n)
		iki(y, Vector3(x - k2, 2.35, -.8), Vector3(x + k2, 2.35, -.8), Vector3(x + k2, 0, -1.9), Vector3(x - k2, 0, -1.9), ag_)
		iki(y, Vector3(x - k2, 2.42, 0), Vector3(x + k2, 2.42, 0), Vector3(x + k2, 2.35, -.8), Vector3(x - k2, 2.35, -.8), ag_)
	for i in (4 if lod else 12):
		var f := (i + .5) / (4.0 if lod else 12.0)
		var p := Vector3(0, 2.35 * f, lerpf(-1.9, -.8, f))
		iki(y, p + Vector3(-w, k2, 0), p + Vector3(w, k2, 0), p + Vector3(w, -k2, 0), p + Vector3(-w, -k2, 0), ag_)
		for x: float in [-w, w]:
			iki(y, Vector3(x, p.y + k2, 0), Vector3(x, p.y + k2, p.z), Vector3(x, p.y - k2, p.z), Vector3(x, p.y - k2, 0), ag_)


static func _pota(y: Yapi, lod: int) -> void: # basketbol potasi: halka +z yonunde, dipten 1,2 m onde
	var di := rk(40, 72, 120)
	y.puruz = .4
	y.boru(Vector3.ZERO, Vector3(0, 3.0, 0), .08, .07, 8, di)
	y.boru(Vector3(0, 2.95, 0), Vector3(0, 3.35, 1.0), .05, .05, 6, di)
	y.boru(Vector3(0, 2.2, 0), Vector3(0, 3.1, 1.0), .035, .035, 6, di)
	y.kutu(Vector3(0, 3.42, 1.05), Vector3(1.80, 1.05, .04), rk(236, 236, 232))
	for q: Array in [[Vector3(0, 3.93, 1.075), Vector3(1.8, .05, .01)], [Vector3(0, 2.91, 1.075), Vector3(1.8, .05, .01)], [Vector3(-.88, 3.42, 1.075), Vector3(.05, 1.05, .01)], [Vector3(.88, 3.42, 1.075), Vector3(.05, 1.05, .01)], [Vector3(0, 3.55, 1.075), Vector3(.59, .04, .01)], [Vector3(0, 3.12, 1.075), Vector3(.59, .04, .01)], [Vector3(-.28, 3.33, 1.075), Vector3(.04, .45, .01)], [Vector3(.28, 3.33, 1.075), Vector3(.04, .45, .01)]]:
		y.kutu(q[0], q[1], rk(186, 40, 34))
	var o := Vector3(0, 3.05, 1.07 + .15 + .225)
	var n := 8 if lod else 18
	for k in n:
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		y.boru(o + Vector3(cos(a), 0, sin(a)) * .225, o + Vector3(cos(b), 0, sin(b)) * .225, .012, .012, 5, rk(226, 92, 26), false)
	if not lod:
		for k in 12:
			var a := TAU * k / 12
			for e: float in [-.26, .26]:
				var p := o + Vector3(cos(a), 0, sin(a)) * .225
				var q := o + Vector3(cos(a + e * 2), 0, sin(a + e * 2)) * .13 + Vector3(0, -.42, 0)
				var s := Vector3(-sin(a), 0, cos(a)) * .005
				iki(y, p - s, p + s, q + s, q - s, rk(232, 232, 228))


static func _telcit(y: Yapi, lod: int) -> void: # 3 m'lik saha citi, 1 m boyunda (ornek olcegi uzatir)
	var d := rk(46, 92, 64)
	y.puruz = .45
	y.metal = .2
	y.boru(Vector3(-1.5, 0, 0), Vector3(-1.5, 1.0, 0), .032, .032, 5, d)
	for h: float in [.012, .5, .988]:
		y.boru(Vector3(-1.5, h, 0), Vector3(1.5, h, 0), .013, .013, 4, d, false)
	var n := 7 if lod else 30
	var k := .009 if lod else .0045
	for i in n:
		var x := lerpf(-1.5, 1.5, (i + .5) / n)
		iki(y, Vector3(x - k, 1.0, 0), Vector3(x + k, 1.0, 0), Vector3(x + k, 0, 0), Vector3(x - k, 0, 0), d)
	if not lod:
		for i in 16:
			var h := (i + .5) / 16.0
			iki(y, Vector3(-1.5, h + .0012, 0), Vector3(1.5, h + .0012, 0), Vector3(1.5, h - .0012, 0), Vector3(-1.5, h - .0012, 0), d)


static func _masa(y: Yapi) -> void: # piknik masasi
	var ah := rk(134, 88, 52)
	var de := rk(44, 46, 48)
	y.puruz = .7
	for k in 5:
		y.kutu(Vector3(0, .76, -.32 + k * .16), Vector3(1.8, .04, .145), ah.darkened(.08 * (k % 2)))
	for z: float in [-.78, .78]:
		y.kutu(Vector3(0, .45, z), Vector3(1.8, .04, .28), ah)
	for x: float in [-.65, .65]:
		y.kutu(Vector3(x, .42, 0), Vector3(.06, .05, 1.7), de)
		y.boru(Vector3(x, 0, -.62), Vector3(x, .75, -.28), .025, .025, 5, de)
		y.boru(Vector3(x, 0, .62), Vector3(x, .75, .28), .025, .025, 5, de)


static func _parktas(y: Yapi) -> void: # parkin adinin yazildigi tas duvar: eni 1 m (ornek uzatir), boyu 1,3
	y.puruz = .85
	y.kutu(Vector3(0, .12, 0), Vector3(1.06, .40, .62), rk(176, 164, 144))
	y.kutu(Vector3(0, .76, 0), Vector3(1.0, .98, .42), rk(96, 66, 50))
	y.kutu(Vector3(0, 1.30, 0), Vector3(1.04, .10, .54), rk(196, 184, 162))


static func _tutam(y: Yapi, r: RandomNumberGenerator, p: Vector3, d: Vector3, b: float, renk: Color) -> void: # asagi sarkan ot tutami
	var s := Vector3(-d.z, 0, d.x) * b * .34
	var o := p + d * b * .42 + Vector3(0, b * .10, 0)
	var u := p + d * b * .50 + Vector3(0, -b * (.75 + .4 * r.randf()), 0)
	iki(y, p - s * .5, p + s * .5, o + s, o - s, renk)
	iki(y, o - s, o + s, u + s * .15, u - s * .15, renk.darkened(.10))


static func _superagac(y: Yapi, lod: int) -> void: # Kamil Ocak Millet Bahcesi: ot kapli celik govde, mantar bas, iki yanda lamba kolu
	var r := RandomNumberGenerator.new()
	r.seed = 31
	y.puruz = .95
	var pr := [Vector2(1.02, 0), Vector2(.92, .5), Vector2(.72, 1.8), Vector2(.56, 3.2), Vector2(.47, 4.35)]
	y.dondur(pr, 7 if lod else 12, rk(120, 112, 62))
	var n := 46 if lod else 420
	for k in n:
		var a := k * 2.399963
		var f := (k + .5) / n
		var h := 4.35 * (1.0 - f) + .05
		var rr := .47 + .55 * pow(1.0 - h / 4.4, 1.25)
		var c := rk(150, 138, 78).lerp(rk(92, 116, 48), r.randf()).lerp(rk(158, 122, 84), .5 * r.randf() * (1.0 if h > 2.64 else 0.0)).darkened(.28 * r.randf())
		_tutam(y, r, Vector3(cos(a) * rr * .96, h, sin(a) * rr * .96), Vector3(cos(a), 0, sin(a)), (.95 if lod else .40) * (.8 + .5 * r.randf()), c)
	var bs := [Vector2(.44, 4.30), Vector2(.70, 4.52), Vector2(1.38, 4.86), Vector2(1.60, 5.22), Vector2(1.50, 5.60), Vector2(1.10, 5.96), Vector2(.50, 6.16), Vector2(0, 6.20)]
	y.dondur(bs, 9 if lod else 18, Color(1, 1, 1, .5))
	if not lod:
		for k in 330: # basin yaprak ve tel dokusu
			var a := k * 2.399963
			var f := 1.0 - 2.0 * (k + .5) / 330.0
			var q := sqrt(1.0 - f * f)
			var nr := Vector3(cos(a) * q, f, sin(a) * q)
			var p := Vector3(0, 5.25, 0) + nr * Vector3(1.60, .94 if f > 0 else .70, 1.60)
			var t1 := nr.cross(Vector3.UP).normalized() * .13
			var t2 := t1.cross(nr).normalized() * .13
			var g := Color(1, 1, 1, .5).darkened(.45 * r.randf())
			iki(y, p - t1 - t2, p + t1 - t2 + nr * .07, p + t1 + t2 + nr * .10, p - t1 + t2, g)
	y.metal = .5
	y.puruz = .4
	for e: float in [-1, 1]:
		y.boru(Vector3(e * .40, 4.42, 0), Vector3(e * 1.35, 4.56, 0), .03, .03, 5, rk(40, 42, 44))
		y.kutu(Vector3(e * 1.62, 4.60, 0), Vector3(.66, .06, .20), rk(52, 54, 56), Basis(Vector3.BACK, e * .13))
		y.metal = 0.0
		y.kutu(Vector3(e * 1.64, 4.565, 0), Vector3(.40, .02, .14), Color(1.0, .92, .78, 0.0), Basis(Vector3.BACK, e * .13))
		y.metal = .5


static func _top(y: Yapi, lod: int) -> void: # top budanmis cali, 1 m capinda
	y.puruz = .95
	if lod:
		y.kure(Vector3(0, .42, 0), Vector3(.5, .46, .5), 8, 4, Color(1, 1, 1, .5))
		return
	var r := RandomNumberGenerator.new()
	r.seed = 3
	y.kure(Vector3(0, .42, 0), Vector3(.47, .43, .47), 14, 8, Color(.72, .72, .72, .5))
	for k in 150:
		var a := k * 2.399963
		var f := 1.0 - 1.75 * (k + .5) / 150.0
		var q := sqrt(maxf(0.0, 1.0 - f * f))
		var nr := Vector3(cos(a) * q, f, sin(a) * q)
		var p := Vector3(0, .42, 0) + nr * Vector3(.48, .44, .48)
		var t1 := nr.cross(Vector3(.3, 1, .2)).normalized().rotated(nr, r.randf() * TAU) * .055
		var t2 := t1.cross(nr).normalized() * .055
		iki(y, p - t1 - t2, p + t1 - t2 + nr * .03, p + t1 + t2 + nr * .045, p - t1 + t2, Color(1, 1, 1, .5).darkened(.35 * r.randf()))


static func _sarmasik(y: Yapi, lod: int) -> void: # sarmasik sarili yarim daire kemer; yol +z yonunde altindan gecer
	var r := RandomNumberGenerator.new()
	r.seed = 12
	y.puruz = .95
	var R := 2.95
	var n := 9 if lod else 20
	for e: float in [-.22, .22]:
		var on := Vector3(R, 0, e)
		for k in n:
			var a := PI * (k + 1) / n
			var p := Vector3(cos(a) * R, sin(a) * R + 1.0 * minf(1.0, sin(a) * 3.0), e)
			y.boru(on, p, .05, .05, 5, rk(52, 48, 40), false)
			on = p
	var m := 60 if lod else 520
	for k in m:
		var a := PI * (k + .5) / m
		var b := (.42 if lod else .15) * (.7 + .6 * r.randf())
		var o := Vector3(cos(a) * R, sin(a) * R + 1.0 * minf(1.0, sin(a) * 3.0), 0)
		var nr := Vector3(cos(a), sin(a), 0)
		var q := r.randf() * TAU
		var d := nr * cos(q) + Vector3(0, 0, 1) * sin(q)
		var p := o + d * (.16 + .18 * r.randf())
		var t1 := d.cross(Vector3(.2, .3, 1)).normalized().rotated(d, r.randf() * TAU) * b
		var t2 := t1.cross(d).normalized() * b
		iki(y, p - t1 - t2, p + t1 - t2 + d * b * .5, p + t1 + t2 + d * b * .7, p - t1 + t2, rk(62, 86, 40).lerp(rk(108, 104, 52), r.randf() * .6).darkened(.35 * r.randf()))
