shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
#include "ortak.gdshaderinc"
// Isikli dukkan tabelasi. COLOR.r 1: yazili yuz, COLOR.g 1: demir aski. INSTANCE_CUSTOM: x tabela no, y tohum, z 1 ise ahsap, w tohum
uniform sampler2D tabela : source_color, filter_linear_mipmap_anisotropic, repeat_disable; // 4 x 24
uniform sampler2D tabela2 : source_color, filter_linear_mipmap_anisotropic, repeat_disable; // sanayi tabelalari 2 x 24 (no 96-143)
uniform sampler2D tabela3 : source_color, filter_linear_mipmap_anisotropic, repeat_disable; // kafe, hizli yemek, banka... 2 x 24 (no 144-191)
uniform sampler2D tabela4 : source_color, filter_linear_mipmap_anisotropic, repeat_disable; // galeri, tamir, kargo, giyim... 2 x 24 (no 192-239)
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
varying flat vec4 oz; varying vec3 wp;
void vertex() { oz = INSTANCE_CUSTOM; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float no = floor(oz.x + .5); vec2 o = vec2(mod(no, 4.0), floor(no / 4.0) * 85.0 / 512.0) * .25, b = vec2(.25, .25 * 85.0 / 512.0), u = clamp(UV, vec2(.004, .02), vec2(.996, .98));
	vec3 c; float r = .42, m = 0.0; vec4 g = texture(gurultu, vec2(wp.x + wp.z, wp.y) / 3.1); float yn = oz.w > .22 ? 1.0 : 0.0; // gece yanan tabela
	if (no > 191.5) { no -= 192.0; o = vec2(mod(no, 2.0) * .5, floor(no / 2.0) * 85.0 / 2048.0); b = vec2(.5, 85.0 / 2048.0); c = COLOR.r > .5 ? textureGrad(tabela4, o + u * b, dFdx(UV) * b, dFdy(UV) * b).rgb : textureLod(tabela4, o + vec2(.985, .5) * b, 2.0).rgb * .55 + .03; }
	else if (no > 143.5) { no -= 144.0; o = vec2(mod(no, 2.0) * .5, floor(no / 2.0) * 85.0 / 2048.0); b = vec2(.5, 85.0 / 2048.0); c = COLOR.r > .5 ? textureGrad(tabela3, o + u * b, dFdx(UV) * b, dFdy(UV) * b).rgb : textureLod(tabela3, o + vec2(.985, .5) * b, 2.0).rgb * .55 + .03; }
	else if (no > 95.5) { no -= 96.0; o = vec2(mod(no, 2.0) * .5, floor(no / 2.0) * 85.0 / 2048.0); b = vec2(.5, 85.0 / 2048.0); c = COLOR.r > .5 ? textureGrad(tabela2, o + u * b, dFdx(UV) * b, dFdy(UV) * b).rgb : textureLod(tabela2, o + vec2(.985, .5) * b, 2.0).rgb * .55 + .03; }
	else if (COLOR.r > .5) c = textureGrad(tabela, o + u * b, dFdx(UV) * b, dFdy(UV) * b).rgb;
	else { c = textureLod(tabela, o + vec2(.985, .5) * b, 2.0).rgb * .55 + .03; r = .55; }
	if (COLOR.g > .5) { c = vec3(.08); r = .5; m = .5; yn = 0.0; }
	vec3 em = COLOR.r > .5 ? c * gece * .75 * yn * (oz.z > .5 ? .35 : 1.0) : vec3(0.0);
	c *= .84 + .14 * g.r; c = mix(c, vec3(dot(c, vec3(.33))) * .8 + .05, .16 * smoothstep(.45, .8, g.g)); // toz ve solma
	if (oz.z > .5) r = .7;
	float pay = gokyuzu_payi(wp.xz, 3.0);
	hava_yuz(vec3(0.0, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0), .1, g.r, c, r, m); em += COLOR.r > .5 ? c * hava.w * .22 * yn * (1.0 - gece) * (oz.z > .5 ? .35 : 1.0) : vec3(0.0); // kapali havada tabelalar yanar
	ALBEDO = c; ROUGHNESS = r; METALLIC = m; SPECULAR = .45; AO = mix(.15, 1.0, pay); AO_LIGHT_AFFECT = 0.0; EMISSION = em + c * (sekme(pay) * 1.2 + sokak_isigi(wp.xz, 3.0) * .7);
}
