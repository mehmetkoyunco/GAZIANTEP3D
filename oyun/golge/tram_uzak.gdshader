shader_type spatial;
render_mode diffuse_burley, specular_disabled, world_vertex_coords;
#include "ortak.gdshaderinc"
// Butun hattin uzaktan gorunen seridi; ayrintisi yuklenen parcada gizlenir
varying vec3 wp;
varying vec3 rn;
void vertex() { rn = COLOR.rgb; vec3 g = CAMERA_POSITION_WORLD - VERTEX; float uz = max(length(g), .01); VERTEX += g / uz * min(uz * .006, 14.0); wp = VERTEX; }
void fragment() { vec3 q = wp - INV_VIEW_MATRIX[2].xyz * 0.0; if (ayrintili(q.xz)) discard; vec3 c = rn; float r = .9, m = 0.0; hava_yuz(vec3(0.0, 1.0, 0.0), .5, .5, c, r, m); ALBEDO = c * (.86 + .2 * h21(floor(wp.xz / 9.0))); ROUGHNESS = r; EMISSION = c * vec3(1.0, .62, .30) * gece * .18; }
