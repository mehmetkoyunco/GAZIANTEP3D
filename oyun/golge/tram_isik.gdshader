shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "ortak.gdshaderinc"
// Tramvay isigi: ustte yatay cizgi (dur), ortada nokta (hazirlan), altta dikey cizgi (gec). Rengi degil bicimi konusur, hep beyazdir.
// Ornek degeri: [devir, ilk yesilin basi, suresi, ikincisi: bas*16 + sure-14 (yoksa 0)]; tram_yuru.gd ayni pencereleri kullanir
global uniform float trafik_saat;
uniform float bitis = 230.0;
varying flat vec4 oz;
varying vec3 wp;
void vertex() {
	oz = INSTANCE_CUSTOM;
	if (distance(MODEL_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz) > bitis) VERTEX = vec3(0.0);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	int no = int(COLOR.r * 2.0 + .5); vec2 q = UV; float l = length(q), px = max(fwidth(UV.x), .002), cam = smoothstep(1.0 + px, 1.0 - px, l);
	float P = max(oz.x, 1.0), u = mod(trafik_saat - oz.y, P), k = floor(oz.w + .5), b1 = floor(k / 16.0), d1 = mod(k, 16.0) + 14.0, u1 = mod(trafik_saat - b1, P); bool iki = k > .5;
	bool gec = u < oz.z - 3.0 || (iki && u1 < d1 - 3.0), son = !gec && (u < oz.z || (iki && u1 < d1)), hazir = !gec && !son && (u > P - 2.5 || (iki && u1 > P - 2.5));
	float ya = no == 0 ? float(!gec && !son) : no == 1 ? float(son || hazir) : float(gec);
	vec2 s = no == 0 ? vec2(.70, .17) : vec2(.17, .70), a = abs(q) - s; float d = no == 1 ? l - .36 : max(a.x, a.y), sek = smoothstep(px, -px, d);
	vec2 le = fract(q * 8.0) - .5; float led = mix(.72, smoothstep(.46, .16, length(le)) * 1.6, smoothstep(.11, .03, px));
	float pay = gokyuzu_payi(wp.xz, 2.0); ALBEDO = mix(vec3(.010), vec3(.020, .022, .024) + sek * .03, cam); ROUGHNESS = mix(.6, .14, cam); SPECULAR = .5; AO = mix(.45, 1.0, pay);
	EMISSION = vec3(1.0, .97, .90) * ya * sek * cam * led * 3.4 * mix(1.0, .5, gece);
}
