shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, world_vertex_coords;
#include "ortak.gdshaderinc"
// Golet, dere ve havuzlar
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray harita : filter_linear_mipmap_anisotropic, repeat_disable; // R yola uzaklik (+-8 m)
varying vec3 wp;
void vertex() { wp = VERTEX; }
void fragment() {
	vec2 P = wp.xz; float px = max(length(dFdx(P)), length(dFdy(P))), t = TIME;
	if (ayrintili(P)) { vec2 q = (P - SEHIR) / 240.0; if (textureLod(harita, vec3((fract(q) * 480.0 + 16.0) / 512.0, kare_no(q)), 0.0).r < .5 + 1.9 / 16.0) discard; } // yol ve kaldirimi suyun ustunden gecer
	vec2 a = texture(gurultu, P / 9.0 + vec2(t * .021, t * .013)).rg - .5, b = texture(gurultu, P / 3.7 - vec2(t * .017, -t * .026)).rg - .5, c = texture(gurultu, P / 47.0 + t * .003).rg - .5;
	vec3 n = normalize(vec3((a.x + b.x * .6) * .22 * smoothstep(1.2, .05, px) + c.x * .05, 1.0, (a.y + b.y * .6) * .22 * smoothstep(1.2, .05, px) + c.y * .05));
	ALBEDO = mix(vec3(.018, .060, .055), vec3(.045, .095, .060), smoothstep(.3, .7, c.x + .5)) * 1.2;
	if (hava.z > .01 && px < .12) for (int i = 0; i < 3; i++) { // damla halkalari
		vec2 p = P * (1.9 + float(i) * 1.3) + float(i) * 7.3, k = floor(p); float z = fract(TIME * 1.1 + h21(k)), d = length(p - k - .5 + (vec2(h21(k + 3.1), h21(k + 9.7)) - .5) * .5), h = sin((d - z * .5) * 45.0) * smoothstep(.08, .0, abs(d - z * .5)) * (1.0 - z);
		vec2 y = normalize(p - k - .5 + 1e-4) * h * .30 * hava.z * smoothstep(.12, .03, px); n = normalize(n + vec3(y.x, 0.0, y.y)); }
	ROUGHNESS = mix(.05, .22, smoothstep(.1, 3.0, px)); SPECULAR = .6;
	EMISSION = vec3(1.0, .60, .27) * gece * .01;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
