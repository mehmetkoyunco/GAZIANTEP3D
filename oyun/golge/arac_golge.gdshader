shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, world_vertex_coords, cull_disabled, shadows_disabled;
// Aracin altindaki temas golgesi. COLOR.r * 8 yari en, COLOR.g * 16 boy (28 cm pay iceride)
#include "ortak.gdshaderinc"
varying flat vec2 bo;
void vertex() { bo = vec2(COLOR.r * 8.0, COLOR.g * 8.0); vec3 g = CAMERA_POSITION_WORLD - VERTEX; float uz = length(g); VERTEX += g / uz * min(uz * .003, .6); }
void fragment() {
	vec2 q = abs(UV - .5) * 2.0 * bo - (bo - .28) + .30; float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - .30;
	ALBEDO = vec3(.004, .005, .007); ALPHA = .72 * smoothstep(.20, -.46, d) * mix(1.0, .75, gece);
}
