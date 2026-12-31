extends SceneTree
## Trafikteki tek bir olayi geriye dogru izler: carpisan iki aracin son saniyeleri.
## godot --headless --path oyun --script res://trafik_iz.gd -- x z sn [kacinci olay]


func _init() -> void:
	var A := OS.get_cmdline_user_args()
	var T := Trafik.new()
	T.yukle()
	var dt := 1.0 / 30.0
	T.g_dt = dt
	T.g_mer = Vector2(float(A[0]), float(A[1]))
	T.g_goz = Vector3(float(A[0]), 42.0, float(A[1]))
	T.g_yog = T._saat_yog(17.6)
	T._son_mer = Vector2(1e9, 1e9)
	var ist := int(A[3]) if A.size() > 3 else 0
	var iz := {}
	var gor := {}
	var say := 0
	for i in int((30.0 + float(A[2])) / dt):
		T.saat_s += dt
		T._hesap()
		for a in T.araclar:
			if not iz.has(a.no):
				iz[a.no] = []
			var l: Array = iz[a.no]
			if i % 6 == 0:
				l.append("%.1f " % (i * dt) + TrafikDene.yaz(T, a))
				if l.size() > 45:
					l.pop_front()
		if i * dt < 30.0:
			continue
		for j in T.araclar.size():
			var a := T.araclar[j]
			for k in range(j + 1, T.araclar.size()):
				var o := T.araclar[k]
				if absf(o.x - a.x) > 13.0 or absf(o.z - a.z) > 13.0 or absf(o.y - a.y) > 2.5 or a.uzak > 260.0 or not TrafikDene.kutu_kutu(a, o, .12):
					continue
				var h := mini(a.no, o.no) * 100000 + maxi(a.no, o.no)
				if gor.has(h):
					continue
				gor[h] = true
				if say == ist:
					print("OLAY %d t=%.1f  #%d <> #%d" % [say, i * dt, a.no, o.no])
					for q: Trafik.Arac in [a, o]:
						print("--- #%d hl %.2f" % [q.no, q.hl])
						for w: String in iz[q.no]:
							print(w)
					T.free()
					quit()
					return
				say += 1
	print("olay yok (toplam %d)" % say)
	T.free()
	quit()
