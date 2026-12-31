extends Node3D
## Oyunun giris noktasi: isik ve gokyuzu, tus atamalari, kip gecisleri, olcum modu.

const KALITE := ["Hızlı", "Yüksek", "En yüksek"]
var dunya: Dunya
var bis: Bisiklet
var kam: Kamera
var hud: Hud
var yaya: Yaya
var hava := Hava.new()
var ses: Ses
var olcek_testi := false
var trafik: Trafik
var gece := 0.0
var gunes: DirectionalLight3D
var cevre: Environment
var gok: ShaderMaterial
var saat := 17.6
var mevsim := 20.0 # gunesin gok ekvatoruna uzakligi (derece): 20 yaz, -14 ekim sonu
var kalite := 1
var hazir := false
var basla := Vector2(0, 150)
var basla_yon := 0.0
var etiketler: Node3D
var etiket_sure := 0.0
var bilgi_sure := 0.0
var sokak := ""
var mahalle := ""
var test_yol := ""
var islem_us := 0
var kayit_yol := "user://kayit.cfg" # kaldigi yer, saat ve ayarlar
var kayit_sure := 0.0
const GEREKLI := 3500 # MB: acilista bundan azi bossa Windows oyunu iletisiz kapatabilir (olculen en cok ihtiyac 3.500 MB)
const CARSI := Vector2(282.5, 447.6) # carsinin bakirci sokagindaki girisi
# menudeki "Bir yere git" listesi: ad, bakilan yer (x, z), gelinen yer (x, z: en yakin yola oturur). Dort sayi degil uc sayi varsa: yer ve yon (derece)
const YERLER := [
	["Tarih, müze, park", [["Bakırcılar Çarşısı", 282.5, 447.6, -157.7], ["Zeugma Mozaik Müzesi", 230, -1020, 214, -950], ["Panorama 25 Aralık", -359, -15, -150], ["Eski Gar", -217, -756, -221, -709],
		["Kamil Ocak Millet Bahçesi", -523, -88, -605, 0], ["Masal Parkı", -2466, 245.5, -106], ["Yeşilvadi Parkı", 10, 3994.6, -96.5], ["Şelale Park", -6135, 4437, -6110, 4395], ["Şahinler Vadisi Parkı", -4487, 4888, -4430, 4930], ["Hayvanat Bahçesi", -8072, 3152, -8100, 3192]]],
	["Kurum, sağlık, spor", [["Gaziantep Üniversitesi", -5853, 3480, 96], ["Hasan Kalyoncu Üniversitesi", 4837.8, 6959, 24], ["İslam Bilim ve Teknoloji Üniv.", -7441, 9800, -31], ["Üniversite Hastanesi", -5579, 2877, 84.6], ["Mâvera Kongre Merkezi", -5885, 3230, -132.4], ["Şehir Hastanesi", 195, 5655, -93.9], ["Şahinbey Millet Camii", -1447, 5530, -1430, 5462],
		["Şahinbey Millet Kütüphanesi", -2181, 5705, -25.3], ["Valilik", -781, 112, -66.8], ["Büyükşehir Belediyesi", -824, 97, 39.9], ["Gaziantep Stadyumu", 126, -6365, 90], ["Gaziantep Garı", -64, -722, -8.1]]],
	["Kule, AVM, sanayi", [["İkonova Kuleleri", -6048, 1680, -50.9], ["Primemall", -5578, 1454, 165.3], ["Sankopark", -1779, 279, 164.8], ["Forum Gaziantep", -292, -441, -154.2], ["M1", 1572, -4308, 1612, -4258],
		["KÜSGET Sanayi Sitesi", 4465.5, -1332.4, -136.4], ["Organize Sanayi", -6962.8, -10061, -1.9]]],
	["Mahalle, yol, tünel", [["Akkent", -1444, 5700, -1444, 5928], ["Karataş", -3100, 5597, -3046, 5640], ["Çıksorut Mahallesi", 1407, -256, 1428, -200], ["100. Yıl Tünelleri", 744, 1405, 748, 1345], ["Çevre Yolu", -1900, 6355, -1960, 6355], ["Yayay Üst Geçidi", -628, -1002, -668, -1011], ["Tramvay durağı", -1112.0, -260.8, -96.5]]],
	["Semtler", [["Gaziler Caddesi", 100, 590, 138, 590.6], ["Bülbülzade", -3892.9, 4006, -60], ["Karataş Merkez", -3450, 5560.7, -88], ["İbrahimli", -4169.2, -897.5, -114], ["Osmangazi", -5113, -430.5, 91.8], ["Öğrenci kafeleri", -5688, 3573, -5699, 3590], ["Kampüs çarşısı", -6229, 3485, -100.7]]]]
const DURAK := Vector2(-1112.0, -260.8) # Gazimuhtarpasa duraginin hemen oncesi, surus seridi (saginda park eden arabalar var)
# haritada adi yazmayan yerler: ad, x, z, onem
const HANLAR := [["Bakırcılar Çarşısı", 300, 482, 3.0], ["Zincirli Bedesten", 186, 379, 2.2], ["Kürkçü Hanı", 390, 511, 1.6], ["Tütün Hanı", 341, 487, 1.5], ["Pürsefa Hanı", 419, 526, 1.4],
	["Büdeyri Hanı", 118, 103, 1.6], ["Yeni Han", 165, 266, 1.6], ["Gümrük Hanı", 104, 289, 1.6], ["Tahmis Kahvesi", 390, 573, 1.5], ["Yemişhan", 172, 781, 1.6]]
var tus_testi := false
var han_pay := 0.0 # 1: kamera bir hanin ya da carsinin icinde
var kose_sec := -1 # deneme: 0 kose golgesi yok, 1 hep var
var _onceki := Vector3.INF
var fare_tutuk := false
var inis := {} # yuklenmesi beklenen yer: p, yon, ad


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--test="):
			test_yol = a.trim_prefix("--test=")
	var hz := DisplayServer.screen_get_refresh_rate()
	if hz >= 119.0: # 144 Hz ekranda 72: her kare esit sure gorunur, surus titremez
		Engine.max_fps = int(hz / 2.0)
	Dunya.bellek("0 ilk")
	_tuslar()
	_isik()
	Dunya.bellek("1 isik+hava")
	hud = Hud.new()
	add_child(hud)
	hud.devam.connect(_menu_kapat)
	hud.kaleye.connect(func() -> void: _basa_don(); _menu_kapat())
	hud.yerleri_yaz(YERLER)
	hud.liste.connect(func() -> void: hud.yer_listesi(true))
	hud.geri.connect(func() -> void: hud.yer_listesi(false))
	hud.yere.connect(func(g: int, i: int) -> void: _yere_git(g, i); _menu_kapat())
	hud.kalite.connect(func() -> void: kalite_ayarla((kalite + 1) % 3))
	hud.saat_sec.connect(saat_ayarla)
	hud.ses_sec.connect(func(v: float) -> void:
		if ses:
			ses.duzey = v
			ses.sus = false)
	hud.hava.connect(_hava_degis)
	hud.cik.connect(func() -> void: _kaydet(); get_tree().quit())
	Dunya.bellek("2 hud")
	await _bellek_bekle()
	dunya = Dunya.new()
	add_child(dunya)
	dunya.ilerleme.connect(hud.yukleme)
	if test_yol != "":
		dunya.ilerleme.connect(func(_m: String, o: float) -> void:
			if o >= .5 and o < 1.0 and DisplayServer.get_name() != "headless":
				get_viewport().get_texture().get_image().save_jpg(test_yol + "/yukleme.jpg", .92))
	var b: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://veri/basla.json"))
	if b is Dictionary:
		basla = Vector2(b.x, b.z)
		basla_yon = b.yon
	for a in OS.get_cmdline_user_args(): # denemede: acilis yeri ve kalite. --yer=-1112,-258 --kalite=0
		if a.begins_with("--yer="):
			var q := a.trim_prefix("--yer=").split(",")
			basla = Vector2(q[0].to_float(), q[1].to_float())
		elif a.begins_with("--kalite="):
			kalite = clampi(a.trim_prefix("--kalite=").to_int(), 0, 2)
		elif a.begins_with("--kayit="): # denemeler oyuncunun kaydina dokunmaz
			kayit_yol = "user://%s.cfg" % a.trim_prefix("--kayit=")
			kayit_sure = 26.0
	var kay := _kayit_oku()
	var ilk: Vector2 = kay.get("p", basla)
	var ilk_yon: float = kay.get("yon", basla_yon)
	await dunya.kur(ilk)
	var hm: ShaderMaterial = hud.harita.material
	hm.set_shader_parameter("harita", dunya.har_dizi)
	hm.set_shader_parameter("uzak_harita", dunya.malz.uzak_harita)
	Dunya.bellek("3 dunya bitti")
	bis = Bisiklet.new()
	bis.dunya = dunya
	add_child(bis)
	kam = Kamera.new()
	kam.dunya = dunya
	kam.bis = bis
	add_child(kam)
	kam.make_current()
	Dunya.bellek("4 bisiklet")
	trafik = Trafik.new()
	add_child(trafik)
	trafik.kur(dunya)
	Dunya.bellek("5 trafik")
	yaya = Yaya.new()
	add_child(yaya)
	if yaya.kur(trafik):
		if trafik.tram:
			trafik.tram.yolcu = TramYolcu.new()
			trafik.tram.yolcu.kur(trafik.tram, yaya)
		trafik.yaya = yaya
		bis.yaya = yaya
	Dunya.bellek("6 yaya")
	bis.trafik = trafik
	_yer_etiketleri()
	bis.koy(ilk, ilk_yon, kay.get("kot", INF)) # kot: kopru altinda ya da tunelde birakilmissa ayni yola konur
	if kay.is_empty():
		kam.sapma.y = .34 # ilk bakis yukari: kalenin tepesi de gorunsun; yola cikinca kendiliginden duzelir
	kam.ani()
	etiketler.visible = false
	kalite_ayarla(kalite)
	saat_ayarla(saat)
	if kay.get("hava", -1) >= 0:
		hava.sec(kay.hava, true)
		hud.b_hava.text = "Hava: " + hava.ad(gece > .5)
	Dunya.bellek("7 kalite")
	await get_tree().process_frame
	Dunya.bellek("8 ilk kare")
	hud.oyun_goster(true)
	if test_yol == "" or AudioServer.get_driver_name() == "Dummy": # denemelerde hoparlorden ses cikmaz
		ses = Ses.new()
		add_child(ses)
		ses.duzey = kay.get("ses", ses.duzey)
		ses.sus = kay.get("sus", false)
		hud.s_ses.set_value_no_signal(ses.duzey)
	Dunya.bellek("9 ses")
	hazir = true
	print("acilis %.1f sn, bellek %d MB" % [Time.get_ticks_msec() / 1000.0, OS.get_static_memory_usage() / 1048576])
	if test_yol != "":
		var t: Node = load("res://olcum.gd").new()
		t.ana = self
		add_child(t)
	else:
		fare_al(true)
		if not kay.is_empty():
			hud.mesaj("Kaldığın yerden devam ediyorsun.\nBaşka bir yere gitmek için Esc menüsünü aç.", 7)
		else:
			hud.mesaj("Kale tam karşında. Soldaki sokaktan kuzeye git: taş kapıdan ve köprüden Kale'nin içine çıkabilirsin.\nHanlar ve Bakırcılar Çarşısı güneyde: Esc menüsünden doğrudan gidebilirsin.", 12)


## Oyun kapaninca kaldigi yer, saat, hava, ses ve grafik ayari saklanir
func _kaydet() -> void:
	if not hazir or test_yol != "":
		return
	var c := ConfigFile.new()
	var bos := inis.is_empty()
	var p: Vector2 = Vector2(bis.position.x, bis.position.z) if bos else inis.p
	c.set_value("yer", "x", snappedf(p.x, .01))
	c.set_value("yer", "z", snappedf(p.y, .01))
	c.set_value("yer", "yon", bis.yon if bos else inis.yon)
	if bos:
		c.set_value("yer", "kot", snappedf(bis.position.y, .01))
	c.set_value("ayar", "saat", saat)
	c.set_value("ayar", "hava", hava.secim)
	c.set_value("ayar", "kalite", kalite)
	if ses:
		c.set_value("ayar", "ses", ses.duzey)
		c.set_value("ayar", "sus", ses.sus)
	c.save(kayit_yol)


func _kayit_oku() -> Dictionary: # kayit yoksa ya da bozuksa bos doner: oyun Kale'nin onunden baslar
	var c := ConfigFile.new()
	if test_yol != "" or c.load(kayit_yol) != OK:
		return {}
	var p := Vector2(float(c.get_value("yer", "x", INF)), float(c.get_value("yer", "z", INF)))
	if not dunya.icinde(p.x, p.y, 60.0):
		return {}
	kalite = clampi(int(c.get_value("ayar", "kalite", kalite)), 0, 2)
	saat = clampf(float(c.get_value("ayar", "saat", saat)), 0.0, 24.0)
	return {"p": p, "yon": float(c.get_value("yer", "yon", 0.0)), "kot": float(c.get_value("yer", "kot", INF)), "hava": clampi(int(c.get_value("ayar", "hava", -1)), -1, 6),
		"ses": clampf(float(c.get_value("ayar", "ses", .7)), 0.0, 1.0), "sus": bool(c.get_value("ayar", "sus", false))}


func _notification(n: int) -> void:
	if n == NOTIFICATION_WM_CLOSE_REQUEST or n == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_kaydet()


## Oyunun isteyecegi kadar bellek ayrilabiliyor mu: MB (en cok GEREKLI), olculemezse -1. Kucuk bir dosya dev bir tampona okunur: Windows yer ayirir,
## sayfalara dokunulmaz, hemen geri verilir (25 ms). Baska program calistirilmaz: Oyna.bat kapaninca Windows buna izin vermiyor.
func _bos_bellek() -> int:
	var y := "user://bellek.bin"
	var f := FileAccess.open_compressed(y, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return -1
	f.store_8(1)
	f.close()
	var n := GEREKLI
	while n > 0:
		f = FileAccess.open_compressed(y, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		if f == null:
			return -1
		if f.get_buffer(n * 1048576).size() == 1:
			break
		n -= 250
	f = null
	DirAccess.remove_absolute(y)
	return n


## Bellek yetmeyecekse haber verir, baska programlar kapatilip yer acilinca kendiliginden surdurur. Denemede: --bos=1800,1500,4000
func _bellek_bekle() -> void:
	var dene := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bos="):
			dene = a.trim_prefix("--bos=").split(",")
	if test_yol != "" and dene.is_empty():
		return
	var n := 0
	while true:
		var b := -1
		if n < dene.size():
			b = dene[n].to_int()
		else:
			var i := Thread.new()
			i.start(_bos_bellek)
			while i.is_alive():
				await get_tree().process_frame
			b = i.wait_to_finish()
		n += 1
		if b < 0 or b >= GEREKLI:
			break
		var gb := ("%.1f" % (b / 1024.0)).replace(".", ",")
		hud.yukleme("Bilgisayarın belleği dolu: %s GB boş, oyuna 3,5 GB gerekiyor.\nAlt+Tab ile çıkıp tarayıcı gibi açık programları kapat; oyun kendiliğinden sürer.\n\nEnter: yine de dene   ·   Esc: çık" % gb, 0.0)
		for k in 40:
			await get_tree().create_timer(.05).timeout
			if k == 20 and test_yol != "":
				get_viewport().get_texture().get_image().save_jpg(test_yol + "/bellekyok.jpg", .92)
			if Input.is_key_pressed(KEY_ESCAPE):
				get_tree().quit()
				return
			if Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER):
				return


func _tuslar() -> void:
	var t := {"ileri": [KEY_W, KEY_UP], "geri": [KEY_S, KEY_DOWN], "sol": [KEY_A, KEY_LEFT], "sag": [KEY_D, KEY_RIGHT], "hizli": [KEY_SHIFT], "fren": [KEY_SPACE], "yuksel": [KEY_SPACE, KEY_E], "alcal": [KEY_CTRL, KEY_Q]}
	for a: String in t:
		InputMap.add_action(a)
		for k: int in t[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k as Key
			InputMap.action_add_event(a, e)


func _isik() -> void:
	add_child(hava)
	hava.yagis_kur()
	var gd := hava.dokular()
	gd["gurultu"] = Modeller.doku("gurultu")
	gok = Modeller.mat("gokyuzu", gd)
	cevre = Environment.new()
	cevre.background_mode = Environment.BG_SKY
	cevre.sky = Sky.new()
	cevre.sky.sky_material = gok
	cevre.sky.radiance_size = Sky.RADIANCE_SIZE_256
	cevre.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	cevre.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	cevre.ambient_light_sky_contribution = .72
	cevre.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	cevre.tonemap_mode = Environment.TONE_MAPPER_ACES
	cevre.tonemap_white = 7.0
	cevre.glow_enabled = true
	cevre.glow_intensity = .55
	cevre.glow_bloom = .02
	cevre.glow_hdr_threshold = 1.25
	cevre.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	cevre.fog_enabled = true
	cevre.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	cevre.fog_sun_scatter = .10
	cevre.fog_aerial_perspective = .55
	cevre.adjustment_enabled = true
	cevre.adjustment_saturation = 1.06
	cevre.adjustment_contrast = 1.05
	var w := WorldEnvironment.new()
	w.environment = cevre
	add_child(w)
	gunes = DirectionalLight3D.new()
	gunes.shadow_enabled = true
	gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	gunes.directional_shadow_blend_splits = true
	gunes.directional_shadow_split_1 = .06
	gunes.directional_shadow_split_2 = .18
	gunes.directional_shadow_split_3 = .45
	gunes.shadow_bias = .04
	gunes.shadow_normal_bias = 1.4
	gunes.light_angular_distance = 0.0
	add_child(gunes)


func saat_ayarla(s: float) -> void:
	saat = fposmod(s, 24.0)
	var de := deg_to_rad(mevsim)
	var en := deg_to_rad(37.07)
	var h := deg_to_rad((saat - 12.5) * 15.0)
	var d := Vector3(-cos(de) * sin(h), sin(en) * sin(de) + cos(en) * cos(de) * cos(h), -(sin(de) * cos(en) - cos(de) * cos(h) * sin(en)))
	var y := d.y
	gece = 1.0 - smoothstep(-.12, .05, y)
	var gun := smoothstep(-.02, .10, y)
	var yuk := smoothstep(.0, .55, y)
	var renk := Color(1.0, .55, .27).lerp(Color(1.0, .93, .83), smoothstep(.01, .36, y))
	var gd := d
	var guc := lerpf(1.5, 2.35, yuk) * gun
	if gun < .02: # ay isigi
		gd = Vector3(.45, .70, .35).normalized()
		renk = Color(.55, .68, 1.0)
		guc = .40 * gece
	# --- hava: bulut gunesi kapatir, gok grilesir, isik yumusar
	var hv := hava.d
	var kap := smoothstep(.70, 1.0, hv[0]) # kapali gok
	var acik := hv[2]
	var ayd := smoothstep(-.10, .45, y) # kapali gunde gogun aydinligi gunesin yuksekligine bagli
	var tepe := smoothstep(.82, .98, kap) * gun # kapali gokte isik tepeden gelir, golgesi cok yumusaktir
	_gun_guc = lerpf(guc * (acik if gun >= .02 else lerpf(1.0, .12, kap)), .72 * ayd * (1.0 - .35 * hv[1]), tepe)
	gunes.light_color = renk.lerp(Color(.88, .93, 1.0), kap * .85)
	gd = gd.lerp(Vector3(.16, 1.0, .10).normalized(), tepe).normalized()
	gunes.shadow_blur = lerpf(1.0, 4.0, tepe)
	gunes.look_at_from_position(Vector3.ZERO, -gd, Vector3.UP if absf(gd.y) < .98 else Vector3.RIGHT)
	var ust := Color(.050, .19, .59).lerp(Color(.052, .232, .71), yuk)
	var ufuk := Color(.98, .63, .38).lerp(Color(.66, .82, .97), smoothstep(.04, .40, y))
	var gri := Color(.70, .745, .80) * lerpf(.16, 1.0, ayd) * (1.0 - .50 * hv[1])
	ust = ust.lerp(gri * Color(.86, .92, 1.0), kap * .94)
	ufuk = ufuk.lerp(gri * 1.05, kap * .90).lerp(Color(.80, .82, .84) * lerpf(.16, 1.0, ayd), hv[5] * .85)
	ust = ust.lerp(ufuk, hv[5] * .8)
	ust = ust.lerp(Color(.012, .022, .070).lerp(Color(.088, .072, .062), kap), gece)
	ufuk = ufuk.lerp(Color(.105, .085, .115).lerp(Color(.215, .165, .122), maxf(kap, hv[5])), gece)
	gok.set_shader_parameter("ust", ust)
	gok.set_shader_parameter("ufuk", ufuk)
	gok.set_shader_parameter("gunes_rengi", renk if gun >= .02 else Color(.4, .5, .7))
	gok.set_shader_parameter("yon", d.normalized())
	gok.set_shader_parameter("gece", gece)
	gok.set_shader_parameter("bulut", hv[0])
	gok.set_shader_parameter("koyu", hv[1])
	gok.set_shader_parameter("tul", hv[7])
	gok.set_shader_parameter("sis", clampf(hv[5] * 1.05, 0.0, 1.0))
	cevre.ambient_light_color = Color(.84, .82, .80).lerp(Color(.92, .72, .62), (1.0 - smoothstep(.02, .35, y)) * .4 * (1.0 - kap)).lerp(Color(.80, .84, .90), kap * .8).lerp(Color(.20, .225, .33), gece)
	cevre.ambient_light_energy = lerpf(lerpf(1.30, 1.62, kap), 2.7, gece)
	cevre.fog_light_color = ufuk.lerp(ust, .25 * (1.0 - hv[5]))
	cevre.fog_light_energy = lerpf(lerpf(.85, 1.0, kap), .5, gece)
	cevre.fog_sun_scatter = .10 * (1.0 - kap)
	# fotograf makinesi gibi: yuksek gunes altinda pozlama kisilir, kapali havada biraz acilir
	var yerde := _gun_guc * maxf(gd.y, .05) + .45
	cevre.tonemap_exposure = lerpf(clampf(sqrt(1.35 / yerde), .60, 1.0) if tepe < .5 else 1.14, 1.35, gece)
	_gun_yon = gd
	_gun_renk = gunes.light_color
	_gun_isigi()
	RenderingServer.global_shader_parameter_set("gece", gece)
	if dunya.kent:
		dunya.kent.gece_ver(gece)
		dunya.kurum.gece_ver(gece)
	RenderingServer.global_shader_parameter_set("gunes_yon", gd)
	if bis:
		bis.far_isik.visible = gece > .25
	if hud and not hud.s_saat.has_focus():
		hud.s_saat.set_value_no_signal(saat)


var _gun_guc := 1.0
var yansima := true
var yans_sec := -1.0 # sinama: islak zemin yansimasinin gucu; -1 oyunun kendi secimi
var _gun_yon := Vector3.UP
var _gun_renk := Color.WHITE


func _gun_isigi() -> void: # gunesin onunden gecen bulut ve simsek: yalniz isigin gucu degisir
	var guc := _gun_guc * hava.golge_pay
	gunes.light_energy = guc + hava.simsek * .8
	gunes.visible = gunes.light_energy > .015
	gunes.shadow_enabled = gunes.light_energy > .14
	RenderingServer.global_shader_parameter_set("gunes_isik", Vector4(_gun_renk.r * guc, _gun_renk.g * guc, _gun_renk.b * guc, 1))


func kalite_ayarla(k: int) -> void:
	kalite = k
	hud.b_kalite.text = "Grafik: " + KALITE[k]
	var v := get_viewport()
	cevre.ssao_enabled = k >= 1
	cevre.ssao_radius = 1.6
	cevre.ssao_intensity = 2.4
	cevre.ssao_power = 1.6
	cevre.ssil_enabled = false
	cevre.ssr_enabled = false
	cevre.ssr_max_steps = [32, 48, 72][k]
	cevre.ssr_fade_in = .1
	cevre.ssr_fade_out = 1.6
	cevre.ssr_depth_tolerance = .6
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][k]
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
	_olcek_yaz(0)
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096][k], true)
	trafik.g_azami = [100, 170, 220][k]
	yaya.g_azami = [80, 150, 210][k]


## Goruntu saniyede 60 karenin altina inerse ic cozunurluk kademe kademe azalir (FSR ile keskinlestirilir), ekran karti ferahlayinca geri gelir
const OLCEK := [1.0, .88, .77, .67]
var olcek_no := 0
var _sure_ort := .0166
var _gpu_ort := 10.0
var _olcek_bekle := 4.0


func _olcekle(dt: float) -> void:
	_sure_ort = lerpf(_sure_ort, clampf(dt, .005, .034), .03)
	_gpu_ort = lerpf(_gpu_ort, RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), .03)
	_olcek_bekle -= dt
	if _olcek_bekle > 0.0:
		return
	if _sure_ort > 1.0 / 58.5 and _gpu_ort > 13.0 and olcek_no < OLCEK.size() - 1:
		_olcek_yaz(olcek_no + 1)
		_olcek_bekle = 2.0
	elif olcek_no > 0 and _gpu_ort < 11.6:
		_olcek_yaz(olcek_no - 1)
		_olcek_bekle = 8.0


func _olcek_yaz(n: int) -> void:
	olcek_no = n
	var v := get_viewport()
	var o: float = OLCEK[n] * [.70, 1.0, 1.0][kalite]
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if o < .999 else Viewport.SCALING_3D_MODE_BILINEAR
	v.scaling_3d_scale = o


func altta() -> bool: # bisiklet kapali tunelde mi
	return dunya.kopru.bul(bis.position.x, bis.position.z, bis.position.y) and dunya.kopru.tur == 4


func _basa_don() -> void:
	_git(basla, basla_yon, "Kale'nin önü")


## Listedeki yere en yakin yola gider, yuzu o yere doner
func _yere_git(g: int, i: int) -> void:
	var y: Array = YERLER[g][1][i]
	if y.size() == 4:
		_git(Vector2(y[1], y[2]), deg_to_rad(y[3]), y[0])
		return
	var k := dunya.en_yakin_yol(y[3], y[4], false, 12)
	var p: Vector2 = k[0] if k[3] < 200.0 else Vector2(y[3], y[4])
	if k[3] < 200.0 and k[5] > 2.7: # tasit yolu: seridin ortasinda degil kenarda durur; yer karsidaysa uzak kenarda, yol boyuncaysa sagda
		var d := (Vector2(y[1], y[2]) - p).normalized()
		var n := Vector2(-k[1].y, k[1].x)
		var a := n.dot(d)
		if (a > 0.0) if absf(a) > .5 else (n.dot(Vector2(-d.y, d.x)) < 0.0):
			n = -n
		p += n * (k[5] - 1.0)
	_git(p, atan2(p.x - float(y[1]), p.y - float(y[2])), y[0])


## Sehrin herhangi bir yerine gider. Orasi yuklu degilse once ustunde bekler, hazir olunca iner.
func _git(p: Vector2, yon: float, ad: String) -> void:
	dunya.hizli = 1
	dunya.merkezle(p.x, p.y)
	inis = {"p": p, "yon": yon, "ad": ad, "t": 0.0}
	if dunya.hazir_mi(p.x, p.y):
		_kon()
		return
	bis.kontrol = false
	if kam.kip != Kamera.KUS:
		kam.kip_degis(Kamera.KUS)
		hud.ipucu_sure = 0.0
	if Vector2(kam._hedef.x, kam._hedef.z).distance_to(p) > 900.0 or kam.gec < 1.0: # uzak yer: ustune gec
		kam.ky = yon
		kam.ke = -.62
		kam._hedef = Vector3(p.x + sin(yon) * 230.0, dunya.arazi(p.x, p.y) + 200.0, p.y + cos(yon) * 230.0)
		kam.gec = 1.0
	kam.hareket = false


func _kon() -> void: # beklenen yere in
	var uzak: bool = Vector2(bis.position.x, bis.position.z).distance_to(inis.p) > 300.0
	bis.koy(inis.p, inis.yon)
	bis.kontrol = true
	etiketler.visible = false
	hud.ipucu_sure = 8.0
	kam.hareket = true
	if kam.kip == Kamera.KUS:
		kam.kip_degis(Kamera.TAKIP)
	else:
		kam.kip = Kamera.TAKIP
		kam.sapma = Vector2.ZERO
		if uzak or test_yol != "":
			kam.ani()
	if inis.ad != "":
		hud.mesaj(inis.ad, 2.5)
	inis = {}


func _yer_etiketleri() -> void:
	etiketler = Node3D.new()
	add_child(etiketler)
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Segoe UI Semibold", "Segoe UI", "Arial"])
	var kon: Array[Vector3] = []
	var l := dunya.yerler.filter(func(q: Array) -> bool: return q[0] != "Bakircilar Çarsisi") # adi HANLAR'da duzgun yazili
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[4] > b[4])
	for h: Array in HANLAR:
		_etiket(f, h[0], Vector3(h[1], 0, h[2]), Color(1, .93, .74), 2600.0 if h[3] > 2.0 else 1500.0, h[3])
	for t: Array in [["Gaziantep Kalesi", "castle", 12, 2, 1e6]] + l:
		var p := Vector3(t[2], 0, t[3])
		var onem: bool = t[1] in ["castle", "museum", "university", "stadium", "hospital", "attraction", "zoo", "townhall", "bus_station", "station", "mall", "industrial", "tower"] or (t[1] == "park" and t[4] > 40000)
		if not onem and t[4] < 400 or str(t[0]).length() > 38:
			continue
		var cok := false
		for q in kon:
			if q.distance_to(p) < (170.0 if onem else 260.0):
				cok = true
				break
		if cok or kon.size() > 240:
			continue
		kon.append(p)
		_etiket(f, t[0], p, Color(1, .93, .74) if t[1] in ["castle", "museum", "attraction"] else Color(.80, 1, .70) if t[1] in ["park", "zoo"] else Color(1, .86, .72) if t[1] in ["mall", "tower"] else Color(.84, .90, 1) if t[1] == "industrial" else Color(1, 1, 1), 5200.0 if onem else 1700.0, 4.0 if t[1] == "castle" else 2.0 if onem else 1.0)
	if trafik.tram: # tramvay duraklari
		var dr := trafik.tram.duraklar()
		for ad: String in dr:
			var o: Vector3 = dr[ad]
			_etiket(f, "Tramvay: " + ad, Vector3(o.x / o.z, 0, o.y / o.z), Color(.70, .96, .76), 1900.0, 1.5, 4.0)
	etiketler.visible = false


func _etiket(f: Font, ad: String, p: Vector3, renk: Color, uzak: float, onem: float, yuk := 22.0) -> void:
	var e := Label3D.new()
	e.text = ad
	e.font = f
	e.font_size = 30
	e.outline_size = 9
	e.pixel_size = .00075
	e.fixed_size = true
	e.no_depth_test = true
	e.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	e.modulate = renk
	e.outline_modulate = Color(.10, .06, .03, .85)
	e.position = Vector3(p.x, dunya.yukseklik(p.x, p.z) + maxf(dunya.bina_ust(p.x, p.z), 8) + yuk, p.z)
	e.visibility_range_end = uzak
	e.set_meta("onem", onem)
	e.set_meta("hedef", 0.0)
	etiketler.add_child(e)


## Ekranda ust uste binen yer adlarindan yakin ve onemli olan kalir, digerleri yavasca kaybolur.
func _etiket_ayikla(dt: float) -> void:
	etiket_sure -= dt
	if etiket_sure <= 0.0:
		etiket_sure = .2
		var l := []
		for e: Label3D in etiketler.get_children():
			var u := kam.global_position.distance_to(e.position)
			if u < e.visibility_range_end and not kam.is_position_behind(e.position):
				l.append([u / float(e.get_meta("onem")), e])
			e.set_meta("hedef", 0.0)
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var dolu := hud.alanlar()
		var cok := dolu.size() + 26
		var ek := get_viewport().get_visible_rect().size
		for q: Array in l:
			var e: Label3D = q[1]
			var g := 11.0 * e.text.length() + 24.0
			var r := Rect2(kam.unproject_position(e.position) - Vector2(g * .5, 24), Vector2(g, 48))
			if r.end.x < 0 or r.position.x > ek.x or r.end.y < 0 or r.position.y > ek.y:
				continue
			var bos := true
			for o in dolu:
				if o.intersects(r):
					bos = false
					break
			if bos and dolu.size() < cok:
				dolu.append(r)
				e.set_meta("hedef", 1.0)
	for e: Label3D in etiketler.get_children():
		var a := move_toward(e.modulate.a, float(e.get_meta("hedef")), dt * 4.0)
		if a != e.modulate.a:
			e.modulate.a = a
			e.outline_modulate.a = a * .85
			e.visible = a > .01


## Fareyi oyuna al ya da geri ver. Testte gercek fareye hic dokunulmaz.
func fare_al(al: bool) -> void:
	fare_tutuk = al
	if test_yol == "":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if al else Input.MOUSE_MODE_VISIBLE


func _hava_degis() -> void:
	hava.sonraki()
	hud.b_hava.text = "Hava: " + (hava.ad(gece > .5) if hava.secim >= 0 else "Kendiliğinden")
	hud.mesaj("Hava: " + hava.ad(gece > .5) if hava.secim >= 0 else "Hava kendiliğinden değişecek", 2.2)


func _menu_kapat() -> void:
	hud.menu.visible = false
	hud.yer_listesi(false)
	fare_al(true)


func _unhandled_input(e: InputEvent) -> void:
	if not hazir or (test_yol != "" and not tus_testi):
		return
	if e is InputEventMouseMotion and fare_tutuk:
		kam.fare(e.relative)
	elif e is InputEventMouseButton and e.pressed and not hud.menu.visible:
		if not fare_tutuk:
			fare_al(true)
		elif e.button_index == MOUSE_BUTTON_LEFT and kam.kip == Kamera.KUS and kam.gec >= 1.0 and inis.is_empty():
			_in()
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP:
			kam.mesafe = maxf(2.6, kam.mesafe - .4)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			kam.mesafe = minf(9.0, kam.mesafe + .4)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:
				if hud.menu.visible:
					_menu_kapat()
				else:
					hud.menu.visible = true
					fare_al(false)
			KEY_F:
				if not hud.menu.visible and inis.is_empty():
					_kus(kam.kip != Kamera.KUS)
			KEY_C:
				if kam.kip != Kamera.KUS:
					kam.kip_degis(Kamera.GOZ if kam.kip == Kamera.TAKIP else Kamera.TAKIP)
					kam.gec = .55
			KEY_R:
				if kam.kip != Kamera.KUS and not hud.menu.visible:
					var alt := altta()
					var y := dunya.en_yakin_yol(bis.position.x, bis.position.z, false, 5, alt)
					if y[3] < 500.0:
						var d: Vector2 = y[1]
						if d.dot(Vector2(-sin(bis.yon), -cos(bis.yon))) < 0:
							d = -d
						bis.koy(y[0], atan2(-d.x, -d.y), bis.position.y if alt else INF)
						kam.ani()
			KEY_V:
				_hava_degis()
			KEY_M:
				if ses:
					ses.sus = not ses.sus
					hud.mesaj("Ses kapalı" if ses.sus else "Ses açık", 1.6)
			KEY_H:
				hud.ipucu_sure = 0.0 if hud.ipucu_sure > 0 else 26.0
			KEY_F11:
				var w := get_window()
				w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN


func _kus(ac: bool) -> void:
	if ac:
		kam.kip_degis(Kamera.KUS)
		bis.kontrol = false
		etiketler.visible = true
		hud.ipucu_sure = 26.0
	else: # bisikletin durdugu yere don
		_git(Vector2(bis.position.x, bis.position.z), bis.yon, "")


func _in() -> void: # nisan alinan sokaga in
	var p := kam.kus_nisan()
	if p == Vector3.INF:
		return
	var y := dunya.en_yakin_yol(p.x, p.z, false, 12)
	if y[3] > 400.0 or not dunya.icinde(y[0].x, y[0].y, 60.0):
		hud.mesaj("Yakında yol yok, bir sokağa nişan al.")
		return
	var d: Vector2 = y[1]
	var b := -kam.global_basis.z
	if d.dot(Vector2(b.x, b.z)) < 0:
		d = -d
	_git(y[0], atan2(-d.x, -d.y), y[2] if y[2] != "" else dunya.mahalle_adi(p.x, p.z))


func _process(dt: float) -> void:
	if not hazir:
		return
	if test_yol == "" or olcek_testi:
		_olcekle(dt)
	dt = minf(dt, .05)
	if ses:
		ses.menu = hud.menu.visible
	if hud.menu.visible:
		return
	if Input.is_physical_key_pressed(KEY_T) and (test_yol == "" or tus_testi):
		saat_ayarla(saat + dt * 1.6)
	kayit_sure += dt
	if kayit_sure > 30.0:
		kayit_sure = 0.0
		_kaydet()
	var t0 := Time.get_ticks_usec()
	hava.soguk = mevsim < -8.0
	hava.guncelle(dt, _gun_yon if gece < .5 else Vector3.ZERO)
	if hava.degisti:
		hava.degisti = false
		saat_ayarla(saat)
	else:
		_gun_isigi()
	if not inis.is_empty():
		inis.t += dt
		if dunya.hazir_mi(inis.p.x, inis.p.y):
			_kon()
		elif inis.t > .25:
			hud.mesaj("Sokaklar hazırlanıyor…", .6)
	bis.guncelle(dt)
	kam.guncelle(dt)
	var yer := dunya.yukseklik(kam.global_position.x, kam.global_position.z)
	dunya.han.guncelle(kam.global_position, -kam.global_basis.z, yer)
	if yaya and yaya.acik:
		yaya.goz_yer = dunya.han.goz_yeri(kam.global_position, yer)
	var hp := 1.0 if dunya.han.icinde(kam.global_position, yer) else 0.0
	han_pay = hp if kam.global_position.distance_squared_to(_onceki) > 400.0 else move_toward(han_pay, hp, dt * .6)
	_onceki = kam.global_position
	var kus := kam.kip == Kamera.KUS
	bis.visible = not kus or kam.global_position.distance_squared_to(bis.global_position + Vector3(0, 1.3, 0)) > 1.4 # ucarken kamera surucunun icine girerse
	var yk := maxf(kam.position.y - dunya.yukseklik(kam.position.x, kam.position.z), 1.0)
	hava.yagis(dt, kam.global_position, -kam.global_basis.z, kam.position.y - yk, (kus or not altta()) and dunya.han.ustu(kam.global_position) > 1e8, cevre.fog_light_color * lerpf(.95, .16, gece), dunya)
	dunya.goster(Vector3(kam.position.x, yk, kam.position.z), lerpf(1700.0, 640.0, smoothstep(150.0, 420.0, yk)) if kus else 1e9)
	if inis.is_empty(): # ayrintili bolge oyuncuyu izler; kus bakisinda yalniz alcakta
		if not kus:
			dunya.merkezle(bis.position.x, bis.position.z)
		elif yk < 700.0:
			var il := -kam.global_basis.z
			var iu := minf(yk * 1.2, 500.0)
			dunya.hizli = maxi(dunya.hizli, 0 if dunya.tamam() else 1)
			dunya.merkezle(kam.position.x + il.x * iu, kam.position.z + il.z * iu)
	if trafik.acik:
		var on := -kam.global_basis.z
		var ile := Vector2(on.x, on.z) * minf(yk * 1.2, 500.0) if kus else Vector2.ZERO
		trafik.gece = gece
		trafik.g_isl = maxf(hava.islak, hava.kar_ort * 1.7)
		yaya.g_saat = saat
		yaya.g_serin = maxf(clampf((10.0 - mevsim) / 26.0, 0.0, 1.0), maxf(hava.d[4], hava.d[3] * .5))
		yaya.g_yog = 1.0 - .45 * smoothstep(.1, .6, hava.d[3]) - .22 * smoothstep(.7, 1.0, hava.d[3]) - .35 * hava.d[4]
		yaya.g_yagis = hava.d[3]
		yaya.g_kar = hava.kar_ort
		if ses: # onceki hesap bitip yenisi baslamadan cagrilir: araclar ve yayalar guvenle okunur
			trafik.arada = ses.guncelle.bind(dt, bis, hava, trafik, kam.global_position, yk, kus, gece, mevsim > 5.0)
		trafik.guncelle(dt, kam.global_position, on, (Vector2(kam.position.x, kam.position.z) if kus else Vector2(bis.position.x, bis.position.z)) + ile, kus, bis, saat)
	var yumusak := gunes.shadow_blur > 3.0 and yk < 140.0 # kapali hava: golgeler bulanik, az dilim yeter
	gunes.directional_shadow_max_distance = clampf(yk * 9.0, 210.0, 4200.0) if kus or kam.gec < 1 else (120.0 if yumusak else 210.0)
	dunya.uzak_golge(gunes.directional_shadow_max_distance > 800.0)
	dunya.uzak_sik(kam.global_position)
	gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if yk > 140.0 or yumusak else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	gunes.directional_shadow_blend_splits = not yumusak
	gunes.directional_shadow_split_1 = .18 if yumusak else (.06 if yk < 40 else .22)
	gunes.directional_shadow_split_2 = .18 if yk < 40 else .42
	gunes.directional_shadow_split_3 = .45 if yk < 40 else .68
	cevre.fog_density = lerpf(.00075, .000055, smoothstep(5.0, 260.0, yk)) + hava.d[5] * hava.d[5] * lerpf(.020, .0022, smoothstep(5.0, 400.0, yk)) + hava.d[5] * lerpf(.0022, .0003, smoothstep(5.0, 400.0, yk))
	RenderingServer.global_shader_parameter_set("sis", cevre.fog_density)
	# kose golgesinin cizimi 4 ms surer. Gece secilmez, han ve carsida isik haritasinin icinde zaten vardir: oralarda yavasca soner
	# Kus bakisinda 13 m'den sonra soner: 30 m'de gorunmez, yari yariya bos bir yuktur
	var kose := (1.0 - smoothstep(.55, .97, gece)) * (1.0 - han_pay) * (1.0 - smoothstep(13.0, 30.0, yk) * float(kus)) if kose_sec < 0 else float(kose_sec)
	cevre.ssao_enabled = kalite >= 1 and yk < 90.0 and kose > .004
	cevre.ssao_intensity = 2.4 * kose
	# islak yolda binalar, isiklar, araclar yansir. Han ve carsinin gri gun isiginda yansima secilmez ama 5 ms surer: orada soner, gece kalir
	var yans := lerpf(1.0 - han_pay, 1.0, smoothstep(.55, .97, gece)) if yans_sec < 0 else yans_sec
	cevre.ssr_enabled = kalite >= 1 and yk < 45.0 and hava.islak > .3 and hava.kar_ort < .3 and yansima and yans > .01
	cevre.ssr_fade_out = lerpf(24.0, 1.6, sqrt(yans))
	if not dunya.icinde(kam.position.x if kus else bis.position.x, kam.position.z if kus else bis.position.z, 45.0):
		hud.mesaj("Haritanın sınırı burası.", 1.5)
	if etiketler.visible:
		_etiket_ayikla(dt)
	bilgi_sure -= dt
	if bilgi_sure <= 0:
		bilgi_sure = .4
		var p := kam.position if kus else bis.position
		if kus:
			sokak = "Kuş bakışı"
		else:
			var y := dunya.en_yakin_yol(p.x, p.z, true, 2, altta())
			sokak = y[2] if y[3] < 16 else ""
		mahalle = dunya.mahalle_adi(p.x, p.z)
		if mahalle != "" and not mahalle.contains("Mah"):
			mahalle += " Mahallesi"
		if sokak == "": # haritada adi olmayan sokak
			sokak = mahalle
			mahalle = "Gaziantep"
		var dk := "" if kus or trafik.tram == null else trafik.tram.durak_adi(p.x, p.z)
		if dk != "":
			mahalle = "Tramvay durağı: " + dk
	var ky := ""
	if kus:
		ky = "Sol tık: buraya in"
	hud.guncelle(dt, {"kus": kus, "sokak": sokak, "mahalle": mahalle, "saat": saat, "hava": hava.ad(gece > .5), "hiz": bis.hiz, "egim": bis.egim, "yol": bis.yol, "yuk": yk, "p": kam.position if kus else bis.position, "yon": kam.ky if kus else bis.yon, "kusyazi": ky})
	islem_us = Time.get_ticks_usec() - t0
