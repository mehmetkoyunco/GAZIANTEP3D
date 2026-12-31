shader_type spatial;
render_mode world_vertex_coords;
#include "ortak.gdshaderinc"
#include "dukkan.gdshaderinc"
// Bina cephesi. UV: duvar boyunca metre, taban ustunde metre.  UV2: duvar uzunlugu, toplam yukseklik
// CUSTOM0: x kod, y pencere araligi, z balkon maskesi, w zemin kat yuksekligi
// UV2.x: duvar boyu (1/8 m) * 2048 + zeminin tabana gore yuksekligi ((x - 8 m) * 128)
//   kod bitleri: 0-2 stil (0 apartman, 1 eski tas ev, 2 is hani, 3 fabrika, 4 cami, 5 kor duvar), 3 dukkan, 4 kat silmesi, 5 renkli kusak, 6 koyu dograma,
//   7-11 giris araligi + 1, 12 sokaga bakar, 13-14 zemin kat kaplamasi, 15-21 tabela tabani, 22 carsi dukkani, 23 penceresiz tas duvar
// CUSTOM1: rgb duvar rengi, a tohum
uniform sampler2D siva : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // 2.4 m
uniform sampler2D siva_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tas : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // 2.4 m
uniform sampler2D tas_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tugla : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // 2 m
uniform sampler2D tugla_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray vitrin : source_color, filter_linear_mipmap_anisotropic, repeat_disable; // 4 x 2 fotografli carsi dukkani, altta 16 afis
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform int vit_no[96]; // tabela no -> vitrin no

varying vec3 wp;
varying vec3 Nw;
varying vec3 Tw;
varying flat vec4 oz;
varying flat vec4 rk;
varying flat float duv_boy;
varying float yer; // duvar dibindeki zemin, tabana gore
varying float gol; // cukurda kalan yerin gunes golgesi

void vertex() { wp = VERTEX; Nw = NORMAL; Tw = cross(vec3(0.0, 1.0, 0.0), NORMAL); oz = CUSTOM0; rk = CUSTOM1; int k = int(UV2.x); duv_boy = float(k >> 11) * .125; yer = float(k & 2047) / 128.0 - 8.0; }

// aciklik kenarina uzaklik, icerde eksi. tip 1 kemerli, 2 solda balkon kapisi sagda pencere
float ac(vec2 q, vec2 ph, int tip) {
	if (tip == 1 && q.y > ph.y - ph.x) return length(vec2(q.x, q.y - ph.y + ph.x)) - ph.x;
	vec2 d = abs(q) - ph; float r = max(d.x, d.y);
	return tip == 2 ? max(r, -max(.86 - ph.x - q.x, q.y + ph.y - .90)) : r;
}
float kes(float d, float px) { return clamp(.5 - d / px, 0.0, 1.0); }


// Camdaki yansima: karsi binalarin ust hizasi, pencereleri ve gunesi. a: gokyuzunu ne kadar kapattigi
vec4 yansi(vec3 R, vec3 N, vec3 T, vec2 p, float pay, float px) {
	float k = 1.0 - clamp(pay * .92, .12, .97), t = k / sqrt(1.0 - k * k), rz = max(dot(R, N), .10), W = 11.0;
	vec2 h = p + vec2(dot(R, T), R.y) / rz * W; float bl = floor(h.x / 13.0), hb = h21(vec2(bl, floor(wp.x * .02) + floor(wp.z * .02) * 7.0));
	float ust = p.y + W * t * (.80 + .45 * hb), m = smoothstep(.45, -.45, h.y - ust); if (m <= 0.0) return vec4(0.0);
	vec3 c = mix(vec3(.62, .55, .44), vec3(.56, .55, .53), hb); vec2 w = abs(fract(h / vec2(3.1, 3.0)) - .5); c = mix(c, vec3(.16, .17, .18), smoothstep(.36, .20, w.x) * smoothstep(.34, .17, w.y) * .55);
	c *= gunes_isik.rgb * (max(dot(gunes_yon, -N), 0.0) * .80 + .20) * smoothstep(-6.0, 5.0, h.y);
	return vec4(c, m * .92);
}

void light() {
	float n = max(dot(NORMAL, LIGHT), 0.0);
	vec3 e = LIGHT_COLOR * n * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? gol : 1.0); DIFFUSE_LIGHT += e / PI;
	vec3 h = normalize(VIEW + LIGHT); float nh = clamp(dot(NORMAL, h), 0.0, 1.0), nv = max(dot(NORMAL, VIEW), .01), a = ROUGHNESS * ROUGHNESS, d = nh * nh * (a * a - 1.0) + 1.0;
	SPECULAR_LIGHT += e * (a * a / (PI * d * d)) * (.5 / max(mix(2.0 * n * nv, n + nv, a), .001)) * (.04 + .96 * pow(1.0 - clamp(dot(LIGHT, h), 0.0, 1.0), 5.0)) * SPECULAR_AMOUNT;
}

void fragment() {
	int kod = int(oz.x < 4194304.0 ? oz.x + .5 : oz.x), /* buyuk sayida .5 eklemek tek sayiyi bir artirir: tas evin sagir duvari kaplama olurdu */  stil = kod & 7, gir = ((kod >> 7) & 31) - 1, kap = (kod >> 13) & 3, tab = (kod >> 15) & 127;
	bool dukkan = (kod & 8) != 0, cizgi = (kod & 16) != 0, serit = (kod & 32) != 0, koyu = (kod & 64) != 0, sokak = (kod & 4096) != 0, carsi = (kod & 4194304) != 0, sagir = (kod & 8388608) != 0;
	int yk_ = int(oz.y / 64.0), yn = yk_ & 7, ypal = yk_ >> 3; // yeni blok: cephe turu 1..7 ve ikinci renk
	float th = rk.a, bay = oz.y - float(yk_) * 64.0, zemH = oz.w, L = duv_boy, H = UV2.y, py = max(UV.y - yer, 0.0), t1 = h11(th * 977.0 + 1.3), t2 = h11(th * 613.0 + 7.1), t3 = h11(th * 331.0 + 3.7), t4 = h11(th * 193.0 + 9.4);
	vec2 p = UV; vec3 N = normalize(Nw), T = normalize(Tw), Vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec2 dir = -vec2(dot(Vw, T), Vw.y) / max(dot(Vw, N), .12); // bakis isini: 1 m derinde ne kadar kayar
	vec2 so = vec2(dot(gunes_yon, T), gunes_yon.y) / max(dot(gunes_yon, N), .06); // gunes isini: 1 m derinden disari cikarken ne kadar kayar
	vec2 dpx = dFdx(p), dpy = dFdy(p); float px = max(max(abs(dpx.x) + abs(dpy.x), abs(dpx.y) + abs(dpy.y)), .002), yakin = 1.0 - smoothstep(.06, .22, px), ince = 1.0 - smoothstep(.012, .05, px);
	float eg = dot(vec2(dFdx(yer), dFdy(yer)), vec2(dpx.x, dpy.x)) / max(dot(vec2(dpx.x, dpy.x), vec2(dpx.x, dpy.x)), 1e-9), bod = yer + eg * ((floor(p.x / bay) + .5) * bay - p.x) + abs(eg) * bay * .5; // bu araligin en yuksek zemini
	dpx.y = -dpx.y; dpy.y = -dpy.y;
	float cati = H - .95, fl, fv, fh; // parapet basi, kat, kat icinde yukseklik, kat boyu
	if (p.y < zemH) { fl = 0.0; fv = p.y; fh = zemH; } else { float q = (p.y - zemH) / 3.0; fl = 1.0 + floor(q); fv = fract(q) * 3.0; fh = 3.0; }
	float bi = floor(p.x / bay), fu = p.x - bi * bay - bay * .5; int b0 = int(bi), mask = int(oz.z + .5); bool ust = p.y > cati, alt = p.y < 0.0, tasli = stil == 1 || stil == 4, kor = stil == 5;
	bool bodrum = alt && stil < 2 && !dukkan && !kor && b0 != gir && bod < -2.25; if (bodrum) { alt = false; fl = -1.0; fh = 2.72; fv = p.y + 2.72; }
	bool balk = b0 < 23 && ((mask >> b0) & 1) == 1, balkon = balk && fl > .5 && !ust, giris = fl < .5 && fl > -.5 && b0 == gir, vitr = dukkan && fl < .5 && !alt && stil != 3 && !giris;
	float r1 = h31(vec3(bi + 3.0, fl + 7.0, th * 197.0)), r2 = h31(vec3(bi + 41.0, fl + 2.0, th * 71.0)), rb = h21(vec2(bi + 5.0, th * 331.0));

	// ---------------- duvar
	vec3 duv = pow(rk.rgb, vec3(2.2)), alb, nt = vec3(0.0, 0.0, 1.0), em = vec3(0.0); float rg = .9, sp = .3, metal = 0.0, ao = 1.0; vec4 rad = vec4(0.0); gol = 1.0;
	vec4 ga = texture(gurultu, vec2(p.x * .31 + th * 3.0, p.y * .022)), gb = texture(gurultu, vec2(p.x + th * 53.0, p.y) / 6.3); float gd = texture(gurultu, wp.xz * .013 + p.y * .021).r;
	vec2 tu = vec2(p.x + th * 9.0, -p.y) / 2.4; vec3 ort = duv; // ort: duvarin ortalama rengi
	if (tasli) {
		vec4 t = textureGrad(tas, tu, dpx / 2.4, dpy / 2.4), o = textureLod(tas, tu, 10.0); t = mix(t, o, mix(.05, .5, smoothstep(.02, .14, px)));
		ort = o.rgb * duv; alb = t.rgb * duv * (.90 + .26 * gb.r); rg = t.a; nt = textureGrad(tas_n, tu, dpx / 2.4, dpy / 2.4).xyz * 2.0 - 1.0;
		float kr = smoothstep(.52, .86, ga.g + .30 * smoothstep(1.4, 0.0, abs(cati - p.y)) + .28 * smoothstep(1.3, 0.0, py)); alb = mix(alb, vec3(dot(alb, vec3(.33))) * vec3(.56, .55, .52), kr * .65); // yagmur ve is karartisi
		float k = p.y - cati; alb *= 1.0 + .18 * kes(abs(k) - .12, px); alb *= 1.0 - .45 * smoothstep(-.42, -.12, k) * step(k, -.12); // sacak silmesi ve golgesi
	} else if (kor && t2 < (H > 6.0 ? .60 : .35)) { // sivasiz tugla dolgu, beton kolon ve kiris
		float ks = L / max(1.0, round(L / 4.3)), kx = .19 - abs(fract(p.x / ks + .5) - .5) * ks, ky = .40 - (ust ? H - p.y + .22 : fh - fv), kc = max(kx, ky), bt = clamp(kc / px + .5, 0.0, 1.0);
		vec2 u2 = tu * 1.2; vec4 t = textureGrad(tugla, u2, dpx / 2.0, dpy / 2.0); t = mix(t, textureLod(tugla, u2, 10.0), smoothstep(.02, .2, px) * .7);
		vec4 s = textureGrad(siva, tu, dpx / 2.4, dpy / 2.4); vec3 b = s.rgb * vec3(.50, .475, .43) * (.72 + .5 * gb.r); float sv = smoothstep(.60, .66, gd * .5 + gb.r * .5); // yer yer cimento siva
		alb = mix(mix(t.rgb * vec3(.92, .95, .98), b, sv), b, bt) * (.84 + .30 * gb.g); alb *= 1.0 - .40 * smoothstep(-.07, 0.0, kc) * (1.0 - bt) * yakin; alb *= 1.0 - .28 * smoothstep(.5, .8, ga.g);
		nt = mix(textureGrad(tugla_n, u2, dpx / 2.0, dpy / 2.0).xyz * 2.0 - 1.0, vec3(0.0, 0.0, 1.0), max(bt, sv)); rg = .93; ort = vec3(.33, .16, .11);
	} else {
		if (kor && t3 < .5) duv = mix(vec3(.40, .38, .345), duv, .15); // boyanmamis cimento siva
		ort = duv; vec4 t = textureGrad(siva, tu, dpx / 2.4, dpy / 2.4); alb = t.rgb * duv * 1.22; rg = t.a; nt = textureGrad(siva_n, tu, dpx / 2.4, dpy / 2.4).xyz * 2.0 - 1.0; nt.xy *= .8;
		if (serit && !alt && !kor) { // apartmanlarda baska renkte dikey kusak
			vec3 s2 = t4 < .22 ? vec3(.30, .17, .10) : (t4 < .42 ? vec3(.40, .26, .15) : (t4 < .58 ? vec3(.24, .055, .045) : (t4 < .76 ? vec3(.19, .20, .215) : vec3(.47, .36, .235)))); int per = 2 + int(t1 * 2.9);
			float m = (b0 + int(t3 * 5.0)) % per == 0 ? kes(abs(fu) - bay * .5 + .02, px) : 0.0; if (!ust && fl > .5) { alb = mix(alb, t.rgb * s2 * 1.22, m); ort = mix(ort, s2, m); }
		}
		if (yn > 0 && !alt && !kor && (fl > .5 || ust)) { // yeni bloklar: ikinci renk nereye gelir
			vec3 s2 = ypal == 0 ? vec3(.072, .078, .085) : (ypal == 1 ? vec3(.265, .205, .150) : (ypal == 2 ? vec3(.205, .042, .032) : (ypal == 3 ? vec3(.235, .110, .046) : (ypal == 4 ? vec3(.440, .185, .088) : vec3(.155, .195, .240)))));
			float ic_ = bay * .5 - abs(fu), m = 0.0, dz = 0.0; bool ucta = p.x < bay || p.x > L - bay, sec = (b0 + int(t3 * 5.0)) % (2 + int(t1 * 1.9)) == 0;
			if (yn == 1) m = sec && !ust ? kes(.36 - ic_, px) : (ust && t2 < .5 ? 1.0 : 0.0); // pencere dizisi boyunca koyu levha
			else if (yn == 2) { m = ust ? 0.0 : kes(abs(ic_ - .20) - .13, px); dz = kes(abs(fv - .02) - .02, px) * .5; } // pencere dizilerinin iki yaninda serit
			else if (yn == 3) m = ust ? (t2 < .4 ? 1.0 : 0.0) : (ucta && t2 < .5 ? 0.0 : kes(max(.80 - fv, fv - 2.44), px)); // pencere hizasinda yatay kusak
			else if (yn == 4) m = ust || p.y > cati - 3.0 ? (t2 < .6 ? 1.0 : 0.0) : (ucta ? 1.0 : 0.0); // koseler ve en ust kat
			else if (yn == 5) { vec2 z = vec2(1.20, .60), c = vec2(p.x, p.y - zemH) / z, e = (.5 - abs(fract(c) - .5)) * z; dz = smoothstep(.008 + px * .6, .003, min(e.x, e.y)) * (1.0 - smoothstep(.05, .2, px)); alb *= .95 + .10 * h21(floor(c) + th * 31.0); m = sec && !ust && (fv < .90 || fv > 2.34) ? kes(.36 - ic_, px) : 0.0; rg = .55; nt.xy *= .3; } // seramik levha, pencere arasi renkli
			else if (yn == 6) { float ks = min(p.x, L - p.x), kb = mod(floor(p.y / .34), 2.0) * .20 + .30; if (L > 3.0) { alb = mix(alb, vec3(.76, .745, .70) * (.88 + .2 * gb.r), kes(ks - kb, px)); dz = kes(ks - kb, px) * smoothstep(.02, .004, abs(fract(p.y / .34 + .5) - .5) * .34) * ince; } } // kose tasli, beyaz soveli
			else { float hc = h21(vec2(floor(float(b0) * .5), floor(fl * .5)) + th * 57.0); if (!ust) { m = hc > .64 ? 1.0 : 0.0; if (hc < .22) { alb *= .80; ort *= .80; } } dz = kes(abs(fv - .02) - .016, px) * .4; } // renk parcalari
			alb = mix(alb, t.rgb * s2 * 1.22, m); ort = mix(ort, s2, m); alb *= 1.0 - .45 * dz * ince;
		}
		float ak = smoothstep(.50, .84, ga.g), pr = ust ? 0.0 : smoothstep(2.4, 0.0, cati - p.y); // parapetten asagi yagmur izi
		alb *= 1.0 - ak * (.10 + .24 * pr + (kor ? .14 : 0.0)); alb *= .92 + .17 * gb.r; alb *= .95 + .10 * gd;
		if (ince > .01) { float c = abs(texture(gurultu, p / 9.1 + th * 5.0).r - .5), y = smoothstep(.50, .515, texture(gurultu, p / 14.0 + th).b); alb *= 1.0 - .38 * smoothstep(.0055 + px * .1, .0008, c) * smoothstep(.52, .66, gd) * ince; alb = mix(alb, alb * mix(.90, 1.06, t2), y * .6); }
	}
	if (ust && !tasli) { float k = H - p.y; alb *= 1.0 - .30 * kes(k - .07, px); alb *= 1.0 - .30 * smoothstep(.5, .75, ga.b) * smoothstep(.9, .1, k); }
	if (cizgi && !alt && !kor && !tasli) { // kat hizasinda cikintili silme
		float k = p.y - zemH - round((p.y - zemH) / 3.0) * 3.0; if (p.y > zemH - .5 && p.y < cati + .3) { alb = mix(alb, vec3(.70, .68, .63) * (.85 + .25 * gb.r), kes(abs(k) - .11, px) * (t3 < .5 ? .85 : .25)); alb *= 1.0 + .10 * kes(abs(k - .10) - .012, px); alb *= 1.0 - .34 * smoothstep(-.34, -.11, k) * step(k, -.11); }
	}
	if (fl < .5 && !tasli && !kor && !alt && !vitr && kap > 0) { // zemin kat kaplamasi: tas levha ya da koyu yagli boya
		float kb = kap == 2 ? zemH - .22 : (kap == 1 ? .78 : 1.05), m = kes(p.y - kb, px); vec3 kr = t4 < .3 ? vec3(.105, .10, .10) : (t4 < .6 ? vec3(.33, .27, .20) : (t4 < .8 ? vec3(.24, .235, .23) : vec3(.42, .37, .30)));
		if (kap == 3) kr = duv * vec3(.40, .38, .37) * (.85 + .3 * gb.r); else { vec2 z = kap == 2 ? vec2(.60, .40) : vec2(.40, .26), c = p / z; c.x += .5 * mod(floor(c.y), 2.0) * step(.5, t1); vec2 e = (.5 - abs(fract(c) - .5)) * z; float dz = smoothstep(.007 + px * .6, .002, min(e.x, e.y)) * ince; kr *= .82 + .34 * h21(floor(c) + th * 77.0) + .12 * gb.b; kr *= 1.0 - .55 * dz; rg = mix(rg, .42, m); sp = mix(sp, .45, m); nt.xy *= 1.0 - .8 * m; }
		alb = mix(alb, kr, m); alb *= 1.0 + .25 * kes(abs(p.y - kb) - .02, px); alb *= 1.0 - .3 * smoothstep(-.10, -.02, p.y - kb) * m;
	}
	if (balk && !alt && !ust) { // balkon dosemesinin alti ve ustu golgeli
		float k = fh - .16 - fv, vb = fl > .5 ? 1.0 : 1.0; if (p.y < cati - 1.0) ao *= 1.0 - .52 * exp(-max(k, 0.0) * 1.5) * vb; if (fl > .5) ao *= 1.0 - .30 * exp(-fv * 3.5);
	}

	// ---------------- dukkan
	if (vitr) {
		float bh = min(zemH - 1.12, 2.62); int no = carsi ? (tab + b0 * 11) % 32 : 32 + (tab + b0 * 37) % 64, vn = tab > 95 ? tab - 96 : vit_no[no]; // 96 ve ustu: haritadaki gercek isletme, tab - 96 dukkanin ici
		vec2 ph = vec2(bay * .5 - (tasli ? .24 : .09), bh * .5 - .015), q = vec2(fu, fv - bh * .5); float d = ac(q, ph, 0), m = kes(d, px);
		if (fv > bh) { alb = mix(alb, vec3(.05), kes(abs(fu) - bay * .5 + .05, px) * step(fv, bh + .95) * .8); ao *= .6 + .4 * smoothstep(bh + .9, bh + 1.1, fv); }
		else if (m > 0.0) {
			float D = tasli ? .34 : .20; bool kapali = rb < (tab > 95 ? 0.0 : .13) + gece * .30; if (kapali) D = .07;
			vec2 q2 = q + dir * D * yakin; float d2 = ac(q2, ph, 0), ir = .5, is = .4; vec3 ic, nn = vec3(0.0, 0.0, 1.0); float gl = 1.0 - kes(-ac(q + dir * D + so * D, ph, 0), px + .02);
			if (d2 > 0.0) { // yan yuzler, esik ve tavan
				vec2 e = abs(q2) - ph; nn = e.x > e.y ? vec3(-sign(q2.x), 0.0, .1) : vec3(0.0, -sign(q2.y), .1); ic = e.y > e.x ? (q2.y < 0.0 ? vec3(.24, .235, .22) : vec3(.20)) : (tasli ? mix(ort, alb, .65) * .85 : vec3(.42, .41, .39)); ir = .8; ao *= .72; gl = 1.0;
			} else if (kapali) { // celik kepenk
				float s = fract(q2.y * 12.5) - .5, bk = h31(vec3(bi, 9.0, th * 91.0)); vec3 kc = bk < .6 ? vec3(.36, .365, .37) : (bk < .75 ? vec3(.10, .17, .27) : (bk < .88 ? vec3(.33, .32, .28) : vec3(.14, .20, .16)));
				if (carsi && tasli) { float t = abs(fract(q2.x / .16) - .5) * 2.0; kc = vec3(.27, .115, .04) * (.7 + .5 * h11(floor(q2.x / .16) + bi * 7.0)); kc *= mix(1.0, smoothstep(1.0, .86, t), yakin); kc *= 1.0 - .4 * step(abs(abs(q2.y) - .72), .07) * yakin; ic = kc * (.85 + .3 * ga.b); ir = .62; }
				else { ic = kc * (.80 + .24 * smoothstep(-.5, .35, s) * yakin) * (1.0 - .30 * ga.g * smoothstep(.4, -1.2, q2.y)); nn = normalize(vec3(0.0, s * 1.3 * yakin, 1.0)); ir = .46; metal = .35 * m; if (q2.y < -ph.y + .09) ic *= .5; }
			} else {
				float ns = max(2.0, round(ph.x * 2.0 / 1.05)), sw = ph.x * 2.0 / ns, si = clamp(floor((q2.x + ph.x) / sw), 0.0, ns - 1.0), sx = q2.x + ph.x - (si + .5) * sw, ka = tab > 95 ? 0.0 : floor(rb * 7.77 * ns) - ns * floor(rb * 7.77); bool kpi = si == ka;
				float e = min(sw * .5 - abs(sx), ph.y - abs(q2.y)), cw = kpi ? .065 : .035, tek = kpi ? .12 : (t1 < .5 ? .40 : .14); vec3 cr = tasli ? vec3(.17, .075, .03) : (t2 < .45 ? vec3(.045, .047, .05) : (t2 < .75 ? vec3(.50, .51, .52) : vec3(.62, .62, .61)));
				bool acik = (carsi && tasli && r2 < .72) || vn > 27; float kb = q2.y + ph.y;
				if (!acik && (e < cw || (kpi && abs(kb - 1.0) < .035))) { ic = cr * (.9 + .3 * smoothstep(cw, 0.0, e)); ir = .38; is = .5; }
				else if (!acik && kb < tek) { ic = t1 < .5 ? cr * .9 : vec3(.18, .17, .16); ir = .5; }
				else {
					float gu = 1.05; if (vn > 27) { // onu acik oto yikama (28) ve lastikci (29): 5 x 4 x 5 m'lik oda, .64 ile kucultulmus
						const float fs = .64; vec2 sc = fs / vec2(3.2, 2.56); vec3 Vc = CAMERA_POSITION_WORLD - (wp - T * q.x - vec3(0.0, fv - 2.0, 0.0));
						ic = atolye_boya(dukkan_cam(vec2(q2.x, kb) * fs - vec2(0.0, 1.28), dir, -dot(Vc, T) / max(dot(Vc, N), .12 * length(Vc)), (vn == 28 ? 27 : vn - 8) * 5, px * fs, dpx * sc, dpy * sc), fract(rb * 61.3 + t1));
					} else if (vn > 7) { // 3B kurulmus modern dukkan: pencerenin ortasina bakis acisina en yakin resim
						vec3 Vc = CAMERA_POSITION_WORLD - (wp - T * q.x - vec3(0.0, q.y, 0.0)); vec2 o = vec2(1.6, 1.28) / ph, sc = .5 / ph; float bc = -dot(Vc, T) / max(dot(Vc, N), .12 * length(Vc)) * o.x;
						ic = dukkan_cam(q2 * o, dir * o, bc, (vn - 8) * 5, px, dpx * sc, dpy * sc); gu = .62;
					} else {
					vec2 q3 = q2 + dir * (acik ? .30 : .62) * yakin, k = vec2(q3.x / (ph.x * 2.0) + .5, .5 - q3.y / (ph.y * 2.0)), kk = clamp(k, vec2(.012), vec2(.988)), at = vec2(.5, 768.0 / 1876.0), hc = vec2(float(vn % 2), float(vn / 4)), sc = .5 / ph * at; float dis = length((k - kk) * ph * 2.0);
					vec3 vk = vec3((hc + kk) * at, float((vn % 4) / 2)); ic = textureGrad(vitrin, vk, dpx * sc, dpy * sc).rgb; if (dis > .001) ic = mix(ic, textureLod(vitrin, vk, 4.0).rgb * .55, clamp(dis * 12.0, 0.0, 1.0)); }
					if (vn > 27) { em = ic * mix(.34, .56, max(gece, hava.w * .25)) * m; ic *= .35; ir = .9; is = .12; ao *= .85; }
					else if (acik) { em = ic * mix(.10, .80, max(gece, hava.w * .25)) * m; ic *= .95; ir = .8; is = .25; gl *= .55; ao *= .62; }
					else {
						float y = h31(vec3(bi, si, th * 41.0)), af = 0.0; vec3 rn = vec3(0.0); vec2 u = vec2(sx, kb - 1.52); if (!kpi && y > .72) { // camdaki afis
							af = kes(max(abs(u.x) - .21, abs(u.y) - .297), px) * .96; vec2 pu = clamp(vec2(u.x / .42 + .5, .5 - u.y / .594), vec2(.01), vec2(.99)), sa = vec2(1.0 / 8.0, 340.0 / 1876.0); float an = floor(fract(y * 97.0) * 16.0); if (af > 0.0) rn = textureGrad(vitrin, vec3(vec2(mod(an, 8.0), 1536.0 / 340.0) * sa + pu * sa, floor(an / 8.0)), dpx * sa / vec2(.42, .594), dpy * sa / vec2(.42, .594)).rgb; }
						em = (ic * mix(.28, gu, max(gece, hava.w * .25)) * (1.0 - af) + rn * af * .22 * gece) * m; ic = mix(ic * .34, rn * .78, af); ir = .05; is = .6; nn = normalize(vec3((h21(vec2(si, bi) + th) - .5) * .035, (h21(vec2(bi, si) + th * 3.0) - .5) * .03, 1.0));
						vec3 nw = normalize(T * nn.x + vec3(0.0, nn.y, 0.0) + N); rad = yansi(reflect(-Vw, nw), N, T, p, gokyuzu_payi(wp.xz + N.xz * 1.6, py), px); rad.a *= m;
					}
				}
			}
			alb = mix(alb, ic, m); rg = mix(rg, ir, m); sp = mix(sp, is, m); nt = mix(nt, nn, m); gol = mix(1.0, gl, m); 
		} else { alb = tasli ? alb : mix(alb, vec3(.30, .29, .28), .6); }
	}
	// ---------------- is hani: metal levha kaplama ve cam bantlar
	else if (stil == 2 && !alt && !giris) {
		bool bant = t1 < .6; vec2 z = vec2(bay, 1.0), c = vec2(p.x, fv) / z, e = (.5 - abs(fract(c) - .5)) * z; float ks = smoothstep(.010 + px * .6, .004, min(e.x, e.y)) * (1.0 - smoothstep(.05, .2, px)), g0 = bant ? .98 : .06, g1 = bant ? 2.52 : 2.94, m = ust ? 0.0 : kes(max(g0 - fv, fv - g1), px);
		vec3 lv = t2 < .4 ? vec3(.62, .63, .63) : (t2 < .7 ? vec3(.34, .35, .36) : (t2 < .85 ? vec3(.085, .09, .10) : vec3(.44, .36, .26))); alb = lv * (.93 + .10 * h21(floor(c) + fl * 7.0) + .10 * (gb.r - .5)) * (1.0 - .5 * ks); alb *= 1.0 - .14 * smoothstep(.5, .8, ga.g); rg = .38; sp = .5; nt = vec3(0.0, 0.0, 1.0); metal = .15; ort = lv;
		if (m > 0.0) {
			float D = .07; vec2 q2 = vec2(fu, fv) + dir * D * yakin; float cx = bay * .5 - abs(fu), cw = .028; bool alinlik = !bant && fv < .92; vec3 ic = vec3(.022, .030, .036), nn = vec3(0.0, 0.0, 1.0); float ir = .04;
			if (cx < cw || abs(fv - g0) < .035 || abs(fv - g1) < .035 || (!bant && abs(fv - .92) < .03)) { ic = t2 < .5 ? vec3(.40) : vec3(.05); ir = .35; }
			else {
				vec2 q3 = vec2(fu, fv) + dir * .5 * yakin; float jl = r1 < .45 ? step(2.5 - r2 * 1.3, fv) : 0.0; ic = alinlik ? vec3(.05, .065, .075) : mix(ic, vec3(.40, .40, .38) * (.8 + .2 * step(.5, fract(fv * 22.0)) * ince), jl * .6);
				nn = normalize(vec3((h31(vec3(bi, fl, 3.0)) - .5) * .028, (h31(vec3(bi, fl, 5.0)) - .5) * .024, 1.0)); rad = yansi(reflect(-Vw, normalize(T * nn.x + vec3(0.0, nn.y, 0.0) + N)), N, T, p, gokyuzu_payi(wp.xz + N.xz * 1.6, py), px); rad.a *= m; sp = .85;
				if (!alinlik && r1 > 1.0 - max(gece, hava.w * .45) * .42) { // aksam isigi yanan buro: tavan lambalari, arka duvar, dolap ve panolar
					float tav = dir.y > 0.0 ? (2.78 - fv) / max(dir.y, .001) : (fv - .08) / max(-dir.y, .001), de = min(tav, 4.2); vec2 o = vec2(p.x, fv) + dir * de; vec3 od;
					if (de >= 4.2) { float ko = h21(vec2(floor(o.x / 1.7), fl) + th * 31.0); od = mix(vec3(.50, .47, .41), vec3(.36, .40, .42), step(.6, r2)) * (.62 + .38 * smoothstep(.0, 2.4, o.y)); vec2 d2 = vec2(abs(fract(o.x / 1.7) - .5) * 1.7, o.y); if (ko > .45) od = mix(od, ko > .72 ? vec3(.10, .07, .05) : vec3(.12, .15, .20), step(d2.x, .62) * step(d2.y, ko > .72 ? 2.05 : 1.45) * step(ko > .72 ? -.1 : .85, d2.y)); }
					else if (dir.y > 0.0) od = vec3(.46, .45, .42) + vec3(3.2, 3.1, 2.8) * smoothstep(.17, .14, abs(fract(o.x / 2.4) - .5) * 2.4) * smoothstep(.62, .58, abs(fract(de / 1.8) - .5) * 1.8); else od = vec3(.13, .11, .09);
					em = od * vec3(1.0, .90, .72) * max(gece, hava.w * .30) * mix(.34, .20, jl) * (.7 + .5 * r2) * m;
				}
			}
			alb = mix(alb, ic, m); rg = mix(rg, ir, m); nt = mix(nt, nn, m); metal *= 1.0 - m;
		}
	}
	// ---------------- pencere, balkon kapisi, giris
	else if (!ust && !alt && !kor && !sagir) {
		vec2 ph; float mer, D = tasli ? .30 : .15, ns = 2.0; int tip = 0; bool var = L > 1.7, kapi = false, kepenk = false, frs = false; float gx = max(.24, bay * .5 - (sokak ? .44 : .30));
		if (stil == 1) { ph = vec2(.45, .78); mer = 1.62; tip = t1 < .4 && fl > .5 ? 1 : 0; var = var && rb > (sokak ? .10 : .35); }
		else if (stil == 4) { ph = vec2(.62, 1.35); mer = 2.1; tip = 1; }
		else if (stil == 3) { ph = vec2(bay * .40, .45); mer = fh - .95; D = .08; ns = 4.0; if (fl < .5 && sokak && rb < .34) { ph = vec2(min(bay * .42, 2.1), min(1.95, fh * .5 - .15)); mer = ph.y; kepenk = true; } }
		else {
			ph = vec2(min(mix(.58, .98, t1), gx), .70); mer = 1.62; if (rb < .16) { ph = vec2(min(.28, gx), .30); mer = 2.02; } else if (rb < .32) ph.x = min(.50, gx); if (!sokak && rb > (yn > 0 ? .90 : .70)) var = false; if (yn > 0 && rb >= .32) { ph.x = min(mix(.74, 1.16, t1), gx); if ((yn == 1 || yn == 5) && rb < .62 && fl > .5 && !balkon) { frs = true; ph = vec2(min(.95, gx), 1.12); mer = 1.22; } }
			if (balkon) { if (b0 > 0 && ((mask >> (b0 - 1)) & 1) == 1) { ph = vec2(min(.92, bay * .5 - .25), .72); mer = 1.62; } else { tip = 2; ph = vec2(min(1.25, bay * .5 - .18), 1.10); mer = 1.12; } }
			ns = ph.x > .82 ? 3.0 : (ph.x > .42 ? 2.0 : 1.0);
		}
		if (giris) { kapi = true; var = true; if (stil == 1) { ph = vec2(.60, 1.24); mer = 1.24; tip = 1; D = .34; } else if (stil == 4) { ph = vec2(.95, 1.55); mer = 1.55; tip = 1; D = .5; } else { ph = vec2(min(H > 8.0 ? .82 : .52, bay * .5 - .12), 1.16); mer = 1.16; tip = 0; D = H > 8.0 ? .42 : .16; } }
		vec2 q = vec2(fu, fv - mer); float d = var ? ac(q, ph, tip) : 9.0;
		// sove, denizlik ve akintilar
		if (var && d > 0.0) {
			if (tasli) {
				float ab = d < .30 && giris ? 1.0 : 0.0, ac_ = atan(q.x, q.y - ph.y + ph.x), sk = q.y > ph.y - ph.x ? floor(ac_ * 4.2 + 40.5) : floor((q.y + 9.0) / .30); // kapinin kara-ak tas kusagi
				if (ab > 0.0) { float kk = mod(sk + step(0.0, q.x), 2.0); alb = mix(alb, mix(vec3(.075, .075, .078), ort * 1.10, kk) * (.85 + .3 * gb.g), kes(d - .27, px)); float ek = q.y > ph.y - ph.x ? abs(fract(ac_ * 4.2 + .5) - .5) * .07 : abs(fract((q.y + 9.0) / .30) - .5) * .30; alb *= 1.0 - .4 * smoothstep(.485 * (q.y > ph.y - ph.x ? .07 : .30), .5 * (q.y > ph.y - ph.x ? .07 : .30), ek) * ince; }
				else { alb = mix(alb, ort * 1.12 * (.9 + .2 * gb.g), kes(d - .13, px) * .75); alb *= 1.0 - .30 * smoothstep(.17, .13, d) * step(.13, d) * ince; }
			} else if (stil == 0) {
				if ((yn > 0 ? yn == 6 || (yn == 2 && t4 < .5) : t4 < .36) && !giris) { alb = mix(alb, vec3(.76, .745, .70) * (.88 + .2 * gb.r), kes(d - .10, px)); alb *= 1.0 - .30 * smoothstep(.15, .10, d) * step(.10, d); } // beyaz sove
				float dy = -ph.y - q.y, dxk = abs(q.x) - ph.x; // mermer denizlik: 5 cm cikik
				if (tip == 0 && !giris) { float m = kes(max(dxk - .07, abs(dy - .025) - .025), px); alb = mix(alb, vec3(.66, .645, .61), m); if (dy > .05 && dxk < .07) { alb *= 1.0 - .42 * smoothstep(.17, .05, dy); float iz = smoothstep(.10, .02, abs(dxk - .02)) + .45 * smoothstep(.45, .75, ga.b); alb *= 1.0 - .30 * iz * smoothstep(1.15, .06, dy) * (.4 + .6 * ga.g); } }
				if (giris) { vec3 kg = t4 < .4 ? vec3(.10, .098, .10) : vec3(.36, .30, .23); float m = kes(d - .30, px); vec2 e = .5 - abs(fract(q / vec2(.60, .45) + .5) - .5); alb = mix(alb, kg * (.85 + .3 * gb.b) * (1.0 - .4 * smoothstep(.02, .005, min(e.x, e.y)) * ince), m); rg = mix(rg, .35, m); sp = mix(sp, .5, m); }
			} else if (stil == 3) alb *= 1.0 - .3 * smoothstep(.08, .0, d);
		}
		float m = kes(d, px);
		if (m > 0.0) {
			vec3 ic, nn = vec3(0.0, 0.0, 1.0), ie = vec3(0.0), cr = koyu ? (t3 < (yn > 0 ? .22 : .6) ? vec3(.115, .052, .022) : vec3(.055, .058, .062)) : vec3(.74, .74, .72); if (tasli) cr = t2 < .7 ? vec3(.12, .055, .024) : vec3(.075, .13, .11); float ir = .06, is = .5, gl;
			vec2 q2 = q + dir * D * yakin; float d2 = ac(q2, ph, tip); gl = kes(ac(q2 + so * D, ph, tip), px + .015);
			if (d2 > 0.0) { // boslugun yan yuzleri
				vec2 e = vec2(.004, 0.0); vec2 gr = vec2(ac(q2 + e, ph, tip) - d2, ac(q2 + e.yx, ph, tip) - d2); nn = normalize(vec3(-gr / .004, .12)); ic = tasli ? mix(ort, alb, .65) * .92 : (t4 < .36 && yn == 0 ? vec3(.70) : ort) * .92; if (gr.y < -.002) ic = tasli ? ort : vec3(.62, .61, .58); ir = .9; is = .25; float z = clamp(1.0 - d2 / max(length(dir) * D, .001), 0.0, 1.0); ao *= mix(1.0, .62, z); gl = 1.0;
			} else if (kepenk) { float s = fract(q2.y * 9.0) - .5; ic = mix(vec3(.32, .33, .34), vec3(.10, .17, .28), step(.55, t3)) * (.8 + .25 * smoothstep(-.5, .35, s) * yakin); nn = normalize(vec3(0.0, s * 1.2 * yakin, 1.0)); ir = .5; }
			else if (kapi && tasli) { // civili ahsap kapi
				float s = abs(fract(q2.x / .15) - .5) * 2.0; vec3 ah = t3 < .7 ? vec3(.19, .085, .035) : (t3 < .85 ? vec3(.05, .13, .11) : vec3(.085, .13, .20)); ic = ah * (.72 + .45 * h11(floor(q2.x / .15) + 11.0)) * mix(1.0, smoothstep(1.0, .86, s), yakin) * (abs(q2.x) < .012 ? .3 : 1.0) * (.85 + .3 * ga.b); float ku = min(abs(q2.y - .30), abs(q2.y + .62)); if (ku < .05) { ic = vec3(.06, .055, .05); vec2 v = vec2(fract(q2.x / .10) - .5, 0.0) * .10; if (length(vec2(v.x, ku)) < .016 && ince > .3) ic *= 2.6; } ir = .62; is = .3;
			} else {
				// kanatlar: kasa, kanat cercevesi, cam
				float x0 = -ph.x, sw = ph.x * 2.0 / ns, si = clamp(floor((q2.x + ph.x) / sw), 0.0, ns - 1.0); if (tip == 2) { float w2 = ph.x * 2.0 - .86, n2 = w2 > 1.1 ? 2.0 : 1.0; if (q2.x + ph.x < .86) { sw = .86; si = 0.0; } else { sw = w2 / n2; x0 += .86; si = clamp(floor((q2.x - x0) / sw), 0.0, n2 - 1.0); } } if (kapi) { x0 = -ph.x; if (ph.x > .7) { float w1 = 1.02; if (q2.x + ph.x < w1) { sw = w1; si = 0.0; } else { sw = ph.x * 2.0 - w1; x0 += w1; si = 0.0; } } else { sw = ph.x * 2.0; si = 0.0; } }
				float sx = q2.x - x0 - (si + .5) * sw, kyan = min(sw * .5 - abs(sx), -d2), ks = stil == 3 ? .03 : (kapi ? .085 : .048), kn = tasli ? .055 : ks + (kapi ? .0 : .045), ky = q2.y + ph.y; bool kayit = (tasli && (abs(q2.y - .18) < .022 || abs(abs(q2.y - .18) - .42) < .013)) || (kapi && (abs(ky - 1.02) < .05 || ky < .22)) || (tip == 2 && q2.x + ph.x < .86 && (ky < .16 || abs(ky - .92) < .035)); float rk2 = h31(vec3(si, bi + 9.0, fl + th * 97.0));
				bool panjur = stil == 0 && !balkon && !kapi && t2 > .70 && ph.y > .5; float pj = panjur ? (r1 < .50 ? 0.0 : (r1 < .72 ? r2 * .7 : 1.0)) : 0.0, pc = ph.y - .17 - pj * (ph.y * 2.0 - .17);
				if (panjur && q2.y > ph.y - .17) { ic = cr * .95; ir = .4; } // panjur kutusu
				else if (panjur && q2.y > pc) { float s = fract(q2.y * 22.0) - .5; ic = mix(vec3(.70, .69, .65), vec3(.42, .33, .22), step(.6, t3)) * (.86 + .14 * smoothstep(-.5, .2, s) * ince + .08 * (gb.b - .5)); ic *= 1.0 - .35 * smoothstep(-.32, -.5, s) * ince; ir = .5; }
				else if (kyan < ks || kyan < kn || kayit) { ic = cr * (kyan < ks ? 1.0 : .93); ic *= 1.0 - .55 * smoothstep(.006 + px * .4, .001, abs(kyan - ks)) * ince * (tasli ? 0.0 : 1.0); ic *= 1.0 - .16 * smoothstep(kn - .012, kn, kyan) * ince; ir = .34; is = .5; if (kapi) ic = (t3 < .4 ? vec3(.07, .072, .075) : (t3 < .75 ? vec3(.20, .11, .055) : vec3(.50, .50, .49))) * (ky < .22 ? .85 : 1.0); }
				else { // cam: perde, karanlik oda, yansima
					vec2 q3 = q2 + dir * .11 * yakin; float ku = abs(q3.x) / ph.x, fo = mix(0.0, sin(q3.x * (30.0 + 16.0 * r1) + sin(q3.y * 2.2 + r2 * 6.0) * .8), yakin); vec2 q4 = q2 + dir * 2.2 * yakin;
					vec3 pr = r1 < .55 ? vec3(.74, .70, .62) : (r1 < .70 ? vec3(.40, .31, .22) : (r1 < .82 ? vec3(.30, .33, .37) : (r1 < .92 ? vec3(.36, .13, .11) : vec3(.22, .30, .22)))), od = mix(vec3(.055, .045, .035), vec3(.030, .031, .032), r2) * (.6 + .8 * smoothstep(-1.4, 1.0, q4.y)); if (abs(q4.y - 1.1) < .05 && abs(q4.x) < .5 && yakin > .5) od *= 3.0;
					float tul = kapi || stil == 3 ? 0.0 : (r2 < .60 ? 1.0 : (r2 < .72 ? step(.25 * r1 * 3.0, ku) : 0.0)), kal = kapi || stil == 3 ? 0.0 : (r2 > .30 && r2 < .80 ? smoothstep(-.01, .01, ku - .60 - .25 * r1) : 0.0), sto = r2 > .86 && !kapi ? step(ph.y * (1.0 - 2.0 * r1 * .8), q3.y) : 0.0;
					if (kapi) tul = r1 < .5 ? .35 : 0.0; vec3 tl = vec3(.70, .69, .655) * (.44 + .08 * fo); od = mix(od, tl, tul * .82); od = mix(od, pr * (.44 + .16 * fo), kal); od = mix(od, vec3(.68, .66, .60) * .52, sto);
					ic = od; ir = .035; is = .80; vec2 dg = (texture(gurultu, vec2(q2.x + bi * 1.7, q2.y + fl * 2.3) / 9.0).rg - .5) * .022; nn = normalize(vec3(dg.x + (rk2 - .5) * .055, dg.y + (fract(rk2 * 57.0) - .5) * .045, 1.0));
					rad = yansi(reflect(-Vw, normalize(T * nn.x + vec3(0.0, nn.y, 0.0) + N)), N, T, p, gokyuzu_payi(wp.xz + N.xz * 1.6, py), px); rad.a *= m;
					float yan = step(1.0 - max(gece, hava.w * .30) * .52, r1 * .55 + h31(vec3(fl, bi, th * 13.0)) * .45 + .12); vec3 lk = r2 < .72 ? vec3(1.0, .66, .32) : (r2 < .92 ? vec3(1.0, .86, .66) : vec3(.55, .72, 1.0)); float ort2 = max(tul, max(kal, sto)); ie = (ort2 > .3 ? od * 2.0 : od * 14.0) * lk * yan * max(gece, hava.w * .30) * (.55 + .6 * r1) * (.75 + .25 * smoothstep(ph.y, -ph.y, abs(q2.y)));
				}
			}
			if (frs && q.y < -ph.y + 1.0) { // yere kadar inen pencerenin onunde cam korkuluk
				float ky2 = q.y + ph.y, k = max(kes(abs(ky2 - .97) - .025, px), kes(abs(ky2 - .06) - .02, px)); ic = mix(ic * .62 + vec3(.030, .040, .043), vec3(.52, .53, .54), k); ir = mix(.06, .35, k); rad.a *= 1.0 - .4 * k; ie *= .7;
			}
			// zemin katta demir parmaklik
			if (!kapi && !kepenk && fl < .5 && (stil == 1 || (stil == 0 && t3 < .72)) && ph.y > .4) {
				float s = abs(fract(q.x / .115 + .5) - .5) * .115, s2 = min(abs(q.y - .02), min(abs(q.y - ph.y + .10), abs(q.y + ph.y - .10))); if (stil == 1) s2 = abs(fract(q.y / .23 + .5) - .5) * .23; float k = max(kes(s - .008, px), kes(s2 - .010, px)); k = mix(k, .17, smoothstep(.02, .06, px)); vec3 dm = stil == 1 ? vec3(.030, .028, .026) : (t1 < .5 ? vec3(.62, .62, .60) : vec3(.03, .03, .032));
				vec2 q5 = q + dir * D * yakin + so * D; float g5 = max(kes(abs(fract(q5.x / .115 + .5) - .5) * .115 - .012, px + .004), 0.0); gl *= 1.0 - .55 * g5 * ince; ic = mix(ic, dm, k); ir = mix(ir, .5, k); is = mix(is, .4, k); rad.a *= 1.0 - k; ie *= 1.0 - k; gl = mix(gl, 1.0, k);
			}
			alb = mix(alb, ic, m); rg = mix(rg, ir, m); sp = mix(sp, is, m); nt = mix(nt, nn, m); em = ie * m; gol = mix(1.0, gl, m);
		}
	}
	if (stil == 3 && !alt && gol > .99) { float s = sin(p.x * 28.0); nt = normalize(vec3(s * .35 * yakin, 0.0, 1.0)); alb *= .90 + .10 * s * yakin; }
	// yagmur borusu ve duvardan gecen kablo
	if (sokak && !tasli && !kor && !alt && L > 4.0 && stil == 0 && (fl > .5 || !dukkan) && px < .14) {
		float bx = p.x - .24, b = abs(bx), m = kes(b - .052, px); alb *= 1.0 - .34 * smoothstep(.16, .05, abs(bx + clamp(so.x, -1.0, 1.0) * .05)) * (1.0 - m); vec3 bc = t2 < .5 ? vec3(.60, .60, .58) : (t2 < .8 ? vec3(.30, .30, .31) : vec3(.24, .14, .08)); float ek = kes(abs(fract(p.y / 2.0) - .5) * 2.0 - .04, px);
		alb = mix(alb, bc * (1.0 - .25 * ek), m); nt = mix(nt, normalize(vec3(bx / .052 * .95, 0.0, .5)), m); rg = mix(rg, .5, m);
	}
	if (sokak && !alt && stil < 2 && H < 16.0 && t1 > .35 && px < .05) { float ky = p.y - (dukkan ? zemH + .12 : 2.75) - .06 * sin(p.x * .9 + th * 9.0) - .03 * sin(p.x * 2.3), k = max(kes(abs(ky) - .010, px), kes(abs(ky + .05 + .02 * sin(p.x * 1.7)) - .007, px)); alb = mix(alb, vec3(.018), k * .9); alb *= 1.0 - .25 * smoothstep(.05, .0, abs(ky + .05)) * (1.0 - k); }
	if (alt) alb = mix(alb, vec3(.32, .30, .27) * (.8 + .4 * gb.r), .7);
	// yere yakin sicrama kiri
	float dip = smoothstep(.95, -.05, py + (gb.g - .5) * .9 + (ga.b - .5) * .4); alb = mix(alb, alb * vec3(.60, .56, .50), dip * (vitr ? .35 : .72));
	if (hava.x > .01) { float is = hava.x * mix(.30, 1.0, max(smoothstep(.42, .66, ga.g * .6 + gb.r * .4), smoothstep(1.1, .1, py))); alb *= 1.0 - .36 * is * (vitr ? .4 : 1.0); rg = mix(rg, rg * .55, is); } // yagmur duvari yer yer koyulastirir

	float pay = gokyuzu_payi(wp.xz + N.xz * 1.6, py);
	ALBEDO = alb; ROUGHNESS = rg; METALLIC = metal; SPECULAR = sp;
	if (rad.a > 0.0) RADIANCE = rad;
	EMISSION = em + alb * (sekme(pay) * 1.25 + sokak_isigi(wp.xz + N.xz * 1.6, py) * .85) * ao;
	AO = mix(.24, 1.0, pay) * ao * mix(.62, 1.0, smoothstep(-.1, 1.3, py)); AO_LIGHT_AFFECT = 0.0;
	nt.xy *= mix(.12, 1.0, yakin);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(T * nt.x + vec3(0.0, 1.0, 0.0) * nt.y + N * nt.z), 0.0)).xyz);
}
