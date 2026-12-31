class_name Yapi
extends RefCounted
## Kodla 3B model kurma yardimcisi: kutu, boru, dondurme yuzeyi, levha.
## UV = (puruzluluk, metallik).  Renk alfa: 1 sabit renk, 0.5 ornek rengiyle carpilir, 0 gece isigi.

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var u := PackedVector2Array()
var t := PackedInt32Array()
var puruz := 0.8
var metal := 0.0


func levha(a: Vector3, b: Vector3, d: Vector3, e: Vector3, r: Color, uv := [], nn := []) -> void:
	# a-b-d-e: onden bakinca saat yonunde
	var i := v.size()
	var nr := (d - a).cross(b - a).normalized()
	if nr == Vector3.ZERO:
		nr = (e - a).cross(d - a).normalized()
	v.append_array([a, b, d, e])
	if nn.is_empty():
		n.append_array([nr, nr, nr, nr])
	else:
		n.append_array(nn)
	c.append_array([r, r, r, r])
	if uv.is_empty():
		var q := Vector2(puruz, metal)
		u.append_array([q, q, q, q])
	else:
		u.append_array(uv)
	t.append_array([i, i + 1, i + 2, i, i + 2, i + 3])


func kutu(m: Vector3, b: Vector3, r: Color, ba := Basis.IDENTITY) -> void:
	var h := b * 0.5
	for f: Array in [[Vector3.BACK, Vector3.UP], [Vector3.FORWARD, Vector3.UP], [Vector3.RIGHT, Vector3.UP], [Vector3.LEFT, Vector3.UP], [Vector3.UP, Vector3.FORWARD], [Vector3.DOWN, Vector3.BACK]]:
		var N: Vector3 = f[0]
		var U: Vector3 = f[1]
		var R := U.cross(N)
		var o := N * h
		levha(m + ba * (o + (U - R) * h), m + ba * (o + (U + R) * h), m + ba * (o + (R - U) * h), m + ba * (o - (U + R) * h), r)


func boru(a: Vector3, b: Vector3, r0: float, r1: float, seg: int, r: Color, kapak := true) -> void:
	var ek := (b - a).normalized()
	var X := ek.cross(Vector3.UP if absf(ek.y) < 0.95 else Vector3.RIGHT).normalized()
	var Y := ek.cross(X)
	var i := v.size()
	var eg := (r0 - r1) / maxf((b - a).length(), 0.0001)
	for k in seg + 1:
		var q := TAU * k / seg
		var d := X * cos(q) + Y * sin(q)
		var nr := (d + ek * eg).normalized()
		v.append_array([a + d * r0, b + d * r1])
		n.append_array([nr, nr])
		c.append_array([r, r])
		u.append_array([Vector2(puruz, metal), Vector2(puruz, metal)])
	for k in seg:
		var j := i + k * 2
		t.append_array([j + 1, j + 3, j + 2, j + 1, j + 2, j])
	if kapak:
		for y in 2:
			var m := b if y else a
			var rr := r1 if y else r0
			if rr < 0.002:
				continue
			var nr := ek if y else -ek
			var o := v.size()
			v.append(m); n.append(nr); c.append(r); u.append(Vector2(puruz, metal))
			for k in seg + 1:
				var q := TAU * k / seg
				v.append(m + (X * cos(q) + Y * sin(q)) * rr); n.append(nr); c.append(r); u.append(Vector2(puruz, metal))
			for k in seg:
				t.append_array([o, o + k + 2, o + k + 1] if y else [o, o + k + 1, o + k + 2])


func dondur(pr: Array, seg: int, r: Color, m := Vector3.ZERO, olc := Vector3.ONE, ba := Basis.IDENTITY, yumusak := true) -> void:
	# pr: Vector2(yaricap, yukseklik), asagidan yukari
	var nn: Array[Vector2] = []
	for k in pr.size():
		var a: Vector2 = pr[maxi(k - 1, 0)]
		var b: Vector2 = pr[mini(k + 1, pr.size() - 1)]
		nn.append(Vector2(b.y - a.y, a.x - b.x).normalized())
	for k in pr.size() - 1:
		var a: Vector2 = pr[k]
		var b: Vector2 = pr[k + 1]
		var na := nn[k]
		var nb := nn[k + 1]
		if not yumusak:
			na = Vector2(b.y - a.y, a.x - b.x).normalized()
			nb = na
		var i := v.size()
		for s in seg + 1:
			var q := -TAU * s / seg
			var d := Vector3(cos(q), 0, sin(q))
			v.append_array([m + ba * ((d * a.x + Vector3.UP * a.y) * olc), m + ba * ((d * b.x + Vector3.UP * b.y) * olc)])
			n.append_array([(ba * ((d * na.x + Vector3.UP * na.y) / olc)).normalized(), (ba * ((d * nb.x + Vector3.UP * nb.y) / olc)).normalized()])
			c.append_array([r, r])
			u.append_array([Vector2(puruz, metal), Vector2(puruz, metal)])
		for s in seg:
			var j := i + s * 2
			t.append_array([j + 1, j + 3, j + 2, j + 1, j + 2, j])


func kure(m: Vector3, r: Vector3, seg: int, hal: int, renk: Color, ba := Basis.IDENTITY, alt := -90.0, ust := 90.0) -> void:
	var p := []
	for k in hal + 1:
		var q := deg_to_rad(lerpf(alt, ust, float(k) / hal))
		p.append(Vector2(cos(q), sin(q)))
	dondur(p, seg, renk, m, r, ba)


## P[i][j] izgarasindan yumusak golgeli yuzey. renk(i, j) her dortgenin [renk, puruz, metal] degeri
func yuzey(P: Array, renk: Callable) -> void:
	var ni := P.size()
	var nj: int = P[0].size()
	var N := []
	for i in ni:
		var or_ := Vector3.ZERO
		for q: Vector3 in P[i]:
			or_ += q / nj
		var s := []
		for j in nj:
			var a: Vector3 = P[mini(i + 1, ni - 1)][j] - P[maxi(i - 1, 0)][j]
			var b: Vector3 = P[i][mini(j + 1, nj - 1)] - P[i][maxi(j - 1, 0)]
			var w := a.cross(b).normalized()
			s.append(-w if w.dot(P[i][j] - or_) < 0 else w)
		N.append(s)
	for i in ni - 1:
		for j in nj - 1:
			var r: Array = renk.call(i, j)
			if r.is_empty():
				continue
			var q := [P[i][j], P[i][j + 1], P[i + 1][j + 1], P[i + 1][j]]
			var w := [N[i][j], N[i][j + 1], N[i + 1][j + 1], N[i + 1][j]]
			var u2 := Vector2(r[1], r[2])
			if (q[2] - q[0]).cross(q[1] - q[3]).dot(w[0] + w[1] + w[2] + w[3]) < 0:
				q.reverse()
				w.reverse()
			levha(q[0], q[1], q[2], q[3], r[0], [u2, u2, u2, u2], w)


func ag(mat: Material = null, me: ArrayMesh = null) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = t
	if me == null:
		me = ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	if mat:
		me.surface_set_material(me.get_surface_count() - 1, mat)
	return me
