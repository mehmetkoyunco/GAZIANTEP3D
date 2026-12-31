shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "ortak.gdshaderinc"
// Bahce duvari. COLOR.r parca: 0 alcak duvar, .2 yuksek duvarin ustu, .4 harpusta, .6 korkuluk, .8 ustteki demir. Ornek: rgb bina rengi, a tur (<.45 alcak + demir, <.7 yuksek duvar, yukarisi tas + demir)
uniform sampler2D siva : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform vec2 menzil = vec2(-1.0, 1e9);
varying flat vec4 oz;
varying vec3 wp;
varying vec3 yn;
varying float pr;
void vertex() {
	float uz = distance(MODEL_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz); oz = INSTANCE_CUSTOM; pr = COLOR.r; bool yuk = oz.a >= .45 && oz.a < .7;
	if ((uz < menzil.x && !IN_SHADOW_PASS) || uz >= menzil.y || (yuk ? pr > .5 : pr > .1 && pr < .3)) VERTEX = vec3(0.0);
	else if (!yuk && pr > .3 && pr < .5) VERTEX.y -= .55;
	yn = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; vec2 p = vec2(abs(wn.x) > abs(wn.z) ? wp.z : wp.x, wp.y); if (abs(wn.y) > .6) p = wp.xz; vec4 g = texture(gurultu, wp.xz / 7.0 + wp.y / 5.0);
	if (pr > .5) { ALBEDO = oz.a < .2 || oz.a > .85 ? vec3(.030, .031, .033) : fract(oz.a * 37.0) < .5 ? vec3(.16, .155, .15) : vec3(.045, .06, .05); ALBEDO = mix(ALBEDO, vec3(.16, .07, .03), smoothstep(.62, .75, g.g) * .5); ROUGHNESS = .5; METALLIC = .3; }
	else {
		vec3 c = pr > .3 ? vec3(.44, .43, .41) * (.8 + .4 * g.b) : oz.a >= .7 ? texture(tas, p / 2.4).rgb * 1.02 : texture(siva, p / 3.0).rgb * pow(oz.rgb, vec3(2.2)) * 1.12;
		float k = smoothstep(.75, -.05, yn.y + (g.r - .5) * .7); c *= mix(vec3(1.0), vec3(.60, .55, .48), k * .75); c *= 1.0 - .35 * smoothstep(.55, .75, texture(gurultu, vec2(p.x / 1.3, p.y / 9.0)).g) * step(pr, .3);
		ALBEDO = c; ROUGHNESS = .92; AO = mix(.55, 1.0, smoothstep(0.0, .5, yn.y)); AO_LIGHT_AFFECT = .25;
	}
	{ vec3 k = ALBEDO; float r = ROUGHNESS, m = METALLIC; hava_yuz(wn, .75, g.r, k, r, m); ALBEDO = k; ROUGHNESS = r; METALLIC = m; } SPECULAR = .4; EMISSION = ALBEDO * sokak_isigi(wp.xz, 1.0) * .7;
}
