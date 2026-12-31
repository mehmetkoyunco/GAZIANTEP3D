shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;
#include "ortak.gdshaderinc"
// Yere carpan yagmur damlasi: tac bicimi sicrama. INSTANCE_CUSTOM: x dogus ani, y tohum
uniform float an;
uniform float gor = 1.0;
uniform vec3 renk = vec3(.7);
varying flat float t;
varying flat float th;
varying vec3 rk;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz, g = CAMERA_POSITION_WORLD - o; t = (an - INSTANCE_CUSTOM.x) / (.20 + .10 * INSTANCE_CUSTOM.y); th = INSTANCE_CUSTOM.y;
	vec3 yan = normalize(vec3(g.z, 0.0, -g.x) + 1e-5); float b = .034 + .036 * th; vec3 q = o + yan * VERTEX.x * b + vec3(0.0, (VERTEX.y + 1.0) * b * .75 + .015, 0.0) + normalize(g) * .03;
	if (t < 0.0 || t > 1.0) q = o - vec3(0.0, 1e4, 0.0);
	rk = renk + sokak_isigi(o.xz, 0.0) * .9; VERTEX = (VIEW_MATRIX * vec4(q, 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 u = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y); float a = 0.0;
	for (int i = 0; i < 5; i++) { float h = h11(th * 91.0 + float(i) * 7.3), k = h11(th * 37.0 + float(i) * 3.1); vec2 p = vec2((float(i) * .5 - 1.0 + (h - .5) * .5) * (.25 + .72 * t), 4.0 * t * (1.0 - t) * (.35 + .6 * k)); a = max(a, smoothstep(.085, .03, length((u - p) * vec2(1.0, .8)))); }
	vec2 e = vec2(u.x / (.15 + .8 * t), (u.y - .03) / (.05 + .10 * t)); a = max(a, smoothstep(.45, .0, abs(length(e) - 1.0)) * .55);
	ALBEDO = rk; ALPHA = a * (1.0 - t) * .55 * gor;
}
