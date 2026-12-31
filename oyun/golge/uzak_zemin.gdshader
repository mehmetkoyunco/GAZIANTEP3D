shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, world_vertex_coords;
#include "ortak.gdshaderinc"
uniform sampler2DArray harita : filter_linear_mipmap_anisotropic, repeat_disable; // R yol mesafesi +-24 m, G yesil, B yerlesim, A su
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform sampler2D toprak : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 alan; // xz baslangic, xz boy
varying vec3 wp;
void vertex() { // UV: 480 m'lik parcanin sirasi; ayrintisi yuklendiyse bu kopya cizilmez
	wp = VERTEX;
	if (texelFetch(yuklu, ivec2(UV + .5), 0).r > .5) VERTEX = vec3(0.0, -9000.0, 0.0);
}
void fragment() {
	vec2 P = wp.xz, uv = (P - alan.xy) / alan.zw;
	vec2 ic = step(vec2(0.0), uv) * step(uv, vec2(1.0)); float iy = ic.x * ic.y;
	vec2 uq = clamp(uv, .001, .999) * 2.0, uk = min(floor(uq), 1.0); vec4 h = textureGrad(harita, vec3(uq - uk, uk.x + uk.y * 2.0), dFdx(uv) * 2.0, dFdy(uv) * 2.0); h.gba *= iy;
	float dy = (h.r - .5) * 48.0, px = max(length(dFdx(P)), length(dFdy(P)));
	float g1 = texture(gurultu, P / 90.0).g, g2 = texture(gurultu, P / 700.0).r, g3 = texture(gurultu, P / 2600.0).r;
	// Antep kirmizi topragi ve fistik/zeytin bahceleri
	vec4 kt = kir_topragi(P, g1, g2, g3); vec3 kir = kt.rgb; float th = kt.a;
	float an = th * 1.57; vec2 pm = (floor(P / 210.0 + (g2 - .5) * .35) + .5) * 210.0, b = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * (P - pm) / 9.0;
	float ag = smoothstep(.30, .20, length(fract(b) - .5)) * step(.38, th);
	kir = mix(kir, vec3(.075, .115, .040) * (.8 + g1 * .5), mix(ag, .13 * step(.38, th), smoothstep(1.2, 4.0, px)));
	vec3 seh = mix(vec3(.30, .275, .24), vec3(.23, .20, .16), g1);
	float kent = smoothstep(.05, .45, h.b); // yakin zeminle ayni sinir
	vec3 c = mix(kir, seh, kent);
	c = mix(c, mix(vec3(.077, .167, .032), vec3(.122, .212, .038), g1), h.g * .95);
	float aa = max(px, 1.2);
	c = mix(c, vec3(.125, .125, .13) * (.85 + g1 * .3), clamp(.5 - dy / aa, 0.0, 1.0) * iy);
	c = mix(c, vec3(.03, .085, .10), h.a);
	ALBEDO = c * mix(vec3(1.0), texture(toprak, P / 13.0).rgb / max(textureLod(toprak, P, 10.0).rgb, vec3(.03)), .35 * smoothstep(1.0, .1, px));
	float rz = mix(.95, .12, h.a), mt = 0.0; { vec3 k = ALBEDO; hava_yuz(vec3(0.0, 1.0, 0.0), 1.0 - h.a, g1 * .6 + g2 * .4, k, rz, mt); ALBEDO = mix(k, mix(k, vec3(.30, .30, .31), .55 * hava.y), clamp(.5 - dy / aa, 0.0, 1.0) * iy); rz = mix(rz, .55, hava.x); } // karda yollar daha koyu
	EMISSION = vec3(1.0, .56, .23) * gece * iy * (clamp(.5 - dy / max(px, 3.0), 0.0, 1.0) * .20 + smoothstep(20.0, 0.0, dy) * h.b * .045);
	ROUGHNESS = rz; SPECULAR = .3; AO = mix(1.0, .60, kent * (1.0 - h.g)); AO_LIGHT_AFFECT = .12;
}
