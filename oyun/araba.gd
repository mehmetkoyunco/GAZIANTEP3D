class_name Araba
extends RefCounted
## Arac modelleri. Govde, onden arkaya dizilen kesitlerden kurulur; camlar, farlar, kapi aralari ve plakalar golge/araba.gdshader'da cizilir.
## UV: (kesitteki yer: 0-1 ust yuzey, 1-2 cam yani, 2-3 yan sac, 3-4 alt; cam yaninin boyu)  UV2: (kesitin z'si, teker icin dingil z'si; govdede 0)
## COLOR.r * 16 parca: 0 govde, 1 lastik, 2 jant, 3 siyah plastik, 4 ayna, 5 davlumbaz ici, 6 taksi levhasi, 7 krom, 8 koltuk/ic

const TIP := ["sedan", "hatchback", "hafif ticari", "eski sedan", "SUV", "minibus", "otobus", "kamyonet"]
## z, ust y, ust yari en, govde yari en, bel y, alt y, plandaki kavis
const KESIT := [
	[[-2.10, .26, .62, .76, .25, .23, .10], [-2.19, .34, .70, .80, .33, .22, .14], [-2.22, .50, .74, .82, .49, .22, .16], [-2.215, .66, .76, .83, .64, .22, .17], [-2.17, .84, .755, .84, .78, .22, .16], [-2.12, .98, .745, .845, .90, .22, .13], [-2.06, 1.045, .735, .85, .95, .21, .09], [-1.85, 1.075, .73, .865, .965, .21, .05], [-1.62, 1.095, .715, .875, .965, .20, .04],
	[-1.30, 1.245, .655, .885, .96, .20, .05], [-.95, 1.385, .60, .892, .955, .20, .05], [-.60, 1.455, .575, .895, .95, .20, .04], [-.10, 1.485, .57, .895, .945, .20, .02], [.22, 1.475, .575, .895, .94, .20, .04], [.42, 1.43, .59, .893, .935, .20, .07], [.80, 1.225, .645, .89, .925, .20, .11], [1.18, 1.005, .715, .885, .90, .20, .13], [1.32, .985, .74, .88, .885, .20, .10],
	[1.70, .935, .745, .868, .845, .21, .09], [2.00, .865, .74, .85, .79, .21, .12], [2.13, .80, .735, .835, .74, .21, .17], [2.21, .70, .73, .82, .67, .21, .21], [2.265, .56, .72, .81, .545, .21, .22], [2.28, .42, .71, .80, .41, .21, .21], [2.25, .30, .68, .79, .295, .21, .19], [2.18, .22, .62, .76, .215, .205, .15]],
	[[-1.86, .27, .62, .74, .26, .24, .10], [-1.95, .36, .70, .79, .35, .22, .14], [-1.985, .52, .74, .815, .51, .22, .17], [-1.975, .70, .755, .83, .68, .22, .17], [-1.93, .90, .745, .845, .86, .22, .15], [-1.88, 1.00, .73, .85, .94, .21, .12], [-1.76, 1.17, .69, .858, .955, .21, .09], [-1.58, 1.33, .645, .862, .955, .20, .08], [-1.42, 1.40, .62, .864, .95, .20, .06],
	[-1.05, 1.445, .60, .866, .945, .20, .04], [-.45, 1.465, .59, .867, .94, .20, .02], [.05, 1.455, .59, .867, .93, .20, .03], [.28, 1.415, .60, .866, .925, .20, .06], [.66, 1.215, .65, .863, .915, .20, .10], [1.04, 1.005, .705, .858, .895, .20, .13], [1.18, .98, .72, .853, .88, .20, .10], [1.52, .925, .725, .842, .845, .21, .10], [1.78, .855, .72, .826, .79, .21, .13],
	[1.90, .79, .715, .812, .735, .21, .18], [1.98, .69, .71, .80, .66, .21, .21], [2.03, .55, .70, .79, .535, .21, .22], [2.045, .42, .69, .78, .41, .21, .21], [2.02, .30, .66, .77, .295, .21, .18], [1.95, .22, .60, .74, .215, .205, .14]],
	[[-2.10, .30, .74, .82, .29, .27, .05], [-2.17, .40, .80, .86, .39, .25, .08], [-2.19, .60, .82, .88, .59, .25, .09], [-2.185, .85, .825, .895, .83, .25, .09], [-2.17, 1.10, .815, .90, 1.06, .25, .08], [-2.14, 1.40, .79, .905, 1.09, .25, .07], [-2.09, 1.66, .76, .908, 1.09, .25, .06], [-1.99, 1.78, .735, .91, 1.09, .24, .05], [-1.75, 1.82, .725, .912, 1.09, .24, .03],
	[-.9, 1.85, .72, .914, 1.08, .24, .015], [-.1, 1.845, .72, .914, 1.07, .24, .015], [.42, 1.81, .725, .913, 1.06, .24, .04], [.62, 1.745, .73, .912, 1.055, .24, .07], [.98, 1.45, .75, .908, 1.04, .24, .11], [1.36, 1.125, .775, .90, 1.01, .24, .14], [1.50, 1.09, .785, .895, .99, .24, .11], [1.82, 1.01, .785, .88, .92, .25, .11], [2.02, .91, .775, .865, .83, .25, .15],
	[2.12, .78, .765, .85, .74, .25, .19], [2.18, .62, .755, .84, .60, .25, .21], [2.20, .44, .745, .83, .43, .25, .20], [2.17, .32, .71, .81, .315, .245, .17], [2.10, .25, .65, .78, .245, .24, .13]],
	[[-2.08, .32, .72, .78, .31, .29, .02], [-2.12, .42, .76, .80, .41, .27, .03], [-2.12, .60, .765, .805, .59, .27, .03], [-2.10, .80, .765, .81, .78, .27, .03], [-2.08, .93, .76, .812, .88, .27, .03], [-2.02, .965, .745, .815, .895, .26, .02], [-1.75, .975, .74, .82, .90, .26, .015], [-1.34, .985, .73, .823, .90, .25, .015], [-1.16, 1.12, .69, .825, .90, .25, .02],
	[-.92, 1.31, .635, .825, .90, .25, .025], [-.76, 1.375, .62, .825, .898, .25, .02], [-.30, 1.405, .615, .825, .895, .25, .01], [.05, 1.395, .615, .825, .89, .25, .02], [.18, 1.355, .625, .825, .888, .25, .03], [.46, 1.13, .675, .824, .884, .25, .05], [.70, .955, .725, .822, .875, .25, .06], [.80, .935, .74, .82, .865, .25, .04], [1.45, .905, .745, .815, .845, .26, .02],
	[1.92, .87, .745, .81, .82, .26, .02], [1.99, .82, .74, .806, .78, .27, .02], [2.03, .66, .74, .802, .645, .27, .03], [2.08, .55, .755, .80, .54, .27, .04], [2.09, .43, .755, .80, .42, .27, .04], [2.05, .32, .72, .78, .31, .29, .03]],
	[[-2.02, .36, .68, .80, .35, .33, .09], [-2.10, .46, .75, .85, .45, .31, .13], [-2.13, .62, .78, .875, .61, .31, .15], [-2.12, .80, .79, .89, .78, .31, .15], [-2.08, .99, .78, .90, .94, .31, .13], [-2.03, 1.10, .765, .905, 1.02, .30, .11], [-1.90, 1.31, .715, .91, 1.04, .30, .09], [-1.72, 1.50, .67, .912, 1.04, .29, .07], [-1.54, 1.59, .65, .913, 1.035, .29, .05],
	[-1.0, 1.65, .635, .915, 1.03, .29, .03], [-.35, 1.665, .63, .915, 1.02, .29, .02], [.12, 1.65, .63, .915, 1.015, .29, .03], [.36, 1.60, .64, .914, 1.01, .29, .06], [.74, 1.385, .685, .91, 1.0, .29, .10], [1.12, 1.155, .735, .905, .985, .29, .13], [1.26, 1.125, .755, .90, .97, .29, .10], [1.66, 1.07, .765, .888, .93, .30, .10], [1.92, .985, .76, .872, .87, .30, .14],
	[2.03, .89, .75, .858, .81, .30, .18], [2.11, .76, .74, .845, .73, .30, .21], [2.165, .60, .73, .835, .585, .30, .22], [2.175, .47, .72, .825, .46, .30, .21], [2.14, .37, .68, .81, .365, .30, .18], [2.07, .31, .62, .78, .305, .295, .14]],
	[[-2.62, .36, .82, .90, .35, .33, .04], [-2.70, .48, .89, .95, .47, .31, .06], [-2.715, .75, .91, .97, .74, .31, .07], [-2.71, 1.05, .915, .98, 1.03, .31, .07], [-2.70, 1.35, .91, .985, 1.30, .31, .07], [-2.68, 1.75, .885, .988, 1.32, .31, .06], [-2.64, 2.15, .855, .99, 1.32, .30, .05], [-2.56, 2.34, .83, .99, 1.32, .30, .04], [-2.30, 2.41, .815, .99, 1.32, .30, .02],
	[-1.2, 2.45, .81, .99, 1.31, .30, .01], [.3, 2.44, .81, .99, 1.30, .30, .01], [1.10, 2.38, .815, .99, 1.29, .30, .04], [1.36, 2.26, .82, .988, 1.285, .30, .08], [1.72, 1.86, .84, .985, 1.265, .30, .12], [2.10, 1.43, .86, .975, 1.23, .30, .15], [2.24, 1.36, .865, .97, 1.20, .30, .13], [2.52, 1.22, .86, .955, 1.10, .31, .14], [2.68, 1.05, .845, .94, .97, .31, .18],
	[2.76, .84, .83, .925, .81, .31, .21], [2.80, .62, .815, .91, .61, .31, .22], [2.80, .46, .80, .90, .45, .31, .21], [2.75, .35, .75, .87, .345, .305, .17]],
	[[-5.90, .42, 1.10, 1.17, .41, .39, .05], [-5.98, .56, 1.16, 1.21, .55, .36, .07], [-6.00, .95, 1.18, 1.235, .94, .35, .08], [-6.00, 1.35, 1.185, 1.245, 1.10, .35, .08], [-5.99, 1.90, 1.18, 1.25, 1.12, .35, .08], [-5.96, 2.55, 1.15, 1.25, 1.12, .34, .07], [-5.90, 2.92, 1.12, 1.25, 1.12, .34, .05], [-5.70, 3.05, 1.09, 1.25, 1.12, .34, .03],
	[-3.0, 3.09, 1.08, 1.25, 1.12, .34, .0], [.0, 3.09, 1.08, 1.25, 1.12, .34, .0], [3.6, 3.09, 1.08, 1.25, 1.12, .34, .0], [5.55, 3.05, 1.09, 1.25, 1.12, .34, .04], [5.78, 2.92, 1.12, 1.25, 1.12, .34, .09], [5.88, 2.60, 1.15, 1.25, 1.12, .34, .14], [5.95, 2.00, 1.17, 1.245, 1.12, .34, .17], [6.00, 1.35, 1.18, 1.24, 1.10, .34, .18],
	[6.02, .95, 1.175, 1.235, .93, .34, .18], [6.00, .58, 1.15, 1.22, .57, .34, .16], [5.93, .40, 1.08, 1.18, .39, .35, .12]],
	[[-2.55, .60, .60, .66, .59, .56, .02], [-2.60, .68, .62, .68, .67, .54, .02], [-2.60, .74, .62, .68, .73, .54, .02], [-2.55, .78, .60, .68, .75, .54, .01], [-.4, .79, .60, .68, .76, .54, .0], [.30, .80, .62, .70, .78, .50, .01], [.36, 1.20, .74, .86, 1.10, .40, .02], [.42, 1.75, .76, .92, 1.17, .36, .02], [.50, 1.98, .755, .93, 1.18, .34, .02], [.75, 2.07, .75, .935, 1.18, .33, .02],
	[1.25, 2.08, .75, .935, 1.17, .33, .03], [1.50, 2.02, .755, .935, 1.165, .33, .06], [1.80, 1.70, .78, .932, 1.15, .33, .10], [2.10, 1.32, .81, .925, 1.12, .33, .13], [2.28, 1.20, .82, .915, 1.06, .33, .14], [2.42, 1.00, .815, .90, .94, .33, .17], [2.49, .78, .80, .885, .76, .33, .19], [2.50, .55, .785, .875, .54, .33, .18], [2.45, .40, .74, .85, .395, .33, .15]],
]
## golgelendirici degerleri: [cam y0, y1 on; y0, y1 arka], [on dingil z, arka dingil z, teker r, davlumbaz r], [on kapi onu, B diregi, arka kapi arkasi, yan camin arka siniri],
## far [w0, w1, orta y, yari boy], stop [w0, w1, orta y, yari boy], izgara [yari en, y0, y1, tarz], [plaka y on, arka, on koseye z, arka koseye z], alt izgara [yari en, y0, y1, siyah tampon], [on z, arka z, yari en, boy]
const DEGER := [
	[[1.015, 1.435, 1.105, 1.41], [1.40, -1.24, .315, .372], [.99, .02, -.92, -1.36], [.40, 1.12, .715, .062], [.36, 1.02, .865, .075], [.44, .59, .665, 0], [.475, .60, 2.06, -2.02], [.60, .27, .40, 0], [2.28, -2.22, .895, 1.485]],
	[[1.015, 1.425, 1.03, 1.375], [1.27, -1.30, .305, .362], [.86, -.10, -.98, -1.42], [.40, 1.10, .700, .070], [.44, .98, .895, .105], [.40, .575, .650, 1], [.46, .42, 1.84, -1.80], [.62, .27, .41, 0], [2.045, -1.985, .867, 1.465]],
	[[1.135, 1.755, 1.13, 1.62], [1.37, -1.38, .315, .375], [1.16, .10, -.92, -1.98], [.44, 1.12, .815, .085], [.70, .98, 1.02, .20], [.46, .66, .78, 1], [.50, .74, 2.00, -2.10], [.62, .30, .46, 1], [2.20, -2.19, .914, 1.85]],
	[[.965, 1.36, .995, 1.335], [1.26, -1.16, .290, .335], [.62, -.24, -1.02, -1.02], [.44, .76, .74, .062], [.44, .78, .80, .072], [.43, .675, .805, 2], [.44, .66, 2.02, -2.09], [.0, .3, .3, 1], [2.09, -2.12, .825, 1.405]],
	[[1.165, 1.605, 1.13, 1.55], [1.34, -1.33, .345, .405], [.92, -.06, -.98, -1.58], [.42, 1.08, .80, .070], [.46, 1.00, .985, .095], [.42, .66, .80, 1], [.53, .72, 1.96, -1.94], [.62, .36, .50, 1], [2.175, -2.13, .915, 1.665]],
	[[1.44, 2.28, 1.42, 2.10], [1.86, -1.48, .345, .410], [1.86, .92, -.40, -2.55], [.48, 1.16, .98, .10], [.80, 1.02, .98, .24], [.50, .78, .94, 1], [.56, .62, 2.58, -2.66], [.66, .37, .54, 1], [2.80, -2.715, .99, 2.45]],
	[[1.18, 2.62, 1.55, 2.55], [3.45, -2.55, .480, .560], [4.75, 3.95, -.3, -5.85], [.66, 1.24, .78, .105], [.92, 1.28, 1.15, .28], [.40, .62, .70, 3], [.55, .72, 5.84, -5.92], [.80, .36, .47, 0], [6.02, -6.0, 1.25, 3.09]],
	[[1.30, 2.00, 1.28, 1.85], [1.72, -1.52, .340, .400], [1.82, .62, .58, .56], [.50, 1.06, .90, .085], [.44, .66, .66, .05], [.46, .72, .86, 1], [.52, .70, 2.32, -2.60], [.62, .38, .50, 1], [2.50, -2.60, .935, 2.08]],
]


static func malzeme(tip: int, a := -1.0, b := 1e9, ayri := false) -> ShaderMaterial:
	var m := Modeller.mat("araba", {"gurultu": Modeller.doku("gurultu"), "plaka": Modeller.doku("plaka"), "menzil": Vector2(a, b), "tip": tip})
	var k := PackedVector4Array()
	for q: Array in DEGER[tip]:
		k.append(Vector4(q[0], q[1], q[2], q[3]))
	m.set_shader_parameter("AR", k)
	if ayri:
		m.set_shader_parameter("golge_ayri", true)
	return m


## Bir kesitin sag yarisi: [konum, kesitteki yer]; ek: ust kenar cizgisinin yatikligi 0..1
static func _yarim(s: Array, yat: float, lod: int) -> Array:
	var z: float = s[0]
	var T: float = s[1]
	var E: float = s[2]
	var W: float = s[3]
	var S: float = minf(s[4], T - .004)
	var A: float = minf(s[5], S - .004)
	var kv: float = s[6] * signf(z)
	var cr := .05 * yat
	var o := []
	for u: float in ([0.0, .22, .45, .66, .82, .93, 1.0] if lod == 0 else [0.0, .5, .86, 1.0]):
		o.append([Vector3(E * u, T - cr * u * u - .012 * pow(u, 12.0), z - kv * pow(u, 2.3)), u])
	var y1 := T - cr - .012
	var h := maxf(y1 - S, .002)
	var wb := W - .030
	for u: float in ([.05, .14, .40, .70, .94] if lod == 0 else [.12, .94]):
		var x := lerpf(E, wb, u) + sin(u * PI) * minf(h, .5) * .055 + (.016 * smoothstep(0.0, .14, u) * (1.0 - u))
		o.append([Vector3(x, lerpf(y1, S, u), z - kv), 1.0 + u])
	for q: Array in ([[.0, .022, 2.0], [.06, .006, 2.05], [.17, .0, 2.15], [.40, -.002, 2.40], [.66, .002, 2.66], [.84, .018, 2.84], [.95, .045, 2.95], [1.0, .085, 3.0]] if lod == 0 else [[.03, .012, 2.03], [.35, -.002, 2.35], [.84, .018, 2.84], [1.0, .085, 3.0]]):
		o.append([Vector3(W - q[1], lerpf(S, A, q[0]), z - kv), q[2]])
	o.append([Vector3(0, A, z - kv), 4.0])
	return o


static func model(tip: int, m: Material, lod := 0) -> Mesh:
	var y := Yapi.new()
	var K: Array = KESIT[tip]
	var D: Array = DEGER[tip]
	var u2 := PackedVector2Array()
	var renk := func(p: int) -> Color: return Color(p / 16.0, 0, 0, 1)
	# --- kesitleri sikilastir
	var L := []
	if lod == 0:
		for i in K.size() - 1:
			var a: Array = K[maxi(i - 1, 0)]
			var b: Array = K[i]
			var c: Array = K[i + 1]
			var d: Array = K[mini(i + 2, K.size() - 1)]
			var n := 2 if absf(c[0] - b[0]) < 1.6 else 3
			for t in n:
				var f := float(t) / n
				var s := []
				for q in 7:
					s.append(clampf(cubic_interpolate(b[q], c[q], a[q], d[q], f), minf(b[q], c[q]), maxf(b[q], c[q])) if q > 1 else cubic_interpolate(b[q], c[q], a[q], d[q], f))
				L.append(s)
		L.append(K[-1])
	else:
		for i in K.size():
			if i == 0 or i == K.size() - 1 or i % 2 == 0 or (i > 5 and i < K.size() - 7 and i % 2 == 1 and tip != 6):
				L.append(K[i])
	var P := []
	for i in L.size():
		var a: Array = L[maxi(i - 1, 0)]
		var b: Array = L[mini(i + 1, L.size() - 1)]
		var dz := absf(b[0] - a[0])
		P.append(_yarim(L[i], smoothstep(.35, .95, dz / (dz + absf(b[1] - a[1]) + 1e-4)), lod))
	var ni := P.size()
	var nj: int = P[0].size()
	for yan: float in [1.0, -1.0]:
		var bas := y.v.size()
		for i in ni:
			for j in nj:
				var p: Vector3 = P[i][j][0]
				var di: Vector3 = P[mini(i + 1, ni - 1)][j][0] - P[maxi(i - 1, 0)][j][0]
				var j0 := maxi(j - 1, 0)
				var j1 := mini(j + 1, nj - 1)
				if j == nj - 1: # alt duz
					j0 = j - 1
				var dj: Vector3 = P[i][j1][0] - P[i][j0][0]
				if j == 0:
					dj = Vector3(1, 0, 0)
				var nr := di.cross(dj).normalized()
				if nr == Vector3.ZERO:
					nr = Vector3.UP
				y.v.append(Vector3(p.x * yan, p.y, p.z))
				y.n.append(Vector3(nr.x * yan, nr.y, nr.z))
				y.c.append(renk.call(0))
				y.u.append(Vector2(P[i][j][1], maxf(P[i][6 if lod == 0 else 3][0].y - minf(L[i][4], L[i][1] - .004), .002)))
				u2.append(Vector2(L[i][0], 0))
		for i in ni - 1:
			for j in nj - 1:
				var a := bas + i * nj + j
				var b := a + nj
				if yan > 0:
					y.t.append_array([a, a + 1, b + 1, a, b + 1, b])
				else:
					y.t.append_array([a, b + 1, a + 1, a, b, b + 1])
	# normallerin disari baktigindan emin ol
	for i in y.v.size():
		var g := y.v[i] - Vector3(0, .75, clampf(y.v[i].z, L[0][0] + .8, L[-1][0] - .8))
		if y.n[i].dot(g) < 0:
			y.n[i] = -y.n[i]
	var ekle := func(z := 0.0, yy := 0.0) -> void:
		while u2.size() < y.v.size():
			u2.append(Vector2(z, yy))
	# --- tekerler ve davlumbaz ici
	var r: float = D[1][2]
	var ar: float = D[1][3]
	var W: float = D[8][2]
	var sg := 26 if lod == 0 else 10
	var tw := .108 if tip < 5 else (.13 if tip == 5 or tip == 7 else .16)
	for z: float in [D[1][0], D[1][1]]:
		for s: float in [1.0, -1.0]:
			var ba := Basis(Vector3(0, 0, -s), Vector3(s, 0, 0), Vector3(0, 1, 0)) if false else Basis(Vector3(0, 1, 0), Vector3(s, 0, 0), Vector3(0, 0, -s))
			var x0 := s * (W - tw - .022)
			var o := Vector3(x0, r, z)
			var i0 := y.v.size()
			var pr := [Vector2(r * .60, -tw), Vector2(r * .86, -tw), Vector2(r * .975, -tw * .80), Vector2(r, -tw * .5), Vector2(r, tw * .5), Vector2(r * .975, tw * .80), Vector2(r * .90, tw * 1.0), Vector2(r * .76, tw * 1.04), Vector2(r * .665, tw * .95)] if lod == 0 else [Vector2(r, -tw), Vector2(r, tw * .8), Vector2(r * .66, tw)]
			y.dondur(pr, sg, renk.call(1), o, Vector3.ONE, ba)
			var i1 := y.v.size()
			for i in range(i0, i1):
				var q := y.v[i] - o
				y.u[i] = Vector2(q.z / r, q.y / r)
			# jant yuzu: ortasi hafif iceride
			pr = [Vector2(r * .675, tw * .96), Vector2(r * .64, tw * .74), Vector2(r * .50, tw * .60), Vector2(r * .22, tw * .66), Vector2(r * .10, tw * .74), Vector2(.0001, tw * .75)] if lod == 0 else [Vector2(r * .67, tw), Vector2(.0001, tw * .8)]
			y.dondur(pr, sg, renk.call(2), o, Vector3.ONE, ba)
			for i in range(i1, y.v.size()):
				var q := y.v[i] - o
				y.u[i] = Vector2(q.z / r, q.y / r)
			ekle.call(z, 1.0)
			# davlumbazin ici: karanlik kovan ve arka duvari
			var x1 := s * (W - .30 if tip < 6 or tip == 7 else W - .45)
			var x2 := s * (W - .012)
			var ks := 12 if lod == 0 else 7
			for k in ks:
				var a0 := PI * (1.12 * k / ks - .06)
				var a1 := PI * (1.12 * (k + 1) / ks - .06)
				var p0 := Vector3(0, r + sin(a0) * (ar + .012), z + cos(a0) * (ar + .012))
				var p1 := Vector3(0, r + sin(a1) * (ar + .012), z + cos(a1) * (ar + .012))
				var q := [Vector3(x1, p0.y, p0.z), Vector3(x1, p1.y, p1.z), Vector3(x2, p1.y, p1.z), Vector3(x2, p0.y, p0.z)]
				if s < 0:
					q.reverse()
				y.levha(q[0], q[1], q[2], q[3], renk.call(5))
				var c := Vector3(x1, r - .1, z)
				var e := [c, Vector3(x1, p0.y, p0.z), Vector3(x1, p1.y, p1.z), c]
				if s > 0:
					e.reverse()
				y.levha(e[0], e[1], e[2], e[3], renk.call(5))
			ekle.call()
	# --- aynalar
	var zb := 0.0
	var sb := 0.0
	for s: Array in K: # on camin dibi
		if s[0] > 0 and s[1] > D[0][0] + .02:
			zb = s[0]
			sb = s[4]
	if tip == 6:
		for s: float in [1.0, -1.0]:
			y.kure(Vector3(s * 1.30, 2.12, 6.12), Vector3(.10, .24, .09), 10 if lod == 0 else 6, 6 if lod == 0 else 4, renk.call(3))
			y.boru(Vector3(s * 1.12, 2.70, 5.86), Vector3(s * 1.28, 2.38, 6.14), .022, .022, 6, renk.call(3))
	else:
		for s: float in [1.0, -1.0]:
			var bo := 1.0 if tip < 5 else 1.55
			var mz := zb - (.30 if tip < 5 else .12)
			var o := Vector3(s * (W + .085 if tip != 3 else W + .06), sb + .075 * bo + (.05 if tip >= 5 else 0.0), mz)
			y.kure(o, Vector3(.105, .068 * bo, .062) if tip != 3 else Vector3(.075, .05, .04), 14 if lod == 0 else 6, 8 if lod == 0 else 4, renk.call(4 if tip != 3 else 3))
			y.boru(Vector3(s * (W - .06), sb + .015, mz + .01), o - Vector3(s * .05, .03, 0), .022, .018, 6, renk.call(3), false)
	ekle.call()
	# --- kapi kollari, cita, silecek, cati anteni, bagaj cubuklari
	if lod == 0 and tip != 6:
		for s: float in [1.0, -1.0]:
			for z: float in ([D[2][1] + .13, D[2][2] + .13] if tip < 5 else [D[2][1] + .13]):
				if tip == 7 and z < .5:
					continue
				var by := 0.0
				var bw := 0.0
				for s2: Array in K:
					if s2[0] < z:
						by = s2[4]
						bw = s2[3]
				y.kutu(Vector3(s * (bw + .012), by - .125, z), Vector3(.022, .026, .17), renk.call(3 if tip == 3 else 4))
		if tip == 4 or tip == 2:
			for s: float in [1.0, -1.0]:
				var ty: float = D[8][3]
				y.boru(Vector3(s * .60, ty - .005, -1.45), Vector3(s * .60, ty + .02, -1.30), .013, .013, 6, renk.call(3), false)
				y.boru(Vector3(s * .60, ty + .02, -1.30), Vector3(s * .60, ty + .02, .02), .013, .013, 6, renk.call(3), false)
				y.boru(Vector3(s * .60, ty + .02, .02), Vector3(s * .60, ty - .02, .16), .013, .013, 6, renk.call(3), false)
		if tip == 0 or tip == 1:
			y.boru(Vector3(0, D[8][3] - .012, -.72 if tip == 0 else -1.05), Vector3(0, D[8][3] + .13, -.90 if tip == 0 else -1.24), .008, .004, 5, renk.call(3), false)
		ekle.call()
	if tip == 0 or tip == 3: # taksi levhasi: yalniz taksilerde gorunur
		var ty: float = D[8][3]
		y.kutu(Vector3(0, ty + .075, -.10), Vector3(.50, .15, .13), renk.call(6))
		for i in range(y.v.size() - 24, y.v.size()):
			var q := y.v[i] - Vector3(0, ty + .075, -.10)
			y.u[i] = Vector2(q.x * signf(y.n[i].z + .001) / .50 + .5, .5 - q.y / .15)
		ekle.call()
	if tip == 7: # kasa
		var gv := func(m_: Vector3, b: Vector3) -> void: y.kutu(m_, b, renk.call(4))
		gv.call(Vector3(0, .87, -1.13), Vector3(1.92, .07, 2.92))
		for s: float in [1.0, -1.0]:
			gv.call(Vector3(s * .945, 1.10, -1.13), Vector3(.035, .40, 2.92))
		gv.call(Vector3(0, 1.10, -2.575), Vector3(1.92, .40, .035))
		gv.call(Vector3(0, 1.35, .32), Vector3(1.92, .95, .05))
		ekle.call()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = y.v
	a[Mesh.ARRAY_NORMAL] = y.n
	a[Mesh.ARRAY_COLOR] = y.c
	a[Mesh.ARRAY_TEX_UV] = y.u
	a[Mesh.ARRAY_TEX_UV2] = u2
	a[Mesh.ARRAY_INDEX] = y.t
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	me.surface_set_material(0, m)
	return me


## Uzaktaki aracin yalniz golgesini dusuren sade kabuk (100 ucgen kadar; gorunen model 1100)
static func kaba(tip: int, m: Material) -> Mesh:
	var y := Yapi.new()
	var K: Array = KESIT[tip]
	var sec := {0: true, K.size() - 1: true}
	var yig := [[0, K.size() - 1]]
	while not yig.is_empty(): # tavan cizgisi 7 cm'den cok sapmayacak kadar kesit
		var ar: Array = yig.pop_back()
		var a := Vector2(K[ar[0]][0], K[ar[0]][1])
		var b := Vector2(K[ar[1]][0], K[ar[1]][1])
		var enk := .07
		var no := -1
		for i in range(int(ar[0]) + 1, int(ar[1])):
			var p := Vector2(K[i][0], K[i][1])
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
			if d > enk:
				enk = d
				no = i
		if no > 0:
			sec[no] = true
			yig.append([ar[0], no])
			yig.append([no, ar[1]])
	var ix := sec.keys()
	ix.sort()
	var P := []
	for i: int in ix:
		var k: Array = K[i]
		var g: float = float(k[3]) * .97
		var t: float = float(k[2]) * .97
		var u: float = float(k[1]) - .02
		var be := minf(k[4], u - .01)
		P.append([Vector3(-g, k[5], k[0]), Vector3(-g, be, k[0]), Vector3(-t, u, k[0]), Vector3(t, u, k[0]), Vector3(g, be, k[0]), Vector3(g, k[5], k[0])])
	var r := Color(0, 0, 0, 1)
	for i in P.size() - 1:
		var A: Array = P[i]
		var B: Array = P[i + 1]
		for j in 5:
			y.levha(A[j], A[j + 1], B[j + 1], B[j], r)
	var a0: Array = P[0]
	var a1: Array = P[-1]
	y.levha(a0[4], a0[1], a0[0], a0[5], r)
	y.levha(a0[3], a0[2], a0[1], a0[4], r)
	y.levha(a1[1], a1[4], a1[5], a1[0], r)
	y.levha(a1[2], a1[3], a1[4], a1[1], r)
	var d := []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = y.v
	d[Mesh.ARRAY_NORMAL] = y.n
	d[Mesh.ARRAY_COLOR] = y.c
	d[Mesh.ARRAY_TEX_UV] = y.u
	var u2 := PackedVector2Array()
	u2.resize(y.v.size())
	d[Mesh.ARRAY_TEX_UV2] = u2 # gorunen modelle ayni kose duzeni: ayri cizim hatti derlenmez
	d[Mesh.ARRAY_INDEX] = y.t
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
	me.surface_set_material(0, m)
	return me


## Aracin altindaki temas golgesi
static func golge(tip: int, m: Material) -> Mesh:
	var y := Yapi.new()
	var D: Array = DEGER[tip][8]
	var w: float = D[2] + .28
	var a: float = D[0] + .28
	var b: float = D[1] - .28
	y.levha(Vector3(-w, .025, b), Vector3(w, .025, b), Vector3(w, .025, a), Vector3(-w, .025, a), Color(w / 8.0, (a - b) / 16.0, 0, 1), [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	return y.ag(m)


## Gece farlarin yola, stoplarin arkaya dusen isigi: aracin onunde ve arkasinda yere yatan levhalar. UV: enine -1..1, boyuna 0..1; COLOR.r: 1 on, 0 arka
static func huzme(tip: int, m: Material) -> Mesh:
	var y := Yapi.new()
	var a: float = KESIT[tip][-1][0]
	var b: float = KESIT[tip][0][0]
	var uv := [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 1)]
	y.levha(Vector3(-4.6, .03, a - .3), Vector3(4.6, .03, a - .3), Vector3(4.6, .03, a + 19.0), Vector3(-4.6, .03, a + 19.0), Color(1, 0, 0, 1), uv)
	y.levha(Vector3(1.9, .03, b + .3), Vector3(-1.9, .03, b + .3), Vector3(-1.9, .03, b - 3.6), Vector3(1.9, .03, b - 3.6), Color(0, 0, 0, 1), uv)
	return y.ag(m)
