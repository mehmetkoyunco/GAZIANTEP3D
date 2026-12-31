shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Gece yanan sokak lambasinin cevresindeki isik: kameraya donuk kare, dort kosesi de lambanin caminda durur. Yagmurda ve siste buyur, uzakta sisle soner
#include "ortak.gdshaderinc"
global uniform float sis; // ana.gd: havanin sis yogunlugu
uniform float bitis = 420.0;
varying flat float gu;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, g = CAMERA_POSITION_WORLD - w; float uz = max(length(g), .01); g /= uz;
	gu = gece * smoothstep(bitis, bitis * .72, uz) * clamp(.34 - g.y * 1.7, .05, 1.0) * exp(-uz * sis); // muhafaza isigi yukari birakmaz
	if (gu < .004) POSITION = vec4(0.0, 0.0, -2.0, 1.0);
	else {
		float r = max(1.15, uz * .0115) * (1.0 + .7 * hava.z + min(sis * 45.0, 1.2));
		vec4 v = VIEW_MATRIX * vec4(w + g * min(.5, uz * .2), 1.0); v.xy += UV * r; POSITION = PROJECTION_MATRIX * v;
	}
}
void fragment() {
	float d = dot(UV, UV), k = max(1.0 - d, 0.0);
	ALBEDO = vec3(1.0, .74, .42) * (.085 * exp(-d * 4.0) + .55 * exp(-d * 48.0)) * k * k * gu; ALPHA = 1.0;
}
