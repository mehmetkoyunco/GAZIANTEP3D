extends SceneTree
## Tramvaylari hizlandirip sinar: carpisan, isikta gecen, takilan arac var mi; sefer sureleri. -- dakika [kare suresi]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var dk := float(a[0]) if a.size() > 0 else 60.0
	var dt := float(a[1]) if a.size() > 1 else 1.0 / 30.0
	var T := Tramvay.new()
	T.oku()
	var tr := Trafik.new()
	tr.yukle()
	tr.g_bis = PackedFloat32Array([0, 0, 0, 0, 0, 0])
	var y := TramYuru.new()
	var t0 := Time.get_ticks_msec()
	y.kur(T, tr)
	tr.tram = y
	print("kurulum %d ms, %d arac" % [Time.get_ticks_msec() - t0, y.tramlar.size()])
	for r in y.rotalar:
		print("rota %d %s %s: hesaplanan sure %.1f dk, durak %d, aralik %.0f sn" % [r.no, r.hat, r.son, r.ct[-1] / 60.0, r.nd, y._aralik(r)])
	var bas := {} # tram -> [rota, kalkis]
	var dur := {}
	var sur := {}
	var var_ := {} # rota,durak -> son varis
	var ara := {}
	var carp := {}
	var kirm := 0
	var enf := 0.0
	var enh := 0.0
	var gec := {}
	var takil := {}
	var us := 0
	var kare := int(dk * 60.0 / dt)
	for i in kare:
		tr.saat_s += dt
		tr._hucre.clear()
		var es := []
		for t in y.tramlar:
			es.append([t.r, t.s, t.hal, t.v, t.d])
		y.hesap(dt)
		us += y.sure_us
		for q in y.tramlar.size():
			var t := y.tramlar[q]
			var e: Array = es[q]
			enf = minf(enf, t.a)
			enh = maxf(enh, t.v)
			if t.r != e[0]: # dondu
				if bas.has(t.no):
					sur[e[0]] = sur.get(e[0], []) + [tr.saat_s - float(bas[t.no])]
				continue
			if e[2] != TramYuru.GIDER and t.hal == TramYuru.GIDER and t.d == 1:
				bas[t.no] = tr.saat_s
			if e[2] == TramYuru.GIDER and t.hal == TramYuru.DURDU:
				var k := "%d %d" % [t.r, t.d]
				if var_.has(k):
					ara[t.r] = ara.get(t.r, []) + [tr.saat_s - float(var_[k])]
				var_[k] = tr.saat_s
			var r := y.rotalar[t.r]
			for j in int(r.og.size() / 8.0):
				var k := j * 8
				if r.og[k + 2] == 0.0 and r.og[k + 3] > 0.0 and float(e[1]) < r.og[k] and t.s >= r.og[k]:
					var ok := false
					for w in 2:
						if r.og[k + 5 + w * 2] > 0.0 and fposmod(tr.saat_s - r.og[k + 4 + w * 2], r.og[k + 3]) < r.og[k + 5 + w * 2] + .3:
							ok = true
					if not ok:
						kirm += 1
						if kirm < 8:
							print("  isikta gecti: tram %d rota %d s %.0f v %.1f evre %.1f / %.0f (%.0f+%.0f) hal %d" % [t.no, t.r, t.s, t.v, fposmod(tr.saat_s - r.og[k + 4], r.og[k + 3]), r.og[k + 3], r.og[k + 4], r.og[k + 5], e[2]])
			if t.v < .1 and t.hal == TramYuru.GIDER:
				takil[t.no] = float(takil.get(t.no, 0.0)) + dt
				if absf(float(takil[t.no]) - 150.0) < dt * .6:
					var neden := ""
					for o in y.tramlar:
						if o != t and Vector2(o.par[0].x - t.par[0].x, o.par[0].z - t.par[0].z).length() < 150.0:
							neden += " [%d r%d s%.0f izin%.0f hal%d v%.1f]" % [o.no, o.r, o.s, o.izin, o.hal, o.v]
					print("  %.0f sn: takildi tram %d %s r%d s%.0f izin%.0f d%d on %s %s" % [tr.saat_s, t.no, t.hat, t.r, t.s, t.izin, t.d, str(t.on.no) if t.on else "-", neden])
			else:
				takil[t.no] = 0.0
		if i % 5 == 0:
			for q in y.tramlar.size():
				for p in range(q + 1, y.tramlar.size()):
					var t := y.tramlar[q]
					var o := y.tramlar[p]
					if absf(t.par[1].x - o.par[1].x) > 32.0 or absf(t.par[1].z - o.par[1].z) > 32.0:
						continue
					var m := 1e9
					for A in t.par:
						for B in o.par:
							for u: float in [-.95, -.5, 0.0, .5, .95]:
								var px := A.x + A.ux * A.hl * u - B.x
								var pz := A.z + A.uz * A.hl * u - B.z
								var f := px * B.ux + pz * B.uz
								var l := absf(-px * B.uz + pz * B.ux)
								m = minf(m, Vector2(maxf(absf(f) - B.hl, 0.0), l).length())
					if m < 2.75:
						var k := "%d-%d" % [q, p]
						if not carp.has(k):
							print("  %.0f sn: DEGDI %d(r%d s%.0f v%.1f izin%.0f) %d(r%d s%.0f v%.1f izin%.0f) ara %.2f" % [tr.saat_s, q, t.r, t.s, t.v, t.izin, p, o.r, o.s, o.v, o.izin, m])
						carp[k] = true
	print("%.0f dk; degen cift %d, isikta gecen %d, en sert ivme %.2f, en cok hiz %.1f m/sn, hesap %.0f us/kare" % [dk, carp.size(), kirm, enf, enh, us / float(kare)])
	for r: int in sur:
		var L: Array = sur[r]
		print("rota %d: %d sefer, ortalama %.1f dk" % [r, L.size(), L.reduce(func(p: float, q: float) -> float: return p + q) / L.size() / 60.0])
	for r: int in ara:
		var L: Array = ara[r]
		L.sort()
		print("rota %d durak araligi: ortanca %.1f dk, en az %.1f, en cok %.1f (%d)" % [r, L[L.size() / 2] / 60.0, L[0] / 60.0, L[-1] / 60.0, L.size()])
	tr.free()
	quit()
