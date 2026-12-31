// Camdan gorunen 3B dukkan ici: cephe ve ozel (alisveris merkezi vitrini) ortak kullanir
uniform sampler2DArray ic_resim : source_color, filter_linear_mipmap_anisotropic, repeat_disable; // 3B kurulmus 20 dukkan ve 8 atolye x 5 aci, her biri bir katman; alfa: camdan uzaklik / 3.2 m

// 3B kurulmus dukkan ici: bakis isini derinlik resminde yurur. Oda 3.2 x 2.56 x 3.2 m; resim camin 8 m onunden, c kadar yandan cekili, cam duzlemi resmin kendisi. Donen: resimdeki yer (0..1)
// ayni atolye yan yana iki kapida gorunebilir: yagli boya, lift ve araba rengi (doygun mavi ya da kirmizi) kapidan kapiya degisir, insanlar ve kutular ayni kalir
vec3 atolye_boya(vec3 c, float h) {
	float m = smoothstep(1.30, 1.65, c.b / (c.g + .004)) * smoothstep(1.9, 2.6, c.b / (c.r + .004)), k = smoothstep(4.0, 6.0, c.r / (max(c.g, c.b) + .003)); float o = dot(c, vec3(.30, .45, .25));
	vec3 y = h < .28 ? c : (h < .50 ? vec3(c.b, c.g * .62, c.r) : (h < .74 ? vec3(o * 1.25, o * 1.27, o * 1.30) : vec3(c.r * .9, c.b * .72, c.g * .9))), z = h < .40 ? c : (h < .70 ? vec3(c.b * 1.2, c.g * 1.6 + c.r * .12, c.r * .75) : vec3(o * 2.3, o * 2.35, o * 2.4));
	return mix(mix(c, y, m), z, k);
}
vec2 oda_yer(vec2 u) { return clamp(vec2(u.x / 3.2 + .5, .5 - u.y / 2.56), vec2(.004), vec2(.996)); }
vec2 oda_iz(vec2 a, vec2 b, float c, float t) { vec2 u = a + b * t; float k = 8.0 / (8.0 + t); return oda_yer(vec2(c + (u.x - c) * k, u.y * k)); }
float oda_der(vec2 a, vec2 b, float c, float hc, float t) { return t - textureLod(ic_resim, vec3(oda_iz(a, b, c, t), hc), 0.0).a * 3.2; }
vec3 dukkan_ici(vec2 a, vec2 b, float c, float hc, float adim) { // z: 0 gorunen yuz, .7 esyanin gorunmeyen yani (kenar rengiyle), 1 o acidan gorunmeyen yer, 2 resmin cercevesinin disi
	vec2 sb = vec2(b.x < 0.0 ? -1.0 : 1.0, b.y < 0.0 ? -1.0 : 1.0), tb = (vec2(1.6, 1.28) - a * sb) / max(abs(b), vec2(1e-4));
	float T = clamp(min(tb.x, tb.y), .01, 3.2), ad = clamp(ceil(length((oda_iz(a, b, c, T) - oda_yer(a)) * vec2(3.2, 2.56)) / adim), 3.0, 36.0), s = T / ad, f0 = -.01, f = 0.0, son = 0.0, t = 0.0; vec2 yn = vec2(-1.0);
	for (float i = 1.0; i <= ad; i++) {
		t = s * i; if (abs(c + (a.x + b.x * t - c) * 8.0 / (8.0 + t)) > 1.6) return vec3(oda_iz(a, b, c, son), 2.0);
		f = oda_der(a, b, c, hc, t);
		if (f <= .02) son = t;
		else if (f0 <= .02) { // bir yuzun arkasina gecti: gectigi yeri ince bul
			float t0 = t - s, t1 = t, f1 = f; for (int q = 0; q < 4; q++) { float tm = (t0 + t1) * .5, fm = oda_der(a, b, c, hc, tm); if (fm > .02) { t1 = tm; f1 = fm; } else t0 = tm; }
			if (f1 < .30) { // esya ile arkasi arasindaki tek noktalik sahte perde yuz sayilmaz: camda benek birakir
				vec2 u1 = oda_iz(a, b, c, t1); vec4 g = textureGather(ic_resim, vec3(u1, hc), 3); float on = min(min(g.x, g.y), min(g.z, g.w)) * 3.2, ar = max(max(g.x, g.y), max(g.z, g.w)) * 3.2;
				if (f1 < .06 && ar - on < .24) return vec3(u1, 0.0);
				if (yn.x < 0.0 && t1 - on < .34) yn = oda_iz(a, b, c, t1 + .012);
			}
			son = t0;
		}
		f0 = f;
	}
	if (f <= .12) return vec3(oda_iz(a, b, c, T), 0.0);
	return yn.x >= 0.0 ? vec3(yn, .7) : vec3(oda_iz(a, b, c, son), 1.0);
}
float oda_goz(int k) { return -8.0 * (k == 0 ? -1.55 : (k == 1 ? -.60 : (k == 2 ? 0.0 : (k == 3 ? .60 : 1.55)))); }

// a: camin ortasina gore yer (m, oda 3.2 x 2.56), dr: 1 m derinlikte kayma, bc: bakisin yana egimi, h0: dukkan turunun ilk katmani, gx gy: resim turevleri
vec3 dukkan_cam(vec2 a, vec2 dr, float bc, int h0, float px, vec2 gx, vec2 gy) {
	int k = bc < -1.0 ? 0 : (bc < -.28 ? 1 : (bc < .28 ? 2 : (bc < 1.0 ? 3 : 4))), h = h0 + k; // bakis acisina en yakin resim
	float c = oda_goz(k), yk = 1.0 - smoothstep(.022, .055, px), adm = max(.030, px * 3.0), hc = float(h); vec2 kk = oda_yer(a); bool gizli = false;
	if (yk > 0.0) {
		vec3 y1 = dukkan_ici(a, mix(vec2(a.x - c, a.y) / 8.0, dr, yk), c, hc, adm); kk = y1.xy;
		if (y1.z > .5) { // arkada kalan yeri komsu acidan al
			gizli = y1.z > .8; int k2 = clamp(bc > -c / 8.0 ? k + 1 : k - 1, 0, 4);
			if (k2 != k) { float c2 = oda_goz(k2); int h2 = h - k + k2; float hc2 = float(h2); vec3 y2 = dukkan_ici(a, mix(vec2(a.x - c2, a.y) / 8.0, dr, yk), c2, hc2, adm); if (y2.z < .5 || (gizli && y2.z < y1.z - .1)) { kk = y2.xy; hc = hc2; gizli = y2.z > .8; } }
		}
	}
	return gizli ? textureLod(ic_resim, vec3(clamp(kk, vec2(.03), vec2(.97)), hc), 3.6).rgb * .80 : textureGrad(ic_resim, vec3(kk, hc), gx, gy).rgb;
}
