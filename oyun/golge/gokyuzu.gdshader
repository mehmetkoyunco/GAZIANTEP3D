shader_type sky;
render_mode use_half_res_pass;
// Gokyuzu: renk gecisi, gunes, ay, yildizlar, ince tul bulutlar ve hacimli bulutlar (yari cozunurlukte isin yuruyusu).
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform sampler3D iri : filter_linear, repeat_enable; // 4.6 km'de bir doseli bulut bicimi
uniform sampler3D ince : filter_linear, repeat_enable; // kenarlari tiftikleyen ince pay
uniform vec3 ust : source_color = vec3(.08, .27, .70);
uniform vec3 ufuk : source_color = vec3(.66, .80, .94);
uniform vec3 gunes_rengi : source_color = vec3(1.0, .93, .80);
uniform vec3 yon = vec3(0.0, 1.0, 0.0);
uniform float gece = 0.0;
uniform float bulut = .40; // ortunun payi: 0 acik, 1 kapali
uniform float koyu = 0.0; // yagmur bulutu
uniform float tul = .35;
uniform float sis = 0.0;
uniform float parlak = 1.0;
global uniform vec4 bulut_an; // xy bulutlarin kaymasi (m), z simsek. Genel degisken: her karede degisir ama yansima haritasini yeniden hesaplatmaz

const float YR = 6371000.0, ALT = 1050.0, KAL = 1050.0;
const vec3 AY = vec3(.4987, .7758, .3879);

float uzak(float y, float h) { float a = 2.0 * YR * h, b = YR * y; return a / (b + sqrt(b * b + a)); } // yer kuresi uzerinde h yukseklikteki tabakaya uzaklik
float ac(float v, float a, float b) { return clamp((v - a) / (b - a), 0.0, 1.0); }

float yogun(vec2 k, float h, bool pay) { // k: metre, h: tabaka icinde 0..1
	float o = textureLod(gurultu, k / 23000.0, 4.5).r * .62 + textureLod(gurultu, k / 7900.0 + .37, 5.0).g * .38; // yumusak ornek: ince ayrinti dikey tarak izi yapar
	float c = clamp(mix(-.34, 1.40, bulut) + (o - .5) * 2.3, 0.0, 1.0); if (c < .02 || h < 0.0 || h > 1.0) return 0.0;
	float pr = smoothstep(0.0, .09, h) * (1.0 - smoothstep(.25, 1.0, h / (.30 + .70 * c)));
	float s = textureLod(iri, vec3(k.x / 4600.0, .12 + h * .76, k.y / 4600.0), 0.0).r, d = ac(s * (.38 + .62 * pr) * step(.001, pr), 1.0 - c * .74, 1.0);
	if (pay && d > 0.0) { float y = h * KAL, e = textureLod(ince, vec3(k.x, y, k.y) / 560.0, 0.0).r * .62 + textureLod(ince, vec3(k.x, y, k.y) / 173.0 + .3, 0.0).r * .38; d = ac(d, e * .36 * (1.0 - d * .75), 1.0); }
	return d;
}
vec3 yurumek(vec3 d, float dag, int N, int A, out float T) { // bulut rengi, T: ardi ne kadar gorunur. N kaba adim, bulutun icinde A ince adim
	T = 1.0; vec3 L = vec3(0.0); if (d.y < .004) return L;
	float kal = KAL * mix(.62, 1.0, smoothstep(.45, .9, bulut)), t0 = uzak(d.y, ALT), dt = min(uzak(d.y, ALT + kal) - t0, 7000.0) / float(N), da = dt / float(A), co = dot(d, yon), ay = step(.5, gece); vec3 is = ay > .5 ? AY : yon;
	if (ay > .5) co = dot(d, AY);
	float faz = mix(.80, min(.42 / pow(1.42 - 1.18 * co, 1.5), 3.6), .5), kap = smoothstep(.72, 1.0, bulut); vec3 gr = gunes_rengi * (ay > .5 ? .05 : 1.0) * (1.0 - .93 * koyu) * mix(2.7, .55, kap);
	vec3 tavan = mix(ust * .8 + ufuk * .5, vec3(dot(ufuk, vec3(.38))), .45), taban = ufuk * .42 + ust * .10 + vec3(.055, .036, .022) * gece * .8; float ky = koyu * (1.0 - gece * .85); tavan *= 1.0 - .55 * ky; taban = mix(taban, taban * vec3(1.0, .99, .97), kap) * (1.0 - .50 * ky); // gece bulutlar sehrin isigini yansitir
	vec2 yy = is.xz / max(is.y, .18);
	for (int i = 0; i < N; i++) {
		float t = t0 + dt * (float(i) + .5); vec3 p = d * t; float yk = p.y + (p.x * p.x + p.z * p.z) / (2.0 * YR); if (yogun(p.xz + bulut_an.xy, (yk - ALT) / kal, false) + yogun(p.xz + d.xz * dt * .42 + bulut_an.xy, (yk + d.y * dt * .42 - ALT) / kal, false) <= 0.0) continue;
		for (int j = 0; j < A; j++) {
			t = t0 + dt * float(i) + da * (float(j) + dag); p = d * t; yk = p.y + (p.x * p.x + p.z * p.z) / (2.0 * YR); float h = (yk - ALT) / kal; vec2 k = p.xz + bulut_an.xy; float s = yogun(k, h, true); if (s <= .002) continue;
			float od = yogun(k + yy * 60.0, h + 60.0 / kal, false) * 90.0 + yogun(k + yy * 210.0, h + 210.0 / kal, false) * 230.0, u = od * .022 * (1.0 + kap * 2.0);
			float gol = exp(-u) * .78 + .30 * exp(-u * .20), toz = 1.0 - .45 * exp(-s * 7.0);
			float dal = kap > .01 ? textureLod(gurultu, k / vec2(5200.0, 3100.0) + .11, 0.0).b * .7 + textureLod(gurultu, k / 1400.0, 0.0).r * .3 : .5; // kapali havada alttan gorunen dalga
			vec3 C = gr * gol * faz * toz + mix(taban, tavan, smoothstep(.0, .8, h)) * mix(1.0, .42 + 1.15 * dal, kap); C += vec3(.75, .80, 1.0) * bulut_an.z * (.3 + dal);
			float a = 1.0 - exp(-s * da * .026); L += T * a * C; T *= 1.0 - a;
		}
		if (T < .012) { T = 0.0; break; }
	}
	float hz = exp(-t0 / 26000.0) * smoothstep(.004, .035, d.y); T = mix(1.0, T, hz); return L * hz; // ufka yaklastikca havanin mavisinde erir
}
void sky() {
	vec3 d = EYEDIR;
	if (AT_HALF_RES_PASS) {
		float T; float dag = AT_CUBEMAP_PASS ? .5 : fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(.06711056, .00583715))));
		vec3 L = yurumek(d, dag, AT_CUBEMAP_PASS ? 7 : (bulut > .9 ? 7 : 13), AT_CUBEMAP_PASS ? 2 : (bulut > .9 ? 3 : 4), T); COLOR = L; ALPHA = T;
	} else {
		float y = max(d.y, 0.0), s = max(dot(d, yon), 0.0), gun = 1.0 - gece; vec4 b = HALF_RES_COLOR; if (d.y < .0) b = vec4(0.0, 0.0, 0.0, 1.0);
		float alcak = 1.0 - smoothstep(.0, .45, yon.y), acik = 1.0 - smoothstep(.70, 1.0, bulut), yn = dot(normalize(d.xz + 1e-5), normalize(yon.xz + 1e-5)) * .5 + .5;
		vec3 uk = mix(ufuk, vec3(dot(ufuk, vec3(.30, .40, .30))) * vec3(.86, .88, 1.08), alcak * (1.0 - yn * yn) * .85 * gun * acik), c = mix(uk, ust, 1.0 - pow(1.0 - y, mix(3.2, 5.6, alcak * gun * acik))); // gun batarken sicak renk yalniz gunes tarafinda ve ufka yakin
		c += gunes_rengi * (pow(s, 6.0) * .115 * (1.0 + alcak * 1.9) + pow(s, 48.0) * .30 + pow(s, 700.0) * 1.4) * gun * acik;
		if (tul > .01 && d.y > .03) { // cok yuksekteki ince, taranmis bulutlar
			vec2 p = d.xz / (d.y + .10) * .9 + bulut_an.xy * .00002; p = vec2(p.x * .86 + p.y * .5, p.y * .86 - p.x * .5); vec2 w = textureLod(gurultu, p * .07, 5.0).rg - .5; float n = textureLod(gurultu, vec2(p.x * .10, p.y * .34) + w * .16, 2.5).r * .58 + textureLod(gurultu, vec2(p.x * .30, p.y * 1.5) + w * .30 + .3, 1.5).g * .30 + texture(gurultu, vec2(p.x * .8, p.y * 5.0) + w * .5 + .7).b * .12; // yumusak burulma: es yukselti cizgisi gibi kivrim olusmaz
			float k = smoothstep(.50, .86, n) * smoothstep(.40, .62, texture(gurultu, p * .045 + .6).g + tul * .25) * tul * smoothstep(.03, .22, d.y); c = mix(c, mix(ufuk * .9 + .12, gunes_rengi * 1.1 + .1, .6) * mix(1.0, .06, gece) * (1.0 + pow(s, 12.0) * .8), k * .75); }
		vec3 g = gunes_rengi * smoothstep(.99985, .99993, s) * 30.0 * gun * acik;
		if (gece > .01 && d.y > 0.0) {
			vec3 p = d * 210.0, q = floor(p); float r = fract(sin(dot(q, vec3(12.99, 78.23, 37.72))) * 43758.5);
			g += vec3(.9, .94, 1.0) * step(.9955, r) * smoothstep(.36, .02, length(p - q - .5)) * 1.5 * gece * smoothstep(.0, .3, d.y) * (.3 + .7 * fract(r * 971.0));
			float m = dot(d, AY); if (m > .9993) { vec3 e = normalize(cross(AY, vec3(0.0, 1.0, 0.0))), u = cross(e, AY); vec2 z = vec2(dot(d, e), dot(d, u)) / .0098; float rr = length(z); g += vec3(1.0, .97, .90) * smoothstep(1.02, .94, rr) * (.62 + .55 * texture(gurultu, z * .16 + .3).g) * 2.2 * gece; }
			g += vec3(.35, .40, .55) * pow(max(m, 0.0), 220.0) * .20 * gece;
		}
		c += g; c = c * b.a + b.rgb; c = mix(c, uk * .82, smoothstep(.0, -.06, d.y)); c = mix(c, uk, sis * (1.0 - .45 * y));
		COLOR = c * parlak;
	}
}
