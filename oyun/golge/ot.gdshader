shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "ortak.gdshaderinc"
// Kuru ot obegi: ruzgarda hafif sallanir, uzakta kuculup kaybolur
varying vec3 rk;
void vertex() {
	vec3 m = MODEL_MATRIX[3].xyz; float y = VERTEX.y;
	VERTEX.x += sin(TIME * 1.9 + m.x * .7 + m.z * .9) * .22 * y * y; VERTEX.z += cos(TIME * 1.3 + m.x * .4) * .12 * y * y;
	VERTEX *= smoothstep(62.0, 40.0, distance(m, CAMERA_POSITION_WORLD));
	rk = pow(COLOR.rgb, vec3(2.2)) * INSTANCE_CUSTOM.rgb; NORMAL = normalize(vec3(VERTEX.x, .55, VERTEX.z));
}
void fragment() { ALBEDO = mix(rk * (1.0 - .35 * hava.x), KAR, hava.y * .55); ROUGHNESS = .9; SPECULAR = .15; BACKLIGHT = rk * .45; AO = mix(.55, 1.0, UV.y); AO_LIGHT_AFFECT = .4; if (!FRONT_FACING) NORMAL = NORMAL; }
