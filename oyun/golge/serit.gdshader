shader_type spatial;
render_mode blend_mix, depth_draw_never, world_vertex_coords, cull_disabled;
#include "ortak.gdshaderinc"
// COLOR.a 1: yol cizgileri. UV.x enine (0..1), UV.y boyuna metre, COLOR.r tur: 0 duz, .5 kesik, 1 yaya gecidi; COLOR.g: 0 boya, .5 ray alti tas, 1 ray
// COLOR.a .35: spor sahasi ve oyun alani zemini: COLOR.r * 16 tur (0 kizil 1 mavi 2 yesil sert zemin, 3 suni cim, 4 kum, 5-7 yumusak oyun alani, 8 Masal Parki yolu, 9 granit yol, 10 kum rengi meydan; COLOR.b 0 ise boyu sinirsiz), COLOR.gb * 64 yari en ve boy, UV metre
// COLOR.a .5: yere cizilenler (yer.png, 4x4), COLOR.b * 16 kare no.   COLOR.a 0: havadaki kablo, COLOR.r * pi yonu, COLOR.b / 20 yaricapi, UV.x yani (-1, 1)
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform sampler2D yer : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 wp;
varying float tel;
void vertex() {
	vec3 g = CAMERA_POSITION_WORLD - VERTEX; float uz = max(length(g), .01); tel = 1.0;
	if (COLOR.a < .25) {
		vec3 y = vec3(cos(COLOR.r * PI), 0.0, sin(COLOR.r * PI)), e = cross(y, g / uz); float r = COLOR.b / 20.0, en = max(r, uz * .62 * 2.0 / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1])));
		VERTEX += e / max(length(e), .05) * UV.x * en; tel = r / en * smoothstep(420.0, 260.0, uz); NORMAL = vec3(0.0, 1.0, 0.0);
	} else VERTEX += g / uz * min((COLOR.a < .43 ? .012 : COLOR.a < .75 ? .02 : .03) + uz * (COLOR.a < .43 ? .0034 : .004), 1.5);
	wp = VERTEX;
}
void fragment() {
	float is = hava.x;
	if (COLOR.a < .25) { ALBEDO = vec3(.018); ROUGHNESS = .6; ALPHA = min(tel * 1.35, 1.0); }
	else if (COLOR.a < .43) {
		int t = int(COLOR.r * 16.0 + .5); vec2 q = abs(UV) - COLOR.gb * 64.0; if (COLOR.b < .002) q.y = -9.0; float kr = t > 4 && t < 8 ? 1.5 : 0.0; vec2 k2 = q + kr; float kd = length(max(k2, vec2(0.0))) + min(max(k2.x, k2.y), 0.0) - kr, kw = max(fwidth(UV.x) + fwidth(UV.y), .02);
		vec4 g1 = texture(gurultu, wp.xz / 2.3), g2 = texture(gurultu, wp.xz / .41), g3 = texture(gurultu, wp.xz / 19.0); vec3 c; float pz = .82;
		if (t == 3) { c = mix(vec3(.040, .125, .026), vec3(.054, .160, .034), smoothstep(-.03, .03, abs(fract(UV.y / 10.0) - .5) - .25)) * (.62 + .50 * g2.g + .28 * g3.r); pz = .93; }
		else if (t == 8) { // Masal Parki: bej kucuk tas, kizil serit, kenarda balik pulu; ortada kup desenli baklavalar
			float u = abs(UV.x), v = UV.y; vec2 k45 = vec2(UV.x + UV.y, UV.x - UV.y) * .7071 / .17; vec2 ks = fract(k45); float der = smoothstep(.0, .07 + kw * 4.0, min(min(ks.x, 1.0 - ks.x), min(ks.y, 1.0 - ks.y)));
			vec2 kn = floor(k45); float kr1 = fract(sin(dot(kn, vec2(12.99, 78.23))) * 43758.5); vec3 bej = mix(vec3(.60, .345, .165), vec3(.68, .43, .235), kr1); vec3 kiz = mix(vec3(.45, .088, .048), vec3(.53, .12, .068), kr1);
			c = bej; float w0 = mod(v + 4.0, 8.0) - 4.0, buy = step(abs(w0), 2.0); float w = buy > .5 ? w0 : abs(w0) - 4.0; vec2 ab = buy > .5 ? vec2(1.75, 1.60) : vec2(.86, .72); float s1 = UV.x / ab.x + w / ab.y, s2 = UV.x / ab.x - w / ab.y;
			if (max(abs(s1), abs(s2)) < 1.0) { vec2 l = vec2(s1, s2); if (buy > .5) l = (fract(vec2(s1, s2) + 1.0) - .5) * 2.0; vec2 al = abs(l); c = max(al.x, al.y) < .56 ? kiz : al.x > al.y ? (l.x > 0.0 ? vec3(.68, .60, .46) : vec3(.215, .20, .18)) : (l.y > 0.0 ? vec3(.38, .35, .31) : vec3(.29, .27, .24)); }
			if (u > 2.38) c = kiz; if (u > 2.86) c = vec3(.66, .58, .44);
			if (u > 3.0) { vec2 p = vec2(u - 3.5, 0.0); float a = 9.0; for (int i = -1; i <= 1; i++) { float cv = (floor(v / .56) + .5 + float(i)) * .56; a = min(a, abs(length(vec2(p.x, v - cv)) - .40)); } float a2 = 9.0; for (int i = -1; i <= 1; i++) { float cv = (floor(v / .56) + 1.0 + float(i)) * .56; a2 = min(a2, abs(length(vec2(p.x * 1.6, v - cv)) - .20)); } c = mix(vec3(.60, .54, .43), vec3(.265, .245, .215), smoothstep(.10 + kw, .10 - kw, a)); c = mix(c, vec3(.40, .37, .325), smoothstep(.07 + kw, .07 - kw, a2)); der = 1.0; }
			c *= mix(.62, 1.0, mix(der, .9, smoothstep(.02, .10, kw))) * (.80 + .28 * g1.g + .14 * g3.r); pz = .70;
		} else if (t == 9) { // granit plaka, 6 m'de bir koyu bant
			vec2 pl = vec2(UV.x / .60, UV.y / .30); pl.x += .5 * mod(floor(pl.y), 2.0); vec2 f = fract(pl); float der = smoothstep(.0, .035 + kw * 1.2, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y) * .5)); float r1 = fract(sin(dot(floor(pl), vec2(12.99, 78.23))) * 43758.5);
			c = mix(vec3(.33, .285, .235), vec3(.41, .36, .30), r1); float b = min(abs(mod(UV.y, 6.0) - 3.0), abs(abs(UV.x) - (COLOR.g * 64.0 - .55))); c = mix(vec3(.105, .097, .088) * (.8 + .4 * r1), c, smoothstep(.30 - kw, .30 + kw, b)); c *= mix(.70, 1.0, mix(der, .92, smoothstep(.02, .10, kw))) * (.84 + .22 * g1.g + .12 * g3.r); pz = .52;
		} else if (t == 10) { c = mix(vec3(.62, .42, .215), vec3(.70, .49, .27), g3.r) * (.80 + .26 * g2.g + .10 * g1.b); vec2 f = abs(fract(UV / 4.0) - .5) * 4.0; c *= 1.0 - .35 * smoothstep(.02 + kw, .0, 2.0 - max(f.x, f.y)); pz = .85; }
		else if (t == 4) { c = vec3(.50, .40, .27) * (.62 + .36 * g1.g + .30 * g2.r); pz = .97; }
		else {
			int k = t > 4 ? t - 5 : t; vec3 A = k == 0 ? vec3(.30, .070, .042) : k == 1 ? vec3(.035, .115, .27) : vec3(.040, .165, .075), B = k == 0 ? vec3(.055, .17, .085) : k == 1 ? vec3(.24, .075, .045) : vec3(.27, .075, .045); c = A;
			if (t > 4) { // dokme kaucuk: benekli, icinde baska renk daireler
				vec2 u = UV; float d = min(min(length(u - vec2(-1.9, 2.1)) - 1.5, length(u - vec2(1.6, -3.0)) - 1.15), length(u - vec2(-.4, -5.2)) - .8); c = mix(c, k == 1 ? vec3(.52, .33, .05) : vec3(.045, .15, .33), smoothstep(kw, -kw, d));
				c = mix(c, vec3(.045), step(.66, g2.b) * .55 * smoothstep(.25, .05, kw)); c *= .80 + .32 * g1.g; pz = .9;
			} else { c = mix(c, B, smoothstep(-kw, kw, kd + 1.05)); c *= .74 + .26 * g1.g + .22 * g3.r; c = mix(c, vec3(.16, .15, .14), smoothstep(.60, .78, g3.g * .6 + g1.b * .4) * .42); pz = .72; } // asinmis akrilik boya
		}
		ALBEDO = c * (1.0 - .30 * is); ROUGHNESS = mix(pz, .16, is * (t == 3 || t == 4 ? .35 : .75)); ALPHA = smoothstep(kw, -kw, kd); EMISSION = ALBEDO * sokak_isigi(wp.xz, 0.0);
	}
	else if (COLOR.a < .75) {
		int n = int(COLOR.b * 16.0 + .5); vec2 k = vec2(float(n % 4), float(n / 4)), dx = dFdx(UV) * .25, dy = dFdy(UV) * .25; vec4 t = textureGrad(yer, (k + clamp(UV, .004, .996)) * .25, dx, dy);
		bool dem = n < 3 || n == 15; ALBEDO = t.rgb * (dem ? .80 : .92); ALPHA = t.a; ROUGHNESS = dem ? .52 : n == 8 ? .42 : .75; METALLIC = dem ? .25 : 0.0;
		ROUGHNESS = mix(ROUGHNESS, .12, is * .8); ALBEDO *= 1.0 - .35 * is; EMISSION = ALBEDO * sokak_isigi(wp.xz, 0.0);
	} else {
		float a = 1.0, w = fwidth(UV.y);
		if (COLOR.r > .75) { float s = abs(fract(UV.x) - .5) * 2.0; a = smoothstep(.52 + fwidth(UV.x) * 2.0, .48, s); }
		else if (COLOR.r > .25) { bool oy = COLOR.r < .43; float t = oy ? 18.0 : 8.0, s = abs(fract(UV.y / t) - .5) * t; a = clamp(((oy ? 3.0 : 1.6) - s) / max(w, .02) + .5, 0.0, 1.0); } // otoyolda 6 m dolu 12 m bos
		vec4 g1 = texture(gurultu, wp.xz / 3.1), g2 = texture(gurultu, wp.xz / .9), g3 = texture(gurultu, wp.xz / 23.0); float e = g1.g * .34 + g2.b * .30 + texture(gurultu, wp.xz / .23).g * .36; // ince ince asinir
		float yen = smoothstep(.35, .65, g3.r); // boya kimi yerde yeni, kimi yerde silinmis
		ALBEDO = mix(vec3(.50, .49, .46), vec3(.66, .65, .61), yen) * (.86 + .28 * g2.g); ROUGHNESS = mix(.7, .2, is * .7);
		ALPHA = a * smoothstep(mix(.41, .27, yen), mix(.54, .40, yen), e) * mix(.74, .93, yen);
		if (COLOR.g > .75) { ALBEDO = vec3(.34, .31, .29); METALLIC = .8; ROUGHNESS = .32; ALPHA = 1.0; }
		else if (COLOR.g > .25) { // tas yatak ve traversler
			float t = smoothstep(.13, .10, abs(fract(UV.y / .6) - .5) * .6) * step(abs(UV.x - .5), .37) * smoothstep(.25, .08, w);
			ALBEDO = mix(vec3(.21, .185, .16) * (.6 + e * .8), vec3(.36, .34, .31), t); ROUGHNESS = .95; ALPHA = smoothstep(.5, .43 - (e - .5) * .12, abs(UV.x - .5));
		}
		ALBEDO *= 1.0 - .25 * is; EMISSION = ALBEDO * sokak_isigi(wp.xz, 0.0);
	}
	if (hava.y > .01 && COLOR.a > .25) ALPHA *= 1.0 - smoothstep(.10, .75, hava.y * (.62 + .75 * texture(gurultu, wp.xz / 11.0).r)); // kar cizgileri orter
}
