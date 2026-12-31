shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "ortak.gdshaderinc"
// Insanlar (insan.gd). COLOR: r malzeme, g ortam golgesi, b tur (/255). UV, UV2.x: durustaki yer (desen icin). CUSTOM0 kemikler, CUSTOM1 agirliklar.
// Malzeme: 0 ten 1 sac 2 ust 3 alt 4 ayakkabi 5 canta, kemer 6 ic gomlek 7 basortusu, kasket 8 goz 9 taban 10 kask 11 kask ici 12 corap 13 eldiven 14 sort 15 semsiye 16 semsiyenin sapi 17 eldeki cekic ya da cay bardagi
// Tur: 0 gomlek 1 mont 2 genc 3 yasli 4 takim 5 pardosu 6 tunik 7 kot 8 bluz 9 oglan 10 kiz 11 surucu 13 usta
uniform sampler2D hareket : filter_nearest, repeat_disable; // 54 x kare: kemik matrisleri
uniform vec2 klip[16]; // ilk kare, kare sayisi
uniform bool tek = false; // surucu: hareket dokusunun tek satiri
uniform bool kaba = false; // uzak basamak: kareler arasi gecis yok
uniform bool goz = false; // surucunun gozunden: bas ve govde gorunmez, golgesi kalir
uniform float kapali = 0.0; // surucu ustu ortulu yerde (tunel)
uniform vec3 sem_t; // semsiyenin tepesi ve ekseni (durustaki yerde)
uniform vec3 sem_e;
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform sampler2D forma : filter_linear_mipmap_anisotropic, repeat_disable;
varying flat float th;
varying flat float karan; // tunelde
varying flat float trm; // tramvayin icinde (ornek degerinde +4)
varying flat float kis; // kislik giyinmis: uzun kol, atki, bere (ornek degerinde +2; surucude kar ortusuyle)
varying vec3 wp;
varying vec3 yer;
varying vec3 yn;
varying float gz;

void ekle(vec4 KE, vec4 AG, int r, float w, inout vec4 a, inout vec4 b, inout vec4 c) {
	for (int i = 0; i < 4; i++) { float g = AG[i] * w; if (g < .004) continue; int k = int(KE[i] * 255.0 + .5) * 3; a += texelFetch(hareket, ivec2(k, r), 0) * g; b += texelFetch(hareket, ivec2(k + 1, r), 0) * g; c += texelFetch(hareket, ivec2(k + 2, r), 0) * g; }
}
void oynat(vec4 KE, vec4 AG, float v, float w, inout vec4 a, inout vec4 b, inout vec4 c) {
	int k = int(v); int n = int(klip[k].y), o = int(klip[k].x); float f = fract(v) * float(n); int i = int(f); f -= float(i);
	if (kaba) { ekle(KE, AG, o + (f > .5 ? (i + 1) % n : i), w, a, b, c); return; }
	ekle(KE, AG, o + i, w * (1.0 - f), a, b, c); ekle(KE, AG, o + (i + 1) % n, w * f, a, b, c);
}
void vertex() {
	vec4 a = vec4(0.0), b = vec4(0.0), c = vec4(0.0), oz = INSTANCE_CUSTOM; yer = vec3(UV, UV2.x); yn = NORMAL; gz = 0.0; karan = tek ? kapali : 0.0; kis = tek ? smoothstep(.35, .55, hava.y) : mod(floor(oz.x * .5), 2.0); trm = !tek && abs(COLOR.r * 255.0 - 15.5) > 1.0 ? mod(floor(oz.x * .25), 2.0) : 0.0;
	if (tek) { ekle(CUSTOM0, CUSTOM1, 0, 1.0, a, b, c); th = .37; if (goz && !IN_SHADOW_PASS) for (int i = 0; i < 4; i++) { int k = int(CUSTOM0[i] * 255.0 + .5); if ((k > 0 && k < 5) || k == 7) gz += CUSTOM1[i]; } }
	else { th = fract(oz.x); karan = mod(floor(oz.x), 2.0); if (oz.w < .996) oynat(CUSTOM0, CUSTOM1, oz.y, 1.0 - oz.w, a, b, c); if (oz.w > .004) oynat(CUSTOM0, CUSTOM1, oz.z, oz.w, a, b, c); }
	if (abs(COLOR.r * 255.0 - 15.0) < .4) { // semsiye acilirken: kumas sapa yatiktan gergine. Aciklik ornek degerinde: x = tohum + 2 * (0..16)
		float ak = clamp(floor(oz.x * .5) / 16.0, 0.0, 1.0); vec3 d = VERTEX - sem_t; float b = dot(d, sem_e); vec3 y = d - sem_e * b; float r = length(y); VERTEX = sem_t + y * mix(.09, 1.0, ak) + sem_e * mix(-r * .92, b, ak); }
	if (!tek && abs(COLOR.b * 255.0 - 6.0) < .4 && abs(COLOR.r * 255.0 - 5.0) < .4) { // elinde poset olan kolunu kaldirirsa (telefon, semsiye) poset gorunmez
		int k = int(oz.w > .5 ? oz.z : oz.y); if (k == 3 || k == 4 || k > 6) VERTEX = CUSTOM1.xyz * 0.0 + vec3(0.0, 1.1, 0.0); }
	vec4 p = vec4(VERTEX, 1.0); VERTEX = vec3(dot(a, p), dot(b, p), dot(c, p)); NORMAL = normalize(vec3(dot(a.xyz, NORMAL), dot(b.xyz, NORMAL), dot(c.xyz, NORMAL)));
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 L(float r, float g, float b) { vec3 s = vec3(r, g, b) / 255.0; return s * (s * (s * .305306 + .682171) + .012523); } // sRGB -> dogrusal
float ra(float k) { return fract(th * k + k * .137); }
float dogru(vec2 p, vec2 a, vec2 b) { vec2 e = b - a; return length(p - a - e * clamp(dot(p - a, e) / dot(e, e), 0.0, 1.0)); }

// goz: q goz ortasina gore yer, ak: acikligin ici, kr: kirpik cizgisi
vec3 gozr(vec2 q, float irs, bool kadin, out float ak, out float kr) {
	float u = 1.0 - (q.x / .0152) * (q.x / .0152), us = .0050 * u - .0002, al = -.0044 * u; ak = smoothstep(-.0004, .0006, us - q.y) * smoothstep(-.0004, .0006, q.y - al) * step(0.0, u);
	kr = smoothstep(kadin ? .0021 : .0015, .0004, abs(q.y - us - .0003)) * smoothstep(-.12, .08, u) + .35 * smoothstep(.0010, .0003, abs(q.y - al)) * smoothstep(.0, .2, u);
	float d = length(q - vec2(0.0, .0006)); vec3 c = mix(L(222., 214., 208.), L(196., 150., 138.), smoothstep(.0075, .0135, abs(q.x))); vec3 ir = irs < .80 ? L(58., 36., 24.) : irs < .95 ? L(92., 68., 40.) : L(92., 108., 92.);
	c = mix(c, ir * (.65 + .6 * smoothstep(.0022, .0050, d)), smoothstep(.0061, .0055, d)); c = mix(c, vec3(.004), smoothstep(.0027, .0022, d)); c *= .50 + .50 * smoothstep(.0001, .0030, us - q.y); return mix(c, vec3(.75), smoothstep(.0012, .0007, length(q - vec2(.0018, .0024))) * .7);
}
vec3 ustr(int t, float r) {
	if (t == 0) return r < .24 ? L(236., 236., 232.) : r < .44 ? L(158., 182., 208.) : r < .56 ? L(212., 204., 188.) : r < .68 ? L(52., 62., 88.) : r < .78 ? L(120., 128., 134.) : r < .88 ? L(96., 116., 98.) : L(150., 78., 72.);
	if (t == 1) return r < .28 ? L(38., 40., 46.) : r < .48 ? L(40., 52., 78.) : r < .62 ? L(74., 80., 62.) : r < .74 ? L(104., 74., 52.) : r < .86 ? L(108., 112., 116.) : L(128., 38., 38.);
	if (t == 2) return r < .22 ? L(34., 34., 38.) : r < .42 ? L(228., 228., 226.) : r < .54 ? L(172., 44., 44.) : r < .66 ? L(52., 84., 138.) : r < .78 ? L(136., 140., 142.) : r < .90 ? L(70., 92., 74.) : L(196., 160., 84.);
	if (t == 3) return r < .35 ? L(86., 78., 68.) : r < .65 ? L(70., 72., 78.) : r < .85 ? L(48., 54., 70.) : L(110., 98., 82.);
	if (t == 4) return r < .40 ? L(40., 46., 64.) : r < .72 ? L(58., 60., 66.) : L(34., 34., 38.);
	if (t == 5) return r < .18 ? L(40., 40., 46.) : r < .36 ? L(178., 160., 136.) : r < .50 ? L(52., 60., 84.) : r < .62 ? L(112., 100., 92.) : r < .74 ? L(98., 52., 62.) : r < .86 ? L(82., 92., 78.) : L(128., 132., 138.);
	if (t == 6) return r < .22 ? L(150., 92., 88.) : r < .42 ? L(84., 104., 122.) : r < .58 ? L(182., 170., 152.) : r < .74 ? L(98., 84., 108.) : r < .88 ? L(66., 88., 80.) : L(52., 52., 60.);
	if (t == 7) return r < .25 ? L(232., 228., 222.) : r < .45 ? L(40., 40., 46.) : r < .60 ? L(186., 82., 88.) : r < .74 ? L(120., 150., 172.) : r < .88 ? L(206., 178., 140.) : L(92., 110., 86.);
	if (t == 8) return r < .30 ? L(238., 234., 228.) : r < .5 ? L(214., 150., 146.) : r < .7 ? L(110., 140., 170.) : r < .85 ? L(196., 178., 90.) : L(60., 60., 70.);
	if (t == 9) return r < .3 ? L(66., 110., 172.) : r < .55 ? L(196., 66., 54.) : r < .75 ? L(230., 230., 226.) : L(90., 146., 96.);
	return r < .35 ? L(214., 122., 146.) : r < .6 ? L(150., 180., 212.) : r < .8 ? L(222., 204., 120.) : L(232., 232., 230.);
}
vec3 altr(int t, float r, out float kot) {
	kot = 0.0;
	if (t == 3) return r < .5 ? L(62., 58., 54.) : r < .8 ? L(44., 46., 52.) : L(92., 84., 72.);
	if (t == 4) return ustr(4, ra(3.17));
	if (t == 5) return L(38., 38., 44.);
	if (t == 6 || t == 8) return r < .4 ? L(40., 42., 50.) : r < .65 ? L(70., 66., 72.) : r < .85 ? L(96., 78., 68.) : L(52., 62., 90.);
	if (t == 0 && r > .35) return r < .55 ? L(54., 56., 62.) : r < .75 ? L(142., 126., 100.) : r < .9 ? L(46., 54., 74.) : L(90., 88., 84.);
	kot = 1.0; r = fract(r * 3.7); return r < .35 ? L(78., 92., 116.) : r < .6 ? L(48., 57., 76.) : r < .8 ? L(38., 40., 46.) : L(116., 132., 152.);
}

void fragment() {
	if (gz > .5) discard;
	int m = int(COLOR.r * 255.0 + .5), t = int(COLOR.b * 255.0 + .5); bool usta = t == 13; if (usta) t = 0; float ao = COLOR.g, px = max(length(fwidth(yer)) * .58, .0004), x = abs(yer.x), y = yer.y, z = yer.z, yakin = smoothstep(.0060, .0012, px), orta = smoothstep(.014, .004, px);
	bool kadin = t >= 5 && t <= 8 || t == 10; vec3 c = vec3(.5), nn = normalize(yn); float r = .88, sp = .32, me = 0.0, rim = 0.0, ka = 0.0; vec3 geri = vec3(0.0);
	float kadar = smoothstep(.55, .85, abs(nn.x)); float yatay = mix(yer.x, yer.z, kadar); // onde x, yanda z
	vec4 g = texture(gurultu, vec2(yatay * 2.3 + th * 7.0, y * 2.1)), g2 = texture(gurultu, vec2(yatay * 11.0 + th * 3.0, y * 9.0));
	float s1 = ra(5.31), s2 = ra(11.7), s3 = ra(23.9), s4 = ra(37.3), s5 = ra(51.1), s6 = ra(71.7);
	vec3 ten = s1 < .45 ? L(214., 170., 140.) : s1 < .8 ? L(196., 150., 120.) : L(168., 122., 94.); ten *= .94 + .12 * g.g;
	vec3 sac = t == 3 ? mix(L(150., 146., 140.), L(92., 88., 84.), s2) : s2 < .5 ? L(34., 27., 24.) : s2 < .8 ? L(58., 42., 32.) : s2 < .93 ? L(92., 66., 44.) : L(128., 96., 60.); if (tek) sac = L(40., 30., 25.);
	if (m == 15) { // semsiyenin kumasi: yer.x dilim, yer.y yaricap payi, yer.z alt yuz
		float d = floor(yer.x), k = s1; c = k < .42 ? L(24., 25., 30.) : k < .56 ? L(28., 38., 74.) : k < .66 ? L(112., 24., 34.) : k < .74 ? L(26., 70., 50.) : k < .82 ? L(92., 96., 104.) : k < .89 ? L(178., 40., 40.) : k < .95 ? L(34., 96., 140.) : L(206., 176., 60.);
		if (s2 < .16) c = mix(c, L(226., 224., 216.), mod(d, 2.0)); else if (s2 < .30) c = mix(c, L(220., 218., 212.), smoothstep(.012, .0, abs(yer.y - .90) - .020)); else if (s2 < .40) { vec2 q = vec2(yer.x * yer.y * 2.0, yer.y * 6.0), i = floor(q); c = mix(c, c * 2.6 + .05, smoothstep(.30, .22, length(fract(q) - .5 + (vec2(h21(i), h21(i + 7.0)) - .5) * .3))); }
		float cz = min(fract(yer.x), 1.0 - fract(yer.x)) * max(yer.y, .02); c *= .80 + .20 * smoothstep(.0, .035, cz); r = .50; sp = .5; geri = c * .55; if (yer.z > .5) c *= .72; }
	else if (m == 16) { c = yer.z > .5 ? (s3 < .6 ? L(22., 20., 20.) : L(98., 62., 38.)) : L(120., 122., 126.); r = yer.z > .5 ? .45 : .30; me = yer.z > .5 ? 0.0 : .7; sp = .5; }
	else if (m == 17) { // cekic: celik bas, ahsap sap; bardak: cam ve cay (yer.x tabandan yukseklik)
		if (yer.z < .5) { c = L(126., 128., 132.); me = .85; r = .30; } else if (yer.z < 1.5) { c = L(156., 112., 70.) * (.75 + .4 * g.g); r = .55; } else { bool cay = yer.x < .064; c = cay ? L(150., 48., 14.) : L(206., 214., 212.); geri = c * .7; r = .08; sp = .6; } }
	else if (m == 0) { // ten ve yuz
		c = ten; r = .52; sp = .42; geri = vec3(.16, .040, .020);
		if (y > 1.54 && z > .0) {
			vec2 q = vec2(x, y); float yz = smoothstep(.02, .055, z);
			float ks = min(dogru(q, vec2(.0130, 1.6655), vec2(.0320, 1.6700)), dogru(q, vec2(.0320, 1.6700), vec2(.0480, 1.6640))), kt = kadin ? .0026 : .0040; c = mix(c, sac * .8 + ten * .10, smoothstep(kt, kt * .25, ks * (1.0 + smoothstep(.028, .048, x) * .9)) * .82 * yz * (.75 + .5 * g2.r)); // kaslar
			vec2 e = q - vec2(.0315, 1.6468); c *= 1.0 - .30 * smoothstep(1.7, .7, length(e / vec2(.0155, .0085))) * yz; c *= 1.0 - .22 * smoothstep(.0012, .0003, abs(e.y - .0078 + e.x * e.x * 18.0)) * step(abs(e.x), .0140) * yz; // goz cevresi, kapak kivrimi
			float ak, kr; vec3 gc = gozr(e, s5, kadin, ak, kr); c = mix(mix(c, gc, ak * yz), L(26., 19., 17.), clamp(kr, 0.0, 1.0) * .85 * yz);
			vec3 dk = kadin ? mix(L(186., 108., 100.), L(176., 58., 66.), step(.6, s3)) : L(172., 112., 98.); float du = length((q - vec2(0.0, 1.5862)) / vec2(.0225, .0088)); c = mix(c, dk, smoothstep(1.05, .70, du) * .78 * step(.06, z)); c *= 1.0 - .50 * smoothstep(.0016, .0004, abs(y - 1.5862 + x * x * 1.4)) * step(x, .021) * step(.06, z); // dudaklar
			c *= 1.0 - .65 * smoothstep(1.0, .4, length((q - vec2(.0068, 1.6118)) / vec2(.0040, .0028))) * step(.085, z); c *= mix(vec3(1.0), vec3(1.05, .92, .90), smoothstep(.022, .006, length(q - vec2(.044, 1.618))) * .8); // burun delikleri, yanak
			if (!kadin && t != 9) { // sakal ve biyik
				float cl = 1.592 + .042 * smoothstep(.038, .072, x) + (g2.r - .5) * .010, al = smoothstep(cl + .011, cl - .009, y) * smoothstep(1.518, 1.540, y) * smoothstep(-.014, .014, z) * smoothstep(.95, 1.25, du), by = smoothstep(.0068, .0035, abs(y - 1.5995 + x * .16)) * step(x, .029) * step(.06, z); float sk = s4 < .30 ? .92 : s4 < .55 ? .42 : .14, bi = s4 < .30 || s5 < .30 ? .95 : sk; if (tek) { sk = .30; bi = .30; }
				c = mix(c, sac * .75 + ten * .08, clamp(max(al * sk, by * bi), 0.0, 1.0) * (.80 + .2 * g2.g));
			}
		} else if (y < 1.0 && y > .75) c = mix(c, c * vec3(1.03, .90, .86), .6);
		if (kis > .01) { // kislik: ciplak kol, boyun ve bacak ortulur
			vec3 dk_ = vec3(.285, 1.145, -.021), bl = vec3(.367, .910, .013) - dk_; float kb = dot(vec3(x, y, z) - dk_, bl) / dot(bl, bl), ort_ = 0.0; bool kol = y < 1.44 && x > (y > 1.0 ? .15 : .27); float orgu = .84 + .22 * step(.5, fract(kol ? kb * 34.0 : y * 150.0)) * orta; vec3 ku = c;
			if (kol) { ort_ = smoothstep(.96 + px * 3.0, .94, kb); ku = tek ? L(26., 26., 30.) : (t == 2 || t == 9 || t == 10) && s4 < .6 ? ustr(1, s4 * 1.6) : ustr(t, s3) * .92; if (!tek && s6 < .40 && ort_ < .5) { ort_ = 1.0; ku = s6 < .2 ? L(30., 30., 34.) : ustr(1, s5) * .8; } }
			else if (y > 1.38 && y < 1.512 && !tek) { ort_ = smoothstep(1.512, 1.506, y + (g2.r - .5) * .006); ku = s6 < .45 ? ustr(t, s3) * .85 : s6 < .65 ? L(128., 34., 38.) : s6 < .82 ? L(52., 56., 66.) : L(186., 170., 142.); }
			else if (y < 1.0) { ort_ = 1.0; ku = tek ? L(22., 22., 26.) : L(38., 36., 40.); }
			ort_ *= kis; c = mix(c, ku * orgu, ort_); r = mix(r, .92, ort_); sp = mix(sp, .30, ort_); geri *= 1.0 - ort_; ka = ort_ * .8; }
	} else if (m == 1) { c = sac * (.80 + .4 * g.g); r = .50; sp = .40;
		if (kis > .5 && !tek && s3 > .52) { float ke = 1.690 - .018 * smoothstep(.0, -.07, z), be = smoothstep(ke - px, ke + px, y); vec3 bk = s4 < .4 ? L(36., 38., 44.) : s4 < .6 ? L(120., 36., 40.) : s4 < .8 ? L(52., 66., 92.) : L(150., 142., 128.); c = mix(c, bk * (.80 + .28 * step(.5, fract(atan(yer.x, z + .015) * 9.0))) * (y < ke + .026 ? .86 : 1.0), be); r = mix(r, .95, be); sp = mix(sp, .25, be); } } // bere
	else if (m == 2) {
		if (tek) { // surucunun formasi: kirmizi siyah cizgili, arkada 27
			float k = smoothstep(-px, px, sin(yer.x * 57.0) / 57.0); c = mix(L(24., 22., 24.), L(188., 26., 30.), k); float kl = smoothstep(.15, .17, x) * step(1.15, y); c = mix(c, L(188., 26., 30.), kl); r = .70; sp = .35;
			vec2 u = vec2(.5 - yer.x / .22, 1.0 - (y - 1.13) / .19); if (z < 0.0 && u.x > 0.0 && u.x < 1.0 && u.y > 0.0 && u.y < 1.0) { vec2 f = textureLod(forma, u, max(log2(px * 512.0 / .20), 0.0)).rg; c = mix(c, L(18., 18., 20.), f.g); c = mix(c, L(240., 240., 236.), f.r); }
			c = mix(c, L(235., 235., 232.), smoothstep(.007, .006, abs(y - .955)) * .0);
		} else {
			c = ustr(t, s3); rim = .04;
			if (t == 0 || t == 9) { float a = fract(yatay / .017) - .5, b = fract(y / .017) - .5; if (s5 < .25) c *= mix(1.0, 1.0 - .38 * smoothstep(.30, .22, abs(a)), orta); else if (s5 < .48) c *= mix(1.0, (1.0 - .32 * smoothstep(.28, .20, abs(a))) * (1.0 - .32 * smoothstep(.28, .20, abs(b))), orta); }
			if (t == 2 && s5 < .5 && z > 0.0) c = mix(c, s6 < .5 ? L(230., 230., 228.) : L(30., 30., 34.), step(.52, texture(gurultu, yer.xy * 3.1 + s6 * 5.0).r) * smoothstep(.085, .080, x) * smoothstep(.075, .070, abs(y - 1.27)) * step(s5, .28)); // baski
			if (t == 6 && s5 < .6 || t == 8 && s5 < .4 || t == 10 && s5 < .5) { vec2 q = vec2(yatay, y) / .045; vec2 i = floor(q); vec2 f = fract(q) - .5 - (vec2(h21(i + s6 * 91.0), h21(i.yx + 7.0)) - .5) * .5; float d = length(f) - .16 - .05 * sin(atan(f.y, f.x) * 5.0); c = mix(c, mix(L(228., 214., 196.), L(196., 92., 96.), h21(i + 3.0)), smoothstep(px / .045 + .02, -.02, d) * .75); } // cicekli
			if ((t == 0 || t == 5) && z > 0.0) { float dg = length(vec2(yer.x, mod(y, .095) - .047)); c *= 1.0 - .35 * smoothstep(.0014 + px, .0006, abs(yer.x - .014)) * step(t == 5 ? .30 : .98, y); c = mix(c, t == 5 ? L(30., 28., 28.) : L(240., 240., 236.), smoothstep(.0056 + px, .0050, dg) * step(t == 5 ? .45 : .98, y) * step(y, 1.44)); } // onundeki dikis ve dugmeler
			if (t == 1) { r = .62; sp = .4; }
			if (t == 4 && z > 0.0) c = mix(c, L(24., 22., 22.), smoothstep(.0085 + px, .0075, length(vec2(yer.x - .010, y - 1.055))));
		}
		ka = 1.0;
	} else if (m == 3) { float k; c = altr(t, s4, k); if (k > .5) { float ag = smoothstep(.085, .02, abs(x - .115)) * step(0.0, z); c = mix(c, c * 1.55 + .01, ag * (.30 + .35 * g.g) * smoothstep(.98, .80, y) * smoothstep(.18, .5, y) * step(s5, .7)); c *= mix(1.0, .86 + .28 * step(.5, fract((yatay + y) * 420.0)), yakin * .8); float cp = min(abs(x - .105 - (y - .93) * .35), abs(y - .86)); c = mix(c, L(170., 128., 76.), smoothstep(.0012 + px, .0006, cp) * step(.86, y) * step(y, .97) * step(.03, z) * step(x, .15) * .5 * orta); } if (t == 4) { c *= 1.0 - .25 * smoothstep(.003, .001, abs(x - .118)) * step(0.0, z) * orta; } ka = 1.0; rim = .03; }
	else if (m == 4) { bool sp_ = t == 1 || t == 2 || t == 7 || t == 9 || t == 10; if (tek) { c = mix(L(236., 236., 232.), L(190., 28., 30.), step(.5, fract((z + y * .8) * 9.0)) * step(y, .07) * step(z, .06)); r = .45; } else if (sp_) { c = s6 < .40 ? L(232., 232., 228.) : s6 < .65 ? L(36., 36., 40.) : s6 < .8 ? L(120., 124., 130.) : L(60., 80., 130.); r = .65; c *= .85 + .25 * g.g; } else { c = s6 < .55 ? L(26., 23., 22.) : s6 < .85 ? L(66., 44., 32.) : L(120., 84., 58.); r = .34; sp = .5; } c = mix(c, L(150., 134., 112.), smoothstep(.05, .005, y) * .25 * g.r); }
	else if (m == 5 && usta) { c = s5 < .45 ? L(104., 66., 40.) : s5 < .75 ? L(66., 44., 32.) : L(44., 54., 78.); c *= .62 + .62 * g.g + .16 * (g2.r - .5); c = mix(c, c * .45, smoothstep(.52, .70, texture(gurultu, yer.xy * 1.9 + th * 3.0).b) * .7); r = .58; sp = .42; } // deri ya da bez onluk, is lekeli
	else if (m == 5) { if (t == 4) { c = s5 < .4 ? L(120., 26., 34.) : s5 < .7 ? L(36., 46., 84.) : L(70., 70., 76.); c = mix(c, c * 1.8 + .02, step(.5, fract((yer.x + y) * 55.0)) * .5 * orta); r = .5; } else if (t == 6) { c = s5 < .5 ? L(226., 226., 222.) : s5 < .8 ? L(62., 104., 156.) : L(46., 44., 46.); r = .38; geri = c * .35; } else if (t == 2 || t == 9) { c = s5 < .4 ? L(38., 40., 46.) : s5 < .7 ? L(48., 72., 118.) : s5 < .85 ? L(150., 44., 44.) : L(84., 90., 80.); r = .75; float f = min(abs(y - 1.245), abs(y - 1.36)); c *= 1.0 - .55 * smoothstep(.0035 + px, .0015, f) * step(z, -.2); } else { c = s5 < .5 ? L(34., 28., 27.) : s5 < .75 ? L(98., 60., 40.) : s5 < .9 ? L(168., 134., 98.) : L(120., 34., 40.); r = .42; sp = .5; } }
	else if (m == 6) { c = t == 4 ? (s6 < .7 ? L(238., 238., 236.) : L(178., 198., 220.)) : s6 < .5 ? L(226., 224., 218.) : s6 < .75 ? L(110., 116., 126.) : L(142., 60., 58.); if (t == 3 && s5 < .5) c *= mix(1.0, 1.0 - .30 * step(.5, fract(yatay / .03)), orta); if (z > 0.0) c *= 1.0 - .3 * smoothstep(.0014 + px, .0006, abs(yer.x - .012)); ka = .8; }
	else if (m == 7) {
		if (t == 3) { c = s5 < .5 ? L(74., 70., 66.) : s5 < .8 ? L(46., 48., 54.) : L(112., 98., 78.); c *= .86 + .28 * step(.5, fract((yer.x - yer.z) * 70.0)) * orta; r = .95; ka = 1.0; rim = .10; }
		else { c = s5 < .18 ? L(226., 214., 196.) : s5 < .34 ? L(40., 40., 48.) : s5 < .48 ? L(166., 84., 92.) : s5 < .60 ? L(58., 72., 110.) : s5 < .72 ? L(196., 160., 150.) : s5 < .84 ? L(120., 128., 136.) : L(112., 122., 92.); if (s6 < .55) { vec2 q = vec2(atan(yer.x, z + .02) * .11, y) / .036; vec2 i = floor(q), f = fract(q) - .5; float d = length(f) - .20 - .07 * sin(atan(f.y, f.x) * 4.0 + h21(i) * 6.0); vec3 k2 = mix(L(206., 184., 150.), s5 < .5 ? L(70., 40., 50.) : L(236., 228., 214.), step(.5, h21(i + 5.0))); c = mix(c, k2, smoothstep(.05 + px / .036, -.02, d) * .7); } r = .62; sp = .4; ka = .6; rim = .05; }
	} else if (m == 8) { float ak, kr; vec3 gc = gozr(vec2(x - .0315, y - 1.6468), s5, kadin, ak, kr); c = mix(mix(ten * vec3(.80, .74, .72), gc, ak), L(26., 19., 17.), clamp(kr, 0.0, 1.0) * .85); r = mix(.5, .10, ak); sp = mix(.4, .6, ak); }
	else if (m == 9) { bool sp_ = tek || t == 1 || t == 2 || t == 7 || t == 9 || t == 10; c = sp_ ? L(214., 212., 206.) : L(30., 28., 27.); c = mix(c, L(130., 116., 98.), .35 * g.r); r = .8; }
	else if (m == 10) { c = L(236., 186., 12.); c = mix(c, L(26., 26., 28.), smoothstep(.0085, .0075, abs(x - .046 - z * .05)) * step(.0, 1.0) * .0); r = .26; sp = .5; }
	else if (m == 11) { c = L(20., 20., 22.); r = .8; } else if (m == 12) { c = L(236., 236., 232.); c = mix(c, L(190., 28., 30.), smoothstep(.010, .009, abs(y - .205))); ka = .8; r = .95; } else if (m == 13) { c = L(24., 24., 27.); r = .75; ka = .6; } else { c = L(17., 17., 20.); r = .58; sp = .4; c = mix(c, L(190., 28., 30.), smoothstep(.006, .005, abs(y - .605)) * .9); }
	vec3 N = normalize(NORMAL);
	if (ka > 0.0) { // kumas dokusu ve ince kirisiklar
		float eg = yatay * .45 * sign(yer.x + .001); vec2 k = (texture(gurultu, vec2(yatay * .9 + th * 3.0, (y + eg) * 2.6)).rg - .5) * .16 + (texture(gurultu, vec2(yatay * 2.6 + th, (y - eg * .7) * 6.1)).gb - .5) * .11 * orta; vec2 or = (vec2(fract(yatay * 620.0), fract(y * 620.0)) - .5) * .10 * yakin; vec3 T = normalize(cross(N, vec3(.13, 1.0, .07))); N = normalize(N + (T * (k.x + or.x) + cross(N, T) * (k.y + or.y)) * ka); c *= (.94 + .12 * g.r) * (1.0 + (k.y + k.x) * .9 * ka);
	} else if (m == 1) { vec3 T = normalize(cross(N, vec3(.0, 1.0, .1))); float tl = texture(gurultu, vec2(yatay * 19.0 + sin(y * 30.0) * .12, y * 1.3 + z * 2.0)).r; N = normalize(N + T * (tl - .5) * .55 * orta); c *= .65 + .7 * tl; } else if (m == 0) N = normalize(N + (g2.rgb - .5) * .10 * yakin);
	if (!FRONT_FACING) N = -N; NORMAL = N; vec3 W = (INV_VIEW_MATRIX * vec4(N, 0.0)).xyz; bool tun = karan > .5; float pay = tun ? 0.0 : gokyuzu_payi(wp.xz, 1.0), hm = 0.0; vec3 ci = tun ? vec3(0.0) : yer_isigi(wp.xz, 1.2, pay, hm); if (trm > .5) { ci = vec3(1.0, .90, .74) * mix(.10, .62, gece) + gunes_isik.rgb * .05 * (1.0 - gece); hm = 1.0; pay *= .35; }
	if (hava.x > .02 && !tun && m != 8) { float is = hava.x * smoothstep(-.2, .7, W.y) * step(.01, hava.z + hava.x * .3); c *= 1.0 - .40 * is * (ka + .2); r = mix(r, r * .55, is * .7); }
	if (hava.y > .01 && m != 8 && !tun) c = mix(c, vec3(.80, .83, .88), hava.y * smoothstep(.62, .95, W.y) * .55);
	RADIANCE = vec4(mix(vec3(.05, .05, .055), gunes_isik.rgb * .16 + .03, pay) * (1.0 - gece * .9), .55);
	ALBEDO = c; ROUGHNESS = r; SPECULAR = sp; METALLIC = me; RIM = rim; RIM_TINT = .7; BACKLIGHT = geri * (1.0 - karan); AO = (tun ? .06 : mix(mix(.30, 1.0, pay), .06 + .94 * pay, hm)) * ao; AO_LIGHT_AFFECT = .35 * (1.0 - ao * .5);
	EMISSION = c * ((tun ? vec3(1.0, .80, .55) * (.13 + .10 * W.y) : ci * mix(1.0, .62 + .38 * W.y, max(gece, hm * .8))) * mix(.45, 1.0, ao));
}
