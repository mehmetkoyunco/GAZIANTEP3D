shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "ortak.gdshaderinc"
// Agaclar (agac.gd). COLOR: r ic golge, g ruzgar payi, b 0 yaprak / 1 govde / .5 agac cukuru, a ton.  INSTANCE_CUSTOM: rgb ton, a faz (+1: kaldirim agaci, cukuru gorunur)
uniform sampler2D yaprak : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D yaprak_n : filter_linear_mipmap, repeat_disable;
uniform sampler2D kabuk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kabuk_n : filter_linear_mipmap, repeat_enable;
uniform vec2 menzil = vec2(-1.0, 1e9); // bu modelin gorundugu uzaklik araligi (ornek basina)
varying vec3 wp;
varying flat vec4 ton;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float f = fract(INSTANCE_CUSTOM.a) * 6.28 + o.x * .13;
	vec3 s = vec3(sin(TIME * 1.3 + f + wp.y * .35), 0.0, cos(TIME * 1.1 + f * 1.7 + wp.y * .3)) * .06 + vec3(sin(TIME * 4.1 + wp.x * 2.3 + wp.z), sin(TIME * 3.3 + wp.z * 2.1), 0.0) * .022;
	VERTEX += s * COLOR.g;
	float uz = distance(o, MAIN_CAM_INV_VIEW_MATRIX[3].xyz); if (uz < menzil.x || uz >= menzil.y || (abs(COLOR.b - .5) < .2 && INSTANCE_CUSTOM.a < 1.0)) VERTEX = vec3(0.0);
	ton = INSTANCE_CUSTOM;
}
void fragment() {
	float pay = gokyuzu_payi(wp.xz, 4.0), ig = COLOR.r;
	if (COLOR.b > .75) { // govde ve dallar
		vec4 k = texture(kabuk, UV); vec3 n = texture(kabuk_n, UV).xyz * 2.0 - 1.0; float e = COLOR.a;
		vec3 r = k.rgb * mix(vec3(.86, .66, .52), vec3(1.0, .98, .95), smoothstep(.25, .55, e)) * (.62 + .60 * e);
		ALBEDO = r * mix(.55, 1.0, ig); ALPHA = 1.0; ROUGHNESS = .92; SPECULAR = .2; AO = mix(.30, 1.0, ig) * mix(.45, 1.0, pay) * mix(.55, 1.0, k.a); AO_LIGHT_AFFECT = .10;
		NORMAL = normalize(NORMAL + (TANGENT * n.x + BINORMAL * n.y) * .9);
		EMISSION = ALBEDO * (sokak_isigi(wp.xz, 2.0) + sekme(pay) * .8);
	} else if (COLOR.b > .25) { // agac cukuru
		vec2 q = wp.xz; float g1 = h21(floor(q * 38.0)), g2 = h21(floor(q * 9.0)); vec3 r = COLOR.a < .1 ? mix(vec3(.105, .066, .040), vec3(.21, .15, .10), g1 * .6 + g2 * .4) * (g1 > .93 ? 1.7 : 1.0) : vec3(.38, .37, .35) * (.86 + .22 * g2) * COLOR.a;
		ALBEDO = r * mix(1.0, .6, hava.x); ALPHA = 1.0; ROUGHNESS = .95; SPECULAR = .2; AO = mix(.35, 1.0, pay) * (COLOR.a < .1 ? .8 : 1.0); AO_LIGHT_AFFECT = .10; EMISSION = ALBEDO * (sokak_isigi(wp.xz, .2) + sekme(pay) * .8);
	} else {
		vec4 t = texture(yaprak, UV); vec3 n = texture(yaprak_n, UV).xyz * 2.0 - 1.0; float mip = max(textureQueryLod(yaprak, UV).x, 0.0);
		vec3 a = t.rgb * mix(vec3(1.0), ton.rgb, .55) * (.88 + .24 * COLOR.a); a = mix(a, a.ggg * vec3(1.02, 1.0, .80), hava.y * .5) * (1.0 - .16 * hava.x);
		ALBEDO = a * mix(.50, 1.08, ig); vec3 kn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); float dik = smoothstep(.20, .42, abs(dot(kn, VIEW))); // yandan gorunen yaprak karti cizgi gibi durmasin
		ALPHA = min(t.a * (1.0 + mip * .22), 1.0) * dik; ROUGHNESS = mix(.62, .34, hava.x);
		BACKLIGHT = a * vec3(.80, .92, .30) * mix(.35, 1.0, ig);
		AO = mix(.22, 1.0, ig) * mix(.45, 1.0, pay); AO_LIGHT_AFFECT = .16;
		vec3 N = FRONT_FACING ? NORMAL : -NORMAL; NORMAL = normalize(N + (TANGENT * n.x + BINORMAL * n.y) * .85 * exp(-mip * .35)); SPECULAR = .30 * smoothstep(-.05, .55, dot(NORMAL, VIEW)); // yaprak yuzu iki yandan da tacin disina bakar
		if (hava.y > .01) { float kr = hava.y * smoothstep(.05, .75, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y + (h31(floor(wp * 4.0)) - .5) * .5) * mix(.35, .9, ig); ALBEDO = mix(ALBEDO, KAR, kr); BACKLIGHT *= 1.0 - .6 * hava.y; ROUGHNESS = mix(ROUGHNESS, .8, kr); }
		EMISSION = ALBEDO * sokak_isigi(wp.xz, 5.0) * .8;
	}
	ALPHA_SCISSOR_THRESHOLD = .40;
}
