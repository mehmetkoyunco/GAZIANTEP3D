shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "ortak.gdshaderinc"
varying flat vec4 oz;
varying vec3 wp;
uniform vec2 menzil = vec2(-1.0, 1e9); // bu modelin gorundugu uzaklik araligi (ornek basina)
uniform bool uzak = false; // uzak kopya: ayrintisi yuklenen parcada gizlenir
uniform bool surulur = false; // bisiklet: ustunde kar birikmez
void vertex() {
	float uz = distance(MODEL_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz); if ((uz < menzil.x && !IN_SHADOW_PASS) || uz >= menzil.y || (uzak && ayrintili(MODEL_MATRIX[3].xz))) VERTEX = vec3(0.0);
	oz = INSTANCE_CUSTOM; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	if (COLOR.a < .25) EMISSION = c * gece * 9.0;
	else {
		if (COLOR.a < .75) c *= pow(oz.rgb, vec3(2.2));
		float pay = 1.0, hm; vec3 ci = yer_isigi(wp.xz, 2.0, pay, hm); AO = mix(1.0, .06 + .94 * pay, hm); AO_LIGHT_AFFECT = .1;
		EMISSION = c * ci * (.55 + .45 * (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y) * (1.0 - UV.y * .7);
	}
	float r = UV.x, m = UV.y; if (COLOR.a >= .25 && hava.x + hava.y > .01) hava_yuz_ort((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz, .5, h31(floor(wp * 9.0)) * .4 + .3, ustu_acik(wp, vec2(0.0)) * (surulur ? 1.0 - hava.y : 1.0), c, r, m);
	ALBEDO = c; ROUGHNESS = r; METALLIC = m; SPECULAR = .5;
}
