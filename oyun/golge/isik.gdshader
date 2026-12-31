shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "ortak.gdshaderinc"
// Trafik isiklari. Parcalar, kumeler ve ornek degerleri: isik.gd
global uniform float trafik_saat; // trafik.gd ile ayni saat: isigin rengi butun sehirde tek formulden cikar
uniform vec2 menzil = vec2(-1.0, 1e9);
varying flat vec4 oz;
varying flat float toh;
varying flat int kume;
varying vec3 wp;

void vertex() {
	float uz = distance(MODEL_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz); oz = INSTANCE_CUSTOM; int tur = int(floor(oz.w + .001)); kume = int(COLOR.g * 8.0 + .5); float kol = fract(oz.w + .001) * 10.0;
	toh = h21(floor((MODEL_MATRIX[3].xz + 24.0) / 48.0));
	bool var_ = kume == 0 || kume == 3 ? tur < 2 : kume == 1 ? tur > 2 : kume == 2 ? tur == 2 : kume == 4 ? tur != 2 : tur == 0 || tur == 2 || tur == 3; int p = int(COLOR.r * 16.0 + .5);
	if (p == 4 && toh > .62) var_ = false; if (p == 5 && toh > .45 && toh < .75) var_ = false;
	VERTEX.x -= COLOR.b * (kol - 2.0); if (!var_ || (uz < menzil.x && !IN_SHADOW_PASS) || uz >= menzil.y) VERTEX = vec3(0.0);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float dogru(vec2 p, vec2 a, vec2 b) { vec2 e = b - a; return length(p - a - e * clamp(dot(p - a, e) / dot(e, e), 0.0, 1.0)); }
float adam(vec2 p, bool yurur) { // yaya simgesi (isaretli uzaklik)
	float d = length(p - vec2(0.0, .62)) - .15; d = min(d, dogru(p, vec2(0.0, .32), vec2(0.0, -.06)) - .15);
	if (yurur) { d = min(d, dogru(p, vec2(.02, -.10), vec2(.30, -.70)) - .085); d = min(d, dogru(p, vec2(-.02, -.10), vec2(-.26, -.68)) - .085); d = min(d, dogru(p, vec2(.06, .34), vec2(.36, .02)) - .065); d = min(d, dogru(p, vec2(-.06, .34), vec2(-.32, .04)) - .065); }
	else { d = min(d, dogru(p, vec2(.09, -.10), vec2(.09, -.72)) - .085); d = min(d, dogru(p, vec2(-.09, -.10), vec2(-.09, -.72)) - .085); d = min(d, dogru(p, vec2(.20, .34), vec2(.24, -.10)) - .06); d = min(d, dogru(p, vec2(-.20, .34), vec2(-.24, -.10)) - .06); }
	return d;
}
float rakam(vec2 p, int n) { // yedi parcali rakam: p -1..1 (en dar, boy tam)
	int m[10] = int[](119, 36, 93, 109, 46, 107, 123, 37, 127, 111); int b = m[n]; float d = 9.0; const float w = .55, h = .86;
	if ((b & 1) > 0) d = min(d, dogru(p, vec2(-w, h), vec2(w, h))); if ((b & 2) > 0) d = min(d, dogru(p, vec2(-w, h), vec2(-w, 0.0))); if ((b & 4) > 0) d = min(d, dogru(p, vec2(w, h), vec2(w, 0.0)));
	if ((b & 8) > 0) d = min(d, dogru(p, vec2(-w, 0.0), vec2(w, 0.0))); if ((b & 16) > 0) d = min(d, dogru(p, vec2(-w, 0.0), vec2(-w, -h))); if ((b & 32) > 0) d = min(d, dogru(p, vec2(w, 0.0), vec2(w, -h))); if ((b & 64) > 0) d = min(d, dogru(p, vec2(-w, -h), vec2(w, -h)));
	return d;
}

void fragment() {
	int p = int(COLOR.r * 16.0 + .5), no = int(COLOR.a * 8.0 + .5); vec3 N = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), c, em = vec3(0.0); float r = .5, m = 0.0, sp = .5;
	float P = max(oz.x, 1.0), u = mod(trafik_saat - oz.y, P), g = oz.z; bool yesil = u < g, sari = (u >= g && u < g + 3.0) || u > P - 1.5, kirmizi = u >= g + 3.0;
	float yg = u > g + 5.0 && u < P - 7.0 ? 1.0 : 0.0, yan = u > P - 11.0 ? step(.5, fract(trafik_saat * 1.6)) : 1.0; // yayaya yesil ve son 4 saniyede yanip sonmesi
	vec3 boya = toh < .5 ? vec3(.030, .068, .052) : toh < .78 ? vec3(.33, .335, .34) : vec3(.022, .023, .025); // koyu yesil, galvaniz, siyah
	if (p == 0) { c = boya * (.92 + .16 * h21(floor(wp.xz * 3.0) + floor(wp.y * 4.0))); m = toh < .5 ? .1 : .45; r = .42; c = mix(c, vec3(.19, .165, .135), .35 * smoothstep(.55, .0, wp.y - (MODEL_MATRIX[3].y))); }
	else if (p == 1) { c = COLOR.a > .9 ? vec3(.62, .40, .02) : toh < .5 ? vec3(.024, .040, .032) : vec3(.014); r = .45; }
	else if (p == 3) { c = vec3(.012); r = .75; if (FRONT_FACING) c = toh < .5 ? vec3(.022, .036, .029) : vec3(.014); }
	else if (p == 5) { c = vec3(.010); r = .6; }
	else if (p == 2) {
		vec2 q = UV; float l = length(q), px = max(fwidth(UV.x), .002), cam = smoothstep(1.0 + px, 1.0 - px, l), ya = 0.0; vec3 k;
		if (no == 0) { k = vec3(1.0, .012, .006); ya = kirmizi ? 1.0 : 0.0; } else if (no == 1) { k = vec3(1.0, .42, .015); ya = sari ? 1.0 : 0.0; } else if (no == 2) { k = vec3(.02, 1.0, .50); ya = yesil ? 1.0 : 0.0; }
		else if (no == 3) { k = vec3(1.0, .012, .006); ya = 1.0 - yg; } else { k = vec3(.03, 1.0, .50); ya = yg * yan; }
		float s = 1.0; if (no > 2) s = smoothstep(.03 + px, .03 - px, adam(q * vec2(1.15, 1.0), no == 4)); // yaya simgesi
		vec2 le = fract(q * 9.0) - .5; float led = mix(.72, smoothstep(.46, .18, length(le)) * 1.55, smoothstep(.10, .03, px)); // LED taneleri
		c = mix(vec3(.012), k * .055 + .012, cam); r = mix(.6, .16, cam); em = k * ya * s * cam * led * (no > 2 ? 2.6 : 3.3) * mix(1.0, .55, gece);
	} else if (p == 4) { // kalan sure
		float ka = yesil ? g - u : P - u; int n = int(ceil(ka)); vec2 q = UV * vec2(1.25, 1.28); float px = max(fwidth(q.x), .004) * 1.6, d = 9.0; if (n < 100) { d = rakam((q - vec2(.60, 0.0)) / vec2(.52, 1.0), n % 10); if (n > 9) d = min(d, rakam((q + vec2(.60, 0.0)) / vec2(.52, 1.0), (n / 10) % 10)); }
		c = vec3(.010); r = .25; em = (yesil ? vec3(.03, 1.0, .45) : vec3(1.0, .02, .01)) * smoothstep(.13 + px, .13 - px, d) * 3.0 * mix(1.0, .5, gece) * (sari && !kirmizi ? 0.0 : 1.0); }
	float pay = gokyuzu_payi(wp.xz, wp.y - MODEL_MATRIX[3].y); if (!FRONT_FACING) NORMAL = -NORMAL;
	if (hava.y > .01 && p != 2 && p != 4) { float kr = hava.y * smoothstep(.5, .85, N.y); c = mix(c, vec3(.80, .83, .88), kr); r = mix(r, .85, kr); m *= 1.0 - kr; }
	ALBEDO = c; ROUGHNESS = r; METALLIC = m; SPECULAR = sp; AO = mix(.45, 1.0, pay); EMISSION = em + c * (sekme(pay) + sokak_isigi(wp.xz, 3.0) * (.55 + .45 * N.y)) * (1.0 - m * .6);
}
