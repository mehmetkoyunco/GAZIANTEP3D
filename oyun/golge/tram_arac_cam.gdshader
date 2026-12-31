shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "tram_arac_ortak.gdshaderinc"
// Tramvay camlari (yakin model): koyu, sokagi yansitir; kaplamanin boyali yeri onlari zaten orter
varying vec3 wp;
varying vec3 yp;
varying flat float pn;
void vertex() { pn = COLOR.r * 4.0; oynat(CUSTOM0, VERTEX, NORMAL); yp = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 V = normalize(VIEW), N = normalize(NORMAL); if (dot(N, V) < 0.0) N = -N; NORMAL = N; float f = pow(1.0 - clamp(dot(N, V), 0.0, 1.0), 5.0), pay = gokyuzu_payi(wp.xz, 2.0); vec3 wn = (INV_VIEW_MATRIX * vec4(N, 0.0)).xyz, wv = (INV_VIEW_MATRIX * vec4(V, 0.0)).xyz; bool on = pn > 1.5;
	float koyu = on ? .30 : .52; if (on && yp.y > 2.66) koyu = .40; ALPHA = mix(koyu, 1.0, f * .85) * (FRONT_FACING ? 1.0 : .55); ALBEDO = vec3(.010, .013, .014); ROUGHNESS = .035; SPECULAR = .75; vec4 cv = cevre(reflect(-wv, wn), pay, wp); RADIANCE = cv; AO = mix(.4, 1.0, pay); AO_LIGHT_AFFECT = 0.0; EMISSION = vec3(0.0);
	if (hava.z > .01) { vec2 q = floor(vec2(yp.z, yp.y) * 55.0); float d = step(1.0 - .10 * hava.z, h21(q)); ALBEDO = mix(ALBEDO, vec3(.35), d * .35); ALPHA = clamp(ALPHA + d * .12, 0.0, 1.0); }
}
