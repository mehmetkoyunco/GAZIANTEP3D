class_name Isik
extends RefCounted
## Trafik isigi direkleri. Tek ag butun cesitleri icerir; ornegin turune uymayan parcalari golge/isik.gdshader gizler.
## INSTANCE_CUSTOM: x periyot, y yesilin basi, z yesil suresi, w tur + kol boyu / 10
##   tur: 0 kollu direk + yaya isigi, 1 kollu direk, 2 yalniz yaya isigi, 3 kolsuz direk + yaya isigi, 4 kolsuz direk
## COLOR: r * 16 parca (0 boyali metal, 1 kutu, 2 mercek, 3 siperlik ici, 4 geri sayim, 5 arka levha, 6 beton), g * 8 kume, b kol boyunca pay, a mercek no / 8
##   kume: 0 uzun direk ve kol, 1 orta direk, 2 kisa direk, 3 kol ucundaki kutu, 4 direkteki kutu, 5 yaya kutusu
## Yerel +z: isigin baktigi yon (yaklasan surucuye), -x: yolun ustu

const KOL := 2.0 # agdaki kol boyu; golgelendirici uzatir


static func _r(p: int, k: int, pay := 0.0, m := 0) -> Color:
	return Color(p / 16.0, k / 8.0, pay, m / 8.0)


## Kosesi yuvarlak kutu: on yuzu +Z
static func _dolap(y: Yapi, o: Vector3, b: Vector3, r: float, renk: Color, ba: Basis, kose: int) -> void:
	var P: Array[Vector2] = []
	var N: Array[Vector2] = []
	for q: Array in [[1, 1, 0.0], [-1, 1, .5], [-1, -1, 1.0], [1, -1, 1.5]]:
		for k in kose + 1:
			var a: float = PI * (q[2] + .5 * k / maxf(kose, 1))
			var d := Vector2(cos(a), sin(a))
			P.append(Vector2(q[0] * (b.x * .5 - r), q[1] * (b.y * .5 - r)) + d * r)
			N.append(d)
	var n := P.size()
	for i in n:
		var j := (i + 1) % n
		var a := P[i]
		var c := P[j]
		var h := b.z * .5
		y.levha(o + ba * Vector3(a.x, a.y, -h), o + ba * Vector3(a.x, a.y, h), o + ba * Vector3(c.x, c.y, h), o + ba * Vector3(c.x, c.y, -h), renk, [], [ba * Vector3(N[i].x, N[i].y, 0), ba * Vector3(N[i].x, N[i].y, 0), ba * Vector3(N[j].x, N[j].y, 0), ba * Vector3(N[j].x, N[j].y, 0)])
		for s: float in [1.0, -1.0]:
			var e := [o + ba * Vector3(0, 0, h * s), o + ba * Vector3(c.x, c.y, h * s), o + ba * Vector3(a.x, a.y, h * s), o + ba * Vector3(0, 0, h * s)]
			if s < 0:
				e = [e[0], e[2], e[1], e[3]]
			y.levha(e[0], e[1], e[2], e[3], renk, [], [ba * Vector3(0, 0, s), ba * Vector3(0, 0, s), ba * Vector3(0, 0, s), ba * Vector3(0, 0, s)])


## Kare icine cizilen yuz (mercek, geri sayim): UV -1..1
static func _yuz(y: Yapi, o: Vector3, r: Vector2, renk: Color, ba: Basis) -> void:
	y.levha(o + ba * Vector3(-r.x, -r.y, 0), o + ba * Vector3(-r.x, r.y, 0), o + ba * Vector3(r.x, r.y, 0), o + ba * Vector3(r.x, -r.y, 0), renk, [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)])


static func _siperlik(y: Yapi, o: Vector3, r: float, boy: float, renk: Color, ba: Basis, n: int) -> void:
	for i in n:
		var a0 := PI * lerpf(-.16, 1.16, float(i) / n)
		var a1 := PI * lerpf(-.16, 1.16, float(i + 1) / n)
		var d0 := Vector3(cos(a0), sin(a0), 0)
		var d1 := Vector3(cos(a1), sin(a1), 0)
		var b0 := boy * (.45 + .55 * clampf(sin(a0) + .25, 0, 1))
		var b1 := boy * (.45 + .55 * clampf(sin(a1) + .25, 0, 1))
		y.levha(o + ba * (d0 * r), o + ba * (d0 * r + Vector3(0, 0, b0)), o + ba * (d1 * r + Vector3(0, 0, b1)), o + ba * (d1 * r), renk, [], [ba * d0, ba * d0, ba * d1, ba * d1])


## Uc gozlu arac isigi; m: kutunun ortasi
static func _arac(y: Yapi, m: Vector3, kume: int, pay: float, lod: int) -> void:
	var I := Basis.IDENTITY
	_dolap(y, m, Vector3(.30, .90, .17), .045, _r(1, kume, pay), I, 3 if lod == 0 else 0)
	for i in 3:
		var o := m + Vector3(0, .28 - .28 * i, .087)
		_yuz(y, o, Vector2(.112, .112), _r(2, kume, pay, i), I)
		_siperlik(y, o, .122, .20, _r(3, kume, pay), I, 10 if lod == 0 else 4)


static func model(m: Material, lod := 0) -> Mesh:
	var y := Yapi.new()
	var sg := 12 if lod == 0 else 6
	# uzun direk, dirsek ve kol
	var d := _r(0, 0)
	y.boru(Vector3(0, -.3, 0), Vector3(0, 4.95, 0), .088, .070, sg, d, false)
	var on := Vector3(0, 4.95, 0)
	var ks := 6 if lod == 0 else 3
	for i in ks:
		var a := PI * .5 * (i + 1) / ks
		var p := Vector3(-.75 * (1.0 - cos(a)), 4.95 + .75 * sin(a), 0)
		y.boru(on, p, .070, .066, sg, d, false)
		on = p
	var bas := y.v.size()
	y.boru(on, Vector3(-KOL - .10, 5.74, 0), .066, .048, sg, d)
	for i in range(bas, y.v.size()): # kol ornekteki boya gore uzar
		y.c[i].b = clampf((on.x - y.v[i].x) / (on.x + KOL + .10), 0, 1)
	_arac(y, Vector3(-KOL, 5.20, .10), 3, 1.0, lod)
	y.boru(Vector3(-KOL, 5.60, .04), Vector3(-KOL, 5.76, 0), .030, .030, sg, _r(0, 3, 1.0))
	_dolap(y, Vector3(-KOL, 5.20, .005), Vector3(.62, 1.22, .012), .07, _r(5, 3, 1.0), Basis.IDENTITY, 3 if lod == 0 else 1)
	_yuz(y, Vector3(-KOL, 5.20, -.004), Vector2(.30, .60), _r(1, 3, 1.0), Basis(Vector3.UP, PI))
	# geri sayim kutusu, kol ucundaki isigin yaninda
	_dolap(y, Vector3(-KOL + .52, 5.42, .07), Vector3(.40, .34, .12), .03, _r(1, 3, 1.0), Basis.IDENTITY, 2 if lod == 0 else 0)
	_yuz(y, Vector3(-KOL + .52, 5.42, .1312), Vector2(.18, .15), _r(4, 3, 1.0), Basis.IDENTITY)
	if lod == 0:
		y.boru(Vector3(-KOL + .52, 5.58, .05), Vector3(-KOL + .52, 5.76, 0), .022, .022, 8, _r(0, 3, 1.0))
	# orta ve kisa direkler
	y.boru(Vector3(0, -.3, 0), Vector3(0, 3.62, 0), .062, .058, sg, _r(0, 1))
	y.boru(Vector3(0, -.3, 0), Vector3(0, 2.86, 0), .055, .052, sg, _r(0, 2))
	if lod == 0:
		for q: Array in [[0, .135], [1, .10], [2, .095]]: # taban bilezigi ve kapagi
			y.dondur([Vector2(q[1] * 1.7, -.02), Vector2(q[1] * 1.7, .015), Vector2(q[1], .03), Vector2(q[1], .20), Vector2(q[1] * .8, .235)], 14, _r(0, q[0]))
		y.kure(Vector3(0, 3.62, 0), Vector3(.062, .035, .062), 10, 4, _r(0, 1))
		y.kure(Vector3(0, 2.86, 0), Vector3(.056, .03, .056), 10, 4, _r(0, 2))
	# direkteki arac isigi
	_arac(y, Vector3(.0, 3.05, .19), 4, 0.0, lod)
	for h: float in [2.75, 3.35]:
		y.boru(Vector3(0, h, 0), Vector3(0, h, .13), .020, .020, 6, _r(0, 4), false)
	# yaya isigi: yola (-x) bakar
	var ba := Basis(Vector3.UP, -PI * .5)
	_dolap(y, Vector3(-.175, 2.28, 0), Vector3(.27, .56, .15), .035, _r(1, 5), ba, 3 if lod == 0 else 0)
	for i in 2:
		var o := Vector3(-.2525, 2.41 - .26 * i, 0)
		_yuz(y, o, Vector2(.105, .105), _r(2, 5, 0.0, 3 + i), ba)
		_siperlik(y, o, .114, .13, _r(3, 5), ba, 8 if lod == 0 else 4)
	if lod == 0:
		for h: float in [2.12, 2.44]:
			y.boru(Vector3(0, h, 0), Vector3(-.11, h, 0), .018, .018, 6, _r(0, 5), false)
		_dolap(y, Vector3(-.085, 1.12, 0), Vector3(.11, .19, .07), .02, Color(1 / 16.0, 5 / 8.0, 0, 1), ba, 2) # yaya dugmesi (sari kutu)
	return y.ag(m)
