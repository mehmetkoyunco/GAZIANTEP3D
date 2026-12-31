class_name Hud
extends CanvasLayer
## Ekran bilgileri: hiz, sokak adi, harita, saat, menu ve yukleme ekrani.

const KAYNAK := "Harita: © OpenStreetMap katkıcıları (ODbL)\nYükseklik: Copernicus DEM GLO-30 © DLR e.V. 2010-2014 ve\n© Airbus Defence and Space GmbH 2014-2018, AB ve ESA sağladı\nTrafik ışıkları, duraklar, kasisler, GaziBis: Gaziantep Büyükşehir Belediyesi Açık Veri\nKale ve cami taşları: Dosseman'ın fotoğrafları (Wikimedia Commons, CC BY-SA 4.0)\nÇarşı vitrinleri: KaramürverÖzü ve Dosseman (CC BY-SA 4.0), HALUK COMERTEL (CC BY 3.0)\nHan ve çarşı taşları: Dosseman ve KaramürverÖzü (CC BY-SA 4.0), Esin Üstün (CC BY 2.0)\nDükkânların yeri ve türü: Overture Maps Foundation, OpenStreetMap\nTam liste: LISANSLAR.txt  ·  Sürüm 1.0.1"

var kok: Control
var kalin: SystemFont
var ince: SystemFont
var l_hiz: Label
var l_egim: Label
var l_sokak: Label
var l_mah: Label
var l_saat: Label
var l_ipucu: Label
var l_kus: Label
var l_mesaj: Label
var nisan: Control
var harita: ColorRect
var kuzey: Label
var yuk_ekran: ColorRect
var yuk_yazi: Label
var yuk_cubuk: ColorRect
var menu: Control
var mola: PanelContainer
var yerler: PanelContainer
var b_kalite: Button
var b_hava: Button
var l_hava: Label
var s_saat: HSlider
var s_ses: HSlider
var mesaj_sure := 0.0
var ipucu_sure := 26.0

signal devam
signal kaleye
signal yere(g: int, i: int) # "Bir yere git" listesinden secilen
signal liste
signal geri
signal kalite
signal hava
signal cik
signal saat_sec(s: float)
signal ses_sec(v: float)


func _yazi(boy: int, renk := Color.WHITE, kal := false) -> Label:
	var l := Label.new()
	var s := LabelSettings.new()
	s.font = kalin if kal else ince
	s.font_size = boy
	s.font_color = renk
	s.outline_size = maxi(4, boy / 7)
	s.outline_color = Color(0.04, 0.03, 0.02, .55)
	s.shadow_size = 6
	s.shadow_color = Color(0, 0, 0, .28)
	s.shadow_offset = Vector2(0, 2)
	l.label_settings = s
	kok.add_child(l)
	return l


## Ekran yazilarinin kapladigi yerler: yer adlari bunlarin altina girmesin
func alanlar() -> Array[Rect2]:
	var l: Array[Rect2] = [harita.get_global_rect(), l_saat.get_global_rect(), l_hava.get_global_rect()]
	for c: Label in [l_sokak, l_mah, l_hiz, l_egim]:
		l.append(Rect2(c.global_position, c.get_minimum_size()))
	if l_ipucu.modulate.a > 0.0:
		l.append(l_ipucu.get_global_rect())
	if nisan.visible:
		l.append(Rect2(nisan.global_position - Vector2(26, 26), Vector2(52, 52)))
		var g := l_kus.get_minimum_size()
		l.append(Rect2(l_kus.get_global_rect().get_center() - g * .5, g))
	return l


func _yer(c: Control, cx: float, cy: float, x: float, y: float, w: float, h: float) -> void:
	c.anchor_left = cx; c.anchor_right = cx; c.anchor_top = cy; c.anchor_bottom = cy
	c.offset_left = x; c.offset_top = y; c.offset_right = x + w; c.offset_bottom = y + h


func _ready() -> void:
	kalin = SystemFont.new()
	kalin.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Arial"])
	kalin.font_weight = 700
	ince = SystemFont.new()
	ince.font_names = PackedStringArray(["Segoe UI Semibold", "Segoe UI", "Arial"])
	kok = Control.new()
	kok.set_anchors_preset(Control.PRESET_FULL_RECT)
	kok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(kok)
	l_sokak = _yazi(40, Color(1, .97, .90), true)
	_yer(l_sokak, 0, 0, 48, 36, 1000, 52)
	l_mah = _yazi(23, Color(1, .86, .60))
	_yer(l_mah, 0, 0, 50, 88, 1000, 34)
	l_saat = _yazi(38, Color(1, .97, .90), true)
	_yer(l_saat, 1, 0, -248, 36, 200, 50)
	l_saat.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l_hava = _yazi(22, Color(1, .92, .74))
	_yer(l_hava, 1, 0, -348, 86, 300, 34)
	l_hava.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l_hiz = _yazi(118, Color.WHITE, true)
	_yer(l_hiz, 0, 1, 44, -186, 190, 130)
	l_hiz.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l_egim = _yazi(24, Color(1, .90, .72))
	_yer(l_egim, 0, 1, 248, -118, 400, 70)
	harita = ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://golge/minimap.gdshader")
	harita.material = m
	kok.add_child(harita)
	_yer(harita, 1, 1, -330, -330, 288, 288)
	kuzey = _yazi(22, Color(1, .85, .5), true)
	kuzey.text = "K"
	_yer(kuzey, 1, 1, -200, -200, 28, 28)
	kuzey.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_ipucu = _yazi(20, Color(1, .98, .94))
	l_ipucu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_yer(l_ipucu, .5, 1, 88, -86, 0, 0) # km yazisi ile harita arasina ortali; genisligi yazi kadar
	l_ipucu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var zem := StyleBoxFlat.new()
	zem.bg_color = Color(.06, .05, .04, .42)
	zem.set_corner_radius_all(16)
	zem.content_margin_left = 16
	zem.content_margin_right = 16
	zem.content_margin_top = 3
	zem.content_margin_bottom = 5
	l_ipucu.add_theme_stylebox_override("normal", zem)
	l_kus = _yazi(24, Color(1, .97, .88))
	l_kus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_yer(l_kus, .5, .5, -300, 34, 600, 40)
	l_mesaj = _yazi(30, Color(1, .92, .74), true)
	l_mesaj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_yer(l_mesaj, .5, 0, -600, 150, 1200, 46)
	nisan = Control.new()
	kok.add_child(nisan)
	_yer(nisan, .5, .5, 0, 0, 0, 0)
	nisan.draw.connect(func() -> void:
		nisan.draw_arc(Vector2.ZERO, 15, 0, TAU, 40, Color(0, 0, 0, .4), 5, true)
		nisan.draw_arc(Vector2.ZERO, 15, 0, TAU, 40, Color(1, .96, .86, .95), 2.4, true)
		nisan.draw_circle(Vector2.ZERO, 2.6, Color(.95, .16, .10)))
	_menu()
	yuk_ekran = ColorRect.new()
	yuk_ekran.color = Color(.085, .062, .045)
	yuk_ekran.set_anchors_preset(Control.PRESET_FULL_RECT)
	kok.add_child(yuk_ekran)
	var b := _yazi(92, Color(.98, .84, .58), true)
	b.text = "GAZİANTEP3D"
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.reparent(yuk_ekran)
	_yer(b, .5, .5, -800, -120, 1600, 110)
	yuk_yazi = _yazi(26, Color(.92, .86, .78))
	yuk_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	yuk_yazi.reparent(yuk_ekran)
	_yer(yuk_yazi, .5, .5, -500, 60, 1000, 40)
	var z := ColorRect.new()
	z.color = Color(1, 1, 1, .10)
	yuk_ekran.add_child(z)
	_yer(z, .5, .5, -260, 26, 520, 6)
	yuk_cubuk = ColorRect.new()
	yuk_cubuk.color = Color(.93, .30, .16)
	yuk_ekran.add_child(yuk_cubuk)
	_yer(yuk_cubuk, .5, .5, -260, 26, 0, 6)
	var kay := _yazi(16, Color(.66, .60, .52))
	kay.text = KAYNAK
	kay.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kay.reparent(yuk_ekran)
	_yer(kay, .5, 1, -500, -258, 1000, 234)
	oyun_goster(false)


func _dugme(t: String, s: Signal, k: Container, olcu := Vector2(420, 58), boy := 25) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = olcu
	b.add_theme_font_override("font", ince)
	b.add_theme_font_size_override("font_size", boy)
	b.add_theme_color_override("font_color", Color(1, .96, .88))
	for d: Array in [["normal", Color(1, 1, 1, .07)], ["hover", Color(.93, .30, .16, .92)], ["pressed", Color(.75, .20, .10)], ["focus", Color(1, 1, 1, .0)]]:
		var q := StyleBoxFlat.new()
		q.bg_color = d[1]
		q.set_corner_radius_all(10)
		b.add_theme_stylebox_override(d[0], q)
	if not s.is_null():
		b.pressed.connect(func() -> void: s.emit())
	k.add_child(b)
	return b


func _menu() -> void:
	menu = ColorRect.new()
	menu.color = Color(.04, .03, .02, .45)
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	kok.add_child(menu)
	var orta := CenterContainer.new()
	orta.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(orta)
	mola = _pano(orta, "Mola")
	var k: VBoxContainer = mola.get_child(0)
	_dugme("Devam et", devam, k)
	_dugme("Kale'nin önüne dön", kaleye, k)
	_dugme("Bir yere git", liste, k)
	b_kalite = _dugme("Grafik: Yüksek", kalite, k)
	b_hava = _dugme("Hava: Kendiliğinden", hava, k)
	var e := _yazi(21, Color(.95, .90, .82))
	e.text = "Günün saati"
	e.reparent(k)
	s_saat = HSlider.new()
	s_saat.min_value = 0; s_saat.max_value = 24; s_saat.step = .05
	s_saat.custom_minimum_size = Vector2(420, 30)
	s_saat.value_changed.connect(func(v: float) -> void: saat_sec.emit(v))
	k.add_child(s_saat)
	var e2 := _yazi(21, Color(.95, .90, .82))
	e2.text = "Ses"
	e2.reparent(k)
	s_ses = HSlider.new()
	s_ses.min_value = 0; s_ses.max_value = 1; s_ses.step = .05
	s_ses.custom_minimum_size = Vector2(420, 30)
	s_ses.value_changed.connect(func(v: float) -> void: ses_sec.emit(v))
	k.add_child(s_ses)
	_dugme("Oyundan çık", cik, k)
	var kay := _yazi(15, Color(.80, .74, .66))
	kay.text = KAYNAK
	kay.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kay.reparent(k)
	yerler = _pano(orta, "Nereye gidelim?")
	yerler.visible = false
	menu.visible = false


func _pano(ust: Container, baslik: String) -> PanelContainer:
	var pn := PanelContainer.new()
	ust.add_child(pn)
	var q := StyleBoxFlat.new()
	q.bg_color = Color(.075, .058, .045, .93)
	q.set_corner_radius_all(20)
	q.set_content_margin_all(38)
	pn.add_theme_stylebox_override("panel", q)
	var k := VBoxContainer.new()
	k.add_theme_constant_override("separation", 13)
	pn.add_child(k)
	var b := _yazi(44, Color(.98, .84, .58), true)
	b.text = baslik
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.reparent(k)
	return pn


## Gidilecek yerlerin listesi: her bolum bir sutun. L: [[baslik, [[ad, ...], ...]], ...]
func yerleri_yaz(L: Array) -> void:
	var k: VBoxContainer = yerler.get_child(0)
	var sira := HBoxContainer.new()
	sira.add_theme_constant_override("separation", 22)
	k.add_child(sira)
	for g in L.size():
		var s := VBoxContainer.new()
		s.add_theme_constant_override("separation", 9)
		sira.add_child(s)
		var t := _yazi(22, Color(.98, .84, .58))
		t.text = L[g][0]
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.reparent(s)
		for i in (L[g][1] as Array).size():
			_dugme(L[g][1][i][0], Signal(), s, Vector2(330, 48), 21).pressed.connect(func() -> void: yere.emit(g, i))
	_dugme("Geri", geri, k)


func yer_listesi(ac: bool) -> void:
	yerler.visible = ac
	mola.visible = not ac


func yukleme(m: String, o: float) -> void:
	yuk_yazi.text = m
	yuk_cubuk.offset_right = yuk_cubuk.offset_left + 520.0 * o


func oyun_goster(v: bool) -> void:
	yuk_ekran.visible = not v
	for c: Control in [l_sokak, l_mah, l_saat, l_hava, l_hiz, l_egim, harita, kuzey, l_ipucu, l_kus, l_mesaj, nisan]:
		c.visible = v


func mesaj(m: String, s := 3.0) -> void:
	l_mesaj.text = m
	mesaj_sure = s


func guncelle(dt: float, d: Dictionary) -> void:
	mesaj_sure -= dt
	l_mesaj.modulate.a = clampf(mesaj_sure * 2.0, 0, 1)
	ipucu_sure -= dt
	l_ipucu.modulate.a = clampf(ipucu_sure, 0, 1)
	var kus: bool = d.kus
	nisan.visible = kus
	l_kus.visible = kus
	l_sokak.text = d.sokak
	l_mah.text = d.mahalle
	l_hava.text = d.hava
	var s: float = d.saat
	l_saat.text = "%02d:%02d" % [int(s), int(fmod(s, 1.0) * 60)]
	if kus:
		l_hiz.text = str(roundi(d.yuk))
		l_egim.text = "metre\nyükseklik"
		l_kus.text = d.kusyazi
		l_ipucu.text = "W A S D uç   ·   Fare bak   ·   Boşluk yüksel   ·   Ctrl alçal   ·   Shift hızlan   ·   V hava   ·   M ses   ·   Sol tık buraya in   ·   F bisiklete dön"
	else:
		l_hiz.text = str(roundi(absf(d.hiz) * 3.6))
		var e := roundi(tan(d.egim) * 100.0)
		l_egim.text = "km/sa\n" + ("düz yol" if absi(e) < 2 else ("%%%d yokuş" % e if e > 0 else "%%%d iniş" % -e)) + "   %.1f km" % (d.yol / 1000.0)
		l_ipucu.text = "W A S D sür  ·  Shift hızlan  ·  Boşluk fren  ·  F kuş bakışı  ·  C kamera  ·  T saat  ·  V hava  ·  M ses  ·  R yola dön  ·  H yardım  ·  Esc menü"
	var g := kalin.get_string_size(l_hiz.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 118).x
	l_egim.offset_left = 44.0 + maxf(190.0, g) + 14.0
	l_egim.offset_right = l_egim.offset_left + 400.0
	var m: ShaderMaterial = harita.material
	m.set_shader_parameter("konum", Vector2(d.p.x, d.p.z))
	m.set_shader_parameter("aci", d.yon)
	m.set_shader_parameter("yaricap", clampf(140.0 + (d.yuk * 1.6 if kus else 0.0), 140.0, 6000.0))
	var a: float = d.yon
	var c := Vector2(-330 + 144, -330 + 144) + Vector2(sin(a), -cos(a)) * 144.0
	_yer(kuzey, 1, 1, c.x - 14, c.y - 15, 28, 28)
