shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, world_vertex_coords;
#include "ortak.gdshaderinc"
// Fotograflardan alinan gercek taslar (Kale ve camiler). CUSTOM0: doku katmani, eski/yeni tas siniri (yukseklik / 51), kir, gece isigi. CUSTOM1: renk, dip golgesi
// Katman 255: dokusuz parca; o zaman ikinci ve ucuncu deger puruz ve metal
uniform sampler2DArray renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray kabart : filter_linear_mipmap_anisotropic, repeat_enable; // normal xy, yukseklik
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform sampler2D ince_n : filter_linear_mipmap_anisotropic, repeat_enable; // yakindan gorunen tas pururu
const float PAR[16] = { .74, .76, .66, .70, .66, .85, .8, .8, .96, .96, .96, 1.0, .75, 1.0, .96, .85 };
varying vec3 wp; varying vec3 wn; varying flat vec4 oz; varying vec4 rk;
void vertex() { wp = VERTEX; wn = NORMAL; oz = CUSTOM0; rk = CUSTOM1; }
void fragment() {
	int kat = int(oz.x * 255.0 + .5);
	vec3 N = normalize(wn), c, T = abs(N.y) > .999 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), N)), B = cross(N, T);
	float ao = rk.a;
	if (kat < 255) {
		vec2 uv = UV, dx = dFdx(UV), dy = dFdy(UV), s = vec2(dot(wp, T), dot(wp, B)); // s: yuzeyde metre
		float yk = smoothstep(11.0, 1.8, distance(wp, CAMERA_POSITION_WORLD)), n = kat == 0 ? 21.0 : 18.0;
		float g = texture(gurultu, s / 23.0).g, g2 = texture(gurultu, vec2(s.x * .19, s.y * .021)).g, g3 = texture(gurultu, s / 8.3 + .41).r;
		if (kat < 5 || kat == 15) { // her tas sirasi baska yerden ve biraz baska olcekte alinir: desen hic tekrar etmez
			float r = floor(uv.y * n), a = h21(vec2(r, 3.7)), b = h21(vec2(r, 91.3)), k = .88 + .24 * h21(vec2(r, 47.1));
			uv = vec2(uv.x * k + a * 7.0, (floor(b * n) + fract(uv.y * n)) / n); dx.x *= k; dy.x *= k;
		}
		vec4 t = textureGrad(renk, vec3(uv, float(kat)), dx, dy); vec3 h = textureGrad(kabart, vec3(uv, float(kat)), dx, dy).xyz; vec2 q = (h.xy * 2.0 - 1.0) * (1.0 - .45 * yk);
		c = t.rgb * rk.rgb * 1.25 * PAR[kat] * (.80 + g * .40);
		float eski = 1.0;
		if (oz.y < .995) { // onarilmis duvar: ustte yeni taslar, altta basamakli bir sinirla eski taslar
			float x = floor(s.x / 1.3), k = oz.y * 51.0 + (h21(vec2(x, 5.1)) + texture(gurultu, vec2(x * .061, .3)).g * 2.0 - 1.6) * 2.4;
			eski = step(floor(wp.y / .3556) * .3556, k); c *= mix(vec3(1.10, 1.09, 1.07), vec3(.88, .86, .83), eski);
		}
		float tn = texture(gurultu, s * 1.9).r;
		float kir = oz.z * mix(.35, 1.0, eski), lk = smoothstep(.36, .74, g2 * .55 + g3 * .30 + tn * .20) * kir; // yagmurun akittigi koyu izler, lekeler
		c = mix(c, c * mix(vec3(.62, .59, .55), vec3(.60, .49, .40), smoothstep(.45, .65, g) * step(.9, oz.z)), lk);
		c *= 1.0 - kir * .22 * smoothstep(.45, .75, g3);
		c *= 1.0 + (tn - .5) * .55 * yk;
		ROUGHNESS = clamp(t.a + .1, 0.0, 1.0); SPECULAR = .25;
		ao *= mix(.75, 1.0, smoothstep(.15, .55, h.z));
		q += (texture(ince_n, s / 1.15).xy * 2.0 - 1.0) * .8 * yk;
		N = normalize(T * q.x + B * q.y + N * sqrt(max(1.0 - dot(q, q), .05)));
	} else { c = pow(rk.rgb, vec3(2.2)) * (.80 + .40 * texture(gurultu, vec2(dot(wp, T), dot(wp, B)) / 2.3).g); ROUGHNESS = oz.y; METALLIC = oz.z; }
	{ float r = ROUGHNESS, m = METALLIC; hava_yuz(N, .9, texture(gurultu, wp.xz / 7.0 + wp.y / 9.0).g, c, r, m); ROUGHNESS = r; METALLIC = m; }
	ALBEDO = c; AO = ao; AO_LIGHT_AFFECT = .30;
	EMISSION = c * (projektor(gurultu, wp, N.y) * oz.w + sokak_isigi(wp.xz, 2.0) * .5);
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
}
