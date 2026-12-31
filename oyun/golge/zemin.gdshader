shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, world_vertex_coords;
#include "ortak.gdshaderinc"
#include "yol.gdshaderinc"

uniform sampler2DArray harita : filter_linear_mipmap_anisotropic, repeat_disable; // R yol, G doseme (0-.16 asfaltin yasi, 41-44/255 otopark asfalti, .4 toprak, 1 tas), B yesil, A bina (mesafeler +-8 m)
uniform sampler2DArray harita2 : filter_linear_mipmap_anisotropic, repeat_disable; // R kenar tasina uzaklik (kcoz; 5_zemin.py kodK), G yuksekligi (0-20 cm), B yolun yonu (0-pi), A yari en ve kavsaktan uzaklik
uniform sampler2DArray uzak_harita : filter_linear_mipmap, repeat_disable; // B yerlesim yogunlugu
uniform sampler2D parke : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // 2 m
uniform sampler2D parke_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D karo : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // 1.6 m
uniform sampler2D karo_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kilit : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // 1.8 m
uniform sampler2D kilit_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bazalt : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // 2.4 m
uniform sampler2D bazalt_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arnavut : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // 2 m
uniform sampler2D arnavut_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cimen : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cimen_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D toprak : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D toprak_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 avlu_yer; // koyu karo doseli avlu: orta x, z ve eksen yonu
uniform vec2 avlu_yari; // yari boylari

varying vec3 wp;
varying vec3 wn;
varying float kgol; // kenar tasinin yola dusen golgesi: yalniz gunesi keser

void vertex() { wp = VERTEX; wn = NORMAL; }

float kcoz(float e) { float s = e * 2.0 - 1.0, a = abs(s); return sign(s) * (a * 2.6666667 + max(a - .75, 0.0) * 21.333333); } float bor(vec2 P, vec2 dx, vec2 dy) { vec2 k = (P - SEHIR) / 240.0; return kcoz(textureGrad(harita2, vec3((fract(k) * 480.0 + 16.0) / 512.0, kare_no(k)), dx, dy).r); }

void light() {
	float n = max(dot(NORMAL, LIGHT), 0.0);
	vec3 e = LIGHT_COLOR * n * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? kgol : 1.0); DIFFUSE_LIGHT += e / PI;
	vec3 h = normalize(VIEW + LIGHT); float nh = clamp(dot(NORMAL, h), 0.0, 1.0), nv = max(dot(NORMAL, VIEW), .01), a = max(ROUGHNESS * ROUGHNESS, .004), d = nh * nh * (a * a - 1.0) + 1.0;
	SPECULAR_LIGHT += e * min(a * a / (PI * d * d), 60.0) * (.5 / max(mix(2.0 * n * nv, n + nv, a), .001)) * (.04 + .96 * pow(1.0 - clamp(dot(LIGHT, h), 0.0, 1.0), 5.0)) * SPECULAR_AMOUNT;
}

void fragment() {
	vec2 P0 = wp.xz, dx = dFdx(P0), dy = dFdy(P0), mx = dx / 256.0, my = dy / 256.0; float px = max(length(dx), length(dy));
	vec3 N0 = normalize(wn), V = normalize(CAMERA_POSITION_WORLD - wp); float nv = max(dot(V, N0), .015);
	// --- kaldirim yoldan yuksektir: bakis isini kenar tasina kadar izlenir
	vec2 kq = (P0 - SEHIR) / 240.0; vec4 h2 = textureGrad(harita2, vec3((fract(kq) * 480.0 + 16.0) / 512.0, kare_no(kq)), mx, my);
	float Da = kcoz(h2.r), KH = h2.g * .2 * smoothstep(.16, .05, px), yuz = 0.0, by = 0.0; vec2 P = P0; // yuz: 1 kenar tasinin yola bakan yuzu
	if (KH > .004 && Da < 7.6) {
		vec2 g = V.xz * (KH / nv); float gl = length(g); if (gl > 6.0) { g *= 6.0 / gl; gl = 6.0; }
		if (Da > -gl - .5) {
			float d0 = bor(P0 + g, mx, my);
			if (d0 >= 0.0) { P = P0 + g; Da = d0; by = KH; }
			else if (Da > 0.0) { float a = d0 / (d0 - Da), d1 = bor(P0 + g * (1.0 - a), mx, my); a = d1 < 0.0 ? mix(a, 1.0, d1 / (d1 - Da)) : a * d0 / (d0 - d1); P = P0 + g * (1.0 - a); Da = 0.0; by = KH * (1.0 - a); yuz = 1.0; }
		}
	}
	if (by > 0.0) LIGHT_VERTEX = VERTEX + (VIEW_MATRIX * vec4(V, 0.0)).xyz * (by / nv);
	kq = (P - SEHIR) / 240.0; vec2 kf = fract(kq) * 480.0 + 16.0; float kn = kare_no(kq);
	vec4 h = (textureGrad(harita, vec3(kf / 512.0, kn), mx, my) - .5) * 16.0; vec4 yb = texelFetch(harita2, ivec3(ivec2(kf), int(kn)), 0);
	h.r = mix(h.r, Da, smoothstep(.12, .05, abs(h.r - Da)) * step(abs(Da), 1.9)); /* asfaltin kenari ince basamakli kenar tasi cizgisine oturur */ float ya = yb.b * PI * 255.0 / 256.0, hk = floor(yb.a * 255.0 + .5), H = floor(hk / 8.0) / 3.2, iz = mod(hk, 8.0) / 7.0; vec2 yt = vec2(cos(ya), sin(ya)), ys = vec2(-yt.y, yt.x);
	vec2 uq = (P - SEHIR) / 12000.0, uk = min(floor(uq), 1.0); float kent = smoothstep(.05, .45, textureLod(uzak_harita, vec3(uq - uk, uk.x + uk.y * 2.0), 0.0).b); // 0 kir, 1 mahalle
	vec4 ga = texture(gurultu, P / 41.0), gc = texture(gurultu, P / 7.3); float g1 = ga.g, g2 = texture(gurultu, P / 173.0).r, g3 = gc.g, g4 = texture(gurultu, P / 19.0 + .37).r;
	// doseme kodu: komsu dort karenin turu ayri ayri bulunup karistirilir (kodun kendisi karistirilirsa asfalttan tasa gecerken aradaki degerler toprak ve carsi tasi cikar)
	vec2 k4 = floor(kf - .5), kw = kf - .5 - k4; vec4 dg = textureGather(harita, vec3((k4 + 1.0) / 512.0, kn), 1), w4 = vec4((1.0 - kw.x) * kw.y, kw.x * kw.y, kw.x * (1.0 - kw.y), (1.0 - kw.x) * (1.0 - kw.y));
	vec4 ts4 = smoothstep(vec4(.55), vec4(.85), dg), ty4 = smoothstep(vec4(.34), vec4(.385), dg) * (1.0 - smoothstep(vec4(.42), vec4(.47), dg)), wa = w4 * (1.0 - ts4) * (1.0 - ty4);
	// apartman bahceleri (parsel.mjs): 50-56 kilitli parke, 57-63 beton, 64-70 karo, 71-77 toprak bahce, 78-84 bos arsa; her turun 7 tonu var
	vec4 kd4 = floor(dg * 255.0 + .5), bh4 = step(vec4(49.5), kd4) * step(kd4, vec4(77.5)), ar4 = step(vec4(77.5), kd4) * step(kd4, vec4(84.5)), do4 = step(vec4(84.5), kd4) * step(kd4, vec4(85.5)); float bhp = dot(w4, bh4), ars = dot(w4, ar4), don = smoothstep(.42, .58, dot(w4, do4)); wa *= 1.0 - bh4 - ar4 - do4; // 85: dukkanin onu, kaldirimin tasi duvara kadar surer
	float ts = mix(dot(w4, ts4), smoothstep(.55, .85, clamp(h.g / 16.0 + .5, 0.0, 1.0)), smoothstep(.30, .60, px)), ty = dot(w4, ty4), yas = clamp(dot(wa, mix(dg * 6.375, (dg * 255.0 - 41.0) * .16 + .42, step(vec4(40.5 / 255.0), dg))) / max(dot(wa, vec4(1.0)), .0001), 0.0, 1.0); // 41-44: otopark
	float aa = max(px, .02), uzk = smoothstep(.035, .30, px) * .92;
	float yol = clamp(.5 - h.r / aa, 0.0, 1.0) * (1.0 - yuz), kalan = 1.0 - yol;
	// kenar tasi: ustu 14 cm, yolun iki yaninda surekli; tas sokaklarda daha ince ve koyu
	float kv = smoothstep(.015, .05, h2.g * .2), bordur = max(yuz, kalan * clamp(.5 - (Da - .145) / aa, 0.0, 1.0) * step(-.03, Da)) * kv; kalan = max(0.0, 1.0 - yol - bordur);
	float yesil = kalan * mix(smoothstep(mix(.35, .07, kent), mix(-.35, -.07, kent), h.b + (g3 - .5) * mix(1.0, .16, kent)), clamp(.5 - h.b / aa, 0.0, 1.0), bhp); kalan -= yesil; // bahcenin cimi duz kenarli, cevresinde ince beton bordur
	// bahcenin on kenari kaldirimin ic cizgisidir (parsel.mjs ile ayni genislik): kod haritasi 94 cm'lik karelerle gelir, cizgi yola uzakliktan duz kesilir ve arasina gomme bordur girer
	float kgn = H > 2.9 ? 3.2 : (H > 2.2 ? 2.6 : 1.9), bhs = smoothstep(.28, .72, bhp), bhk = bhs * mix(1.0, clamp(.5 + (h.r - kgn) / aa, 0.0, 1.0), kv);
	float cimb = kalan * max(bhk * clamp(.5 - (h.b - .10) / aa, 0.0, 1.0), kv * bhs * cizgi(h.r - kgn + .04, .04, px)) * smoothstep(.20, .06, px), bah = (kalan - cimb) * bhk; kalan -= cimb + bah;
	float mey = dot(w4, smoothstep(vec4(.47), vec4(.50), dg) * smoothstep(vec4(.55), vec4(.52), dg)); // buyuk yapilarin tas doseli meydani (kod 130)
	float kald = kalan * max(max(don, kv * smoothstep(.02, .15, bhp) * step(h.r, kgn + .06)), smoothstep(3.1, 2.95, h.r + (g1 - .5) * .5) * (1.0 - ty) * max(mey, smoothstep(.10, .35, kent + (g4 - .5) * .15))); kalan -= kald;
	float egim = smoothstep(.016, .055, 1.0 - N0.y);
	float avlu = kalan * smoothstep(.27, .42, g2 * .5 + g1 * .5 + ts * .3 - (1.0 - kent) * .75) * (1.0 - egim) * (1.0 - ars), top = kalan - avlu;
	float ot = top * smoothstep(.34, .60, g1 * .45 + g4 * .30 + g3 * .25 + egim * .10 - (1.0 - kent) * .17); top -= ot;

	Yuz y = Yuz(vec3(0.0), vec3(0.0), 0.0); float lk = .84 + g1 * .20 + (g3 - .5) * .14; // lekeli, basilmis zemin
	float crs = dot(w4, smoothstep(vec4(.70), vec4(.735), dg) * smoothstep(vec4(.865), vec4(.825), dg)), gzl = dot(w4, smoothstep(vec4(.70), vec4(.735), dg) * smoothstep(vec4(.785), vec4(.760), dg)); // carsi taslari (204) ve Gaziler Caddesi levhalari (190)
	asfalt_ciz(P, dx, dy, px, -h.r, H, yt, yas, iz, yol * (1.0 - ts) * (1.0 - ty) * (1.0 - crs), y);
	// tas doseli sokaklar: eski sehirde bazalt karo ve arnavut kaldirimi, otesinde kilitli parke
	vec2 mh = floor(P / 390.0 + (textureLod(gurultu, P / 900.0, 5.0).rg - .5) * .9); float mt = h21(mh + 5.0), eski = smoothstep(1050.0, 700.0, length(P - vec2(20.0, 180.0)));
	vec2 av = vec2(dot(P - avlu_yer.xy, avlu_yer.zw), dot(P - avlu_yer.xy, vec2(-avlu_yer.w, avlu_yer.z))), ay = abs(av) - avlu_yari; float gm = smoothstep(.02, -.02 - px, max(ay.x, ay.y));
	float dt = yol * ts * (1.0 - ty) * (1.0 - crs), k0 = kald * (1.0 - gm); dt *= 1.0 - gm; float dar = smoothstep(2.05, 1.95, H) * eski; // dar ara sokak
	float oluk = 1.0 - .30 * smoothstep(.16 + px, .02, abs(h.r)) * (1.0 - kv);
	ekle(arnavut, arnavut_n, P, dx, dy, yt, 2.0, 0.0, dt * dar, vec3(1.42, 1.35, 1.24) * lk * oluk, uzk, 1.0, y);
	float uzb = max(uzk, .34); // tas tas renk farki abartili olmasin
	// Bakircilar Carsisi: koyu tas levhalar, aralarinda cerceveli arnavut kaldirimi gobekler
	if (crs > .004) {
		vec2 cp = vec2(dot(P, vec2(.944, .330)), dot(P, vec2(-.330, .944))), cb = vec2(2.9, 2.4), cq = abs(fract(cp / cb) - .5) * cb - vec2(.66, .56); float cg = max(cq.x, cq.y), cb1 = crs - gzl, yma = cb1 * smoothstep(px * .7 + .01, -px * .7 - .01, cg), dz2 = smoothstep(.05 + px, .02, abs(cg - .03)) * smoothstep(.12, .03, px);
		if (gzl > .004) { float ol = smoothstep(.075 + px, .045, abs(h.r + 2.75)) * step(3.0, H) * smoothstep(.10, .03, px); ekle(bazalt, bazalt_n, P, dx, dy, yt, 2.4, .1, gzl, vec3(.70, .705, .72) * lk * (1.0 - .55 * ol), max(uzb, .52), .9, y); } // koyu gri buyuk levha, boydan boya ince yagmur olugu
		ekle(bazalt, bazalt_n, P, dx, dy, vec2(.944, .330), 2.4, .2, cb1 - yma, vec3(.80, .79, .775) * lk * (1.0 - .42 * dz2), uzb, 1.2, y); ekle(arnavut, arnavut_n, P, dx, dy, vec2(.330, -.944), 2.0, .1, yma, vec3(.60, .585, .56) * lk, uzk, 1.0, y);
	}
	ekle(bazalt, bazalt_n, P, dx, dy, ys, 2.4, 0.0, dt * eski * (1.0 - dar), vec3(1.72, 1.63, 1.50) * lk * oluk, uzb, 1.25, y);
	ekle(kilit, kilit_n, P, dx, dy, yt, 1.8, 0.0, dt * (1.0 - eski), vec3(1.18, 1.15, 1.10) * lk * oluk, uzk, 1.0, y);
	ekle(bazalt, bazalt_n, P, dx, dy, avlu_yer.zw, 2.4, .1, (yol * ts + kald) * gm, vec3(.92) * lk, uzk, 1.0, y); // Kurtulus Camii avlusu
	// kaldirim: her mahallenin kendi tasi
	float es = max(eski, step(.86, mt)) * (1.0 - mey), kt = kald > .004 ? 1.0 - max(es, mey) : 0.0, t1 = step(mt, .40), t2 = step(mt, .66) * (1.0 - t1), t3 = 1.0 - t1 - t2, duvar = smoothstep(.0, .55, h.a + g3 * .3);
	vec3 kl = vec3(lk * mix(.80, 1.0, duvar) * 1.30);
	ekle(bazalt, bazalt_n, P, dx, dy, yt, 2.4, .0, k0 * es, kl * vec3(1.22, 1.18, 1.12), max(uzk, .46), 1.4, y);
	if (mey > .004) { // meydan: acik renk tas levha, aralarinda koyu tas seritler
		float gen = step(.51, max(max(dg.x * step(dg.x, .56), dg.y * step(dg.y, .56)), max(dg.z * step(dg.z, .56), dg.w * step(dg.w, .56)))), ad = mix(7.5, 24.0, gen), yr = mix(.2, 1.7, gen);
		vec2 mq = abs(fract(vec2(dot(P, yt), dot(P, ys)) / ad) - .5) * ad; float srt = smoothstep(yr + aa, yr - aa, min(mq.x, mq.y));
		ekle(bazalt, bazalt_n, P, dx, dy, yt, 2.4, .0, k0 * mey, kl * mix(vec3(1.62, 1.57, 1.46), vec3(.70, .71, .74), srt * mix(.6, 1.0, gen)), max(uzk, .70), 1.2, y);
	}
	ekle(parke, parke_n, P, dx, dy, ys, 2.0, 0.0, k0 * kt * t1, kl * vec3(1.02, 1.0, .98), uzk, 1.0, y);
	ekle(karo, karo_n, P, dx, dy, yt, 1.6, 0.0, k0 * kt * t2, kl, uzk, 1.0, y);
	ekle(kilit, kilit_n, P, dx, dy, yt, 1.8, 0.0, k0 * kt * t3, kl * vec3(1.02, 1.0, .97), uzk, 1.0, y);
	float hs = kald * kv * smoothstep(3.9, 4.0, H) * cizgi(Da - 1.25, .15, px); // sari hissedilir serit (ana caddeler)
	if (hs > .01) { float f = abs(fract((Da - 1.10) / .075) - .5), yv = smoothstep(.05, .008, px); y.c = mix(y.c, vec3(.56, .37, .055) * (.72 + .5 * g3) * (1.0 - .35 * smoothstep(.30, .42, f) * yv), hs * .92); }
	// kenar tasi: 1 m'lik beton parcalar; ana caddelerde sari-siyah boya
	if (bordur > .004) {
		float u = dot(P, yt), ek = cizgi(abs(fract(u) - .5) - .5, .006, px) * smoothstep(.05, .01, px), by2 = step(3.6, H) * step(.45, h21(floor(vec2(ya * 9.0, H * 3.0)))) * (1.0 - eski);
		vec3 bk = mix(vec3(1.02, 1.0, .97), vec3(.62, .62, .63), eski * step(.5, mt)) * (.80 + .30 * g3) * (1.0 - .55 * ek);
		if (by2 > 0.0) { float sr = clamp((abs(fract(u * .5) - .5) - .25) * 2.0 / max(px, .005) + .5, 0.0, 1.0), asn = smoothstep(.40, .62, gc.r * .6 + g4 * .5); bk = mix(mix(vec3(1.55, .98, .10), vec3(.10), sr) * (.75 + .35 * g3), bk, asn * .75); }
		vec2 kp = vec2(u, yuz > .5 ? by * 1.0 : Da); ekle(beton, beton_n, kp, vec2(dot(dx, yt), px * .5), vec2(dot(dy, yt), px * .5), vec2(1.0, 0.0), 1.5, h21(floor(vec2(u, 1.0))), bordur, bk * mix(1.0, .62 + .38 * clamp(by / .1, 0.0, 1.0), yuz), uzk, .5, y);
	}
	// bahce ve bos arsa
	ekle(cimen, cimen_n, P, dx, dy, vec2(1.0, 0.0), 2.0, 0.0, yesil, mix(vec3(.58, .61, .86), vec3(.91, .77, 1.01), g1) * (.82 + g4 * .36), uzk, 1.0, y);
	float ab = smoothstep(.50, .54, texture(gurultu, P / 57.0 + .2).r); // avlu: yer yer beton, yer yer karo
	vec2 de = abs(fract(vec2(dot(P, yt), dot(P, ys)) / 3.2) - .5) * 3.2; float dz = smoothstep(1.6 - .02 - px, 1.6 - .006, max(de.x, de.y)) * smoothstep(.12, .03, px);
	if (bah > .004) {
		vec4 wb = w4 * bh4 / max(bhp, .001); float tn = dot(wb, fract((kd4 - 49.9) / 7.0)), b1 = dot(wb, step(kd4, vec4(56.5))), b2 = dot(wb, step(vec4(56.5), kd4) * step(kd4, vec4(63.5))), b3 = dot(wb, step(vec4(63.5), kd4) * step(kd4, vec4(70.5))), b4 = max(0.0, 1.0 - b1 - b2 - b3);
		float kr = lk * mix(.72, 1.0, smoothstep(-.05, .85, h.a + g3 * .35)) * (.90 + g4 * .20), otl = smoothstep(.40, .58, g1 * .40 + g4 * .35 + g3 * .25);
		ekle(kilit, kilit_n, P, dx, dy, ys, 1.8, .15, bah * b1, mix(mix(vec3(1.34, 1.33, 1.32), vec3(1.02, 1.03, 1.06), smoothstep(.1, .45, tn)), vec3(1.52, 1.08, .88), smoothstep(.55, .75, tn)) * kr, uzk, 1.0, y);
		ekle(beton, beton_n, P, dx, dy, yt, 3.0, .3, bah * b2, vec3(.86, .84, .80) * mix(.80, 1.12, tn) * (.70 + g3 * .22 + g4 * .30) * (1.0 - .42 * dz), uzk, 1.0, y);
		ekle(karo, karo_n, P, dx, dy, yt, 1.6, .2, bah * b3, mix(vec3(1.22, 1.16, 1.06), vec3(1.12, .92, .80), smoothstep(.45, .75, tn)) * kr, uzk, 1.0, y);
		ekle(toprak, toprak_n, P, dx, dy, vec2(1.0, 0.0), 3.4, .2, bah * b4 * (1.0 - otl), vec3(.74, .72, .78) * (.74 + g3 * .28 + g4 * .28), uzk, 1.0, y); ekle(cimen, cimen_n, P, dx, dy, vec2(.8, .6), 2.2, .3, bah * b4 * otl, mix(vec3(.80, .66, 1.0), vec3(1.20, .82, 1.8), g3) * (.80 + g4 * .36), uzk, 1.0, y);
	}
	ekle(beton, beton_n, P, dx, dy, yt, 1.5, .4, cimb, vec3(1.12, 1.10, 1.06) * (.80 + .30 * g3), uzk, .5, y);
	ekle(beton, beton_n, P, dx, dy, yt, 3.0, .3, avlu * (1.0 - ab), vec3(.80, .78, .74) * (.72 + g3 * .22 + g4 * .30) * (1.0 - .40 * dz), uzk, 1.0, y);
	ekle(karo, karo_n, P, dx, dy, yt, 1.6, .2, avlu * ab, vec3(.98, .95, .90) * lk, uzk, 1.0, y);
	vec4 kt2 = kir_topragi(P, texture(gurultu, P / 90.0).g, texture(gurultu, P / 700.0).r, texture(gurultu, P / 2600.0).r); // kirda tarla rengi
	vec3 tarla = kt2.rgb / max(textureLod(toprak, P, 10.0).rgb, vec3(.03)) * (.80 + g3 * .22 + g4 * .20), yolt = mix(vec3(.96, .84, .76), vec3(1.18, 1.12, 1.12), g1) * (.86 + g3 * .28);
	yolt *= mix(.72, 1.0, smoothstep(.0, .30, abs(h.r + .62))); // teker izi
	ekle(toprak, toprak_n, P, dx, dy, vec2(1.0, 0.0), 4.0, 0.0, top, mix(tarla, vec3(.70, .80, 1.02) * (.74 + g3 * .28 + g4 * .28), kent), uzk, 1.0, y);
	ekle(toprak, toprak_n, P, dx, dy, yt, 3.0, 0.0, yol * ty, yolt, uzk, 1.0, y);
	ekle(cimen, cimen_n, P, dx, dy, vec2(.8, .6), 2.6, .4, ot, mix(vec3(1.10, .68, 1.9), vec3(1.78, .88, 3.9), smoothstep(.3, .7, g2 * .5 + g3 * .5)) * (.76 + g4 * .4), uzk, 1.0, y);

	kgol = 1.0; vec3 c = y.c; float r = y.r, dip = smoothstep(-.1, 1.9, h.a), pay = gokyuzu_payi(P, 0.0), hm; vec3 ci = yer_isigi(P, 0.0, pay, hm);
	// kenar tasinin dibi: su olugu, kir ve golgesi
	if (kv > .0 && Da < 0.0 && Da > -1.2 && yuz < .5) {
		float yk = smoothstep(.22, .03, px); c *= 1.0 - (.30 * smoothstep(-.09, -.0, Da) + .13 * smoothstep(-.42, -.06, Da + (g3 - .5) * .12)) * kv * yk;
		vec3 gy = gunes_yon; if (gy.y > .02) { vec2 gs = gy.xz / gy.y * KH; if (Da > -length(gs)) kgol = 1.0 - smoothstep(-.012, .02, bor(P0 + gs * .96, mx, my)); }
	}
	vec3 nw = N0 + y.n * smoothstep(.14, .0, px * .35);
	if (yuz > .5) { vec2 ge = vec2(bor(P + vec2(.4, 0.0), mx, my) - bor(P - vec2(.4, 0.0), mx, my), bor(P + vec2(0.0, .4), mx, my) - bor(P - vec2(0.0, .4), mx, my)); nw = normalize(vec3(-ge.x, .12 * length(ge) + smoothstep(.85, 1.0, by / max(KH, .001)) * length(ge), -ge.y) + 1e-5) + y.n * .3; }
	else if (bordur > .2 && Da < .03) nw += vec3(ys.x, 0.0, ys.y) * 0.0;
	nw = normalize(nw); float sp = .35, cu = clamp(smoothstep(-.9, -.05, Da) * step(Da, 0.0) * .5 + (1.0 - iz) * (1.0 - crs) * .1 + .25, 0.0, 1.0);
	float ka = hava.y > .01 ? max(yol * (1.0 - ty) * (1.0 - crs) * kar_acik(-h.r, H, iz, g1 * .6 + g3 * .4), max(kald, crs) * smoothstep(.40, .66, g1 * .45 + g3 * .55) * .8) : 0.0; // karin acildigi yer: teker izi, cignenen kaldirim ve carsi
	if (hava.x + hava.y > .01) islat(P, px, cu, ka, clamp(yesil + ot + top * .6 + bah * .15, 0.0, 1.0), ustu_acik(vec3(P.x, wp.y, P.y), (texture(gurultu, P / 4.3).rg - .5) * .8), c, r, nw, sp);
	ALBEDO = c;
	ROUGHNESS = clamp(r, .03, 1.0);
	SPECULAR = sp;
	AO = mix(mix(.20, 1.0, pay) * mix(.45, 1.0, dip), .03 + .95 * pay, hm);
	AO_LIGHT_AFFECT = .12;
	EMISSION = c * ci;
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
