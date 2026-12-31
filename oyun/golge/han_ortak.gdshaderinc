// Hanlar, Bedesten ve Bakircilar Carsisi. CUSTOM0: doku katmani, puruz, metal (dokulu yuzeyde kir), isaret. CUSTOM1: renk, dip golgesi (esyada: boyanma payi)
// CUSTOM2 (esyada ornek verisi): onceden hesaplanan isik: gorunen gokyuzu, hep yanan lambalar, gece lambalari, gunesten dolayli gelen isik
render_mode diffuse_burley, specular_schlick_ggx, world_vertex_coords;
#include "ortak.gdshaderinc"
uniform sampler2DArray renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray kabart : filter_linear_mipmap, repeat_enable; // normal xy, yukseklik
uniform sampler2DArray k_renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // kale taslari: 32-47
uniform sampler2DArray k_kabart : filter_linear_mipmap, repeat_enable;
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform sampler2D beton : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // 254: perdahli beton ve siva, 3 m
uniform sampler2D beton_n : filter_linear_mipmap, repeat_enable;
uniform sampler2D ince_n : filter_linear_mipmap, repeat_enable;
const float BOY[32] = { 2.24, 2.40, 4.48, 2.24, 2.60, 3.20, 1.60, 1.20, 1.00, 1.60, .84, .72, 1.0, 1.0, 1.0, 1.50, 1.50, 1.50, .50, .40, .50, .60, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0 };
const float SIRA[7] = { 8.0, 8.0, 16.0, 8.0, 5.0, 8.0, 16.0 };
varying vec3 wp; varying vec3 wn; varying flat vec4 oz; varying vec4 rk; varying vec4 ik;
void vertex() {
	wp = VERTEX; wn = NORMAL; oz = CUSTOM0; rk = CUSTOM1;
#ifdef ESYA
	vec4 u = floor(INSTANCE_CUSTOM) / 255.0, y = fract(INSTANCE_CUSTOM); ik = mix(y, u, clamp(NORMAL.y * .5 + .5, 0.0, 1.0));
	rk.rgb *= mix(vec3(1.0), COLOR.rgb, CUSTOM1.a); rk.a = 1.0;
#else
	ik = CUSTOM2;
#endif
	ik *= ik; ik.yz *= 4.0;
}
void fragment() {
	int kat = int(oz.x * 255.0 + .5), is = int(oz.w * 255.0 + .5);
	vec3 N = normalize(wn), c, V = normalize(CAMERA_POSITION_WORLD - wp); if (is == 4 && dot(N, V) < 0.0) N = -N;
	vec3 T = abs(N.y) > .999 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), N)), B = cross(N, T); float r = oz.y, m = 0.0, ao = rk.a, uz = distance(wp, CAMERA_POSITION_WORLD), yk = smoothstep(11.0, 1.8, uz); vec3 isi = vec3(0.0);
	if (kat < 48 || kat == 254) {
		vec2 uv = UV; float s0 = 1.0; bool tas = kat < 7 || (kat > 31 && kat < 37); if (kat < 32) s0 = 6.4 / BOY[kat]; else if (kat == 254) s0 = 2.133; uv *= s0; vec2 dx = dFdx(uv), dy = dFdy(uv), s = vec2(dot(wp, T), dot(wp, B)); vec4 t; vec3 h;
		if (tas) { float n = kat < 7 ? SIRA[kat] : (kat == 32 ? 21.0 : 18.0), rr = floor(uv.y * n), a = h21(vec2(rr, 3.7)), b = h21(vec2(rr, 91.3)), k = .90 + .20 * h21(vec2(rr, 47.1)); uv = vec2(uv.x * k + a * 7.0, (floor(b * n) + fract(uv.y * n)) / n); dx.x *= k; dy.x *= k; } // her sira baska yerden: desen tekrar etmez
		if (kat == 254) { t = textureGrad(beton, uv, dx, dy); t.rgb = mix(t.rgb, vec3(dot(t.rgb, vec3(.33))), .35) * 1.75; h = vec3(textureGrad(beton_n, uv, dx, dy).xy, .8); }
		else if (kat < 32) { t = textureGrad(renk, vec3(uv, float(kat)), dx, dy); h = textureGrad(kabart, vec3(uv, float(kat)), dx, dy).xyz; } else { t = textureGrad(k_renk, vec3(uv, float(kat - 32)), dx, dy); h = textureGrad(k_kabart, vec3(uv, float(kat - 32)), dx, dy).xyz; }
		vec2 q = h.xy * 2.0 - 1.0; c = t.rgb * rk.rgb * 1.25; r = clamp(t.a, .05, 1.0);
#ifndef ESYA
		if (is == 5) { c = mix(pow(rk.rgb * .7, vec3(2.2)), vec3(.80, .62, .30), t.r); r = .6; q *= 0.0; }
		else {
			float g = texture(gurultu, s / 23.0).g, g3 = texture(gurultu, s / 8.3 + .41).r; c *= .82 + g * .36;
			if (oz.z > .02) { float g2 = texture(gurultu, vec2(s.x * .19, s.y * .021)).g, tn = yk > .001 ? textureGrad(gurultu, s * 1.9, dFdx(s) * 1.9, dFdy(s) * 1.9).r : .5, lk = smoothstep(.38, .76, g2 * .55 + g3 * .30 + tn * .20) * oz.z; c = mix(c, c * vec3(.60, .56, .52), lk); c *= 1.0 - oz.z * .22 * smoothstep(.45, .75, g3); c *= 1.0 + (tn - .5) * .45 * yk; }
			if (kat == 254 && yk > .001) c *= 1.0 - .45 * yk * smoothstep(.010, .002, abs(texture(gurultu, s / 6.7).r - .5)) * smoothstep(.50, .66, g); // ince catlak
			if (tas && yk > .001) q += (textureGrad(ince_n, s / 1.15, dFdx(s) / 1.15, dFdy(s) / 1.15).xy * 2.0 - 1.0) * .6 * yk;
		}
#endif
		ao *= mix(.72, 1.0, smoothstep(.10, .55, h.z)); N = normalize(T * q.x + B * q.y + N * sqrt(max(1.0 - dot(q, q), .05)));
		if (kat == 12 || kat == 13) { m = 1.0; c = t.rgb * pow(rk.rgb, vec3(2.2)) * 1.35; } // islemeli ve dovme bakir
		else if (kat == 14 && t.a < .45) { m = 1.0; c = t.rgb * mix(vec3(1.0), rk.rgb * rk.rgb, .75) * 1.3; }
		else if (kat == 9) { m = .55; }
	} else { c = pow(rk.rgb, vec3(2.2)); m = oz.z; }
	float gok = ik.x, sp = .5, gnd = 1.0 - gece; vec3 gun = gunes_isik.rgb * gnd, lm = vec3(1.0, .76, .50) * (ik.y * mix(2.5, 1.35, gece) + ik.z * gece * 1.7);
	if (is == 1) { isi = c * mix(6.0, 3.4, gece); c *= .2; }
	else if (is == 2) { isi = c * gece * 5.0; c *= .8; }
	else if (is == 3) { m = 0.0; r = .55; isi = c * (gun * .34 + lm * .3); c *= .5; }
	else if (is == 4) isi = (c * .85 + .022) * gun * vec3(.25, .23, .195) * max(smoothstep(-.12, -.70, N.y), .30 * smoothstep(.55, .10, abs(N.y))); // semsiye, tente: gunes bezin icinden gecer, alti kapkara kalmaz
	else if (is == 6 || is == 7) { // cam: karsi duvar ya da gok yansir, icerisi los
		sp = .35; r = .10; vec3 R = reflect(-V, N); float fr = .06 + .94 * pow(1.0 - clamp(dot(N, V), 0.0, 1.0), 4.0), g = smoothstep(.10, .55, R.y + (1.0 - ik.x) * -.25), e = texture(gurultu, vec2(dot(R.xz, vec2(N.z, -N.x)), R.y * .35) * .23 + wp.xz * .009).g;
		isi = mix(gun * vec3(.30, .25, .185) * (.62 + .62 * smoothstep(.30, .70, e)) * (ik.w * 1.4 + .12), gun * vec3(.20, .28, .42) * ik.x, g) * min(1.0, fr * 2.6 + .10) + vec3(1.0, .72, .42) * (gece * .10 + .012) * smoothstep(.75, .30, texture(gurultu, floor(wp.xz * .35) * .137).r);
		float pr = h21(floor(vec2(dot(wp, T), wp.y) / vec2(3.1, 3.7)) + floor(wn.xz * 9.0)); c = pr > .55 ? mix(vec3(.30, .28, .24), vec3(.16, .13, .10), step(.85, pr)) * (.75 + .5 * abs(fract(dot(wp, T) * 5.5) - .5)) : c * .30; // kimi pencerede tul perde
	}
	if (hava.x + hava.y > .01) hava_yuz_ort(N, m > .5 || is == 6 || is == 7 ? .1 : .9, .5, ustu_acik(wp, wn.xz * (1.0 - abs(wn.y)) * 1.1 + (texture(gurultu, wp.xz / 4.3).rg - .5) * .8), c, r, m);
	lm += gun * vec3(1.0, .90, .74) * ik.w * 1.15 + sokak_isigi(wp.xz, 2.0) * gok * .8;
	isi += c * lm * (1.0 - m) * ao;
	if (m > .1) { // maden: yansiyan sokak (sicak tas, ustte dar gok, karanlik dipler) ve lambalar
		vec3 R = reflect(-V, N); float e = texture(gurultu, R.xz * .42 + R.y * .23 + wp.xz * .013).g, k = smoothstep(.30, .72, e), a = clamp(R.y * .5 + .5, 0.0, 1.0);
		vec3 ort = gun * (vec3(.34, .27, .19) * mix(.25, 1.5, k) * smoothstep(1.0, .45, a) + vec3(.24, .29, .36) * smoothstep(.62, .95, a)) * (gok * .9 + ik.w * 1.6) + lm * mix(.30, 2.4, k) * (.5 + .5 * a);
		isi += c * m * ort * ao * 1.35; c *= mix(1.0, .55, m); m *= .28; r = max(r, .30); // goren gozun onundeki mavi gok, madeni boyamasin
	}
	ALBEDO = c; ROUGHNESS = r; METALLIC = m; SPECULAR = sp * .6; AO = clamp(gok * ao, 0.0, 1.0); AO_LIGHT_AFFECT = .12; EMISSION = isi;
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
}
