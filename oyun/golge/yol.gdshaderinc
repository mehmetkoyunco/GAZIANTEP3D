// Yol yuzeyi: zemin ve koprulerin ortak kullandigi asfalt, bordur ve islaklik
uniform sampler2D asfalt : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // 2 m
uniform sampler2D asfalt_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D beton : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // 3 m
uniform sampler2D beton_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;

struct Yuz { vec3 c; vec3 n; float r; }; // renk, dunya ekseninde normal eki, puruz (agirlikli toplam)

// t: dokunun u ekseninin dunyadaki yonu, b: boy (m), kay: kayma
void ekle(sampler2D a, sampler2D n, vec2 P, vec2 dx, vec2 dy, vec2 t, float b, float kay, float w, vec3 renk, float uzk, float kab, inout Yuz y) {
	if (w < .004) return;
	vec2 s = vec2(-t.y, t.x), uv = vec2(dot(P, t), dot(P, s)) / b + kay, ux = vec2(dot(dx, t), dot(dx, s)) / b, uy = vec2(dot(dy, t), dot(dy, s)) / b; if (uzk > .915) { vec4 o = textureLod(a, uv, 10.0); y.c += o.rgb * renk * w; y.r += o.a * w; return; } // cok uzakta desen secilmez: ortalama renk yeter
	vec4 c = textureGrad(a, uv, ux, uy);
	if (uzk > .01) c = mix(c, textureLod(a, uv, 10.0), uzk); // uzakta desen tekrari gorunmesin
	y.c += c.rgb * renk * w; y.r += c.a * w;
	if (uzk < .98) { vec2 m = textureGrad(n, uv, ux, uy).xy * 2.0 - 1.0; y.n += (vec3(t.x, 0.0, t.y) * m.x - vec3(s.x, 0.0, s.y) * m.y) * w * kab * (1.0 - uzk); }
}

float cizgi(float x, float g, float px) { return clamp((g - abs(x)) / max(px, .004) + .5, 0.0, 1.0); }

// e: kenardan iceri uzaklik (m), H: yari en, t: yolun yonu, yas: 0 yeni 1 eski, iz: teker izlerinin gorunurlugu
void asfalt_ciz(vec2 P, vec2 dx, vec2 dy, float px, float e, float H, vec2 t, float yas, float iz, float w, inout Yuz y) {
	if (w < .004) return;
	vec2 s = vec2(-t.y, t.x), q = vec2(dot(P, t), dot(P, s)); float yn = smoothstep(.10, .015, px), uzk = mix(.42, .95, smoothstep(.02, .22, px));
	vec4 g = texture(gurultu, P / 23.0), gb = texture(gurultu, P / 131.0); float ph = h21(floor(vec2(t.x, t.y) * 61.0 + H * 7.0) + 3.0); // sokaga ozel sayi
	float a = clamp(yas + (gb.r - .5) * .5, 0.0, 1.0);
	vec3 k = mix(vec3(.72, .73, .77), vec3(1.72, 1.68, 1.60), a); float pz = 0.0;
	// teker izleri: serit ortasinda yag, iki yaninda cilalanmis asfalt
	float n = max(1.0, round(H * 2.0 / 3.3)), sw = H * 2.0 / n, x = abs(fract(max(e, 0.0) / sw) - .5) * sw;
	if (H > 2.2) { float tk = exp(-pow((x - .80) / .24, 2.0)), yg = exp(-pow(x / .20, 2.0)) * smoothstep(.35, .75, g.g); k *= 1.0 - iz * (tk * .13 + yg * .20 * a); pz -= iz * tk * .07; }
	// boyuna altyapi kazisi ve dikdortgen yamalar
	float kz = step(.62, ph) * cizgi(e - mix(.7, H * .8, fract(ph * 7.3)), .36, px) * smoothstep(.42, .50, gb.g);
	vec2 hu = vec2(13.0, max(H, 2.0)), hc = vec2(floor(q.x / hu.x), floor(max(e, 0.0) / hu.y)); vec3 hr = vec3(h21(hc + ph * 91.0), h21(hc + 7.7 + ph * 53.0), h21(hc + 19.3 + ph * 37.0));
	vec2 hy = vec2(.7 + hr.y * 2.3, .45 + hr.z * .65), hp = vec2((fract(q.x / hu.x) - .3 - .4 * hr.z) * hu.x, e - hu.y * (hc.y + .5)); vec2 hd = hy - abs(hp); float hk = min(hd.x, hd.y);
	float ym = step(hr.x, .30) * step(.0, e) * clamp(hk / max(px, .02) + .5, 0.0, 1.0), yam = max(kz, ym);
	k = mix(k, k * mix(.58, .84, hr.y), yam * .85); k *= 1.0 - .42 * step(hr.x, .30) * cizgi(hk, .018, px) * yn;
	// catlaklar: ince ag ve bitumle doldurulmus uzun catlak
	float ck = 0.0; if (px < .12) { float c1 = abs(textureGrad(gurultu, P / 5.7, dx / 5.7, dy / 5.7).r - .5), c2 = abs(textureGrad(gurultu, P / 17.0 + .31, dx / 17.0, dy / 17.0).g - .5); ck = (smoothstep(.010 + px * .25, .001, c1) * smoothstep(.52, .66, g.r) * .7 + smoothstep(.0035 + px * .12, .0005, c2) * .75) * smoothstep(.12, .02, px) * smoothstep(.35, .8, a) * (1.0 - yam); }
	k *= 1.0 - .55 * ck; pz -= .12 * ck;
	// kenarda toz ve kum, damlayan yag lekeleri
	float toz = smoothstep(1.0, .02, e + (g.g - .5) * 1.1) * (.30 + .70 * g.r); k = mix(k, vec3(2.9, 2.62, 2.16), toz * .42 * smoothstep(.1, .5, yas));
	k *= .90 + .20 * g.r + .14 * (g.b - .5);
	float w2 = smoothstep(.42, .58, texture(gurultu, P / 9.7).b); vec2 t2 = vec2(t.x * .76 - t.y * .65, t.x * .65 + t.y * .76);
	Yuz z = Yuz(vec3(0.0), vec3(0.0), 0.0); // iki kez, donuk: tekrar secilmesin
	if (uzk > .915) w2 = 0.0; ekle(asfalt, asfalt_n, P, dx, dy, t, 2.0, 0.0, 1.0 - w2, k, uzk, .85, z); ekle(asfalt, asfalt_n, P, dx, dy, t2, 2.63, .37, w2, k, uzk, .85, z);
	y.c += z.c * w; y.n += z.n * w; y.r += (z.r + pz) * w;
}

// Karda yolun acilan payi: teker izleri, kavsaklar ve tuzlanan ana caddeler. e: kenardan iceri uzaklik, H yari en, iz: kavsaktan uzaklik
float kar_acik(float e, float H, float iz, float g) {
	float n = max(1.0, round(H * 2.0 / 3.3)), sw = H * 2.0 / n, x = abs(fract(max(e, 0.0) / sw) - .5) * sw, tk = exp(-pow((x - .78) / .27, 2.0)), ana = smoothstep(2.7, 4.2, H);
	return smoothstep(.08, .95, e + (g - .5) * .7) * mix(.62 + .4 * g, mix(tk * .88, max(tk, .58 + .55 * g), ana), iz);
}
// emici: 0 sert zemin, 1 cim ve toprak (su icine ceker, parlamaz).
// Yagmur: gozenekli yuzey koyulasir, cukurlarda su birikir. Kar: ustunu orter, acik payinda sulu camur kalir. N: dunya normali
void islat(vec2 P, float px, float cukur, float acik, float emici, float ua, inout vec3 c, inout float r, inout vec3 N, inout float sp) {
	vec3 hv = hava.xyz * ua; if (hv.x + hv.y < .01) return; // ua: 0 ustu kapali yer
	float g = texture(gurultu, P / 11.0).r * .6 + texture(gurultu, P / 37.0).g * .4, duz = smoothstep(.90, .985, N.y), is = max(hv.x, hv.y * smoothstep(.1, .6, acik));
	float su = is * smoothstep(.60 - .20 * is, .69 - .15 * is, g * .60 + cukur * .50) * duz * (1.0 - hv.y * .7) * (1.0 - .92 * emici), film = is * duz * (1.0 - emici) * smoothstep(.30, .55, g * .7 + cukur * .3); // su: birikinti, film: yuzeyi kaplayan ince su
	c *= mix(1.0, mix(.50, .72, emici), is * .88); r = mix(mix(r, r * mix(.52, .86, emici), is), .30, film * .75); r = mix(r, .03, su); sp = mix(sp, .5, is); N = normalize(mix(N, vec3(0.0, 1.0, 0.0), max(su * .97, film * .55)));
	if (hv.z > .01 && px < .05) {
		for (int i = 0; i < 2; i++) { // damla halkalari
			vec2 p = P * (3.1 + float(i) * 1.7) + float(i) * 7.3, k = floor(p); float t = fract(TIME * 1.3 + h21(k)), d = length(p - k - .5 + (vec2(h21(k + 3.1), h21(k + 9.7)) - .5) * .5);
			float h = sin((d - t * .5) * 60.0) * smoothstep(.06, .0, abs(d - t * .5)) * (1.0 - t); vec2 y = normalize(p - k - .5 + 1e-4) * h * .26 * max(su, film * .35) * hv.z * smoothstep(.05, .01, px); N = normalize(N + vec3(y.x, 0.0, y.y)); }
		vec2 q = P * 15.0, k = floor(q); float t = TIME * 5.0 + h21(k) * 9.0, f = step(.955, h21(k + floor(t) * 1.7)) * (1.0 - fract(t)) * smoothstep(.34, .10, length(q - k - .5)); c += vec3(.16, .17, .18) * f * hv.z * smoothstep(.035, .012, px) * (1.0 - gece * .8); // carpan damlalarin parilti
	}
	if (hv.y < .01) return;
	float yat = hv.y * smoothstep(.55, .85, N.y), g2 = texture(gurultu, P / 1.7).b, ac = clamp(acik + (g2 - .5) * .7 * smoothstep(.02, .3, acik), 0.0, 1.0);
	float kr = yat * smoothstep(.0, .35, hv.y * 1.45 - cukur * .30 + (g - .5) * .9) * (1.0 - smoothstep(.35, .75, ac)); c = mix(c, vec3(.27, .28, .30) * (.7 + .6 * g2), yat * smoothstep(.15, .5, ac) * (.25 + .45 * g2)); // sulu kar
	c = mix(c, KAR * (.86 + .13 * g + .08 * (g2 - .5)), kr); r = mix(r, .80, kr); sp = mix(sp, .3, kr); vec2 t = (texture(gurultu, P / 3.3).rg - .5) * .22 * smoothstep(.10, .02, px); N = normalize(mix(N, vec3(t.x, 1.0, t.y), kr * .8));
}
