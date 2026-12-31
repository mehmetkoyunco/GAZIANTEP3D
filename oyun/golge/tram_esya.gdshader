shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "ortak.gdshaderinc"
// Tramvay duragi ve direk modelleri: esya.gdshader gibi; direkte kollar raya kadar uzar (ozel deger r: rayin uzakligi / 8), korkuluk rampaya uyar (r: egim)
varying vec3 wp;
varying flat vec4 oz;
uniform vec2 menzil = vec2(-1.0, 1e9);
uniform int kip = 0; // 1 direk kollari, 2 egimli korkuluk
uniform float lamba = 9.0;
void vertex() {
	float uz = distance(MODEL_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz); oz = INSTANCE_CUSTOM;
	if (kip == 1) { float x = abs(VERTEX.x); if (x > .17 && VERTEX.y > 4.6 && VERTEX.y < 7.6) VERTEX.x = sign(VERTEX.x) * (.17 + (x - .17) * (oz.r * 8.0 - .17) / 1.73); } else if (kip == 2) VERTEX.y += VERTEX.x * oz.r;
	if ((uz < menzil.x && !IN_SHADOW_PASS) || uz >= menzil.y) VERTEX = vec3(0.0);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2)), wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; float r = UV.x, m = UV.y;
	if (COLOR.a < .25) { EMISSION = c * mix(.10, lamba, gece); c *= .8; }
	else { float pay = gokyuzu_payi(wp.xz, 2.0); AO = mix(.30, 1.0, pay); AO_LIGHT_AFFECT = .1; c *= .90 + .2 * h31(floor(wp * 3.0)) * .5; EMISSION = c * (sekme(pay) + sokak_isigi(wp.xz, max(wp.y - MODEL_MATRIX[3].y, 0.0) * .6)) * (.6 + .4 * wn.y) * (1.0 - m * .7); if (hava.x + hava.y > .01) hava_yuz(wn, .4, h31(floor(wp * 9.0)) * .4 + .3, c, r, m); }
	ALBEDO = c; ROUGHNESS = r; METALLIC = m; SPECULAR = .5;
}
