shader_type canvas_item;
#include "ortak.gdshaderinc"
uniform sampler2DArray harita : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray uzak_harita : filter_linear_mipmap, repeat_disable;
uniform vec2 konum = vec2(0.0);
uniform float aci = 0.0;
uniform float yaricap = 140.0;
uniform float ok = 1.0;
vec4 uzak(vec2 uv, float k) { vec2 q = uv * 2.0, a = clamp(floor(q), 0.0, 1.0); return textureLod(uzak_harita, vec3(q - a, a.x + a.y * 2.0), k); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p), px = fwidth(r);
	float c = cos(aci), s = sin(aci);
	vec2 q = vec2(p.x * c + p.y * s, -p.x * s + p.y * c) * yaricap + konum;
	float mp = yaricap * px; // bir piksel kac metre
	vec3 k = vec3(.13, .125, .12);
	if (mp < 6.0 && ayrintili(q)) {
		vec2 kq = (q - SEHIR) / 240.0;
		vec4 h = (textureLod(harita, vec3((fract(kq) * 480.0 + 16.0) / 512.0, kare_no(kq)), max(log2(mp / .5), 0.0)) - .5) * 16.0; float w = max(mp, .5);
		k = mix(k, vec3(.17, .30, .15), smoothstep(w, -w, h.b));
		k = mix(k, vec3(.12, .30, .42), uzak((q - SEHIR) / 24000.0, 0.0).a);
		k = mix(k, vec3(.33, .31, .28), smoothstep(w, -w, h.a));
		k = mix(k, h.g > 0.0 ? vec3(.86, .74, .55) : (h.g > -5.0 ? vec3(.62, .50, .36) : (h.g > -5.46 ? vec3(.50, .51, .54) : vec3(.93, .92, .88))), smoothstep(w, -w, h.r));
	} else {
		vec2 uv = (q - SEHIR) / 24000.0; vec4 h = uzak(uv, max(log2(mp / 5.86), 0.0)); float w = max(mp, 3.0);
		k = mix(k, vec3(.17, .30, .15), h.g); k = mix(k, vec3(.25, .24, .22), h.b * .8); k = mix(k, vec3(.12, .30, .42), h.a);
		k = mix(k, vec3(.93, .92, .88), smoothstep(w, -w, (h.r - .5) * 48.0 - mp * .3) * mix(1.0, .5, smoothstep(5.0, 25.0, mp)));
		if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) k = vec3(.10);
	}
	// oyuncu oku
	vec2 o = p * 13.0;
	float d = max(abs(o.x) - (o.y + 1.15) * .52, o.y - .78 + (.55 - abs(o.x)) * .75);
	k = mix(k, vec3(1.0), smoothstep(.22, .12, d) * ok); k = mix(k, vec3(.90, .12, .09), smoothstep(.06, -.04, d) * ok);
	k = mix(k, vec3(1.0, .96, .88), smoothstep(px * 1.5, 0.0, abs(r - .972) - .012));
	COLOR = vec4(k, smoothstep(1.0, 1.0 - px * 1.5, r) * .95);
}
