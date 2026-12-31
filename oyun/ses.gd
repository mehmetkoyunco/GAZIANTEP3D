class_name Ses
extends Node3D
## Oyunun sesleri: yagmur, gok gurultusu, ruzgar, sehir ugultusu, kuslar, kalabalik, carsidaki cekicler, bisiklet ve yakindaki araclar.
## Hepsi araclar/15_ses.py ile sifirdan uretildi (veri/ses.bin). Pencere one gelmiyorsa ya da ses kapaliysa hicbir sey calmaz.

const V := "res://veri/ses.bin"
const YUVA := 6 # ayni anda motoru duyulan arac
const TRAM := [["tram_ray", 7.5], ["tram_motor", 6.0], ["tram_dur", 4.0], ["tram_ciyak", 8.0]] # yakindaki tramvayin surekli sesleri: ad, 1 birim uzaklik
const DONGU := ["yagmur", "saganak", "ruzgar", "sehir", "kus", "cekirge", "kalabalik", "cekicler", "teker", "teker_islak", "zincir", "gobek", "fren"]
const BIS := ["teker", "teker_islak", "zincir", "gobek", "fren"]
const VITES := [0.0, 14.0, 27.0, 43.0, 62.0, 90.0, 200.0] # km/sa

var akis := {}
var cal := {}
var kaz := {} # ad -> simdiki guc
var hed := {} # ad -> [guc, perde]
var duzey := .7 # menudeki ayar 0..1
var sus := false
var menu := false
var odak := true
var bilgi := {}
var _yuva := [] # [arac, motor, lastik, motor gucu, lastik gucu, son hiz, islak]
var _gok := [] # bekleyen gok gurultuleri: [kalan sn, ad, guc]
var _tek := [] # tek seferlik sesler
var _tek3 := []
var _tram := [] # [tramvay, 4 calar, 4 guc]
var _tram1 := [] # gong, kapi, uyari
var _cek := [] # bakircilarin cekic vuruslari
var _cek_no := 0
var _usta := 0.0
var _ana := 0.0
var _say := 0.0
var _insan := 0.0
var _simsek := 0.0
var _ara := 0.0
var _sars := 0.0
var _korna := 12.0
var _uzak_korna := 20.0
var _bekle := {}
var _yanki: AudioEffectReverb
var _hiz0 := 0.0
var _krank := 0.0
var _ku := 0.0
var _kp := Vector3.ZERO
var _rs := RandomNumberGenerator.new()


func _ready() -> void:
	var f := FileAccess.open(V, FileAccess.READ)
	if f == null:
		return
	var n := f.get_32()
	var J: Dictionary = JSON.parse_string(f.get_buffer(n).get_string_from_utf8())
	var bas := f.get_position()
	for ad: String in J:
		var q: Array = J[ad]
		f.seek(bas + int(q[0]))
		var a := AudioStreamWAV.new()
		a.format = AudioStreamWAV.FORMAT_16_BITS
		a.mix_rate = int(q[2])
		a.stereo = int(q[3]) == 2
		a.data = f.get_buffer(int(q[1]))
		if int(q[4]) == 1:
			a.loop_mode = AudioStreamWAV.LOOP_FORWARD
			a.loop_end = int(int(q[1]) / (2.0 * int(q[3])))
		akis[ad] = a
	if AudioServer.get_bus_index("Dis") < 0:
		AudioServer.add_bus()
		var k := AudioServer.bus_count - 1
		AudioServer.set_bus_name(k, "Dis")
		AudioServer.set_bus_send(k, "Master")
		_yanki = AudioEffectReverb.new() # tunelde
		_yanki.room_size = .82
		_yanki.damping = .45
		_yanki.wet = .38
		_yanki.dry = .85
		_yanki.spread = .9
		AudioServer.add_bus_effect(k, _yanki)
		AudioServer.set_bus_effect_enabled(k, 0, false)
		var l := AudioEffectHardLimiter.new()
		l.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, l)
	AudioServer.set_bus_volume_db(0, -80.0)
	for ad: String in DONGU:
		var c := AudioStreamPlayer.new()
		c.stream = akis[ad]
		c.bus = "Dis"
		add_child(c)
		cal[ad] = c
		kaz[ad] = 0.0
		hed[ad] = [0.0, 1.0]
	for i in YUVA:
		var y := [null]
		for k in 2:
			var c := AudioStreamPlayer3D.new()
			c.bus = "Dis"
			c.unit_size = 4.2 if k == 0 else 5.0
			c.max_distance = 95.0
			c.max_db = 3.0
			c.attenuation_filter_cutoff_hz = 7000.0
			c.attenuation_filter_db = -16.0
			add_child(c)
			y.append(c)
		_yuva.append(y + [0.0, 0.0, 0.0, false])
	if akis.has("tram_ray"):
		for i in 2:
			var P := []
			for q: Array in TRAM:
				var c := AudioStreamPlayer3D.new()
				c.bus = "Dis"
				c.stream = akis[q[0]]
				c.unit_size = q[1]
				c.max_distance = 170.0
				c.max_db = 3.0
				c.attenuation_filter_cutoff_hz = 6000.0
				c.attenuation_filter_db = -16.0
				add_child(c)
				P.append(c)
			_tram.append([null, P, PackedFloat32Array([0, 0, 0, 0])])
		for i in 5:
			var c := AudioStreamPlayer3D.new()
			c.bus = "Dis"
			c.max_distance = 260.0
			c.attenuation_filter_cutoff_hz = 7000.0
			add_child(c)
			_tram1.append(c)
	for i in 3:
		var c := AudioStreamPlayer.new()
		c.bus = "Dis"
		add_child(c)
		_tek.append(c)
	for i in 3:
		var c := AudioStreamPlayer3D.new()
		c.bus = "Dis"
		c.unit_size = 7.0
		c.max_distance = 220.0
		c.attenuation_filter_cutoff_hz = 5000.0
		add_child(c)
		_tek3.append(c)
	for i in 12:
		var c := AudioStreamPlayer3D.new()
		c.bus = "Dis"
		c.unit_size = 3.2
		c.max_distance = 60.0
		c.max_db = 0.0
		c.attenuation_filter_cutoff_hz = 6500.0
		c.attenuation_filter_db = -14.0
		add_child(c)
		_cek.append(c)


func _notification(n: int) -> void:
	if n == NOTIFICATION_APPLICATION_FOCUS_OUT:
		odak = false
	elif n == NOTIFICATION_APPLICATION_FOCUS_IN:
		odak = true


func _process(dt: float) -> void:
	if akis.is_empty():
		return
	var h := 0.0 if sus or not odak else duzey * duzey * (.30 if menu else 1.0)
	_ana = move_toward(_ana, h, dt * (2.5 if h < _ana else 1.2))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(_ana, .0001)))
	AudioServer.set_bus_mute(0, _ana < .0005)
	var a := 1.0 - exp(-dt * 5.0)
	for ad: String in DONGU:
		var g: float = hed[ad][0]
		if menu and ad in BIS:
			g = 0.0
		var k: float = lerpf(kaz[ad], g, 1.0 - exp(-dt * 14.0) if ad in BIS else a)
		kaz[ad] = k
		var c: AudioStreamPlayer = cal[ad]
		if k < .0018:
			if c.playing:
				c.stop()
			continue
		if not c.playing:
			c.play(_rs.randf() * c.stream.get_length())
		c.volume_db = linear_to_db(k)
		c.pitch_scale = clampf(hed[ad][1], .2, 3.0)
	for i in range(_gok.size() - 1, -1, -1):
		_gok[i][0] -= dt
		if _gok[i][0] <= 0.0:
			_bir(_gok[i][1], _gok[i][2], _rs.randf_range(.88, 1.1))
			_gok.remove_at(i)


func _bir(ad: String, g: float, p := 1.0) -> void:
	for c: AudioStreamPlayer in _tek:
		if not c.playing:
			c.stream = akis[ad]
			c.volume_db = linear_to_db(maxf(g, .001))
			c.pitch_scale = p
			c.play()
			return


func _bir3(ad: String, y: Vector3, g: float, p := 1.0) -> void:
	for c: AudioStreamPlayer3D in _tek3:
		if not c.playing:
			c.stream = akis[ad]
			c.global_position = y
			c.volume_db = linear_to_db(maxf(g, .001))
			c.pitch_scale = p
			c.play()
			return


func _ver(ad: String, g: float, p := 1.0) -> void:
	hed[ad][0] = maxf(g, 0.0)
	hed[ad][1] = p


## Her karede, trafik hesabi bittikten sonra cagrilir (araclar ve yayalar o sirada degismez)
func guncelle(dt: float, bis: Bisiklet, hava: Hava, trafik: Trafik, kam: Vector3, yk: float, kus: bool, gece: float, yaz: bool) -> void:
	if akis.is_empty():
		return
	var tun := 1.0 - hava.ortu
	var ac := 1.0 - tun
	var ici := tun * (.12 if trafik.yaya and trafik.yaya.goz_yer >= 0 else .8) # tunelde dis dunya kisilir; ortulu carsinin sesi ise iceridedir
	var yag := hava.d[3]
	var ruz := hava.d[6]
	var yuk := smoothstep(25.0, 260.0, yk) # havada
	var ar := minf(trafik.araclar.size() / 70.0, 1.0) if trafik.acik else 0.0
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Dis"), 0, tun > .4)
	_say -= dt
	if _say <= 0.0:
		_say = .2
		_yakinlar(trafik, kam)
		var t := 0.0
		if trafik.acik and trafik.yaya and trafik.yaya.acik:
			for k in trafik.yaya.kisiler:
				if k.uzak < 40.0:
					t += (1.0 + k.grup.size()) * (1.0 - k.uzak / 40.0)
			var u := 0.0
			for k in trafik.yaya._sab: # carsidakiler
				if k.gor and k.uzak < 40.0 and k.esya != 1:
					t += (1.0 - k.uzak / 40.0) * .8
				elif k.gor and k.esya == 1:
					u += 1.0 / (1.0 + k.uzak * k.uzak / 900.0)
			_usta = u
		_insan = t
	# --- hava
	var ust := (1.0 - .62 * yuk) * lerpf(.05, 1.0, ac)
	_ver("yagmur", smoothstep(.02, .40, yag) * (1.0 - .65 * smoothstep(.55, 1.0, yag)) * .62 * ust)
	_ver("saganak", smoothstep(.50, 1.0, yag) * .62 * ust)
	var v := absf(bis.hiz)
	var kh := kam.distance_to(_kp) / maxf(dt, .001) if kus else 0.0 # kus bakisinda ucus hizi
	_kp = kam
	_ku = lerpf(_ku, minf(kh / 90.0, 1.0), 1.0 - exp(-dt * 3.0))
	var es := (.10 + yuk * .30 + _ku * .28) if kus else (.03 + pow(clampf(v / 15.0, 0.0, 1.2), 1.7) * .62)
	_ver("ruzgar", (es + ruz * ruz * .34 * ac) * (1.0 - .45 * tun), .82 + ruz * .18 + (yuk * .12 + _ku * .25 if kus else v / 42.0))
	_ver("sehir", (.05 + .27 * ar) * lerpf(1.0, .62, gece) * (1.0 - minf(ici * 1.06 + .3 * tun, .85)) * (1.0 - .35 * yuk) * (1.0 - .45 * hava.kar_ort))
	_ver("kus", .34 * (1.0 - gece) * (1.0 - smoothstep(.0, .3, yag)) * (1.0 - .62 * ar) * (1.0 - .8 * hava.kar_ort) * (1.0 - yuk) * (1.0 - .6 * hava.d[5]) * ac)
	_ver("cekirge", .30 * gece * (1.0 if yaz else 0.0) * (1.0 - smoothstep(.0, .3, yag)) * (1.0 - .6 * ar) * (1.0 - yuk) * ac * (1.0 - hava.kar_ort))
	_ver("kalabalik", minf(_insan / 13.0, 1.0) * .40 * (1.0 - ici) * (1.0 - .4 * yag))
	_ver("cekicler", minf(_usta / 5.0, 1.0) * .34 * (1.0 - ici) * (1.0 - .6 * yuk))
	if trafik.acik and trafik.yaya and trafik.yaya.acik:
		for q: Array in trafik.yaya.vurus: # ustanin cekici tam indigi anda
			var c: AudioStreamPlayer3D = _cek[_cek_no]
			_cek_no = (_cek_no + 1) % _cek.size()
			if menu:
				continue
			c.stream = akis["cekic%d" % (int(float(q[1]) * 97.0) % 5)]
			c.global_position = q[0]
			c.volume_db = linear_to_db(_rs.randf_range(.42, .85))
			c.pitch_scale = lerpf(.90, 1.12, fposmod(float(q[1]) * 13.0, 1.0)) * _rs.randf_range(.985, 1.015)
			c.play()
		trafik.yaya.vurus.clear()
	_ara -= dt
	if hava.simsek > .45 and _simsek <= .45 and _ara <= 0.0 and _gok.size() < 3: # ses isiktan sonra gelir: saniyede 343 m
		_ara = 2.6
		var u := _rs.randf_range(280.0, 4300.0)
		_gok.append([u / 343.0, "gurle0" if u < 900.0 else ("gurle1" if u < 2300.0 else "gurle2"), lerpf(1.0, .34, u / 4300.0) * lerpf(.35, 1.0, ac)])
	_simsek = hava.simsek
	# --- bisiklet
	var su := hava.islak * ac * (1.0 - hava.kar_ort)
	var dos := bis.dunya.doseme(bis.position.x, bis.position.z, bis.position.y) if not kus else 0
	var tg := pow(clampf(v / 10.0, 0.0, 1.3), 1.2) * (0.0 if kus else 1.0)
	_ver("teker", tg * (.30 if dos == 0 else .52) * (1.0 - .5 * su) * (1.0 - .5 * hava.kar_ort), .62 + v / 17.0 if dos == 0 else .45 + v / 19.0)
	_ver("teker_islak", tg * .34 * su, .72 + v / 24.0)
	var kr := absf(wrapf(bis.krank - _krank, -PI, PI)) / maxf(dt, .001) # pedal hizi (rad/sn)
	_krank = bis.krank
	var cev := kr > .4 and not kus
	_ver("zincir", .20 if cev else 0.0, clampf(kr / 9.0, .35, 1.5))
	_ver("gobek", (.20 * smoothstep(.5, 2.0, v)) if not cev and v > .5 and not kus else 0.0, clampf(v / 5.6, .2, 2.3))
	var iv := (bis.hiz - _hiz0) / maxf(dt, .001)
	_hiz0 = bis.hiz
	_ver("fren", (.24 * smoothstep(3.0, 6.5, -iv * signf(bis.hiz))) if v > .8 and not kus else 0.0, .75 + v / 26.0)
	if bis.sarsinti > _sars + .18 and not kus:
		_bir("carpma", clampf(bis.sarsinti, .25, 1.0) * .9, _rs.randf_range(.9, 1.12))
	_sars = bis.sarsinti
	# --- araclar
	var isl := su > .3
	for y: Array in _yuva:
		var a: Trafik.Arac = y[0]
		var m: AudioStreamPlayer3D = y[1]
		var l: AudioStreamPlayer3D = y[2]
		var mg := 0.0
		var lg := 0.0
		if a != null and not menu:
			var p := Vector3(a.x, a.y + .6, a.z)
			m.global_position = p
			l.global_position = p
			var km := a.v * 3.6
			var g := 1
			while km > VITES[g]:
				g += 1
			var o := clampf((km - VITES[g - 1]) / (VITES[g] - VITES[g - 1]), 0.0, 1.0)
			var yukte := clampf(a.iv / 1.6, -.5, 1.0)
			var dv := lerpf(.44, .52, a.toh) if km < 1.0 else lerpf(.62, 1.32, o) + yukte * .10
			m.pitch_scale = clampf(lerpf(m.pitch_scale, dv, 1.0 - exp(-dt * 6.0)), .3, 2.2)
			mg = (.34 + .22 * clampf(km / 50.0, 0.0, 1.0) + maxf(yukte, 0.0) * .34) * (1.0 if a.hl < 2.7 else 1.45)
			lg = pow(clampf(a.v / 14.0, 0.0, 1.3), 1.35) * (.85 if not y[6] else 1.05)
			l.pitch_scale = .70 + a.v / 30.0
		y[3] = lerpf(y[3], mg, 1.0 - exp(-dt * 7.0))
		y[4] = lerpf(y[4], lg, 1.0 - exp(-dt * 7.0))
		if y[6] != isl and y[4] < .02 or (y[6] != isl and a == null):
			y[6] = isl
			l.stream = akis["lastik_islak" if isl else "lastik"]
		m.volume_db = linear_to_db(maxf(y[3], .0005))
		l.volume_db = linear_to_db(maxf(y[4], .0005))
		if a == null and y[3] < .01 and m.playing:
			m.stop()
			l.stop()
	_kornalar(dt, bis, trafik, kus, ar, gece)
	_tramvay(dt, trafik, kam)
	bilgi = {"tram": _tram.map(func(q: Array) -> Array: return Array(q[2]).map(func(g: float) -> float: return snappedf(g, .01))), "ar": ar, "insan": _insan, "arac": _yuva.map(func(y: Array) -> float: return y[3])}


## Yakindaki iki tramvay: ses, aracin bize en yakin noktasindan gelir (29 m boyunca)
func _tramvay(dt: float, T: Trafik, kam: Vector3) -> void:
	if _tram.is_empty() or T.tram == null:
		return
	var L := []
	if T.acik and not menu:
		for t in T.tram.tramlar:
			if t.acik and t.uzak < 175.0:
				L.append([t.uzak, t])
	L.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	L = L.slice(0, 2).map(func(p: Array) -> TramYuru.Tram: return p[1])
	for y: Array in _tram:
		if y[0] != null and not y[0] in L:
			y[0] = null
	for t: TramYuru.Tram in L:
		if not _tram.any(func(y: Array) -> bool: return y[0] == t):
			for y: Array in _tram:
				if y[0] == null and maxf(y[2][0], y[2][2]) < .02:
					y[0] = t
					break
	for y: Array in _tram:
		var t: TramYuru.Tram = y[0]
		var g := PackedFloat32Array([0, 0, 0, 0])
		var pr := PackedFloat32Array([1, 1, 1, 1])
		var yer := Vector3.ZERO
		if t != null:
			var en := 1e9
			for b in t.par:
				var k := clampf((kam.x - b.x) * b.ux + (kam.z - b.z) * b.uz, -b.hl, b.hl)
				var q := Vector3(b.x + b.ux * k, b.y + .8, b.z + b.uz * k)
				if q.distance_squared_to(kam) < en:
					en = q.distance_squared_to(kam)
					yer = q
			var a: Trafik.Arac = t.par[0]
			var c: Trafik.Arac = t.par[2]
			var vir := absf(a.ux * c.uz - a.uz * c.ux) # viraj: iki ucun arasindaki aci
			g[0] = pow(clampf(t.v / 11.0, 0.0, 1.3), 1.25) * 1.15
			g[1] = clampf(t.v / 1.6, 0.0, 1.0) * (.62 if t.a > .12 else (.42 if t.a < -.15 else .16))
			g[2] = .42
			g[3] = smoothstep(.30, .80, vir) * smoothstep(1.6, 4.5, t.v) * .8
			pr[0] = .60 + t.v / 20.0
			pr[1] = clampf(.16 + t.v * .092, .16, 1.6)
			pr[2] = 1.0 if t.tip == "tfs" else .94
			pr[3] = .92 + t.v * .012
		for i in 4:
			var c: AudioStreamPlayer3D = y[1][i]
			var k: float = lerpf(y[2][i], g[i], 1.0 - exp(-dt * (5.0 if i else 7.0)))
			y[2][i] = k
			if k < .003:
				if c.playing:
					c.stop()
				continue
			if t != null:
				c.global_position = yer
				c.pitch_scale = clampf(lerpf(c.pitch_scale, pr[i], 1.0 - exp(-dt * 6.0)), .12, 2.0)
			c.volume_db = linear_to_db(k)
			if not c.playing:
				c.play(_rs.randf() * c.stream.get_length())
	for q: Array in T.tram.olay:
		if menu or not akis.has(q[0]):
			continue
		for c: AudioStreamPlayer3D in _tram1:
			if not c.playing:
				c.stream = akis[q[0]]
				c.global_position = q[1]
				c.unit_size = 13.0 if q[0] == "zil" else 4.5
				c.volume_db = linear_to_db(.9 if q[0] == "zil" else .75)
				c.pitch_scale = _rs.randf_range(.985, 1.015)
				c.play()
				break
	T.tram.olay.clear()


## En yakin araclari yuvalara dagitir; duyulani yerinde birakir
func _yakinlar(T: Trafik, kam: Vector3) -> void:
	var L := []
	if T.acik:
		for a in T.araclar:
			var u := Vector3(a.x, a.y, a.z).distance_to(kam)
			if u < 90.0:
				L.append([u, a])
	L.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	L = L.slice(0, YUVA).map(func(p: Array) -> Trafik.Arac: return p[1])
	for y: Array in _yuva:
		if y[0] != null and not y[0] in L:
			y[0] = null
	for a: Trafik.Arac in L:
		if _yuva.any(func(y: Array) -> bool: return y[0] == a):
			continue
		for y: Array in _yuva:
			if y[0] == null and y[3] < .05:
				y[0] = a
				var m: AudioStreamPlayer3D = y[1]
				var l: AudioStreamPlayer3D = y[2]
				m.global_position = Vector3(a.x, a.y + .6, a.z)
				l.global_position = m.global_position
				m.stream = akis["motor_d" if a.hl > 2.45 or fmod(a.toh * 7.0, 1.0) < .42 else "motor_b"]
				l.stream = akis["lastik_islak" if y[6] else "lastik"]
				m.pitch_scale = .5
				m.volume_db = -60.0
				l.volume_db = -60.0
				m.play(a.toh * 2.9)
				l.play(a.toh * 3.9)
				break


## Yolu kesilen surucu bir sure sonra korna calar; kalabalik saatte uzaktan da korna duyulur
func _kornalar(dt: float, bis: Bisiklet, T: Trafik, kus: bool, ar: float, gece: float) -> void:
	_korna -= dt
	_uzak_korna -= dt * ar
	if not T.acik:
		return
	if not kus and absf(bis.hiz) < 2.0:
		for y: Array in _yuva:
			var a: Trafik.Arac = y[0]
			if a == null:
				continue
			var dx := bis.position.x - a.x
			var dz := bis.position.z - a.z
			var fw := dx * a.ux + dz * a.uz
			var yn := absf(-dx * a.uz + dz * a.ux)
			var kes := a.v < .4 and fw > a.hl and fw < a.hl + 4.5 and yn < a.hw + .5 and absf(bis.position.y - a.y) < 2.0
			if kes and not a.bol.is_empty() and a.bol[0].isik >= 0: # kirmizida beklerken calmaz
				var e: int = a.bol[0].isik * 3
				kes = fposmod(T.saat_s - T.ev[e + 1], T.ev[e]) < T.ev[e + 2]
			var s: float = _bekle.get(a.no, 0.0) + dt if kes else 0.0
			_bekle[a.no] = s
			if s > 2.8 + a.toh * 3.0 and _korna <= 0.0:
				_bekle[a.no] = 0.0
				_korna = _rs.randf_range(3.0, 6.0)
				_bir3("korna%d" % (int(a.toh * 97.0) % 3), Vector3(a.x, a.y + .7, a.z), .85, lerpf(.9, 1.1, fmod(a.toh * 31.0, 1.0)) * (1.0 if a.hl < 2.7 else .72))
	elif not _bekle.is_empty():
		_bekle.clear()
	if _uzak_korna <= 0.0:
		_uzak_korna = _rs.randf_range(14.0, 46.0) * lerpf(1.0, 2.4, gece)
		if not T.araclar.is_empty():
			var a: Trafik.Arac = T.araclar[_rs.randi() % T.araclar.size()]
			if a.uzak > 35.0:
				_bir3("korna%d" % (int(a.toh * 97.0) % 3), Vector3(a.x, a.y + .7, a.z), .55, lerpf(.9, 1.1, fmod(a.toh * 31.0, 1.0)))
