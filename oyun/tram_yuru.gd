class_name TramYuru
extends RefCounted
## Tramvaylarin yuruyusu: sefer araligi, hiz, duraklar, kapilar, gecit isiklari ve makaslar.
## Hesap trafigin is parcacigindadir (Trafik._hesap), cizim ana dongudedir (goster).

const SX := -13200.0
const SZ := -12300.0
const HIO := 8
const LED := {"Gar": 32, "İbn-i Sina": 33, "Adliye": 34, "Burç Kavşağı": 35}
const FILO := {"T1": 17, "T2": 7, "T3": 8} # hattaki arac sayisi
const DURMA := 28.0 # sefer hesabinda bir duragin payi (sn)
const EN := 1.33 # yari en

enum {GIDER, DURDU, ACIK, KAPANIR, KALKAR}


class Rota:
	var no := 0
	var hat := ""
	var son := ""
	var n := 0
	var L := 0.0
	var P: PackedFloat32Array # 2 m'de bir x y z yatiklik
	var iz: PackedInt32Array # hangi ray parcasi
	var it: PackedFloat32Array # parcadaki yeri
	var hz: PackedFloat32Array # hiz siniri
	var og: PackedFloat32Array # gecitler ve makaslar
	var blk: PackedFloat32Array # ilk, adet, bas, son
	var nb := 0
	var dur: PackedFloat32Array # merkez, peron, yan, boy
	var nd := 0
	var seg: Array[PackedFloat32Array] = [] # s0, s1, parca, t0, yon
	var psg := {} # parca -> seg sirasi
	var ct: PackedFloat32Array # bastan beri gecen sure


class Tram:
	var no := 0
	var hat := ""
	var r := 0
	var s := 0.0 # burnun yeri (m)
	var v := 0.0
	var a := 0.0
	var boy := 29.2
	var tip := "tfs"
	var d := 0 # onundeki (ya da bulundugu) durak
	var hal := 0
	var t := 0.0 # bu halde gecen sure
	var bek := 18.0 # kapilarin acik kalacagi sure
	var binen := 0 # kapiya yuruyen yolcu
	var kap := 0.0
	var yan := 1.0
	var ters := false # surucu oteki uctaki kabinde
	var izin := 0.0
	var iz_t := 0.0
	var bl := 0
	var ok := -1 # girmesine izin verilen blok
	var fr := false # yavasliyor
	var tek := 0.0
	var uzak := 1e9
	var bdt := 0.0
	var acik := true # seferde
	var yeni := false
	var on: Tram = null
	var on_t := 0.0
	var eng := 1e9 # onundeki arac, bisiklet ya da yaya: uzaklik, hiz
	var eng_v := 0.0
	var eng_s := 0.0 # engel yuzunden bekleme
	var zil := 0.0
	var ar: TramArac = null
	var par: Array[Trafik.Arac] = []
	var ic: Array[Yaya.Kisi] = [] # vatman ve yolcular (tram_yolcu.gd)
	var dolu := .4 # doluluk
	var inen := 0
	var kapi := [] # perona acilan kapilar: x, z, perondaki yeri, taban
	var ziy := -1 # yolcu inip binen son durak


var rotalar: Array[Rota] = []
var tramlar: Array[Tram] = []
var tr: Trafik
var olay := [] # ses icin: [ad, yer]
var _olay := []
var kapali := {} # parca -> [t0, t1, ...] tramvayin kapattigi yerler
var sure_us := 0
var _kare := 0
var _rs := RandomNumberGenerator.new()
var _isgal: Array[PackedFloat32Array] = [] # raydakiler: parca, t, yari boy, hiz, temizleme suresi, tur
var _servis := true
var yolcu: TramYolcu
var _kat := 1
var _kalkis := {} # rota -> son kalkis saati
var _parca := [] # parca -> [n, y, kp]
var _kr := {} # 16 m kare -> [ilk, son]
var _krl: PackedInt32Array
var peron := [] # {ad, iz, yan, en, i0, i1, gir, bek, p}
var ana := [] # {ad, n, p, yu, w0, w1, tip, y, kp}


# ------------------------------------------------------------ kurulum
func kur(T: Tramvay, t: Trafik, senaryo := RID(), rasgele := false, kat := 1) -> bool: # kat: sinama icin sikca sefer
	tr = t
	_kat = kat
	if T.J.is_empty():
		return false
	TramArac.yukle()
	if rasgele:
		_rs.randomize()
	else:
		_rs.seed = 27
	for q: Dictionary in T.J.ana:
		var n := int(q.n)
		ana.append({"ad": q.ad, "n": n, "p": T._al(q.p, n * 8).to_float32_array(), "yu": T._al(q.yu, n * 4).to_float32_array(), "w0": T._al(q.w0, n * 4).to_float32_array(), "w1": T._al(q.w1, n * 4).to_float32_array(), "tip": T._al(q.tip, n), "y": T._al(q.y, n * 4).to_float32_array(), "kp": T._al(q.kp, n * 4).to_float32_array()})
	for q: Dictionary in T.J.per:
		var g := q.duplicate()
		g.p = T._al(q.p, int(q.n) * 20).to_float32_array()
		peron.append(g)
	var K: Array = T.J.kare
	var kk := T._al(K[2], int(K[0]) * 4).to_int32_array()
	var kb := T._al(K[3], int(K[0]) * 4 + 4).to_int32_array()
	_krl = T._al(K[4], int(K[1]) * 4).to_int32_array()
	for i in kk.size():
		_kr[kk[i]] = Vector2i(kb[i], kb[i + 1])
	for q: Dictionary in T.J.rota:
		var r := Rota.new()
		r.no = rotalar.size()
		r.hat = q.hat
		r.son = q.son
		r.n = int(q.n)
		r.L = (r.n - 1) * 2.0
		r.P = T._al(q.p, r.n * 16).to_float32_array()
		r.iz = T._al(q.iz, r.n * 4).to_int32_array()
		r.it = T._al(q.izt, r.n * 4).to_float32_array()
		r.hz = T._al(q.hz, r.n * 4).to_float32_array()
		r.og = T._al(q.og[1], int(q.og[0]) * HIO * 4).to_float32_array()
		r.nb = int(q.blk[0])
		r.blk = T._al(q.blk[1], r.nb * 16).to_float32_array()
		for d: Array in q.dur:
			r.dur.append_array([d[0], d[1], d[2], d[3]])
		r.nd = int(r.dur.size() / 4.0)
		_parcala(r)
		rotalar.append(r)
	_filo(senaryo)
	return true


func _parcala(r: Rota) -> void:
	var i := 0
	while i < r.n:
		var j := i
		while j + 1 < r.n and r.iz[j + 1] == r.iz[i]:
			j += 1
		if r.iz[i] >= 0 and j > i:
			r.psg[r.iz[i]] = r.seg.size()
			r.seg.append(PackedFloat32Array([i * 2.0, j * 2.0, r.iz[i], r.it[i], signf(r.it[j] - r.it[i])]))
		i = j + 1
	var t := 0.0
	var d := 0
	r.ct.resize(r.n)
	for k in r.n:
		r.ct[k] = t
		t += 2.0 / (r.hz[k] * .86)
		if d < r.nd and k * 2.0 >= r.dur[d * 4] + 14.5:
			t += DURMA
			d += 1


func _filo(senaryo: RID) -> void:
	var no := 0
	var du := 0
	for h: String in FILO:
		for i: int in int(FILO[h]) * _kat:
			var t := Tram.new()
			t.no = no
			t.hat = h
			t.tip = "duwag" if no % 8 in [2, 5, 7] else "tfs"
			t.boy = TramArac.boy(t.tip)
			var satir := 0
			if t.tip == "duwag":
				satir = 1 + du % 6
				du += 1
			if senaryo.is_valid():
				t.ar = TramArac.new()
				t.ar.kur(senaryo, t.tip, satir, (du if t.tip == "duwag" else 20 + no), 32)
				t.ar.gorunur(false)
			for q in 3:
				var a := Trafik.Arac.new()
				a.no = -(no * 3 + q) - 1
				a.hw = EN
				a.hl = float(TramArac.olcu[t.tip].uc) * .5 if q != 1 else float(TramArac.olcu[t.tip].orta)
				t.par.append(a)
			tramlar.append(t)
			no += 1
	dagit()


## Araclari hatlara esit araliklarla yay
func dagit() -> void:
	for h: String in FILO:
		var L: Array[Tram] = []
		for t in tramlar:
			if t.hat == h:
				L.append(t)
				t.acik = false
		var R: Array[Rota] = []
		for r in rotalar:
			if r.hat == h:
				R.append(r)
		var T0 := R[0].ct[-1] + 60.0
		var T1 := R[1].ct[-1] + 60.0
		var f := _rs.randf()
		for i in L.size():
			var u := (i + f) / L.size() * (T0 + T1)
			var r := R[0] if u < T0 else R[1]
			_yerlestir(L[i], r, minf(u - (0.0 if u < T0 else T0), r.ct[-1] - 40.0))
			_kalkis[r.no] = -1e9


func _yerlestir(t: Tram, r: Rota, u: float) -> void:
	for dene in 12:
		var i := clampi(r.ct.bsearch(u), 1, r.n - 1)
		t.r = r.no
		t.d = 0
		while t.d < r.nd - 1 and r.dur[t.d * 4] + t.boy * .5 < i * 2.0 - 1.0:
			t.d += 1
		var ds := r.dur[t.d * 4] + t.boy * .5
		t.s = clampf(i * 2.0, r.dur[0] + t.boy * .5, r.dur[r.nd * 4 - 4] + t.boy * .5)
		t.v = 0.0
		t.a = 0.0
		t.bl = 0
		t.ok = -1
		t.izin = t.s
		t.ters = false
		if absf(t.s - ds) < 2.5: # durakta
			t.s = ds
			t.hal = ACIK
			t.kap = 1.0
			t.t = _rs.randf_range(0.0, 10.0)
			t.bek = 18.0
			t.yan = r.dur[t.d * 4 + 2]
		else:
			t.hal = GIDER
			t.kap = 0.0
			t.v = r.hz[i] * .8
		if _yer_bos(t):
			break
		u += 9.0
		if u > r.ct[-1] - 30.0:
			u = _rs.randf_range(20.0, r.ct[-1] * .8)
	t.acik = true
	_yer(t)


func _yer_bos(t: Tram) -> bool: # baska tramvayla ust uste ya da ayni makasta degil
	var r := rotalar[t.r]
	for o in tramlar:
		if o == t or not o.acik:
			continue
		var q := _kuyruk(r, o)
		if q > -1e8 and q - t.s < 40.0 and q + o.boy - (t.s - t.boy) > -40.0:
			return false
	for i in int(r.og.size() / float(HIO)):
		var k := i * HIO
		if r.og[k + 2] == 1.0 and r.og[k] < t.s and r.og[k + 1] > t.s - t.boy and not _bos(t, int(r.og[k + 3]), r.og[k + 4], r.og[k + 5]):
			return false
	return true


func sil() -> void:
	for t in tramlar:
		if t.ar:
			t.ar.sil()


# ------------------------------------------------------------ yol bilgisi
func yol(r: Rota, s: float) -> Array: # [yer, yukari]
	var f := clampf(s * .5, 0.0, r.n - 1.001)
	var i := int(f)
	var u := f - i
	i *= 4
	var P := r.P
	var dx := P[i + 4] - P[i]
	var dz := P[i + 6] - P[i + 2]
	var L := maxf(sqrt(dx * dx + dz * dz), .001)
	var e := lerpf(P[i + 3], P[i + 7], u)
	return [Vector3(P[i] + dx * u, lerpf(P[i + 1], P[i + 5], u), P[i + 2] + dz * u), Vector3(dz / L * e, 1.0, -dx / L * e)]


func _hiz(r: Rota, s: float) -> float:
	var f := clampf(s * .5, 0.0, r.n - 1.001)
	var i := int(f)
	return lerpf(r.hz[i], r.hz[i + 1], f - i)


func _kuyruk(r: Rota, o: Tram) -> float: # o'nun kuyrugu r hattinin neresinde; ayni rayda ve yonde degilse -1e9
	var sk := maxf(o.s - o.boy, 0.0)
	if o.r == r.no:
		return sk
	var q := rotalar[o.r]
	var i := mini(int(sk * .5), q.n - 2)
	var p := q.iz[i]
	if p < 0 or not r.psg.has(p):
		return -1e9
	var g: PackedFloat32Array = r.seg[r.psg[p]]
	if q.iz[i + 1] == p and signf(q.it[i + 1] - q.it[i]) != g[4]:
		return -1e9
	var s := g[0] + (q.it[i] - g[3]) * 2.0 * g[4] + sk - i * 2.0
	return s if s > g[0] - 2.0 and s < g[1] + 2.0 else -1e9


## Noktanin yakinindaki raylar: [parca, t, yanal (sagda arti)] ucluleri
func ray_bul(x: float, z: float, R: float) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	var h := int((x - SX) * .0625) * 4096 + int((z - SZ) * .0625)
	if not _kr.has(h):
		return o
	var b: Vector2i = _kr[h]
	for q in range(b.x, b.y):
		var k := _krl[q] >> 14
		var i := _krl[q] & 16383
		var p: PackedFloat32Array = ana[k].p
		var ax := p[i * 2]
		var az := p[i * 2 + 1]
		var vx := p[i * 2 + 2] - ax
		var vz := p[i * 2 + 3] - az
		var LL := maxf(vx * vx + vz * vz, .0001)
		var t := ((x - ax) * vx + (z - az) * vz) / LL
		if t < 0.0 or t >= 1.0:
			continue
		var y := (-(x - ax) * vz + (z - az) * vx) / sqrt(LL)
		if absf(y) <= R:
			o.append_array([k, i + t, y])
	return o


## (x0, z0) - (x1, z1) dogrusunun kestigi raylar: [dogrudaki yeri 0..1, parca, t, kesisme acisinin sinusu]; yalniz yerdeki gecitler
func kes(x0: float, z0: float, y0: float, x1: float, z1: float, y1: float) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	var i0 := int((minf(x0, x1) - SX) * .0625)
	var i1 := int((maxf(x0, x1) - SX) * .0625)
	var j0 := int((minf(z0, z1) - SZ) * .0625)
	var j1 := int((maxf(z0, z1) - SZ) * .0625)
	var ex := x1 - x0
	var ez := z1 - z0
	for a in range(i0, i1 + 1):
		for b in range(j0, j1 + 1):
			if not _kr.has(a * 4096 + b):
				continue
			var r: Vector2i = _kr[a * 4096 + b]
			for q in range(r.x, r.y):
				var k := _krl[q] >> 14
				var i := _krl[q] & 16383
				var p: PackedFloat32Array = ana[k].p
				var ax := p[i * 2]
				var az := p[i * 2 + 1]
				var dx := p[i * 2 + 2] - ax
				var dz := p[i * 2 + 3] - az
				var D := ex * dz - ez * dx
				if absf(D) < .0001:
					continue
				var u := ((ax - x0) * dz - (az - z0) * dx) / D
				var w := ((ax - x0) * ez - (az - z0) * ex) / D
				if u < 0.0 or u >= 1.0 or w < 0.0 or w >= 1.0:
					continue
				if y0 < 1e8 and absf(lerpf(y0, y1, u) - float(ana[k].y[i])) > 2.0:
					continue
				if y0 > 1e8 and not (int(ana[k].tip[i]) in [1, 2]): # yaya yolu: yalniz duz gecitler (ust ve alt gecit sayilmaz)
					continue
				var var_ := false
				for c in range(0, o.size(), 4):
					if int(o[c + 1]) == k and absf(o[c + 2] - i - w) < .3:
						var_ = true
				if not var_:
					o.append_array([u, k, i + w, absf(D) / maxf(sqrt((ex * ex + ez * ez) * (dx * dx + dz * dz)), .0001)])
	if o.size() > 4: # sirala
		var L := []
		for c in range(0, o.size(), 4):
			L.append([o[c], o[c + 1], o[c + 2], o[c + 3]])
		L.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
		o.clear()
		for c: Array in L:
			o.append_array(c)
	return o


## Yatagin ya da peronun araziye gore yuksekligi (yayalar icin); yatakta degilse 0
func yatak_y(x: float, z: float) -> float:
	return yatak(x, z).x


## Ayagin altindaki yatak: x yerden yukseklik (yoksa 0), y tabliyenin mutlak kotu (yerde -1e9), z yuzey (0 yola gomulu, 1 parke, 2 cim)
func yatak(x: float, z: float, ayak := INF) -> Vector3:
	var q := ray_bul(x, z, 6.2)
	var h := 0.0
	var tab := -1e9
	var yuz := 0
	for c in range(0, q.size(), 3):
		var k := int(q[c])
		var A: Dictionary = ana[k]
		var i := int(q[c + 1])
		var u := q[c + 1] - i
		if float(A.kp[i]) > -1e6: # koprude yatak tabliyenin ustunde
			var kp := lerpf(A.kp[i], A.kp[i + 1] if float(A.kp[i + 1]) > -1e6 else A.kp[i], u)
			if ayak == INF or absf(kp - ayak) > 1.6:
				continue
			tab = kp
		var y := q[c + 2]
		var yu := lerpf(A.yu[i], A.yu[i + 1], u)
		var ic := minf(float(A.w0[i]) - y, float(A.w1[i]) + .1 + y)
		if ic > -.05:
			h = maxf(h, yu * smoothstep(-.05, .05, ic))
			yuz = [2, 0, 1, 1][int(A.tip[i])]
		for p: Dictionary in peron:
			if int(p.iz) != k or q[c + 1] < float(p.i0) or q[c + 1] > float(p.i1):
				continue
			var o := y * (1.0 if p.yan else -1.0) - 1.22
			if o < -.05 or o > float(p.en) + .05:
				continue
			var e := .28
			if p.gir[0]:
				e = minf(e, lerpf(.015, .28, clampf((q[c + 1] - float(p.i0)) / 2.5, 0.0, 1.0)))
			if p.gir[1]:
				e = minf(e, lerpf(.015, .28, clampf((float(p.i1) - q[c + 1]) / 2.5, 0.0, 1.0)))
			h = maxf(h, yu + e * smoothstep(-.05, .05, minf(o, float(p.en) - o)))
			yuz = 1
	return Vector3(h, tab, yuz)


## Her duragin ortasi: x ve z toplami, peron sayisi (kus bakisindaki yer adlari icin)
func duraklar() -> Dictionary:
	var d := {}
	for p: Dictionary in peron:
		var P: PackedFloat32Array = ana[int(p.iz)].p
		var i := (int(p.i0) + int(p.i1)) >> 1
		var y: Vector3 = d.get(p.ad, Vector3.ZERO)
		d[p.ad] = y + Vector3(P[i * 2], P[i * 2 + 1], 1.0)
	return d


func durak_adi(x: float, z: float) -> String: # bisiklet hangi duragin yaninda
	var g := Vector2(x, z)
	for p: Dictionary in peron:
		var P: PackedFloat32Array = ana[int(p.iz)].p
		var a := int(p.i0) * 2
		var b := int(p.i1) * 2
		if g.distance_squared_to(Geometry2D.get_closest_point_to_segment(g, Vector2(P[a], P[a + 1]), Vector2(P[b], P[b + 1]))) < 196.0:
			return p.ad
	return ""


func kapali_mi(k: int, t: float) -> bool: # bu rayda tramvay var ya da gelmek uzere mi
	if not kapali.has(k):
		return false
	var q: PackedFloat32Array = kapali[k]
	for i in range(0, q.size(), 2):
		if t > q[i] and t < q[i + 1]:
			return true
	return false


# ------------------------------------------------------------ is parcaciginda, her karede arabalardan once
func hesap(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_kare += 1
	if _kare % 60 == 1:
		_sefer()
	_dolu()
	for t in tramlar:
		if not t.acik:
			continue
		t.bdt += dt
		if t.uzak > 900.0 and (_kare + t.no) % 5 != 0:
			continue
		var d := t.bdt
		t.bdt = 0.0
		_adim(t, d)
		_yer(t)
	_yayin()
	sure_us = Time.get_ticks_usec() - t0


## Gece yarisindan sonra sefer yok: araclar son durakta ya da gozden uzakta cekilir, sabah yeniden dagilir
func _sefer() -> void:
	var h := tr.g_saat
	var ac := h >= 5.75 or h < .5
	if ac and not _servis:
		dagit()
	_servis = ac
	if ac:
		return
	for t in tramlar:
		if t.acik and (t.uzak > 700.0 or (t.hal == ACIK and t.d == 0 and t.uzak > 160.0)):
			t.acik = false
			t.yeni = true


## Raylarin ustundekiler: arabalar, bisiklet, yayalar
func _dolu() -> void:
	_isgal.clear()
	for a in tr.araclar:
		for c in range(0, a.ray.size(), 4):
			var S := a.ray[c]
			var w := a.ray[c + 3] - .25
			if a.s + a.hl + maxf(a.v * .6, .2) > S - w and a.s - a.hl < S + w:
				_isgal.append(PackedFloat32Array([floorf(a.ray[c + 1]), a.ray[c + 2], a.hw + .4 + clampf(w - 1.65, 0.0, 7.0) * .8, 0.0, (S + w - a.s + a.hl) / maxf(a.v, .05), 0.0]))
	if tr.g_bis[5] > 0.0:
		var q := ray_bul(tr.g_bis[0], tr.g_bis[1], 3.4)
		for c in range(0, q.size(), 3):
			var A: Dictionary = ana[int(q[c])]
			var i := int(q[c + 1])
			if absf(float(A.y[i]) - tr.g_bis[2]) > 2.0:
				continue
			var p: PackedFloat32Array = A.p
			var g := Vector2(p[i * 2 + 2] - p[i * 2], p[i * 2 + 3] - p[i * 2 + 1]).normalized()
			var ile := tr.g_bis[3] * g.x + tr.g_bis[4] * g.y
			var yan := -tr.g_bis[3] * g.y + tr.g_bis[4] * g.x
			var y := q[c + 2]
			if absf(y) > 1.75 and (absf(y + yan * 1.3) > 1.75 and signf(y) == signf(y + yan * 1.3)): # yanindan geciyor
				continue
			var te := 1e9 if absf(yan) < .3 else (1.8 + y * signf(yan) * -1.0) / absf(yan)
			_isgal.append(PackedFloat32Array([q[c], q[c + 1], .9, ile, te, 1.0]))
	if tr.yaya:
		for k in tr.yaya.yolda:
			for g: Array in k.gec:
				if g.size() < 7 or k.s < float(g[0]) + .3 or k.s > float(g[1]) - .2:
					continue
				var R: PackedFloat32Array = g[6]
				for c in range(0, R.size(), 3):
					if k.s > R[c] - 1.9 and k.s < R[c] + 1.8:
						_isgal.append(PackedFloat32Array([R[c + 1], R[c + 2], .4, 0.0, (R[c] + 1.8 - k.s) / maxf(k.v, .1), 2.0]))


func _adim(t: Tram, dt: float) -> void:
	var r := rotalar[t.r]
	var ds := r.dur[t.d * 4] + t.boy * .5
	t.t += dt
	match t.hal:
		GIDER:
			_git(t, r, ds, dt)
		DURDU:
			t.v = 0.0
			t.a = 0.0
			if t.t > .8:
				if t.kap == 0.0 and t.uzak < 90.0:
					_olay.append(["tram_kapi", _kapi_yer(t)])
				t.kap = minf(t.kap + dt / 1.5, 1.0)
				if t.kap >= 1.0:
					t.hal = ACIK
					t.t = 0.0
		ACIK:
			if t.d == r.nd - 1: # son durak: yolcu iner, surucu oteki kabine gecer
				if t.t > 14.0:
					_don(t)
				return
			if t.t < t.bek or (t.binen > 0 and t.t < t.bek + 16.0):
				return
			if t.d == 0 and tr.saat_s - float(_kalkis.get(t.r, -1e9)) < _aralik(r) and t.t < 420.0:
				return
			if not _servis and t.d == 0:
				return
			t.iz_t -= dt
			if t.iz_t > 0.0:
				return
			t.iz_t = .3
			t.ok = -1
			if _izin(t, r, ds, r.dur[t.d * 4 + 4] + t.boy * .5) < t.s + 9.0 and t.t < t.bek + 40.0: # onu kapali: kapilar acik bekler
				return
			t.hal = KAPANIR
			t.t = 0.0
			if t.uzak < 90.0:
				_olay.append(["tram_uyari", _kapi_yer(t)])
		KAPANIR:
			if t.t > 1.1 and t.t - dt <= 1.1 and t.uzak < 90.0:
				_olay.append(["tram_kapi", _kapi_yer(t)])
			if t.t > 1.1:
				t.kap = maxf(t.kap - dt / 1.7, 0.0)
				if t.kap <= 0.0:
					t.hal = KALKAR
					t.t = 0.0
		KALKAR:
			if t.t > .9:
				if t.d == 0:
					_kalkis[t.r] = tr.saat_s
				t.hal = GIDER
				t.t = 0.0
				t.d += 1
				t.ok = -1
				t.iz_t = 0.0
				t.on_t = 0.0


func _aralik(r: Rota) -> float: # ayni hatta iki kalkis arasi
	var e := r.no ^ 1
	return .82 * (r.ct[-1] + rotalar[e].ct[-1] + 120.0) / float(int(FILO[r.hat]) * _kat)


func _don(t: Tram) -> void: # ayni rayda geri doner: burun oteki uca gecer
	var r := rotalar[t.r]
	t.r = t.r ^ 1
	t.s = r.L - t.s + t.boy
	t.d = 0
	t.ters = not t.ters
	t.bl = 0
	t.ok = -1
	t.izin = t.s
	t.on = null
	t.t = 0.0
	t.bek = _rs.randf_range(26.0, 44.0)
	t.yan = rotalar[t.r].dur[2]


func _kapi_yer(t: Tram) -> Vector3:
	var p: Array = yol(rotalar[t.r], t.s - t.boy * .5)
	return (p[0] as Vector3) + Vector3(0, 1.6, 0)


func _git(t: Tram, r: Rota, ds: float, dt: float) -> void:
	t.iz_t -= dt
	if t.iz_t <= 0.0:
		t.iz_t = .2
		t.izin = _izin(t, r, ds, ds)
	t.on_t -= dt
	if t.on_t <= 0.0:
		t.on_t = 1.0
		_on_bul(t, r)
	var v := t.v
	var a := 1.05 if v < 6.0 else 6.3 / v
	var vs := _hiz(r, t.s + v * .3)
	if v > vs:
		a = clampf((vs - v) * 1.6, -1.25, 0.0)
	else:
		a = minf(a, (vs - v) * 1.4)
	var acil := false
	a = minf(a, _yavas(t, v, minf(t.izin, ds) - t.s, 0.0))
	if t.on:
		var g := _kuyruk(r, t.on) - t.s
		if g > -5.0:
			a = minf(a, _yavas(t, v, g - 4.0, t.on.v))
	if t.uzak < 560.0:
		if (_kare + t.no) % 2 == 0:
			_engel(t, r, v)
		if t.eng < 1e8:
			t.eng -= (v - t.eng_v) * dt
			var b := v * v - t.eng_v * t.eng_v
			b = b / (2.0 * maxf(t.eng - 1.6, .05)) if b > 0.0 else 0.0
			if t.eng < 1.6 and v < .2:
				a = minf(a, 0.0)
			elif b > .7:
				a = minf(a, -minf(b * 1.05, 2.9))
				acil = b > 1.3
			elif b > .35 or t.eng < 6.0:
				a = minf(a, .0 if t.eng < 6.0 else .2)
			t.eng_s = t.eng_s + dt if v < .3 else 0.0
			t.zil -= dt
			if t.zil <= 0.0 and t.uzak < 260.0 and t.eng < 70.0 and (b > .45 or v < .3):
				t.zil = 1.7 if acil else 3.4
				_olay.append(["zil", (yol(r, t.s)[0] as Vector3) + Vector3(0, 1.0, 0)])
		else:
			t.eng_s = 0.0
	else:
		t.eng = 1e9
		t.eng_s = 0.0
	t.a = move_toward(t.a, a, dt * (6.0 if acil else 1.7))
	if v < .02 and a <= 0.0:
		t.a = 0.0
	t.v = maxf(v + t.a * dt, 0.0)
	var kal := minf(t.izin, ds) - t.s
	if kal < .12 or (kal < .7 and t.v < .12):
		t.v = 0.0
		t.a = 0.0
	t.s += t.v * dt
	t.tek = fposmod(t.tek + t.v * dt / .33, TAU)
	if absf(ds - t.s) < .75 and t.v < .13:
		t.v = 0.0
		t.a = 0.0
		t.hal = DURDU
		t.t = 0.0
		t.yan = r.dur[t.d * 4 + 2]
		t.bek = _rs.randf_range(15.0, 24.0)
		t.fr = false
		t.ok = -1
		t.izin = t.s


## d metre ileride vo hizina inmek icin izin verilen ivme; once isletme freni, sonra gerektigi kadar
func _yavas(t: Tram, v: float, d: float, vo: float) -> float:
	if d <= .05:
		return -2.0 if v > vo + .05 else 0.0
	var b := (v * v - vo * vo) / (2.0 * d)
	if b >= .86 or (t.fr and b > .45 and v > .5):
		t.fr = true
		return -minf(b * 1.01, 2.7)
	if b > .52:
		return 0.0
	if b < .3:
		t.fr = false
	if d < 9.0 and v > sqrt(1.2 * d):
		return 0.0
	return 9.0


func _on_bul(t: Tram, r: Rota) -> void:
	var m := 220.0
	t.on = null
	for o in tramlar:
		if o == t or not o.acik or (o.r != t.r and absf(o.par[0].x - t.par[0].x) + absf(o.par[0].z - t.par[0].z) > 420.0):
			continue
		var g := _kuyruk(r, o) - t.s
		if g > -3.0 and g < m:
			m = g
			t.on = o


## Raydaki en yakin engel
func _engel(t: Tram, r: Rota, v: float) -> void:
	var m := v * v / 1.5 + 14.0
	var ev := 0.0
	var var_ := false
	for q in _isgal:
		var p := int(q[0])
		if not r.psg.has(p):
			continue
		var g: PackedFloat32Array = r.seg[r.psg[p]]
		var s := g[0] + (q[1] - g[3]) * 2.0 * g[4]
		if s < g[0] - 1.0 or s > g[1] + 1.0:
			continue
		var d := s - q[2] - t.s
		if d < -1.5 or d > m:
			continue
		if q[5] != 1.0 or q[4] < 1e8: # geciyor: tramvay varmadan cikacaksa sorun yok
			if d > 3.0 and q[4] < d / maxf(v, 1.0) - .8:
				continue
		m = d
		ev = maxf(q[3] * g[4], 0.0)
		var_ = true
	t.eng = m if var_ else 1e9
	t.eng_v = ev


# ------------------------------------------------------------ izin: gecitler ve makaslar
## Burnun gidebilecegi en uzak yer. ds: simdi hesaba katilacak durak, dt_: bir sonraki
func _izin(t: Tram, r: Rota, ds: float, dt_: float) -> float:
	var hedef := t.s + t.v * t.v / 1.7 + 30.0
	hedef = minf(hedef, dt_ if t.hal != GIDER else ds)
	var sinir := dt_ if t.hal != GIDER else ds
	var i := t.bl
	while i < r.nb and r.blk[i * 4 + 3] <= t.s:
		i += 1
	t.bl = i
	while i < r.nb:
		var b0 := r.blk[i * 4 + 2]
		if b0 - 3.0 >= hedef:
			break
		var kal := b0 - 3.0 - t.s
		if not (t.ok >= i and kal < t.v * t.v / 3.0 + .4) and not _blok(t, r, i, sinir):
			t.ok = mini(t.ok, i - 1) # izin geri alindi: durus cizgisine gelince "artik duramaz" sayilmaz
			return maxf(b0 - 3.0, t.s)
		t.ok = maxi(t.ok, i)
		hedef = minf(maxf(hedef, r.blk[i * 4 + 3] + 1.0), sinir)
		i += 1
	return hedef


func _blok(t: Tram, r: Rota, i: int, sinir: float) -> bool:
	var a := int(r.blk[i * 4])
	for j in range(a, a + int(r.blk[i * 4 + 1])):
		var k := j * HIO
		var s0 := r.og[k]
		var s1 := r.og[k + 1]
		if s1 <= t.s or s0 + 1.0 < t.s or s0 >= sinir: # gecildi, icinde ya da duraktan sonra
			continue
		if r.og[k + 2] == 1.0:
			if not _bos(t, int(r.og[k + 3]), r.og[k + 4], r.og[k + 5]):
				return false
		elif r.og[k + 3] > 0.0 and not _yesil(t, r.og, k, s0 - t.s, minf(s1 + t.boy, sinir) + 1.0 - t.s):
			return false
	return true


func _bos(t: Tram, b: int, b0: float, b1: float) -> bool: # b hattinin [b0, b1] arasinda baska tramvay yok
	for o in tramlar:
		if o != t and o.acik and o.r == b and o.s - o.boy - 1.0 < b1 and maxf(o.s, o.izin) > b0:
			return false
	return true


func _yesil(t: Tram, og: PackedFloat32Array, k: int, m: float, d: float) -> bool: # m sonra gecide varip d'de kuyrugu cikaracak kadar yesil var mi
	var P := og[k + 3]
	var r := rotalar[t.r]
	var ta := maxf(_varis(r, t.s, t.v, maxf(m, 0.0), true) - .7, 0.0) # en erken varis
	var tb := _varis(r, t.s, t.v, d, false) + 1.2 # en gec cikis
	for w in 2:
		var u := og[k + 5 + w * 2]
		if u > 0.0 and fposmod(tr.saat_s + ta - og[k + 4 + w * 2], P) + tb - ta < u:
			return true
	return false


func _varis(r: Rota, s: float, v: float, d: float, hizli: bool) -> float: # hattin hiz sinirlariyla d metre kac saniye surer
	var t := 0.0
	var y := 0.0
	var i := int(s * .5)
	while y < d and i < r.n - 1:
		var u := minf(2.0, d - y)
		var w := minf(sqrt(v * v + 2.2 * u), 12.6) if hizli else clampf(minf(sqrt(v * v + 1.6 * u), r.hz[i]), .3, 10.5)
		t += u / maxf((v + w) * .5, .3)
		v = w
		y += u
		i += 1
	return t


# ------------------------------------------------------------ sonuclar
func _yer(t: Tram) -> void:
	var r := rotalar[t.r]
	if t.ar:
		if t.ters:
			var c := 2.0 * t.s - t.boy
			t.ar.koy(func(q: float) -> Array: return yol(r, c - q), t.s)
		else:
			t.ar.koy(func(q: float) -> Array: return yol(r, q), t.s)
	t.yeni = true
	var uc := t.par[0].hl
	var ort := t.par[1].hl
	for i in 3:
		var a := t.par[i]
		var m := t.s - (uc if i == 0 else (uc * 2.0 + ort if i == 1 else uc * 3.0 + ort * 2.0))
		var p: Array = yol(r, m)
		var e: Vector3 = p[0]
		var on: Vector3 = yol(r, m + minf(a.hl, 4.0))[0]
		var ar: Vector3 = yol(r, m - minf(a.hl, 4.0))[0]
		var d := Vector2(on.x - ar.x, on.z - ar.z).normalized()
		a.x = (on.x + ar.x) * .5
		a.z = (on.z + ar.z) * .5
		a.y = e.y
		a.ux = d.x
		a.uz = d.y
		a.v = t.v
	t.uzak = Vector3(t.par[1].x - tr.g_goz.x, t.par[1].y - tr.g_goz.y, t.par[1].z - tr.g_goz.z).length()


func _yayin() -> void:
	var K := {}
	for t in tramlar:
		if not t.acik or t.uzak > 1000.0:
			continue
		var r := rotalar[t.r]
		var s0 := t.s - t.boy - 1.2
		var s1 := t.s + 1.5
		if t.hal == GIDER and t.eng_s < 3.0:
			s1 = maxf(s1, t.izin)
			for i in range(t.bl, r.nb): # yesili henuz yanmamis gecit arabalara acik kalir
				if r.blk[i * 4 + 2] > s1:
					break
				var a := int(r.blk[i * 4])
				for j in range(a, a + int(r.blk[i * 4 + 1])):
					var k := j * HIO
					if r.og[k + 2] == 0.0 and r.og[k + 3] > 0.0 and r.og[k] > t.s + 1.0 and r.og[k] < s1 and not _acilir(r.og, k):
						s1 = r.og[k] - 1.0
		for i in 3: # arabalar icin engel kutulari
			var a := t.par[i]
			var h := int((a.x - SX) * .0625) * 4096 + int((a.z - SZ) * .0625)
			if tr._hucre.has(h):
				(tr._hucre[h] as Array).append(a)
			else:
				tr._hucre[h] = [a]
		for g in r.seg:
			var a := maxf(s0, g[0] - 1.0)
			var b := minf(s1, g[1] + 1.0)
			if b <= a:
				continue
			var ta := g[3] + (a - g[0]) * .5 * g[4]
			var tb := g[3] + (b - g[0]) * .5 * g[4]
			var p := int(g[2])
			var q: PackedFloat32Array = K.get(p, PackedFloat32Array())
			q.append_array([minf(ta, tb), maxf(ta, tb)])
			K[p] = q
	kapali = K


func _acilir(og: PackedFloat32Array, k: int) -> bool: # tramvayin yesili yandi ya da 2.5 sn icinde yanacak
	for w in 2:
		if og[k + 5 + w * 2] > 0.0 and fposmod(tr.saat_s + 2.5 - og[k + 4 + w * 2], og[k + 3]) < og[k + 5 + w * 2] + 2.5:
			return true
	return false


# ------------------------------------------------------------ ana dongude, hesap bittikten sonra
func goster() -> void:
	olay.append_array(_olay)
	_olay.clear()
	if olay.size() > 24:
		olay.clear()
	for t in tramlar:
		if not t.yeni or t.ar == null:
			continue
		t.yeni = false
		var gor := t.acik and t.uzak < 2650.0
		if gor != t.ar.gor:
			t.ar.gorunur(gor)
		if not gor:
			continue
		t.ar.led = LED[rotalar[t.r].son]
		t.ar.golge(t.uzak < (46.0 if t.ar.gyak else 40.0))
		var sag := t.kap if (t.yan > 0.0) != t.ters else 0.0
		t.ar.yaz(t.kap - sag, sag, 1.0, -t.tek if t.ters else t.tek, t.a < -.35 or t.v < .1, t.ters)


## Sinama: hatta bir tramvayi istenen yere koyar. durak >= 0: o durakta kapilari acik; yoksa s metresinde
func koy(rota: int, s: float, durak := -1, sure := 3.0, hiz := 0.0) -> Tram:
	var r := rotalar[rota]
	var t: Tram = null
	var hs := r.dur[durak * 4] + 14.6 if durak >= 0 else s
	for o in tramlar: # ayni yerde baskasi varsa uzaga alinir; o hattin en uzaktaki araci gelir
		var g := _kuyruk(r, o)
		if o.acik and g > hs - 130.0 and g < hs + 60.0 and o.uzak > 0.0:
			_yerlestir(o, rotalar[o.r], _rs.randf_range(30.0, rotalar[o.r].ct[-1] - 60.0))
	for o in tramlar:
		if o.hat == r.hat and (t == null or o.uzak > t.uzak):
			t = o
	t.acik = true
	t.r = rota
	t.ters = false
	t.s = r.dur[durak * 4] + t.boy * .5 if durak >= 0 else s
	t.d = maxi(durak, 0)
	if durak < 0:
		while t.d < r.nd - 1 and r.dur[t.d * 4] + t.boy * .5 < t.s - 1.0:
			t.d += 1
	t.hal = ACIK if durak >= 0 else GIDER
	t.kap = 1.0 if durak >= 0 else 0.0
	t.t = sure
	t.bek = 20.0
	t.yan = r.dur[t.d * 4 + 2]
	t.v = hiz
	t.a = 0.0
	t.bl = 0
	t.ok = -1
	t.izin = t.s
	t.on = null
	_yer(t)
	t.uzak = 0.0
	t.ziy = -1
	return t
