class_name YayaDene
extends SceneTree
## Yayalari hizlandirip sinar: arabayla cakisan, kirmizida gecen, ic ice giren, takilan.
## Penceresiz: godot --headless --path oyun --script res://yaya_dene.gd -- ad:x:z:sn ...


func _init() -> void:
	var T := Trafik.new()
	var Y := Yaya.new()
	if T.yukle() and Y.yukle(T):
		T.yaya = Y
		for i in Yaya.NT:
			Y._tam.append([])
		if not OS.get_cmdline_user_args().has("--tramsiz"):
			var tv := Tramvay.new()
			tv.oku()
			T.tram = TramYuru.new()
			T.tram.kur(tv, T, RID(), false, 2)
		for q in OS.get_cmdline_user_args():
			if q.begins_with("--"):
				continue
			var a := q.split(":")
			sina(T, Y, {"ad": a[0], "x": float(a[1]), "z": float(a[2]), "sn": float(a[3]), "saat": float(a[4]) if a.size() > 4 else 15.0, "yag": float(a[5]) if a.size() > 5 else 0.0, "iz": Array(a[6].split(",")).map(func(v: String) -> float: return float(v)) if a.size() > 6 else []}, null) # iz: x,z,yaricap,t0,t1
	T.yaya = null
	Y.free()
	T.free()
	quit()


static func sina(T: Trafik, Y: Yaya, s: Dictionary, d: Dunya) -> Dictionary:
	var dt := 1.0 / 30.0
	T.g_dt = dt
	T.g_mer = Vector2(s.x, s.z)
	T.g_goz = Vector3(s.x, (d.yukseklik(s.x, s.z) if d else 40.0) + 2.0, s.z)
	T.g_kus = false
	T.g_bis = PackedFloat32Array([0, 0, 0, 0, 0, 0])
	T.g_yog = T._saat_yog(s.saat)
	T._son_mer = Vector2(1e9, 1e9)
	Y.g_saat = s.saat
	var say := {"kare": 0, "kisi": 0, "duran": 0, "bekleyen": 0, "yolda": 0, "kirmizi": 0, "carpisma": 0, "ic_ice": 0, "duvar": 0, "takilan": 0, "yol_disi": 0}
	var ornek := {"kirmizi": [], "carpisma": [], "duvar": [], "takilan": [], "ic_ice": []}
	var hiz := 0.0
	var us := 0
	var en := 0
	var iz := {}
	var carp_ciz := []
	var N := int((12.0 + s.sn) / dt)
	var yag: float = s.get("yag", 0.0) # yagmur 20. saniyede baslar, sona dogru diner
	var bit := 12.0 + float(s.sn) * .62
	var mola_en := 0.0
	var acik_en := 0
	var yanlis := 0
	for i in N:
		T.saat_s += dt
		if yag > 0.0:
			Y.g_yagis = yag if i * dt > 20.0 and i * dt < bit else 0.0
			var bek := (i * dt - 20.0) if i * dt < bit else (i * dt - bit)
			var ac := 0
			for k in Y.kisiler:
				if k.sem:
					mola_en = maxf(mola_en, k.mola)
					ac += int(k.sa > .95)
					if bek > 22.0 and k.sa != (1.0 if i * dt < bit else 0.0):
						yanlis += 1
			acik_en = maxi(acik_en, ac)
		T._hesap()
		us += Y.sure_us
		if i > 10:
			en = maxi(en, Y.sure_us)
		if s.get("iz", []).size() == 5 and i * dt > s.iz[3] and i * dt < s.iz[4] and i % 6 == 0:
			var w := "%.1f" % (i * dt)
			for k in Y.kisiler:
				if Vector2(k.x - s.iz[0], k.z - s.iz[1]).length() < s.iz[2]:
					if not iz.has("y%d" % k.get_instance_id()):
						iz["y%d" % k.get_instance_id()] = true
						var y := ""
						for c in k.X.size():
							y += " %.1f,%.1f,%d,%.1f" % [k.X[c], k.Z[c], k.T[c], k.S[c]]
						print("YOL yaya%d bag%d yan%d%s" % [k.get_instance_id() % 1000, k.e, k.yan, y])
					w += " | yaya%d (%.1f %.1f) v%.1f yol%d bek%.1f evre%d s%.1f/%s" % [k.get_instance_id() % 1000, k.x, k.z, k.v, int(k.yol), k.bekle, k.gec[0][2] if not k.gec.is_empty() else -99, k.s, str(k.gec[0].slice(0, 2).map(func(v: float) -> float: return snappedf(v, .1))) if not k.gec.is_empty() else "-"]
			for a in T.araclar:
				if Vector2(a.x - s.iz[0], a.z - s.iz[1]).length() < s.iz[2] + 3.0:
					w += " | " + TrafikDene.yaz(T, a)
			print(w)
		if i * dt < 12.0 or i % 5:
			continue
		say.kare += 1
		var L: Array[Yaya.Kisi] = []
		for k in Y.kisiler:
			L.append(k)
			for o in k.grup:
				L.append(o)
		for k in L:
			say.kisi += 1
			hiz += k.v
			if k.v < .1:
				say.duran += 1
			if k.bekle > .5:
				say.bekleyen += 1
			if k.bekle > 45.0 and not iz.has(k):
				iz[k] = true
				say.takilan += 1
				ornek.takilan.append("%.0f %.0f evre %d bekle %.0f" % [k.x, k.z, k.gec[0][2] if not k.gec.is_empty() else -9, k.bekle])
			if k.yol:
				say.yolda += 1
				var o := k.onder if k.onder else k
				if not o.gec.is_empty() and int(o.gec[0][2]) >= 0 and o.s > float(o.gec[0][0]) + .4: # bekleyenin yanindaki ve onceki gecidi yeni bitiren sayilmaz
					var ev: int = o.gec[0][2]
					var u := fposmod(T.saat_s - T.ev[ev * 3 + 1], T.ev[ev * 3])
					if u < T.ev[ev * 3 + 2] + 2.0 and u > 1.0:
						say.kirmizi += 1
						if OS.has_environment("YIZ") and say.kirmizi % 12 == 1:
							var yk := []
							for a in T.araclar:
								if absf(a.x - k.x) < 9.0 and absf(a.z - k.z) < 9.0:
									yk.append("#%d (%.1f %.1f) v%.1f hl%.1f u(%.2f %.2f) %s" % [a.no, a.x, a.z, a.v, a.hl, a.ux, a.uz, "isik%d" % T.isik_rengi(a.bol[0].isik) if a.bol[0].isik >= 0 else ""])
							print("KIRMIZI kisi (%.1f %.1f) v%.2f s%.1f bekle %.0f grup %d onder %s gec %s u %.0f/%.0f\n    %s" % [k.x, k.z, k.v, o.s, o.bekle, o.grup.size(), k.onder != null, str(o.gec[0].slice(0, 6)), u, T.ev[ev * 3], yk])
						ornek.kirmizi.append("%.0f %.0f" % [k.x, k.z])
			for a in T.araclar:
				var dx := k.x - a.x
				var dz := k.z - a.z
				if absf(dx) > 9.0 or absf(dz) > 9.0:
					continue
				var f := absf(dx * a.ux + dz * a.uz) - a.hl
				var l := absf(-dx * a.uz + dz * a.ux) - a.hw
				if f < .1 and l < .1:
					say.carpisma += 1
					if OS.has_environment("YIZ") and say.carpisma < 60 and a.v > .5:
						var pz := []
						for q in range(maxi(k.k - 3, 0), mini(k.k + 5, k.S.size())):
							pz.append("%.1f,%.1f t%d g%.1f s%.1f" % [k.X[q], k.Z[q], k.T[q], k.G[q], k.S[q]])
						print("CARP kisi (%.1f %.1f) s%.1f e%d/%d gec %s\n    yol %s\n    arac %s" % [k.x, k.z, k.s, k.e, k.yan, str(k.gec.slice(0, 1)).left(90), pz, TrafikDene.yaz(T, a)])
					ornek.carpisma.append("%.1f %.1f arac hizi %.1f %s%s" % [k.x, k.z, a.v, "yolda" if k.yol else ("ayakta" if k.ayakta else ("dar" if k.dar else ("grup" if k.onder else "kaldirimda"))), " kavsakta" if a.s + a.hl > a.bol[0].s1 or a.s < a.bol[0].s0 + 4.0 else ""])
					carp_ciz.append([k.x, k.z, a.x, a.z, a.ux, a.uz, a.hl, a.hw])
			if d and i % 15 == 0:
				var r: Array = d.it(Vector2(k.x, k.z), .16, k.y)
				if r[1] != Vector2.ZERO:
					say.duvar += 1
					ornek.duvar.append("%.1f %.1f kayma %.2f %s" % [k.x, k.z, Vector2(k.x, k.z).distance_to(r[0]), "kosede" if k.onder == null and not k.ayakta else ("ayakta" if k.ayakta else "grup")])
		for a in L.size():
			for b in range(a + 1, L.size()):
				if absf(L[a].x - L[b].x) < .3 and absf(L[a].z - L[b].z) < .3 and Vector2(L[a].x - L[b].x, L[a].z - L[b].z).length() < .30 and absf(L[a].y - L[b].y) < 1.0:
					say.ic_ice += 1
	var m := maxf(say.kisi, 1.0)
	print("%s: %.0f kisi, ort hiz %.2f m/sn, duran %%%.0f, gecitte bekleyen %%%.0f, yolda %.1f kisi | kirmizida %d, arabayla cakisma %d, ic ice %%%.2f, duvara girme %%%.2f, takilan %d | hesap ort %.2f ms, en cok %.1f ms, hedef %.0f" % [s.ad, m / say.kare, hiz / m, 100.0 * say.duran / m, 100.0 * say.bekleyen / m, float(say.yolda) / say.kare, say.kirmizi, say.carpisma, 100.0 * say.ic_ice / m, 300.0 * say.duvar / m, say.takilan, us / 1000.0 / N, en / 1000.0, Y._toplam * Y.g_yog * Y._saat_yog(s.saat)])
	if yag > 0.0:
		print("   semsiye: en cok %d acik, en uzun durma %.1f sn, 22 sn sonra hala yanlis %d kare" % [acik_en, mola_en, yanlis])
	for q: String in ornek:
		if not ornek[q].is_empty():
			print("   ", q, " (", ornek[q].size(), "): ", ornek[q].slice(0, 6))
	var J := []
	for k in Y.kisiler:
		var yl := []
		for i in k.X.size():
			yl.append(snappedf(k.X[i], .01))
			yl.append(snappedf(k.Z[i], .01))
		J.append({"x": k.x, "z": k.z, "ux": k.ux, "uz": k.uz, "tip": k.tip, "v": k.v, "yol": yl, "ayakta": k.ayakta, "grup": k.grup.map(func(o: Yaya.Kisi) -> Array: return [o.x, o.z])})
	var f := FileAccess.open("res://../goruntu/_yay_%s.json" % s.ad, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"x": s.x, "z": s.z, "kisi": J, "carp": carp_ciz}))
	return say
