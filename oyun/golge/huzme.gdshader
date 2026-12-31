shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, world_vertex_coords, cull_disabled, shadows_disabled, fog_disabled;
// Gece arac isiklarinin yola dusen havuzu (araba.gd huzme)
#include "ortak.gdshaderinc"
varying flat float on;
varying flat float gu;
void vertex() { on = COLOR.r; int bay = int(INSTANCE_CUSTOM.z + .5) - 2; gu = max(gece * (1.0 - .45 * hava.x), (bay & 8) > 0 ? .5 : 0.0) * (on > .5 ? 1.0 : (bay & 1) > 0 ? 2.2 : .8); vec3 g = CAMERA_POSITION_WORLD - VERTEX; float uz = length(g); VERTEX += g / uz * min(uz * .004, .6); }
void fragment() {
	float x = UV.x, z = UV.y; vec3 c;
	if (on > .5) { float m = z * 19.0, en = .95 + m * .16, k1 = (x * 4.6 - .62) / en, k2 = (x * 4.6 + .62) / en; float a = (exp(-k1 * k1 * 1.6) + exp(-k2 * k2 * 1.6)) * smoothstep(.2, 3.2, m) * pow(max(1.0 - z, 0.0), 1.7) / (1.0 + m * .05); c = vec3(1.0, .90, .72) * a * .20; }
	else { float a = exp(-x * x * 2.2) * pow(max(1.0 - z, 0.0), 2.0) * smoothstep(0.0, .1, z); c = vec3(1.0, .03, .02) * a * .055; }
	ALBEDO = c * gu * smoothstep(1.0, .8, abs(x)); ALPHA = 1.0;
}
