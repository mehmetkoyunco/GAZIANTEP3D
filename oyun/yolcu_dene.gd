extends SceneTree
## Tramvay yolcularini penceresiz sinar. -- giris            butun peronlarin kaldirima baglantisi
##                                       -- peron_no:sn ...  o peronda inip binenler
func _initialize() -> void:
	var tv := Tramvay.new()
	tv.oku()
	var T := Trafik.new()
	var Y := Yaya.new()
	T.yukle()
	Y.yukle(T)
	T.yaya = Y
	for i in Yaya.NT:
		Y._tam.append([])
	var W := TramYuru.new()
	T.tram = W
	W.kur(tv, T, RID(), false, 1)
	for t in W.tramlar:
		t.ar = TramArac.new()
		t.ar.tip = t.tip
		W._yer(t)
	var O := TramYolcu.new()
	O.kur(W, Y)
	W.yolcu = O
	for q in OS.get_cmdline_user_args():
		if q == "giris":
			_giris(O)
		else:
			_peron(T, Y, W, O, int(q.get_slice(":", 0)), float(q.get_slice(":", 1)))
	T.yaya = null
	Y.free()
	T.free()
	quit()


func _giris(O: TramYolcu) -> void:
	var say := [0, 0, 0]
	for p in O.per:
		O._girisler(p)
		for c: Dictionary in p.cik:
			say[c.tip] += 1
			var k := O._yeni(p)
			var b := O.nk(p, p.L * .5, 1.2)
			k.x = b.x
			k.z = b.y
			O._yol_bas(k)
			O._turnike(k, p, c, false)
			var s0 := k.S[-1]
			O._disari(k, p, c)
			var g := ""
			for q: Array in k.gec:
				g += " [%.0f-%.0f evre %d ray %d]" % [float(q[0]) - s0, float(q[1]) - s0, q[2], (q[6] as PackedFloat32Array).size() / 3.0]
			print("%2d %-28s u%d tip %d uzaklik %5.1f yol %5.1f (%.0f %.0f)%s" % [p.no, p.q.ad, c.u, c.tip, c.get("m", -1.0), k.S[-1] - s0, c.E.x, c.E.y, g])
	print("girisler: baglantisiz %d, haritadaki gecit %d, dik gecis %d" % say)


func _peron(T: Trafik, Y: Yaya, W: TramYuru, O: TramYolcu, no: int, sn: float) -> void:
	var p := O.per[no]
	var dt := 1.0 / 30.0
	T.g_dt = dt
	T.g_mer = p.orta
	var goz := p.orta + O.dis(p, p.L * .5) * 14.0
	T.g_goz = Vector3(goz.x, p.P[1] + 2.0, goz.y)
	T.g_bak = Vector3(-O.dis(p, p.L * .5).x, 0, -O.dis(p, p.L * .5).y)
	T.g_kus = false
	T.g_bis = PackedFloat32Array([0, 0, 0, 0, 0, 0])
	T.g_saat = 17.6
	T.g_yog = T._saat_yog(17.6)
	T._son_mer = Vector2(1e9, 1e9)
	Y.g_saat = 17.6
	var h: Array = p.hat[0]
	W.koy(h[0], 0.0, h[1], 0.0) # kapilar yeni acildi
	var say := {"binen": 0, "inen": 0, "gelen": 0, "geri": 0, "kaldirim": 0, "disarda": 0, "ezilen": 0, "ic_ice": 0}
	var onc := {}
	var takil := {}
	var us := 0
	var en := 0
	var dur := {}
	var N := int(sn / dt)
	for i in N:
		T.saat_s += dt
		T._hesap()
		us += O.sure_us
		en = maxi(en, O.sure_us)
		var yeni := {}
		for k in p.kis:
			yeni[k] = k.hal
		for k: Yaya.Kisi in onc:
			var e: int = onc[k]
			if not yeni.has(k):
				if e == TramYolcu.BINER:
					say.binen += 1
				elif e == TramYolcu.GIDER:
					say.kaldirim += 1
			elif yeni[k] != e:
				if e == TramYolcu.INER:
					say.inen += 1
				elif e == TramYolcu.GELIR and yeni[k] in [TramYolcu.BEKLER, TramYolcu.OTURUR]:
					say.gelen += 1
				elif e == TramYolcu.KAPIYA and yeni[k] == TramYolcu.GELIR:
					say.geri += 1
		onc = yeni
		if i % 6 == 0:
			for a in p.kis.size():
				var k := p.kis[a]
				if k.gt < 0.0:
					continue
				var y := O.yer_bul(p, k.x, k.z)
				if k.hal in [TramYolcu.BEKLER, TramYolcu.OTURUR, TramYolcu.KAPIYA] and (y.y < .35 or y.y > p.en - .25):
					say.disarda += 1
					if say.disarda < 5:
						print("   kenarda: hal %d d %.1f o %.2f / %.2f" % [k.hal, y.x, y.y, p.en])
				if k.hal != TramYolcu.BINER and k.hal != TramYolcu.INER:
					for t in W.tramlar:
						if t.acik and t.uzak < 80.0:
							for b in t.par:
								var dx := k.x - b.x
								var dz := k.z - b.z
								if absf(dx * b.ux + dz * b.uz) < b.hl and absf(-dx * b.uz + dz * b.ux) < 1.2:
									say.ezilen += 1
									if say.ezilen < 5:
										print("   aracin icinde: hal %d v %.1f yer %s tram v %.1f hal %d" % [k.hal, k.v, y, t.v, t.hal])
				for b in range(a + 1, p.kis.size()):
					var o := p.kis[b]
					if o.gt >= 0.0 and Vector2(o.x - k.x, o.z - k.z).length() < .32:
						say.ic_ice += 1
				var z: Vector3 = takil.get(k, Vector3(1e9, 0, 0))
				if k.hal in [TramYolcu.BEKLER, TramYolcu.OTURUR] or Vector2(z.x - k.x, z.y - k.z).length() > .5:
					takil[k] = Vector3(k.x, k.z, T.saat_s)
				elif T.saat_s - z.z > 45.0 and not dur.has(k):
					dur[k] = true
					var g := ""
					if not k.gec.is_empty():
						g = "gecit %.1f-%.1f evre %d bekle %.0f" % [k.gec[0][0], k.gec[0][1], k.gec[0][2], k.bekle]
					print("   takildi: hal %d s %.1f / %.1f v %.2f yer %s (%.0f %.0f) %s" % [k.hal, k.s, k.S[-1], k.v, y, k.x, k.z, g])
	print("%2d %s %.0f sn: %s, simdi %d kisi, kaldirimda %d; hesap ort %.0f en cok %d us" % [no, p.q.ad, sn, say, p.kis.size(), Y.kisiler.size(), us / float(N), en])
