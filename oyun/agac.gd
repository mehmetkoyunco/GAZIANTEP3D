class_name Agac
extends RefCounted
## Dallari ve yaprak surgunleriyle kurulan agaclar.
## tur: 0 dut/cinar, 1 kizilcam, 2 servi, 3 zakkum, 4 top akasya, 5 disbudak.  lod: 0 yakin, 1 orta, 2 uzak
## UV: yaprakta doku yeri, govdede (cevre, boy) metre.  COLOR: r ic golge, g ruzgar payi, b 0 yaprak / 1 govde / .5 agac cukuru, a kabuk tonu

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var u := PackedVector2Array()
var w := PackedFloat32Array() # teget
var t := PackedInt32Array()
var rr := RandomNumberGenerator.new()
var M := Vector3.ZERO # tac ortasi
var R := Vector3.ONE # tac yaricapi


static func model(tur: int, lod: int, m: Material) -> Mesh:
	var a := Agac.new()
	a.rr.seed = 131 + tur * 7
	match tur:
		0: a._yaprakli(lod, 2.45, Vector3(0, 4.95, 0), Vector3(2.75, 2.30, 2.75), 9, 5, .17, [0, 1, 12], 5, 1.32, .5, 74)
		4: a._yaprakli(lod, 2.20, Vector3(0, 3.75, 0), Vector3(1.70, 1.50, 1.70), 8, 4, .10, [4, 5, 15], 5, 1.04, .55, 60)
		5: a._yaprakli(lod, 2.70, Vector3(0, 5.75, 0), Vector3(2.25, 3.05, 2.25), 10, 5, .16, [2, 3, 13], 4, 1.38, .42, 84)
		1: a._cam(lod)
		2: a._servi(lod)
		3: a._zakkum(lod)
	if lod == 0 and tur != 3:
		a._cukur()
	return a._ag(m)


## Bahce calisi: yaprak surgunlerinden toparlak kume, yaklasik 1,1 m boyunda (ornek olcegi degistirir)
static func calilik(lod: int, m: Material) -> Mesh:
	var a := Agac.new()
	a.rr.seed = 977
	a.M = Vector3(0, .52, 0); a.R = Vector3(.62, .58, .62)
	for k: int in [44, 13, 5][lod]:
		var y0 := 1.0 - 1.55 * (k + .5) / ([44, 13, 5][lod] as int)
		var az := k * 2.39996 + a.rr.randf() * .5
		var e := Vector3(cos(az) * sqrt(1.0 - y0 * y0), y0, sin(az) * sqrt(1.0 - y0 * y0))
		var b: Vector3 = a.M + e * a.R * a.rr.randf_range(.35, .72)
		b.y = maxf(b.y, .10)
		var d := (e * .60 + a._rs() * .55 + Vector3.UP * .45).normalized()
		var y := a._nor(b) * .8 + a._rs() * .6
		var s: float = a.rr.randf_range(.46, .62) * [1.0, 1.65, 2.3][lod]
		a._kart(b, d, (y - d * y.dot(d)).normalized(), s, s, [4, 5][a.rr.randi() % 2] if lod == 0 else 15, 1, .0, .45, lod > 0)
	return a._ag(m)


func _rs() -> Vector3:
	return Vector3(rr.randfn(), rr.randfn(), rr.randfn()).normalized()


func _golge(p: Vector3) -> float: # tacin ici ve alti karanlik
	var q := (p - M) / R
	return clampf((.26 + .80 * clampf(q.length(), 0.0, 1.05)) * (.70 + .30 * clampf(q.y * .5 + .6, 0.0, 1.0)), 0.0, 1.0)


func _nor(p: Vector3) -> Vector3:
	return ((p - M) / R + Vector3(0, .32, 0)).normalized()


func _boru(P: Array, r: Array, seg: int, ruz := 0.0, ton := .6) -> void:
	var i := v.size()
	var X := Vector3.ZERO
	var boy := 0.0
	for k in P.size():
		var d: Vector3 = (P[mini(k + 1, P.size() - 1)] - P[maxi(k - 1, 0)]).normalized()
		if k == 0:
			X = d.cross(Vector3.FORWARD if absf(d.z) < .9 else Vector3.RIGHT).normalized()
		else:
			X = (X - d * X.dot(d)).normalized()
			boy += (P[k] - P[k - 1]).length()
		var Y := d.cross(X)
		var cev := maxf(1.0, roundf(TAU * r[0] / .5)) * .5
		var g := .42 + .58 * clampf(((P[k] as Vector3).y) / 1.0, 0.0, 1.0) if ruz == 0.0 else _golge(P[k]) * .8
		for s in seg + 1:
			var q := TAU * s / seg
			var e := X * cos(q) + Y * sin(q)
			v.append(P[k] + e * r[k]); n.append(e); c.append(Color(g, ruz * k / P.size(), 1.0, ton)); u.append(Vector2(cev * s / seg, boy))
			var tg := Y * cos(q) - X * sin(q)
			w.append_array([tg.x, tg.y, tg.z, 1.0])
	for k in P.size() - 1:
		for s in seg:
			var j := i + k * (seg + 1) + s
			var o := j + seg + 1
			t.append_array([o, o + 1, j + 1, o, j + 1, j])


## p: surgunun dalda basladigi yer, d: uzandigi yon, y: yaprak yuzunun baktigi yon
func _kart(p: Vector3, d: Vector3, y: Vector3, boy: float, en: float, goz: int, sira: int, sark := .10, ruz := 1.0, orta := false) -> void:
	var X := d.cross(y).normalized()
	if X == Vector3.ZERO:
		X = d.cross(Vector3.RIGHT).normalized()
	var o := Vector2(goz % 4, goz / 4) * .25
	var i := v.size()
	for k in sira + 1:
		var f := float(k) / sira
		var q := p + d * boy * (f - (.5 if orta else .0)) - Vector3.UP * sark * boy * f * f
		for s: float in [-.5, .5]:
			var a := q + X * en * s
			v.append(a); n.append(_nor(a)); c.append(Color(_golge(a), ruz * (.35 + .65 * f), 0.0, rr.randf())); u.append(o + Vector2(.5 + s * .992, 1.0 - .004 - f * .992) * .25); w.append_array([X.x, X.y, X.z, 1.0])
	for k in sira:
		var j := i + k * 2
		t.append_array([j + 2, j + 3, j + 1, j + 2, j + 1, j])


static func _bez(a: Vector3, k: Vector3, b: Vector3, f: float) -> Vector3:
	return a.lerp(k, f).lerp(k.lerp(b, f), f)


func _yaprakli(lod: int, hg: float, m: Vector3, r: Vector3, ana: int, yan: int, r0: float, goz: Array, kart: int, boy: float, ton: float, dolgu: int) -> void:
	M = m; R = r
	var seg: int = [9, 6, 4][lod]
	var tepe := Vector3(rr.randf_range(-.10, .10), hg, rr.randf_range(-.10, .10))
	var P := [Vector3(0, -.12, 0), Vector3(0, .10, 0), Vector3(0, .42, 0), tepe * .55 + Vector3(rr.randf_range(-.05, .05), 0, rr.randf_range(-.05, .05)), tepe]
	var Q := [r0 * 1.75, r0 * 1.30, r0 * 1.02, r0 * .92, r0 * .86]
	if lod == 2:
		P = [P[0], tepe]; Q = [r0 * 1.2, r0 * .8]
	_boru(P, Q, seg, 0.0, ton)
	var az0 := rr.randf() * TAU
	for i in ana:
		var ust := i >= ana - 2
		var az := az0 + TAU * (i + rr.randf_range(-.22, .22)) / (2 if ust else ana - 2)
		var q := rr.randf_range(.12, .34) if ust else rr.randf_range(.58, .80)
		var h := rr.randf_range(.38, .62) if ust else rr.randf_range(-.30, .34)
		var E := M + Vector3(cos(az) * q * R.x, h * R.y, sin(az) * q * R.z)
		var bas := tepe - Vector3(0, rr.randf_range(.0, .30), 0)
		var K := bas + Vector3((E.x - bas.x) * .35, (E.y - bas.y) * .75 + .15, (E.z - bas.z) * .35)
		if lod < 2:
			var pp := []
			var rp := []
			var nk: int = [5, 3][lod]
			for k in nk + 1:
				pp.append(_bez(bas, K, E, float(k) / nk)); rp.append(lerpf(r0 * .56, r0 * .13, float(k) / nk))
			_boru(pp, rp, [6, 4][lod], .15, ton)
		for j in yan:
			var f := lerpf(.42, 1.0, (j + rr.randf_range(-.2, .2)) / (yan - 1.0))
			f = clampf(f, .3, 1.0)
			var a := _bez(bas, K, E, f)
			var dis := ((a - M) / R).normalized()
			var yon := (dis * .75 + _rs() * .75 + Vector3.UP * .15 + (E - K).normalized() * .35).normalized()
			var L := rr.randf_range(.26, .44) * (R.x + R.y) * .5
			var uc := a + yon * L
			var qk := (uc - M) / R
			if qk.length() > .86:
				uc = M + qk.normalized() * .86 * R
			if lod == 0:
				_boru([a, a.lerp(uc, .5) + Vector3.UP * .04, uc], [r0 * .16, r0 * .10, .006], 4, .4, ton)
				for k in kart:
					var b := a.lerp(uc, rr.randf_range(.22, 1.0))
					var db := ((b - M) / R).normalized()
					var d := (db * .60 + yon * .35 + _rs() * .80 + Vector3.UP * .10).normalized()
					var y := (_nor(b) * .7 + Vector3.UP * .35 + _rs() * .75)
					var s := boy * rr.randf_range(.78, 1.12)
					_kart(b - d * s * .10, d, (y - d * y.dot(d)).normalized(), s, s, goz[rr.randi() % 2], 2, rr.randf_range(.04, .18))
			elif lod == 1:
				for k in 2:
					var d := (((uc - M) / R).normalized() * .4 + _rs()).normalized()
					var y := (_nor(uc) + _rs() * .55)
					var s := boy * rr.randf_range(1.45, 1.85)
					_kart(a.lerp(uc, .45 + .5 * k), d, (y - d * y.dot(d)).normalized(), s, s, goz[2], 1, .0, .7, true)
			elif j % 3 == 1 or (j == 0 and i % 2 == 0):
				var d := (Vector3.UP + _rs() * .6).normalized()
				var y := (_nor(uc) + _rs() * .35)
				var s := boy * rr.randf_range(2.2, 2.7)
				_kart(a.lerp(uc, .7), d, (y - d * y.dot(d)).normalized(), s, s, goz[2], 1, .0, .5, true)


	# dallarin arasini kapatan surgunler: tac tek parca gorunsun
	for k: int in [dolgu, dolgu / 4, dolgu / 14][lod]:
		var y0 := 1.0 - 1.62 * (k + .5) / ([dolgu, dolgu / 4, dolgu / 14][lod] as int)
		var az := k * 2.39996 + rr.randf() * .5
		var e := Vector3(cos(az) * sqrt(1.0 - y0 * y0), y0, sin(az) * sqrt(1.0 - y0 * y0))
		var b := M + e * R * rr.randf_range(.50, .80)
		var d := (e * .55 + _rs() * .70 + Vector3.UP * .12).normalized()
		var y := _nor(b) * .8 + _rs() * .7
		var s: float = boy * rr.randf_range(.85, 1.15) * [1.0, 1.6, 2.3][lod]
		_kart(b, d, (y - d * y.dot(d)).normalized(), s, s, goz[rr.randi() % 2] if lod == 0 else goz[2], 2 if lod == 0 else 1, .08 if lod == 0 else 0.0, .9, lod > 0)


func _cam(lod: int) -> void:
	M = Vector3(0, 5.6, 0); R = Vector3(2.4, 4.0, 2.4)
	var P := [Vector3(0, -.12, 0), Vector3(0, .25, 0), Vector3(.10, 2.6, .05), Vector3(.04, 5.4, .12), Vector3(.10, 9.0, .06)]
	_boru(P if lod < 2 else [P[0], P[4]], [.27, .20, .165, .12, .02] if lod < 2 else [.2, .03], [8, 5, 3][lod], 0.0, .34)
	var kat := 11
	for k in kat:
		var f := float(k) / (kat - 1)
		var y0 := lerpf(2.7, 8.7, f) + rr.randf_range(-.15, .15)
		var g := P[2].lerp(P[3], clampf((y0 - 2.6) / 2.8, 0, 1)).lerp(P[4], clampf((y0 - 5.4) / 3.6, 0, 1)) as Vector3
		var nd := 5 if k < 8 else 4
		var az0 := rr.randf() * TAU
		for i in nd:
			var az := az0 + TAU * (i + rr.randf_range(-.2, .2)) / nd
			var L := lerpf(2.35, .55, pow(f, 1.15)) * rr.randf_range(.72, 1.08) * (.80 if k == 0 else 1.0)
			var d := Vector3(cos(az), rr.randf_range(.10, .34) + .35 * f, sin(az)).normalized()
			var a := Vector3(g.x, y0, g.z)
			var uc := a + d * L
			if lod == 0:
				_boru([a, a.lerp(uc, .55) - Vector3.UP * .06, uc], [.042 * (1.2 - f), .026 * (1.2 - f), .008], 4, .2, .30)
				for q in 6 if k < 7 else 4:
					var b := a.lerp(uc, rr.randf_range(.35, 1.0))
					var e := (d + _rs() * .62 + Vector3.UP * .22).normalized()
					var y := Vector3.UP * .8 + _rs() * .6
					var s := rr.randf_range(.85, 1.20)
					_kart(b - e * s * .12, e, (y - e * y.dot(e)).normalized(), s, s, 6 + rr.randi() % 2, 2, rr.randf_range(-.02, .12), .7)
			elif lod == 1 or (i % 2 == 0):
				var e := (d + _rs() * .3).normalized()
				var y := Vector3.UP * .7 + _rs() * .5 + d * .3
				var s: float = (1.75 if lod == 1 else 2.5) * (1.0 - .32 * f)
				_kart(a.lerp(uc, .62), e, (y - e * y.dot(e)).normalized(), s, s, 14, 1, 0.0, .5, true)


func _servi(lod: int) -> void:
	M = Vector3(0, 4.6, 0); R = Vector3(.85, 4.8, .85)
	_boru([Vector3(0, -.1, 0), Vector3(0, 1.2, 0), Vector3(0, 6.0, 0)], [.15, .11, .03], [7, 4, 3][lod], 0.0, .32)
	var adet: int = [190, 60, 20][lod]
	for k in adet:
		var f := (k + rr.randf()) / adet
		var yari := R.x * pow(sin(PI * clampf(pow(f, .62) * .95 + .05, 0, 1)), .72)
		var az := rr.randf() * TAU
		var q := yari * sqrt(rr.randf_range(.25, 1.0)) * .72
		var e := Vector3(cos(az), 0, sin(az))
		var s: float = [rr.randf_range(.95, 1.35), 1.9, 2.9][lod]
		var d := (Vector3.UP + e * rr.randf_range(.05, .32) + _rs() * .08).normalized()
		var y := e + _rs() * .35
		_kart(Vector3(e.x * q, .25 + f * 8.0, e.z * q), d, (y - d * y.dot(d)).normalized(), s, s * [.80, .72, .62][lod], 8 + rr.randi() % 2, 1, 0.0, .35)
	for i in v.size(): # dik govdede isik yandan yuvarlanir
		if c[i].b < .5:
			n[i] = Vector3(v[i].x, .22, v[i].z).normalized()
			c[i].r = clampf(.34 + .66 * Vector2(v[i].x, v[i].z).length() / .75, 0, 1)


func _zakkum(lod: int) -> void:
	M = Vector3(0, 1.0, 0); R = Vector3(1.25, 1.45, 1.25)
	var adet: int = [38, 16, 7][lod]
	for k in adet:
		var az := TAU * k * .382 + rr.randf() * .5
		var q := sqrt((k + .5) / adet)
		var e := Vector3(cos(az), 0, sin(az))
		var d := (Vector3.UP * (1.20 - .38 * q) + e * q * .66 + _rs() * .10).normalized()
		var s: float = (1.55 - .35 * q) * rr.randf_range(.88, 1.12) * [1.0, 1.12, 1.25][lod]
		var y := e * .8 + Vector3.UP * .3 + _rs() * .5
		_kart(e * q * .38 - Vector3.UP * .04, d, (y - d * y.dot(d)).normalized(), s, s * .92, 11 if (k % 3 == 0 and lod == 0) else 10, 2 if lod == 0 else 1, .10, .8)


func _cukur() -> void: # kaldirimdaki agac cukuru: beton cerceve ve toprak; yalniz yol agaclarinda gorunur (INSTANCE_CUSTOM.a >= 1)
	var A := .62
	var B := .50
	var y1 := .105
	var y0 := -.05
	var lev := func(a: Vector3, b: Vector3, d: Vector3, e: Vector3, nr: Vector3, ton: float) -> void:
		var i := v.size()
		for p: Vector3 in [a, b, d, e]:
			v.append(p); n.append(nr); c.append(Color(1, 0, .5, ton)); u.append(Vector2(p.x, p.z)); w.append_array([1.0, 0.0, 0.0, 1.0])
		t.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	lev.call(Vector3(-B, .055, -B), Vector3(B, .055, -B), Vector3(B, .055, B), Vector3(-B, .055, B), Vector3.UP, 0.0)
	for k in 4:
		var q := Basis(Vector3.UP, k * PI * .5)
		lev.call(q * Vector3(-A, y1, -A), q * Vector3(A, y1, -A), q * Vector3(B, y1, -B), q * Vector3(-B, y1, -B), Vector3.UP, 1.0)
		lev.call(q * Vector3(A, y1, -A), q * Vector3(-A, y1, -A), q * Vector3(-A, y0, -A), q * Vector3(A, y0, -A), q * Vector3.FORWARD, .8)
		lev.call(q * Vector3(-B, y1, -B), q * Vector3(B, y1, -B), q * Vector3(B, y0, -B), q * Vector3(-B, y0, -B), q * Vector3.BACK, .7)


func _ag(m: Material) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TANGENT] = w; a[Mesh.ARRAY_INDEX] = t
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	me.surface_set_material(0, m)
	return me
