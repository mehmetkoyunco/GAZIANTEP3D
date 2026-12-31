class_name Kamera
extends Camera3D
## Uc bakis: arkadan takip, surucu gozu, kus bakisi (serbest ucus).

enum { TAKIP, GOZ, KUS }
var kip := TAKIP
var dunya: Dunya
var bis: Bisiklet
var mesafe := 4.3
var sapma := Vector2.ZERO # fareyle bakma: x yatay, y dikey
var bosta := 0.0
var ky := 0.0 # kus bakisi yon ve egim
var ke := -0.7
var gec := 1.0 # gecis 0..1
var g_bas := Transform3D.IDENTITY
var _yon := 0.0
var _tepe := 2.0
var hareket := true
var foto_fov := 0.0 # denemede gercek fotografin mercegi

signal inildi(p: Vector2, y: float)


func kip_degis(k: int) -> void:
	g_bas = global_transform
	gec = 0.0
	if k == KUS:
		ky = bis.yon
		ke = -0.62
		var ge := Vector3(sin(ky), 0, cos(ky))
		_hedef = bis.position + ge * 95.0 + Vector3.UP * 105.0
	kip = k
	sapma = Vector2.ZERO


var _hedef := Vector3.ZERO


func fare(d: Vector2) -> void:
	if kip == KUS:
		ky = wrapf(ky - d.x * .0021, -PI, PI)
		ke = clampf(ke - d.y * .0021, -1.5, .5)
	else:
		sapma.x = wrapf(sapma.x - d.x * .0026, -PI, PI)
		sapma.y = clampf(sapma.y - d.y * .0022, -.55, .62)
		bosta = 0


func kus_nisan() -> Vector3:
	return dunya.isin(global_position, -global_basis.z)


func guncelle(dt: float) -> void:
	bosta += dt
	var h := Transform3D.IDENTITY
	if kip != TAKIP:
		bis.govde.visible = true
	bis.goz_modu(kip == GOZ)
	if kip == KUS:
		var yk := maxf(_hedef.y - dunya.yukseklik(_hedef.x, _hedef.z), 1.0)
		if hareket and gec > .6:
			var v := Vector3(Input.get_axis("sol", "sag"), 0, Input.get_axis("ileri", "geri"))
			var b := Basis(Vector3.UP, ky)
			var hz := clampf(yk * .75, 14.0, 900.0) * (3.0 if Input.is_action_pressed("hizli") else 1.0)
			_hiz3 = _hiz3.lerp((b * v + Vector3.UP * Input.get_axis("alcal", "yuksel")) * hz, 1.0 - exp(-dt * 5))
			_hedef += _hiz3 * dt
		_hedef.x = clampf(_hedef.x, Dunya.SX + 40, Dunya.SX + Dunya.BOY - 40)
		_hedef.z = clampf(_hedef.z, Dunya.SZ + 40, Dunya.SZ + Dunya.BOY - 40)
		var en := dunya.yukseklik(_hedef.x, _hedef.z) + maxf(dunya.bina_ust(_hedef.x, _hedef.z) + 3.0, 9.0)
		_hedef.y = clampf(_hedef.y, en if hareket else -999.0, 5200)
		h = Transform3D(Basis(Vector3.UP, ky) * Basis(Vector3.RIGHT, ke), _hedef)
		fov = foto_fov if foto_fov > 0.0 else lerpf(fov, 62, 1.0 - exp(-dt * 3))
	else:
		if bosta > 1.6 and absf(bis.hiz) > 1.0:
			sapma = sapma.lerp(Vector2.ZERO, 1.0 - exp(-dt * 2.2))
		_yon = lerp_angle(_yon, bis.yon, 1.0 - exp(-dt * 5.5))
		var tit := Vector3(sin(Time.get_ticks_msec() * .071), cos(Time.get_ticks_msec() * .053), 0) * bis.sarsinti * .07
		if kip == GOZ:
			var kb := Basis(Vector3.UP, bis.yon + sapma.x) * Basis(Vector3.RIGHT, -.27 + sapma.y + bis.egim * .8) * Basis(Vector3.BACK, bis.yatis * .55)
			h = Transform3D(kb, bis.global_transform * Vector3(0, 1.72, .20) + tit)
			fov = lerpf(fov, 82, 1.0 - exp(-dt * 4))
		else:
			var a := _yon + sapma.x
			var e := -.20 + sapma.y + bis.egim * .45
			var od := bis.position + Vector3(0, 1.32, 0)
			var gr := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, e) * Vector3.BACK
			# bina ya da yamac araya girerse once yana kay, olmazsa yaklas
			var ms := mesafe + clampf(bis.hiz, 0, 14) * .05
			if _ara_say == 0:
				_eni = -1e9
				_eni_h = Vector2.ZERO
			if _ara_say == 0 and _acik(od, a, e, ms) >= ms: # dosdogru arkasi bos: baska yer aramaya gerek yok
				_kac_h = Vector2.ZERO
			else: # her karede bir egimin yedi yonu denenir, dort karede tur tamam
				var w: float = [0.0, -.36, -.72, -1.05][_ara_say]
				for q: float in [0.0, .17, -.17, .36, -.36, .62, -.62]:
					var u := _acik(od, a + q, e + w, ms) - absf(q) * 1.7 + w * 1.5 - absf(q - _kac_h.x) * .5 - absf(w - _kac_h.y) * .5
					if u > _eni:
						_eni = u
						_eni_h = Vector2(q, w)
				_ara_say = (_ara_say + 1) % 4
				if _ara_say == 0:
					_kac_h = _eni_h
			_kac = lerpf(_kac, _kac_h.x, 1.0 - exp(-dt * 3.2))
			_dik = lerpf(_dik, _kac_h.y, 1.0 - exp(-dt * 3.2))
			e += _dik
			gr = Basis(Vector3.UP, a + _kac) * Basis(Vector3.RIGHT, e) * Vector3.BACK
			var m := _acik(od, a + _kac, e, ms)
			_tepe = minf(m, lerpf(_tepe, m, 1.0 - exp(-dt * 3.0)))
			bis.govde.visible = _tepe > 1.05
			var p := od + gr * _tepe + Vector3(0, .12, 0)
			var hed := od + Vector3(-sin(_yon), 0, -cos(_yon)) * 1.2
			h = Transform3D(Basis.IDENTITY, p + tit).looking_at(hed + Vector3(0, .02, 0))
			h.basis = h.basis * Basis(Vector3.BACK, bis.yatis * .16)
			fov = lerpf(fov, 64 + clampf(bis.hiz, 0, 16) * 1.25, 1.0 - exp(-dt * 3))
	if gec < 1.0:
		gec = minf(1.0, gec + dt / 1.5)
		var k := gec * gec * (3.0 - 2.0 * gec)
		h = Transform3D(Basis(g_bas.basis.get_rotation_quaternion().slerp(h.basis.get_rotation_quaternion(), k)), g_bas.origin.lerp(h.origin, k))
	global_transform = h
	near = .08 if kip != KUS else clampf(position.y * .004, .3, 2.0)
	far = 30000.0


var _hiz3 := Vector3.ZERO
var _kac := 0.0
var _dik := 0.0
var _kac_h := Vector2.ZERO
var _ara_say := 0
var _eni := -1e9
var _eni_h := Vector2.ZERO


func _acik(od: Vector3, a: float, e: float, ms: float) -> float: # bu yonde kac metre bos
	var gr := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, e) * Vector3.BACK
	var m := .5
	while m < ms:
		var q := od + gr * (m + .32)
		if dunya.kati(q, .28):
			break
		m += .2
	return m


func ani() -> void: # gecisi atla
	gec = 1.0
	_yon = bis.yon
	_tepe = mesafe
	_kac = 0.0
	_dik = 0.0
	_kac_h = Vector2.ZERO
	for i in 40:
		guncelle(.1)
