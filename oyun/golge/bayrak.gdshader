shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "ortak.gdshaderinc"
// Turk bayragi: olculer Bayrak Kanunu oranlarinda (G=1, boy 1.5)
varying float dal;
uniform bool asili = false; // direge yukaridan asili dik bayrak
void vertex() {
	if (asili) { dal = sin(TIME * 2.1 + VERTEX.y * 3.0 + float(INSTANCE_ID) * 1.7) * .25; VERTEX.z += dal * .10 * (.5 - VERTEX.y); }
	else {
	float a = UV.x, t = TIME * 5.2;
	float w = sin(a * 7.5 - t) * .55 + sin(a * 13.0 - t * 1.37 + UV.y * 2.0) * .22;
	VERTEX.z += w * a * 1.15; VERTEX.y -= a * a * .55; dal = cos(a * 7.5 - t) * a;
	NORMAL = normalize(vec3(-dal * .75, 0.0, 1.0)); }
}
float yildiz(vec2 p, float r) { // bir kolu -x yonune bakan 5 koseli yildiz
	p.x = -p.x; float a = atan(p.y, p.x), b = 6.28318 / 5.0; a = mod(a + b * .5, b) - b * .5;
	vec2 q = length(p) * vec2(cos(a), abs(sin(a))); vec2 u = vec2(r, 0.0), v = r * .381966 * vec2(cos(b * .5), sin(b * .5));
	vec2 e = v - u; return dot(q - u, normalize(vec2(e.y, -e.x)));
}
void fragment() {
	vec2 p = asili ? vec2(UV.y * 1.5, UV.x) : vec2(UV.x * 1.5, UV.y); float px = max(fwidth(p.x), fwidth(p.y));
	float ay = max(length(p - vec2(.5, .5)) - .25, .2 - length(p - vec2(.5625, .5)));
	float y = yildiz(p - vec2(.8208, .5), .125);
	float m = max(clamp(.5 - ay / px, 0.0, 1.0), clamp(.5 - y / px, 0.0, 1.0));
	vec3 c = mix(vec3(.76, .012, .018), vec3(.93), m);
	ALBEDO = c * (1.0 - .22 * abs(dal)); ROUGHNESS = .8; SPECULAR = .2; BACKLIGHT = c * .35;
	EMISSION = c * gece * .25;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
