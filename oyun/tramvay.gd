class_name Tramvay
extends RefCounted
## Gaziantep tramvayi (araclar/20_tram.mjs uretir): raylar, teller, duraklar ve araclar.
## Yakin ag oyun/veri/r/i_j.bin sehir parcasiyla birlikte yuklenir; butun hattin sade seridi her yerden gorunur.

const V := "res://veri/"
const SX := -13200.0 # Dunya ile ayni
const SZ := -12300.0
const PB := 480.0
const PN := 50

var J: Dictionary = {}
var modeller := [] # tur no -> [[ag, baslangic, bitis, golge], ...]
var m_yatak: ShaderMaterial
var m_saydam: ShaderMaterial
var _uzak: Array[RID] = []
var _tut := [] # malzeme ve aglar silinmesin
var _ek: PackedByteArray
var yuru: TramYuru # araclarin yuruyusu (Trafik.kur baslatir)


func oku() -> bool:
	if OS.get_cmdline_user_args().has("--tramsiz"): # olcum: tramvay ne kadar yuk getiriyor
		return false
	var f := FileAccess.open(V + "tram.bin", FileAccess.READ)
	if f == null:
		push_error("Eksik veri: tram.bin")
		return false
	var n := f.get_32()
	var ham := f.get_32()
	J = JSON.parse_string(f.get_buffer(n).get_string_from_utf8())
	_ek = f.get_buffer(f.get_length() - f.get_position()).decompress(ham, FileAccess.COMPRESSION_ZSTD)
	return true


func kur(d: Dunya) -> void:
	if not oku():
		return
	_malzeme()
	# uzaktan gorunen serit
	var u: Array = J.uzak
	var nv := int(u[0])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _al(u[2], nv * 12).to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = _al(u[3], nv * 12).to_vector3_array()
	a[Mesh.ARRAY_COLOR] = _al(u[4], nv * 16).to_color_array()
	a[Mesh.ARRAY_INDEX] = _al(u[5], int(u[1]) * 4).to_int32_array()
	var R := RenderingServer
	var ag := R.mesh_create()
	R.mesh_add_surface_from_arrays(ag, RenderingServer.PRIMITIVE_TRIANGLES, a)
	var m := Modeller.mat("tram_uzak")
	_tut.append(m)
	R.mesh_surface_set_material(ag, 0, m.get_rid())
	var o := R.instance_create()
	R.instance_set_base(o, ag)
	R.instance_geometry_set_cast_shadows_setting(o, RenderingServer.SHADOW_CASTING_SETTING_OFF)
	R.instance_set_scenario(o, d._sahne)
	_uzak = [o, ag]


func _al(o: float, boy: int) -> PackedByteArray:
	return _ek.slice(int(o), int(o) + boy)


func sil() -> void:
	if yuru:
		yuru.sil()
		yuru = null
	for r in _uzak:
		RenderingServer.free_rid(r)
	_uzak.clear()


func _malzeme() -> void:
	var D := Modeller
	var M := TramModel
	var p := {"gurultu": D.doku("gurultu")}
	for q: Array in [["asfalt", "asfalt"], ["beton", "beton"], ["cim", "yapaycim"], ["tas", "kirtas"], ["karo", "perontas"], ["sari", "uyari"], ["kilit", "kilit"]]:
		p[q[0]] = D.doku(q[1])
		p[q[0] + "_n"] = D.doku(q[1] + "_n")
	m_yatak = D.mat("tram", p)
	m_saydam = D.mat("tram_cam", {"gurultu": D.doku("gurultu")})
	m_saydam.render_priority = 1 # raylar yaya gecidi cizgilerinden sonra cizilir
	var es := func(a: float, b: float, kip := 0) -> ShaderMaterial:
		return D.mat("tram_esya", {"menzil": Vector2(a, b), "kip": kip})
	var cam := func(bitis: float, kip := 0) -> ShaderMaterial:
		return D.mat("tram_camlik", {"bitis": bitis, "kip": kip})
	var pano := D.mat("tram_pano", {"pano": D.doku("tram_pano"), "bitis": 230.0})
	var hale := D.hale(D.mat("hale"), [Vector3(1.80, 9.04, 0), Vector3(-1.80, 9.04, 0)]) # direkteki lambalarin isigi
	var L := {
		"direk": [[M.direk(es.call(-1.0, 60.0, 1), 0), 0.0, 175.0, 0], [M.direk(es.call(60.0, 1e9, 1), 1), 0.0, 700.0, 1], [hale, 0.0, 420.0, 0]],
		"direk1": [[M.direk(es.call(-1.0, 60.0, 1), 0, true), 0.0, 175.0, 0], [M.direk(es.call(60.0, 1e9, 1), 1, true), 0.0, 700.0, 1], [hale, 0.0, 420.0, 0]],
		"siginak": [[M.siginak(es.call(-1.0, 70.0), cam.call(70.0), 0), 0.0, 185.0, 0], [M.siginak(es.call(70.0, 1e9), null, 1), 0.0, 620.0, 1]],
		"siginak_ada": [[M.siginak(es.call(-1.0, 70.0), cam.call(70.0), 0, true), 0.0, 185.0, 0], [M.siginak(es.call(70.0, 1e9), null, 1, true), 0.0, 620.0, 1]],
		"giris": [[M.giris(es.call(-1.0, 70.0), cam.call(70.0), 0), 0.0, 185.0, 0], [M.giris(es.call(70.0, 1e9), null, 1), 0.0, 620.0, 1]],
		"korkuluk": [[M.korkuluk(es.call(-1.0, 45.0, 2), cam.call(45.0, 2), 0), 0.0, 160.0, 0], [M.korkuluk(es.call(45.0, 260.0, 2), null, 1), 0.0, 375.0, 1]],
		"bank": [[M.bank(es.call(-1.0, 95.0)), 0.0, 210.0, 1]],
		"cop": [[M.cop(es.call(-1.0, 110.0)), 0.0, 225.0, 1]],
		"yazi": [[M.yazi(pano), 0.0, 345.0, 0]],
		"pano": [[M.pano(pano), 0.0, 345.0, 1]],
		"levha": [[M.levha(es.call(-1.0, 160.0), pano), 0.0, 275.0, 1]],
		"gise": [[M.gise(es.call(-1.0, 300.0), cam.call(120.0), pano), 0.0, 415.0, 1]],
		"duba": [[M.duba(es.call(-1.0, 140.0)), 0.0, 255.0, 1]],
		"kamera": [[M.kamera(es.call(-1.0, 60.0)), 0.0, 175.0, 0]],
		"isik": [[M.isik(es.call(-1.0, 230.0), D.mat("tram_isik", {"bitis": 230.0})), 0.0, 345.0, 1]],
		"turnike": [[M.turnike(es.call(-1.0, 80.0)), 0.0, 195.0, 1]],
	}
	for ad: String in J.tur:
		modeller.append(L.get(ad, []))


## Dosyadaki ag: konum, normal, uv, uv2 (f32), renk (u8x4), sira (i32)
func _ag(b: PackedByteArray, o: int, nv: int, ni: int, m: ShaderMaterial) -> RID:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = b.slice(o, o + nv * 12).to_vector3_array()
	o += nv * 12
	a[Mesh.ARRAY_NORMAL] = b.slice(o, o + nv * 12).to_vector3_array()
	o += nv * 12
	a[Mesh.ARRAY_TEX_UV] = b.slice(o, o + nv * 8).to_vector2_array()
	o += nv * 8
	a[Mesh.ARRAY_TEX_UV2] = b.slice(o, o + nv * 8).to_vector2_array()
	o += nv * 8
	a[Mesh.ARRAY_CUSTOM0] = b.slice(o, o + nv * 4)
	o += nv * 4
	a[Mesh.ARRAY_INDEX] = b.slice(o, o + ni * 4).to_int32_array()
	var ag := RenderingServer.mesh_create()
	RenderingServer.mesh_add_surface_from_arrays(ag, RenderingServer.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	RenderingServer.mesh_surface_set_material(ag, 0, m.get_rid())
	return ag


## Sehir parcasinin tramvayi (Dunya._parca_kur icinden, arka planda cagrilir)
func parca(d: Dunya, p: Dunya.Parca, k: Vector2i, no: int) -> void:
	var ad := V + "r/%d_%d.bin" % [k.x, k.y]
	if J.is_empty() or not FileAccess.file_exists(ad):
		return
	var b := FileAccess.get_file_as_bytes(ad)
	b = b.slice(4).decompress(b.decode_s32(0), FileAccess.COMPRESSION_ZSTD)
	var g := b.decode_s32(0)
	var bas := b.slice(4, 4 + g * 12 + 16).to_int32_array()
	var o := 4 + g * 12 + 16
	for y in 2:
		var nv := bas[g * 3 + y * 2]
		var ni := bas[g * 3 + y * 2 + 1]
		if ni > 0:
			d._ornek(p, _ag(b, o, nv, ni, m_saydam if y else m_yatak), 0 if y else 1)
			d._nefes(no, nv * 60 / 1.5e6)
		o += nv * 44 + ni * 4
	for q in g:
		var n := bas[q * 3 + 2]
		var buf := b.slice(o, o + n * 64).to_float32_array()
		o += n * 64
		for m: Array in modeller[bas[q * 3]]:
			d._cok(p, [m[0], m[1], m[2], m[3]], buf, no)
