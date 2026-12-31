shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "ortak.gdshaderinc"
// Yazilar ve panolar (tram_pano.png). COLOR.r 0: yazi seridi (ozel r: kare / 64, g: bicim), .5 cerceve, 1: pano (ozel r: kare / 16, g: 1 isikli)
// bicim: 0 yesil ustune beyaz, .25 beyaz ustune koyu, .5 koyu gri ustune beyaz, .75 isikli kehribar, 1 sari ustune siyah
uniform sampler2D pano : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float bitis = 190.0;
varying flat vec4 oz;
varying flat float tr;
varying vec3 wp;
void vertex() { oz = INSTANCE_CUSTOM; tr = COLOR.r; if (distance(MODEL_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz) > bitis) VERTEX = vec3(0.0); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c, e = vec3(0.0); float r = .5, m = 0.0; vec2 dx = dFdx(UV), dy = dFdy(UV);
	if (tr < .25) {
		int n = int(oz.r * 64.0 + .5); vec2 b = vec2(.25, .03125), q = clamp(UV, .004, .996); if (oz.g > .87) { q.x = (floor(oz.b * 8.0 + .5) + q.x) / 8.0; b.x *= 1.0; dx.x /= 8.0; dy.x /= 8.0; } float a = textureGrad(pano, (vec2(float(n % 4), float(n / 4)) + q) * b, dx * b, dy * b).r;
		if (oz.g < .12) c = mix(vec3(.012, .070, .045), vec3(.86), a); else if (oz.g < .37) c = mix(vec3(.80, .80, .78), vec3(.05, .06, .07), a); else if (oz.g < .62) c = mix(vec3(.030, .034, .038), vec3(.80), a); else if (oz.g < .87) { c = vec3(.006); e = vec3(1.0, .42, .04) * a * mix(1.5, 1.1, gece); r = .15; } else c = mix(vec3(.80, .50, .02), vec3(.02), a);
		if (oz.g < .62) e = c * gece * .30;
	} else if (tr < .75) { c = vec3(.022, .025, .028); m = .4; r = .4; }
	else { int n = int(oz.r * 16.0 + .5); vec2 b = vec2(340.0, 640.0) / 2048.0; c = textureGrad(pano, vec2(float(n % 6) * b.x, .375 + float(n / 6) * b.y) + clamp(UV, .004, .996) * b, dx * b, dy * b).rgb; r = .18; e = c * gece * oz.g * 1.5; }
	ALBEDO = c; ROUGHNESS = r; METALLIC = m; SPECULAR = .5; float pay = gokyuzu_payi(wp.xz, 1.0); AO = mix(.35, 1.0, pay); EMISSION = e + c * (sekme(pay) + sokak_isigi(wp.xz, 1.0) * .7);
}
