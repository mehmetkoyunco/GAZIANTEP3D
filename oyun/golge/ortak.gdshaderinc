// Butun malzemelerin kullandigi ortak parcalar
global uniform float gece;            // 0 gunduz, 1 gece
global uniform vec3 gunes_yon;        // gunese dogru
global uniform vec4 gunes_isik;       // renk * siddet
global uniform vec4 hava;             // x islaklik, y kar ortusu, z yagmur siddeti, w farlarin yanmasi (yagis, sis)
// Yakin parcalarin haritalari 240 m'lik kareler halinde dizi dokuda durur; sehirde ilerledikce ayni katmanlar yeniden doldurulur
global uniform sampler2DArray gok_gor : filter_linear, repeat_disable; // R:0 m G:6 m B:12 m A:20 m yukseklikte gorunen gokyuzu
global uniform sampler2DArray isik_har : filter_linear, repeat_disable; // gece lamba ve vitrin isigi (karekok)
global uniform sampler2D yuklu : filter_nearest, repeat_disable; // 50x50: ayrintisi yuklenmis parcalar
global uniform vec4 bolge;            // yuklu pencere: xz baslangic, boy, 1
const vec2 SEHIR = vec2(-13200.0, -12300.0);

float kare_no(vec2 q) { vec2 m = mod(floor(q), 10.0); return m.x + m.y * 10.0; } // q: 240 m'lik kare cinsinden yer
bool ayrintili(vec2 xz) { // bu nokta yuklenmis bir parcada mi (uzak kopya gizlensin)
	vec2 k = floor((xz - SEHIR) / 480.0);
	if (k.x < 0.0 || k.y < 0.0 || k.x > 49.0 || k.y > 49.0) return false;
	return texelFetch(yuklu, ivec2(k), 0).r > .5;
}

float h11(float n) { n = fract(n * .1031); n *= n + 33.33; n *= n + n; return fract(n); }
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float h31(vec3 p) { p = fract(p * .1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }

// dar sokaklarda gokyuzunun ne kadari gorunuyor (0..1)
float gokyuzu_payi(vec2 xz, float y) {
	vec2 uv = (xz - bolge.xy) / bolge.z;
	vec2 k = smoothstep(vec2(0.0), vec2(0.02), uv) * smoothstep(vec2(1.0), vec2(0.98), uv);
	if (k.x * k.y <= 0.0) return 1.0;
	vec2 q = (xz - SEHIR) / 240.0;
	vec4 g = textureLod(gok_gor, vec3((fract(q) * 192.0 + 4.0) / 200.0, kare_no(q)), 0.0);
	float a = y < 6.0 ? mix(g.r, g.g, clamp(y / 6.0, 0.0, 1.0)) : (y < 12.0 ? mix(g.g, g.b, (y - 6.0) / 6.0) : mix(g.b, g.a, clamp((y - 12.0) / 8.0, 0.0, 1.0)));
	return mix(1.0, a, k.x * k.y);
}
// gunesli duvarlardan sokaga seken sicak isik
vec3 sekme(float pay) { return gunes_isik.rgb * vec3(1.0, .86, .66) * (1.0 - pay) * .075 * (1.0 - gece); }

// gece lambalardan ve vitrinlerden gelen isik; y: yerden yukseklik
vec3 sokak_isigi(vec2 xz, float y) {
	if (gece < .01) return vec3(0.0);
	vec2 uv = (xz - bolge.xy) / bolge.z;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return vec3(0.0);
	vec2 q = (xz - SEHIR) / 240.0;
	float v = textureLod(isik_har, vec3((fract(q) * 192.0 + 4.0) / 200.0, kare_no(q)), 0.0).r;
	return vec3(1.0, .60, .27) * v * v * 2.6 * exp(-max(y - 3.5, 0.0) * .17) * gece;
}
// Hanlarin, Bedesten'in ve carsinin zemininde onceden hesaplanan isik (araclar/18_han_isik.mjs): gorunen gok, hep yanan lambalar, gece lambalari, gunesten seken; hepsi karekok
global uniform sampler2D han_isik : filter_linear, repeat_disable;
global uniform sampler2D han_maske : filter_linear, repeat_disable;
global uniform vec4 han_yer;  // x0, z0, 1/en, 1/boy
global uniform vec4 han_yer2; // ikinci kumenin baslangici, z: iki kumeyi ayiran x
global uniform sampler2D han_ust : filter_linear, repeat_disable; // en ustteki yuzeyin kotu
// yagmur ve kar catinin, tonozun, tentenin altina girmez: 1 ustu acik, 0 kapali. b: kenari dogallastiran kaydirma (m)
float ustu_acik(vec3 p, vec2 b) {
	vec2 uv = (p.xz + b - (p.x < han_yer2.z ? han_yer2.xy : han_yer.xy)) * han_yer.zw;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return 1.0;
	return 1.0 - smoothstep(.30, 1.30, textureLod(han_ust, uv, 0.0).r - p.y);
}
// bir noktaya gelen dolayli isik: duvarlardan seken, sokak lambalari, carsinin lambalari. pay: gorunen gokyuzu (duzeltilir), m: harita burada ne kadar gecerli
vec3 yer_isigi(vec2 xz, float y, inout float pay, out float m) {
	vec3 s = sokak_isigi(xz, y), e = sekme(pay) + s; vec2 uv = (xz - (xz.x < han_yer2.z ? han_yer2.xy : han_yer.xy)) * han_yer.zw; m = 0.0;
	if (uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0) {
		m = textureLod(han_maske, uv, 0.0).r;
		if (m > .004) {
			vec4 k = textureLod(han_isik, uv, 0.0); k *= k; k.yz *= 4.0; pay = mix(pay, k.x, m);
			e = mix(e, vec3(1.0, .76, .50) * (k.y * mix(2.5, 1.35, gece) + k.z * gece * 1.7) + gunes_isik.rgb * (1.0 - gece) * vec3(1.0, .90, .74) * k.w * 1.15 + s * k.x * .8, m);
		}
	}
	return e;
}
// Antep'in kirmizi topragi: 210 m'lik tarlalar; fistik ve zeytin bahceleri. donus: rgb renk, a tohum
vec4 kir_topragi(vec2 P, float g1, float g2, float g3) {
	vec2 ta = floor(P / 210.0 + (g2 - .5) * .35); float th = h21(ta);
	return vec4(mix(vec3(.33, .155, .075), vec3(.42, .29, .155), smoothstep(.35, .65, g3 + (th - .5) * .5)) * (.75 + g1 * .5), th);
}
// Yagis alan yuzey: yagmurda koyulasip parlar, karda ustu beyazlar. N dunya normali, emme 0 cilali .. 1 gozenekli, g gurultu (0..1)
const vec3 KAR = vec3(.80, .83, .88);
// ua: yagisin ne kadari buraya ulasir (0 ustu kapali)
void hava_yuz_ort(vec3 N, float emme, float g, float ua, inout vec3 c, inout float r, inout float m) {
	float hx = hava.x * ua, hy = hava.y * ua; if (hx + hy < .01) return;
	float ust = smoothstep(-.35, .5, N.y), is = hx * mix(.5, 1.0, ust);
	c *= 1.0 - .42 * emme * is; r = mix(r, mix(r * .80, r * .40, ust), is);
	float kr = hy * smoothstep(.40, .80, N.y + (g - .5) * .35) * smoothstep(.0, .35, hy * 1.5 - (1.0 - g) * .45); c = mix(c, KAR * (.95 + .08 * g), kr); r = mix(r, .82, kr); m *= 1.0 - kr;
}
void hava_yuz(vec3 N, float emme, float g, inout vec3 c, inout float r, inout float m) { hava_yuz_ort(N, emme, g, 1.0, c, r, m); }
// Gece aydinlatmasi: yapilarin dibindeki projektorler (duvar boyunca degisen isik havuzlari). ny: yuzeyin yukari bakisi
vec3 projektor(sampler2D g, vec3 p, float ny) {
	if (gece < .001) return vec3(0.0);
	float a = texture(g, p.xz / 31.0).g * .65 + texture(g, vec2(p.x - p.z, p.y * 2.2) / 61.0).g * .35;
	return vec3(1.0, .66, .34) * gece * (.40 + .75 * a) * (1.0 - clamp(ny, 0.0, 1.0) * .8);
}
