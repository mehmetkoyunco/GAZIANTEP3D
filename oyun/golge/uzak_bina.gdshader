shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "ortak.gdshaderinc"
// Uzak mahalleler: her bina bir kutu. INSTANCE_CUSTOM: rgb renk, a tohum
varying flat vec4 rk;
varying flat vec3 boy;
varying vec3 lp;
varying flat vec3 ln;
varying vec3 wp;
void vertex() {
	if (NORMAL.y < .5) { // ag yalniz +z, +x ve ustu tasir: goze (golgede gunese) bakmayan yan, dikey eksende yarim tur donup karsi yani olur
		vec3 g = IN_SHADOW_PASS ? INV_VIEW_MATRIX[2].xyz : INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
		if (dot((NORMAL.x > .5 ? MODEL_MATRIX[0] : MODEL_MATRIX[2]).xyz, g) < 0.0) { VERTEX.xz = -VERTEX.xz; NORMAL.xz = -NORMAL.xz; }
	}
	rk = INSTANCE_CUSTOM; lp = VERTEX; ln = NORMAL;
	boy = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (ayrintili(MODEL_MATRIX[3].xz)) VERTEX = vec3(0.0);
}
void fragment() {
	vec3 c = pow(rk.rgb, vec3(2.2)) * .86; float r = .9, ao = 1.0; // renkler yakin duvar, beton ve kiremit dokularinin ortalamasi
	if (ln.y > .5) {
		vec2 q = (lp.xz + .5) * boy.xz; float px = max(fwidth(q.x), fwidth(q.y));
		if (rk.a > .66) { // kiremit cati: kirma cati gibi golgele
			vec2 e = min(q, boy.xz - q); float k = min(e.x, e.y);
			vec3 n = e.x < e.y ? vec3(q.x < boy.x * .5 ? -1.0 : 1.0, 0.0, 0.0) : vec3(0.0, 0.0, q.y < boy.z * .5 ? -1.0 : 1.0);
			c = mix(vec3(.275, .062, .026), vec3(.36, .083, .034), fract(rk.a * 37.0)) * (.9 + .1 * sin(k * 18.0) * smoothstep(.2, .05, px));
			NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(n * .55 / boy + vec3(0.0, 1.0 / boy.y, 0.0)), 0.0)).xyz);
		} else if (abs(rk.a - .3) < .002) { // fabrika ve depo: boyali sac cati
			c = pow(rk.rgb, vec3(2.2)) * vec3(.39, .38, .35) * (.94 + .06 * sin(q.x * 5.0) * smoothstep(.6, .2, px));
		} else {
			float kn = min(min(q.x, boy.x - q.x), min(q.y, boy.z - q.y));
			c = kn < .3 ? c * .95 : mix(vec3(.160, .135, .102), vec3(.285, .267, .222), fract(rk.a * 51.0));
			vec2 g = floor(q / 2.6), f = fract(q / 2.6); float h = h31(vec3(g, rk.a * 97.0));
			if (h > .80 && kn > 1.0 && max(abs(f.x - .5), abs(f.y - .5)) < .34) { c = h > .93 ? vec3(.75) : (h > .87 ? vec3(.05, .07, .13) : vec3(.62, .60, .56)); r = h > .87 ? .25 : .9; }
		}
	} else if (ln.y > -.5) {
		vec2 p = vec2((abs(ln.x) > .5 ? lp.z : lp.x) + .5, lp.y) * vec2(abs(ln.x) > .5 ? boy.z : boy.x, boy.y);
		float px = max(fwidth(p.x), fwidth(p.y)), W = abs(ln.x) > .5 ? boy.z : boy.x;
		float bay = W / max(1.0, round(W / 3.3));
		vec2 q = vec2(abs(fract(p.x / bay) - .5) * bay, abs(fract((p.y - .3) / 3.0) - .5) * 3.0);
		float m = clamp((.78 - q.x) / px + .5, 0.0, 1.0) * clamp((.72 - q.y) / px + .5, 0.0, 1.0);
		m = mix(m, .24, smoothstep(.7, 2.6, px)) * step(p.y, boy.y - .7);
		float h = h31(vec3(floor(p.x / bay), floor((p.y - .3) / 3.0), rk.a * 131.0 + ln.x * 3.0 + ln.z));
		vec3 cam = h < .5 ? vec3(.30, .29, .27) : vec3(.035, .05, .07);
		c = mix(c * (.80 + .20 * smoothstep(0.0, 6.0, p.y)), cam, m);
		r = mix(.9, .15, m); ao = mix(.35, 1.0, smoothstep(-1.0, 12.0, p.y)); // dar sokakta alt katlar gokyuzunu az gorur
		EMISSION = vec3(1.0, .68, .34) * m * step(1.0 - gece * .5, h) * gece * 1.6;
	}
	if (ln.y < .5) EMISSION += c * vec3(1.0, .58, .26) * gece * exp(-lp.y * boy.y * .16) * .30;
	float mt = 0.0; hava_yuz(ln, ln.y > .5 ? .9 : .45, fract(rk.a * 71.0) * .5 + .3, c, r, mt);
	ALBEDO = c; ROUGHNESS = r; SPECULAR = .35; AO = ao; AO_LIGHT_AFFECT = 0.0;
}
