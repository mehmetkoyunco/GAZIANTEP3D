shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "ortak.gdshaderinc"
// Durak camlari. COLOR.a: orttugu pay (.2 duz cam, .8 sutlu cati cami); kip 2: korkuluk rampaya uyar
varying vec3 wp;
uniform int kip = 0;
uniform float bitis = 170.0;
void vertex() { float uz = distance(MODEL_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz); if (kip == 2) VERTEX.y += VERTEX.x * INSTANCE_CUSTOM.r; if (uz > bitis) VERTEX = vec3(0.0); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 V = normalize(VIEW), N = normalize(NORMAL); if (dot(N, V) < 0.0) N = -N; NORMAL = N; float f = pow(1.0 - clamp(dot(N, V), 0.0, 1.0), 5.0), sut = smoothstep(.4, .7, COLOR.a); vec3 wn = (INV_VIEW_MATRIX * vec4(N, 0.0)).xyz;
	vec3 c = pow(COLOR.rgb, vec3(2.2)); float a = mix(COLOR.a, 1.0, f * .7), kir = h31(floor(wp * 2.3)) * .05; ALBEDO = c; ROUGHNESS = mix(.05, .45, sut); SPECULAR = .6; ALPHA = clamp(a + kir, 0.0, 1.0);
	EMISSION = c * (gunes_isik.rgb * (1.0 - gece) * .16 * sut + gece * sut * vec3(1.0, .90, .72) * .55 + sokak_isigi(wp.xz, 1.0) * .25);
	if (hava.y > .01 && abs(wn.y) > .7) { ALPHA = mix(ALPHA, 1.0, hava.y); ALBEDO = mix(ALBEDO, KAR, hava.y * step(0.0, wn.y)); }
}
