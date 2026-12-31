class_name Esnaf
extends RefCounted
## Dukkanlarin onundeki esyalar (yerlerini araclar/isletme.mjs belirler). lod 0 yakin, 1 uzak. Yerel +z sokaga bakar, z = 0 duvarin yuzu ya da esyanin ortasi.
## Renk alfa: 1 sabit, .5 ornek rengiyle carpilir, 0 gece isigi (golge/esya.gdshader)

const TIP := ["kmasa", "semsiye", "tabure", "manavt", "askilik", "apano", "atm", "eczane", "dolapb", "golgelik", "takisik", "asma", "tezgah"]


static func rk(r: int, g: int, b: int, a := 1.0) -> Color:
	return Color(r / 255.0, g / 255.0, b / 255.0, a)


static func model(ad: String, m: Material, lod := 0) -> Mesh:
	var y := Yapi.new()
	match ad:
		"kmasa": _kmasa(y, lod)
		"semsiye": _semsiye(y, lod)
		"tabure": _tabure(y, lod)
		"manavt": _manavt(y, lod)
		"askilik": _askilik(y, lod)
		"apano": _apano(y, lod)
		"atm": _atm(y, lod)
		"eczane": _eczane(y)
		"dolapb": _dolapb(y, lod)
		"golgelik": _golgelik(y, lod)
		"takisik": _takisik(y, lod)
		"asma": _asma(y, lod)
		"tezgah": _tezgah(y, lod)
	return y.ag(m)


static func _sandalye(y: Yapi, m: Vector3, yon: float, lod: int) -> void: # orme sirtli kafe sandalyesi; yon: baktigi taraf (0: +z)
	var ba := Basis(Vector3.UP, yon)
	var ayak := rk(36, 38, 40)
	var otur := Color(.94, .94, .94, .5)
	y.puruz = .7
	y.kutu(m + ba * Vector3(0, .45, 0), Vector3(.42, .045, .42), otur, ba)
	if lod:
		y.kutu(m + ba * Vector3(0, .68, -.20), Vector3(.40, .40, .03), otur.darkened(.08), ba)
		y.kutu(m + ba * Vector3(0, .22, 0), Vector3(.34, .42, .34), Color(.16, .16, .16), ba)
		return
	for k in 4: # sirt citalari
		y.kutu(m + ba * Vector3(0, .57 + k * .085, -.195 - k * .012), Vector3(.39, .055, .022), otur.darkened(.05 * (k % 2)), ba)
	y.puruz = .4
	y.metal = .6
	for x: float in [-.18, .18]:
		y.boru(m + ba * Vector3(x, .45, -.18), m + ba * Vector3(x, .90, -.245), .013, .013, 5, ayak)
		y.boru(m + ba * Vector3(x, 0, -.21), m + ba * Vector3(x, .45, -.18), .013, .013, 5, ayak)
		y.boru(m + ba * Vector3(x, 0, .20), m + ba * Vector3(x, .45, .17), .013, .013, 5, ayak)
		y.boru(m + ba * Vector3(x, .66, -.21), m + ba * Vector3(x, .64, .15), .013, .013, 5, ayak)
		y.boru(m + ba * Vector3(x, .64, .15), m + ba * Vector3(x, .45, .17), .013, .013, 5, ayak)
	y.metal = 0.0


static func _kmasa(y: Yapi, lod: int) -> void: # kafe masasi, iki yaninda sandalye: 1,9 x ,75 m
	var ah := rk(150, 104, 66)
	y.puruz = .5
	y.kutu(Vector3(0, .735, 0), Vector3(.70, .035, .70), ah)
	y.puruz = .4
	if lod:
		y.kutu(Vector3(0, .36, 0), Vector3(.07, .72, .07), rk(30, 31, 33))
	else:
		for k in 4:
			y.kutu(Vector3(-.2625 + k * .175, .755, 0), Vector3(.168, .006, .69), ah.darkened(.07 * (k % 2)).lightened(.04))
		y.boru(Vector3(0, .04, 0), Vector3(0, .72, 0), .032, .032, 8, rk(30, 31, 33))
		y.dondur([Vector2(.24, 0), Vector2(.24, .018), Vector2(.05, .05), Vector2(.032, .06)], 14, rk(30, 31, 33))
		y.puruz = .2 # iki bardak, tabak ve pecetelik
		for q: Vector3 in [Vector3(-.19, .758, .10), Vector3(.18, .758, -.12)]:
			y.dondur([Vector2(.055, .0), Vector2(.058, .008), Vector2(.0, .008)], 10, rk(240, 238, 232), q)
			y.dondur([Vector2(.020, .008), Vector2(.026, .035), Vector2(.022, .055), Vector2(.030, .085), Vector2(.0, .080)], 8, rk(150, 48, 20), q)
		y.puruz = .5
		y.kutu(Vector3(.05, .80, .16), Vector3(.12, .08, .05), rk(46, 40, 36))
		y.kutu(Vector3(.05, .845, .16), Vector3(.10, .03, .03), rk(246, 246, 244))
	_sandalye(y, Vector3(-.66, 0, .02), PI / 2 + .06, lod)
	_sandalye(y, Vector3(.66, 0, -.02), -PI / 2 + .04, lod)


static func _semsiye(y: Yapi, lod: int) -> void: # 2,5 m kare bahce semsiyesi
	var kol := rk(120, 84, 54)
	y.puruz = .9
	var r := 1.26
	var bez := Color(1, 1, 1, .5)
	for k in 4:
		var a := Basis(Vector3.UP, k * PI / 2)
		var p := a * Vector3(-r, 2.22, r)
		var q := a * Vector3(r, 2.22, r)
		var t := Vector3(0, 2.78, 0)
		var g := bez.darkened(.04 * k)
		y.levha(t, q, p, t, g)
		y.levha(t, p, q, t, g.darkened(.34))
		y.levha(p, q, q + a * Vector3(0, -.16, .015), p + a * Vector3(0, -.16, .015), g.darkened(.06))
		y.levha(q, p, p + a * Vector3(0, -.16, .0), q + a * Vector3(0, -.16, .0), g.darkened(.36))
		if lod == 0:
			y.boru(Vector3(0, 2.72, 0), a * Vector3(r, 2.20, r), .010, .010, 4, kol, false)
			y.boru(Vector3(0, 2.05, 0), a * Vector3(r * .5, 2.46, r * .5), .010, .010, 4, kol, false)
	y.puruz = .6
	y.boru(Vector3(0, 0, 0), Vector3(0, 2.86, 0), .026, .024, 4 if lod else 8, kol)
	y.puruz = .85
	y.dondur([Vector2(.30, 0), Vector2(.30, .07), Vector2(.06, .12), Vector2(.0, .12)], 6 if lod else 16, rk(120, 118, 112))


static func _tabure(y: Yapi, lod: int) -> void: # cay ocagi: alcak ahsap masa ve dort kursu
	var ah := rk(128, 80, 46)
	y.puruz = .7
	y.kutu(Vector3(0, .43, 0), Vector3(.52, .03, .52), ah)
	for k in 4:
		var a := k * PI / 2 + .3
		var m := Vector3(cos(a), 0, sin(a)) * .58
		y.kutu(m + Vector3(0, .31, 0), Vector3(.29, .035, .29), Color(.95, .95, .95, .5), Basis(Vector3.UP, a))
		if lod:
			y.kutu(m + Vector3(0, .15, 0), Vector3(.22, .28, .22), ah.darkened(.45))
		else:
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				y.kutu(m + Vector3(q.x * .11, .15, q.y * .11), Vector3(.03, .30, .03), ah.darkened(.2))
				if k == 0:
					y.kutu(Vector3(q.x * .22, .21, q.y * .22), Vector3(.035, .42, .035), ah.darkened(.2))
	if lod == 0: # ince belli cay bardaklari
		y.puruz = .15
		for q: Vector3 in [Vector3(-.13, .446, .08), Vector3(.12, .446, -.10), Vector3(.10, .446, .13)]:
			y.dondur([Vector2(.050, 0), Vector2(.054, .007), Vector2(.0, .007)], 10, rk(236, 234, 228), q)
			y.dondur([Vector2(.020, .007), Vector2(.026, .030), Vector2(.021, .052), Vector2(.029, .082), Vector2(.0, .076)], 8, rk(146, 42, 16), q)


static func _manavt(y: Yapi, lod: int) -> void: # manav tezgahi: 2 x ,95 m, uc basamakta sekiz kasa
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var ay := rk(92, 96, 98)
	y.puruz = .5
	for x: float in [-.94, 0.0, .94]:
		y.kutu(Vector3(x, .20, .82), Vector3(.035, .40, .035), ay)
		y.kutu(Vector3(x, .45, .08), Vector3(.035, .90, .035), ay)
	var MEY := [rk(206, 36, 26), rk(236, 134, 24), rk(110, 156, 40), rk(240, 206, 60), rk(92, 36, 70), rk(226, 86, 40), rk(60, 116, 44), rk(170, 26, 40), rk(214, 178, 110), rk(238, 160, 40), rk(150, 190, 70), rk(196, 40, 30)]
	for s in 3:
		for k in 4:
			var m := Vector3(-.735 + k * .49, .44 + (2 - s) * .20, .80 - (2 - s) * .30)
			var ka := [rk(188, 152, 104), rk(40, 96, 60), rk(30, 74, 130)][(s + k) % 3] as Color
			var eg := Basis(Vector3.RIGHT, .34)
			y.puruz = .8
			y.kutu(m, Vector3(.46, .02, .31), ka.darkened(.3), eg)
			for z: float in [-.155, .155]:
				y.kutu(m + eg * Vector3(0, .055, z), Vector3(.47, .11, .016), ka, eg)
			for x: float in [-.23, .23]:
				y.kutu(m + eg * Vector3(x, .055, 0), Vector3(.016, .11, .31), ka.darkened(.12), eg)
			var c := MEY[(s * 5 + k * 7) % MEY.size()] as Color
			y.puruz = .42
			if lod:
				y.kutu(m + eg * Vector3(0, .09, 0), Vector3(.44, .05, .29), c, eg)
			else:
				for i in 5:
					for j in 3:
						y.kure(m + eg * Vector3(-.175 + i * .0875 + r.randf_range(-.01, .01), .095 + r.randf_range(-.01, .02), -.092 + j * .092), Vector3(.047, .043, .047), 6, 4, c.lightened(r.randf_range(0, .14)).darkened(r.randf_range(0, .14)))


static func _askilik(y: Yapi, lod: int) -> void: # onunde giysi asili boru askilik: 1,6 m
	var r := RandomNumberGenerator.new()
	r.seed = 21
	y.puruz = .25
	y.metal = .8
	var kr := rk(186, 188, 190)
	for x: float in [-.78, .78]:
		y.boru(Vector3(x, .04, .45), Vector3(x, 1.58, .45), .016, .016, 6, kr)
		y.kutu(Vector3(x, .03, .45), Vector3(.03, .03, .55), kr)
	y.boru(Vector3(-.78, 1.58, .45), Vector3(.78, 1.58, .45), .016, .016, 6, kr)
	y.metal = 0.0
	y.puruz = .95
	var n := 7 if lod else 15
	for k in n:
		var x := lerpf(-.70, .70, float(k) / (n - 1))
		var c := Color.from_hsv([.0, .58, .62, .10, .92, .35, .0, .55, .08, .75][r.randi() % 10], [.0, .55, .75, .35, .60, .45, .0, .30, .55, .35][r.randi() % 10], r.randf_range(.18, .92))
		var h := r.randf_range(.62, 1.02)
		var ba := Basis(Vector3.UP, r.randf_range(-.18, .18))
		y.kutu(Vector3(x, 1.50 - h * .5, .45), Vector3(.030 if lod == 0 else .11, h, .40), c, ba)
		if lod == 0:
			y.kutu(Vector3(x, 1.38, .45), Vector3(.026, .20, .54), c.darkened(.08), ba)
			y.kutu(Vector3(x, 1.535, .45), Vector3(.008, .05, .008), kr)


static func _apano(y: Yapi, lod: int) -> void: # kaldirimdaki ayakli menu tahtasi
	var ah := rk(116, 74, 42)
	var r := RandomNumberGenerator.new()
	r.seed = 8
	for s: float in [-1.0, 1.0]:
		var ba := Basis(Vector3.UP, 0.0 if s > 0 else PI) * Basis(Vector3.RIGHT, -.20)
		var m := Vector3(0, .49, .105 * s)
		y.puruz = .7
		y.kutu(m, Vector3(.62, 1.0, .022), ah, ba)
		y.puruz = .9
		y.kutu(m + ba * Vector3(0, .02, .008), Vector3(.53, .84, .012), rk(34, 40, 38), ba)
		if lod:
			continue
		for k in 8: # tebesirle yazilmis menu
			var c: Color = [rk(250, 214, 90), rk(240, 240, 236), rk(240, 240, 236), rk(150, 210, 230)][0 if k == 0 else 1 + k % 3]
			var h := .33 - k * .086
			if k == 0:
				y.kutu(m + ba * Vector3(0, h + .03, .016), Vector3(.34, .055, .003), c, ba)
			else:
				var w := r.randf_range(.16, .28)
				y.kutu(m + ba * Vector3(-.23 + w * .5, h, .016), Vector3(w, .016, .003), c, ba)
				y.kutu(m + ba * Vector3(.195, h, .016), Vector3(.07, .016, .003), rk(240, 240, 236), ba)


static func _atm(y: Yapi, _lod: int) -> void: # duvara bitisik para cekme makinesi: ,95 x ,75 x 2,15 m
	var g := rk(206, 210, 214)
	y.puruz = .4
	y.kutu(Vector3(0, .53, .36), Vector3(.92, 1.06, .72), g)
	y.kutu(Vector3(0, 1.60, .16), Vector3(.92, 1.10, .32), g)
	for x: float in [-.44, .44]:
		y.kutu(Vector3(x, 1.50, .38), Vector3(.04, .92, .66), Color(.94, .94, .94, .5))
	y.kutu(Vector3(0, 2.04, .40), Vector3(.94, .26, .74), Color(1, 1, 1, .5))
	y.kutu(Vector3(0, 2.045, .775), Vector3(.70, .10, .012), rk(250, 250, 250, 0.0))
	y.kutu(Vector3(0, 2.045, .782), Vector3(.70, .10, .006), rk(246, 246, 246))
	y.kutu(Vector3(0, 1.50, .33), Vector3(.42, .32, .03), rk(22, 24, 28))
	y.puruz = .12
	y.kutu(Vector3(0, 1.50, .348), Vector3(.37, .27, .008), rk(60, 130, 190, 0.0))
	y.kutu(Vector3(0, 1.50, .352), Vector3(.37, .27, .004), rk(56, 118, 170))
	y.puruz = .4
	y.kutu(Vector3(0, 1.10, .46), Vector3(.80, .05, .50), rk(120, 126, 132), Basis(Vector3.RIGHT, .16))
	y.kutu(Vector3(-.12, 1.14, .55), Vector3(.18, .012, .14), rk(40, 42, 46), Basis(Vector3.RIGHT, .16))
	for i in 4:
		for j in 3:
			y.kutu(Vector3(-.17 + j * .048, 1.158 - i * .005, .50 + i * .032), Vector3(.036, .010, .023), rk(214, 216, 220), Basis(Vector3.RIGHT, .16))
	y.kutu(Vector3(.22, 1.26, .335), Vector3(.10, .028, .03), rk(40, 200, 90))
	y.kutu(Vector3(0, .82, .725), Vector3(.34, .05, .012), rk(30, 32, 36))


static func _eczane(y: Yapi) -> void: # eczanelerin duvara dik asili kirmizi E isareti; kutu ,72 m
	y.puruz = .4
	y.boru(Vector3(0, .22, 0), Vector3(0, .22, .30), .018, .018, 6, rk(60, 62, 64))
	y.boru(Vector3(0, -.22, 0), Vector3(0, -.22, .30), .018, .018, 6, rk(60, 62, 64))
	y.kutu(Vector3(0, 0, .66), Vector3(.13, .74, .74), rk(238, 238, 236))
	for s: float in [-1.0, 1.0]:
		for k: Array in [[Vector3(0, 0, .19), Vector3(.02, .52, .12)], [Vector3(0, .20, 0), Vector3(.02, .12, .48)], [Vector3(0, 0, .02), Vector3(.02, .11, .40)], [Vector3(0, -.20, 0), Vector3(.02, .12, .48)]]:
			var p: Vector3 = k[0]
			p.z *= s
			y.kutu(Vector3(.062 * s, 0, .66) + p, k[1], rk(214, 18, 24))
			y.kutu(Vector3(.066 * s, 0, .66) + p, k[1], rk(214, 18, 24, 0.0))


static func _dolapb(y: Yapi, lod: int) -> void: # bakkal onu: camli icecek dolabi, dondurma sandigi, su damacanalari; 2 m
	y.puruz = .4
	var m := Vector3(-.62, 0, .36)
	y.kutu(m + Vector3(0, .97, -.02), Vector3(.66, 1.94, .58), rk(200, 30, 34))
	y.kutu(m + Vector3(0, 1.80, .275), Vector3(.60, .22, .02), rk(250, 250, 250))
	y.kutu(m + Vector3(0, .98, .275), Vector3(.56, 1.34, .012), rk(24, 28, 32))
	var S := [rk(206, 26, 30), rk(240, 130, 24), rk(30, 110, 60), rk(40, 90, 170), rk(236, 220, 90), rk(60, 40, 34)]
	for k in 5:
		var h := .40 + k * .255
		y.kutu(m + Vector3(0, h - .012, .284), Vector3(.54, .012, .01), rk(220, 224, 226))
		if lod:
			y.kutu(m + Vector3(0, h + .09, .283), Vector3(.50, .16, .008), S[k])
		else:
			for i in 7:
				y.kutu(m + Vector3(-.225 + i * .075, h + .08, .286), Vector3(.050, .15, .012), (S[(k * 2 + i / 3) % 6] as Color).lightened(.05 * (i % 2)))
				y.kutu(m + Vector3(-.225 + i * .075, h + .175, .286), Vector3(.024, .04, .012), rk(236, 236, 234))
	y.puruz = .08
	y.kutu(m + Vector3(.25, 1.0, .305), Vector3(.02, .60, .03), rk(190, 192, 194))
	y.puruz = .35
	var d := Vector3(.32, 0, .36) # dondurma sandigi
	y.kutu(d + Vector3(0, .44, 0), Vector3(1.05, .80, .60), rk(240, 242, 244))
	y.kutu(d + Vector3(0, .50, .304), Vector3(.98, .46, .01), rk(30, 120, 190))
	y.kutu(d + Vector3(-.22, .52, .311), Vector3(.30, .26, .008), rk(248, 214, 60))
	y.kutu(d + Vector3(.24, .50, .311), Vector3(.22, .30, .008), rk(226, 60, 110))
	y.puruz = .06
	y.kutu(d + Vector3(0, .86, .02), Vector3(.98, .03, .52), rk(70, 84, 92), Basis(Vector3.RIGHT, .10))
	if lod == 0:
		y.puruz = .3
		for k in 2: # su damacanalari
			y.dondur([Vector2(.0, 0), Vector2(.135, .0), Vector2(.14, .10), Vector2(.13, .18), Vector2(.14, .27), Vector2(.12, .34), Vector2(.03, .41), Vector2(.03, .46), Vector2(.0, .46)], 12, rk(120, 170, 208), Vector3(1.04 + k * .02, 0, .22 + k * .32))


static func _golgelik(y: Yapi, lod: int) -> void: # Gaziler Caddesi: kahverengi celik konsol, aralari acik lata golgelik (foto_sokak 170-171). En 1 m (ornek uzatir), duvardan 2,9 m disari
	var ah := rk(112, 68, 48)
	var ce := rk(94, 54, 42)
	y.puruz = .6
	var n := 5 if lod else 10
	for k in n: # sokaga paralel latalar
		y.kutu(Vector3(0, .03, lerpf(.24, 2.78, float(k) / (n - 1))), Vector3(1.0, .12, .075 if lod == 0 else .13), ah.darkened(.07 * (k % 3)))
	y.puruz = .5
	y.metal = .35
	y.kutu(Vector3(0, -.04, 2.92), Vector3(1.0, .22, .06), ce)
	y.kutu(Vector3(-.5, -.09, 1.46), Vector3(.075, .14, 2.92), ce)
	if lod == 0:
		y.boru(Vector3(-.5, -.95, .03), Vector3(-.5, -.14, 1.60), .028, .028, 6, ce)


static func _takisik(y: Yapi, lod: int) -> void: # iki cepheye tutunan hilal bicimli isik kemeri (foto_sokak 169-171): alt ve ust yay arasinda yildiz kafes. Aciklik 8,4 m, ornek en boyunca olceklenir
	var n := 12 if lod else 26
	var gr := rk(168, 172, 178)
	var ak := rk(228, 234, 242)
	var mv := rk(132, 172, 220)
	var yay := func(t: float, h: float) -> Vector3: return Vector3((t - .5) * 8.4, sin(PI * t) * h, 0)
	y.puruz = .4
	for k in n:
		var t0 := float(k) / n
		var t1 := float(k + 1) / n
		var u0: Vector3 = yay.call(t0, 1.95)
		var u1: Vector3 = yay.call(t1, 1.95)
		var a0: Vector3 = yay.call(t0, 1.05)
		var a1: Vector3 = yay.call(t1, 1.05)
		y.boru(u0, u1, .036, .036, 5, gr, false)
		y.boru(a0, a1, .030, .030, 5, gr, false)
		y.boru(a0, u1, .011, .011, 3, ak, false)
		y.boru(u0, a1, .011, .011, 3, ak, false)
		if lod == 0:
			var m0 := (u0 + a0) * .5
			var m1 := (u1 + a1) * .5
			var ut := (u0 + u1) * .5
			var al := (a0 + a1) * .5
			for q: Array in [[m0, ut], [ut, m1], [m1, al], [al, m0], [ut, al]]: # caprazlarla birlikte sekiz koseli yildiz
				y.boru(q[0], q[1], .008, .008, 3, mv, false)
			y.boru(m0, m1, .008, .008, 3, ak, false)
			if k:
				y.kutu(u0 + Vector3(0, -.055, 0), Vector3(.045, .045, .06), rk(186, 214, 255, 0.0))
				y.kutu(a0 + Vector3(0, -.05, 0), Vector3(.04, .04, .055), rk(255, 226, 170, 0.0))
	for x: float in [-4.2, 4.2]:
		y.kutu(Vector3(x, .02, 0), Vector3(.10, .34, .22), gr.darkened(.3))


const KUMAS := [[30, 30, 34], [38, 46, 74], [96, 98, 104], [188, 172, 146], [232, 230, 224], [112, 34, 44], [176, 42, 44], [196, 152, 62], [44, 92, 92], [70, 58, 48], [150, 170, 196], [204, 132, 150]]


static func _giysi(y: Yapi, m: Vector3, tur: int, r: Color, yon: float, lod: int) -> void: # askidaki giysi: 0 gomlek, 1 pantolon, 2 elbise, 3 ceket. m: asildigi nokta
	var ba := Basis(Vector3.UP, yon)
	if tur == 1:
		y.kutu(m + ba * Vector3(0, -.09, 0), Vector3(.36, .12, .06), r.darkened(.06), ba)
		for x: float in [-.092, .092]:
			y.kutu(m + ba * Vector3(x, -.54, 0), Vector3(.165, .82, .06), r, ba * Basis(Vector3.BACK, x * .18))
	elif tur == 2:
		for z: float in [-.035, .035]:
			var p: Array = [Vector3(-.17, -.05, z), Vector3(.17, -.05, z), Vector3(.31, -1.18, z), Vector3(-.31, -1.18, z)].map(func(q: Vector3) -> Vector3: return m + ba * q)
			if z > 0:
				y.levha(p[0], p[1], p[2], p[3], r)
			else:
				y.levha(p[1], p[0], p[3], p[2], r)
		if lod == 0:
			y.kutu(m + ba * Vector3(0, -.44, .037), Vector3(.37, .035, .012), r.darkened(.35), ba)
	else:
		var h := .74 if tur == 3 else .62
		y.kutu(m + ba * Vector3(0, -.06 - h * .5, 0), Vector3(.44, h, .07 if tur == 3 else .05), r, ba)
	if tur != 1 and lod == 0: # kollar, yaka
		for x: float in [-1.0, 1.0]:
			y.kutu(m + ba * Vector3(x * .255, -.32 if tur != 2 else -.26, 0), Vector3(.12, .52 if tur != 2 else .40, .055), r.darkened(.10), ba * Basis(Vector3.BACK, x * .20))
		y.kutu(m + ba * Vector3(0, -.05, .012), Vector3(.17, .05, .07), r.darkened(.28), ba)
		if tur == 3:
			y.kutu(m + ba * Vector3(0, -.42, .037), Vector3(.022, .70, .006), r.darkened(.5), ba)


static func _asma(y: Yapi, lod: int) -> void: # sacagin altina asilmis giysiler (foto_sokak 169-171): 1,7 m, duvardan .8 m disari
	var r := RandomNumberGenerator.new()
	r.seed = 33
	y.puruz = .3
	y.metal = .6
	for z: float in [.42, .84]:
		y.boru(Vector3(-.86, 2.62, z), Vector3(.86, 2.62, z), .013, .013, 5, rk(178, 180, 184))
	if lod == 0:
		for x: float in [-.80, .80]:
			for z: float in [.42, .84]:
				y.boru(Vector3(x, 2.62, z), Vector3(x, 3.05, z), .005, .005, 3, rk(120, 122, 126), false)
	y.metal = 0.0
	y.puruz = .95
	var renk := func() -> Color:
		var k: Array = KUMAS[r.randi() % KUMAS.size()]
		return rk(k[0], k[1], k[2]).lightened(r.randf_range(0.0, .10))
	for k in 4: # one bakanlar
		_giysi(y, Vector3(-.66 + k * .44 + r.randf_range(-.04, .04), 2.60, .84), [3, 2, 0, 1][(k + r.randi() % 2) % 4], renk.call(), r.randf_range(-.22, .22), lod)
	for k in (5 if lod else 11): # arkada yan yana dizili olanlar
		var x := lerpf(-.78, .78, float(k) / (4.0 if lod else 10.0))
		var h := r.randf_range(.62, 1.05)
		y.kutu(Vector3(x, 2.58 - h * .5, .42), Vector3(.045 if lod == 0 else .20, h, .42), renk.call(), Basis(Vector3.UP, r.randf_range(-.2, .2)))


static func _tezgah(y: Yapi, lod: int) -> void: # dukkan onunde basamakli mal tezgahi, yaninda acik cuvallar: 1,8 m
	var r := RandomNumberGenerator.new()
	r.seed = 12
	y.puruz = .85
	y.kutu(Vector3(-.18, .36, .40), Vector3(1.36, .70, .60), Color(.90, .90, .90, .5))
	y.kutu(Vector3(-.18, .72, .40), Vector3(1.42, .035, .66), rk(120, 84, 54))
	for s in 3: # basamaklar ve kutular
		var z := .62 - s * .20
		var yb := .74 + s * .15
		if s:
			y.kutu(Vector3(-.18, .74 + s * .075, z - .02), Vector3(1.38, s * .15, .20), rk(150, 112, 76))
		var n := 4 if lod else 9
		for k in n:
			var h := r.randf_range(.09, .19)
			var c := Color.from_hsv(r.randf(), r.randf_range(.25, .72), r.randf_range(.45, .92))
			var x := -.18 + lerpf(-.60, .60, float(k) / (n - 1))
			y.kutu(Vector3(x, yb + h * .5, z), Vector3(1.24 / n - .012, h, .15), c, Basis(Vector3.UP, r.randf_range(-.06, .06)))
			if lod == 0 and k % 2 == 0:
				y.kutu(Vector3(x, yb + h * .55, z + .077), Vector3(.075, h * .42, .004), c.lightened(.6))
	for k in 2: # cuvallar
		var m := Vector3(.74, 0, .28 + k * .44)
		y.dondur([Vector2(.0, 0), Vector2(.17, .0), Vector2(.21, .14), Vector2(.20, .38), Vector2(.225, .44), Vector2(.19, .43)], 7 if lod else 12, rk(178, 148, 102), m)
		y.dondur([Vector2(.195, .40), Vector2(.11, .455), Vector2(.0, .475)], 7 if lod else 12, [rk(158, 44, 26), rk(206, 160, 70)][k], m)
