shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, world_vertex_coords;
#include "ortak.gdshaderinc"
#include "yol.gdshaderinc"
// Tramvay hatti (araclar/20_tram.mjs). CUSTOM0.r * 255 = tur * 16 + bayrak, g: hattin yonu / pi
// tur: 0 yapay cim 1 yola gomulu 2 yaya gecidi 3 durak (kirmizi parke) 4 alcak duvar 5 peron ustu 6 peron yani 7 yesil boyali metal 8 duz beton
// yatakta UV: ray ekseninden yana (m, sagda arti), boyuna (m).  UV2: karsi rayin yeri, en yakin gecide uzaklik
// bayrak 1: rayi ayrica cizilir, 2: peron solda (ada); peronda 1: kirmizi karo, 2: iki yanindan da binilir
uniform sampler2D cim : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // 1.5 m
uniform sampler2D cim_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tas : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // 2 m
uniform sampler2D tas_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D karo : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // 1.98 m
uniform sampler2D karo_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sari : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // .8 m
uniform sampler2D sari_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kilit : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // 1.8 m
uniform sampler2D kilit_n : filter_linear_mipmap_anisotropic, repeat_enable;

// ince seridin piksele dusen payi: yakinda keskin, uzakta iki piksele yayilir (noktalanmasin)
float ince(float x, float g, float pu) { return mix(clamp((g - x) / pu + .5, 0.0, 1.0), 2.0 * g / pu * max(0.0, 1.0 - x / pu), smoothstep(g * 1.4, g * 2.8, pu)); }
varying vec3 wp;
varying vec3 wn;
varying flat vec4 rk;

void vertex() {
	rk = CUSTOM0; int tur = int(CUSTOM0.r * 255.0 + .5) >> 4;
	if ((tur == 1 || tur == 2) && !IN_SHADOW_PASS) { vec3 g = CAMERA_POSITION_WORLD - VERTEX; float uz = max(length(g), .01); VERTEX += g / uz * min(.02 + uz * .004, 1.5); } // yolla ayni duzlemde: titremesin
	wp = VERTEX; wn = NORMAL;
}

void fragment() {
	int kod = int(rk.r * 255.0 + .5), tur = kod >> 4; bool b1 = (kod & 1) != 0, b2 = (kod & 2) != 0;
	float u = UV.x, s = UV.y, an = rk.g * PI; vec2 P = wp.xz, dx = dFdx(P), dy = dFdy(P), t = vec2(cos(an), sin(an)); float px = max(length(dx), length(dy)), uzk = smoothstep(.030, .26, px) * .94, pu = max(fwidth(u), .0005);
	vec3 N0 = normalize(wn); vec4 g = texture(gurultu, P / 23.0), gi = texture(gurultu, P / 5.3), gb = texture(gurultu, P / 131.0);
	Yuz y = Yuz(vec3(0.0), vec3(0.0), 0.0); float metal = 0.0, sp = .35, acik = 0.0, emici = 0.0, cukur = .2, pay = 1.0; vec3 nw = N0; bool yatay = N0.y > .6;
	if (tur <= 3 || tur == 8) {
		float x = abs(abs(u) - .7525), ic = .7525 - abs(u), kirli = smoothstep(16.0, 1.0, UV2.y + (g.g - .5) * 7.0); // x: ray basinin ortasina uzaklik, ic: rayin ic yani arti
		float cy = 0.0, ty = 0.0, by = 0.0, ay = 0.0, ky = 0.0; // cim, tugla, beton, asfalt, kilit
		if (tur == 0) cy = 1.0; else if (tur == 1) ay = 1.0; else if (tur == 2) ky = 1.0; else if (tur == 8) by = 1.0;
		else { float yn = b2 ? -u : u; ty = clamp((yn + .80) / pu + .5, 0.0, 1.0); cy = 1.0 - ty; } // durakta tugla: raylarin arasi ve peron yani
		if (cy > .003) { // yapay cim: 2 m'lik rulolar, ray arasinda ve gecit dibinde yipranmis
			float ru = floor((dot(P, vec2(-t.y, t.x)) + 40000.0) / 2.0), rn = h21(vec2(ru, floor((dot(P, t) + 40000.0) / 25.0))); float asin = clamp(smoothstep(.44, .70, g.r * .55 + gi.g * .45 + (abs(u) < .70 ? .08 : 0.0)) * .70 + kirli * (.45 + .5 * gi.r) + smoothstep(.12, .0, x) * .25, 0.0, .92);
			vec3 k = mix(vec3(.60, .62, .56), vec3(.86, .74, .80), rn) * (.66 + .34 * g.g + .20 * gb.r); k = mix(k, vec3(.92, .66, .96) * (.55 + .4 * gi.b), asin * .60);
			ekle(cim, cim_n, P, dx, dy, t, 1.5, 0.0, cy * (1.0 - asin * .62), k, uzk, 1.0, y); ekle(beton, beton_n, P, dx, dy, vec2(.8, .6), 2.0, .2, cy * asin * .62, vec3(.80, .66, .47) * (.58 + .5 * gi.g), uzk, .8, y); emici = max(emici, cy);
		}
		if (ty > .003) { float kum = smoothstep(.45, .70, g.g * .5 + gi.r * .5); ekle(tas, tas_n, P, dx, dy, t, 2.0, 0.0, ty, mix(vec3(.86, .88, .86), vec3(1.0, 1.12, 1.14), kum) * (.74 + .30 * g.r + .10 * gb.g), uzk, 1.0, y); emici = max(emici, ty * .35); }
		if (ky > .003) { ekle(kilit, kilit_n, P, dx, dy, t, 1.8, 0.0, ky, vec3(1.06, .86, .76) * (.74 + .32 * gi.g), uzk, 1.0, y); cukur = .3; }
		if (ay > .003) { asfalt_ciz(P, dx, dy, px, 3.0, 6.0, t, .55, 0.0, ay * .999, y); float dk = abs(abs(u) - 1.18); y.c *= mix(1.0, .55, cizgi(dk, .012, pu) * ay); y.c *= mix(1.0, .84, smoothstep(1.18, 1.10, abs(u)) * ay); acik = .8; }
		if (by > .003) { float ek = cizgi(abs(fract(s / 4.0) - .5) * 4.0 - 2.0, .008, max(fwidth(s), .001)); ekle(beton, beton_n, P, dx, dy, t, 3.0, .13, by, vec3(1.10, 1.04, .92) * (.70 + .30 * gi.g + .16 * g.r) * (1.0 - .5 * ek) * mix(1.0, .62, smoothstep(.55, .75, g.b) * smoothstep(.72, .1, abs(u))), uzk, .8, y); }
		if (!b1) { // ray: parlak bas, yanlarinda koyu yuz ve teker olugu
			float oluk = ince(abs(ic - .0575), .047, pu), dis = ince(abs(ic + .050), .020, pu), bas = min(ince(x, .035, pu) * 1.25, 1.0), par = mix(smoothstep(.030, .012, x + (gi.b - .5) * .008), .62, smoothstep(.02, .07, pu));
			float ot = tur == 0 ? smoothstep(.40, .62, gi.g) : 0.0; y.c *= 1.0 - (.74 - .45 * ot) * oluk - (.55 - .35 * ot) * dis; y.r = mix(y.r, .8, max(oluk, dis));
			y.c = mix(y.c, mix(vec3(.105, .075, .058), vec3(.50, .49, .48), par), bas); y.r = mix(y.r, mix(.62, .20, par), bas); metal = bas * mix(.25, .92, par); y.n *= 1.0 - bas; y.n += vec3(-t.y, 0.0, t.x) * (sign(u) * sign(-ic)) * smoothstep(.022, .036, x) * bas * .5; emici *= 1.0 - bas; acik = max(acik, smoothstep(.14, .05, x)); sp = mix(sp, .6, bas);
		}
	} else if (tur == 4) { // alcak beton duvar
		vec2 Q = vec2(s, u); vec2 qx = dFdx(Q), qy = dFdy(Q); float lek = g.r * .6 + gi.g * .4, ek = cizgi(abs(fract(s / 6.0) - .5) * 6.0 - 3.0, .010, max(fwidth(s), .001)); vec3 k = vec3(1.12, 1.07, .97) * (.70 + .36 * lek) * (1.0 - .45 * ek); if (!yatay) k *= .62 + .38 * smoothstep(.0, .24, u + (gi.r - .5) * .16);
		Yuz z = Yuz(vec3(0.0), vec3(0.0), 0.0); ekle(beton, beton_n, Q, qx, qy, vec2(1.0, 0.0), 2.2, .13, 1.0, k, uzk, .7, z); y.c = z.c; y.r = z.r; y.n = yatay ? vec3(t.x, 0.0, t.y) * z.n.x : vec3(0.0, z.n.z, 0.0) + cross(vec3(0.0, 1.0, 0.0), N0) * z.n.x; cukur = 0.0;
	} else if (tur == 5) { // peron: karo, hatta yakin sari kabartma serit, koyu kenar tasi
		float en = UV2.x, d = b2 ? min(u, en - u) : u; vec2 Q = vec2(s, u); vec3 rkp = b1 ? vec3(.60, .33, .235) : mix(vec3(1.0, .95, .84), vec3(.90, .92, .93), step(.5, rk.b)) * .92; float ss = cizgi(d - .48, .20, pu), ke = cizgi(d - .022, .022, pu), kir = smoothstep(.52, .74, g.g * .6 + gi.r * .4);
		vec2 qx = dFdx(Q), qy = dFdy(Q); Yuz z = Yuz(vec3(0.0), vec3(0.0), 0.0); ekle(karo, karo_n, Q, qx, qy, vec2(1.0, 0.0), 1.98, 0.0, 1.0 - ss, rkp * (.80 + .20 * gi.g) * mix(1.0, .72, kir), uzk, .8, z); ekle(sari, sari_n, Q, qx, qy, vec2(1.0, 0.0), .8, 0.0, ss, vec3(1.0) * (.78 + .26 * gi.g) * mix(1.0, .70, kir), uzk, 1.0, z);
		z.c = mix(z.c, vec3(.035, .036, .038), ke); y.c = z.c; y.r = z.r; y.n = vec3(t.x, 0.0, t.y) * z.n.x; y.n = vec3(0.0); vec2 bo = normalize(vec2(-N0.z, N0.x) + 1e-5); vec3 Tu = normalize(dFdx(wp) * qy.y - dFdy(wp) * qx.y + 1e-6), Tv = normalize(dFdy(wp) * qx.x - dFdx(wp) * qy.x + 1e-6); float yn = sign(qx.x * qy.y - qx.y * qy.x); y.n = (Tu * z.n.x + Tv * z.n.z) * yn; acik = .7 * smoothstep(.30, .6, gi.r); cukur = .15;
	} else if (tur == 6) { // peronun yan yuzu
		vec2 Q = vec2(s, u), qx = dFdx(Q), qy = dFdy(Q); vec3 rkp = b1 ? vec3(.50, .25, .17) : vec3(.92, .84, .68); Yuz z = Yuz(vec3(0.0), vec3(0.0), 0.0); ekle(karo, karo_n, Q, qx, qy, vec2(1.0, 0.0), 1.98, 0.0, 1.0, rkp * (.72 + .28 * gi.g) * (1.0 - .45 * smoothstep(.10, .36, u + (gi.r - .5) * .2)) * mix(1.0, .55, UV2.x), uzk, .6, z); y.c = z.c * mix(vec3(1.0), vec3(.10), cizgi(u - .02, .02, pu)); y.r = z.r; pay = mix(1.0, .55, UV2.x); cukur = 0.0;
	} else { // boyali cit direkleri
		y.c = vec3(.018, .115, .070) * (.80 + .3 * gi.g); y.r = .45; sp = .5; cukur = 0.0;
	}
	nw = normalize(N0 + y.n * smoothstep(.14, .0, px * .35)); vec3 c = y.c; float r = y.r;
	if (hava.x + hava.y > .01) islat(P, px, yatay ? cukur : 0.0, acik, emici, 1.0, c, r, nw, sp);
	float gp = gokyuzu_payi(P, 0.0) * pay; ALBEDO = c; ROUGHNESS = clamp(r, .04, 1.0); METALLIC = metal * (1.0 - hava.y * (1.0 - acik)); SPECULAR = sp; AO = mix(.20, 1.0, gp); AO_LIGHT_AFFECT = .12;
	EMISSION = c * (1.0 - metal * .5) * (sekme(gp) + sokak_isigi(P, 0.0) * (yatay ? 1.0 : .7)); NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
