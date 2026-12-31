class_name TrafikDene
extends SceneTree
## Trafigi hizlandirip sinar: cakisan araclar, kirmizida gecen, kaldirima tasan, takilip kalan.
## Penceresiz: godot --headless --path oyun --script res://trafik_dene.gd -- ad:x:z:sn ...


func _init() -> void:
	var T := Trafik.new()
	if T.yukle():
		if not OS.get_cmdline_user_args().has("--tramsiz"):
			var tv := Tramvay.new()
			tv.oku()
			T.tram = TramYuru.new()
			T.tram.kur(tv, T, RID(), false, 3)
		for q in OS.get_cmdline_user_args():
			if q.begins_with("--"):
				continue
			var a := q.split(":")
			if a[0].begins_with("duran"):
				duran(T, a[0], float(a[1]), float(a[2]), float(a[3]))
			elif a[0].begins_with("arka"):
				arka(T, a[0], float(a[1]), float(a[2]), float(a[3]))
				continue
			elif a[0].begins_with("karsi"):
				karsi(T, a[0], float(a[1]), float(a[2]), float(a[3]))
				continue
			if a[0].begins_with("bis"):
				bisiklet(T, a[0], float(a[1]), float(a[2]), float(a[3]), float(a[4]))
				continue
			sina(T, {"ad": a[0], "x": float(a[1]), "z": float(a[2]), "sn": float(a[3]), "saat": 17.6, "iz": 1, "no": Array(a[4].split(",")).map(func(v: String) -> int: return int(v))} if a.size() > 4 else {"ad": a[0], "x": float(a[1]), "z": float(a[2]), "sn": float(a[3]), "saat": 17.6}, null)
	T.free()
	quit()


static func sina(T: Trafik, s: Dictionary, d: Dunya) -> void:
	var dt := 1.0 / 30.0
	T.g_dt = dt
	T.g_mer = Vector2(s.x, s.z)
	T.g_goz = Vector3(s.x, (d.yukseklik(s.x, s.z) if d else 40.0) + 2.0, s.z)
	T.g_kus = false
	T.g_bis = PackedFloat32Array([0, 0, 0, 0, 0, 0])
	T.g_yog = T._saat_yog(s.get("saat", 17.6))
	T.g_saat = s.get("saat", 17.6)
	var tg := {} # yakindan gecen tramvay
	var iz := {}
	var iz2 := [] # secilen araclarin son saniyeleri
	var tb := 0.0 # tramvayin araba yuzunden beklemesi
	var ty := 0.0
	T._son_mer = Vector2(1e9, 1e9)
	var ornek := {"tramvay": [], "cakisma": [], "kirmizi": [], "kenar": [], "nesne": [], "takilan": [], "yavas": []}
	var uzun := {} # arac -> kesintisiz en uzun duruş (isik kuyrugu disinda)
	var frn := 0
	var frl := {} # sert frenin yeri
	var snf := {} # yol sinifi -> [toplam hiz, sayi, en cok]
	var gor := {}
	var say := {"cakisma": 0, "kirmizi": 0, "kenar": 0, "nesne": 0, "takilan": 0, "bak": 0, "uzak": 0}
	var hiz := 0.0
	var duran := 0
	var top := 0
	var us := 0
	var en := 0
	var gecen := 0
	var isin := 30.0
	var N := int((isin + s.get("sn", 60.0)) / dt)
	var bas := Time.get_ticks_msec()
	var onc := {}
	var cizim := []
	for i in N:
		T.saat_s += dt
		T._hesap()
		us += T.sure_us
		en = maxi(en, T.sure_us)
		if s.has("no") and i % 12 == 0:
			for a in T.araclar:
				if a.no in s.no:
					iz2.append("%.1f " % T.saat_s + yaz(T, a))
			iz2 = iz2.slice(-44)
			if i * dt < isin and iz2.size() > 1:
				for a in T.araclar:
					if a.no == s.no[0]:
						for o in T.araclar:
							if o.no == s.no[-1] and kutu_kutu(a, o, .12):
								print("ISINMA\n", "\n".join(iz2))
								s.no = [-1]
								break
		if i * dt < isin:
			continue
		for a in T.araclar: # dur cizgisini gecen
			var b: Trafik.Bol = a.bol[0]
			var on: float = a.s + a.hl - b.dur
			if on > .9 and onc.get(a.no, 1.0) <= .9 and b.isik >= 0:
				gecen += 1
				if T.isik_rengi(b.isik) == 2 and a.v > .5:
					say.kirmizi += 1
					ornek.kirmizi.append(yaz(T, a))
			onc[a.no] = on
		if i % 6:
			continue
		if T.tram:
			for a in T.araclar:
				if a.ray.size() > 0 and absf(a.ray[0] - a.s) < 20.0:
					var yk := 999.0
					var yt := ""
					for t in T.tram.tramlar:
						if t.acik and t.uzak < 330.0:
							var bn: Vector3 = T.tram.yol(T.tram.rotalar[t.r], t.s)[0]
							var u := Vector2(bn.x - a.x, bn.z - a.z).length()
							if u < yk:
								yk = u
								yt = "tram%d %.0fm v%.1f izin%+.0f eng%.0f/%.1f" % [t.no, u, t.v, t.izin - t.s, minf(t.eng, 99.0), t.a]
					var kp := ""
					for c in range(0, a.ray.size(), 4):
						kp += "%+.1f%s " % [a.ray[c] - a.s, "K" if T.tram.kapali_mi(int(a.ray[c + 1]), a.ray[c + 2]) else "a"]
					iz[a.no] = (iz.get(a.no, []) as Array).slice(-28) + ["%.1f s%.1f v%.1f iv%.1f %s| %s" % [T.saat_s, a.s, a.v, a.iv, kp, yt]]
			for t in T.tram.tramlar:
				if not t.acik or t.uzak > 330.0:
					continue
				tg[t.no] = true
				ty += dt * 6.0
				if t.eng_s > .5:
					tb += dt * 6.0
				for p in t.par:
					for a in T.araclar:
						if absf(a.x - p.x) < 14.0 and absf(a.z - p.z) < 14.0 and absf(a.y - p.y) < 2.5 and kutu_kutu(a, p, .1) and not gor.has("t%d-%d" % [t.no, a.no]):
							gor["t%d-%d" % [t.no, a.no]] = true
							ornek.tramvay.append("tram %d v%.1f eng%.1f hal%d izin%+.0f <> " % [t.no, t.v, minf(t.eng, 99.0), t.hal, t.izin - t.s] + yaz(T, a) + " ray " + str(Array(a.ray).map(func(v: float) -> float: return snappedf(v, .1))) + " s%.1f" % a.s + ("\n            " + "\n            ".join(iz.get(a.no, [])) if s.has("iz") else ""))
		var A := T.araclar
		top += A.size()
		for j in A.size():
			var a := A[j]
			hiz += a.v
			var ks := int(T.bf[(a.bol[0].d >> 1) * T.BF + 6])
			var kd: Array = snf.get(ks, [0.0, 0, 0.0])
			snf[ks] = [kd[0] + a.v, kd[1] + 1, maxf(kd[2], a.v)]
			if ks == 8 and a.v < 7.0 and not gor.has("y%d" % a.no) and not (a.engel and a.engel.v < 7.0 and gor.has("y%d" % a.engel.no)): # cevre yolunda agirlasan: kuyrugun basi
				gor["y%d" % a.no] = true
				ornek.yavas.append("%.1f " % T.saat_s + yaz(T, a) + ("  <- " + yaz(T, a.engel) if a.engel else ""))
			if a.iv < -5.0 and a.v > 2.0:
				frn += 1
				var fk := "%d,%d s%d v%d neden %s" % [roundi(a.x / 20.0) * 20, roundi(a.z / 20.0) * 20, int(T.bf[(a.bol[0].d >> 1) * T.BF + 6]), int(a.v * 3.6), ("#v%d" % int(a.engel.v * 3.6)) if a.engel else ("kav" if a.bol[0].s1 - a.s < 40.0 else "yol")]
				frl[fk] = frl.get(fk, 0) + 1
			if a.bekle > 45.0:
				uzun[a.no] = maxf(uzun.get(a.no, 0.0), a.bekle)
			if a.v < .3:
				duran += 1
			if a.bekle > 25.0 and not gor.has(a.no):
				var r := a # kuyrugun basi
				var z := 0
				while r.engel and r.engel.v < 1.0 and z < 40 and not (r.bol[0].isik >= 0 and r.s + r.hl > r.bol[0].dur - 3.0):
					r = r.engel
					z += 1
				if r.v > .5 or (r.bol[0].isik >= 0 and r.bekle < T.ev[r.bol[0].isik * 3] + 5.0): # isikta bekliyor
					continue
				gor[a.no] = true
				say.takilan += 1
				var w := yaz(T, r)
				var g := r
				for q in 4:
					if g.neden and g.neden != g and not g.bol[0].izin:
						g = g.neden
						w += "\n           <- " + yaz(T, g)
					elif g.engel and g.bol[0].izin and g.v < .5:
						g = g.engel
						w += "\n           <= " + yaz(T, g)
				ornek.takilan.append(w)
				if cizim.size() < 4:
					cizim.append(ciz(T, r, "takilan"))
			for k in range(j + 1, A.size()):
				var o := A[k]
				if absf(o.x - a.x) > 13.0 or absf(o.z - a.z) > 13.0 or absf(o.y - a.y) > 2.5 or not kutu_kutu(a, o, .12):
					continue
				var h := mini(a.no, o.no) * 100000 + maxi(a.no, o.no)
				if gor.has(h):
					continue
				gor[h] = true
				if a.uzak > 260.0:
					say.uzak += 1
					continue
				say.cakisma += 1
				if s.has("no") and a.no in s.no:
					print("\n".join(iz2))
				ornek.cakisma.append("aci %.0f " % rad_to_deg(acos(clampf(a.ux * o.ux + a.uz * o.uz, -1, 1))) + yaz(T, a) + "  <>  " + yaz(T, o))
				if cizim.size() < 12:
					cizim.append(ciz(T, a, "cakisma %d-%d" % [a.no, o.no]))
		if d and i % 24 == 0: # yolun disina tasan, duran seylere surtunen
			for a in A:
				if a.tun > 0 or a.uzak > 420.0:
					continue
				say.bak += 1
				var yu := d.yol_uzak(a.x, a.z)
				if yu > -a.hw + .15:
					say.kenar += 1
					ornek.kenar.append("%.0f %.0f %.2f tur %d kavsak %s" % [a.x, a.z, yu, a.tip, a.s > a.bol[0].s1])
				for q: float in [-1.0, 0.0, 1.0]:
					var p := Vector2(a.x, a.z) + Vector2(a.ux, a.uz) * (q * (a.hl - .95))
					if d.it(p, a.hw - .12)[1] != Vector2.ZERO:
						say.nesne += 1
						ornek.nesne.append("%.0f %.0f tur %d kavsak %s" % [p.x, p.y, a.tip, a.s > a.bol[0].s1])
						break
	if T.tram:
		print("tramvay %s: yakindan %d gecti, arabaya degen %d, araba yuzunden bekleme %%%.0f" % [s.ad, tg.size(), ornek.tramvay.size(), 100.0 * tb / maxf(ty, 1.0)])
	print("trafik %s: %d arac, ortalama hiz %.0f km/sa, duran %%%d, hesap ort %.2f en cok %.2f ms, %.0f sn'de %.0f sn denendi" % [s.ad, T.araclar.size(), hiz / maxi(top, 1) * 3.6, 100 * duran / maxi(top, 1), us / 1000.0 / N, en / 1000.0, (Time.get_ticks_msec() - bas) / 1000.0, N * dt])
	print("   cakisma %d (260 m otesi %d), isikta gecen %d (kirmizida %d), kaldirima tasan %d / %d, duran seye surtunen %d, takilan %d, 45 sn'den uzun duran %d (en cok %.0f), sert fren %d" % [say.cakisma, say.uzak, gecen, say.kirmizi, say.kenar, say.bak, say.nesne, say.takilan, uzun.size(), uzun.values().max() if uzun.size() else 0.0, frn])
	var sy := ""
	for k in snf:
		sy += " s%d ort %.0f en cok %.0f (%d)" % [k, snf[k][0] / snf[k][1] * 3.6, snf[k][2] * 3.6, snf[k][1]]
	print("   siniflar:", sy)
	if s.get("sn", 0) < 46 and frn > 25:
		var fa := frl.keys()
		fa.sort_custom(func(p: String, q: String) -> bool: return frl[p] > frl[q])
		print("   sert frenler: ", " | ".join(fa.slice(0, 14).map(func(p: String) -> String: return "%dx %s" % [frl[p], p])))
	for q: String in ornek:
		if ornek[q].size():
			print("   ", q, ": \n      ", "\n      ".join((ornek[q] as Array).slice(0, int(s.get("ornek", 6)))))
	var f := FileAccess.open(ProjectSettings.globalize_path("res://").path_join("../goruntu/_trf_%s.json" % s.ad), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(cizim))


static func yaz(T: Trafik, a: Trafik.Arac) -> String:
	var b := a.bol[0]
	var c := a.bol[1] if a.bol.size() > 1 else b
	return "#%d t%d (%.0f %.0f) v%.1f iv%.1f bag %d>%d don%d serit %d%d>%d dur%+.1f son%+.1f %s%s%s%s%s bekle %.0f engel %s neden %s" % [a.no, a.tip, a.x, a.z, a.v, a.iv, b.d, c.d, b.don, b.q0, b.q1, c.q0, a.s + a.hl - b.dur, a.s - c.s0, "izin " if b.izin else "", "izin2 " if c.izin else "", "ic " if a.cikis >= 0 else "", "kav " if b.kav else "", "isik%d" % T.isik_rengi(b.isik) if b.isik >= 0 else "", a.bekle, "#%d" % a.engel.no if a.engel else "-", ("yer yok" if a.neden == a else "#%d" % a.neden.no) if a.neden and not b.izin else "-"]


static func ciz(T: Trafik, m: Trafik.Arac, ad: String) -> Dictionary: # o anki durum: araclar ve yollari
	var L := []
	for a in T.araclar:
		if absf(a.x - m.x) < 45 and absf(a.z - m.z) < 45:
			var y := []
			for i in a.X.size():
				if a.S[i] > a.s - 6 and a.S[i] < a.s + 60:
					y.append_array([snappedf(a.X[i], .01), snappedf(a.Z[i], .01)])
			L.append({"no": a.no, "x": a.x, "z": a.z, "ux": a.ux, "uz": a.uz, "hl": a.hl, "hw": a.hw, "v": a.v, "izin": a.bol[0].izin, "ic": a.cikis >= 0, "bag": a.bol[0].d, "engel": a.engel.no if a.engel else 0, "yol": y, "isik": T.isik_rengi(a.bol[0].isik) if a.bol[0].isik >= 0 else -1})
	return {"ad": ad, "x": m.x, "z": m.z, "arac": L}


static func kutu_kutu(a: Trafik.Arac, b: Trafik.Arac, pay: float) -> bool: # iki yonlu dikdortgen ust uste mi (pay kadar kucultulmus)
	var d := Vector2(b.x - a.x, b.z - a.z)
	var U := [Vector2(a.ux, a.uz), Vector2(-a.uz, a.ux), Vector2(b.ux, b.uz), Vector2(-b.uz, b.ux)]
	var ha := Vector2(a.hl - pay, a.hw - pay)
	var hb := Vector2(b.hl - pay, b.hw - pay)
	for n: Vector2 in U:
		var ra := absf(n.dot(U[0])) * ha.x + absf(n.dot(U[1])) * ha.y
		var rb := absf(n.dot(U[2])) * hb.x + absf(n.dot(U[3])) * hb.y
		if absf(d.dot(n)) > ra + rb:
			return false
	return true


## Dar sokakta aracin onunde duran bisiklet: arac degmeden duruyor mu, yer aciyor mu
## Seritte yola bakarak duran bisikletlinin arkasina gelen arac: kamerayla bisiklet arasina giriyor mu, geciyor mu
static func arka(T: Trafik, ad: String, x: float, z: float, sn: float) -> void:
	var dt := 1.0 / 30.0
	T.g_dt = dt
	T.g_mer = Vector2(x, z)
	T.g_goz = Vector3(x, 40, z)
	T.g_kus = false
	T.g_yog = 1.0
	T.g_bis = PackedFloat32Array([0, 0, 0, 0, 0, 0])
	T._son_mer = Vector2(1e9, 1e9)
	for i in 400:
		T.saat_s += dt
		T._hesap()
	var top := {"deneme": 0, "kapatan sn": 0.0, "gecen": 0, "degen": 0, "durus araligi": []}
	var t := 0.0
	while t < sn:
		var a: Trafik.Arac = null
		for o in T.araclar:
			if o.S[-1] - o.s > 50.0 and o.v > 2.0 and o.bol[0].s1 - o.s > 34.0 and Vector2(o.x - x, o.z - z).length() < 260.0:
				a = o
				break
		if a == null:
			T.saat_s += dt
			T._hesap()
			t += dt
			continue
		T._yer(a, a.s + 24.0, 0)
		var px := T._px
		var pz := T._pz
		var py := T._py
		T._yer(a, a.s + 25.0, 0)
		var tx := T._px - px
		var tz := T._pz - pz
		var yan: float = [0.0, .6, -.6][top.deneme % 3]
		px -= tz * yan
		pz += tx * yan
		T.g_bis = PackedFloat32Array([px, pz, py, 0, 0, 1.0])
		T.g_goz = Vector3(px - tx * 4.3, py + 2, pz - tz * 4.3)
		T.g_bak = Vector3(tx, 0, tz)
		var son := 99.0
		var deg := false
		var gec := false
		for i in 360:
			T.saat_s += dt
			t += dt
			T._hesap()
			for o in T.araclar:
				var dx := px - o.x
				var dz := pz - o.z
				if absf(dx) + absf(dz) > 20.0 or absf(o.y - py) > 3.0:
					continue
				var f := dx * o.ux + dz * o.uz
				var y := -dx * o.uz + dz * o.ux
				if Vector2(maxf(absf(f) - o.hl, 0.0), maxf(absf(y) - o.hw, 0.0)).length() < .3:
					deg = true
				if o.ux * tx + o.uz * tz > .6 and absf(y) < o.hw + .3 and f - o.hl < 4.6 and f + o.hl > 0.0:
					top["kapatan sn"] += dt
				if o == a:
					if a.v < .1 and f > 0.0:
						son = f - a.hl
					gec = gec or f < -a.hl
		top.deneme += 1
		top.gecen += int(gec)
		top.degen += int(deg)
		if son < 90.0:
			top["durus araligi"].append(snappedf(son, .1))
	print("arka %s: %s" % [ad, top])


static func duran(T: Trafik, ad: String, x: float, z: float, sn: float) -> void:
	var dt := 1.0 / 30.0
	T.g_dt = dt
	T.g_mer = Vector2(x, z)
	T.g_goz = Vector3(x, 40, z)
	T.g_kus = false
	T.g_yog = 1.0
	T.g_bis = PackedFloat32Array([0, 0, 0, 0, 0, 0])
	T._son_mer = Vector2(1e9, 1e9)
	for i in 400:
		T.saat_s += dt
		T._hesap()
	var top := {"deneme": 0, "degen": 0, "cekilen": 0, "gecen": 0, "duran": 0, "yer": []}
	var t := 0.0
	while t < sn:
		var a: Trafik.Arac = null
		for o in T.araclar:
			var e := (o.bol[0].d >> 1) * 16
			if T.bf[e + 3] - T.bf[e + 2] < 5.4 and o.S[-1] - o.s > 62.0 and o.v > 2.0 and Vector2(o.x - x, o.z - z).length() < 260.0:
				a = o
				break
		if a == null:
			T.saat_s += dt
			T._hesap()
			t += dt
			continue
		T._yer(a, a.s + 24.0, 0)
		var px := T._px
		var pz := T._pz
		var py := T._py
		T._yer(a, a.s + 25.0, 0)
		var tx := T._px - px
		var tz := T._pz - pz
		var yan: float = [0.0, .7, -.7][top.deneme % 3]
		px -= tz * yan
		pz += tx * yan
		T.g_bis = PackedFloat32Array([px, pz, py, 0, 0, 1.0])
		T.g_goz = Vector3(px, py + 2, pz)
		T.g_bak = Vector3(-tx, 0, -tz)
		var en := 9.0
		var ger := 0.0
		var gec := false
		for i in 660:
			T.saat_s += dt
			t += dt
			T._hesap()
			var dx := px - a.x
			var dz := pz - a.z
			var f := dx * a.ux + dz * a.uz
			var y := -dx * a.uz + dz * a.ux
			var u := Vector2(maxf(absf(f) - a.hl, 0.0), maxf(absf(y) - a.hw, 0.0)).length() - .29
			en = minf(en, u)
			ger = maxf(ger, a.gv)
			if f < -a.hl - 1.0:
				gec = true
				break
		T.g_bis = PackedFloat32Array([0, 0, 0, 0, 0, 0])
		top.deneme += 1
		if en < 0.0:
			top.degen += 1
		if gec:
			top.gecen += 1
		elif ger > .1:
			top.cekilen += 1
		else:
			top.duran += 1
			top.yer.append("%d %d yan %.1f v %.1f iv %.1f bt %.1f u %.1f gy %.1f bag basi %.1f" % [px, pz, yan, a.v, a.iv, a.bt, en, T._geri_yer(a), a.s - a.bol[0].s0])
		for i in 90:
			T.saat_s += dt
			T._hesap()
	print("duran %s: %s" % [ad, top])


## Dar sokakta karsidan gelen bisiklete arac yol veriyor mu: bisiklet, aracin yolunu tersinden, kendi sagindan gider
static func karsi(T: Trafik, ad: String, x: float, z: float, sn: float) -> void:
	var dt := 1.0 / 30.0
	T.g_dt = dt
	T.g_mer = Vector2(x, z)
	T.g_goz = Vector3(x, 40, z)
	T.g_kus = false
	T.g_yog = 1.0
	T.g_bis = PackedFloat32Array([0, 0, 0, 0, 0, 0])
	T._son_mer = Vector2(1e9, 1e9)
	for i in 400:
		T.saat_s += dt
		T._hesap()
	var top := {"gecis": 0, "degen": 0, "en dar aralik": 9.0, "gecemedi": 0}
	var t := 0.0
	while t < sn:
		var a: Trafik.Arac = null
		for o in T.araclar:
			var e := (o.bol[0].d >> 1) * 16
			if T.bf[e + 3] - T.bf[e + 2] < 5.4 and o.S[-1] - o.s > 62.0 and o.v > 2.0 and Vector2(o.x - x, o.z - z).length() < 260.0:
				a = o
				break
		if a == null:
			T.saat_s += dt
			T._hesap()
			t += dt
			continue
		var s := a.s + 55.0
		var en := 9.0
		var ey := 0.0
		var yer := Vector4()
		var gec := false
		var k := 0
		for i in 900:
			s -= 3.4 * dt
			k = T._yer(a, s, 0)
			var px := T._px
			var pz := T._pz
			T._yer(a, s + 1.0, 0)
			var tx := T._px - px
			var tz := T._pz - pz
			var g := maxf(sqrt(tx * tx + tz * tz), .01)
			tx /= g
			tz /= g
			var e := (a.bol[0].d >> 1) * 16
			var w := minf((T.bf[e + 3] - T.bf[e + 2]) * .5 - .15, 1.5) # sokagin kendi sag kenari (aracin solu)
			px += tz * w
			pz -= tx * w
			T.g_bis = PackedFloat32Array([px, pz, T._py, -tx * 3.4, -tz * 3.4, 1.0])
			T.g_goz = Vector3(px, T._py + 2, pz)
			T.g_bak = Vector3(-tx, 0, -tz)
			T.saat_s += dt
			t += dt
			T._hesap()
			var dx := px - a.x
			var dz := pz - a.z
			var f := dx * a.ux + dz * a.uz
			var y := -dx * a.uz + dz * a.ux
			if absf(f) < a.hl + .9:
				if absf(y) - a.hw - .3 < en:
					en = absf(y) - a.hw - .3
					yer = Vector4(a.x, a.z, a.kay, a.v)
					ey = y
			if f < -a.hl - 2.0:
				gec = true
				break
			if s < a.S[0] + 2.0 or not T.araclar.has(a):
				break
		T.g_bis = PackedFloat32Array([0, 0, 0, 0, 0, 0])
		if en < 9.0:
			top.gecis += 1
			top["en dar aralik"] = minf(top["en dar aralik"], en)
			if en < 0.0:
				top.degen += 1
				print("      %.2f yer (%.0f %.0f) kay %.2f v %.1f yan %.2f " % [en, yer.x, yer.y, yer.z, yer.w, ey], yaz(T, a))
		if not gec:
			top.gecemedi += 1
		for i in 60:
			T.saat_s += dt
			T._hesap()
	print("karsidan %s: %s" % [ad, top])


## Seridin saginda giden bisiklete araclar carpiyor mu, gecebiliyor mu
static func bisiklet(T: Trafik, ad: String, x: float, z: float, sn: float, hz: float) -> void:
	var dt := 1.0 / 30.0
	T.g_dt = dt
	T.g_mer = Vector2(x, z)
	T.g_goz = Vector3(x, 40, z)
	T.g_kus = false
	T.g_yog = 1.0
	T.g_bis = PackedFloat32Array([0, 0, 0, 0, 0, 0])
	T._son_mer = Vector2(1e9, 1e9)
	for i in 600:
		T.saat_s += dt
		T._hesap()
	var top := {"carpma": 0, "gecen": 0, "en yakin gecis": 9.0, "yol": 0.0, "arkada bekleyen sn": 0.0, "goruntuyu kapatan sn": 0.0}
	var orn := []
	for tur in 4:
		var b: Trafik.Arac = null
		while b == null or T.bi[(b.bol[0].d >> 1) * 8 + 5] & 8 == 0 or Vector2(b.x - x, b.z - z).length() > 260.0 or T.araclar.any(func(o: Trafik.Arac) -> bool: return Vector2(o.x - b.x, o.z - b.z).length() < 9.0):
			var d := T._bag_l[T._rs.randi() % T._bag_l.size()]
			b = T._yeni(d, T.bi[(d >> 1) * 8 + 5], T._rs.randf_range(6.0, T.bf[(d >> 1) * 16] - 6.0))
		b.tip = 0
		b.kay = .8
		var onde := {}
		for i in int(sn / 4.0 / dt):
			var bb := b.bol[0]
			b.v = 0.0 if bb.isik >= 0 and T.isik_rengi(bb.isik) > 0 and absf(bb.dur - b.s - 1.5) < 1.5 else hz
			b.iv = 0.0
			T._ilerle(b, dt)
			if b.bol.size() < 2:
				break
			top.yol += b.v * dt
			T.g_bis = PackedFloat32Array([b.x, b.z, b.y, b.ux * b.v, b.uz * b.v, 1.0])
			T.g_goz = Vector3(b.x, b.y + 2, b.z)
			T.g_bak = Vector3(b.ux, 0, b.uz)
			T.saat_s += dt
			T._hesap()
			for a in T.araclar:
				var dx := b.x - a.x
				var dz := b.z - a.z
				if absf(dx) + absf(dz) > 24.0:
					continue
				var f := dx * a.ux + dz * a.uz
				var y := -dx * a.uz + dz * a.ux
				var u := Vector2(maxf(absf(f) - a.hl, 0.0), maxf(absf(y) - a.hw, 0.0)).length()
				if u < .32 and not onde.has(-a.no):
					onde[-a.no] = true
					top.carpma += 1
					orn.append("bisiklet v%.1f ileri %.1f yan %.1f <- %s" % [b.v, f, y, yaz(T, a)])
				if b.v < .5 and a.ux * b.ux + a.uz * b.uz > .6 and absf(y) < a.hw + .4 and f > a.hl and f - a.hl < 4.6:
					top["goruntuyu kapatan sn"] += dt
				if a.ux * b.ux + a.uz * b.uz > .9 and absf(y) < 5.0 and b.v > 1.0:
					if f > a.hl:
						onde[a.no] = -1
						if f < a.hl + 9.0 and absf(y) < 1.6:
							top["arkada bekleyen sn"] += dt
					elif f < -a.hl and onde.get(a.no, 0) == -1:
						onde[a.no] = 1
						top.gecen += 1
						top["en yakin gecis"] = minf(top["en yakin gecis"], absf(y) - a.hw)
	print("bisiklet %s: %.0f m gidildi, %s" % [ad, top.yol, top])
	for q: String in orn.slice(0, 8):
		print("      ", q)
