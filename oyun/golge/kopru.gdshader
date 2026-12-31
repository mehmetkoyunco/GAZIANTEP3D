shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, world_vertex_coords;
#include "ortak.gdshaderinc"
#include "yol.gdshaderinc"
// Kopru, rampa, alt gecit ve tuneller (araclar/yapi.mjs). CUSTOM0.r * 255 = tur * 16 + 4 (acikta) ya da + 12 (kapali tunelin ici)
// tur 10 boyali levha ve isikli isaret (CUSTOM0.g * 255: renk, CUSTOM0.b: isikli)
// tur: 0 asfalt 1 beton 2 istinat paneli 3 celik 4 cukur ve tunel kaplamasi 5 tavan 6 lamba 7 bordur 8 yurume yolu 9 refuj
// UV: enine ya da yukari (m), boyuna (m).  UV2: yolun yari eni, araziye gore yukseklik.  CUSTOM0.a: gokyuzu payi
uniform sampler2D kilit : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // 1.8 m
uniform sampler2D kilit_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cimen : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cimen_n : filter_linear_mipmap_anisotropic, repeat_enable;

const vec3 BOYA[10] = vec3[10](vec3(.78, .78, .76), vec3(.52, .015, .02), vec3(.012), vec3(.80, .50, .02), vec3(.0, .34, .10), vec3(.01, .07, .30), vec3(.75, .20, .015), vec3(.42, .43, .44), vec3(.60, .55, .46), vec3(.045, .05, .055)); // tur 10: beyaz kirmizi siyah sari yesil mavi turuncu gri tas koyu

varying vec3 wp;
varying vec3 wn;
varying vec4 rk;
varying float kgol; // tunelin icine gunes girmez

void vertex() { wp = VERTEX; wn = NORMAL; rk = CUSTOM0; }

void light() {
	float n = max(dot(NORMAL, LIGHT), 0.0);
	vec3 e = LIGHT_COLOR * n * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? kgol : 1.0); DIFFUSE_LIGHT += e / PI;
	vec3 h = normalize(VIEW + LIGHT); float nh = clamp(dot(NORMAL, h), 0.0, 1.0), nv = max(dot(NORMAL, VIEW), .01), a = max(ROUGHNESS * ROUGHNESS, .004), d = nh * nh * (a * a - 1.0) + 1.0;
	SPECULAR_LIGHT += e * min(a * a / (PI * d * d), 60.0) * (.5 / max(mix(2.0 * n * nv, n + nv, a), .001)) * (.04 + .96 * pow(1.0 - clamp(dot(LIGHT, h), 0.0, 1.0), 5.0)) * SPECULAR_AMOUNT;
}

// a x b metrelik levhalarin derzi: x derz payi, yz derzin yuzeye verdigi egim
vec3 derz(vec2 p, vec2 b, float g, float px) {
	vec2 f = (fract(p / b) - .5) * b, k = b * .5 - abs(f), m = clamp((g - k) / max(px, g * .5) + .5, 0.0, 1.0);
	return vec3(max(m.x, m.y), sign(f) * m) * smoothstep(.12, .02, px * .5);
}

void fragment() {
	int kod = int(rk.r * 255.0 + .5), tur = kod >> 4; bool tun = (kod & 8) != 0;
	float u = UV.x, s = UV.y, H = UV2.x, kt = UV2.y, pay = rk.a;
	vec2 P = vec2(s, u), dx = dFdx(P), dy = dFdy(P); float px = max(length(dx), length(dy));
	vec3 N0 = normalize(wn), qx = dFdx(wp), qy = dFdy(wp); float det = dx.y * dy.x - dy.y * dx.x, sg = det < 0.0 ? -1.0 : 1.0;
	vec3 Tu = normalize((qx * dy.x - qy * dx.x) * sg + 1e-7), Ts = normalize((qy * dx.y - qx * dy.y) * sg + 1e-7); // yuzeyde enine ve boyuna yonler
	float uzk = smoothstep(.035, .30, px) * .92; vec4 g = texture(gurultu, P / 23.0 + wp.y * .003), gi = texture(gurultu, P / 5.3), gu = texture(gurultu, vec2(s / 3.1, u / 37.0 + .2)); // gu: duvardan asagi akan kir izleri
	Yuz y = Yuz(vec3(0.0), vec3(0.0), 0.0); float metal = 0.0, sp = .35, sokY = 0.0, gokY = max(kt, 0.0) * 2.0; vec3 isik = vec3(0.0); bool yatay = N0.y > .6;
	if (tur == 0) {
		float q = rk.b, tek = step(.5, q); q -= tek * .5; float ana = step(.248, q); q -= ana * .25; float yas = clamp(q * 5.0, 0.0, 1.0); int sk = int(rk.g * 255.0 + .5), bk = (sk % 16) / 4; float ns = float(sk / 16); // bk: banket turu (araclar/en_kesit.mjs ile ayni tablo)
		asfalt_ciz(P, dx, dy, px, H - abs(u), H, vec2(1.0, 0.0), yas, 1.0, 1.0, y);
		// yol cizgileri: yerdeki yollarla ayni duzen
		float c = 0.0, w = max(abs(dx.x) + abs(dy.x), .02), kes = clamp((1.6 - abs(fract(s / 8.0) - .5) * 8.0) / w + .5, 0.0, 1.0), pu = max(abs(dx.y) + abs(dy.y), .004);
		if (H > 2.3) {
			vec2 by = vec2(.3); if (bk > 0) { vec3 t = bk == 1 ? vec3(1.0, 3.0, 3.75) : bk == 2 ? vec3(.6, 2.0, 3.5) : vec3(.75, 1.75, 3.75); by = tek > .5 ? max(t.xy * clamp((H * 2.0 - ns * t.z) / (t.x + t.y), .12, 1.0), vec2(.3)) : vec2(clamp(H - (bk == 1 ? 3.5 : bk == 2 ? 3.4 : 3.2), .3, bk == 1 ? 2.0 : bk == 2 ? 1.25 : .8)); }
			bool oy = bk == 1 && tek > .5; if (oy) kes = clamp((3.0 - abs(fract(s / 18.0) - .5) * 18.0) / w + .5, 0.0, 1.0);
			if (tek < .5) c = cizgi(u, .065, pu) * kes;
			else { float sw = (2.0 * H - by.x - by.y) / max(ns, 1.0), k = (u + H - by.x) / sw, e = abs(k - floor(k + .5)) * sw; if (k > .5 && k < ns - .5) c = cizgi(e, oy ? .075 : .065, pu) * kes; }
			c = max(c, ana * max(cizgi(u + H - by.x, oy ? .10 : .065, pu), cizgi(u - H + by.y, oy ? .10 : .065, pu)));
			float yen = smoothstep(.35, .65, g.r), e2 = texture(gurultu, P / 3.1).g * .34 + texture(gurultu, P / .9).b * .30 + texture(gurultu, P / .23).g * .36; c *= smoothstep(mix(.41, .27, yen), mix(.54, .40, yen), e2) * mix(.74, .93, yen);
			y.c = mix(y.c, mix(vec3(.50, .49, .46), vec3(.66, .65, .61), yen) * (.86 + .28 * gi.g), c); y.r = mix(y.r, .7, c);
		}
	} else if (tur == 10) { // boyali levha, isikli isaret, vantilator
		int no = int(rk.g * 255.0 + .5); y.c = BOYA[clamp(no, 0, 9)] * (no == 8 ? .80 + .36 * (g.r * .5 + gi.g * .5) : .94 + .10 * gi.g); y.r = no == 8 ? .75 : .42; sp = .5; if (rk.b > .5) isik += y.c * 2.6;
	} else if (tur == 6) { // lamba govdesi
		isik = vec3(1.0, .93, .80) * 5.0; y.c = vec3(.7); y.r = .4;
	} else if (tur == 3) { // galvanizli celik korkuluk
		bool yy = H < 1.7; float py = texture(gurultu, vec2(s / 1.9, u / 2.7 + s * .013)).r * .6 + texture(gurultu, vec2(s / .47, u / .9)).g * .4; // yaya koprusu boyali, yol korkulugu galvaniz
		y.c = (yy ? vec3(.20, .27, .33) : vec3(.46, .47, .48)) * (.84 + .22 * gi.g) * (1.0 - .22 * smoothstep(.45, .7, gu.r)); y.r = yy ? .46 : .42; metal = yy ? .0 : .75; sp = .5; y.c = mix(y.c, vec3(.17, .085, .045), smoothstep(.70, .78, py) * .55);
	} else if (tur == 7 || tur == 8 || (tur == 9 && u < .30)) { // bordur ve dar yurume yolu
		float ek = cizgi(abs(fract(tur == 7 ? s : s / 2.0) - .5) - .5, tur == 7 ? .006 : .003, px) * smoothstep(.05, .01, px); vec3 k = vec3(1.02, 1.0, .96) * (.74 + .34 * gi.g) * (1.0 - .5 * ek);
		if (!yatay) k *= .62 + .38 * smoothstep(-.02, .14, fract(u)); // yuzun dibi kirli
		if (tur == 8) k *= .92 - .22 * smoothstep(.5, .7, g.r);
		ekle(beton, beton_n, P, dx, dy, vec2(1.0, 0.0), 1.5, 0.0, 1.0, k, uzk, .6, y);
	} else if (tur == 9) { // refuj: kuru cim, genis degilse kilitli parke
		float c = smoothstep(.30, .36, u);
		ekle(beton, beton_n, P, dx, dy, vec2(1.0, 0.0), 1.5, 0.0, 1.0 - c, vec3(.9), uzk, .6, y);
		ekle(cimen, cimen_n, P, dx, dy, vec2(.8, .6), 2.0, 0.0, c * smoothstep(.30, .55, g.g + gi.r * .2), mix(vec3(.62, .60, .80), vec3(1.05, .82, 1.1), gi.g), uzk, 1.0, y);
		ekle(kilit, kilit_n, P, dx, dy, vec2(1.0, 0.0), 1.8, 0.0, c * (1.0 - smoothstep(.30, .55, g.g + gi.r * .2)), vec3(1.10, .98, .86) * (.8 + .3 * gi.g), uzk, 1.0, y);
	} else {
		vec3 k = vec3(1.12, 1.09, 1.02); float kab = .6, puruz = 0.0; vec3 d = vec3(0.0); sokY = max(kt, 0.0); gokY = max(kt, 0.0);
		float iz = smoothstep(.42, .75, gu.r * .6 + gu.g * .4), lek = g.r * .6 + gi.g * .4;
		if (tur == 1) { // dokme beton: korkuluk, tabliye, ayak
			d = derz(P + vec2(0.0, .37), vec2(4.0, 50.0), .012, px); k *= .80 + .36 * lek; k = mix(k, k * vec3(.52, .50, .47), iz * (rk.g > .5 ? .75 : .45));
			if (N0.y < -.5) { k *= .72; float tk = cizgi(abs(fract(u / .25) - .5) - .5, .02, px * 4.0); k *= 1.0 - .18 * tk * smoothstep(.06, .01, px); } // kalip tahtasi izleri
			if (rk.g < .5 && !yatay && N0.y > -.5) k *= .72 + .28 * smoothstep(.0, .55, u - max(kt - 1.2, 0.0) + .2);
		} else if (tur == 2) { // toprakarme istinat duvari: sasirtmali 1.5 m paneller
			float st = floor(s / 1.5), yk = u + mod(st, 2.0) * .75; vec2 b = vec2(1.5, 1.5); d = derz(vec2(s, yk), b, .020, px); float t = h21(vec2(st, floor(yk / 1.5)));
			vec2 f = abs((fract(vec2(s, yk) / b) - .5) * b); float ic = smoothstep(.02 + px, .0, max(abs(f.x), abs(f.y)) - .52), ke = clamp(.5 - abs(max(f.x, f.y) - .53) / max(px, .03), 0.0, .5) * 2.0; // panelin icindeki cukur kare
			k = vec3(1.20, 1.13, 1.0) * (.84 + .16 * t) * (.80 + .32 * lek) * mix(1.0, .90, ic) * (1.0 - .16 * ke * smoothstep(.10, .02, px)); k = mix(k, k * vec3(.55, .52, .48), iz * .60 * smoothstep(-.5, 3.0, u)); k = mix(k, k * vec3(.78, .66, .50), smoothstep(.75, .05, u + (gi.g - .5) * .6));
		} else if (tur == 4 && rk.b > .75) { // tunel duvari: 3 m'ye kadar emaye levha
			float em = smoothstep(3.02 + px, 3.0, u); d = derz(vec2(s, u), vec2(1.5, 1.0), .008, px); float bant = smoothstep(.36 + px, .35, u), srt = smoothstep(.02 + px, .0, abs(u - 1.25) - .11);
			k = mix(vec3(.78, .76, .72) * (.8 + .3 * lek), mix(vec3(2.05, 1.98, 1.80), vec3(.42, .56, .80), srt), em); k = mix(k, vec3(.34), bant); k *= mix(1.0, .62 + .38 * smoothstep(.3, 1.7, u + (gu.r - .5) * .8), em) * (1.0 - .35 * iz); puruz = -.45 * em * (1.0 - bant); kab = mix(.6, .06, em);
			float ref = smoothstep(.07 + px, .06, abs(fract(s / 8.0) - .5) * 8.0) * smoothstep(.06 + px, .05, abs(u - .72)); isik += vec3(1.0, .42, .04) * ref * .9; // yon gosteren isikli civiler
		} else if (tur == 4) { // alt gecidin yan duvari: dik oluklu beton, ustunde duz bant
			float ol = smoothstep(.95, 1.0, u) * smoothstep(.0, .08, .82 - abs(fract(s / 6.0) - .5) * 2.0), r = fract(s / .30) - .5, ok = smoothstep(.10, .20, abs(r)); d = derz(vec2(s, 25.0), vec2(6.0, 50.0), .015, px);
			k *= (.78 + .34 * lek) * mix(1.0, mix(.72, 1.06, ok), ol * smoothstep(.12, .03, px)); y.n += vec3(sign(r) * (1.0 - smoothstep(.0, .05, abs(abs(r) - .15))) * .9 * ol * smoothstep(.06, .01, px), 0.0, 0.0);
			k = mix(k, k * vec3(.50, .48, .45), iz * .7); k *= .60 + .40 * smoothstep(.0, 1.1, u + (gi.r - .5) * .5);
			if (rk.b > .25) { float a = smoothstep(.40 + px, .39, u - 4.3 + .0 * s) , c2 = step(.5, fract((s + u) / .70)); k = mix(k, mix(vec3(.10), vec3(2.1, 1.35, .10), c2), 0.0 * a); }
		} else { // tavan
			d = derz(P, vec2(2.0, 2.4), .012, px); k = vec3(.66, .65, .62) * (.75 + .35 * lek); k = mix(k, vec3(.20), smoothstep(.45, .7, g.g) * .5);
		}
		k *= 1.0 - .55 * d.x; ekle(beton, beton_n, P, dx, dy, vec2(1.0, 0.0), 3.0, .13, 1.0, k, uzk, kab, y); y.r += puruz; y.n += vec3(d.y, 0.0, d.z) * -.5;
	}
	vec3 nw = N0 + (Ts * y.n.x + Tu * y.n.z) * smoothstep(.14, .0, px * .35); nw = normalize(nw); vec3 c = y.c; float r = y.r;
	kgol = 1.0;
	if (tun) { // tunelde gun isigi yalniz agizdan girer, gerisini tavan lambalari verir
		float gi2 = .80 + .20 * cos(s * PI / 4.0), yon = tur == 5 ? .30 : yatay ? 1.0 : mix(.95, .45, clamp((u - 1.0) / 4.0, 0.0, 1.0)); kgol = smoothstep(.22, .55, pay);
		isik += c * vec3(1.0, .94, .85) * .84 * gi2 * yon * mix(1.0, .55, smoothstep(.1, .6, pay) * (1.0 - gece)); AO = pay; AO_LIGHT_AFFECT = 0.0; sp *= smoothstep(.03, .5, pay);
	} else {
		islat(wp.xz, px, yatay ? .30 : 0.0, tur == 0 && hava.y > .01 ? kar_acik(H - abs(u), H, 1.0, g.r) : 0.0, 0.0, 1.0, c, r, nw, sp);
		float gp = gokyuzu_payi(wp.xz, gokY); AO = mix(.20, 1.0, gp) * pay; AO_LIGHT_AFFECT = .12; isik += c * (sekme(min(gp, .55 + .45 * pay)) + sokak_isigi(wp.xz, sokY) * (yatay ? 1.0 : .7));
	}
	ALBEDO = c; ROUGHNESS = clamp(r, .03, 1.0); METALLIC = metal; SPECULAR = sp; EMISSION = isik;
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
