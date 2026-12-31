extends Node
## Otomatik deneme: belirli noktalardan goruntu alir, kare hizini olcer, test surusu yapar.
##   Godot --path oyun -- --test=<klasor> [--sahne=a,b,c]
var ana: Node3D
var sonuc := PackedStringArray()


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Ayrintili bolgeyi bu noktaya tasir ve butun parcalar hazir olana kadar bekler
func _yukle(x: float, z: float) -> void:
	var d: Dunya = ana.dunya
	ana.inis = {} # oyunun kendi penceresi bisikleti izler: once bisikleti oraya koy
	ana.kam.kip = 0
	ana.bis.sanal = Vector2.ZERO
	ana.bis.kontrol = false
	ana.bis.hiz = 0.0
	ana.bis.position = Vector3(x, 0, z)
	d.hizli = 2
	d.merkezle(x, z)
	while not d.tamam() or not d.hazir_mi(x, z):
		d.hizli = 2
		await get_tree().process_frame


func _olc(ad: String, isin := 25, say := 45) -> void:
	ana._onceki = Vector3.INF # han icinde kose golgesinin 1,7 sn'lik kapanisi olcume karismasin
	await _bekle(isin)
	var t := Time.get_ticks_usec()
	var en := 0.0
	var son := t
	var isl := 0
	var pr := [0, 0, 0, 0] # is parcaciklarinda gecen sure: trafik, yaya, tramvay, yolcu
	for i in say:
		await get_tree().process_frame
		var s := Time.get_ticks_usec()
		isl += ana.islem_us
		pr[0] += ana.trafik.sure_us if ana.trafik else 0
		pr[1] += ana.yaya.sure_us if ana.yaya else 0
		pr[2] += ana.dunya.tram.yuru.sure_us if ana.dunya.tram.yuru else 0
		en = maxf(en, (s - son) / 1000.0)
		son = s
	var ms := (Time.get_ticks_usec() - t) / 1000.0 / say
	var v := get_viewport().get_viewport_rid()
	var cpu := RenderingServer.viewport_get_measured_render_time_cpu(v) + RenderingServer.get_frame_setup_time_cpu()
	sonuc.append("%-14s %5.1f kare/sn  ort %5.2f ms  en kotu %5.1f ms  gpu %5.2f ms  kod %.2f + cizim %.1f ms  cizim %d  ucgen %.2f M  vram %d MB  | trafik %.1f yaya %.1f tram %.1f ms" % [ad, 1000.0 / ms, ms, en, RenderingServer.viewport_get_measured_render_time_gpu(v), isl / 1000.0 / say, cpu, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0), pr[0] / 1000.0 / say, pr[1] / 1000.0 / say, pr[2] / 1000.0 / say])
	print(sonuc[-1])
	get_viewport().get_texture().get_image().save_jpg(ana.test_yol + "/" + ad + ".jpg", .9)


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0 if OS.get_cmdline_user_args().has("--serbest") else 60 # test gorunmeden, kullanici baska is yaparken calisir: ekran kartini doldurma
	print("ekran %d Hz, vsync %d, pencere %s, kip %d" % [DisplayServer.screen_get_refresh_rate(), DisplayServer.window_get_vsync_mode(), DisplayServer.window_get_size(), DisplayServer.window_get_mode()])
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var secim := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sahne="):
			secim = a.trim_prefix("--sahne=").split(",")
	var S: Array = JSON.parse_string(FileAccess.get_file_as_string("res://olcum.json"))
	for s: Dictionary in S:
		if not secim.is_empty() and not secim.has(s.ad):
			continue
		ana.mevsim = s.get("mevsim", 20.0)
		ana.hava.sec(int(s.get("hava", 0)), true)
		ana.yansima = s.get("ssr", true)
		ana.yans_sec = float(s.get("yans", -1.0))
		ana.saat_ayarla(s.get("saat", 17.6))
		if ana.dunya.han:
			ana.dunya.han.kapat(s.get("kapa", ""))
			if ana.trafik.yaya:
				ana.trafik.yaya.sabit_acik = not str(s.get("kapa", "")).contains("kisi")
		get_viewport().use_occlusion_culling = s.get("ort", true)
		ana.kose_sec = int(s.get("ssao", -1))
		if s.has("golge"):
			ana.gunes.light_energy = 1.0
			RenderingServer.light_set_shadow(ana.gunes.get_base(), s.golge)
		if s.tur == "sur" or s.tur == "goz":
			ana.etiketler.visible = false
			await _yukle(s.x, s.z)
			var k: Array = ana.dunya.en_yakin_yol(s.x, s.z)
			var d: Vector2 = k[1]
			var yon: float = atan2(-d.x, -d.y)
			if absf(angle_difference(yon, deg_to_rad(s.get("yon", 0)))) > PI / 2:
				yon += PI
			ana.bis.kontrol = false
			if s.has("kot"): # tam bu nokta, araziye gore bu yukseklikteki yuzey (kopru ustu, alt gecit)
				ana.bis.koy(Vector2(s.x, s.z), deg_to_rad(s.yon), ana.dunya.arazi(s.x, s.z) + s.kot)
			else:
				ana.bis.koy(k[0], yon if not s.has("tam") else deg_to_rad(s.yon))
			ana.kam.kip = 1 if s.tur == "goz" else 0
			ana.kam.sapma = Vector2(deg_to_rad(s.get("bak", 0)), deg_to_rad(s.get("egil", 0)))
			ana.kam.ani()
			ana.bis.sanal = Vector2(0.0001, s.get("gaz", 0.0))
			await _isit(s)
			await _olc(s.ad, int(s.get("kare", 25)))
			if s.has("simsek"): # simsegin cakdigi an
				ana.hava.simsek = 1.2
				await _bekle(2)
				get_viewport().get_texture().get_image().save_jpg(ana.test_yol + "/" + s.ad + "_s.jpg", .9)
			ana.bis.sanal = Vector2.ZERO
		elif s.tur == "git": # menudeki listeden secilmis gibi
			var yb: Array = ana.YERLER[int(s.g)][1][int(s.i)]
			ana._yere_git(int(s.g), int(s.i))
			var gt := Time.get_ticks_msec()
			while not ana.inis.is_empty():
				await get_tree().process_frame
			if Time.get_ticks_msec() - gt > 100: # kamera yukaridan inene kadar
				await get_tree().create_timer(3.0).timeout
			while ana.kam.gec < 1.0: # ust ustune cekimde de gecis bitsin
				await get_tree().process_frame
			ana.bis.kontrol = false
			print("git %s: %d ms sonra (%.0f, %.0f) yon %.0f, %s" % [yb[0], Time.get_ticks_msec() - gt, ana.bis.position.x, ana.bis.position.z, rad_to_deg(ana.bis.yon), ana.dunya.en_yakin_yol(ana.bis.position.x, ana.bis.position.z)[2]])
			ana.olcek_testi = s.get("oto", false) # oto: oyundaki gibi cozunurluk kendini ayarlasin
			await _isit(s)
			await _olc(s.ad, int(s.get("kare", 25)))
			if ana.olcek_testi:
				print("   kendiliginden olcek %.2f" % get_viewport().scaling_3d_scale)
				ana.olcek_testi = false
				ana._olcek_yaz(0)
		elif s.tur == "dok": # bir yerin duvar cizgileri ve bina yukseklikleri
			await _dok(s)
		elif s.tur == "ses": # sesi hoparlore vermeden dinler: duzeyler ve kayit
			await _ses(s)
		elif s.tur == "gecis": # hava degisirken: kare suresi, semsiyeler, ara goruntuler
			await _gecis(s)
		elif s.tur == "kus":
			ana.etiketler.visible = s.get("etiket", true)
			ana.hud.visible = s.get("yazi", true)
			var pn: Array = s.get("pencere", [s.x, s.z]) # ayrintili bolge baska yerde olsun: uzak kopyayla karsilastirma
			await _yukle(pn[0], pn[1])
			ana.bis.kontrol = false
			ana.kam.kip = 2
			ana.kam.hareket = false
			ana.kam.gec = 1.0
			ana.kam.ky = deg_to_rad(s.yon)
			ana.kam.ke = deg_to_rad(s.egil)
			ana.kam._hedef = Vector3(s.x, ana.dunya.yukseklik(s.x, s.z) + s.yuk, s.z)
			await _bekle(2)
			ana.dunya.hizli = 2
			while not ana.dunya.tamam():
				await get_tree().process_frame
			await _isit(s)
			await _olc(s.ad)
			if s.has("dur"): # --gpu-profile dokumu icin sahnede bekler
				await get_tree().create_timer(float(s.dur)).timeout
			if s.has("profil"):
				if int(s.profil) == 1:
					await _profil_tr()
				elif int(s.profil) == 3:
					await _profil_tur()
				else:
					await _profil({"sec": s.get("sec", "")})
			ana.hud.visible = true
		elif s.tur == "foto": # gercek fotografin cekildigi yerden, ayni mercekle
			ana.etiketler.visible = false
			await _yukle(s.x, s.z)
			ana.bis.kontrol = false
			ana.bis.visible = false
			ana.hud.visible = false
			ana.kam.kip = 2
			ana.kam.hareket = false
			ana.kam.gec = 1.0
			ana.kam.ky = -deg_to_rad(s.a)
			ana.kam.ke = deg_to_rad(s.e)
			ana.kam._hedef = Vector3(s.x, s.y, s.z)
			ana.kam.foto_fov = rad_to_deg(atan(s.boy * .5 / s.f)) * 2.0
			await _bekle(3)
			await _olc(s.ad, 12)
			ana.kam.foto_fov = 0.0
			ana.bis.visible = true
			ana.hud.visible = true
		elif s.tur == "sofor": # bisikletin cevresinden: aci (0 arkadan, 90 sagdan), uzaklik, yukseklik, krank, kos, don
			await _sofor(s)
		elif s.tur == "model": # modelleri bos bir duzlukte yan yana goster
			await _model(s)
		elif s.tur == "rampa":
			await _rampa(s)
		elif s.tur == "hanyol":
			await _hanyol(s)
		elif s.tur == "hat":
			await _hat(s)
		elif s.tur == "trafik":
			await _trafik(s)
		elif s.tur == "yaya": # yayalari oyunun duvar ve esyalariyla sina
			await _yukle(s.x, s.z)
			ana.bis.kontrol = false
			ana.trafik.bekle_bitsin()
			ana.trafik.zemin_al()
			ana.set_process(false)
			YayaDene.sina(ana.trafik, ana.yaya, {"ad": s.ad, "x": s.x, "z": s.z, "sn": s.get("sn", 40.0), "saat": s.get("saat", 15.0)}, ana.dunya)
			ana.set_process(true)
		elif s.tur == "yakin": # sokaktaki en kalabalik yayalara yakindan bak
			await _yakin(s)
		elif s.tur == "carp": # yayanin ustune sur: cekiliyor mu, carpinca ne oluyor
			await _yukle(s.x, s.z)
			await _isit(s)
			ana.kam.kip = 0
			var kacan := 0
			var degen := 0
			var durmus := 0
			var ic := 0
			for n in 24:
				ana.trafik.bekle_bitsin()
				var L: Array = ana.yaya.kisiler.filter(func(k: Yaya.Kisi) -> bool: return Vector2(k.x - s.x, k.z - s.z).length() < 90.0 and not k.dar)
				if L.is_empty():
					break
				var k: Yaya.Kisi = L[(n * 7) % L.size()]
				var a := Vector2(-k.ux, -k.uz).rotated((n % 3 - 1) * .5) * (7.0 if n % 2 else -7.0)
				var p := Vector2(k.x, k.z) + a
				if ana.dunya.it(p, .4, k.y)[1] != Vector2.ZERO:
					continue
				ana.bis.kontrol = false
				ana.bis.koy(p, atan2(a.x, a.y))
				ana.bis.hiz = 5.5
				ana.kam.ani()
				var enaz := 9.0
				for i in 100:
					ana.bis.sanal = Vector2(0.0001, .4)
					await get_tree().process_frame
					enaz = minf(enaz, Vector2(k.x - ana.bis.position.x, k.z - ana.bis.position.z).length())
					if i == 74 and n == 2:
						get_viewport().get_texture().get_image().save_jpg(ana.test_yol + "/" + s.ad + ".jpg", .9)
				if enaz > .62:
					kacan += 1
				else:
					degen += 1
				if enaz < .22:
					ic += 1
				if absf(ana.bis.hiz) < .5:
					durmus += 1
			ana.bis.sanal = Vector2.ZERO
			print("%s: ustune surulen %d yaya: %d yol verdi, %d degdi (%d icinden gecti), %d kez bisiklet durdu" % [s.ad, kacan + degen, kacan, degen, ic, durmus])
		elif s.tur == "olcek": # agir sahnede cozunurluk kademesi kendiliginden iniyor, hafifleyince cikiyor mu
			await _yukle(s.x, s.z)
			ana.olcek_testi = true
			for agir: bool in [true, false]:
				if agir:
					get_viewport().msaa_3d = Viewport.MSAA_8X
					ana.cevre.ssil_enabled = true
				else:
					ana.kalite_ayarla(ana.kalite)
					ana._olcek_yaz(2)
					get_viewport().msaa_3d = Viewport.MSAA_DISABLED
					ana.gunes.shadow_enabled = false
					ana.cevre.ssao_enabled = false
				var on: int = ana.olcek_no
				var son := 0
				for i in 1500:
					var t := Time.get_ticks_usec()
					await get_tree().process_frame
					if ana.olcek_no != on:
						on = ana.olcek_no
						son = i
						await get_tree().process_frame
						print("   kare %d: olcek %.2f, gpu %.1f ms, kare suresi %.1f ms, gecis karesi %.1f ms" % [i, get_viewport().scaling_3d_scale, ana._gpu_ort, ana._sure_ort * 1000.0, (Time.get_ticks_usec() - t) / 1000.0])
			ana.gunes.shadow_enabled = true
			ana.kalite_ayarla(ana.kalite)
			ana.olcek_testi = false
		elif s.tur == "tus":
			await _tus()
		elif s.tur == "boru":
			_boru()
		elif s.tur == "ray":
			await _ray()
		elif s.tur == "profil":
			await _profil(s)
		elif s.tur == "duvar":
			await _duvar(s)
		elif s.tur == "nesne":
			await _nesne(s)
		elif s.tur == "uzun":
			await _uzun(s)
		elif s.tur == "gezi": # yol boyunca kendi kendine surus
			await _gezi(s)
		elif s.tur == "tum":
			await _tum(s)
	print("boru hatti: yuzey %d cizim %d ozel %d ag %d tuval %d" % [Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS)])
	print("SONUC_TAMAM")
	get_tree().quit()


## O ana kadar derlenen cizim hatti sayisi (takilmanin nedeni ilk kez gorulen malzeme mi?)
func _derleme() -> int:
	var t := 0
	for i in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		t += RenderingServer.get_rendering_info(i)
	return t


func _sofor(s: Dictionary) -> void:
	ana.etiketler.visible = false
	await _yukle(s.x, s.z)
	var k: Array = ana.dunya.en_yakin_yol(s.x, s.z)
	var d: Vector2 = k[1]
	ana.bis.kontrol = false
	ana.bis.koy(k[0], atan2(-d.x, -d.y))
	ana.hud.visible = false
	ana.kam.kip = 2
	ana.kam.hareket = false
	ana.kam.gec = 1.0
	await _bekle(3)
	ana.bis.krank = deg_to_rad(s.get("krank", 40.0))
	ana.bis.kos = s.get("kos", 0.0)
	ana.bis.don = s.get("don", 0.0)
	var a: float = ana.bis.yon + deg_to_rad(s.aci)
	var h: Vector3 = ana.bis.position + Vector3(0, s.get("bak", .95), 0)
	var c := h + Vector3(sin(a) * s.uz, s.get("yuk", .4), cos(a) * s.uz)
	var o := (h - c).normalized()
	ana.kam._hedef = c
	ana.kam.ky = atan2(-o.x, -o.z)
	ana.kam.ke = asin(o.y)
	ana.kam.foto_fov = s.get("fov", 40.0)
	ana.bis.set_process(false)
	await _bekle(2)
	ana.bis.krank = deg_to_rad(s.get("krank", 40.0))
	ana.bis.kos = s.get("kos", 0.0)
	ana.bis.don = s.get("don", 0.0)
	ana.bis.dondur = true
	await _olc(s.ad, 6, 10)
	ana.bis.dondur = false
	ana.kam.foto_fov = 0.0
	ana.hud.visible = true


func _dok(s: Dictionary) -> void:
	var d: Dunya = ana.dunya
	await _yukle(s.x, s.z)
	var r: float = s.get("r", 6.0)
	var P := d.parca(s.x, s.z)
	for e in range(0, P.sg.size(), 4):
		var a := Vector2(P.sg[e] + P.x0 + 240.0, P.sg[e + 1] + P.z0 + 240.0)
		var b := Vector2(P.sg[e + 2] + P.x0 + 240.0, P.sg[e + 3] + P.z0 + 240.0)
		if Geometry2D.get_closest_point_to_segment(Vector2(s.x, s.z), a, b).distance_to(Vector2(s.x, s.z)) < r:
			print("   duvar %.2f %.2f -> %.2f %.2f" % [a.x, a.y, b.x, b.y])
	for j in range(-int(r * 2), int(r * 2) + 1):
		var t := ""
		for i in range(-int(r * 2), int(r * 2) + 1):
			t += "%3d" % roundi(d.bina_ust(s.x + i * .5, s.z + j * .5))
		print("   %8.1f %s" % [s.z + j * .5, t])
	if s.has("yuz"): # yapi yuzeyinin araziye gore kotu (dm); . yuzey yok
		for j in range(-int(r * 2), int(r * 2) + 1):
			var t := ""
			for i in range(-int(r * 2), int(r * 2) + 1):
				var x: float = s.x + i * .5
				var z: float = s.z + j * .5
				t += "%4d" % roundi((d.kopru.kot - d.arazi(x, z)) * 10.0) if d.kopru.bul(x, z, s.yuz) else "   ."
			print("   %8.1f %s" % [s.z + j * .5, t])


func _ses(s: Dictionary) -> void:
	if ana.ses == null:
		print("ses: yok (surucu %s)" % AudioServer.get_driver_name())
		return
	var S: Ses = ana.ses
	S.odak = true
	S.duzey = 1.0
	var c := AudioEffectCapture.new()
	c.buffer_length = 2.0
	AudioServer.add_bus_effect(0, c)
	ana.etiketler.visible = false
	for q: Dictionary in s.anlar:
		ana.hava.sec(int(q.get("hava", 0)), true)
		ana.saat_ayarla(q.get("saat", 15.0))
		await _yukle(q.x, q.z)
		if q.has("kot"):
			ana.bis.koy(Vector2(q.x, q.z), deg_to_rad(q.yon), ana.dunya.arazi(q.x, q.z) + q.kot)
		else:
			var k: Array = ana.dunya.en_yakin_yol(q.x, q.z)
			ana.bis.koy(k[0], atan2(-k[1].x, -k[1].y))
		ana.kam.kip = 2 if q.has("yuk") else 0
		if q.has("yuk"):
			ana.kam.hareket = false
			ana.kam.gec = 1.0
			ana.kam.ke = -.4
			ana.kam._hedef = Vector3(q.x, ana.dunya.yukseklik(q.x, q.z) + q.yuk, q.z)
		else:
			ana.kam.ani()
		ana.bis.hiz = q.get("hiz", 0.0)
		ana.bis.sanal = Vector2(0.0001, q.get("gaz", 0.0))
		await _isit({"isit": 18.0, "tram": q.tram} if q.has("tram") else {"isit": 18.0})
		await get_tree().create_timer(1.6).timeout
		if q.has("simsek"):
			ana.hava.simsek = 1.2
			S._ara = 0.0
		c.clear_buffer()
		var b := PackedByteArray()
		var kt := 0.0
		var tp := 0.0
		var n := 0
		var sn: float = q.get("sn", 4.0)
		var t0 := Time.get_ticks_msec()
		var kd := 0
		var say := 0
		while Time.get_ticks_msec() - t0 < sn * 1000.0:
			if q.has("tut"): # hizi sabit tut
				ana.bis.hiz = q.hiz
			await get_tree().process_frame
			kd += ana.islem_us
			say += 1
			var f := c.get_buffer(c.get_frames_available())
			var w := PackedByteArray()
			w.resize(f.size() * 4)
			for i in f.size():
				var v := f[i]
				kt += v.x * v.x + v.y * v.y
				tp = maxf(tp, maxf(absf(v.x), absf(v.y)))
				w.encode_s16(i * 4, int(clampf(v.x, -1, 1) * 32767.0))
				w.encode_s16(i * 4 + 2, int(clampf(v.y, -1, 1) * 32767.0))
			n += f.size()
			b.append_array(w)
		var W := AudioStreamWAV.new()
		W.format = AudioStreamWAV.FORMAT_16_BITS
		W.stereo = true
		W.mix_rate = int(AudioServer.get_mix_rate())
		W.data = b
		W.save_to_wav(ana.test_yol + "/ses_" + q.ad + ".wav")
		var cl := PackedStringArray()
		for ad: String in Ses.DONGU:
			if S.kaz[ad] > .004:
				cl.append("%s %.2f" % [ad, S.kaz[ad]])
		for y: Array in S._tram:
			if y[0] != null:
				cl.append("tram v%.1f %s" % [y[0].v, S.bilgi.tram[S._tram.find(y)]])
		sonuc.append("ses %-10s ort %6.1f dB  tepe %5.1f dB  %.1f sn  kod %.2f ms  | %s | araclar %s insan %.1f" % [q.ad, 10.0 * log(maxf(kt / maxf(n * 2.0, 1.0), 1e-9)) / log(10.0), 20.0 * log(maxf(tp, 1e-5)) / log(10.0), n / AudioServer.get_mix_rate(), kd / 1000.0 / say, ", ".join(cl), S.bilgi.arac.map(func(v: float) -> String: return "%.2f" % v), S.bilgi.insan])
		print(sonuc[-1])
	ana.bis.sanal = Vector2.ZERO


func _gecis(s: Dictionary) -> void:
	ana.etiketler.visible = false
	await _yukle(s.x, s.z)
	var k: Array = ana.dunya.en_yakin_yol(s.x, s.z)
	var d: Vector2 = k[1]
	var yon: float = atan2(-d.x, -d.y)
	if absf(angle_difference(yon, deg_to_rad(s.get("yon", 0)))) > PI / 2:
		yon += PI
	ana.bis.koy(k[0], yon)
	ana.kam.kip = 0
	ana.kam.ani()
	await _isit(s)
	await _bekle(40)
	var L: Array = s.havalar # [hava, sure] sirasi
	var hf := 0
	for q: Array in L:
		ana.hava.sec(int(q[0]))
		var t := 0.0
		var en := 0.0
		var uzun := 0
		var n := 0
		var cek := float(q[1]) * .45
		while t < float(q[1]):
			var a := Time.get_ticks_usec()
			await get_tree().process_frame
			var ms := (Time.get_ticks_usec() - a) / 1000.0
			t += ms / 1000.0
			n += 1
			en = maxf(en, ms)
			if ms > 19.0:
				uzun += 1
			if t > cek or t >= float(q[1]):
				cek = 1e9
				var ac := 0
				var dr := 0
				var kp := 0
				ana.trafik.bekle_bitsin()
				for o: Yaya.Kisi in ana.yaya.kisiler:
					if o.sem:
						ac += int(o.sa > .95)
						dr += int(o.mola > 0.0)
						kp += int(o.sa < .05)
				print("%s_%s: t %.1f  %s  d %s  islak %.2f kar %.2f golge %.2f  kisi %d semsiye acik %d kapali %d duran %d" % [s.ad, "abcdefghijkl"[hf], t, ana.hava.ad(), ana.hava.d, ana.hava.islak, ana.hava.kar_ort, ana.hava.golge_pay, ana.yaya.sayi, ac, kp, dr])
				get_viewport().get_texture().get_image().save_jpg(ana.test_yol + "/" + s.ad + "_" + "abcdefghijkl"[hf] + ".jpg", .9)
				hf += 1
				if t < float(q[1]):
					await _bekle(2)
		sonuc.append("%-10s %-16s %.1f kare/sn  en kotu %.1f ms  19 ms ustu %d / %d kare" % [s.ad, ana.hava.ad(), n / t, en, uzun, n])
		print(sonuc[-1])


func _yakin(s: Dictionary) -> void:
	ana.etiketler.visible = false
	await _yukle(s.x, s.z)
	var yk: Array = ana.dunya.en_yakin_yol(s.x, s.z)
	ana.bis.kontrol = false
	ana.bis.koy(yk[0], atan2(-yk[1].x, -yk[1].y))
	ana.hud.visible = false
	await _isit({"isit": s.get("isit", 30.0)})
	await _bekle(3)
	var T: Trafik = ana.trafik
	T.bekle_bitsin()
	var L: Array[Yaya.Kisi] = []
	for k in ana.yaya.kisiler:
		L.append(k)
		L.append_array(k.grup)
	var en := []
	for k in L:
		if Vector2(k.x - s.x, k.z - s.z).length() > s.get("cap", 90.0) or (s.get("yuruyen", false) and k.ayakta):
			continue
		var n := 0.0
		for o in L:
			var u := Vector2(o.x - k.x, o.z - k.z).length()
			if u < 9.0:
				n += 1.0 - u / 12.0
		en.append([n, k])
	en.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var se: Yaya.Kisi = en[mini(int(s.get("sira", 0)), en.size() - 1)][1]
	var f := Vector2(se.ux, se.uz)
	var enk := 1e9
	var c := Vector3.ZERO
	for q in 12: # onunde, arada duvar olmayan bir yer
		var a := (q >> 1) * .35 * (1.0 if q % 2 else -1.0) + .30
		for u: float in [s.get("uz", 4.5), s.get("uz", 4.5) * .7]:
			var p := Vector2(se.x, se.z) + f.rotated(a) * u
			var kotu := absf(a) * .3 + (1.5 if u < s.get("uz", 4.5) else 0.0)
			for w in 8:
				var m := Vector2(se.x, se.z).lerp(p, (w + 1) / 8.0)
				if ana.dunya.it(m, .35, se.y)[1] != Vector2.ZERO:
					kotu += 2.0
			if kotu < enk:
				enk = kotu
				c = Vector3(p.x, se.y + s.get("yuk", 1.55), p.y)
	var h := Vector3(se.x, se.y + s.get("bak", 1.05), se.z)
	var o := (h - c).normalized()
	ana.bis.position.y -= 300.0 # surucu goruntuye girmesin
	ana.bis.set_process(false)
	ana.kam.kip = 2
	ana.kam.hareket = false
	ana.kam.gec = 1.0
	ana.kam._hedef = c
	ana.kam.ky = atan2(-o.x, -o.z)
	ana.kam.ke = asin(o.y)
	ana.kam.foto_fov = s.get("fov", 60.0)
	print("%s: kisi tip %s x %.1f z %.1f hiz %.2f" % [s.ad, Insan.TUR[se.tip], se.x, se.z, se.v])
	await _bekle(3)
	await _olc(s.ad, 6, 6)
	ana.bis.position.y += 300.0
	ana.kam.foto_fov = 0.0
	ana.hud.visible = true


func _model(s: Dictionary) -> void:
	ana.etiketler.visible = false
	await _yukle(s.x, s.z)
	ana.bis.kontrol = false
	ana.bis.visible = false
	ana.hud.visible = false
	var kok := Node3D.new()
	add_child(kok)
	var y0: float = ana.dunya.yukseklik(s.x, s.z) + 60.0
	var yer := MeshInstance3D.new()
	yer.mesh = BoxMesh.new()
	yer.mesh.size = Vector3(80, .2, 80)
	var ym := StandardMaterial3D.new()
	ym.albedo_color = Color(.36, .355, .345)
	ym.roughness = .95
	yer.mesh.material = ym
	yer.position = Vector3(s.x, y0 - .1, s.z)
	kok.add_child(yer)
	for q: Array in s.get("insan", []): # tur, x, z, yon, [renk tohumu, yuruyus klibi, evre, durus klibi, evre, durus payi], ayrinti
		var o: Array = q[4]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.instance_count = 1
		mm.mesh = Insan.model(q[0], int(q[5]) if q.size() > 5 else 0)
		mm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, deg_to_rad(q[3] + 180.0)).scaled(Vector3.ONE * float(Insan.boy.get(q[0], 1.0))), Vector3.ZERO))
		mm.set_instance_custom_data(0, Color(o[0], Insan.kl(o[1], o[2]), Insan.kl(o[3], o[4]), o[5]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Insan.malzeme({"kaba": q.size() > 5 and int(q[5]) > 1})
		mi.position = Vector3(s.x + q[1], y0, s.z + q[2])
		kok.add_child(mi)
	for q: Array in s.liste: # tur, x, z, yon, [4 deger]
		for e: Array in ana.dunya.tur_ad[q[0]]:
			if s.get("lod", 0.0) < e[1] or (e[2] > 0 and s.get("lod", 0.0) > e[2]):
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.instance_count = 1
			mm.mesh = e[0]
			mm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, deg_to_rad(q[3])), Vector3.ZERO))
			var o: Array = q[4]
			mm.set_instance_custom_data(0, Color(o[0], o[1], o[2], o[3]))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.position = Vector3(s.x + q[1], y0, s.z + q[2])
			kok.add_child(mi)
	ana.kam.kip = 2
	ana.kam.hareket = false
	ana.kam.gec = 1.0
	ana.kam.ky = -deg_to_rad(s.a)
	ana.kam.ke = deg_to_rad(s.e)
	ana.kam._hedef = Vector3(s.x + s.kx, y0 + s.ky, s.z + s.kz)
	ana.kam.foto_fov = s.get("fov", 40.0)
	await _bekle(3)
	await _olc(s.ad, 12, 20)
	ana.kam.foto_fov = 0.0
	ana.bis.visible = true
	ana.hud.visible = true
	kok.queue_free()


func _gezi(s: Dictionary) -> void:
	ana.etiketler.visible = false
	ana.bis.kontrol = false
	ana.kam.kip = 0
	ana.kam.sapma = Vector2.ZERO
	await _yukle(s.x, s.z)
	var k: Array = ana.dunya.en_yakin_yol(s.x, s.z)
	ana.bis.koy(k[0], atan2(-k[1].x, -k[1].y) + (PI if s.get("ters", false) else 0.0))
	ana.kam.ani()
	await _bekle(20)
	for q: String in ana.dunya.sayac:
		ana.dunya.sayac[q] = 0
	var bas: float = ana.bis.yol
	var carpma := 0
	var t := 0.0
	var kareler := PackedFloat32Array()
	var vmax := 0.0
	var son := Time.get_ticks_usec()
	var duvar_ici := 0
	var kodmax := 0
	var agir := []
	var onder := _derleme()
	while t < float(s.get("sure", 20)):
		var p := Vector2(ana.bis.position.x, ana.bis.position.z)
		var f := Vector2(-sin(ana.bis.yon), -cos(ana.bis.yon))
		var q: Vector2 = p + f * (4.0 + ana.bis.hiz * .8)
		var y: Array = ana.dunya.en_yakin_yol(q.x, q.y)
		var h: Vector2 = y[0] - p
		var a := angle_difference(ana.bis.yon, atan2(-h.x, -h.y))
		ana.bis.sanal = Vector2(clampf(a * 2.4, -1, 1), 1.0 if absf(a) < .5 or ana.bis.hiz < 3 else -.3)
		ana.bis.kos = 1.0
		if s.has("zorla"): # hep ayni hizda: parca sinirlarini cabuk gecsin
			ana.bis.hiz = s.zorla
		await get_tree().process_frame
		var n := Time.get_ticks_usec()
		var dt := (n - son) / 1e6
		son = n
		t += dt
		kareler.append(dt * 1000.0)
		kodmax = maxi(kodmax, ana.islem_us)
		var der := _derleme()
		if dt > .020:
			agir.append("%.1fsn: %.0fms (yuklenen %d, silinecek %d, derleme +%d, kod %.1f, cizim %.1f, gpu %.1f)" % [t, dt * 1000, ana.dunya.sayac.yuklenen, ana.dunya._cop.size(), der - onder, ana.islem_us / 1000.0, RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()), RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())])
		onder = der
		vmax = maxf(vmax, ana.bis.hiz)
		if ana.bis.sarsinti > .2 and ana.bis.sarsinti < 1.01 and fmod(t, 1.0) < dt:
			carpma += 1
		var u: float = ana.dunya.bina_ust(ana.bis.position.x, ana.bis.position.z)
		if u > 2.0 and _icerde(p.x, p.y): # duvara surtunmek sayilmaz
			duvar_ici += 1
			if duvar_ici % 10 == 1:
				print("   duvar ici: %.2f,%.2f yon %.0f hiz %.1f yola %.1f bina %.1f" % [p.x, p.y, rad_to_deg(ana.bis.yon), ana.bis.hiz, ana.dunya.yol_uzak(p.x, p.y), u])
	ana.bis.sanal = Vector2.ZERO
	ana.bis.kos = 0.0
	var W: Dictionary = ana.dunya.sayac
	print("   parca: %d yuklendi, ort %.0f ms, en uzun %.0f ms, gosterme en cok %.1f ms" % [W.yuklenen, W.kur_ms / maxi(1, W.yuklenen), W.en_ms, W.goster_us / 1000.0])
	kareler.sort()
	var m := 0.0
	for v in kareler:
		m += v
	print("gezi: %.0f m, en hizli %.0f km/sa, ort %.1f kare/sn, %%1 en dusuk %.1f kare/sn, carpma %d, duvar icinde kare %d" % [ana.bis.yol - bas, vmax * 3.6, 1000.0 * kareler.size() / m, 1000.0 / kareler[int(kareler.size() * .99)], carpma, duvar_ici])
	print("   kod en cok %.1f ms, 20 ms ustu %d kare: %s" % [kodmax / 1000.0, agir.size(), agir.slice(0, 8)])
	get_viewport().get_texture().get_image().save_jpg(ana.test_yol + "/" + s.ad + ".jpg", .9)


## Kale'ye gercek yolundan cikar: tas kapi, avlu, kule, kopru, merdiven, teras, ana kapi, gecit, ic avlu
func _rampa(s: Dictionary) -> void:
	var b: Node3D = ana.bis
	var r: PackedVector3Array = ana.dunya.kale.rampa
	await _yukle(r[0].x, r[0].z)
	b.kontrol = false
	ana.etiketler.visible = false
	ana.kam.kip = 0
	ana.kam.sapma = Vector2.ZERO
	b.koy(Vector2(r[0].x, r[0].z), atan2(r[0].x - r[1].x, r[0].z - r[1].z))
	ana.kam.ani()
	var hed: Array[Vector2] = []
	for i in range(1, r.size()):
		hed.append(Vector2(r[i].x, r[i].z))
	hed.append_array(ana.dunya.kale.gezinti.slice(1))
	var t := 0.0
	var k := 0
	var foto := 0
	var adim := 0
	var sapma := 0.0
	var dur := 0.0
	while k < hed.size() and t < float(s.get("sure", 90)):
		var p := Vector2(b.position.x, b.position.z)
		if p.distance_to(hed[k]) < 1.3:
			if k < r.size() - 1: # yol yuksekligi plandakiyle ayni mi (kopru altina ya da dama dusmesin)
				sapma = maxf(sapma, absf(ana.dunya.yukseklik(p.x, p.y, b.position.y) - r[k + 1].y))
			k += 1
			if s.has("foto"):
				ana.kam.ani()
				await get_tree().process_frame
				await get_tree().process_frame
				if (k - 1) in s.foto:
					foto += 1
					_cek("rampa%d" % foto)
			continue
		var h := hed[k] - p
		var a := angle_difference(b.yon, atan2(-h.x, -h.y))
		b.sanal = Vector2(clampf(a * 2.4, -1, 1), 1.0 if (absf(a) < .6 and b.hiz < 4.0) or b.hiz < 1.5 else -.2)
		b.kos = float(s.get("kos", 0))
		b.guncelle(1.0 / 60.0) # hizlandirilmis: ekran 12 adimda bir yenilenir
		dur = dur + 1.0 / 60.0 if b.hiz < .3 else 0.0
		t += 1.0 / 60.0
		adim += 1
		if dur > 4.0:
			break
		if adim % 12 == 0:
			ana.kam.ani()
			await get_tree().process_frame
	b.sanal = Vector2.ZERO
	print("rampa: %d/%d nokta, %.0f sn, yer %.1f %.1f, yukseklik %.1f, en cok sapma %.2f m%s" % [k, hed.size(), t, b.position.x, b.position.z, b.position.y, sapma, " TAKILDI" if dur > 4.0 else ""])
	ana.kam.ani()
	await get_tree().process_frame
	_cek("rampa_son")


func _cek(ad: String) -> void:
	if DisplayServer.get_name() != "headless":
		get_viewport().get_texture().get_image().save_jpg(ana.test_yol + "/" + ad + ".jpg", .9)


## Hanlarin ve carsinin yollari: her birinden iki yone bisikletle gecilir. Carpma, takilma, basamakta sicrama ve kameranin sikismasi aranir
func _degen_kisi(b: Node3D) -> String: # carpilan yaya o anda ne yapiyordu
	var y: Yaya = ana.yaya
	var en: Yaya.Kisi = null
	var u := 1.6
	var l: Array[Yaya.Kisi] = []
	for k: Yaya.Kisi in y.kisiler:
		l.append(k)
		l.append_array(k.grup)
	var sb := l.size()
	l.append_array(y.sabit)
	var no := -1
	for i in l.size():
		var k := l[i]
		var d := Vector2(k.x - b.position.x, k.z - b.position.z).length()
		if d < u and absf(k.y - b.position.y) < 2.0:
			u = d
			en = k
			no = i
	if not en:
		return ""
	var o := en.onder if en.onder else en
	var hx := -sin(b.yon)
	var hz := -cos(b.yon)
	var dx := en.x - b.position.x
	var dz := en.z - b.position.z
	return " <kisi u %.2f on %.2f yan %.2f, v %.2f/%.2f yo %.2f G %.2f sav %.2f/%.2f sira %.2f grup %d%s%s%s%s dur %.1f ayni %.2f bis %.1f>" % [u, dx * hx + dz * hz, -dx * hz + dz * hx, o.v, o.hiz, en.yo, o.G[mini(o.k, o.G.size() - 1)] if o.G.size() else 0.0, o.sav, o.sav_t, en.sira, o.grup.size(), " UYE" if en.onder else "", " SABIT" if no >= sb else (" AYAKTA" if en.ayakta else ""), " YOL" if en.yol else "", " DAR" if en.dar else "", en.dur, en.ux * hx + en.uz * hz, b.hiz]


func _hanyol(s: Dictionary) -> void:
	var b: Node3D = ana.bis
	var A: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../veri/han_alan.json")))
	ana.etiketler.visible = false
	ana.kam.kip = 0
	ana.kam.sapma = Vector2.ZERO
	b.kontrol = false
	var ya0: Variant = b.yaya
	var tr0: Variant = b.trafik
	if s.has("yayasiz"):
		b.yaya = null
		b.trafik = null
	var yer := Vector2(1e9, 1e9)
	var tamam := 0
	var n := 0
	var kotu := []
	for y: Dictionary in A.yol:
		if s.has("sec") and not s.sec.has(y.ad) or s.has("sec") and y.get("gizli", 0) == 1:
			continue
		for ters in 2:
			var P := PackedVector2Array()
			for i in range(0, y.p.size(), 2):
				P.append(Vector2(y.p[i], y.p[i + 1]))
			if ters == 1:
				P.reverse()
			if yer.distance_to(P[0]) > 60.0:
				await _yukle(P[0].x, P[0].y)
				yer = P[0]
			b.koy(P[0], atan2(P[0].x - P[1].x, P[0].y - P[1].y))
			ana.kam.ani()
			await get_tree().process_frame
			var k := 1
			var t := 0.0
			var dur := 0.0
			var car := 0
			var cy := []
			var sicra := 0.0
			var sy := ""
			var kis := 9.0
			var ky := ""
			var ys: float = b.position.y
			var son: float = 0.0
			while k < P.size() and dur < 4.0 and t < 200.0:
				var p := Vector2(b.position.x, b.position.z)
				if p.distance_to(P[k]) < 1.1:
					k += 1
					continue
				var h := P[k] - p
				var a := angle_difference(b.yon, atan2(-h.x, -h.y))
				b.sanal = Vector2(clampf(a * 2.6, -1, 1), 1.0 if (absf(a) < .5 and b.hiz < 3.6) or b.hiz < 1.2 else -.3)
				var dt := 1.0 / 60.0
				if s.has("gercek"): # yayalar ve araclar da yurusun
					var t0 := Time.get_ticks_usec()
					await get_tree().process_frame
					dt = clampf((Time.get_ticks_usec() - t0) / 1e6, .001, .034)
				b.guncelle(dt)
				ana.kam.guncelle(dt)
				if b.sarsinti > son + .1 and b.sarsinti >= .24:
					car += 1
					cy.append("%.1f %.1f (%.2f)%s" % [b.position.x, b.position.z, b.sarsinti, _degen_kisi(b) if not s.has("yayasiz") else ""])
				son = b.sarsinti
				if absf(b.position.y - ys) > sicra:
					sicra = absf(b.position.y - ys)
					sy = "%.1f %.1f: %.2f>%.2f" % [b.position.x, b.position.z, ys, b.position.y]
				ys = b.position.y
				var u: float = ana.kam.position.distance_to(b.position + Vector3(0, 1.32, 0))
				if u < kis:
					kis = u
					ky = "%.1f %.1f" % [b.position.x, b.position.z]
				dur = dur + dt if b.hiz < .3 else 0.0
				t += dt
			b.sanal = Vector2.ZERO
			b.hiz = 0.0
			n += 1
			if k == P.size() and car == 0 and sicra < .16 and kis > 1.1:
				tamam += 1
			else:
				if not s.has("yayasiz") and ana.trafik:
					for a: Trafik.Arac in ana.trafik.araclar:
						if Vector2(a.x - b.position.x, a.z - b.position.z).length() < 5.0:
							cy.append("arac %.1f %.1f hiz %.2f" % [a.x, a.z, a.v])
				kotu.append("%s%s %s: nokta %d/%d, carpma %d %s, sicrama %.2f (%s), kamera %.1f m (%s), yer %.1f %.1f" % [y.ad, " ters" if ters else "", P[0], k, P.size(), car, cy.slice(0, 4), sicra, sy, kis, ky, b.position.x, b.position.z])
	b.yaya = ya0
	b.trafik = tr0
	print("hanyol: %d gecis denendi, sorunsuz %d" % [n, tamam])
	for q: String in kotu:
		print("   ", q)


## Kopru, rampa ve tunellerin uzerinden bastan sona hizlandirilmis surus: dusuyor, sicriyor ya da takiliyor mu
func _hat(s: Dictionary) -> void:
	var b: Node3D = ana.bis
	var H: Array = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../veri/yapi_hat.json")))
	var m := Vector2(s.x, s.z)
	H = H.filter(func(h: Array) -> bool: return h.all(func(q: Array) -> bool: return Vector2(q[0], q[1]).distance_to(m) < s.r))
	H.sort_custom(func(u: Array, v: Array) -> bool: return Vector2(u[0][0], u[0][1]).distance_to(m) < Vector2(v[0][0], v[0][1]).distance_to(m))
	if s.has("kol"): # is bolumu: [k, m] her m yoldan k'inci
		var kl: Array = s.kol
		var H2 := []
		for i in range(int(kl[0]), H.size(), int(kl[1])):
			H2.append(H[i])
		H = H2
	ana.etiketler.visible = false
	ana.kam.kip = 0
	var bas := Time.get_ticks_msec()
	var tr0: Trafik = b.trafik # donmus arabalara takilmasin: burada yalniz yol sinanir
	var ya0: Yaya = b.yaya
	b.trafik = null
	b.yaya = null
	var n := 0
	var tamam := 0
	var yol := 0.0
	var kotu := []
	for h: Array in H:
		if Time.get_ticks_msec() - bas > float(s.get("sure", 50)) * 1000.0:
			break
		n += 1
		if n % 2 == 0:
			h.reverse()
		await _yukle(h[0][0], h[0][1])
		var son := Vector2(h[0][0], h[0][1])
		b.koy(son, atan2(h[0][0] - h[1][0], h[0][1] - h[1][1]), h[0][2])
		var k := 1
		var t := 0.0
		var dur := 0.0
		var sapma := 0.0
		var sicra := 0.0
		var sy := ""
		var ys: float = b.position.y
		while k < h.size() and dur < 4.0 and t < 600.0:
			var p := Vector2(b.position.x, b.position.z)
			var hd := Vector2(h[k][0], h[k][1])
			if p.distance_to(hd) < 2.2:
				sapma = maxf(sapma, absf(b.position.y - h[k][2]))
				k += 1
				continue
			if p.distance_to(son) > 170.0:
				var kon: Vector3 = b.position
				var yn: float = b.yon
				var hz: float = b.hiz
				await _yukle(p.x, p.y)
				son = p
				b.koy(p, yn, kon.y)
				b.hiz = hz
				ys = b.position.y
			var y := hd - p
			var a := angle_difference(b.yon, atan2(-y.x, -y.y))
			b.sanal = Vector2(clampf(a * 2.4, -1, 1), 1.0 if (absf(a) < .6 and b.hiz < 8.0) or b.hiz < 1.5 else -.2)
			b.kos = 1.0
			b.guncelle(1.0 / 60.0)
			if absf(b.position.y - ys) > sicra:
				sicra = absf(b.position.y - ys)
				sy = "%.1f %.2f>%.2f %.1f" % [b.position.x, ys, b.position.y, b.position.z]
			ys = b.position.y
			dur = dur + 1.0 / 60.0 if b.hiz < .3 else 0.0
			t += 1.0 / 60.0
			yol += b.hiz / 60.0
		b.sanal = Vector2.ZERO
		if k == h.size() and sapma < 1.0 and sicra < .35:
			tamam += 1
		else:
			kotu.append("%s->%s nokta %d/%d sapma %.1f sicrama %.2f (%s) yer %.1f %.1f %.1f" % [h[0], h[-1], k, h.size(), sapma, sicra, sy, b.position.x, b.position.y, b.position.z])
	b.trafik = tr0
	b.yaya = ya0
	print("hat: %d yapi yolu bulundu, %d denendi (%.1f km), sorunsuz %d" % [H.size(), n, yol / 1000.0, tamam])
	for q: String in kotu.slice(0, 14):
		print("   ", q)


func _isit(s: Dictionary) -> void:
	if s.has("isit"):
		await _bekle(2)
		ana.trafik.isit(s.isit)
	if s.has("tram") and ana.trafik.tram: # [rota, metre, durak (-1: yolda), durakta gecen sure, hiz]
		await _bekle(2)
		ana.trafik.bekle_bitsin()
		for q: Array in s.tram:
			ana.trafik.tram.koy(int(q[0]), q[1], int(q[2]), q[3], q[4])
		if s.has("tram_isit"):
			ana.trafik.isit(s.tram_isit)


func _trafik(s: Dictionary) -> void:
	var T: Trafik = ana.trafik
	ana.etiketler.visible = false
	await _yukle(s.x, s.z)
	T.bekle_bitsin()
	T.acik = false
	T.zemin_al()
	TrafikDene.sina(T, s, ana.dunya)
	T.acik = true


## Yuklu bolgenin orta kisminda rastgele bir sokak parcasi: [a, b]
func _sokak(rr: RandomNumberGenerator, pay := 1.4) -> Array:
	var d: Dunya = ana.dunya
	while true:
		var x := Dunya.SX + (d.merkez.x + .5 + rr.randf_range(-pay, pay)) * Dunya.PB
		var z := Dunya.SZ + (d.merkez.y + .5 + rr.randf_range(-pay, pay)) * Dunya.PB
		var k := floori((z - Dunya.SZ) / 40.0) * Dunya.YN + floori((x - Dunya.SX) / 40.0)
		if k < 0 or k >= Dunya.YN * Dunya.YN or d.yol_b[k + 1] == d.yol_b[k]:
			continue
		var s := d.yol_l[rr.randi_range(d.yol_b[k], d.yol_b[k + 1] - 1)] * 4
		return [Vector2(d.yol_s[s], d.yol_s[s + 1]), Vector2(d.yol_s[s + 2], d.yol_s[s + 3])]
	return []


func _icerde(x: float, z: float) -> bool: # bina icinde mi (duvara dayanmak sayilmaz)
	var d: Dunya = ana.dunya
	return d.it(Vector2(x, z), .45)[1] == Vector2.ZERO and d.bina_ust(x, z) > 1.5 and d.bina_ust(x + .6, z) > 1.5 and d.bina_ust(x - .6, z) > 1.5 and d.bina_ust(x, z + .6) > 1.5 and d.bina_ust(x, z - .6) > 1.5


## Sehrin butun parcalarini sirayla yukler: hepsi aciliyor mu, bellek birikiyor mu?
func _tum(s: Dictionary) -> void:
	var d: Dunya = ana.dunya
	ana.hazir = false # oyunun kendi penceresi karismasin
	var t0 := Time.get_ticks_msec()
	var acilan := {}
	var bos := 0
	var bas := [0, 0]
	var adim: int = s.get("adim", 5)
	var n := 0
	for j in range(2, Dunya.PN, 5):
		for i in range(2, Dunya.PN, 5):
			var a: int = i if (j / 5) % 2 == 0 else Dunya.PN - 1 - i
			n += 1
			if n % adim != int(s.get("kol", 0)):
				continue
			d.hizli = 2
			d.merkezle(Dunya.SX + (a + .5) * Dunya.PB, Dunya.SZ + (j + .5) * Dunya.PB)
			while not d.tamam():
				d.hizli = 2
				await get_tree().process_frame
			for k: Vector2i in d.acik:
				var p: Dunya.Parca = d.acik[k]
				if p.yuk.size() != 99 * 99 or p.bina.size() != 960 * 960 or p.yol.size() != 480 * 480 * 2 or p.sb.size() != 3601 or p.nb.size() != 3601 or p.ornek.is_empty():
					bos += 1
					print("   eksik parca: ", k)
				acilan[k] = true
			if n / adim == 3:
				bas = [OS.get_static_memory_usage() / 1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576]
	await _bekle(30)
	print("tum: %d parca acildi, eksik %d, %.0f sn, parca basi ort %.0f ms, en uzun %.0f ms, bellek %d -> %d MB, vram %d -> %d MB" % [acilan.size(), bos, (Time.get_ticks_msec() - t0) / 1000.0, d.sayac.kur_ms / maxi(1, d.sayac.yuklenen), d.sayac.en_ms, bas[0], OS.get_static_memory_usage() / 1048576, bas[1], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
	ana.hazir = true


## Rastgele yerlerden duvarlara surer; binanin icine giriliyor mu? (goruntusuz, hizli)
func _duvar(s: Dictionary) -> void:
	var b: Node3D = ana.bis
	var rr := RandomNumberGenerator.new()
	rr.seed = 3
	var ic := 0
	var durdu := 0
	var kare := 0
	var say := 0
	b.kontrol = false
	for m: Array in s.yerler:
		await _yukle(m[0], m[1])
		for n in int(s.get("deneme", 60)):
			var q: Vector2 = _sokak(rr)[0]
			var yn := rr.randf() * TAU
			if m.size() > 2: # [x, z, yaricap]: yapinin cevresinden ortasina dogru
				q = Vector2(m[0], m[1]) + Vector2.from_angle(rr.randf() * TAU) * float(m[2])
				yn = atan2(q.x - m[0], q.y - m[1]) + rr.randf_range(-.6, .6)
			if _icerde(q.x, q.y) or ana.dunya.it(q, .7)[1] != Vector2.ZERO: # duvarin icinden baslama
				continue
			say += 1
			b.koy(q, yn)
			b.hiz = rr.randf_range(3, 15)
			b.sanal = Vector2(rr.randf_range(-.3, .3), 1.0)
			var iz := PackedVector2Array([Vector2(b.position.x, b.position.z)])
			for k in 150:
				b.guncelle(1.0 / 60.0)
				kare += 1
				iz.append(Vector2(b.position.x, b.position.z))
				if _icerde(b.position.x, b.position.z):
					ic += 1
					print("   supheli: %.2f %.2f yon %.0f hiz %.1f adim %d, son yol: %s" % [b.position.x, b.position.z, rad_to_deg(b.yon), b.hiz, k, Array(iz).slice(maxi(0, iz.size() - 26), iz.size(), 5)])
					break
			if absf(b.hiz) < .6:
				durdu += 1
			if n % 20 == 0:
				await get_tree().process_frame
	b.sanal = Vector2.ZERO
	print("duvar: %d yerde %d deneme, %d kare, bina icine giren %d, duvarda duran %d" % [s.yerler.size(), say, kare, ic, durdu])


## Arabaya, agaca ve direge surer; icinden gecebiliyor mu? (goruntusuz, hizli)
func _nesne(s: Dictionary) -> void:
	var b: Node3D = ana.bis
	var d: Dunya = ana.dunya
	var rr := RandomNumberGenerator.new()
	rr.seed = 5
	var say := [0, 0, 0]
	var giren := [0, 0, 0]
	var degen := [0, 0, 0]
	var eksik := 0
	b.kontrol = false
	for yer: Array in s.yerler:
		await _yukle(yer[0], yer[1])
		var K := []
		for k: Vector2i in d.acik:
			if absi(k.x - d.merkez.x) < 2 and absi(k.y - d.merkez.y) < 2 and d.acik[k].ns.size() > 0:
				K.append(d.acik[k])
		for n in int(s.get("deneme", 150)):
			var P: Dunya.Parca = K[rr.randi() % K.size()]
			var e := P.ns
			var i := (rr.randi() % (e.size() / 7)) * 7
			var m := Vector2(e[i] + P.x0 + 240.0, e[i + 1] + P.z0 + 240.0)
			var y := rr.randf() * TAU
			var q := m + Vector2(sin(y), cos(y)) * 6.0
			if d.bina_ust(q.x, q.y) > .5:
				continue
			var tur := 0 if e[i + 4] > 0 else (2 if is_equal_approx(e[i + 6], .12) else 1)
			if d.parca(m.x, m.y) != P: # bisiklet az once sinirin disina cikinca pencere kaymis, bu parca kapanmis
				eksik += 1
				if s.get("bekle", true): # oyunda bisiklet zaten yuklenmemis yere giremez: once parca gelsin
					b.position = Vector3(m.x, 0, m.y)
					while not d.hazir_mi(m.x, m.y):
						d.merkezle(m.x, m.y)
						await get_tree().process_frame
			say[tur] += 1
			b.koy(q, y)
			b.hiz = rr.randf_range(3, 15)
			b.sanal = Vector2(0.0001, 1.0)
			var ic := false
			var de := false
			for k in 110:
				b.guncelle(1.0 / 60.0)
				for t: float in [.53, -.45]:
					var c := Vector2(b.position.x, b.position.z) + Vector2(-sin(b.yon), -cos(b.yon)) * t - m
					var u := Vector2(e[i + 2], e[i + 3])
					var h := Vector2(e[i + 4], e[i + 5])
					var l := Vector2(c.dot(u), c.dot(Vector2(-u.y, u.x)))
					var g := (l - l.clamp(-h, h)).length() - e[i + 6]
					ic = ic or g < .02
					de = de or g < .36
			giren[tur] += int(ic)
			degen[tur] += int(de)
			if ic and s.get("ayrinti", false):
				print("  gecti: tur %d nesne %.2f %.2f yari %.2f %.2f r %.2f | bas %.2f %.2f yon %.2f | son %.2f %.2f y %.2f | parca %s yuklu %s merkez %s | kale %s bina %.1f" % [tur, m.x, m.y, e[i + 4], e[i + 5], e[i + 6], q.x, q.y, y, b.position.x, b.position.z, b.position.y, d.acik.find_key(P), d.parca(m.x, m.y) == P, d.merkez, d.kale.icerde(q.x, q.y), d.bina_ust(m.x, m.y)])
			if n % 30 == 0:
				await get_tree().process_frame
	b.sanal = Vector2.ZERO
	for t in 3:
		print("nesne: %-6s %d deneme, degen %d, icinden gecen %d" % [["araba", "agac", "direk"][t], say[t], degen[t], giren[t]])
	print("nesne: parcasi o an yuklu olmayan deneme %d" % eksik)


## Rastgele sokaklarda kendi kendine uzun surus (goruntusuz, hizlandirilmis)
func _uzun(s: Dictionary) -> void:
	var b: Node3D = ana.bis
	var d: Dunya = ana.dunya
	var rr := RandomNumberGenerator.new()
	rr.seed = 8
	var km := 0.0
	var ic := 0
	var say := 0
	var kisa := []
	b.kontrol = false
	for yer: Array in s.yerler:
		await _yukle(yer[0], yer[1])
		for n in int(s.get("deneme", 8)):
			var q := _sokak(rr, 1.2)
			var p0: Vector2 = q[0].lerp(q[1], .5)
			say += 1
			b.koy(p0, atan2(q[0].x - q[1].x, q[0].y - q[1].y))
			var bas: float = b.yol
			for k in 60 * 18:
				var p := Vector2(b.position.x, b.position.z)
				var f := Vector2(-sin(b.yon), -cos(b.yon))
				var o: Vector2 = p + f * (4.0 + b.hiz * .8)
				var h: Vector2 = d.en_yakin_yol(o.x, o.y)[0] - p
				var a := angle_difference(b.yon, atan2(-h.x, -h.y))
				b.sanal = Vector2(clampf(a * 2.4, -1, 1), 1.0 if absf(a) < .5 or b.hiz < 3 else -.3)
				b.guncelle(1.0 / 60.0)
				if _icerde(b.position.x, b.position.z):
					ic += 1
					break
			km += (b.yol - bas) / 1000.0
			if b.yol - bas < 25.0:
				kisa.append("%.0f,%.0f (%.0f m)" % [p0.x, p0.y, b.yol - bas])
			if n % 3 == 0:
				await get_tree().process_frame
	b.sanal = Vector2.ZERO
	print("uzun: %d surus, %.1f km suruldu, binaya giren %d, 25 m'den az gidebilen %d: %s" % [say, km, ic, kisa.size(), kisa.slice(0, 8)])


## Neyin ne kadar yuk getirdigini olcer (kamera son sahnede kalir)
func _ray() -> void: # bisikletin bastigi yer cizilen ray yatagiyla ayni yukseklikte mi (butun hat, 2 m arayla)
	var D: Dunya = ana.dunya
	var Y: TramYuru = D.tram.yuru
	var say := [0, 0, 0, 0]
	for A: Dictionary in Y.ana:
		var bas := -1
		var enk := 0.0
		var n := int(A.n)
		for i in range(1, n):
			var x: float = A.p[i * 2]
			var z: float = A.p[i * 2 + 1]
			var kp := float(A.kp[i])
			var a := D.arazi(x, z)
			var ust := (maxf(kp, a) if kp > -1e6 else a) + float(A.yu[i])
			var b := D.yukseklik(x, z, ust + .3)
			var h := b + D.kaldirim_y(x, z, ust + .3)
			var f := h - ust
			var kotu := absf(f) > .05 and i < n - 1 and (D.parca(x, z) != null or kp > -1e6)
			say[2 if kp > -1e6 else 0] += 1
			say[3 if kp > -1e6 else 1] += int(kotu)
			if kotu:
				if bas < 0:
					bas = i
					enk = 0.0
				if absf(f) > absf(enk):
					enk = f
			elif bas >= 0:
				print("  %s %d-%d m (%.0f, %.0f) tabliye %s  fark en cok %+.2f" % [A.ad, bas * 2, i * 2, A.p[bas * 2], A.p[bas * 2 + 1], "var" if float(A.kp[bas]) > -1e6 else "yok", enk])
				bas = -1
	print("  yerde %d nokta (yakin parcalar disinda karsilastirilmaz), kotu %d | tabliyede %d nokta, kotu %d" % say)


func _boru() -> void: # hangi golgelendirici kac ayri kose duzeniyle ciziliyor: her cift surucude ayri derlenir (yaklasik 10 MB)
	var R := RenderingServer
	var ad := {}
	for q: Array in Modeller.kayit:
		ad[(q[1] as Material).get_rid()] = q[0]
	var say := {}
	var bak := func(ag: RID, kim: String) -> void:
		for i in R.mesh_get_surface_count(ag):
			var m: RID = R.mesh_surface_get_material(ag, i)
			var b: int = R.mesh_get_surface(ag, i).format & 0xFFFFFFF
			var k := "%s|%x" % [ad.get(m, "?"), b]
			if not say.has(k):
				say[k] = {}
			say[k][kim] = say[k].get(kim, 0) + 1
	var gez := func(n: Node, f: Callable) -> void:
		if n is MeshInstance3D and n.mesh:
			bak.call(n.mesh.get_rid(), String(n.get_parent().name) + "/" + n.get_parent().get_class())
		elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
			bak.call(n.multimesh.mesh.get_rid(), String(n.get_parent().name) + "/" + str(n.get_meta("tur", "")))
		for c in n.get_children():
			f.call(c, f)
	gez.call(ana, gez)
	var T: Dunya = ana.dunya
	for k: Vector2i in T.acik:
		var q: Dunya.Parca = T.acik[k]
		var tn := 0
		for i in q.kaynak.size():
			var a := str(q.ad[i])
			tn += int(a == "tramvay")
			if a in ["arazi", "bina", "serit"] or a == "tramvay" and tn < 2:
				bak.call(q.kaynak[i], "parca " + a)
	var ucg := func(ag: Mesh) -> int:
		var t := 0
		for i in ag.get_surface_count():
			var a := ag.surface_get_arrays(i)
			t += int((a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3.0)
		return t
	for a: String in T.tur_ad:
		var sat := []
		for m: Array in T.tur_ad[a]:
			sat.append("%d (%.0f-%.0f%s)" % [ucg.call(m[0]), m[1], m[2], " golge" if m[3] else ""])
		print("  ucgen %-12s %s" % [a, "  ".join(sat)])
	for a: Variant in TramArac._ag:
		print("  ucgen tramvay %s %d" % [a, ucg.call(TramArac._ag[a])])
	for l: Array in T.tram.modeller:
		for m: Array in l:
			print("  ucgen durak %d (%s)" % [ucg.call(m[0]), str(m.slice(1))])
	for l: Array in T.turler + T.tram.modeller:
		for m: Array in l:
			bak.call((m[0] as Mesh).get_rid(), "model")
	for m: Mesh in TramArac._ag.values():
		bak.call(m.get_rid(), "tramvay araci")
	var l := say.keys()
	l.sort()
	for k: String in l:
		print("  boru %-28s %s" % [k, str(say[k]).left(150)])
	print("  boru cesit: %d" % l.size())
	var top := {}
	for k: Vector2i in T.acik:
		var q: Dunya.Parca = T.acik[k]
		var ic := maxi(absi(k.x - T.merkez.x), absi(k.y - T.merkez.y)) < 2
		for i in q.ornek.size():
			var a := str(q.ad[i])
			var g := a
			if ":" in a:
				g = "kare %d" % int(T.turler[int(a.get_slice(":", 0))][int(a.get_slice(":", 1))][4])
			var e: Array = top.get(g, [0, 0])
			e[0 if ic else 1] += 1
			top[g] = e
	print("  ornek sayisi (ic 9 parca, dis 16 parca): ", top, " durgun %d MB" % (OS.get_static_memory_usage() >> 20))


func _profil_tur() -> void: # parcalardaki ornekler turlerine gore: hangisi ne kadar ekran karti suresi aliyor
	var v := get_viewport().get_viewport_rid()
	var T: Dunya = ana.dunya
	var R := RenderingServer
	var say := func() -> Array:
		await _bekle(6)
		var t := 0.0
		for i in 14:
			await get_tree().process_frame
			t += R.viewport_get_measured_render_time_gpu(v)
		return [t / 14.0, R.viewport_get_render_info(v, R.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, R.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1e6, R.viewport_get_render_info(v, R.VIEWPORT_RENDER_INFO_TYPE_SHADOW, R.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1e6]
	ana.trafik.bekle_bitsin()
	ana.set_process(false)
	T.set_process(false)
	var ad_no := {}
	for a: String in T.tur_ad:
		ad_no[T.turler.find(T.tur_ad[a])] = a
	var grup := {}
	for q: Dunya.Parca in T.acik.values():
		for i in q.ornek.size():
			var a := str(q.ad[i])
			var g := a
			if ":" in a:
				var t: String = ad_no.get(int(a.get_slice(":", 0)), "?")
				g = ("agac " + a.get_slice(":", 1)) if t.begins_with("agac") else ("park etmis araba" if t.begins_with("araba") else "esya " + t)
			if not grup.has(g):
				grup[g] = []
			grup[g].append(q.ornek[i])
	for n in T.get_children():
		if n is GeometryInstance3D and n.visible:
			var g := "sehir " + str(n.get_meta("tur", "")).get_slice(":", 0)
			if not grup.has(g):
				grup[g] = []
			grup[g].append(n)
	var goster := func(l: Array, a: bool) -> void:
		for o: Variant in l:
			if o is RID:
				R.instance_set_visible(o, a)
			else:
				o.visible = a
	var tam: Array = await say.call()
	print("   tam                          gpu %.2f ms  ucgen gorunen %.2f M  golge %.2f M" % tam)
	var ks := grup.keys()
	ks.sort()
	for g: String in ks:
		goster.call(grup[g], false)
		var b: Array = await say.call()
		goster.call(grup[g], true)
		if absf(tam[1] + tam[2] - b[1] - b[2]) < .02 and absf(b[0] - tam[0]) < .12:
			continue
		var y: Array = await say.call()
		print("   %-28s %+.2f ms   ucgen %+.2f M  golge %+.2f M  (tam %.2f, %d ornek)" % [g, b[0] - (tam[0] + y[0]) * .5, b[1] - tam[1], b[2] - tam[2], y[0], grup[g].size()])
		tam = y


func _profil_tr() -> void: # duragin onunde: tramvay, yolcular, camlar, golgeler ne kadar aliyor
	var v := get_viewport().get_viewport_rid()
	var T: Dunya = ana.dunya
	var R := RenderingServer
	ana.trafik.bekle_bitsin()
	ana.set_process(false)
	var say := func() -> float:
		await _bekle(6)
		var t := 0.0
		for i in 14:
			await get_tree().process_frame
			t += R.viewport_get_measured_render_time_gpu(v)
		return t / 14.0
	var tam := [await say.call()]
	print("   %-34s gpu %.2f ms" % ["tam", tam[0]])
	var dene := func(ad: String, yap: Callable, geri: Callable) -> void:
		yap.call()
		var t: float = await say.call()
		geri.call()
		var y: float = await say.call()
		print("   %-34s %+.2f ms   (tam %.2f)" % [ad, t - (tam[0] + y) * .5, y])
		tam[0] = y
	var parca := func(ad: String, n: int) -> void:
		for k: Vector2i in T.acik:
			var q: Dunya.Parca = T.acik[k]
			for i in q.ornek.size():
				if str(q.ad[i]).begins_with(ad):
					R.instance_set_visible(q.ornek[i], q.gor and n != 1)
	var tr := func(n: int) -> void:
		for t in ana.trafik.tram.tramlar:
			if t.ar:
				for i in t.ar._o.size():
					R.instance_set_visible(t.ar._o[i], t.ar.gor and not (n == 1 or (n == 3 and i % 4 == 1) or (n == 2 and i % 4 == 3)))
	var cam := []
	for l: Array in T.tram.modeller:
		for m: Array in l:
			for i in (m[0] as Mesh).get_surface_count():
				var x := (m[0] as Mesh).surface_get_material(i) as ShaderMaterial
				if "camlik" in x.shader.resource_path:
					cam.append([x, x.get_shader_parameter("bitis")])
	await dene.call("tramvaylar gizli", tr.bind(1), tr.bind(0))
	await dene.call("tramvaylar golgesiz", tr.bind(2), tr.bind(0))
	await dene.call("tramvay camlari gizli", tr.bind(3), tr.bind(0))
	await dene.call("durak camlari gizli", func() -> void: cam.map(func(q: Array) -> void: q[0].set_shader_parameter("bitis", 0.0)), func() -> void: cam.map(func(q: Array) -> void: q[0].set_shader_parameter("bitis", q[1])))
	await dene.call("yatak ve durak hepsi gizli", parca.bind("tramvay", 1), parca.bind("tramvay", 0))
	await dene.call("insanlar gizli", func() -> void: ana.yaya.visible = false, func() -> void: ana.yaya.visible = true)
	await dene.call("arabalar gizli", func() -> void: ana.trafik.visible = false, func() -> void: ana.trafik.visible = true)
	await dene.call("golge yok", func() -> void: ana.gunes.shadow_enabled = false, func() -> void: ana.gunes.shadow_enabled = true)
	await dene.call("bina gizli", parca.bind("bina", 1), parca.bind("bina", 0))
	ana.set_process(true)


func _profil(s: Dictionary) -> void: # neyin ne kadar cizim suresi aldigi (oyunun kendi kalite ayarinda)
	var v := get_viewport()
	var c: Environment = ana.cevre
	var g: DirectionalLight3D = ana.gunes
	if s.has("x"):
		ana.etiketler.visible = false
		await _yukle(s.x, s.z)
		var k: Array = ana.dunya.en_yakin_yol(s.x, s.z)
		var d: Vector2 = k[1]
		var yon: float = atan2(-d.x, -d.y)
		if absf(angle_difference(yon, deg_to_rad(s.get("yon", 0)))) > PI / 2:
			yon += PI
		ana.bis.kontrol = false
		ana.bis.koy(k[0], yon)
		ana.kam.kip = 0
		ana.kam.ani()
		await _isit(s)
		await _bekle(30)
	# her denemenin onunde ve ardinda ayarin kendisi de olculur: ekran kartinin hizi dalgalaninca fark sasmasin
	var say := func() -> float:
		await _bekle(7)
		var t := 0.0
		for i in 18:
			await get_tree().process_frame
			t += RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid())
		return t / 18.0
	var tam := [await say.call()]
	print("   %-28s gpu %.2f ms" % ["tam", tam[0]])
	var dene := func(ad: String, yap: Callable, geri: Callable) -> void:
		yap.call()
		var t: float = await say.call()
		geri.call()
		var y: float = await say.call()
		print("   %-28s %+.2f ms   (tam %.2f)" % [ad, t - (tam[0] + y) * .5, y])
		tam[0] = y
	var gizle := func(ad: String, l: Array) -> void:
		var q := l.filter(func(o: Node) -> bool: return is_instance_valid(o) and o.visible)
		await dene.call(ad + " gizli (%d)" % q.size(), func() -> void: q.map(func(o: Node) -> void: o.visible = false), func() -> void: q.map(func(o: Node) -> void: o.visible = true))
	ana.trafik.bekle_bitsin()
	ana.set_process(false)
	var T: Dunya = ana.dunya
	var sec: String = s.get("sec", "")
	if not "s" in sec:
		await gizle.call("yayalar", [ana.yaya])
		var Y: Yaya = ana.yaya
		var ay := func(l: Array, g: Vector2) -> void:
			Y.LODU = l
			Y.golge_uz = g
			Y._tampon()
			Y.goster()
		var l0: Array = Y.LODU
		var g0 := Y.golge_uz
		await dene.call("yaya hepsi en sade", ay.bind([0, 0, 0], g0), ay.bind(l0, g0))
		await dene.call("yaya basamaklar yarim", ay.bind([2.3, 6.5, 18.0], g0), ay.bind(l0, g0))
		await dene.call("yaya golgesiz", ay.bind(l0, Vector2(0, 0)), ay.bind(l0, g0))
		await dene.call("yaya golge uzak model", ay.bind(l0, Vector2(0, 46)), ay.bind(l0, g0))
		if "y" in sec:
			ana.set_process(true)
			return
		await gizle.call("araclar", [ana.trafik])
		await gizle.call("surucu", [ana.bis])
		for ad: String in ["kutu", "uzak_agac"]:
			var l := []
			for o in T.get_children():
				if o is MultiMeshInstance3D and String(o.get_meta("tur", "")).begins_with(ad):
					l.append(o)
			await gizle.call(ad, l)
	if c.ssr_enabled:
		await dene.call("ssr yok", func() -> void: c.ssr_enabled = false, func() -> void: c.ssr_enabled = true)
		await dene.call("ssr 24 adim", func() -> void: c.ssr_max_steps = 32, func() -> void: c.ssr_max_steps = 48)
	if ana.hava.d[3] + ana.hava.d[4] > .1:
		await gizle.call("yagis", ana.hava._dam)
		await gizle.call("sicrama", [ana.hava._sic])
	if "h" in sec:
		await dene.call("ssao yok", func() -> void: c.ssao_enabled = false, func() -> void: c.ssao_enabled = true)
		await dene.call("golge yok", func() -> void: g.shadow_enabled = false, func() -> void: g.shadow_enabled = true)
		await dene.call("golge bulaniksiz", func() -> void: g.shadow_blur = 1.0, func() -> void: g.shadow_blur = 4.0)
		await dene.call("golge 2 dilim", func() -> void: g.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, func() -> void: g.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
		await dene.call("golge 2 dilim 110 m", func() -> void:
			g.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			g.directional_shadow_max_distance = 110.0, func() -> void:
			g.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			g.directional_shadow_max_distance = 210.0)
		await dene.call("golge gecissiz", func() -> void: g.directional_shadow_blend_splits = false, func() -> void: g.directional_shadow_blend_splits = true)
		await dene.call("golge 70 m", func() -> void: g.directional_shadow_max_distance = 70.0, func() -> void: g.directional_shadow_max_distance = 210.0)
		await dene.call("msaa yok", func() -> void: v.msaa_3d = Viewport.MSAA_DISABLED, func() -> void: v.msaa_3d = Viewport.MSAA_2X)
		await dene.call("parlama yok", func() -> void: c.glow_enabled = false, func() -> void: c.glow_enabled = true)
		await dene.call("gokyuzu yok", func() -> void: c.background_mode = Environment.BG_COLOR, func() -> void: c.background_mode = Environment.BG_SKY)
		ana.set_process(true)
		return
	if not "e" in sec:
		await dene.call("msaa yok", func() -> void: v.msaa_3d = Viewport.MSAA_DISABLED, func() -> void: v.msaa_3d = Viewport.MSAA_2X)
		await dene.call("ssao yok", func() -> void: c.ssao_enabled = false, func() -> void: c.ssao_enabled = true)
		for q: Array in [["ssao dusuk 2 bulanik", RenderingServer.ENV_SSAO_QUALITY_LOW, 2], ["ssao cok dusuk 2 bulanik", RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, 2], ["ssao orta 1 bulanik", RenderingServer.ENV_SSAO_QUALITY_MEDIUM, 1]]:
			await dene.call(q[0], func() -> void: RenderingServer.environment_set_ssao_quality(q[1], true, .5, q[2], 50, 300), func() -> void: RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, .5, 2, 50, 300))
		await dene.call("golge yok", func() -> void: g.shadow_enabled = false, func() -> void: g.shadow_enabled = true)
		await dene.call("golge gecissiz", func() -> void: g.directional_shadow_blend_splits = false, func() -> void: g.directional_shadow_blend_splits = true)
		var kn := int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality"))
		for q: Array in [["golge kenari kaba", 1], ["golge kenari dusuk", 2]]:
			await dene.call(q[0], func() -> void: RenderingServer.directional_soft_shadow_filter_set_quality(q[1]), func() -> void: RenderingServer.directional_soft_shadow_filter_set_quality(kn))
		await dene.call("golge 3072", func() -> void: RenderingServer.directional_shadow_atlas_set_size(3072, true), func() -> void: RenderingServer.directional_shadow_atlas_set_size(4096, true))
		await dene.call("golge 150 m", func() -> void: g.directional_shadow_max_distance = 150.0, func() -> void: g.directional_shadow_max_distance = 210.0)
		await dene.call("parlama yok", func() -> void: c.glow_enabled = false, func() -> void: c.glow_enabled = true)
		await dene.call("sis yok", func() -> void: c.fog_enabled = false, func() -> void: c.fog_enabled = true)
		await dene.call("fxaa yok", func() -> void: v.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED, func() -> void: v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA)
		for o: float in [.88, .77, .67]:
			await dene.call("olcek %.2f fsr" % o, func() -> void:
				v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
				v.scaling_3d_scale = o, func() -> void:
				v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
				v.scaling_3d_scale = 1.0)
	var parca := func(n: int) -> void: # 0 goster, 1 gizle, 2 golgesiz
		for k: Vector2i in T.acik:
			var q: Dunya.Parca = T.acik[k]
			for r in q.ornek:
				RenderingServer.instance_set_visible(r, q.gor and n != 1)
				RenderingServer.instance_geometry_set_cast_shadows_setting(r, RenderingServer.SHADOW_CASTING_SETTING_OFF if n == 2 else RenderingServer.SHADOW_CASTING_SETTING_ON)
	var adlar: Array = JSON.parse_string(FileAccess.get_file_as_string("res://veri/tur.json"))
	var tek := func(n: int, ad: String) -> void:
		for k: Vector2i in T.acik:
			var q: Dunya.Parca = T.acik[k]
			for i in q.ornek.size():
				var t: String = q.ad[i]
				if ":" in t:
					t = str(adlar[int(t.get_slice(":", 0))]) + ":" + t.get_slice(":", 1)
				if not t.begins_with(ad.get_slice(":", 0)) or (":" in ad and not t.ends_with(":" + ad.get_slice(":", 1))):
					continue
				RenderingServer.instance_set_visible(q.ornek[i], q.gor and n != 1)
				if n == 2 or ad.get_slice(":", 1) == "1" or ad == "bina" or ad == "arazi":
					RenderingServer.instance_geometry_set_cast_shadows_setting(q.ornek[i], RenderingServer.SHADOW_CASTING_SETTING_OFF if n == 2 else RenderingServer.SHADOW_CASTING_SETTING_ON)
	for ad: String in ["agac:0", "agac:1", "agac:2", "agac:3", "agac:4", "bina", "arazi", "balkon:0", "balkon:1", "bahce:0", "bahce:1", "direk", "cop", "araba:0", "araba:1", "gunes", "tente", "klima", "tabela", "serit"]:
		if "k" in sec and not ad.begins_with("agac"):
			continue
		await dene.call(ad + " gizli", tek.bind(1, ad), tek.bind(0, ad))
		if ad in ["bina", "arazi", "balkon:1", "bahce:1"]:
			await dene.call(ad + " golgesiz", tek.bind(2, ad), tek.bind(0, ad))
	await dene.call("ayrintili parcalar gizli", parca.bind(1), parca.bind(0))
	await dene.call("ayrintili golgesiz", parca.bind(2), parca.bind(0))
	ana.set_process(true)


func _bas(k: Key, a: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = a
	Input.parse_input_event(e)


func _tut(k: Key, sn: float) -> void:
	_bas(k, true)
	await get_tree().create_timer(sn).timeout
	_bas(k, false)
	await _bekle(2)


func _sonuc(ad: String, ok: bool, bilgi: String) -> void:
	print("  %s  %-26s %s" % ["TAMAM" if ok else "HATA ", ad, bilgi])


## Bisikletin onunde ne var: en yakin esya ve duvar
func _neden() -> void:
	var b: Bisiklet = ana.bis
	var o := Vector2(b.position.x, b.position.z) + Vector2(-sin(b.yon), -cos(b.yon)) * .53
	var P: Dunya.Parca = ana.dunya.parca(o.x, o.y)
	var en := [1e9]
	for i in range(0, P.ns.size(), 7):
		var m := Vector2(P.ns[i] + P.x0 + 240.0, P.ns[i + 1] + P.z0 + 240.0)
		if m.distance_to(o) - P.ns[i + 4] < en[0]:
			en = [m.distance_to(o) - P.ns[i + 4], m, "yari boy %.2f, yari en %.2f, yaricap %.2f" % [P.ns[i + 4], P.ns[i + 5], P.ns[i + 6]]]
	var dv := [1e9]
	var c := Vector2(P.x0 + 240.0, P.z0 + 240.0)
	for i in range(0, P.sg.size(), 4):
		var q := Geometry2D.get_closest_point_to_segment(o - c, Vector2(P.sg[i], P.sg[i + 1]), Vector2(P.sg[i + 2], P.sg[i + 3]))
		if q.distance_to(o - c) < dv[0]:
			dv = [q.distance_to(o - c), q + c]
	print("     yer %.2f, %.2f  yon %.0f  en yakin esya %s  en yakin duvar %s" % [b.position.x, b.position.z, rad_to_deg(b.yon), en, dv])


## Butun tuslari gercek girdi olaylariyla dener
func _tus() -> void:
	ana.tus_testi = true
	ana.kam.hareket = true
	ana.fare_al(true)
	var b: Bisiklet = ana.bis
	var k: Kamera = ana.kam
	ana.saat_ayarla(17.6)
	ana._basa_don()
	await _bekle(20)
	get_viewport().get_texture().get_image().save_jpg(ana.test_yol + "/basla.jpg", .92)
	var p0 := b.position
	_bas(KEY_W, true)
	await get_tree().create_timer(2.5).timeout
	_sonuc("W ileri", b.hiz > 3 and b.position.distance_to(p0) > 4, "hiz %.1f km/sa, yol %.1f m" % [b.hiz * 3.6, b.position.distance_to(p0)])
	_bas(KEY_SHIFT, true)
	var h0 := b.hiz
	await get_tree().create_timer(1.5).timeout
	_sonuc("Shift hizlan", b.hiz > h0, "%.1f -> %.1f km/sa" % [h0 * 3.6, b.hiz * 3.6])
	if b.hiz <= h0:
		_neden()
		get_viewport().get_texture().get_image().save_jpg(ana.test_yol + "/takildi.jpg", .92)
	_bas(KEY_SHIFT, false)
	var y0 := b.yon
	await _tut(KEY_D, .35)
	_sonuc("D saga", angle_difference(y0, b.yon) < -.03, "%.0f derece" % rad_to_deg(angle_difference(y0, b.yon)))
	await get_tree().create_timer(.5).timeout
	y0 = b.yon
	await _tut(KEY_A, .35)
	_sonuc("A sola", angle_difference(y0, b.yon) > .0, "%.0f derece" % rad_to_deg(angle_difference(y0, b.yon)))
	_bas(KEY_W, false)
	await _tut(KEY_SPACE, 1.6)
	_sonuc("Bosluk fren", absf(b.hiz) < .3, "hiz %.2f" % b.hiz)
	await _tut(KEY_C, .05)
	_sonuc("C surucu gozu", k.kip == Kamera.GOZ, str(k.kip))
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_jpg(ana.test_yol + "/goz.jpg", .92)
	await _tut(KEY_C, .05)
	_sonuc("C takip", k.kip == Kamera.TAKIP, str(k.kip))
	var s0: float = ana.saat
	await _tut(KEY_T, .6)
	_sonuc("T saat", ana.saat > s0 + .5, "%.1f -> %.1f" % [s0, ana.saat])
	var h1: int = ana.hava.secim
	var adlar := PackedStringArray()
	for i in 9: # butun havalar ve yeniden baslangic
		await _tut(KEY_V, .05)
		adlar.append(str(ana.hava.secim))
	_sonuc("V hava", adlar.size() == 9 and adlar[0] != str(h1) and str(h1) in adlar and adlar.count(adlar[0]) <= 2, "%d -> %s, ekranda: %s" % [h1, ",".join(adlar), ana.hud.l_hava.text])
	while ana.hava.secim != 0:
		await _tut(KEY_V, .05)
	if ana.ses:
		await _tut(KEY_M, .05)
		var m1: bool = ana.ses.sus
		var m2: String = ana.hud.l_mesaj.text
		await _tut(KEY_M, .05)
		_sonuc("M ses", m1 and not ana.ses.sus, "%s / %s" % [m2, ana.hud.l_mesaj.text])
		ana.hud.s_ses.value = .35
		_sonuc("Menude ses ayari", absf(ana.ses.duzey - .35) < .01, "%.2f" % ana.ses.duzey)
		ana.hud.s_ses.value = .7
	await _tut(KEY_F, .05)
	await get_tree().create_timer(1.7).timeout
	_sonuc("F kus bakisi", k.kip == Kamera.KUS and k.gec >= 1.0 and ana.etiketler.visible, "yukseklik %.0f m" % (k.position.y - ana.dunya.yukseklik(k.position.x, k.position.z)))
	var q0 := k.position
	await _tut(KEY_E, .8)
	_sonuc("E yuksel", k.position.y > q0.y + 10, "+%.0f m" % (k.position.y - q0.y))
	q0 = k.position
	await _tut(KEY_W, .8)
	_sonuc("W uc", k.position.distance_to(q0) > 15, "%.0f m" % k.position.distance_to(q0))
	var ky := k.ky
	var m := InputEventMouseMotion.new()
	m.relative = Vector2(200, 0)
	Input.parse_input_event(m)
	await _bekle(3)
	_sonuc("Fare bakis", absf(angle_difference(ky, k.ky)) > .2, "%.0f derece" % rad_to_deg(angle_difference(ky, k.ky)))
	k._hedef = Vector3(-30, 160, 600)
	k.ke = -1.2
	await _bekle(5)
	var n := k.kus_nisan()
	var t := InputEventMouseButton.new()
	t.button_index = MOUSE_BUTTON_LEFT
	t.pressed = true
	Input.parse_input_event(t)
	await _bekle(3)
	var u: Array = ana.dunya.en_yakin_yol(b.position.x, b.position.z)
	_sonuc("Tikla, sokaga in", k.kip == Kamera.TAKIP and u[3] < 1.0 and Vector2(n.x, n.z).distance_to(Vector2(b.position.x, b.position.z)) < 60, "nisana %.0f m, yola %.1f m, sokak: %s" % [Vector2(n.x, n.z).distance_to(Vector2(b.position.x, b.position.z)), u[3], u[2]])
	await get_tree().create_timer(1.7).timeout
	_bas(KEY_ESCAPE, true)
	_bas(KEY_ESCAPE, false)
	await _bekle(8)
	_sonuc("Esc menu", ana.hud.menu.visible, "")
	get_viewport().get_texture().get_image().save_jpg(ana.test_yol + "/menu.jpg", .92)
	ana.hud.liste.emit()
	await _bekle(8)
	_sonuc("Yer listesi", ana.hud.yerler.visible and not ana.hud.mola.visible, "")
	get_viewport().get_texture().get_image().save_jpg(ana.test_yol + "/yerler.jpg", .92)
	ana.hud.geri.emit()
	await _bekle(3)
	_sonuc("Listeden geri", ana.hud.mola.visible and not ana.hud.yerler.visible, "")
	for x in 0 if OS.get_cmdline_user_args().has("--kalitesiz") else 3: # en yuksek ayar 300 MB daha ister
		ana.hud.b_kalite.pressed.emit()
		await _bekle(12)
		print("     %s: gpu %.1f ms" % [ana.hud.b_kalite.text, RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())])
	_bas(KEY_ESCAPE, true)
	_bas(KEY_ESCAPE, false)
	await _bekle(3)
	_sonuc("Esc kapat", not ana.hud.menu.visible and ana.fare_tutuk, "")
	b.position += Vector3(9, 0, 9)
	await _tut(KEY_R, .05)
	_sonuc("R yola don", ana.dunya.en_yakin_yol(b.position.x, b.position.z)[3] < 1.0, "")
	# uzak bir mahalleye in: kus bakisi, nisan, yukleme, inis
	await _tut(KEY_F, .05)
	await get_tree().create_timer(1.7).timeout
	k._hedef = Vector3(-6200, ana.dunya.arazi(-6200, 2600) + 900, 2600)
	k.ke = -1.45
	await _bekle(4)
	n = k.kus_nisan()
	var t0 := Time.get_ticks_msec()
	Input.parse_input_event(t)
	await _bekle(3)
	while not ana.inis.is_empty() and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	var bek := (Time.get_ticks_msec() - t0) / 1000.0
	u = ana.dunya.en_yakin_yol(b.position.x, b.position.z)
	_sonuc("Uzak mahalleye in", k.kip == Kamera.TAKIP and u[3] < 1.0 and ana.dunya.hazir_mi(b.position.x, b.position.z) and Vector2(n.x, n.z).distance_to(Vector2(b.position.x, b.position.z)) < 200, "%.1f sn bekledi, nisana %.0f m, sokak: %s, mahalle: %s" % [bek, Vector2(n.x, n.z).distance_to(Vector2(b.position.x, b.position.z)), u[2], ana.dunya.mahalle_adi(b.position.x, b.position.z)])
	await get_tree().create_timer(1.8).timeout
	p0 = b.position
	await _tut(KEY_W, 2.0)
	_sonuc("Orada surus", b.position.distance_to(p0) > 3.0, "%.1f m" % b.position.distance_to(p0))
	get_viewport().get_texture().get_image().save_jpg(ana.test_yol + "/uzakinis.jpg", .92)
	t0 = Time.get_ticks_msec()
	ana._basa_don()
	while not ana.inis.is_empty() and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	_sonuc("Kale'nin onune don", Vector2(b.position.x, b.position.z).distance_to(ana.basla) < 2.0 and ana.dunya.hazir_mi(b.position.x, b.position.z), "%.1f sn" % ((Time.get_ticks_msec() - t0) / 1000.0))
	t0 = Time.get_ticks_msec()
	ana.hud.yere.emit(0, 0)
	while not ana.inis.is_empty() and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	_sonuc("Carsiya git", Vector2(b.position.x, b.position.z).distance_to(ana.CARSI) < 2.0, "%.1f sn" % ((Time.get_ticks_msec() - t0) / 1000.0))
	await get_tree().create_timer(1.8).timeout
	p0 = b.position
	await _tut(KEY_W, 4.0)
	_sonuc("Carsida surus", b.position.distance_to(p0) > 6.0 and ana.sokak == "Bakırcılar Çarşısı", "%.1f m, %s" % [b.position.distance_to(p0), ana.sokak])
	get_viewport().get_texture().get_image().save_jpg(ana.test_yol + "/carsigit.jpg", .92)
	t0 = Time.get_ticks_msec()
	ana.hud.yere.emit(3, 6)
	while not ana.inis.is_empty() and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	var ulas := Vector2(b.position.x, b.position.z).distance_to(ana.DURAK) < 2.0
	var ulas_sn := (Time.get_ticks_msec() - t0) / 1000.0
	await get_tree().create_timer(1.8).timeout
	p0 = b.position
	await _tut(KEY_W, 4.0)
	_sonuc("Tramvay duragina git", ulas and b.position.distance_to(p0) > 6.0 and ana.mahalle.begins_with("Tramvay durağı: Gazi"), "%.1f sn, %.1f m, %s" % [ulas_sn, b.position.distance_to(p0), ana.mahalle])
	get_viewport().get_texture().get_image().save_jpg(ana.test_yol + "/duragagit.jpg", .92)
	await _yukle(Dunya.SX + 200, 300)
	b.koy(Vector2(Dunya.SX + 31, 300), PI / 2)
	await _bekle(8)
	_sonuc("Sinir uyarisi", ana.hud.l_mesaj.text.begins_with("Haritanın"), ana.hud.l_mesaj.text)
	ana.tus_testi = false
	ana.fare_al(false)
