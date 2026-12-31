shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, world_vertex_coords;
#include "ortak.gdshaderinc"
// Tramvay hattinin saydam parcalari (araclar/20_tram.mjs). CUSTOM0.r * 255 = tur * 16
// tur: 0 havadaki tel (NORMAL telin yonu, UV.x yani -1..1, UV.y yaricapi mm), 1 tel cit (UV boyuna, yukari m; UV2.x boyu), 2 makas rayi (UV.x ray basinin ortasindan yana)
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying flat vec4 rk;
varying float tel;
void vertex() {
	rk = CUSTOM0; int tur = int(CUSTOM0.r * 255.0 + .5) >> 4; vec3 g = CAMERA_POSITION_WORLD - VERTEX; float uz = max(length(g), .01); tel = 1.0;
	if (tur == 0) { vec3 e = cross(NORMAL, g / uz); float r = UV.y * .001, en = max(r, uz * .62 * 2.0 / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]))); VERTEX += e / max(length(e), .05) * UV.x * en; tel = r / en * smoothstep(460.0, 300.0, uz); NORMAL = vec3(0.0, 1.0, 0.0); }
	else if (tur == 2) VERTEX += g / uz * min(.012 + uz * .0045, 1.5);
	wp = VERTEX;
}
float cubuk(float x, float ad, float g, float w) { // ad aralikli, g kalinliginda cubuklarin w genisligindeki ortalama ortusu
	vec2 q = vec2(x + w * .5, x - w * .5) + g * .5, k = floor(q / ad), f = k * g + min(q - k * ad, vec2(g)); return clamp((f.x - f.y) / w, 0.0, 1.0);
}
float ince(float x, float g, float pu) { return mix(clamp((g - x) / pu + .5, 0.0, 1.0), 2.0 * g / pu * max(0.0, 1.0 - x / pu), smoothstep(g * 1.4, g * 2.8, pu)); }
void fragment() {
	int tur = int(rk.r * 255.0 + .5) >> 4; vec4 g1 = texture(gurultu, wp.xz / 5.3 + wp.y * .1);
	if (tur == 0) { ALBEDO = vec3(.022, .019, .017); ROUGHNESS = .5; METALLIC = .3; ALPHA = min(tel * 1.5, 1.0); }
	else if (tur == 1) {
		vec2 w = max(fwidth(UV), vec2(.0008)); float kat = 0.0; for (int i = 0; i < 3; i++) kat = max(kat, cubuk(UV.y - .12 - float(i) * .40, 50.0, .022, w.y) * .85); // yatay kivrimlar
		float dk = cubuk(UV.x, .05, .0052, w.x), yt = max(cubuk(UV.y, .20, .0060, w.y), kat * .8); ALPHA = clamp(1.0 - (1.0 - dk) * (1.0 - yt), 0.0, 1.0); ALPHA *= smoothstep(260.0, 180.0, length(CAMERA_POSITION_WORLD - wp));
		ALBEDO = vec3(.020, .125, .075) * (.85 + .3 * g1.g); ROUGHNESS = .45; EMISSION = ALBEDO * sokak_isigi(wp.xz, 1.0);
	} else {
		float x = abs(UV.x), pu = max(fwidth(UV.x), .0006), bas = min(ince(x, .035, pu) * 1.25, 1.0), par = mix(smoothstep(.030, .012, x), .62, smoothstep(.02, .07, pu)), gol = smoothstep(.105, .045, x) * .72;
		ALBEDO = mix(vec3(.05, .045, .038), mix(vec3(.105, .075, .058), vec3(.50, .49, .48), par), bas); METALLIC = bas * mix(.25, .92, par); ROUGHNESS = mix(.85, mix(.62, .20, par), bas); ALPHA = max(bas, gol * smoothstep(.10, .02, pu)); EMISSION = ALBEDO * sokak_isigi(wp.xz, 0.0) * .5;
	}
	if (hava.x > .01) ROUGHNESS = mix(ROUGHNESS, .22, hava.x * .5);
}
