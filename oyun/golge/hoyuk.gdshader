shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, world_vertex_coords;
#include "ortak.gdshaderinc"
// Kale hoyugu, hendek ve ic avlu zemini. CUSTOM0: toprak, kuru ot, kaya, cakil agirliklari. CUSTOM1: renk, golge
uniform sampler2DArray renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray kabart : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform sampler2D ince_t : filter_linear_mipmap_anisotropic, repeat_enable; // yakin ayrinti: toprak tanesi, ot yapragi
uniform sampler2D ince_tn : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ince_o : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ince_on : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp; varying vec3 wn; varying vec4 ag; varying vec4 rk;
void vertex() { wp = VERTEX; wn = NORMAL; ag = CUSTOM0; rk = CUSTOM1; }
void al(float kat, vec2 uv, vec2 dx, vec2 dy, float w, inout vec4 c, inout vec3 k) { if (w < .01) return; c += textureGrad(renk, vec3(uv, kat), dx, dy) * w; k += (textureGrad(kabart, vec3(uv, kat), dx, dy).xyz * vec3(2.0, 2.0, 1.0) - vec3(1.0, 1.0, 0.0)) * w; }
void fragment() {
	vec3 N = normalize(wn); vec2 P = wp.xz, dx = dFdx(P), dy = dFdy(P); mat2 M = mat2(vec2(.8, .6), vec2(-.6, .8));
	float g1 = texture(gurultu, P / 37.0).g, g2 = texture(gurultu, P / 11.0 + .3).r, g3 = texture(gurultu, P / 3.1).g, mk = smoothstep(.40, .60, g2), yk = smoothstep(16.0, 2.5, distance(wp, CAMERA_POSITION_WORLD)), bl = 1.0 + 2.5 * yk;
	vec4 a = ag; vec4 c[4]; vec3 k[4]; float kl[4] = { 6.0, 7.0, 5.0, 12.0 };
	a.x *= .75 + g3 * .5; a.y *= .55 + g1 * .5 + g3 * .4; a.w *= .7 + g2 * .6;
	for (int i = 0; i < 4; i++) {
		c[i] = vec4(0.0); k[i] = vec3(0.0); if (a[i] < .015) continue;
		if (i == 2) { // kaya: uc yonden kaplanir
			vec3 w = pow(abs(N), vec3(4.0)); w /= w.x + w.y + w.z; vec3 X = dFdx(wp) / 6.4, Y = dFdy(wp) / 6.4, Q = wp / 6.4;
			al(5.0, vec2(Q.z, -Q.y), vec2(X.z, -X.y), vec2(Y.z, -Y.y), w.x, c[i], k[i]); al(5.0, vec2(Q.x, -Q.y), vec2(X.x, -X.y), vec2(Y.x, -Y.y), w.z, c[i], k[i]); al(5.0, Q.xz, X.xz, Y.xz, w.y, c[i], k[i]);
		} else { vec2 q = M * P / 6.3; al(kl[i], P / 5.0, dx / 5.0 * bl, dy / 5.0 * bl, 1.0 - mk, c[i], k[i]); al(kl[i], q + .37, M * dx / 6.3 * bl, M * dy / 6.3 * bl, mk, c[i], k[i]); }
	}
	vec4 h = vec4(k[0].z, k[1].z, k[2].z, k[3].z) * .55 + a, b = max(h - (max(max(h.x, h.y), max(h.z, h.w)) - .22), 0.0) * step(.015, a); b /= b.x + b.y + b.z + b.w + 1e-5; // yuksek duran malzeme ustte kalir
	vec3 q = (k[0] * b.x + k[1] * b.y + k[2] * b.z + k[3] * b.w) * vec3(vec2(1.0 - .75 * yk), 1.0);
	if (yk > .01) { // fotografin ayrintisi yakinda yetmez: ince tane ve ot yapraklari eklenir
		vec3 t = texture(ince_t, P / 1.3).rgb, o = texture(ince_o, P / 1.5).rgb; float tl = t.g / max(textureLod(ince_t, P, 10.0).g, .05), ol = dot(o, vec3(.35, .55, .1)) / max(dot(textureLod(ince_o, P, 10.0).rgb, vec3(.35, .55, .1)), .05), cn = texture(gurultu, P * 2.3).r;
		c[0].rgb *= mix(1.0, tl * tl * (.72 + cn * .56), yk); c[1].rgb *= mix(1.0, .45 + .62 * ol, yk); c[2].rgb *= mix(1.0, tl * (.6 + cn * .8), yk); c[3].rgb *= mix(1.0, tl * (.55 + cn * .9), yk);
		q.xy += ((texture(ince_tn, P / 1.3).xy * 2.0 - 1.0) * (1.0 - b.y) + (texture(ince_on, P / 1.5).xy * 2.0 - 1.0) * b.y * .8) * yk;
	}
	vec4 t = c[0] * b.x + c[1] * b.y + c[2] * b.z + c[3] * b.w;
	vec3 r = t.rgb * vec3(rk.rgb) * 1.25 * (.80 + g1 * .40) * (.92 * b.x + .92 * b.y + .84 * b.z + .72 * b.w);
	r *= mix(vec3(.695, .82, 1.0), vec3(.84, .87, .92), b.y); // fotograflardaki bozumsu renk; kuru ot sarimsi kalir
	N = normalize(N + vec3(q.x, 0.0, -q.y) * 1.0);
	float pz = clamp(t.a, .6, 1.0), mt = 0.0; hava_yuz(N, 1.0, g1 * .5 + q.z * .5, r, pz, mt);
	ALBEDO = r; ROUGHNESS = pz; SPECULAR = .2; AO = rk.a * mix(.72, 1.0, smoothstep(.1, .55, q.z)); AO_LIGHT_AFFECT = .35;
	EMISSION = r * (projektor(gurultu, wp, wn.y) + sokak_isigi(P, 1.0) * .4);
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
}
