shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, world_vertex_coords, cull_disabled;
#include "ortak.gdshaderinc"
// CUSTOM1: rgb renk, a: 0 beton cati, .38 cam, .5 duz boya, .63 oluklu sac (UV.x oluklara dik), 1 kiremit
uniform sampler2D beton : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D beton_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kiremit : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kiremit_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying vec3 wn;
varying flat vec4 rk;

void vertex() { wp = VERTEX; wn = NORMAL; rk = CUSTOM1; }

void fragment() {
	vec3 c = pow(rk.rgb, vec3(2.2)), nw = normalize(wn);
	float g = texture(gurultu, wp.xz / 23.0).g, g2 = texture(gurultu, wp.xz / 3.7).g;
	if (rk.a > .75) {
		vec4 t = texture(kiremit, vec2(UV.x, -UV.y) / 2.0);
		vec3 n = texture(kiremit_n, vec2(UV.x, -UV.y) / 2.0).xyz * 2.0 - 1.0;
		vec3 T = normalize(cross(vec3(0.0, 1.0, 0.0), nw)), Bt = cross(nw, T);
		vec3 k = t.rgb * c; k = mix(k, vec3(dot(k, vec3(.4, .4, .2))) * vec3(1.15, 1.0, .85), .30 + .25 * g2); ALBEDO = k * (.70 + g * .55);
		ROUGHNESS = t.a;
		nw = normalize(T * n.x + Bt * n.y + nw * max(n.z, .2));
	} else if (rk.a > .57 && rk.a < .70) { // boyali oluklu sac: 25 cm'lik dalga, 1 m'de bir ek, yer yer saydam serit ve pas
		float px = max(fwidth(UV.x), fwidth(UV.y)), yk = 1.0 - smoothstep(.04, .14, px), s = fract(UV.x * 4.0), n = (step(.12, s) * step(s, .26) - step(.54, s) * step(s, .68)), seri = step(.985, fract(UV.x / 7.6)) + step(fract(UV.x / 7.6), .125), ek = smoothstep(.03, .0, abs(fract(UV.x) - .5) * -1.0 + .5) * .25;
		vec3 T = normalize(cross(vec3(0.0, 1.0, 0.0), nw + vec3(1e-4, 0.0, 0.0))); float kir = smoothstep(.45, .75, texture(gurultu, vec2(UV.x * .35, UV.y * .03)).g) * .22 + (g - .5) * .18;
		c *= (1.0 - kir) * mix(.93, .86 + .20 * smoothstep(.12, .26, s) * smoothstep(.68, .54, s), yk) * (1.0 - ek * yk); if (nw.y > .5 && nw.y < .9995) c = mix(c, vec3(.42, .47, .48), min(seri, 1.0) * .75);
		ALBEDO = c; ROUGHNESS = .48; if (nw.y > .3) nw = normalize(nw + T * n * .55 * yk); else nw = normalize(nw + T * n * .5 * yk);
	} else if (rk.a > .30 && rk.a < .45) { // cam cati, testere disinin cami: 1.5 m'de bir kayit
		float px = max(fwidth(UV.x), .004), k = clamp(.5 - (min(abs(fract(UV.x / 1.5) - .5) * -1.5 + .75, 9.0) - .035) / px, 0.0, 1.0); ALBEDO = mix(vec3(.035, .05, .056) * (.8 + .5 * g), vec3(.55, .56, .56), k); ROUGHNESS = mix(.07, .5, k); SPECULAR = .7; EMISSION = vec3(1.0, .82, .55) * gece * .35 * (1.0 - k) * (.5 + g);
	} else if (rk.a > .20 && rk.a < .24) { // isikli parca: ucak uyari lambasi, isikli serit
		ALBEDO = c * .5; ROUGHNESS = .4; EMISSION = c * (.25 + 5.0 * gece);
	} else if (rk.a > .25) {
		ALBEDO = c * (.88 + g2 * .24);
		ROUGHNESS = .85;
	} else {
		vec4 t = texture(beton, wp.xz / 4.0);
		vec3 n = texture(beton_n, wp.xz / 4.0).xyz * 2.0 - 1.0;
		float su = smoothstep(.56, .66, texture(gurultu, wp.xz / 9.0 + rk.r).r);
		ALBEDO = t.rgb * c * (.80 + g * .42) * mix(1.0, .72, su);
		ROUGHNESS = t.a;
		nw = normalize(nw + vec3(n.x, 0.0, -n.y) * .6);
	}
	SPECULAR = .3;
	if (!FRONT_FACING) nw = -nw;
	if (hava.x + hava.y > .01) {
		vec3 k = ALBEDO; float r = ROUGHNESS, m = 0.0, gg = g * .6 + g2 * .4, dz = rk.a > .25 ? 0.0 : hava.x * smoothstep(.60 - .20 * hava.x, .68 - .14 * hava.x, texture(gurultu, wp.xz / 13.0 + rk.r * 3.0).g) * smoothstep(.95, .99, nw.y + .05); hava_yuz(nw, rk.a > .25 ? .6 : 1.0, gg, k, r, m); // dz: duz catida biriken su
		ALBEDO = k * (1.0 - .35 * dz * (1.0 - hava.y)); ROUGHNESS = mix(r, .05, dz * (1.0 - hava.y)); SPECULAR = mix(.3, .5, max(dz, hava.x * .5)); nw = normalize(mix(nw, vec3(0.0, 1.0, 0.0), dz * .95));
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
