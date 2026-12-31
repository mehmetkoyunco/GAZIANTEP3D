shader_type spatial;
render_mode world_vertex_coords;
#include "ortak.gdshaderinc"
#include "dukkan.gdshaderinc"
// Turu ya da kendisi bilinen yapilarin cephesi: hastane, universite, okul, kule, AVM, kamu binasi, fabrika, atolye, gecekondu...
// 131072 * k: o araliktaki isletme. k 1-20 dukkan camekani (dukkan.png turu k - 1), 21-28 acik kapidan gorunen atolye. Her tasarim veri/tasar.bin'de bir satir, 8 x RGBA (araclar/ozel.mjs). UV, UV2, CUSTOM1 cephe.gdshader ile ayni.
// CUSTOM0: x tasarim + 64 * (giris araligi + 1) + 16384 kor duvar + 32768 yan/arka cephe + 65536 (tasarim 64 ve sonrasi), y aralik + 64 * kat boyu (cm), z ustteki bos serit (m), w zemin kat boyu
uniform sampler2D tasar : filter_nearest, repeat_disable;
uniform sampler2D siva : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // 2.4 m
uniform sampler2D siva_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tugla : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // 2 m
uniform sampler2D tugla_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;

varying vec3 wp;
varying vec3 Nw;
varying vec3 Tw;
varying flat vec4 oz;
varying flat vec4 rk;
varying flat float duv_boy;
varying float yer; // duvar dibindeki zemin, tabana gore
varying flat vec4 tA; // tip, kat boyu, esik, ust
varying flat vec4 tB; // cam payi, kayit araligi, derinlik, malzeme
varying flat vec4 tC; // cam rengi, yansitma
varying flat vec4 tD; // ikinci renk, nereye: 1 kat bandi, 2 pencere altlari, 3 her n. aralik, 4 kenarlar, 5 zemin kat
varying flat vec4 tE; // vurgu rengi, n
varying flat vec4 tF; // levha eni, boyu, derz, puruz
varying flat vec4 tG; // dograma rengi, metallik
varying flat vec4 tK; // zemin kat turu, gece yanan pencere payi, ust bant boyu, ust bandin ikinci renge calmasi

void vertex() {
	wp = VERTEX; Nw = NORMAL; Tw = cross(vec3(0.0, 1.0, 0.0), NORMAL); oz = CUSTOM0; rk = CUSTOM1; int k = int(UV2.x); duv_boy = float(k >> 11) * .125; yer = float(k & 2047) / 128.0 - 8.0;
	int n = int(oz.x + .5); n = (n & 63) + ((n >> 16) & 1) * 64; tA = texelFetch(tasar, ivec2(0, n), 0); tB = texelFetch(tasar, ivec2(1, n), 0); tC = texelFetch(tasar, ivec2(2, n), 0); tD = texelFetch(tasar, ivec2(3, n), 0);
	tE = texelFetch(tasar, ivec2(4, n), 0); tF = texelFetch(tasar, ivec2(5, n), 0); tG = texelFetch(tasar, ivec2(6, n), 0); tK = texelFetch(tasar, ivec2(7, n), 0);
}

float kes(float d, float px) { return clamp(.5 - d / px, 0.0, 1.0); }
float kutu(vec2 q, vec2 h) { vec2 d = abs(q) - h; return max(d.x, d.y); }

// camdaki yansima: karsi binalarin ust hizasi ve gunesi (cephe.gdshader ile ayni)
vec4 yansi(vec3 R, vec3 N, vec3 T, vec2 p, float pay, float px) {
	float k = 1.0 - clamp(pay * .92, .12, .97), t = k / sqrt(1.0 - k * k), rz = max(dot(R, N), .10), W = 11.0;
	vec2 h = p + vec2(dot(R, T), R.y) / rz * W; float bl = floor(h.x / 13.0), hb = h21(vec2(bl, floor(wp.x * .02) + floor(wp.z * .02) * 7.0));
	float ust = p.y + W * t * (.80 + .45 * hb), m = smoothstep(.45, -.45, h.y - ust); if (m <= 0.0) return vec4(0.0);
	vec3 c = mix(vec3(.62, .55, .44), vec3(.56, .55, .53), hb); vec2 w = abs(fract(h / vec2(3.1, 3.0)) - .5); c = mix(c, vec3(.16, .17, .18), smoothstep(.36, .20, w.x) * smoothstep(.34, .17, w.y) * .55);
	c *= gunes_isik.rgb * (max(dot(gunes_yon, -N), 0.0) * .80 + .20) * smoothstep(-6.0, 5.0, h.y);
	return vec4(c, m * .92);
}

// camin arkasindaki oda. u: duvar boyunca yer, v: kat icinde yer, k: odanin kimligi, tur: 0 buro/derslik (tavanda lamba), 1 ev (perde), 2 los hol, 3 atolye
vec3 oda(vec2 p, vec2 dir, vec3 k, float fh, int tur, float yan, float yakin, float ince, out vec3 em) {
	float r1 = h31(k * vec3(1.0, 1.7, 2.3) + 3.0), r2 = h31(k.zxy * vec3(1.9, 1.0, 1.3) + 11.0), g = max(max(gece, hava.w * .30), yan > 1.5 ? .55 : 0.0); em = vec3(0.0); // yan > 1.5: gunduz de isigi yanan magaza
	vec3 c = tC.rgb * (.55 + .6 * smoothstep(0.0, fh, p.y));
	if (tur == 1) { // tul ve kalin perde
		vec2 q = p + dir * .11 * yakin; float ky = fract(k.x * .37 + r1), tul = r2 < .62 ? .82 : 0.0, fo = mix(0.0, sin(q.x * (30.0 + 16.0 * r1) + sin(q.y * 2.2 + r2 * 6.0) * .8), yakin); vec3 pr = r1 < .55 ? vec3(.74, .70, .62) : (r1 < .72 ? vec3(.40, .31, .22) : vec3(.30, .33, .37));
		vec3 od = mix(vec3(.055, .045, .035), vec3(.030, .031, .032), r2); od = mix(od, vec3(.70, .69, .655) * (.44 + .08 * fo), tul); if (r2 > .42 && r2 < .80) od = mix(od, pr * (.42 + .16 * fo), step(.55, fract(q.x * .31 + ky)));
		c = mix(c, od, tC.a > .95 ? .30 : .80); if (r1 * .55 + r2 * .45 < yan * g) em = (tul > .3 ? od * 1.9 : od * 12.0) * (r2 < .6 ? vec3(1.0, .66, .32) : vec3(1.0, .86, .66)) * g * (.55 + .6 * r1);
		return c;
	}
	float jl = tur == 0 && r1 < .40 ? smoothstep(-.02, .02, p.y - fh + .55 + r2 * 1.3) : 0.0; c = mix(c, vec3(.46, .46, .43) * (.80 + .20 * step(.5, fract(p.y * 22.0)) * ince), jl * .55); // jaluzi
	if (h31(k + 17.0) < yan * g * (tur == 2 ? 1.6 : 1.0)) { // isigi yanan oda: tavan, arka duvar, dolaplar
		float tav = dir.y > 0.0 ? (fh - .35 - p.y) / max(dir.y, .001) : (p.y - .05) / max(-dir.y, .001), de = min(max(tav, .05), tur == 2 ? 9.0 : 5.0); vec2 o = p + dir * de; vec3 od;
		if (de >= (tur == 2 ? 9.0 : 5.0)) { float ko = h21(vec2(floor(o.x / 1.9), k.y) + k.z * 31.0); od = mix(vec3(.50, .47, .41), vec3(.38, .42, .43), step(.6, r2)) * (.62 + .38 * smoothstep(.0, 2.4, o.y)); vec2 d2 = vec2(abs(fract(o.x / 1.9) - .5) * 1.9, o.y); if (ko > .5) od = mix(od, ko > .76 ? vec3(.13, .09, .06) : vec3(.12, .17, .22), step(d2.x, .66) * step(d2.y, ko > .76 ? 2.05 : 1.45) * step(ko > .76 ? -.1 : .85, d2.y)); }
		else if (dir.y > 0.0) od = vec3(.46, .45, .42) + vec3(3.2, 3.1, 2.8) * smoothstep(.17, .14, abs(fract(o.x / 2.4) - .5) * 2.4) * smoothstep(.62, .58, abs(fract(de / 1.8) - .5) * 1.8); else od = vec3(.15, .13, .11);
		em = od * (tur == 0 ? vec3(1.0, .95, .84) : vec3(1.0, .86, .64)) * g * mix(.36, .20, jl) * (.7 + .5 * r2);
	}
	return c;
}

// Acik semt pazarinin ici: arka arkaya tezgah siralari, tenteler, saticilar, kolonlar, sac tavan. p: duvar duzlemi (m), dir: 1 m derinlikte kayma
vec3 pazar_ici(vec2 p, vec2 dir, float fh, float th, float yakin, float px) {
	float zf = dir.y < -.001 ? p.y / -dir.y : 1e9, zc = dir.y > .001 ? (fh + 1.2 - p.y) / dir.y : 1e9, son = 26.0; vec3 c = vec3(.20, .21, .21);
	for (int i = 0; i < 6; i++) {
		float z = 1.6 + float(i) * 3.6; if (zf < z) { son = zf; vec2 o = p + dir * zf; c = vec3(.40, .39, .37) * (.86 + .14 * step(.03, abs(fract(o.x / 5.6) - .5) * 5.6)); break; }
		if (zc < z) { son = zc; vec2 o = p + dir * zc; c = vec3(.52, .54, .55) * (.70 + .30 * step(.16, abs(fract(zc / 1.8) - .5) * 1.8)) * (.86 + .14 * step(.10, abs(fract(o.x / 5.6) - .5) * 5.6)); break; }
		vec2 q = p + dir * z; float u = q.x / 2.7, s = floor(u), h = h21(vec2(s + float(i) * 17.0, th * 91.0 + 3.0)), h2 = fract(h * 7.31), h3 = fract(h * 17.7), f = (fract(u) - .5) * 2.7, ay = 1.0 - smoothstep(.013, .042, px * (1.0 + z * .07)); // ay: meyvenin tanesi secilecek kadar yakin
		if ((i & 1) == 1 && abs(fract(q.x / 5.6) - .5) * 5.6 < .17) { c = vec3(.60, .60, .58); son = z; break; }
		if (h < .10) continue;
		float te = q.y - 2.28 - .10 * abs(f); // tentenin sarkan etegi
		if (abs(f) < 1.30 && te > -.10 && te < .30 && h2 > .22) { c = h3 < .28 ? vec3(.70, .13, .10) : (h3 < .52 ? vec3(.78, .76, .70) : (h3 < .72 ? vec3(.10, .28, .56) : (h3 < .88 ? vec3(.80, .52, .10) : vec3(.12, .38, .20)))); if (h2 > .6) c = mix(c, vec3(.82, .80, .74), step(.5, fract(f / .42))); c *= .84 + .16 * smoothstep(-.10, .10, te); son = z; break; }
		if (length(vec2(abs(f) - .62, q.y - 2.06)) < .052) { c = vec3(2.9, 2.5, 1.8); son = 0.0; break; } // tezgahin ampulu
		if (abs(f) < 1.16 && q.y < 1.0) { vec2 kb = vec2(floor(f / .39), floor(q.y / .333)), k = vec2(fract(f / .39), fract(q.y / .333)); float m = h21(kb + s * 3.1 + float(i) * 7.0), m2 = fract(m * 13.7), m3 = fract(m * 5.3); son = z; // kasa kasa sebze meyve
			if (kb.y < .5) { c = (h2 < .5 ? vec3(.10, .17, .13) : vec3(.15, .12, .10)) * (.78 + .22 * sin(f * 31.0 + h * 9.0)); break; } // tezgah ortusu
			if (k.y < .36) { c = (m2 < .42 ? vec3(.44, .33, .20) : (m2 < .62 ? vec3(.07, .18, .42) : (m2 < .82 ? vec3(.08, .28, .15) : vec3(.42, .08, .07)))) * (.70 + .30 * mix(1.0, step(.30, fract(k.y * 5.6)), ay)); }
			else { c = m < .24 ? vec3(.14, .36, .09) : (m < .44 ? vec3(.68, .09, .05) : (m < .60 ? vec3(.86, .40, .05) : (m < .74 ? vec3(.82, .66, .14) : (m < .88 ? vec3(.34, .13, .28) : vec3(.56, .40, .24))))); vec2 g = vec2(k.x * (m < .24 ? 7.0 : 5.0), (k.y - .36) * (m < .24 ? 2.6 : 3.3)); g.x += .5 * mod(floor(g.y), 2.0); vec2 e = fract(g) - .5; float r = length(e);
				c *= mix(.74, r < .52 ? 1.12 - 1.5 * r * r + .55 * e.y : .30, ay) * (.90 + .20 * m3); c += vec3(.22) * smoothstep(.16, .05, length(e - vec2(-.12, .20))) * ay * step(.24, m);
				if (m2 > .58 && abs(k.x - .5) < .20 && abs(k.y - .80) < .15) c = vec3(.80, .77, .66) * (.62 + .38 * mix(.8, step(.09, abs(k.y - .80)) + step(.12, abs(k.x - .5)), ay)); } // fiyat kartonu
			c *= .74 + .26 * smoothstep(.0, .07, min(k.x, 1.0 - k.x)); break; }
		vec2 a = vec2(f - (h2 - .5) * 1.5, q.y - .10 * (h - .5)); if (h3 > .30 && abs(a.x) < .27 && a.y < 1.82) { // satici: bas, sac ya da basortusu, omuz, kol, onluk
			float ba = length((a - vec2(.0, 1.625)) / vec2(.080, .112)), sa = length((a - vec2(.0, 1.660)) / vec2(.100, .108)), ot = step(.70, h2), w = mix(.165, .232, smoothstep(.92, 1.38, a.y)) * sqrt(clamp((1.515 - a.y) / .11, 0.0, 1.0)); vec3 ten = h < .5 ? vec3(.62, .42, .30) : vec3(.50, .33, .23), gy = h < .30 ? vec3(.13, .16, .25) : (h < .50 ? vec3(.42, .40, .36) : (h < .72 ? vec3(.36, .11, .11) : (h < .86 ? vec3(.16, .28, .20) : vec3(.10, .10, .11)))); bool dolu = true;
			if (ba < 1.0 && !(ot < .5 && a.y > 1.672) && !(ot > .5 && length((a - vec2(.0, 1.615)) / vec2(.058, .078)) > 1.0)) c = ten * (1.05 - .35 * abs(a.x) / .08) * (1.0 - .35 * ay * smoothstep(.016, .006, abs(a.y - 1.640)) * step(.018, abs(a.x)) * step(abs(a.x), .048));
			else if (sa < 1.0 && (ot > .5 || a.y > 1.655)) c = ot > .5 ? mix(vec3(.46, .20, .26), vec3(.24, .30, .44), step(.85, h2)) : (h3 > .72 ? vec3(.30, .29, .28) : vec3(.06, .05, .045));
			else if (abs(a.x) < .046 && a.y > 1.47 && a.y < 1.56) c = ot > .5 ? vec3(.40, .22, .26) : ten * .72;
			else if (abs(a.x) < w) { c = gy; if (abs(a.x) < .118 && a.y < 1.36 && h3 > .5) c = h2 < .5 ? vec3(.60, .59, .55) : vec3(.12, .30, .20); c *= 1.08 - .42 * abs(a.x) / max(w, .01); c *= 1.0 - .34 * smoothstep(.016, .004, abs(abs(a.x) - w * .66)) * step(a.y, 1.40); }
			else dolu = false;
			if (dolu) { son = z + .6; break; } }
	}
	return c * mix(.66, .19, smoothstep(0.0, 21.0, son));
}

void light() {
	float n = max(dot(NORMAL, LIGHT), 0.0);
	vec3 e = LIGHT_COLOR * n * ATTENUATION; DIFFUSE_LIGHT += e / PI;
	vec3 h = normalize(VIEW + LIGHT); float nh = clamp(dot(NORMAL, h), 0.0, 1.0), nv = max(dot(NORMAL, VIEW), .01), a = ROUGHNESS * ROUGHNESS, d = nh * nh * (a * a - 1.0) + 1.0;
	SPECULAR_LIGHT += e * (a * a / (PI * d * d)) * (.5 / max(mix(2.0 * n * nv, n + nv, a), .001)) * (.04 + .96 * pow(1.0 - clamp(dot(LIGHT, h), 0.0, 1.0), 5.0)) * SPECULAR_AMOUNT;
}

void fragment() {
	int kod = int(oz.x + .5), isl = (kod >> 17) & 31, gir = ((kod >> 6) & 255) - 1, tip = int(tA.x + .5), mal = int(tB.w + .5), iki = int(tD.a + .5), zt = int(tK.x + .5); bool kor = (kod & 16384) != 0, arka = (kod & 32768) != 0;
	float kbc = floor(oz.y / 64.0), th = rk.a, bay = oz.y - kbc * 64.0, zemH = oz.w, L = duv_boy, H = UV2.y, py = max(UV.y - yer, 0.0), t1 = h11(th * 977.0 + 1.3), t2 = h11(th * 613.0 + 7.1);
	vec2 p = UV; vec3 N = normalize(Nw), T = normalize(Tw), Vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec2 dir = -vec2(dot(Vw, T), Vw.y) / max(dot(Vw, N), .12), so = vec2(dot(gunes_yon, T), gunes_yon.y) / max(dot(gunes_yon, N), .06);
	vec2 dpx = dFdx(p), dpy = dFdy(p); float px = max(max(abs(dpx.x) + abs(dpy.x), abs(dpx.y) + abs(dpy.y)), .002), yakin = 1.0 - smoothstep(.06, .22, px), ince = 1.0 - smoothstep(.012, .05, px);
	dpx.y = -dpx.y; dpy.y = -dpy.y;
	float cati = H - oz.z, kb = kbc > 0.0 ? kbc * .01 : tA.y, fl, fv, fh; if (p.y < 0.0) { float q = p.y / kb; fl = floor(q); fv = fract(q) * kb; fh = kb; } else if (p.y < zemH) { fl = 0.0; fv = p.y; fh = zemH; } else { float q = (p.y - zemH) / kb; fl = 1.0 + floor(q); fv = fract(q) * kb; fh = kb; }
	float bi = floor(p.x / bay), fu = p.x - (bi + .5) * bay; bool ust = p.y > cati, alt = p.y < 0.0 && (tip == 5 || tip == 7 || tip == 9 || tip == 3 || fl * kb < yer + .35), zem = p.y >= 0.0 && fl < .5; int b0 = int(bi);

	// ---------------- duvarin malzemesi
	vec3 duv = pow(rk.rgb, vec3(2.2)), ikr = tD.rgb, alb, nt = vec3(0.0, 0.0, 1.0), em = vec3(0.0); float rg = tF.w, sp = .3, metal = 0.0, ao = 1.0, gol = 1.0; vec4 rad = vec4(0.0);
	vec4 ga = texture(gurultu, vec2(p.x * .31 + th * 3.0, p.y * .022)), gb = texture(gurultu, vec2(p.x + th * 53.0, p.y) / 6.3); float gd = texture(gurultu, wp.xz * .013 + p.y * .021).r;
	bool bant2 = false; int pr0 = int(tE.a + .5), per = max(pr0 % 8, 1); bool dolkor = pr0 > 7 && pr0 < 16;
	if (iki == 3 && !zem && (b0 + 100) % per == 0) bant2 = true; if (iki == 4 && min(p.x, L - p.x) < bay * .5) bant2 = true; if (iki == 5 && zem) bant2 = true;
	if (iki == 1 && !zem && (fv < tA.z || fv > tA.w) && !ust) bant2 = true;
	if (bant2) duv = ikr; if (ust) duv = mix(duv, ikr, tK.w);
	vec2 z = tF.xy, c = vec2(p.x, p.y - zemH) / z; if (mal == 1) c.x += .5 * mod(floor(c.y), 2.0) * step(.5, t1); vec2 ek = (.5 - abs(fract(c) - .5)) * z; float dz = smoothstep(tF.z + px * .6, tF.z * .35, min(ek.x, ek.y)) * (1.0 - smoothstep(.05, .22, px)), lv = h21(floor(c) + th * 77.0);
	vec2 tu = vec2(p.x + th * 9.0, -p.y) / 2.4;
	if (mal == 1) { alb = duv * (.90 + .13 * lv + .10 * (gb.r - .5)) * (1.0 - .45 * dz); nt = vec3((lv - .5) * .03, (h21(floor(c) + 5.0) - .5) * .03, 1.0); sp = .4; } // tas levha
	else if (mal == 2) { alb = duv * (.96 + .06 * lv) * (1.0 - .55 * dz); nt = vec3((lv - .5) * .02, (h21(floor(c) + 5.0) - .5) * .02, 1.0); metal = tG.a; sp = .5; } // kompozit levha
	else if (mal == 3) { vec2 u2 = tu * 1.2; vec4 t = textureGrad(tugla, u2, dpx / 2.0, dpy / 2.0); t = mix(t, textureLod(tugla, u2, 10.0), smoothstep(.02, .2, px) * .7); alb = t.rgb * duv * 2.2; nt = textureGrad(tugla_n, u2, dpx / 2.0, dpy / 2.0).xyz * 2.0 - 1.0; }
	else if (mal == 5) { float s = fract(p.x / tF.x), r = smoothstep(.10, .22, s) * smoothstep(.62, .50, s), e = (smoothstep(.10, .22, s) - smoothstep(.50, .62, s)); alb = duv * mix(.93, .84 + .20 * r, yakin) * (.95 + .08 * gd); float n = (step(.10, s) * step(s, .22) - step(.50, s) * step(s, .62)); nt = normalize(vec3(-n * .75 * yakin, 0.0, 1.0)); alb *= 1.0 - .35 * dz * step(ek.y, tF.z * 2.0); metal = tG.a; sp = .5; } // trapez sac
	else if (mal == 6) { // briket duvar, yer yer cimento siva
		vec2 b = vec2(p.x + th * 7.0, p.y) / vec2(.40, .20); b.x += .5 * mod(floor(b.y), 2.0); vec2 e = (.5 - abs(fract(b) - .5)) * vec2(.40, .20); float h = smoothstep(.012 + px * .5, .005, min(e.x, e.y)) * (1.0 - smoothstep(.03, .10, px)); vec3 br = vec3(.40, .385, .355) * (.78 + .34 * h21(floor(b) + th * 31.0)) * (.86 + .28 * gb.b);
		vec4 s = textureGrad(siva, tu, dpx / 2.4, dpy / 2.4); float sv = smoothstep(.50, .56, gd * .5 + gb.r * .5 + (t1 - .5) * .5); alb = mix(mix(br, vec3(.52, .50, .46), h * .8), s.rgb * vec3(.56, .53, .48) * (.75 + .5 * gb.r), sv); nt = vec3(0.0, 0.0, 1.0); }
	else { vec4 t = textureGrad(siva, tu, dpx / 2.4, dpy / 2.4); alb = t.rgb * duv * 1.22; nt = textureGrad(siva_n, tu, dpx / 2.4, dpy / 2.4).xyz * 2.0 - 1.0; nt.xy *= .8; if (mal == 4) { alb = mix(vec3(dot(alb, vec3(.33))), alb, .6) * (1.0 - .35 * dz) * (.90 + .2 * gb.r); vec2 d = abs(abs(fract(c) - .5) - .28) * z; alb *= 1.0 - .5 * smoothstep(.022, .014, length(d)) * ince; } } // siva, brut beton
	if (mal != 2 && mal != 5) { alb *= 1.0 - smoothstep(.50, .84, ga.g) * (.08 + .20 * smoothstep(2.4, 0.0, cati - p.y)); alb *= .93 + .15 * gb.r; }
	if (mal == 7) { // kirec badana: dokuk sivalar, dipte koyu boya
		float dk = smoothstep(.60, .66, gb.g * .55 + gd * .45 + .18 * smoothstep(.9, 0.0, py)); alb = mix(alb, vec3(.42, .39, .34) * (.8 + .4 * gb.b), dk * .85); if (t2 < .55) alb = mix(alb, tE.rgb * (.85 + .3 * gb.r), kes(py - .75 - .04 * gb.r, px) * (1.0 - dk)); }
	vec3 ort = duv;
	if (tK.z > .01) { float k = p.y - (cati - tK.z); if (k > 0.0 && !alt) { alb = mix(alb, ikr * (.94 + .1 * gb.r), step(.5, tK.w)); alb *= 1.0 + .10 * kes(abs(k) - .02, px); } alb *= 1.0 - .30 * smoothstep(-.30, 0.0, k) * step(k, 0.0); } // ust bant ve altindaki golge
	if (ust) alb *= 1.0 - .25 * kes(H - p.y - .06, px);

	// ---------------- acikliklar. d: kenara uzaklik (icerde eksi)
	if (!alt && !kor && !ust) {
		vec2 ph = vec2(0.0), q = vec2(fu, fv); float mer = 0.0, D = tB.z, kay = tB.y, d = 9.0; int ic = 0; bool grs = zem && b0 == gir, kep = false, fin = false, balk = false; float yt = 0.0, dal = -9.0; // kay: dikey kayitlarin araligi, yt: yatay kayit
		float rb = h21(vec2(bi + 5.0, th * 331.0)), rf = h31(vec3(bi, fl, th * 97.0));
		bool dk = zem && isl > 0 && isl < 21; // sanayi sitesindeki lokanta, market, banka...: kepenk degil camekan
		if (dk) { ph = vec2(min(bay * .5 - .22, 2.3), 1.32); mer = ph.y; D = .10; kay = 1.15; ic = 2; }
		else if (zem && zt == 1) { ph = vec2(bay * .5 - .14, (fh - 1.0) * .5); mer = ph.y + .06; D = .16; kay = min(1.5, bay * .5); yt = 2.5; ic = 2; }
		else if (zem && zt == 2) { bool ks = rb < .78 || pr0 > 15 || isl > 20; ph = vec2(min(bay * .5 - .22, 2.3), min(fh - .55, 4.4) * .5); mer = ph.y; D = .12; kep = ks; ic = 3; if (arka && rb < .5 && isl == 0) ph = vec2(0.0); }
		else if (zem && zt == 3) { ph = vec2(bay * .5 - .32, (fh - .7) * .5); mer = ph.y; D = 3.4; kay = 1.6; yt = 2.6; ic = 2; fin = true; } // revak: arkada cam
		else if (zem && zt == 7) { ph = vec2(bay * .5 - .24, (fh - .9) * .5); mer = ph.y; D = 1.4; kay = 99.0; ic = 3; fin = true; } // yanlari acik pazar salonu
		else if (zem && zt == 6) { if ((rb < .24 || isl > 20) && !grs) { ph = vec2(min(bay * .5 - .5, 2.1), min(fh - .7, 4.2) * .5); mer = ph.y; D = .12; kep = true; ic = 3; } else if (tip == 0) { ph = vec2(bay * .5 * tB.x, (tA.w - tA.z) * .5); mer = (tA.w + tA.z) * .5; ic = 3; } }
		else if (zem && zt == 5) ph = vec2(0.0);
		else if (tip == 0 || tip == 6) { ph = vec2(bay * .5 * tB.x, (tA.w - tA.z) * .5); mer = (tA.w + tA.z) * .5; if (zem) mer += max(0.0, fh - kb) * .5; if (arka && rb < .35) ph.x *= .45; }
		else if (tip == 1) { ph = vec2(1e3, (tA.w - tA.z) * .5); mer = (tA.w + tA.z) * .5; if (min(p.x, L - p.x) < .55) ph = vec2(0.0); }
		else if (tip == 2) { ph = vec2(1e3, kb); mer = fh * .5; yt = tA.z; }
		else if (tip == 4) { ph = vec2(bay * .5 * tB.x, kb); mer = fh * .5; yt = tA.z; }
		else if (tip == 5) { float y0 = cati - tK.z - tA.w, y1 = cati - tK.z - tA.z; if (y0 > 2.2) { q.y = p.y - (y0 + y1) * .5; mer = 0.0; ph = vec2(bay * .5 * tB.x, (y1 - y0) * .5); ic = 3; } }
		else if (tip == 7) { ph = vec2(bay * .5 * tB.x, (tA.w - tA.z) * .5); mer = (tA.w + tA.z) * .5; ic = 3; if (rf < .12) ph.x = 0.0; }
		else if (tip == 8) { balk = (b0 + 100) % per != 0 && !(L < bay * 1.6); if (balk) { ph = vec2(bay * .5 - .04, (fh - .34) * .5); mer = ph.y; D = 1.35; kay = 1.1; } else { ph = vec2(bay * .5 * tB.x, (tA.w - tA.z) * .5); mer = (tA.w + tA.z) * .5; } ic = 1; }
		else if (tip == 10) { ph = vec2(1e3, (tA.w - tA.z) * .5); mer = (tA.w + tA.z) * .5; if (!zem) { float f = fract(p.x / bay + (per == 2 ? .5 * mod(fl, 2.0) + (h11(fl * 7.31 + 3.0) < .4 ? .22 : 0.0) : 0.0)); dal = (tA.z + tB.x * clamp((abs(f - .5) * bay - bay * .25) / .95 + .5, 0.0, 1.0) - fv) * .75; } } // Ikonova: dalgali kat bandi
		else if (tip == 9) { ph = vec2(min(bay * .5 * tB.x, .62), (tA.w - tA.z) * .5); mer = (tA.w + tA.z) * .5; ic = 1; kay = ph.x; if (rb < .34 || arka && rb < .75) ph = vec2(0.0); }
		if (ic == 0 && tK.y > .55) ic = 1;
		if (grs) { ph = tip == 9 ? vec2(.52, 1.02) : vec2(min(bay * .5 - .12, 2.2), min(1.45, fh * .5 - .2)); mer = ph.y; D = tip == 9 ? .14 : .55; kay = 1.05; yt = tip == 9 ? 0.0 : 2.35; kep = false; fin = false; balk = false; ic = 2; }
		if (tip != 5 || (zem && zt != 0) || grs) q.y = fv - mer; if ((tip == 1 || tip == 10) && !zem && !grs) q.x = 0.0; if (tip == 2 && !(zem && zt != 0) && !grs) q.x = 0.0;
		if (ph.x > .05) { d = max(kutu(q, ph), dal); if (tip == 6 && !grs && (!zem || zt == 0 || zt == 4) || (zem && zt == 3 && tip == 6)) { float r = min(ph.x, ph.y); if (q.y > ph.y - r) d = length(vec2(q.x, (q.y - ph.y + r) * .82)) - r; } }
		// pencere cevresi
		if (d > 0.0 && d < .5) {
			if (tip == 6) alb = mix(alb, ort * 1.10, kes(d - .16, px) * .8);
			else if (tip == 0 && iki == 2 && abs(q.x) < ph.x + .02) alb = mix(alb, ikr * (.92 + .12 * gb.r), step(q.y, 0.0) * 1.0); // pencere alti dolgu
			if ((mal == 0 || mal == 7) && tip != 2) { float dy = -ph.y - q.y, dx = abs(q.x) - ph.x; alb = mix(alb, vec3(.64, .625, .59), kes(max(dx - .06, abs(dy - .025) - .025), px) * step(.01, tB.z)); alb *= 1.0 - .30 * smoothstep(.17, .05, dy) * step(.05, dy) * step(dx, .07); }
		}
		if (tip == 0 && iki == 2 && d >= .5 && abs(fu) < ph.x + .02 && !zem) alb = mix(alb, ikr * (.92 + .12 * gb.r), step(q.y, 0.0));
		float m = kes(d, px);
		if (m > 0.0) {
			vec3 ci, nn = vec3(0.0, 0.0, 1.0), ie = vec3(0.0), dg = tG.rgb; float ir = .05, is = .8, gl; bool sinirsiz = ph.x > 99.0;
			vec2 q2 = q + dir * D * yakin; float d2 = sinirsiz ? abs(q2.y) - ph.y : kutu(q2, ph); if (tip == 2 && !zem && !grs) d2 = -1.0; if (tip == 4 && !zem && !grs) d2 = abs(q2.x) - ph.x; gl = kes(sinirsiz ? abs(q2.y + so.y * D) - ph.y : kutu(q2 + so * D, ph), px + .015); if (tip == 2 && !zem) gl = 1.0; if (tip == 4 && !zem) gl = kes(abs(q2.x + so.x * D) - ph.x, px + .015);
			float x = sinirsiz ? p.x + dir.x * D * yakin : q2.x + ph.x, w = sinirsiz ? L : ph.x * 2.0, n = max(1.0, round(w / max(kay, .3))), sw = w / n, si = floor(x / sw), kx = (.5 - abs(fract(x / sw) - .5)) * sw, y = q2.y + mer;
			vec3 od = vec3(ic == 1 ? floor((sinirsiz ? p.x : bi * bay) / 3.6) : (sinirsiz ? floor(p.x / 5.4) : bi), fl, th * 97.0);
			if (balk) { // cekme balkon: doseme alni, cam korkuluk, arkada kapi
				float ky = .045, kork = fv - 1.05; ci = mix(ort, alb, .5) * .55; ie = vec3(0.0); ao *= mix(.45, 1.0, smoothstep(0.0, .5, fh - fv) * .5);
				if (d2 > 0.0) { nn = vec3(0.0, abs(q2.y) - ph.y > abs(q2.x) - ph.x ? -sign(q2.y) : 0.0, .3); ci = q2.y > ph.y ? vec3(.55, .54, .52) : (q2.y < -ph.y ? vec3(.36, .33, .30) : ort * .9); ir = .8; is = .25; ao *= .62; }
				else { bool kpi = abs(q2.x) < ph.x - .35 && q2.y < ph.y - .30; ci = kpi ? oda(vec2(p.x, fv) + dir * D * yakin, dir, od, fh, 1, tK.y, yakin, ince, ie) : ort * .82; if (kpi && kx < .05) { ci = dg; ie = vec3(0.0); } ir = kpi ? .1 : .85; ao *= .70; gl *= .8; }
				if (kork < 0.0) { // korkuluk
					float ck = min(abs(fract(p.x / 1.2) - .5) * -1.2 + .6, 1.0); vec3 cr = tC.rgb * 1.4 + vec3(.05, .07, .07); float t = dolkor ? 1.0 : .52; ci = mix(ci, dolkor ? tE.rgb * (.9 + .2 * gb.r) : cr, t); ie *= 1.0 - t; if (kork > -ky || ck < .02) ci = vec3(.42, .43, .44); ir = .08; nn = vec3(0.0, 0.0, 1.0); gl = 1.0; ao = 1.0; rad = yansi(reflect(-Vw, N), N, T, p, gokyuzu_payi(wp.xz + N.xz * 1.6, py), px); rad.a *= .55 * m; }
			}
			else if (d2 > 0.0) { // boslugun yan yuzleri
				bool yan = abs(q2.x) - ph.x > abs(q2.y) - ph.y; nn = normalize(yan && !sinirsiz ? vec3(-sign(q2.x), 0.0, .12) : vec3(0.0, -sign(q2.y), .12)); ci = (fin && !yan && q2.y > 0.0 ? vec3(.60, .59, .56) : ort) * .9; if (q2.y < -ph.y && fin) ci = vec3(.34, .33, .31); ir = .85; is = .25; ao *= fin ? .55 : .74; gl = fin ? gl : 1.0; if (fin && gece > .1) ie = ci * vec3(1.0, .80, .55) * gece * .35; }
			else if (kep) { // sac kepenk
				float r2 = fract(rb * 17.31 + t1), r3 = fract(rb * 43.7 + t2), s = fract(q2.y * 9.0) - .5; vec3 kc = pr0 > 15 ? tE.rgb : rf < .40 ? vec3(.36, .365, .37) : (rf < .62 ? vec3(.10, .17, .28) : (rf < .80 ? vec3(.30, .30, .27) : vec3(.12, .20, .15))); bool ack = r2 < mix(isl > 20 ? .90 : .56, .06, smoothstep(.2, .8, gece)); float ac = r3 < .74 ? min(ph.y - .30, 3.94 - ph.y) : mix(-.05, .70, fract(r3 * 7.7)) * ph.y; // is saatinde kapilarin cogu aciktir
				if (ack && q2.y < ac) { // acik kapi: 5 x 4 x 5 m'lik 3B atolye (2g_dukkan.gd, .64 ile kucultulmus)
					const float fs = .64; const int AT[10] = { 20, 23, 20, 24, 22, 20, 25, 23, 26, 20 }; vec3 Vc = CAMERA_POSITION_WORLD - (wp - T * q2.x - vec3(0.0, fv - 1.28 / fs, 0.0));
					ci = dukkan_cam(vec2(q2.x, fv) * fs - vec2(0.0, 1.28), dir, -dot(Vc, T) / max(dot(Vc, N), .12 * length(Vc)), (isl > 20 ? isl - 1 : AT[int(fract(rb * 91.7) * 9.99)]) * 5, px * fs, dpx * fs / vec2(3.2, 2.56), dpy * fs / vec2(3.2, 2.56));
					ci = atolye_boya(ci, fract(rb * 61.3 + t1)) * (1.0 - .45 * smoothstep(.30, .0, ac - q2.y)); ie = ci * mix(.34, .54, max(gece, hava.w * .25)); ci *= .34; ir = .9; is = .12; } else { ci = kc * (.80 + .25 * smoothstep(-.5, .35, s) * yakin) * (1.0 - .25 * ga.g); nn = normalize(vec3(0.0, s * 1.2 * yakin, 1.0)); ir = .5; is = .4; } }
			else {
				bool kyt = kx < .028 || (!sinirsiz && -d2 < .045) || (sinirsiz && (tip == 1 || tip == 10) && ph.y - abs(q2.y) < .04) || (yt > .1 && abs(y - yt) < .035) || (tip == 2 && (fv < .05 || fv > fh - .05)) || (dk && (y < .11 || (si < .5 && y < 2.15 && (kx < .065 || y > 2.09 || (abs(x - sw + .17) < .016 && abs(y - 1.06) < .20))))); bool dolu = !zem && ((tip == 2 && (y < tA.z || y > tA.w)) || (tip == 4 && (y < tA.z || y > tA.w)));
				if (kyt) { ci = dg * (.9 + .15 * gb.r); ir = .35; is = .5; metal = .3 * m; }
				else if (dolu) { ci = tip == 4 ? ikr * (.9 + .2 * gb.b) : tC.rgb * 1.5 + ikr * .25; ir = tip == 4 ? .45 : .10; rad = yansi(reflect(-Vw, N), N, T, p, gokyuzu_payi(wp.xz + N.xz * 1.6, py), px); rad.a *= tip == 4 ? 0.0 : m * tC.a; }
				else {
					if (zem && zt == 7 && !grs) { ci = pazar_ici(vec2(p.x, fv) + dir * D * yakin, dir, fh, th, yakin, px) * (1.0 - .85 * gece); ir = .9; nn = vec3(0.0, 0.0, 1.0); is = .2; } else {
						bool cars = zem && zt == 1 && pr0 > 31 && !grs; if ((cars && fv < yt) || dk) { // alisveris merkezi: her 3 m'de bir 3B dukkan; sanayi sitesindeki dukkan: bir ya da iki camekan
							bool tek = dk && ph.x < 1.76; float yn = q2.x < 0.0 ? -1.0 : 1.0, cx = tek ? 0.0 : yn * ph.x * .5, f = min(1.0, 3.2 / (tek ? ph.x * 2.0 : ph.x)); vec3 Vc = CAMERA_POSITION_WORLD - (wp - T * (q2.x - cx) - vec3(0.0, fv - 1.28 / f, 0.0)); const int TR[12] = { 2, 14, 7, 15, 2, 16, 17, 18, 6, 13, 2, 14 }, IK[20] = { 1, 0, 14, 14, 17, 4, 6, 16, 17, 9, 10, 11, 12, 9, 2, 15, 7, 5, 17, 9 }; // IK: ikinci camekan (isletme.mjs ile ayni)
							ci = dukkan_cam(vec2(q2.x - cx, fv) * f - vec2(0.0, 1.28), dir * f, -dot(Vc, T) / max(dot(Vc, N), .12 * length(Vc)), (dk ? (tek || yn < 0.0 ? isl - 1 : IK[isl - 1]) : TR[(int(bi * 2.0 + yn * .5 + .7) * 5 + int(th * 255.0 + .5) % 12) % 12]) * 5, px, dpx * f / vec2(3.2, 2.56), dpy * f / vec2(3.2, 2.56)); ie = ci * mix(.28, .62, max(gece, hava.w * .25)); ci *= .34; is = .6; }
						else ci = oda(vec2(p.x, fv) + dir * D * yakin, dir, od, fh, ic, cars ? 3.0 : tK.y, yakin, ince, ie); vec2 dl = (vec2(h31(vec3(si, fl, 3.0 + bi)), h31(vec3(si, fl, 5.0 + bi))) - .5) * vec2(.030, .026); nn = normalize(vec3(dl, 1.0)); rad = yansi(reflect(-Vw, normalize(T * nn.x + vec3(0.0, nn.y, 0.0) + N)), N, T, p, gokyuzu_payi(wp.xz + N.xz * 1.6, py), px); rad.a *= m * tC.a; if (fin) { rad.a *= .3; ao *= .6; } }
					if (tip == 9 && !grs && ince > .02) { float s = min(abs(fract(q.x / .12 + .5) - .5) * .12, abs(fract(q.y / .36 + .5) - .5) * .36), k = kes(s - .008, px) * .9; ci = mix(ci, t2 < .5 ? vec3(.05, .05, .055) : vec3(.30, .32, .30), k); rad.a *= 1.0 - k; ie *= 1.0 - k; } // demir parmaklik
					if (tip == 9 && grs) { ci = (t1 < .5 ? vec3(.10, .16, .20) : (t1 < .75 ? vec3(.20, .11, .055) : vec3(.28, .30, .30))) * (.8 + .3 * gb.r) * (1.0 - .35 * step(abs(abs(q2.y) - .5), .02) * ince); ir = .45; ie = vec3(0.0); rad.a = 0.0; }
				}
			}
			if (hava.x > .01 && ir < .2) ir *= 1.0;
			alb = mix(alb, ci, m); rg = mix(rg, ir, m); sp = mix(sp, is, m); nt = mix(nt, nn, m); em = ie * m; gol = mix(1.0, gl, m); if (ir < .2) metal *= 1.0 - m;
		}
		if (tip == 4 && !zem && d > 0.0) alb *= 1.0 - .22 * smoothstep(.10, 0.0, d); // dikey kanatlarin kenari
		if (iki == 1 && !zem && tip == 1) alb *= 1.0 - .20 * smoothstep(.12, 0.0, abs(d));
	}
	if (alt) alb = mix(alb, vec3(.32, .30, .27) * (.8 + .4 * gb.r), .7);
	float dip = smoothstep(.95, -.05, py + (gb.g - .5) * .9 + (ga.b - .5) * .4); alb = mix(alb, alb * vec3(.66, .62, .56), dip * (mal == 2 || mal == 5 ? .45 : .62));
	if (hava.x > .01) { float is = hava.x * mix(.30, 1.0, max(smoothstep(.42, .66, ga.g * .6 + gb.r * .4), smoothstep(1.1, .1, py))); alb *= 1.0 - .32 * is * (mal == 2 || mal == 5 ? .35 : 1.0); rg = mix(rg, rg * .55, is); }
	float pay = gokyuzu_payi(wp.xz + N.xz * 1.6, py);
	alb *= mix(.55, 1.0, gol); // bosluga vuran golge
	ALBEDO = alb; ROUGHNESS = rg; METALLIC = metal; SPECULAR = sp;
	if (rad.a > 0.0) RADIANCE = rad;
	EMISSION = em + alb * (sekme(pay) * 1.25 + sokak_isigi(wp.xz + N.xz * 1.6, py) * .85) * ao;
	AO = mix(.24, 1.0, pay) * ao * mix(.62, 1.0, smoothstep(-.1, 1.3, py)); AO_LIGHT_AFFECT = 0.0;
	nt.xy *= mix(.12, 1.0, yakin);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(T * nt.x + vec3(0.0, 1.0, 0.0) * nt.y + N * nt.z), 0.0)).xyz);
}
