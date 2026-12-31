class_name TramYolcu
extends RefCounted
## Tramvay yolculari: durakta bekleyenler, kapiya yuruyup binenler, inip kaldirima gidenler, araçta oturanlar ve vatman.
## Yaya.hesap icinden, ayni is parcaciginda calisir.

const GOR := 175.0 # peron bundan yakinken doludur
const ICI := 64.0 # aracin icindekiler bundan yakinken cizilir
const PER_IC := 1.22 # ray ekseninden peronun kenarina
const BUYUK := {"Gar": 11, "15 Temmuz Demokrasi Meydanı": 10, "Gazimuhtarpaşa": 9, "25 Aralık Devlet Hastanesi": 9, "Masal Parkı": 8, "Gaziantep Üniversitesi": 12, "Karataş Merkez": 9, "Burç Kavşağı": 7, "Adliye": 8, "Akkent Meydanı": 7}

enum {BEKLER, GELIR, KAPIYA, BINER, INER, GIDER, OTURUR, KALKAR}


class Peron:
	var no := 0
	var q: Dictionary
	var L := 0.0
	var en := 3.0
	var ada := false
	var orta := Vector2.ZERO
	var P: PackedFloat32Array
	var n := 0
	var bas := 0.0 # siginaklarin basladigi ve bittigi yer (m)
	var son := 0.0
	var cik := [] # girisler: {u, tip, ...}
	var hat := [] # [rota, durak, yan (+1 dis kenar), arac ortasinin perondaki yeri]
	var acik := false
	var kis: Array[Yaya.Kisi] = []
	var istek := 5.0
	var sayac := 0.0
	var bank := {} # dolu oturaklar
	var uzak := 1e9


var tr: Trafik
var Y: Yaya
var W: TramYuru
var per: Array[Peron] = []
var ciz: Array[Yaya.Kisi] = [] # bu karede cizilecekler
var _rs := RandomNumberGenerator.new()
var _kare := 0
var sure_us := 0


func kur(w: TramYuru, y: Yaya) -> void:
	W = w
	Y = y
	tr = w.tr
	_rs.seed = 515
	for q: Dictionary in w.peron:
		var p := Peron.new()
		p.no = per.size()
		p.q = q
		p.P = q.p
		p.n = int(q.n)
		p.L = (p.n - 1) * 2.0
		p.en = q.en
		p.ada = not q.yan
		p.bas = 9.3 if q.gir[0] else 2.2
		p.son = p.L - (9.3 if q.gir[1] else 2.2)
		p.orta = nk(p, p.L * .5, p.en * .5)
		per.append(p)
	for r in w.rotalar:
		for d in r.nd:
			var p := per[int(r.dur[d * 4 + 1])]
			var o: Vector3 = w.yol(r, r.dur[d * 4])[0]
			var t := yer_bul(p, o.x, o.z)
			p.hat.append([r.no, d, 1.0 if t.y > p.en * .5 else -1.0, t.x])


## Perondaki yer: d boyunca (m), o ic kenardan disa (m)
func nk(p: Peron, d: float, o: float) -> Vector2:
	var f := clampf(d * .5, 0.0, p.n - 1.001)
	var i := int(f) * 5
	f -= int(f)
	var a := Vector2(p.P[i], p.P[i + 2]).lerp(Vector2(p.P[i + 5], p.P[i + 7]), f)
	return a + Vector2(p.P[i + 3], p.P[i + 4]).lerp(Vector2(p.P[i + 8], p.P[i + 9]), f) * o + _uc(p, d) * (minf(d, 0.0) + maxf(d - p.L, 0.0))


func _uc(p: Peron, d: float) -> Vector2: # peron boyunca birim yon
	var i := clampi(int(d * .5), 0, p.n - 2) * 5
	return Vector2(p.P[i + 5] - p.P[i], p.P[i + 7] - p.P[i + 2]).normalized()


func dis(p: Peron, d: float) -> Vector2: # peronun disari yonu
	var i := clampi(int(d * .5), 0, p.n - 1) * 5
	return Vector2(p.P[i + 3], p.P[i + 4])


func yer_bul(p: Peron, x: float, z: float) -> Vector2:
	var m := 1e9
	var k := 0
	for i in p.n - 1:
		var a := Vector2(p.P[i * 5] + p.P[i * 5 + 5] - x * 2.0, p.P[i * 5 + 2] + p.P[i * 5 + 7] - z * 2.0).length_squared()
		if a < m:
			m = a
			k = i
	var A := Vector2(p.P[k * 5], p.P[k * 5 + 2])
	var B := Vector2(p.P[k * 5 + 5], p.P[k * 5 + 7])
	var v := B - A
	var w := Vector2(x, z) - A
	return Vector2(k * 2.0 + w.dot(v) / maxf(v.length_squared(), .001) * 2.0, w.dot(Vector2(p.P[k * 5 + 3], p.P[k * 5 + 4])))


## Perondaki kisinin yuksekligi; peronun disindaysa -1e9
func yuksek(k: Yaya.Kisi) -> float:
	var p: Peron = k.per
	var t := Vector2.ZERO
	for dene in 6: # bir onceki diliminden baslar
		var j := k.pi * 5
		var vx := p.P[j + 5] - p.P[j]
		var vz := p.P[j + 7] - p.P[j + 2]
		var u := ((k.x - p.P[j]) * vx + (k.z - p.P[j + 2]) * vz) / maxf(vx * vx + vz * vz, .001)
		t = Vector2((k.pi + u) * 2.0, (k.x - p.P[j]) * p.P[j + 3] + (k.z - p.P[j + 2]) * p.P[j + 4])
		var y := clampi(k.pi + floori(u), 0, p.n - 2)
		if y == k.pi:
			break
		k.pi = y
	if t.x < -.1 or t.x > p.L + .1:
		return -1e9
	var f := clampf(t.x * .5, 0.0, p.n - 1.001)
	var i := int(f) * 5
	var h := lerpf(p.P[i + 1], p.P[i + 6], f - int(f))
	var ic := maxf(-t.y, t.y - p.en)
	if ic <= 0.0:
		return h
	return lerpf(h, k.ty, clampf(ic / .16, 0.0, 1.0)) if k.ty > -1e8 else -1e9 # kapi esiginden aracin tabanina


# ------------------------------------------------------------ peron ile kaldirim arasi
const DOSYA := "res://veri/tram_giris.json" # tram_giris.gd uretir
static var _hazir := {}
var _duz := false


func _girisler(p: Peron) -> void:
	if _hazir.is_empty():
		_hazir = JSON.parse_string(FileAccess.get_file_as_string(DOSYA)) if FileAccess.file_exists(DOSYA) else {}
		_hazir["-"] = 1
	var v := func(q: Array) -> Vector2: return Vector2(q[0], q[1])
	if _hazir.has(str(p.no)):
		for q: Dictionary in _hazir[str(p.no)]:
			var c := {}
			for ad: String in q:
				c[ad] = v.call(q[ad]) if q[ad] is Array else (float(q[ad]) if ad in ["m", "s", "h"] else int(q[ad]))
			p.cik.append(c)
		return
	_duz = str(p.q.ad) == "Adliye" # orada raylar duz betonun icinde, her yerden gecilir
	for u in 2:
		if not p.q.gir[u]:
			continue
		var d := p.L if u else 0.0
		var E := nk(p, d, p.en * .5)
		var D := _uc(p, d) * (1.0 if u else -1.0)
		var c := {"u": u, "tip": 0, "E": nk(p, d + (.6 if u else -.6), p.en * .5)}
		p.cik.append(c)
		_gecit_bul(p, c, E, D)
		if c.tip == 0 or float(c.m) > 17.0:
			_dik_bul(p, c, d, u)


func _cevre(E: Vector2, R: float) -> PackedInt32Array:
	var o := PackedInt32Array()
	var g := {}
	for j in range(maxi(0, int((E.y - R - Yaya.SZ) / Y.izb)), mini(Y.izn - 1, int((E.y + R - Yaya.SZ) / Y.izb)) + 1):
		for i in range(maxi(0, int((E.x - R - Yaya.SX) / Y.izb)), mini(Y.izn - 1, int((E.x + R - Yaya.SX) / Y.izb)) + 1):
			var c := j * Y.izn + i
			for q in range(Y.ib[c], Y.ib[c + 1]):
				if not g.has(Y.il[q]):
					g[Y.il[q]] = true
					o.append(Y.il[q])
	return o


func _ray_yok(a: Vector2, b: Vector2) -> bool: # arada gecidi olmayan ray yok
	if _duz:
		return true
	var y := tr._zemin(a.x, a.y, NAN) # arazi yuklu degilse (tram_giris.gd) kot sorulmaz, butun raylar sayilir
	return W.kes(a.x, a.y, y, b.x, b.y, y).size() == W.kes(a.x, a.y, 1e9, b.x, b.y, 1e9).size()


## Peronun ucuna yakin, haritadaki yaya gecidi
func _gecit_bul(p: Peron, c: Dictionary, E: Vector2, D: Vector2) -> void:
	var em := 26.0
	for e in _cevre(E, 60.0):
		if not (Y.bi[e * Yaya.BI + 3] & 1):
			continue
		for u in 2:
			var gs := Y.bf[e * Yaya.BF + 8 + u]
			if gs < 0.0:
				continue
			var s := Y.bf[e * Yaya.BF] - gs if u else gs
			Y._nok(e, s)
			var m := Vector2(Y._cx, Y._cz)
			if m.distance_to(E) > 34.0:
				continue
			Y._nokta(e, 1, s)
			var n := Vector2(Y._nx, Y._nz)
			var g := 1.0 if (E - m).dot(n) > 0.0 else -1.0
			var y := 0 if g > 0.0 else 1
			if not Y._acik(e, y):
				continue
			var h := Y.bf[e * Yaya.BF + 1] + .40
			var a := m + n * g * h
			var w := a - E
			var ile := w.dot(D)
			var mal := w.length() + maxf(-ile - 1.0, 0.0) * 3.0
			if mal >= em or not _ray_yok(c.E, a) or W.kes(a.x, a.y, 1e9, m.x - n.x * g * h, m.y - n.y * g * h, 1e9).size() > 0:
				continue
			em = mal
			c.merge({"tip": 1, "m": mal, "a": a, "e": e, "y": y, "s": s, "n": n * g, "h": h, "ev": Y.bi[e * Yaya.BI + 8 + u]}, true)


## Gecit uzaksa: raylarin yaya gecidinden dik cizgiyle kaldirima
func _dik_bul(p: Peron, c: Dictionary, d: float, u: int) -> void:
	var A: Dictionary = W.ana[int(p.q.iz)]
	var i := int(p.q.i1) if u else int(p.q.i0)
	var g := 1 if u else -1
	var ilk := -1
	var son := -1
	for k in 13:
		var j := i + g * k
		if j < 0 or j >= int(A.n):
			break
		if int(A.tip[j]) in [1, 2]:
			if ilk < 0:
				ilk = k
			son = k
			if son - ilk > 2:
				break
		elif ilk >= 0:
			break
	if ilk >= 0 and _dik_ara(p, c, d, g, (ilk + son) * 1.0, p.ada):
		return
	if ilk < 0 or c.tip == 0: # gecidin karsisinda yurunecek kaldirim yoksa peronun ucundan
		_dik_ara(p, c, d, g, 1.5, p.ada)
	if ilk >= 0 and c.tip == 0: # kendi yaninda hic kaldirim yok: yaya gecidinden raylarin karsisina
		_dik_ara(p, c, d, g, (ilk + son) * 1.0, true)
	for ile: float in [1.5, 4.0, 7.0, 0.3]: # gecit cizgisi de tutmadi: peronun ucundan karsi kaldirima
		if c.tip == 0:
			_dik_ara(p, c, d, g, ile, true)
	if c.tip == 0 and str(p.q.ad) == "Akkent Meydanı": # meydanin ortasinda: en yakin yola capraz yurunur
		var M := nk(p, d + g * 1.5, p.en * .5)
		var em := 160.0
		for e in _cevre(M, 160.0):
			for y in 2:
				var s := 0.0 if Y._acik(e, y) else 1e9
				while s <= Y.bf[e * Yaya.BF]:
					Y._nokta(e, y, s)
					var w := Vector2(Y._px, Y._pz)
					if w.distance_to(M) < em and _ray_yok(M, w):
						em = w.distance_to(M)
						c.merge({"tip": 2, "m": 1.5, "a": M, "e": e, "y": y, "s": s, "b": w, "ev": -2}, true)
					s += 4.0


func _dik_ara(p: Peron, c: Dictionary, d: float, g: int, ile: float, iki: bool) -> bool:
	var t := d + g * ile
	var n0 := dis(p, d)
	var M := nk(p, t, p.en * .5)
	var eniyi := {}
	var em := 36.0
	var L := _cevre(M, 40.0)
	for yn: float in ([1.0, -1.0] if iki else [1.0]):
		var n := n0 * yn
		var tt := Vector2(-n.y, n.x)
		for e in L:
			if absf(Y.P[Y.bas[e] * 3] - M.x) > 400.0:
				continue
			for y in 2:
				if not Y._acik(e, y):
					continue
				var s := 0.0
				while s <= Y.bf[e * Yaya.BF]:
					Y._nokta(e, y, s)
					var w := Vector2(Y._px, Y._pz) - M
					var al := w.dot(n)
					if al > 3.0 and al < em and absf(w.dot(tt)) < 1.3 and _ray_yok(M, Vector2(Y._px, Y._pz)):
						em = al
						eniyi = {"tip": 2, "m": ile, "a": M + n * 1.0, "e": e, "y": y, "s": s, "b": Vector2(Y._px, Y._pz), "ev": -2}
					s += 2.0
	if not eniyi.is_empty() and (c.tip == 0 or em + ile < float(c.m) + 8.0):
		c.merge(eniyi, true)
		return true
	return false


func _tasit(k: Yaya.Kisi, a: Vector2, b: Vector2, ev: int) -> void: # tasit yolunu gecen parca (Yaya._serit gibi)
	var yn := Vector2(-(b - a).y, (b - a).x).normalized() * _rs.randf_range(-1.25, 1.25) # gecidin eninde dagilirlar
	var il := (b - a).normalized() * _rs.randf_range(-.55, .0)
	a += yn + il
	b += yn
	Y._ek(k, a.x, a.y, 0.0, 0)
	var s0 := k.S[-1]
	var n0 := k.gec.size()
	var L := a.distance_to(b)
	var n := maxi(2, ceili(L / 1.5))
	for i in range(1, n):
		var q := a.lerp(b, float(i) / n)
		Y._ek(k, q.x, q.y, 0.0, 1 if i * L / n < L - 1.0 else 0)
	Y._ek(k, b.x, b.y, 0.0, 0)
	var R := PackedFloat32Array()
	while k.gec.size() > n0:
		R.append_array((k.gec.pop_back() as Array)[6])
	k.gec.append([s0, k.S[-1], ev, L, (a.x + b.x) * .5, (a.y + b.y) * .5, R])


func _disari(k: Yaya.Kisi, p: Peron, c: Dictionary) -> void: # peronun ucundan kaldirima, sonra sokakta yurur
	Y._ek(k, c.E.x, c.E.y, 0.0, 0)
	if c.tip == 0:
		k.bit = true
		return
	if c.tip == 1:
		_tasit(k, c.a, (c.a as Vector2) - (c.n as Vector2) * float(c.h) * 2.0, c.ev)
	else:
		_tasit(k, c.a, c.b, c.ev)
	Y._nokta(c.e, c.y, c.s)
	Y._ek(k, Y._px, Y._pz, 0.0, 0)
	k.e = c.e
	k.yan = c.y
	k.sk = c.s
	k.yon = 1 if _rs.randf() < .5 else -1
	k.bit = false


func _iceri(k: Yaya.Kisi, p: Peron, c: Dictionary) -> void: # kaldirimdan peronun ucuna
	if c.tip > 0:
		Y._nokta(c.e, c.y, c.s)
		Y._ek(k, Y._px, Y._pz, 0.0, 0)
		if c.tip == 1:
			_tasit(k, (c.a as Vector2) - (c.n as Vector2) * float(c.h) * 2.0, c.a, c.ev)
		else:
			_tasit(k, c.b, c.a, c.ev)
	Y._ek(k, c.E.x, c.E.y, 0.0, 0)
	k.bit = true


func _turnike(k: Yaya.Kisi, p: Peron, c: Dictionary, iceri: bool) -> void:
	var u := int(c.u)
	var n := 3 if p.en > 3.2 else 2
	var o := p.en * ((_rs.randi() % n) + .5) / n
	var d := p.L - 6.2 if u else 6.2
	var z := _uc(p, d) * (1.0 if u else -1.0) # turnikenin on yonu
	var bos := Vector2(z.y, -z.x) * -.14
	var L := [nk(p, d + z.dot(_uc(p, d)) * 1.5, o) + bos * .6, nk(p, d, o) + bos, nk(p, d - z.dot(_uc(p, d)) * 1.3, o) + bos * .6]
	if not iceri:
		L.reverse()
	for q: Vector2 in L:
		Y._ek(k, q.x, q.y, 0.0, 0)


# ------------------------------------------------------------ bekleme yeri
func _bos_yer(p: Peron, x: float, z: float, r: float) -> bool:
	for o in p.kis:
		var hx := o.hx if o.hal == GELIR else o.x
		var hz := o.hz if o.hal == GELIR else o.z
		if absf(hx - x) < r and absf(hz - z) < r and Vector2(hx - x, hz - z).length() < r:
			return false
	return true


func _yer_sec(k: Yaya.Kisi, p: Peron) -> void: # hx, hz: duracagi yer; hux, huz: bakacagi yon
	var h: Array = p.hat[_rs.randi() % p.hat.size()] if not p.hat.is_empty() else [-1, 0, -1.0, p.L * .5]
	k.wr = h[0]
	k.yn = h[2] if p.ada else -1.0
	k.bnk = -1
	var n := dis(p, p.L * .5)
	if _rs.randf() < .34 and not p.q.bek.is_empty():
		for i in 4:
			var b := _rs.randi() % (p.q.bek as Array).size() * 3 + _rs.randi() % 3
			if k.yn > 0.0:
				b += 300
			if p.bank.has(b):
				continue
			var d := float(p.q.bek[(b % 300) / 3]) + ((b % 3) - 1) * .56
			var o := p.en - .62 if not p.ada else p.en * .5 + .48 * k.yn
			var q := nk(p, d, o)
			p.bank[b] = true
			k.bnk = b
			k.hx = q.x
			k.hz = q.y
			var m := dis(p, d) * k.yn
			k.hux = m.x
			k.huz = m.y
			return
	for i in 14:
		var d := clampf(float(h[3]) + _rs.randfn(0.0, 7.5), p.bas, p.son) if _rs.randf() < .8 else _rs.randf_range(p.bas, p.son)
		var a := .98
		var b := maxf(p.en - 1.05, 1.15)
		if p.ada:
			b = maxf(p.en * .5 - .85, 1.05)
		var o := lerpf(a, b, _rs.randf())
		if k.yn > 0.0:
			o = p.en - o
		var q := nk(p, d, o)
		if i < 13 and not _bos_yer(p, q.x, q.y, .78):
			continue
		k.hx = q.x
		k.hz = q.y
		n = dis(p, d) * k.yn
		n = n.rotated(_rs.randf_range(-.65, .65))
		k.hux = n.x
		k.huz = n.y
		return


func _bekle(k: Yaya.Kisi, _p: Peron, hemen := false) -> void: # yerine vardi
	k.hal = OTURUR if k.bnk >= 0 else BEKLER
	k.gec.clear()
	k.ayakta = true
	k.v = 0.0
	k.vx = 0.0
	k.vz = 0.0
	k.yo = 0.0
	k.gt = 0.0
	if k.bnk >= 0:
		k.ky = Insan.klip["otur"][0]
		k.cds = 7.5
	else:
		var r := _rs.randf()
		var ad := "tel" if r < .30 else ("bak" if r < .50 else ("kavus" if r < .66 else "dur"))
		k.kd = Insan.klip[ad][0]
		k.cds = float(Insan.klip[ad][3]) * _rs.randf_range(.9, 1.15)
	if hemen:
		k.x = k.hx
		k.z = k.hz
		k.ux = k.hux
		k.uz = k.huz
		k.dur = 0.0 if k.bnk >= 0 else 1.0


func _yeni(p: Peron) -> Yaya.Kisi:
	var k := Y._kisi(Y._tip_sec(0))
	k.per = p
	k.sem = false
	k.ort = true
	return k


func _yol_bas(k: Yaya.Kisi) -> void: # yeni yola bastan basla
	if k.bnk >= 0 and k.per:
		(k.per as Peron).bank.erase(k.bnk)
	k.bnk = -1
	k.X.clear()
	k.Z.clear()
	k.S.clear()
	k.G.clear()
	k.T.clear()
	k.gec.clear()
	k.k = 0
	k.s = 0.0
	k.yo = 0.0
	k.kac = 0.0
	k.ayakta = false
	k.ky = k.ky0
	Y._ek(k, k.x, k.z, 0.0, 0)


# ------------------------------------------------------------ her karede
func hucrele() -> void:
	for p in per:
		if p.acik:
			for k in p.kis:
				if k.gt >= 0.0:
					Y._hucrele(k)


func hesap(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_kare += 1
	ciz.clear()
	var g := Vector2(tr.g_goz.x, tr.g_goz.z)
	for p in per:
		p.uzak = p.orta.distance_to(g)
		if p.uzak > GOR + p.L * .5:
			if p.acik and p.uzak > GOR + p.L * .5 + 25.0:
				p.acik = false
				p.kis.clear()
				p.bank.clear()
			if not p.acik:
				continue
		if not p.acik:
			_ac(p)
		_peron(p, dt)
	for t in W.tramlar:
		if t.acik and t.uzak < ICI + 14.0 and t.ar:
			_icerisi(t, dt)
	sure_us = Time.get_ticks_usec() - t0


func _istek(p: Peron) -> float:
	return float(BUYUK.get(p.q.ad, 5)) * Y._saat_yog(tr.g_saat) * (1.0 if W._servis else 0.0) * (.55 + .9 * fposmod(p.no * .618, 1.0))


func _ac(p: Peron) -> void:
	p.acik = true
	if p.cik.is_empty():
		_girisler(p)
	p.istek = _istek(p)
	p.sayac = _rs.randf_range(2.0, 12.0)
	for i in int(p.istek * _rs.randf_range(.5, 1.15) + .5):
		var k := _yeni(p)
		_yer_sec(k, p)
		_bekle(k, p, true)
		if i % 5 == 4 and k.bnk < 0: # iki kisi konusuyor
			var o := _yeni(p)
			var n := Vector2(k.hux, k.huz).rotated(1.35)
			o.hx = k.hx + n.x * .86
			o.hz = k.hz + n.y * .86
			if _bos_yer(p, o.hx, o.hz, .7) and yer_bul(p, o.hx, o.hz).y > .8 and yer_bul(p, o.hx, o.hz).y < p.en - .7:
				k.hux = n.x
				k.huz = n.y
				o.hux = -n.x
				o.huz = -n.y
				o.wr = k.wr
				o.yn = k.yn
				o.bnk = -1
				_bekle(o, p, true)
				_bekle(k, p, true)
				k.kd = Insan.klip["konus"][0]
				k.cds = 3.6
				o.y = 0.0
				o.uzak = 0.0
				p.kis.append(o)
		p.kis.append(k)


func _gorunmez(x: float, z: float, u: float) -> bool: # kamera bu yeri gormuyor ya da cok uzak
	var dx := x - tr.g_goz.x
	var dz := z - tr.g_goz.z
	var L := sqrt(dx * dx + dz * dz)
	return L > u or (L > 9.0 and dx * tr.g_bak.x + dz * tr.g_bak.z < L * .30 and not tr.g_kus)


func _gelen(p: Peron) -> void: # duraga yeni yolcu: yoldan gecen biri sapar ya da gorunmeyen yerden cikar
	if p.cik.is_empty():
		return
	var c: Dictionary = p.cik[_rs.randi() % p.cik.size()]
	var J: Vector2 = c.E
	if c.tip > 0:
		Y._nokta(c.e, c.y, c.s)
		J = Vector2(Y._px, Y._pz)
		for i in Y.kisiler.size():
			var k := Y.kisiler[i]
			if k.ayakta or k.yol or not k.grup.is_empty() or k.tip > 8 or absf(k.x - J.x) > 2.6 or absf(k.z - J.y) > 2.6:
				continue
			if not k.gec.is_empty() and k.s > float(k.gec[0][0]) - .5:
				continue
			Y.kisiler[i] = Y.kisiler[-1]
			Y.kisiler.pop_back()
			k.per = p
			k.sem = false
			k.sa = 0.0
			_yola(k, p, c)
			return
	if not _gorunmez(J.x, J.y, 95.0):
		return
	var k := _yeni(p)
	k.x = J.x
	k.z = J.y
	_yola(k, p, c)
	k.v = k.hiz


func _yola(k: Yaya.Kisi, p: Peron, c: Dictionary) -> void:
	_yer_sec(k, p)
	var b := k.bnk
	k.bnk = -1
	_yol_bas(k)
	k.bnk = b
	_iceri(k, p, c)
	_turnike(k, p, c, true)
	_son_yol(k, p)
	k.hal = GELIR
	k.gt = 0.0
	p.kis.append(k)


func _son_yol(k: Yaya.Kisi, p: Peron) -> void: # peronun icinde yerine kadar
	var t := yer_bul(p, k.hx, k.hz)
	var s := yer_bul(p, k.X[-1], k.Z[-1])
	var on := clampf(t.y, .75, p.en - .95) if not p.ada else (minf(t.y, p.en * .5 - .85) if k.yn < 0.0 else maxf(t.y, p.en * .5 + .85))
	if absf(t.x - s.x) > 2.5: # once kosuntu boyunca, sonra yerine
		var q := nk(p, t.x - signf(t.x - s.x) * 1.0, on)
		Y._ek(k, q.x, q.y, 0.0, 0)
	if k.bnk >= 0:
		var q := nk(p, t.x, on)
		Y._ek(k, q.x, q.y, 0.0, 0)
	Y._ek(k, k.hx, k.hz, 0.0, 0)
	k.bit = true


func _don(k: Yaya.Kisi, ux: float, uz: float, w: float) -> bool: # yuzunu cevir; dondu mu
	var a := atan2(k.ux * uz - k.uz * ux, k.ux * ux + k.uz * uz)
	var b := clampf(a, -w, w)
	var c := cos(b)
	var s := sin(b)
	var x := k.ux * c - k.uz * s
	k.uz = k.ux * s + k.uz * c
	k.ux = x
	return absf(a) < .06


func _peron(p: Peron, dt: float) -> void:
	# --- bu durakta ya da yaklasan tramvaylar
	var duran: Array[TramYuru.Tram] = []
	var gelen: TramYuru.Tram = null
	for t in W.tramlar:
		if not t.acik or t.uzak > 420.0:
			continue
		var r := W.rotalar[t.r]
		if int(r.dur[t.d * 4 + 1]) != p.no:
			continue
		if t.hal != TramYuru.GIDER:
			duran.append(t)
		elif r.dur[t.d * 4] + t.boy * .5 - t.s < 95.0:
			gelen = t
	for t in duran:
		var no := t.r * 100 + t.d
		if t.hal == TramYuru.ACIK and t.ziy != no and t.ar:
			t.ziy = no
			_kapilar(t, p)
			_indir(t, p)
			if t.d < W.rotalar[t.r].nd - 1:
				_bindir(t, p)
	# --- yeni gelenler
	p.sayac -= dt
	if p.sayac <= 0.0:
		p.sayac = _rs.randf_range(7.0, 21.0)
		p.istek = _istek(p)
		var var_ := 0
		for k in p.kis:
			if k.hal < KAPIYA or k.hal == OTURUR:
				var_ += 1
		if var_ < p.istek:
			_gelen(p)
			p.sayac *= .4 if var_ < p.istek * .5 else 1.0
	var i := 0
	while i < p.kis.size():
		var k := p.kis[i]
		if _kisi(k, p, gelen, dt):
			i += 1
			if k.gt >= 0.0:
				Y._uzaklik(k)
				if k.uzak < 200.0:
					ciz.append(k)
				if k.yol or k.iste or not k.gec.is_empty() and k.s > float(k.gec[0][0]) - .2 and k.v > .3:
					Y.yolda.append(k)
			continue
		p.kis[i] = p.kis[-1]
		p.kis.pop_back()


func _kisi(k: Yaya.Kisi, p: Peron, gelen: TramYuru.Tram, dt: float) -> bool: # yanlis: listeden cikar
	if k.gt < 0.0: # inme sirasini bekliyor
		k.gt = minf(k.gt + dt, 0.0)
		if k.gt == 0.0 and k.tram:
			k.tram.inen -= 1
			k.tram.dolu = maxf(k.tram.dolu - 1.0 / 60.0, .04)
		return true
	k.ed = fposmod(k.ed + dt / k.cds, 1.0)
	match k.hal:
		BEKLER:
			var ux := k.hux
			var uz := k.huz
			if gelen and k.kd != Insan.klip["konus"][0]: # gelen tramvaya bakar
				var b := gelen.par[0]
				var v := Vector2(b.x - k.x, b.z - k.z).normalized() * 1.1 + Vector2(ux, uz)
				ux = v.x
				uz = v.y
				if k.uzak < 40.0 and k.toh < .25:
					ux = k.hux
					uz = k.huz
			var L := maxf(sqrt(ux * ux + uz * uz), .01)
			_don(k, ux / L, uz / L, dt * 1.7)
			k.dur = move_toward(k.dur, 1.0, dt * 3.0)
			_itil(k, dt)
			if not W._servis and _gorunmez(k.x, k.z, 70.0):
				return false
		OTURUR:
			k.gt += dt
			if _don(k, k.hux, k.huz, dt * 3.4):
				k.dur = move_toward(k.dur, 0.0, dt * 1.35)
				k.ev = fposmod(k.ev + dt / 7.5, 1.0)
			var u := minf(dt * 3.0, 1.0)
			k.x = lerpf(k.x, k.hx, u)
			k.z = lerpf(k.z, k.hz, u)
			if not W._servis and _gorunmez(k.x, k.z, 70.0):
				return false
		KALKAR: # banktan kalkar, sonra kapiya yurur
			k.dur = move_toward(k.dur, 1.0, dt * 1.5)
			if k.dur >= 1.0:
				_kapiya(k, p)
		GELIR:
			Y._yuru(k, dt)
			if k.S[-1] - k.s < .10 and k.v < .25:
				_bekle(k, p)
			elif not W._servis and _gorunmez(k.x, k.z, 60.0):
				return false
		KAPIYA:
			var t := k.tram
			if t == null or t.hal != TramYuru.ACIK or t.ziy != k.ziy: # kapandi: yerine doner
				if t and t.ziy == k.ziy:
					t.binen = maxi(t.binen - 1, 0)
				k.tram = null
				_yer_sec(k, p)
				var b := k.bnk
				k.bnk = -1
				_yol_bas(k)
				k.bnk = b
				_son_yol(k, p)
				k.hal = GELIR
				return true
			if k.gt > 0.0:
				k.gt = maxf(k.gt - dt, .0)
				k.dur = move_toward(k.dur, 1.0, dt * 3.0)
				if k.gt == 0.0:
					_kapiya(k, p)
				return true
			Y._yuru(k, dt)
			if k.S[-1] - k.s < .12:
				_don(k, k.hux, k.huz, dt * 3.0)
				if t.inen <= 0 and t.t > 1.6 and _kapi_bos(k, p):
					k.hal = BINER
					var q := Vector2(k.kx, k.kz)
					var n := Vector2(k.hux, k.huz)
					_yol_bas(k)
					Y._ek(k, q.x - n.x * .35, q.y - n.y * .35, 0.0, 0)
					Y._ek(k, q.x + n.x * .45, q.y + n.y * .45, 0.0, 0)
					Y._ek(k, q.x + n.x * .95, q.y + n.y * .95, 0.0, 0)
					k.bit = true
		BINER:
			Y._yuru(k, dt)
			if k.S[-1] - k.s < .35:
				if k.tram:
					k.tram.binen = maxi(k.tram.binen - 1, 0)
					k.tram.dolu = minf(k.tram.dolu + 1.0 / 60.0, .97)
				return false
		INER, GIDER:
			Y._yuru(k, dt)
			if k.hal == INER and k.s > 1.4:
				k.hal = GIDER
				k.ty = -1e9
			if k.bit:
				return not (k.S[-1] - k.s < .3 and _gorunmez(k.x, k.z, 60.0))
			if k.gec.is_empty() and k.s > k.cs: # kaldirima vardi: artik siradan bir yaya
				k.per = null
				k.ort = false
				k.hal = 0
				Y.kisiler.append(k)
				return false
	return true


func _itil(k: Yaya.Kisi, dt: float) -> void: # bisiklet degince sendeler
	if k.ix == 0.0 and k.iz == 0.0:
		return
	k.x += k.ix * dt * 1.6
	k.z += k.iz * dt * 1.6
	k.ix *= exp(-dt * 4.0)
	k.iz *= exp(-dt * 4.0)
	if absf(k.ix) + absf(k.iz) < .02:
		k.ix = 0.0
		k.iz = 0.0


# ------------------------------------------------------------ kapilar
func _kapilar(t: TramYuru.Tram, p: Peron) -> void: # perona acilan kapilarin esigi: [x, z, d, taban y]
	t.kapi.clear()
	var O: Dictionary = TramArac.olcu[t.tip]
	for i: int in [0, 2]:
		for q: Array in O.kapi:
			var z := (float(q[0]) + float(q[1])) * .5
			var eniyi := Vector3.ZERO
			var em := 1e9
			for s: float in [-1.0, 1.0]:
				var w: Vector3 = t.ar.T[i] * Vector3(s * float(O.en), float(O.zemin), z)
				var b := yer_bul(p, w.x, w.z)
				var m := maxf(-b.y, b.y - p.en)
				if m < em:
					em = m
					eniyi = w
			var b := yer_bul(p, eniyi.x, eniyi.z)
			if b.x > .5 and b.x < p.L - .5:
				t.kapi.append([eniyi.x, eniyi.z, b.x, eniyi.y])


func _kapi_bos(k: Yaya.Kisi, p: Peron) -> bool: # kapidan gecen yok
	for o in p.kis:
		if o != k and o.hal in [BINER, INER] and o.gt >= 0.0 and absf(o.x - k.kx) < .85 and absf(o.z - k.kz) < .85:
			return false
	return true


func _kapi_yonu(p: Peron, d: Array) -> Array: # [esigin ucu, perona dogru yon]
	var n := dis(p, d[2])
	var o := yer_bul(p, d[0], d[1])
	if o.y < p.en * .5:
		return [nk(p, d[2], 0.0), n]
	return [nk(p, d[2], p.en), -n]


func _indir(t: TramYuru.Tram, p: Peron) -> void:
	if t.kapi.is_empty() or p.cik.is_empty():
		return
	var r := W.rotalar[t.r]
	var n := int(float(BUYUK.get(p.q.ad, 4)) * t.dolu * _rs.randf_range(.25, 1.0) + .4)
	if t.d == 0:
		n = 0
	elif t.d == r.nd - 1:
		n = int(clampf(t.dolu * 26.0, 3.0, 16.0))
	t.inen = 0
	for i in n:
		var j := _rs.randi() % t.kapi.size() if i >= t.kapi.size() else i
		var d: Array = t.kapi[j]
		var K := _kapi_yonu(p, d)
		var m: Vector2 = K[0]
		var v: Vector2 = K[1]
		var y := Vector2(-v.y, v.x) * _rs.randf_range(-.28, .28)
		var k := _yeni(p)
		k.x = m.x - v.x * .75 + y.x
		k.z = m.y - v.y * .75 + y.y
		k.ty = d[3]
		_yol_bas(k)
		var a := m + v * .85 + y
		Y._ek(k, a.x, a.y, 0.0, 0)
		var c: Dictionary = p.cik[0]
		for q: Dictionary in p.cik:
			if absf(d[2] - (p.L if q.u else 0.0)) < absf(d[2] - (p.L if c.u else 0.0)):
				c = q
		var yon := 1.0 if c.u else -1.0
		var o := yer_bul(p, a.x, a.y).y
		var ob := _rs.randf_range(1.0, maxf(p.en - 1.15, 1.3)) if not p.ada else (_rs.randf_range(.95, maxf(p.en * .5 - .9, 1.1)) if o < p.en * .5 else p.en - _rs.randf_range(.95, maxf(p.en * .5 - .9, 1.1)))
		var son := p.L - 8.4 if c.u else 8.4
		if (son - float(d[2])) * yon > 2.0:
			a = nk(p, d[2] + yon * 1.3, ob)
			Y._ek(k, a.x, a.y, 0.0, 0)
			var u: float = d[2] + yon * 1.3
			while (son - u) * yon > 4.0: # egri peronda kenari izler
				u += yon * 3.5
				a = nk(p, u, ob)
				Y._ek(k, a.x, a.y, 0.0, 0)
		_turnike(k, p, c, false)
		_disari(k, p, c)
		k.cs = k.S[-1] - .5
		k.hal = INER
		k.tram = t
		k.v = .7
		k.dur = 0.0
		k.gt = -(.25 + i / float(t.kapi.size()) * 1.05 + _rs.randf_range(0.0, .3))
		Y._yerles(k, k, 0.0, 0.0, 0.0)
		t.inen += 1
		p.kis.append(k)


func _bindir(t: TramYuru.Tram, p: Peron) -> void:
	if t.kapi.is_empty():
		return
	t.binen = 0
	for k in p.kis:
		if k.hal != BEKLER and k.hal != OTURUR or (k.wr != t.r and _rs.randf() > .3):
			continue
		var y := yer_bul(p, k.x, k.z)
		var en := 1e9
		var kp: Array = []
		for d: Array in t.kapi:
			if p.ada and (yer_bul(p, d[0], d[1]).y > p.en * .5) != (k.yn > 0.0):
				continue
			var m := absf(float(d[2]) - y.x) + _rs.randf_range(0.0, 2.5)
			if m < en:
				en = m
				kp = d
		if kp.is_empty() or en > 26.0 or t.binen >= 14:
			continue
		var K := _kapi_yonu(p, kp)
		var m: Vector2 = K[0]
		var v: Vector2 = K[1]
		k.kx = m.x
		k.kz = m.y
		k.hux = -v.x
		k.huz = -v.y
		k.ty = kp[3]
		k.tram = t
		k.ziy = t.ziy
		var yv := Vector2(-v.y, v.x)
		var g := 1.0 if (Vector2(k.x, k.z) - m).dot(yv) >= 0.0 else -1.0 # inene yol birakip kapinin yaninda bekler
		var a := m + v * _rs.randf_range(.62, 1.25) + yv * g * _rs.randf_range(.70, 1.35)
		k.hx = a.x
		k.hz = a.y
		k.gt = _rs.randf_range(.05, 1.1)
		t.binen += 1
		if k.hal == OTURUR:
			k.hal = KALKAR
		else:
			k.hal = KAPIYA


func _kapiya(k: Yaya.Kisi, _p: Peron) -> void:
	_yol_bas(k)
	Y._ek(k, k.hx, k.hz, 0.0, 0)
	k.bit = true
	k.gt = 0.0
	k.hal = KAPIYA
	if k.S.size() < 2: # zaten orada
		k.X.append(k.hx + .01)
		k.Z.append(k.hz)
		k.S.append(.01)
		k.G.append(0.0)
		k.T.append(0)


# ------------------------------------------------------------ aracin ici
func _ic_kur(t: TramYuru.Tram) -> void:
	t.dolu = clampf(Y._saat_yog(tr.g_saat) * _rs.randf_range(.38, .68), .06, .92)
	var S: Array = TramArac.yer[t.tip]
	var tek := func(b: int, x: float, y: float, z: float, yon: float, esik: float, otur: bool) -> void:
		var k := Y._kisi(Y._tip_sec(0))
		if k.tip > 8:
			k.tip = 0
			k.boy = 1.0
		k.ic = true
		k.ort = true
		k.sem = false
		k.ayakta = true
		k.dur = 1.0
		k.per = [b, Vector3(x, y, z), yon, esik]
		var ad: String = "otur" if otur else ["tel", "dur", "bak", "dur"][_rs.randi() % 4]
		k.kd = Insan.klip[ad][0]
		k.cds = float(Insan.klip[ad][3]) * _rs.randf_range(.85, 1.2)
		if otur:
			k.boy = minf(k.boy, 1.0)
		t.ic.append(k)
	tek.call(0, 0.0, .875 if t.tip == "tfs" else .90, 1.45, 1.0, -1.0, true) # vatman
	t.ic[0].tip = 0
	t.ic[0].toh = .1 + fposmod(t.no * .618, 1.0) * .8
	for b in 3:
		for q: Array in S:
			if int(q[0]) == (1 if b == 1 else 0):
				tek.call(b, q[1], q[2], float(q[3]) + float(q[4]) * .05, q[4], _rs.randf(), true)
		var D := []
		if t.tip == "tfs":
			D = [[-.45, .345, 6.4], [.42, .345, 6.95], [.05, .345, 7.75], [-.5, .345, 11.1], [.46, .345, 11.7], [.0, .345, 10.5]] if b != 1 else [[-.12, .345, -.35], [.14, .345, .85]]
		else:
			D = [[.0, .90, 3.5], [.02, .90, 6.05], [-.02, .90, 8.2], [.0, .90, 9.1]] if b != 1 else [[.0, .90, -2.3], [.0, .90, -.6], [.0, .90, 1.1]]
		for q: Array in D: # ayakta duranlar: arac dolunca
			tek.call(b, q[0], q[1], q[2], 1.0 if _rs.randf() < .5 else -1.0, _rs.randf_range(.5, 1.0), false)


func _icerisi(t: TramYuru.Tram, dt: float) -> void:
	if t.ic.is_empty():
		_ic_kur(t)
	var g := tr.g_goz
	for i in t.ic.size():
		var k := t.ic[i]
		var q: Array = k.per
		if float(q[3]) > t.dolu or (i == 0 and t.hal == TramYuru.ACIK and t.d == W.rotalar[t.r].nd - 1 and t.t > 7.0):
			continue
		var b: int = q[0]
		if i == 0 and t.ters:
			b = 2
		var T: Transform3D = t.ar.T[b]
		var w: Vector3 = T * (q[1] as Vector3)
		var dx := w.x - g.x
		var dz := w.z - g.z
		var u := sqrt(dx * dx + dz * dz)
		if u > ICI:
			continue
		var f := T.basis.z * -float(q[2])
		if q[1].y < .5 and absf(q[1].x) < .6 and k.kd != Insan.klip["otur"][0]: # ayaktakiler pencereye doner
			f = T.basis.x * float(q[2])
		k.x = w.x
		k.y = w.y
		k.z = w.z
		var L := maxf(sqrt(f.x * f.x + f.z * f.z), .01)
		k.ux = f.x / L
		k.uz = f.z / L
		k.uzak = u
		k.ed = fposmod(k.ed + dt / k.cds, 1.0)
		k.kis = Y.g_serin > .6
		ciz.append(k)
