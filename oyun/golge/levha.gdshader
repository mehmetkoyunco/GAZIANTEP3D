shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "ortak.gdshaderinc"
// Trafik levhalari. INSTANCE_CUSTOM.x * 16: levha no (araclar/2i_levha.py, 4 x 4 kare). Bicim alfadan; arka yuz galvaniz sac. Yansitici yuzey gece bisikletin ve sokagin isigini geri verir
uniform sampler2D levha : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying flat vec2 ko; varying vec3 wp;
void vertex() { float no = floor(INSTANCE_CUSTOM.x * 16.0); ko = vec2(mod(no, 4.0), floor(no / 4.0)) * .25; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = ko + clamp(UV, vec2(.010), vec2(.990)) * .25; vec4 t = textureGrad(levha, u, dFdx(UV) * .25, dFdy(UV) * .25); if (t.a < .5) discard;
	vec3 c = t.rgb, em = vec3(0.0); float r = .42, m = 0.0; if (!FRONT_FACING) { c = vec3(.30, .315, .33); r = .48; m = .5; NORMAL = -NORMAL; }
	else { float uz = length(VIEW * 1.0 - vec3(0.0)) * 0.0 + distance(wp, CAMERA_POSITION_WORLD); em = c * gece * (.10 + .85 * hava.w * smoothstep(95.0, 12.0, uz)); }
	vec3 N = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; float pay = gokyuzu_payi(wp.xz, 2.4); c *= .93 + .07 * h31(floor(wp * 7.0));
	if (hava.x + hava.y > .01) hava_yuz_ort(N, .4, .5, 1.0, c, r, m);
	ALBEDO = c; ROUGHNESS = r; METALLIC = m; SPECULAR = .5; AO = mix(.35, 1.0, pay); AO_LIGHT_AFFECT = 0.0; EMISSION = em + c * (sekme(pay) + sokak_isigi(wp.xz, 2.4) * .8);
}
