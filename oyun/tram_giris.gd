extends SceneTree
## Peronlarin kaldirima baglantisini bir kez hesaplayip veri/tram_giris.json'a yazar (yaya.bin ve tram.bin'den sonra)
func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TramYolcu.DOSYA))
	var tv := Tramvay.new()
	tv.oku()
	var T := Trafik.new()
	var Y := Yaya.new()
	T.yukle()
	Y.yukle(T)
	var W := TramYuru.new()
	T.tram = W
	W.kur(tv, T)
	var O := TramYolcu.new()
	O.kur(W, Y)
	var J := {}
	var say := [0, 0, 0]
	for p in O.per:
		O._girisler(p)
		var l := []
		for c: Dictionary in p.cik:
			say[c.tip] += 1
			var q := {}
			for ad: String in c:
				q[ad] = [snappedf(c[ad].x, .01), snappedf(c[ad].y, .01)] if c[ad] is Vector2 else c[ad]
			l.append(q)
		J[str(p.no)] = l
	var f := FileAccess.open(TramYolcu.DOSYA, FileAccess.WRITE)
	f.store_string(JSON.stringify(J))
	f.close()
	print("tramvay girisleri: haritadaki gecit %d, dik gecis %d, baglantisiz %d" % [say[1], say[2], say[0]])
	Y.free()
	T.free()
	quit()
