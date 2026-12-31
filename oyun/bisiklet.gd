class_name Bisiklet
extends Node3D
## Bisiklet surusu (guc, yokus, ruzgar, yatis, duvara carpma) ve pedal ceviren surucu.

var dunya: Dunya
var trafik: Trafik
var yaya: Yaya
var yon := 0.0 # 0 kuzey, arti sola
var hiz := 0.0 # m/sn
var don := 0.0
var yatis := 0.0
var egim := 0.0
var _ayak := false
var krank := 0.0
var yol := 0.0 # toplam metre
var kos := 0.0
var sarsinti := 0.0
var kontrol := true
var sanal := Vector2.ZERO # test surusu: x donus, y gaz
var _teker := 0.0
var _yay := 0.0
var _kon := 0.0 # on ve arka tekerin kaldirim yuksekligi
var _kar := 0.0
var _yayh := 0.0
var _zem := 0.0 # govdenin altindaki yerin yuksekligi
var _dayali := 0.0 # duvara dayanali kalan sure: ayakla yerinde donulur
var _onceki := 9.0
var _zaman := 0.0

var govde: Node3D
var on: Node3D
var tek_on: Node3D
var tek_arka: Node3D
var kol: Node3D
var pedallar: Array[Node3D] = []
var far_isik: SpotLight3D

const BB := Vector3(0, .29, .06)
const KR := .17


func _simit(y: Yapi, m: Vector3, R: float, r: float, seg: int, sek: int, renk: Color, bas := 0.0, son := TAU) -> void:
	for i in seg:
		var a0 := lerpf(bas, son, float(i) / seg)
		var a1 := lerpf(bas, son, float(i + 1) / seg)
		for j in sek:
			var b0 := TAU * j / sek
			var b1 := TAU * (j + 1) / sek
			var P := []
			var N := []
			for q: Vector2 in [Vector2(a0, b1), Vector2(a1, b1), Vector2(a1, b0), Vector2(a0, b0)]:
				var d := Vector3(0, cos(q.x), sin(q.x))
				var n := d * cos(q.y) + Vector3.RIGHT * sin(q.y)
				P.append(m + d * R + n * r)
				N.append(n)
			y.levha(P[0], P[1], P[2], P[3], renk, [], N)


func _dugum(y: Yapi, m: Material, ust: Node3D, p := Vector3.ZERO) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = y.ag(m)
	o.position = p
	ust.add_child(o)
	return o


func _teker_yap(m: Material) -> Node3D:
	var o := Node3D.new()
	var y := Yapi.new()
	y.puruz = .92
	_simit(y, Vector3.ZERO, .325, .020, 40, 8, Color(.045, .045, .05))
	y.puruz = .25; y.metal = .85
	_simit(y, Vector3.ZERO, .300, .010, 40, 6, Color(.70, .72, .75))
	y.boru(Vector3(-.045, 0, 0), Vector3(.045, 0, 0), .018, .018, 10, Color(.6, .62, .65))
	for i in 28:
		var a := TAU * i / 28.0
		var s := 1.0 if i % 2 else -1.0
		y.boru(Vector3(s * .035, cos(a + .25 * s) * .018, sin(a + .25 * s) * .018), Vector3(0, cos(a) * .295, sin(a) * .295), .0014, .0014, 3, Color(.8, .82, .85), false)
	_dugum(y, m, o)
	return o


func _ready() -> void:
	var m := Modeller.mat("esya", {"surulur": true})
	govde = Node3D.new()
	add_child(govde)
	var kirm := Color(.86, .10, .08)
	var siy := Color(.07, .07, .08)
	var y := Yapi.new()
	# kadro
	y.puruz = .22; y.metal = .25
	y.boru(BB, Vector3(0, .82, .235), .017, .016, 12, kirm)
	y.boru(Vector3(0, .775, .225), Vector3(0, .885, -.300), .017, .018, 12, kirm)
	y.boru(BB, Vector3(0, .775, -.345), .022, .021, 12, kirm)
	y.boru(Vector3(0, .925, -.292), Vector3(0, .745, -.352), .024, .024, 12, kirm)
	for s: float in [-1.0, 1.0]:
		y.boru(BB + Vector3(s * .025, 0, .02), Vector3(s * .062, .345, .50), .011, .009, 8, kirm)
		y.boru(Vector3(s * .018, .765, .235), Vector3(s * .060, .345, .50), .009, .008, 8, kirm)
	y.boru(BB - Vector3(.04, 0, 0), BB + Vector3(.04, 0, 0), .026, .026, 12, siy)
	# sele
	y.puruz = .7; y.metal = 0
	y.boru(Vector3(0, .80, .230), Vector3(0, .945, .272), .013, .013, 10, Color(.65, .66, .68))
	y.kure(Vector3(0, .965, .335), Vector3(.080, .032, .095), 14, 8, Color(.20, .11, .06))
	y.kure(Vector3(0, .967, .215), Vector3(.036, .026, .135), 12, 8, Color(.20, .11, .06))
	# camurluk, stop, matara, zincir
	y.puruz = .3
	_simit(y, Vector3(0, .345, .50), .365, .016, 22, 6, siy, -1.15, 1.75)
	y.kutu(Vector3(0, .70, .635), Vector3(.05, .035, .02), Color(.85, .05, .04), Basis(Vector3.RIGHT, .4))
	y.boru(Vector3(0, .43, -.055), Vector3(0, .60, -.175), .034, .034, 12, Color(.93, .93, .90))
	y.boru(Vector3(0, .60, -.175), Vector3(0, .63, -.196), .024, .016, 10, kirm)
	y.puruz = .4; y.metal = .8
	for a: float in [-.045, .045]:
		y.boru(Vector3(.052, BB.y + a * 1.9, BB.z), Vector3(.052, .345 + a, .50), .004, .004, 4, Color(.3, .3, .32), false)
	y.boru(Vector3(.048, .345, .50), Vector3(.060, .345, .50), .046, .046, 16, Color(.5, .5, .52))
	_dugum(y, m, govde)
	# on takim: catal, gidon, teker
	on = Node3D.new()
	on.position = Vector3(0, .835, -.322)
	on.rotation.x = -.32
	govde.add_child(on)
	y = Yapi.new()
	y.puruz = .22; y.metal = .25
	var ofs := Vector3(0, .835, -.322)
	var ters := Basis(Vector3.RIGHT, .32)
	var L := func(p: Vector3) -> Vector3: return ters * (p - ofs)
	var tk := Vector3(0, .345, -.545)
	for s: float in [-1.0, 1.0]:
		y.boru(L.call(Vector3(s * .045, .735, -.357)), L.call(tk + Vector3(s * .052, 0, 0)), .013, .009, 8, siy)
	y.boru(L.call(Vector3(-.05, .735, -.357)), L.call(Vector3(.05, .735, -.357)), .015, .015, 8, siy)
	y.boru(L.call(Vector3(0, .93, -.290)), L.call(Vector3(0, .995, -.350)), .017, .015, 10, siy)
	for s: float in [-1.0, 1.0]:
		y.boru(L.call(Vector3(0, .995, -.350)), L.call(Vector3(s * .16, 1.015, -.355)), .013, .012, 8, siy)
		y.boru(L.call(Vector3(s * .16, 1.015, -.355)), L.call(Vector3(s * .30, 1.020, -.325)), .012, .012, 8, siy)
		y.puruz = .8; y.metal = 0
		y.boru(L.call(Vector3(s * .205, 1.018, -.345)), L.call(Vector3(s * .305, 1.021, -.324)), .017, .017, 10, Color(.20, .11, .06))
		y.puruz = .3; y.metal = .7
		y.boru(L.call(Vector3(s * .19, 1.015, -.36)), L.call(Vector3(s * .27, .99, -.40)), .005, .004, 5, Color(.7, .7, .72))
	y.kure(L.call(Vector3(-.12, 1.035, -.355)), Vector3(.024, .020, .024), 10, 6, Color(.80, .82, .85))
	y.puruz = .2; y.metal = .4
	y.boru(L.call(Vector3(0, .955, -.375)), L.call(Vector3(0, .955, -.425)), .024, .030, 14, siy)
	y.boru(L.call(Vector3(0, .955, -.425)), L.call(Vector3(0, .955, -.428)), .027, .027, 14, Color(1, .95, .8, 0))
	y.puruz = .3; y.metal = 0
	_simit(y, L.call(tk), .365, .016, 14, 6, siy, .32 - 1.35, .32 + .35)
	_dugum(y, m, on)
	tek_on = _teker_yap(m)
	tek_on.position = L.call(tk)
	on.add_child(tek_on)
	tek_arka = _teker_yap(m)
	tek_arka.position = Vector3(0, .345, .50)
	govde.add_child(tek_arka)
	far_isik = SpotLight3D.new()
	far_isik.position = L.call(Vector3(0, .955, -.46))
	far_isik.rotation.x = .32 - .16
	far_isik.spot_range = 32; far_isik.spot_angle = 30; far_isik.light_energy = 7; far_isik.light_color = Color(1, .93, .8)
	far_isik.visible = false
	on.add_child(far_isik)
	var dolgu := OmniLight3D.new() # gece surucu ve yakin duvarlar secilsin: farin cevreye sacilan isigi
	dolgu.position = Vector3(0, 1.3, 1.6)
	dolgu.omni_range = 9.0; dolgu.omni_attenuation = 1.3; dolgu.light_energy = .75; dolgu.light_specular = .15; dolgu.light_color = Color(1, .88, .70)
	far_isik.add_child(dolgu)
	# krank ve pedallar
	kol = Node3D.new()
	kol.position = BB
	govde.add_child(kol)
	y = Yapi.new()
	y.puruz = .3; y.metal = .8
	_simit(y, Vector3(.052, 0, 0), .088, .004, 28, 4, Color(.62, .63, .66))
	for i in 5:
		var a := TAU * i / 5.0
		y.boru(Vector3(.052, 0, 0), Vector3(.052, cos(a) * .088, sin(a) * .088), .007, .005, 5, Color(.62, .63, .66), false)
	y.boru(Vector3(.066, 0, 0), Vector3(.074, -KR, 0), .012, .009, 8, Color(.62, .63, .66))
	y.boru(Vector3(-.066, 0, 0), Vector3(-.074, KR, 0), .012, .009, 8, Color(.62, .63, .66))
	_dugum(y, m, kol)
	for s: float in [1.0, -1.0]:
		var p := Node3D.new()
		govde.add_child(p)
		y = Yapi.new()
		y.puruz = .6
		y.kutu(Vector3(s * .045, 0, 0), Vector3(.085, .018, .075), siy)
		_dugum(y, m, p)
		pedallar.append(p)
	# surucu
	isk = Insan.Surucu.new()
	surucu_m = Insan.malzeme({"tek": true, "hareket": isk.doku})
	for i in 2: # yakin ve uzak model
		var o := MeshInstance3D.new()
		o.mesh = Insan.model("surucu", 0 if i == 0 else 2)
		o.material_override = surucu_m
		o.rotation.y = PI
		if i == 0:
			o.visibility_range_end = 13.0
		else:
			o.visibility_range_begin = 13.0
		govde.add_child(o)


var isk: Insan.Surucu
var surucu_m: ShaderMaterial
var _kapali := 0.0
var dondur := false
var _goz := false


## Surucu gozunden bakarken govde yalniz golge olarak kalir
func goz_modu(ac: bool) -> void:
	if ac == _goz:
		return
	_goz = ac
	surucu_m.set_shader_parameter("goz", ac)


func koy(p: Vector2, y: float, kot := INF) -> void: # kot: ust uste binen yollarda hangisine (verilmezse en ustteki)
	yon = y; hiz = 0; don = 0; yatis = 0
	_ayak = true
	_zem = dunya.yukseklik(p.x, p.y, kot)
	position = Vector3(p.x, _zem, p.y)
	_kon = dunya.kaldirim_y(p.x, p.y, position.y); _kar = _kon
	guncelle(0.016)


## Tekerlegin bastigi yer. Burnu duvara dayaninca teker duvarin ustundeki topraga ya da kopru kenarindan bosluga denk gelir: o zaman govdenin yeri gecerli
func _teker_y(q: Vector2, m: float) -> float:
	var h := dunya.yukseklik(q.x, q.y, position.y)
	return h if absf(h - m) < .45 else m


## Govdenin altindaki yer. Iki yol seridinin arasinda kalan kucuk boslukta yandaki yuzey surer
func _govde_y(p: Vector2) -> float:
	var h := dunya.yukseklik(p.x, p.y, position.y)
	if absf(h - _zem) < .5:
		return h
	for k in 8:
		var q := p + Vector2.from_angle(k * PI / 4) * .8
		var g := dunya.yukseklik(q.x, q.y, position.y)
		if absf(g - _zem) < .5:
			return g
	return h


func guncelle(dt: float) -> void:
	if dondur: # sinama: bu durusta kal
		on.basis = Basis(Vector3.RIGHT, -.32) * Basis(Vector3.UP, don * .5)
		kol.rotation.x = krank
		_surucu()
		return
	_zaman += dt
	var gaz := 0.0
	var sag := 0.0
	var fr := false
	if kontrol:
		gaz = Input.get_axis("geri", "ileri")
		sag = Input.get_axis("sag", "sol")
		kos = move_toward(kos, 1.0 if Input.is_action_pressed("hizli") and gaz > 0 else 0.0, dt * 3)
		fr = Input.is_action_pressed("fren")
	if sanal != Vector2.ZERO:
		gaz = sanal.y; sag = sanal.x
	var f := Vector2(-sin(yon), -cos(yon))
	var p := Vector2(position.x, position.z)
	var a := p + f * .53
	var b := p - f * .50
	var hm := _govde_y(p)
	var ha := _teker_y(a, hm)
	var hb := _teker_y(b, hm)
	egim = lerpf(egim, atan2(ha - hb, 1.03), 1.0 - exp(-dt * 14))
	_kon = lerpf(_kon, dunya.kaldirim_y(a.x, a.y, position.y) + dunya.kasis_y(a.x, a.y), 1.0 - exp(-dt * 26)) # teker kaldirima, kasise cikar, iner
	_kar = lerpf(_kar, dunya.kaldirim_y(b.x, b.y, position.y) + dunya.kasis_y(b.x, b.y), 1.0 - exp(-dt * 26))
	# --- kuvvetler (85 kg)
	var iv := -9.81 * sin(egim) * .72 - signf(hiz) * (.09 + .0044 * hiz * hiz)
	if gaz > 0:
		iv += minf(lerpf(340, 900, kos) / (85.0 * maxf(absf(hiz), 1.5)), 2.8) * gaz
	elif gaz < 0:
		if hiz > .3:
			iv -= 5.2 * -gaz
		else:
			iv -= 1.2
	if fr:
		iv -= signf(hiz) * 7.5
	var o := hiz
	hiz += iv * dt
	if (fr or gaz == 0) and absf(hiz) < .35 and absf(egim) < .06 or (fr and signf(o) != signf(hiz)):
		hiz = 0
	_ayak = _ayak and gaz == 0.0 and sanal == Vector2.ZERO
	if _ayak: # yeni inildi: ayagi yerde durur, pedala basilinca yurur (yokusta kaymaz, carpan olursa hemen yine durur)
		hiz = move_toward(o, 0.0, 6.0 * dt)
	hiz = clampf(hiz, -1.4, 19.0)
	# --- direksiyon ve yatis
	don = move_toward(don, sag, dt * lerpf(6.0, 3.6, clampf(hiz / 12.0, 0, 1)) * (1.6 if sag * don <= 0.0 else 1.0))
	var w := don * minf(absf(hiz) / 1.9, minf(5.6 / maxf(absf(hiz), .1), 2.0)) * signf(hiz)
	_dayali -= dt
	if _dayali > 0.0 and absf(hiz) < 1.2 and gaz != 0.0:
		w = don * 1.2
	yon = wrapf(yon + w * dt, -PI, PI)
	yatis = lerpf(yatis, atan(hiz * w / 9.81), 1.0 - exp(-dt * 7))
	f = Vector2(-sin(yon), -cos(yon))
	p += f * hiz * dt * cos(egim)
	yol += absf(hiz) * dt
	# --- duvarlar: on ve arka teker ayri denenir
	for q: float in [.53, -.45]:
		var c := p + f * q
		var r := dunya.it(c, .33, position.y)
		var nr: Vector2 = r[1]
		if nr != Vector2.ZERO:
			_dayali = .35
			p += r[0] - c
			var vur := -f.dot(nr) * signf(hiz) * signf(q)
			if vur > 0:
				if vur > .55 and absf(hiz) > 3.5:
					sarsinti = clampf(absf(hiz) / 9.0, .25, 1.0)
				hiz *= clampf(1.0 - vur * vur * (.85 if vur > .5 else dt * 9.0), 0, 1)
				if vur < .8:
					var teg := Vector2(-nr.y, nr.x)
					if teg.dot(f) < 0:
						teg = -teg
					yon = lerp_angle(yon, atan2(-teg.x, -teg.y), minf(1.0, dt * 5 * vur + .02))
		if trafik and trafik.acik: # giden araclar
			c = p + f * q
			r = trafik.it(c, .33, position.y)
			nr = r[1]
			if nr != Vector2.ZERO:
				p += r[0] - c
				var ah: Vector2 = r[2]
				var vur := maxf(-nr.dot(f * hiz - ah), 0.0) # carpma hizi
				if vur > 1.2:
					sarsinti = clampf(vur / 7.0, sarsinti, 1.0)
				hiz = clampf(hiz + nr.dot(f) * vur * .9, -1.4, 19.0) if absf(nr.dot(f)) > .2 else hiz * .985
		if yaya and yaya.acik: # yayalar: ikisi de sendeler, bisiklet yavaslar
			c = p + f * q
			r = yaya.it(c, .29, position.y)
			nr = r[1]
			if nr != Vector2.ZERO:
				p += (r[0] - c) * .7
				var vur := maxf(-nr.dot(f * hiz - (r[2] as Vector2)), 0.0)
				if vur > 1.5:
					sarsinti = clampf(vur / 9.0, sarsinti, .6)
				hiz = maxf(absf(hiz) - vur * .5, 0.0) * signf(hiz)
	p.x = clampf(p.x, Dunya.SX + 30, Dunya.SX + Dunya.BOY - 30)
	p.y = clampf(p.y, Dunya.SZ + 30, Dunya.SZ + Dunya.BOY - 30)
	if dunya.parca(p.x, p.y) == null and dunya.parca(position.x, position.z) != null: # onu daha yuklenmedi (yavas disk): bekle
		p = Vector2(position.x, position.z)
		hiz = 0.0
	# --- bordur ve tas zemin sarsintisi
	var yu := dunya.yol_uzak(p.x, p.y, position.y)
	var dos := dunya.doseme(p.x, p.y, position.y)
	if signf(yu) != signf(_onceki) and absf(hiz) > 1.0 and dos == 0:
		_yayh += .30 if yu > 0 else -.22
	_onceki = yu
	_yayh += (-_yay * 260.0 - _yayh * 19.0) * dt
	_yay = clampf(_yay + _yayh * dt, -.06, .08)
	var tit := (sin(_zaman * 61.0) + sin(_zaman * 37.0)) * .0016 * clampf(absf(hiz) / 5.0, 0, 1) if dos == 1 else 0.0
	if dos == 2: # toprak yol
		tit = (sin(_zaman * 23.0) + sin(_zaman * 14.3 + 1.0) + sin(_zaman * 51.0) * .4) * .0026 * clampf(absf(hiz) / 6.0, 0, 1)
	sarsinti = move_toward(sarsinti, 0, dt * 2.2)
	hm = _govde_y(p)
	_zem = move_toward(_zem, (_teker_y(p + f * .53, hm) + _teker_y(p - f * .5, hm)) * .5, dt * (4.0 + absf(hiz) * .8)) # basamagi ziplamadan cikar
	position = Vector3(p.x, _zem + (_kon + _kar) * .5 + _yay + tit, p.y)
	rotation = Vector3(egim + atan((_kon - _kar) / 1.03), yon, yatis)
	# --- gorunum
	_teker = wrapf(_teker - hiz * dt / .345, -TAU, TAU)
	tek_on.rotation.x = _teker
	tek_arka.rotation.x = _teker
	if gaz > 0 or hiz < 0:
		krank = wrapf(krank - maxf(absf(hiz) / 4.9 * TAU * signf(hiz) if hiz != 0 else 0.0, -9.0) * dt, -TAU, TAU)
	kol.rotation.x = krank
	on.basis = Basis(Vector3.RIGHT, -.32) * Basis(Vector3.UP, clampf(don * lerpf(.62, .10, clampf(hiz / 9.0, 0, 1)) + yatis * .06, -.7, .7))
	_surucu()


func _surucu() -> void:
	var F := Basis(Vector3.UP, PI) # model one +z bakar
	var tc := Vector3(-1, 1, -1)
	var kal := Vector3(sin(krank) * .012 + sin(krank) * .035 * kos, lerpf(1.050, 1.058, kos), lerpf(.215, .03, kos))
	var pedal: Array[Vector3] = []
	var ayakeg: Array[float] = []
	var tutak: Array[Vector3] = []
	var G := on.basis * Basis(Vector3.RIGHT, .32)
	for k in 2: # once sol
		var i := -1.0 if k == 0 else 1.0
		var pp := BB + Vector3(i * .085, -cos(krank) * KR * i, -sin(krank) * KR * i)
		var pd := pedallar[1 - k]
		var eg := .17 - sin(krank) * .17 * i + .06 * cos(krank) * i
		pd.position = pp
		pd.rotation.x = -eg
		pedal.append((pp + Vector3(i * .037, .012, 0)) * tc)
		ayakeg.append(eg)
		tutak.append((on.transform * (Basis(Vector3.RIGHT, .32) * (Vector3(i * .255, 1.020, -.335) - Vector3(0, .835, -.322)))) * tc)
	var bas := Basis(Vector3.UP, clampf(don * .35, -.5, .5)) * Basis(Vector3.RIGHT, .10 + egim * .5) * Basis(Vector3.BACK, yatis * .65)
	isk.poz(kal * tc, lerpf(.50, .84, kos), sin(krank) * .035 * (1.0 + kos), clampf(don * .10, -.1, .1), bas, pedal, ayakeg, tutak, F * G * F, .16)
	var ka := 1.0 if dunya.yapida(position.x, position.z, position.y) and dunya.kopru.tur == 4 else 0.0
	if ka != _kapali:
		_kapali = ka
		surucu_m.set_shader_parameter("kapali", ka)
