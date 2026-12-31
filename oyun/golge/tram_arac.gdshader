shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "tram_arac_ortak.gdshaderinc"
// Tramvay aracinin opak parcalari. COLOR.a * 8: 0 boya, 1 duz dis, 2 ic, 3 lamba, 4 isikli tabela, 5 koruk
uniform sampler2D pano : source_color, filter_linear_mipmap_anisotropic, repeat_disable; // tram_pano.png: yon yazilari
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform bool uzak = false; // uzak model: cam da bu agda
varying vec3 wp;
varying vec3 yp;
varying flat float tr;
varying flat vec3 vr;
void vertex() { tr = COLOR.a * 8.0; vr = COLOR.rgb; oynat(CUSTOM0, VERTEX, NORMAL); yp = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	int t = int(tr + .5); vec2 dx = dFdx(UV), dy = dFdy(UV); vec3 c, em = vec3(0.0), wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), V = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); float r = .5, m = 0.0, sp = .5, parl = 0.0, ic = 0.0, ao = 1.0; vec3 icr = IC_ISIK * kp.z * mix(.10, .62, gece); bool on_ = FRONT_FACING;
	vec4 g = texture(gurultu, vec2(yp.z * .19 + oz.y * .37, yp.y * .27 + yp.x * .13));
	if (t == 0) {
		int p = int(vr.r * 4.0 + .5); vec4 k = kaplama(p, UV, dx, dy); float cam = smoothstep(.38, .12, k.a), plas = smoothstep(.86, .62, k.a) * (1.0 - cam);
		if (!uzak && k.a < .22) discard;
		if (!on_) { c = vec3(.60, .575, .50); r = .5; ic = 1.0; if (yp.y > 2.2) c *= .9; if (yp.y < .36 || yp.y > 2.92) { c = vec3(.02); r = .9; icr = vec3(0.0); } }
		else {
			c = k.rgb; r = mix(.27, .16, plas); parl = 1.0; bool sag = vr.g > .5; vec4 y = vec4(0.0); // yazilar: disaridan bakana duz okunur
			if (oz.x < .5) {
				if (p == 0) { vec2 b = vec2(1.04, .52), u = vec2(sag ? 4.80 - UV.x : UV.x - 3.76, 1.50 - UV.y) / b; y = yazi(vec4(0.0, 3584.0, 256.0, 128.0), u, b, dx, dy);
					b = vec2(.062, .072); u = vec2(sag ? 1.13 - UV.x : UV.x - .76, .849 - UV.y) / b; int i = int(floor(u.x)); if (i >= 0 && i < 6 && i != 3) { int no = int(oz.y + .5), h = i == 0 ? 10 : i == 1 ? no / 10 : i == 2 ? no % 10 : i == 4 ? 11 : (mod(floor(oz.w / 8.0), 2.0) > .5 ? 2 : 1); y = yazi(vec4(512.0 + float(h) * 64.0, 3584.0, 64.0, 64.0), vec2(fract(u.x), u.y), b, dx, dy); } }
				else if (p == 2) { vec2 b = vec2(.66, .33), u = vec2(1.53 - UV.x, 1.31 - UV.y) / b; y = yazi(vec4(256.0, 3584.0, 256.0, 128.0), u, b, dx, dy); }
			} else if (p < 2) { bool bel = oz.x > 4.5 && oz.x < 5.5; float w = p == 1 ? (bel ? 1.5 : 3.55) : (bel ? 1.4 : 3.1), o = p == 1 ? 3.65 : 4.45, y1 = bel ? 1.27 : .955; vec2 b = vec2(w, w / 3.5), u = vec2((sag ? o - UV.x : UV.x - o) / w + .5, (y1 - UV.y) / b.y + .5); y = yazi(vec4(3200.0, oz.x * 512.0 + (p == 1 ? 0.0 : 256.0), 896.0, 256.0), u, b, dx, dy); }
			c = mix(c, y.rgb, y.a);
			if (cam > 0.0) { vec3 cc = vec3(.010, .012, .014) + vec3(.10, .095, .085) * smoothstep(1.9, 2.6, UV.y) * .25; c = mix(c, cc, cam); r = mix(r, .05, cam); sp = mix(sp, .8, cam); em += cam * icr * vec3(.62, .58, .50) * (.55 + .45 * smoothstep(1.2, 2.5, UV.y)) * (p == 2 ? .12 : 1.0) * (.7 + .6 * h11(floor(UV.x * 1.7) + oz.y)); }
			float tz = smoothstep(1.1, .10, UV.y + (g.g - .5) * .6) * .30 * mix(1.0, .3, hava.x) * (1.0 - cam); c = mix(c, vec3(.30, .255, .195), tz); r = mix(r, .7, tz * .8); parl *= 1.0 - tz; ao = mix(.55, 1.0, smoothstep(.10, .60, UV.y));
		}
	} else if (t == 1) { c = pow(vr, vec3(2.2)) * (.90 + .2 * g.g); r = UV.x; m = UV.y; parl = m > .3 ? .5 : .15; ao = mix(.45, 1.0, smoothstep(.05, .75, yp.y)); if (yp.y > 3.2) c = mix(c, c * vec3(.80, .74, .66), g.r * .5); }
	else if (t == 2) { c = pow(vr, vec3(2.2)); r = UV.x; m = UV.y; ic = 1.0; if (vr.b > vr.r + .2 && r > .8) c *= mix(1.0, 1.9, step(.72, h31(floor(yp * 46.0)))); }
	else if (t == 3) {
		int no = int(vr.r * 16.0 + .5); int bay = int(oz.w + .5); float d = length(UV), g2 = max(gece, hava.w * .6);
		if (no == 0) { c = vec3(.42, .43, .44) * (.55 + .6 * abs(sin(UV.x * 9.0)) * smoothstep(1.0, .2, d)); m = .5; r = .08; parl = 1.0; if ((bay & 1) > 0) em = vec3(1.0, .94, .80) * mix(.12, 7.0, g2) * (.35 + smoothstep(.95, .1, d)); }
		else if (no < 3) { c = vec3(.22, .010, .008); r = .12; parl = .8; if ((bay & 2) > 0) em = vec3(1.0, .035, .015) * ((bay & 4) > 0 ? 4.5 : mix(.7, 2.2, g2)) * (.4 + .6 * smoothstep(1.0, .3, d)); }
		else if (no == 5) { c = vec3(.80); r = .4; em = vec3(1.0, .95, .84) * kp.z * mix(.55, 1.7, gece) * smoothstep(1.0, .8, abs(UV.x)) * smoothstep(1.0, .93, abs(UV.y)); }
		else { float a = yp.x > 0.0 ? kp.y : kp.x; c = vec3(.25, .03, .02); r = .3; em = vec3(1.0, .10, .03) * (a > .02 && a < .98 ? step(.5, fract(TIME * 2.6)) * 3.0 : 0.0); }
	} else if (t == 4) {
		c = vec3(.006); r = .25; if (oz.z > -.5 && on_) { vec3 k = vec3(1.0, .40, .035); float a = 0.0;
			if (vr.r < .25) { int n = int(oz.z + .5); vec2 b = vec2(.25, .03125); a = textureGrad(pano, (vec2(float(n % 4), float(n / 4)) + clamp(UV, .004, .996)) * b, dx * b, dy * b).r; }
			else { int no = int(oz.y + .5), i = UV.x < .5 ? no / 10 : no % 10; vec2 u = vec2(fract(UV.x * 2.0), UV.y), s = 64.0 / vec2(4096.0, 512.0); a = textureGrad(kap, vec3((vec2(512.0 + float(i) * 64.0, 0.0) + clamp(u, .02, .98) * 64.0) / vec2(4096.0, 512.0), 7.0), dx * vec2(2.0, 1.0) * s, dy * vec2(2.0, 1.0) * s).a; }
			vec2 nk = abs(fract(UV * (vr.r < .25 ? vec2(120.0, 15.0) : vec2(24.0, 14.0))) - .5); float ny = 1.0 - smoothstep(.30, .48, max(nk.x, nk.y)) * smoothstep(.030, .004, max(fwidth(UV.x), fwidth(UV.y)) * .5); em = k * a * ny * mix(2.6, 2.0, gece); } }
	else { c = vec3(.012, .0125, .0135); r = .80; ic = on_ ? 0.0 : 1.0; ao = .7; }
	float pay = gokyuzu_payi(wp.xz, max(yp.y, .5)); SPECULAR = sp;
	if (ic > .5) { AO = .34 * mix(.5, 1.0, pay); AO_LIGHT_AFFECT = 0.0; EMISSION = em + c * (icr * (.75 + .25 * wn.y) + sekme(pay) * .5 + gunes_isik.rgb * .035 * (1.0 - gece) + sokak_isigi(wp.xz, 1.0) * .25); SPECULAR = .25; RADIANCE = vec4(0.0, 0.0, 0.0, .8); }
	else {
		if (on_ && hava.x + hava.y > .01 && t != 3 && t != 4) hava_yuz(wn, t == 0 ? .05 : .35, g.b, c, r, m);
		if (parl > .04) RADIANCE = cevre(reflect(-V, wn), pay, wp); AO = ao * mix(.30, 1.0, pay); AO_LIGHT_AFFECT = .1; EMISSION = em + c * (sekme(pay) + sokak_isigi(wp.xz, yp.y) * (.45 + .55 * max(wn.y, 0.0))) * (1.0 - m * .6);
	}
	ALBEDO = c; ROUGHNESS = r; METALLIC = m;
}
