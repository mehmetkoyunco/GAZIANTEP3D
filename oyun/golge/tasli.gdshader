shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, world_vertex_coords;
#include "ortak.gdshaderinc"
// Kale, minare, kubbe: her yonden tas kaplama. COLOR rgb renk; a<.5 ise duz (kursun/altin)
uniform sampler2D tas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tas_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform float olcek = 2.3;
uniform float isildak = 0.0; // gece asagidan aydinlatma
varying vec3 wp; varying vec3 wn;
uniform bool uzak = false; // uzak kopya: ayrintisi yuklenen parcada gizlenir
void vertex() { wp = VERTEX; wn = NORMAL; if (uzak && ayrintili(MODEL_MATRIX[3].xz)) VERTEX = vec3(0.0); }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2)), N = normalize(wn);
	float g = texture(gurultu, wp.xz / 31.0 + wp.y / 47.0).g, g2 = texture(gurultu, vec2(wp.x + wp.z, wp.y * .12) / 9.0).g;
	if (COLOR.a > .5) {
		vec3 w = pow(abs(N), vec3(6.0)); w /= w.x + w.y + w.z;
		vec2 a = vec2(wp.z, -wp.y) / olcek, b = vec2(wp.x, -wp.y) / olcek, d = wp.xz / olcek;
		vec4 t = texture(tas, a) * w.x + texture(tas, b) * w.z + texture(tas, d) * w.y;
		t = mix(t, textureLod(tas, a, 10.0), .24);
		vec3 na = texture(tas_n, a).xyz * 2.0 - 1.0, nb = texture(tas_n, b).xyz * 2.0 - 1.0;
		ALBEDO = t.rgb * c * (.70 + g * .55) * mix(1.0, .70, smoothstep(.5, .85, g2));
		ROUGHNESS = t.a;
		N = normalize(N + (vec3(0.0, na.y, na.x) * w.x + vec3(nb.x, nb.y, 0.0) * w.z) * .7);
		SPECULAR = .25;
	} else { ALBEDO = c * (.85 + g * .3); ROUGHNESS = UV.x; METALLIC = UV.y; }
	{ vec3 k = ALBEDO; float r = ROUGHNESS, m = METALLIC; hava_yuz(N, .8, g, k, r, m); ALBEDO = k; ROUGHNESS = r; METALLIC = m; }
	EMISSION = ALBEDO * vec3(1.0, .66, .34) * gece * isildak * (.35 + .65 * g) * (1.0 - clamp(N.y, 0.0, 1.0) * .8);
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
}
