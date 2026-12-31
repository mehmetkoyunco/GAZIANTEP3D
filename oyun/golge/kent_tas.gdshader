shader_type spatial;
render_mode world_vertex_coords;
#include "ortak.gdshaderinc"
// Tek tek modellenen buyuk yapilarin tas, kursun, kafes, cini, altin yuzeyleri (araclar/kent_*.mjs)
// CUSTOM0: x tur, y ayar, z isigin rengi (0 sicak, 1 notr), w bos. CUSTOM1: rgb renk, a gece projektoru. UV: metre
// tur: 0 kesme tas, 1 kursun kaplama (UV.x dilim no), 2 kafesli pencere, 3 ahsap kanat, 4 cini, 5 altin, 6 mermer doseme, 7 pencereli kusak (UV.x pencere no, UV.y 0..1), 8 yivli govde, 9 isikli yazi/serit, 10 duz boya, 11 su, 12 yazi kusagi, 13 fiskiye, 14 kapitone levha, 15 stat kabugu (kirik levhalar: saga bakan yuzu kirmizi), 16 tribun koltuklari, 17 futbol sahasi (UV: orta noktadan metre), 18 dikey citali cephe (UV.x m; altta y ayari 1/10 m dis dis)
global uniform float trafik_saat;
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying vec3 Nw;
varying flat vec4 k0;
varying vec4 k1;

void vertex() { wp = VERTEX; Nw = NORMAL; k0 = CUSTOM0 * 255.0; k1 = CUSTOM1; }

float kes(float d, float px) { return clamp(.5 - d / px, 0.0, 1.0); }

void fragment() {
	int tur = int(k0.x + .5); float ay = k0.y, isik = k1.a, px = max(max(fwidth(UV.x), fwidth(UV.y)), .001), rg = .82, sp = .3, met = 0.0, ao = 1.0; vec3 c = pow(k1.rgb, vec3(2.2)), N = normalize(Nw), em = vec3(0.0), T = normalize(cross(vec3(0.0, 1.0, 0.0), N) + vec3(1e-4, 0.0, 0.0)); vec2 nt = vec2(0.0);
	float yat = smoothstep(.6, .9, abs(N.y)); vec2 g2 = mix(vec2(wp.x + wp.z, wp.y), wp.xz, yat); float gb = texture(gurultu, g2 / 6.1).g, gi = texture(gurultu, g2 * vec2(.9, .12)).r; vec3 fr = mix(vec3(1.0, .70, .34), vec3(.80, .86, 1.0), k0.z);
	if (tur == 0 || tur == 6 || tur == 8) {
		vec2 z = tur == 6 ? vec2(1.2, 1.2) : vec2(ay > .5 ? ay * .1 : 1.1, .48), q = UV / z; if (tur == 0) q.x += .5 * mod(floor(q.y), 2.0); vec2 e = (.5 - abs(fract(q) - .5)) * z; float ks = 1.0 - smoothstep(.04, .22, px), dz = smoothstep(.010 + px * .5, .003, min(e.x, tur == 8 ? 9.0 : e.y)) * ks, lv = h21(floor(q) + 3.0);
		if (tur == 8) { dz = smoothstep(.012 + px * .5, .003, e.y) * ks * .5; float f = fract(UV.x) - .5; ao *= 1.0 - .42 * smoothstep(.30, .5, abs(f)) * (1.0 - smoothstep(.10, .5, fwidth(UV.x))); nt.x = f * 1.1 * (1.0 - smoothstep(.10, .5, fwidth(UV.x))); lv = h11(floor(q.y) * 3.1); }
		c *= (.93 + .10 * lv * ks + .035 * (1.0 - ks) + .10 * (gb - .5)) * (1.0 - (tur == 6 ? .30 : .24) * dz) * (1.0 - .10 * smoothstep(.5, .8, gi) * (1.0 - yat)); if (tur == 6) { rg = mix(.24, .40, gb); sp = .5; }
	} else if (tur == 1) { float f = fract(UV.x), k = smoothstep(.10, .5, fwidth(UV.x)), s = smoothstep(.40, .5, abs(f - .5)); nt.x = (f - .5) * .5 * s * (1.0 - k) * 2.0; c *= (.90 + .22 * gb) * (1.0 - .20 * s * (1.0 - k)) * (1.0 - .12 * smoothstep(.03 + px, .0, abs(fract(UV.y / 1.6) - .5) * 1.6)); rg = .52; met = .25; sp = .5; }
	else if (tur == 2) { // kafes: sekiz kollu orgu, arkasi cam; gece icerden sari
		vec2 q = UV / .34, f = fract(q) - .5; float a = abs(length(f) - .33), b = min(abs(abs(f.x) - abs(f.y)) * .707, min(.5 - abs(f.x), .5 - abs(f.y))), k = 1.0 - smoothstep(.10, .5, fwidth(q.y)), m = mix(.52, 1.0 - kes(min(a, b) - .055, fwidth(q.y)), k); // m: bosluk
		em = vec3(1.0, .74, .34) * m * gece * .62 * (.75 + .5 * smoothstep(4.0, 0.0, mod(UV.y, 6.0))); c = mix(c, vec3(.055, .060, .060), m); rg = mix(.8, .15, m); isik *= 1.0 - m; ao *= 1.0 - .2 * m; }
	else if (tur == 3) { vec2 z = vec2(.74, .92), e = (.5 - abs(fract(UV / z) - .5)) * z; float d = min(e.x, e.y), kf = kes(d - .07, px), g = kes(abs(d - .10) - .012, px); c = mix(vec3(.30, .155, .06), vec3(.19, .095, .035), kf) * (.8 + .45 * texture(gurultu, UV * vec2(2.2, .22)).r); vec2 r = (fract(UV / z) - .5) * z; float s = kes(abs(length(r) - .16) - .012, px); c = mix(c, vec3(.55, .38, .14), max(g, s) * .8); met = max(g, s) * .7; rg = .45; }
	else if (tur == 4) { vec2 q = UV / 1.0, f = fract(q) - .5; float r = length(f), an = atan(f.y, f.x), y = .30 + .09 * cos(an * 8.0), k = 1.0 - smoothstep(.1, .5, fwidth(q.x)); vec3 t = mix(vec3(.02, .15, .16), vec3(.62, .60, .50), kes(abs(r - y) - .022, px)); t = mix(t, vec3(.60, .42, .12), kes(r - .10, px)); t = mix(t, vec3(.03, .25, .27), step(y, r) * step(.5, fract(an * 4.0 / PI + r * 6.0)) * .7); c = mix(vec3(.10, .20, .19), t, k); rg = .22; sp = .6; }
	else if (tur == 5) { met = .95; rg = .28; c *= .9 + .2 * gb; isik = max(isik, .5); }
	else if (tur == 7) { // pencereli kusak
		vec2 f = vec2(fract(UV.x) - .5, UV.y); float fw = max(fwidth(UV.x), .001), ku = .17 + .12 * step(1.5, ay), yy = .70, d = f.y > yy ? length(vec2(f.x, (f.y - yy) * .8)) - ku : abs(f.x) - ku; d = max(d, .14 - f.y); float m = kes(d, max(fw, .004)), cr = kes(abs(d - .055) - .028, max(fw, .004)); c *= .95 + .1 * gb; c = mix(c, c * 1.08, cr); c = mix(c, vec3(.05, .055, .06), m); em = vec3(1.0, .74, .36) * m * gece * .75; rg = mix(.8, .14, m); isik *= 1.0 - m; ao *= 1.0 - .25 * kes(abs(d) - .03, max(fw, .004)); }
	else if (tur == 9) { em = c * (.35 + 3.2 * gece); c *= .6; rg = .4; }
	else if (tur == 10) { c *= .96 + .08 * gb; rg = ay > .5 ? ay * .01 : .6; }
	else if (tur == 11) { float t = trafik_saat; vec2 a = wp.xz * 1.7; nt = vec2(sin(a.x * 2.1 + t * 2.0) + sin(a.y * 3.3 - t * 1.6), sin(a.y * 2.7 + t * 1.7) + sin(a.x * 3.7 + t * 2.3)) * .05; rg = .06; sp = .7; em = vec3(.10, .32, .55) * gece * isik; isik = 0.0; }
	else if (tur == 13) { rg = .12; sp = .6; c *= .75 + .5 * step(.35, fract(UV.x * 1.7 - trafik_saat * 1.9 + h11(floor(UV.y * .5)))); }
	else if (tur == 14) { vec2 q = vec2(UV.x + UV.y, UV.y - UV.x) * .707 / 1.25, f = fract(q) - .5; float k = 1.0 - smoothstep(.10, .5, px / 1.25), dz = smoothstep(.022, .006, .5 - max(abs(f.x), abs(f.y))) * k; vec2 e = (abs(f.x) > abs(f.y) ? vec2(sign(f.x), 0.0) : vec2(0.0, sign(f.y))) * .20 * k; nt = vec2(e.x - e.y, e.x + e.y) * .707; c *= (.94 + .12 * h21(floor(q))) * (1.0 - .45 * dz) * (.96 + .08 * gb); rg = .42; sp = .45; } // kapitone levha
	else if (tur == 15) { // stat kabugu: 2.6 m'lik egik gozler; her goz kirik levha, donusu kirmizi. Hangisinin ne kadar gorundugu bakisa bagli
		vec3 V = normalize(CAMERA_POSITION_WORLD - wp), S = -T; float tg = clamp(dot(V, S) / max(dot(V, N), .12), -3.0, 3.0), b = clamp(.10 + .34 * tg, 0.0, .86); vec2 q = vec2(UV.x - UV.y * .34, UV.y) / 2.6, f = fract(q); float k = 1.0 - smoothstep(.12, .6, px / 2.6), kn = kes(f.x - (1.0 - b), fwidth(q.x)), lv = h21(floor(q) + 7.0), cz = max(kes(abs(f.y - .5) * -1.0 + .46, fwidth(q.y)), kes(abs(f.x - (1.0 - b)) - .035, fwidth(q.x)) * step(.02, b));
		vec3 koyu = vec3(.050, .052, .060) * (.75 + .6 * lv), kir = vec3(.34, .016, .040) * (.75 + .5 * lv), cer = vec3(.30, .30, .31); vec3 ince = mix(mix(kir, koyu, kn), cer, cz * .85); c = mix(mix(mix(koyu, kir, b), cer, .16), ince, k); nt = vec2(mix(-.75, .30, kn) * k * step(.001, b) , .10 * (f.y - .5) * k); nt.x *= 1.0; rg = .42; met = .35; sp = .5; }
	else if (tur == 16) { // tribun: UV.x cevre boyu m, UV.y sira boyu m
		vec2 q = vec2(UV.x / .5, UV.y / .8), f = fract(q); float k = 1.0 - smoothstep(.15, .7, px / .5), mz = h21(floor(vec2(UV.x / 3.0, UV.y / 1.6)) + 11.0), mv = smoothstep(.62, .60, abs(fract(UV.x / 21.0) - .5) * 2.0 * 21.0 / 21.0 + .0); float yol = kes(abs(fract(UV.x / 21.0 + .5) - .5) * 21.0 - .6, px); vec3 kol = mz < .62 ? vec3(.42, .018, .030) : mz < .84 ? vec3(.030, .030, .034) : vec3(.50, .50, .50); float os = step(.18, f.x) * step(f.x, .82) * step(.30, f.y); vec3 bt = vec3(.36, .355, .34); c = mix(mix(bt, kol, .55 + .0 * mv), mix(bt * (.72 + .4 * step(.30, f.y)), kol, os), k); c = mix(c, bt * (.8 + .25 * step(.5, fract(UV.y / .4))), yol); rg = .6; }
	else if (tur == 17) { // saha 105 x 68, UV.x uzun eksen
		vec2 p = UV, a = abs(p); float s = step(.5, fract(p.x / 10.5)), w = max(.07, px * .5), ci = 0.0; c = mix(vec3(.055, .165, .030), vec3(.075, .215, .040), s) * (.85 + .3 * gb);
		ci = max(ci, kes(abs(a.x - 52.5) - w, px) * step(a.y, 34.07)); ci = max(ci, kes(abs(a.y - 34.0) - w, px) * step(a.x, 52.57)); ci = max(ci, kes(a.x - w, px) * step(a.y, 34.0)); ci = max(ci, kes(abs(length(p) - 9.15) - w, px)); ci = max(ci, kes(length(p) - .2, px));
		ci = max(ci, max(kes(abs(a.x - 36.0) - w, px) * step(a.y, 20.16), kes(abs(a.y - 20.16) - w, px) * step(36.0, a.x) * step(a.x, 52.5))); ci = max(ci, max(kes(abs(a.x - 47.0) - w, px) * step(a.y, 9.16), kes(abs(a.y - 9.16) - w, px) * step(47.0, a.x) * step(a.x, 52.5))); ci = max(ci, kes(length(vec2(a.x - 41.5, a.y)) - .2, px)); ci = max(ci, kes(abs(length(vec2(a.x - 41.5, a.y)) - 9.15) - w, px) * step(a.x, 36.0)); c = mix(c, vec3(.80), ci * .9); rg = .9; sp = .15; }
	else if (tur == 18) { float q = UV.x / 1.15, f = fract(q), k = 1.0 - smoothstep(.12, .6, px / 1.15), bs = kes(abs(f - .5) * -1.0 + .5 - .10 - .16 * h11(floor(q) * 3.7), fwidth(q)); vec3 ara = vec3(.13, .14, .15); c = mix(mix(c, ara, .24), mix(c * (.97 + .06 * h11(floor(q))), ara, bs), k); rg = .45; sp = .4; }
	else if (tur == 12) { vec2 q = UV * vec2(2.4, 1.0); float s = sin(q.x * 5.2), y = UV.y, d = min(min(abs(y - .5 - .27 * s), abs(y - .5 + .27 * s)) - .045, abs(length(vec2(fract(q.x * 5.2 / PI + .5) - .5, (y - .5) * 1.6)) - .16) - .03), m = kes(d, px) * step(.12, y) * step(y, .88); c = mix(vec3(.016, .055, .040), vec3(.62, .46, .16), m); em = c * gece * .5; met = m * .5; rg = .4; } // hat kusagi (okunakli yazi degil, altin orgu)
	float pay = gokyuzu_payi(wp.xz + N.xz * 1.6, max(wp.y - 100.0, 0.0) * 0.0 + 20.0);
	if (hava.x > .01) { float is = hava.x * mix(.35, 1.0, yat); c *= 1.0 - .30 * is * (tur == 1 || tur == 5 ? .3 : 1.0); rg = mix(rg, rg * .45, is); }
	if (hava.y > .01 && N.y > .25) { float k = smoothstep(.25, .75, N.y) * hava.y * smoothstep(.0, .35, hava.y - .5 + gb); c = mix(c, vec3(.78, .81, .86), k); rg = mix(rg, .8, k); met *= 1.0 - k; }
	em += c * fr * isik * gece * .92 * (.80 + .40 * gb);
	ALBEDO = c; ROUGHNESS = rg; SPECULAR = sp; METALLIC = met; EMISSION = em + c * sekme(pay) * .8; AO = ao; AO_LIGHT_AFFECT = .35;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(N + T * nt.x + cross(N, T) * nt.y), 0.0)).xyz);
}
