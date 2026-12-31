shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "ortak.gdshaderinc"
// Tente ve camasir: canli renkli kumas. COLOR.r parca no, COLOR.g 1 ise tente
varying flat vec4 oz;
void vertex() {
	oz = INSTANCE_CUSTOM; vec3 o = MODEL_MATRIX[3].xyz;
	if (COLOR.g < .5) VERTEX.z += sin(TIME * 2.1 + o.x + VERTEX.x * 7.0 + COLOR.r * 9.0) * .05 * (1.0 - UV.y);
	else VERTEX.y += sin(TIME * 1.7 + o.x + VERTEX.x * 5.0) * .012;
}
vec3 pal(float h) {
	int i = int(h * 11.99);
	if (i == 0) return vec3(.62, .03, .04); if (i == 1) return vec3(.02, .16, .42); if (i == 2) return vec3(.02, .28, .12); if (i == 3) return vec3(.80, .38, .02);
	if (i == 4) return vec3(.78, .60, .06); if (i == 5) return vec3(.36, .03, .10); if (i == 6) return vec3(.02, .30, .36); if (i == 7) return vec3(.80, .78, .72);
	if (i == 8) return vec3(.55, .10, .28); if (i == 9) return vec3(.22, .12, .06); if (i == 10) return vec3(.12, .42, .62); return vec3(.72, .16, .05);
}
void fragment() {
	vec3 c;
	if (COLOR.g > .5) { float s = step(.5, fract(UV.x * 7.0)); c = mix(pal(oz.x), oz.y < .62 ? vec3(.82, .79, .71) : pal(oz.x), s); }
	else { c = pal(fract(oz.x + COLOR.r * 3.7)); if (fract(oz.y + COLOR.r * 5.1) > .6) c = mix(c, vec3(.82), step(.5, fract(UV.y * 6.0))); }
	float r = .88, m = 0.0; if (COLOR.g > .5) hava_yuz(vec3(0.0, abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y) * (FRONT_FACING ? 1.0 : 0.0), 0.0), .7, .5, c, r, m);
	ALBEDO = c; ROUGHNESS = r; SPECULAR = .2; BACKLIGHT = c * .55 * (1.0 - hava.y * .7);
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
