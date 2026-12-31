shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "ortak.gdshaderinc"
// Araclar. Parcalar ve UV'ler: araba.gd.  INSTANCE_CUSTOM: x renk, y tohum (taksi, jant, plaka), z < 1.5 park etmis (kir), >= 2: seyir halinde (2 + 1 fren + 2 sol sinyal + 4 sag sinyal), w teker donusu
uniform vec2 menzil = vec2(-1.0, 1e9); // bu modelin gorundugu uzaklik araligi (ornek basina)
uniform bool golge_ayri = false; // yakindaki golgeyi baska model duserir
uniform int tip = 0; // 0 sedan 1 hatchback 2 hafif ticari 3 eski sedan 4 SUV 5 minibus 6 otobus 7 kamyonet
uniform vec4 AR[9];
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform sampler2D plaka : source_color, filter_linear_mipmap_anisotropic, repeat_disable; // 4x8: 28 plaka, taksi yazisi, 3 otobus yazisi
varying flat vec4 oz;
varying vec3 wp;
varying vec3 yp;
varying vec3 yn;
varying flat float taksi;
varying flat vec3 ex; // aracin eksenleri: fragment icindeki MODEL_MATRIX ornegin degil, butun kumenindir
varying flat vec3 ey;
varying flat vec3 ez;

void vertex() {
	float uz = distance(MODEL_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz); oz = INSTANCE_CUSTOM; int p = int(COLOR.r * 16.0 + .5); taksi = (tip == 0 && oz.y > .94) || (tip == 3 && oz.y > .985) ? 1.0 : 0.0;
	if ((p == 1 || p == 2) && oz.z >= 1.5) { float a = oz.w * TAU, c = cos(a), s = sin(a); vec2 q = VERTEX.zy - vec2(UV2.x, AR[1].z), n = NORMAL.zy; VERTEX.zy = vec2(UV2.x, AR[1].z) + vec2(q.x * c + q.y * s, q.y * c - q.x * s); NORMAL.zy = vec2(n.x * c + n.y * s, n.y * c - n.x * s); }
	yp = VERTEX; yn = NORMAL; if ((uz < menzil.x && (!IN_SHADOW_PASS || golge_ayri)) || uz >= menzil.y || (p == 6 && taksi < .5)) VERTEX = vec3(0.0);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; ex = normalize(MODEL_MATRIX[0].xyz); ey = normalize(MODEL_MATRIX[1].xyz); ez = normalize(MODEL_MATRIX[2].xyz);
}

float ic(float d, float px) { return clamp(.5 - d / px, 0.0, 1.0); } // d < 0 ise icerde
float hat(float d, float w, float px) { return clamp((w - abs(d)) / px + .5, 0.0, 1.0) * min(1.0, 2.2 * w / px); }
float kutu(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float dogru(vec2 p, vec2 a, vec2 b) { vec2 e = b - a; return length(p - a - e * clamp(dot(p - a, e) / dot(e, e), 0.0, 1.0)); }

// Gece isikli otobusun ici. a: camdaki yer, d: iceri giden isin (|x| = 1), sd: aracin tohumu. Karsi cam ve duvar, tavan isiklari, koltuklar, direkler, oturan ve ayakta yolcular
vec3 otobus_ici(vec3 a, vec3 d, float sd, float px) {
	float sc = d.y > .01 ? (2.62 - a.y) / d.y : 9.0, sw = min(sc, 2.4); vec3 q = a + d * sw, c = vec3(.40, .41, .42) * (.65 + .35 * smoothstep(.9, 2.4, q.y));
	if (sc < 2.4) c = vec3(.50) + 1.5 * hat(abs(sw - 1.2) - .60, .06, px * 1.5); // tavan ve iki isik seridi
	else c = mix(c, vec3(.010, .012, .018), ic(max(abs(q.y - 1.66) - .60, .045 - abs(fract(q.z / 1.42 + .2) - .5) * 1.42), px)); // karsi cam: disarisi karanlik
	for (int i = 0; i < 3; i++) {
		float de = i == 0 ? 1.92 : i == 1 ? 1.16 : .46; if (de > sc) continue; bool ay = i == 1; vec3 p = a + d * de; float ar = ay ? 1.9 : .82, u = p.z / ar + float(i) * .37, id = floor(u), f = (u - id - .5) * ar, h = h11(id * 7.13 + sd * 91.7 + float(i) * 37.0), h2 = fract(h * 57.3), by = ay ? .36 + h2 * .10 : 0.0;
		if (ay) c = mix(c, vec3(.75, .42, .05), hat(f - .55, .018, px)); else c = mix(c, vec3(.035, .08, .27), ic(kutu(vec2(f + .19, p.y - 1.16), vec2(.045, .43), .04), px)); // direk ya da koltuk arkaligi
		if (h < (ay ? .34 : .58)) { vec3 gy = h2 < .3 ? vec3(.05, .06, .09) : h2 < .5 ? vec3(.24, .05, .05) : h2 < .7 ? vec3(.20, .19, .17) : h2 < .85 ? vec3(.05, .11, .09) : vec3(.33, .30, .26);
			c = mix(c, gy, ic(kutu(vec2(f, p.y - 1.10 - by), vec2(ay ? .17 : .13, .40), .11), px)); float ba = (length(vec2(f - .02, p.y - 1.64 - by) / vec2(.098, .125)) - 1.0) * .1; c = mix(c, vec3(.42, .27, .19), ic(ba, px)); c = mix(c, vec3(.03, .022, .018), ic(max(ba - .006, (h < .2 ? 1.60 : 1.67) + by - p.y - (f < 0.0 ? .06 : 0.0)), px)); }
	}
	return c;
}

vec3 renk(float h, float t, out float met) {
	met = 0.0; if (taksi > .5) return vec3(.80, .44, .012);
	if (tip == 6) return vec3(.78, .79, .79);
	if (tip == 3) { if (h < .40) return vec3(.74, .73, .69); if (h < .55) return vec3(.62, .54, .38); if (h < .68) return vec3(.22, .35, .44); if (h < .80) return vec3(.20, .018, .022); if (h < .90) return vec3(.40, .41, .41); return vec3(.05, .15, .09); }
	float b = tip == 2 || tip == 5 || tip == 7 ? .70 : .36; if (h < b) return vec3(.72, .72, .705); h = (h - b) / (1.0 - b);
	if (h < .26) { met = .45; return vec3(.40, .41, .425); } if (h < .45) { met = .40; return vec3(.085, .09, .10); } if (h < .61) return vec3(.012, .012, .014); if (h < .72) { met = .3; return vec3(.018, .055, .20); }
	if (h < .82) return vec3(.36, .012, .014); if (h < .88) { met = .35; return vec3(.27, .215, .155); } if (h < .93) { met = .3; return vec3(.09, .19, .30); } if (h < .97) return vec3(.13, .010, .022); met = .3; return vec3(.025, .075, .05);
}

// Boyada ve camda yansiyan sokak: ufkun altinda asfalt, ustunde binalar; gerisi gokyuzu
vec4 cevre(vec3 R, float pay) {
	float el = R.y / max(length(R.xz), .001), az = atan(R.x, R.z) * 2.6 + dot(floor(wp.xz / 9.0), vec2(1.7, 3.1)), s = sqrt(max(1.0 - pay * pay, 0.0)) / max(pay, .12), hb = h11(floor(az) + 3.0), t = s * (.55 + .60 * hb) + .06;
	if (el < -.02) return vec4(vec3(.105, .10, .095) * (gunes_isik.rgb * (.25 + .55 * pay) + .10), 1.0);
	vec3 c = mix(vec3(.56, .50, .41), vec3(.54, .53, .51), hb); vec2 w = abs(fract(vec2(az * 3.0, el * 5.0 / max(t, .2))) - .5); c = mix(c, vec3(.12, .13, .14), smoothstep(.34, .24, w.x) * smoothstep(.34, .22, w.y) * .6);
	c *= gunes_isik.rgb * (max(dot(gunes_yon.xz, -normalize(R.xz + 1e-5)), 0.0) * .70 + .20) + vec3(.02) * (1.0 - gece); return vec4(c, smoothstep(t + .07, t - .05, el) * smoothstep(1.02, .90, pay));
}

void fragment() {
	int p = int(COLOR.r * 16.0 + .5); float s = UV.x, h = UV.y, x = abs(yp.x), y = yp.y, z = yp.z, px = max(length(fwidth(yp)) * .58, .0006), t1 = fract(oz.y * 7.31 + .13), t2 = fract(oz.y * 23.7), t3 = fract(oz.x * 51.3 + oz.y * 13.0);
	vec3 V = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz), no = normalize(yn); bool seyir = oz.z >= 1.5, onde = UV2.x > 0.0; int bay = seyir ? int(oz.z + .5) - 2 : 0; bool tunel = (bay & 8) > 0; float gece_ = tunel ? 1.0 : max(gece, hava.w * .45); float fren = (bay & 1) > 0 ? 1.0 : 0.0, sny = step(.5, fract(TIME * 1.4 + t1)) * (((bay & 2) > 0 && yp.x > 0.0) || ((bay & 4) > 0 && yp.x < 0.0) ? 1.0 : 0.0);
	float met, r = .16, m = 0.0, sp = .55, ao = 1.0, ay = 0.0; vec3 bo = renk(oz.x, t1, met), c = bo, em = vec3(0.0); float parl = 1.0; // parl: cevreyi ne kadar yansittigi
	vec4 g = texture(gurultu, vec2(z * .23 + oz.x * 9.0, y * .31 + yp.x * .17)); float yakin = smoothstep(.030, .006, px), kir = seyir ? .35 : fract(oz.z) * fract(oz.z);
	if (p == 0) {
		float A = tip == 6 ? .34 : .22;
		if (s > 1.9) { float d = min(length(vec2(z - AR[1].x, y - AR[1].z)), length(vec2(z - AR[1].y, y - AR[1].z))); if (d < AR[1].w) discard; float du = smoothstep(AR[1].w + .035, AR[1].w + .005, d); no = normalize(no + vec3(0.0, 0.0, 0.0)); c *= 1.0 - .25 * du; if (tip == 4 && d < AR[1].w + .055) { c = vec3(.022); r = .6; parl = .2; } }
		float w = x + (onde ? max(0.0, AR[6].z - z) : max(0.0, z - AR[6].w)); bool yan = s > 1.0, alin = s < 1.0 && (onde ? UV2.x > AR[8].x - .42 : UV2.x < AR[8].y + .30);
		float cam = 0.0, ks = 0.0, sy = 0.0, zc = 0.0; vec2 iy = vec2(0.0); // cam payi, ince aralik cizgisi, siyah plastik
		bool panel = (tip == 2 && t2 < .35) || (tip == 5 && t2 < .45);
		if (!yan) { // on ve arka cam
			vec2 q = onde ? AR[0].xy : AR[0].zw; float d = max(max(q.x - y, y - q.y), (onde ? .045 : .075) - (1.0 - s) * (tip == 6 ? 1.15 : tip == 5 ? .85 : .62)); if (tip == 6 && !onde) d = max(d, 1.75 - y);
			if (panel && !onde && t3 < .5) d = 1.0; if ((tip == 2 || tip == 5) && !onde) d = max(d, .035 - x);
			cam = ic(d, px); sy = ic(d - .018, px); if (onde && tip != 6) { float dt = min(dogru(vec2(yp.x, y), vec2(.52, q.x + .055), vec2(-.05, q.x + .012)), dogru(vec2(yp.x, y), vec2(-.12, q.x + .055), vec2(-.62, q.x + .012))); ks = max(ks, 0.0); if (dt < .011 + px) { cam *= 1.0 - hat(dt, .010, px); } }
		} else if (s < 2.0) { // yan camlar
			float dT = (s - 1.0) * h, dB = (2.0 - s) * h, sl = tip == 0 ? .75 : tip == 1 ? .55 : tip == 3 ? .85 : tip == 4 ? .5 : .05, zs = panel ? AR[2].y + .04 : AR[2].w + dB * sl;
			if (tip == 6) { // otobus: boydan boya koyu cam, sagda kapilar
				float d = max(.40 - dT, .02 - dB); d = max(d, max(z - 5.35, -5.55 - z)); cam = ic(d, px); sy = cam; float b = abs(fract(z / 1.42 + .2) - .5) * 1.42; cam *= 1.0 - ic(b - .02, px); if (y > 2.32 && y < 2.36) cam = 0.0;
			} else {
				float d = max(max(.050 - dT, .012 - dB), zs - z); if (tip == 5 || tip == 7) d = max(d, z - 1.95); cam = ic(d, px); sy = ic(d - .014, px);
				float bz = AR[2].y; cam *= 1.0 - ic(abs(z - bz) - .040, px); if (AR[2].w < AR[2].z - .15 && !panel) cam *= 1.0 - ic(abs(z - AR[2].z - .02 - dB * sl * .3) - .028, px); if (tip == 5 && !panel) cam *= 1.0 - ic(abs(z + 1.45) - .045, px);
				if (tip == 0 || tip == 1 || tip == 4) cam *= 1.0 - ic(abs(z - AR[2].x + .13 + dB * .0) - .014, px) * step(AR[2].x - .4, z);
				ks = max(ks, hat(z - bz, .003, px) * step(dT, h)); ks = max(ks, hat(dT - .018, .003, px) * step(zs - .08, z) * (1.0 - sy)); if (tip == 3 || tip == 5) { float kr = hat(d - .016, .008, px); c = mix(c, vec3(.5), kr * step(float(tip), 3.5)); }
			}
		}
		// --- sac: kapi araliklari, kaput, bagaj
		if (yan && s < 3.0 && tip != 6) {
			float ust = s > 2.0 ? 1.0 : 0.0, bz = AR[2].y, ay1 = A + .13; float ar = step(ay1, y); ks = max(ks, ust * ar * hat(z - AR[2].x - .05 * smoothstep(.75, .35, y), .003, px)); ks = max(ks, ust * ar * hat(z - bz, .003, px));
			if (tip != 7) ks = max(ks, ust * ar * hat(z - AR[2].z - (tip == 5 ? 0.0 : -.10 * smoothstep(.75, .95, y)), .003, px)); ks = max(ks, ust * hat(y - ay1, .003, px) * step(AR[2].z, z) * step(z, AR[2].x + .05));
			if (tip == 2 && yan) ks = max(ks, ust * hat(y - .98, .006, px) * step(AR[2].z - .9, z) * step(z, bz)); // surgulu kapi rayi
			if (yp.x < 0.0 && ust > .5) ks = max(ks, hat(kutu(vec2(z - AR[1].y + .06, y - AR[1].w - AR[1].z - .20), vec2(.075, .07), .02), .003, px)); // yakit kapagi
			float kv = y - (AR[3].z + (tip == 3 ? .02 : .12)); no.y += (smoothstep(-.022, 0.0, kv) * smoothstep(.05, .0, kv) * .34 - smoothstep(-.05, -.02, kv) * smoothstep(.0, -.02, kv) * .16) * ust; // omuz cizgisi
			float ks2 = y - (A + .24); no.y += smoothstep(-.03, 0.0, ks2) * smoothstep(.05, .0, ks2) * .22 * ust;
			if (tip == 3 || tip == 2) { float ct = ic(abs(y - .58) - .030, px) * ust * step(abs(z - .1), 1.0); if (ct > 0.0) { c = mix(c, vec3(.025), ct); r = mix(r, .55, ct); parl *= 1.0 - .8 * ct; } } // yan cita
			if (y < A + .10 || (tip == 4 && y < A + .20)) { c = tip == 4 || tip == 2 || tip == 5 ? vec3(.022) : c * .75; if (tip == 4 || tip == 2) { r = .6; parl = .2; } }
			if (taksi > .5) { float dm = ic(abs(y - .60) - .055, px) * ust; vec2 q = floor(vec2(z, y - .545) / .055); c = mix(c, mod(q.x + q.y, 2.0) < .5 ? vec3(.012) : vec3(.72), dm * step(z, AR[2].x) * step(AR[2].z, z)); }
			ks = max(ks, ust * hat(z - (onde ? AR[1].x + AR[1].w + .06 : AR[1].y - AR[1].w - .06), .003, px) * step(y, AR[3].z - .05) * step(tip == 3 ? 9.0 : 0.0, 1.0)); // tampon eki
		}
		if (!yan && onde && y < AR[0].x && tip < 5) { ks = max(ks, hat((s - .905) * .74, .003, px) * step(UV2.x, AR[6].z + .02) * step(tip == 3 ? 9.0 : 0.0, 9.5)); ks = max(ks, hat(UV2.x - AR[6].z - .03, .003, px) * step(s, .905)); }
		if (!yan && !onde && tip != 6 && tip != 7) { float yu = tip == 0 || tip == 3 ? AR[0].z - .02 : AR[0].w + .06, ya2 = tip == 0 ? .66 : tip == 3 ? .60 : tip == 5 || tip == 2 ? .50 : .62; ks = max(ks, hat(x - .64 * (tip == 5 ? 1.22 : tip == 2 ? 1.1 : 1.0), .003, px) * step(ya2, y) * step(y, yu)); ks = max(ks, hat(y - ya2, .003, px) * step(x, .64 * (tip == 5 ? 1.22 : tip == 2 ? 1.1 : 1.0))); if (tip == 2 || tip == 5) ks = max(ks, hat(x, .004, px) * step(ya2, y) * step(y, yu)); }
		// --- on ve arka yuz
		if (tip == 6) { // belediye otobusu: iki renk, kapilar, isikli yazi
			float bant = smoothstep(.0, .02, y - (.62 + .30 * smoothstep(-6.0, 6.0, z) + .12 * sin(z * .55))); if (cam < .5) c = mix(vec3(.02, .22, .34), c, bant); if (yan && y > 2.62) c = vec3(.78);
			if (yan && yp.x < 0.0) for (int i = 0; i < 3; i++) { float kz = i == 0 ? 4.55 : i == 1 ? .60 : -4.05; float d = kutu(vec2(z - kz, y - 1.42), vec2(.66, 1.05), .05); if (d < px) { float dc = max(kutu(vec2(abs(z - kz) - .33, y - 1.42), vec2(.27, .96), .06), -.0); c = mix(c, vec3(.018), ic(d, px)); r = .4; cam = max(cam * (1.0 - ic(d, px)), ic(dc, px)); sy = 1.0; ks = 0.0; } }
			if (!yan && onde && y > 2.52 && y < 2.86 && x < .98) { c = vec3(.012); r = .08; vec2 q = vec2(yp.x / 1.96 + .5, (2.86 - y) / .34); float t = textureLod(plaka, (vec2(1.0 + floor(t1 * 2.99), 7.0) + q) / vec2(4.0, 8.0), px > .02 ? 2.0 : 0.0).r; em = vec3(1.0, .42, .04) * t * (1.2 + gece); cam = 0.0; sy = 1.0; }
		}
		if (alin || (yan && s < 3.0)) {
			if (onde) {
				if (alin && (AR[7].w > .5 || tip == 3)) { float d = tip == 3 ? max(abs(y - .485) - .085, -1.0) : max(y - AR[7].z - .10, -1.0); float a = ic(d, px); c = mix(c, vec3(.024), a); r = mix(r, .55, a); parl *= 1.0 - .8 * a; if (tip == 3) c = mix(c, vec3(.45), hat(y - .545, .010, px)); }
				if (alin && AR[7].x > 0.0) { float d = kutu(vec2(x, y - (AR[7].y + AR[7].z) * .5), vec2(AR[7].x, (AR[7].z - AR[7].y) * .5), .04); float a = ic(d, px); vec2 q = abs(fract(vec2(x / .05 + floor(y / .025) * .5, y / .025)) - .5); c = mix(c, vec3(.010) + .03 * smoothstep(.36, .46, max(q.x, q.y)) * yakin, a); r = mix(r, .6, a); parl *= 1.0 - .85 * a; float sis = length(vec2(x - AR[7].x + .02, y - (AR[7].y + AR[7].z) * .5)) - .042; c = mix(c, vec3(.55), ic(sis, px)); }
				if (alin && AR[5].w < 2.5) { float yo = (AR[5].y + AR[5].z) * .5, yh = (AR[5].z - AR[5].y) * .5, d = kutu(vec2(x, y - yo), vec2(AR[5].x, yh * (1.0 - .25 * smoothstep(.1, AR[5].x, x))), .03), a = ic(d, px); float cu = abs(fract((y - yo) / .034) - .5); c = mix(c, vec3(.012) + (AR[5].w > .5 ? .16 : .04) * smoothstep(.30, .42, cu) * yakin, a); r = mix(r, .45, a); parl *= 1.0 - .7 * a; float kr = hat(d + .004, .007, px); c = mix(c, vec3(.52), kr); m = mix(m, .85, kr); r = mix(r, .2, kr); parl = mix(parl, 1.0, kr);
					float rz = length((vec2(x, y - yo) / vec2(.062, .046))) - 1.0; float e = ic(rz * .05, px); c = mix(c, vec3(.58), e); m = mix(m, .9, e); r = mix(r, .18, e); }
				float yc = AR[3].z + (tip == 3 || tip == 6 ? 0.0 : .10 * (w - AR[3].x)), hh = AR[3].w * (tip == 3 || tip == 6 ? 1.0 : smoothstep(AR[3].y + .10, AR[3].y - .42, w) * .75 + .35 * smoothstep(AR[3].x - .02, AR[3].x + .12, w)), d = max(max(AR[3].x - w, w - AR[3].y), abs(y - yc) - hh), a = ic(d, px); // far
				if (a > 0.0 && s < 2.75) { vec2 q = vec2(w - AR[3].x, y - yc); float l1 = length(q - vec2(.12, 0.0)) - .048, l2 = length(q - vec2(.27, .008)) - .042, me = min(l1, l2); vec3 fc = mix(vec3(.10, .105, .11), vec3(.62, .64, .66), smoothstep(.02, -.004, me) * .9 + .18 * smoothstep(.3, .5, abs(fract(q.y / .018) - .5)) * yakin); fc = mix(fc, vec3(.02), hat(me, .005, px)); if (w > AR[3].y - .13 && tip != 6) fc = vec3(.55, .20, .03); c = mix(c, fc, a); r = mix(r, .05, a); sp = mix(sp, .8, a); c = mix(c, vec3(.015), hat(d + .006, .006, px)); ks = 0.0;
					if (seyir) { float gun = smoothstep(.012, .0, abs(abs(y - yc) - hh + .016)) * step(w, AR[3].y - .14); em += a * (vec3(1.0, .97, .90) * (gun * 1.6 + gece_ * (smoothstep(.01, -.02, me) * 26.0 + 1.0)) + vec3(1.0, .38, .02) * sny * step(AR[3].y - .13, w) * 7.0); } }
			} else {
				if (alin && (AR[7].w > .5 || tip == 3)) { float d = tip == 3 ? abs(y - .485) - .085 : y - AR[7].z - .06, a = ic(d, px); c = mix(c, vec3(.024), a); r = mix(r, .55, a); parl *= 1.0 - .8 * a; if (tip == 3) c = mix(c, vec3(.45), hat(y - .545, .010, px)); }
				else if (alin) { float a = ic(y - .36, px); c = mix(c, vec3(.02), a); r = mix(r, .6, a); parl *= 1.0 - .8 * a; }
				if (alin && tip < 6) { float rf = kutu(vec2(x - .60, y - .40), vec2(.07, .016), .008); c = mix(c, vec3(.32, .01, .01), ic(rf, px)); }
				float yc = AR[4].z + (tip == 0 || tip == 4 ? .10 * (w - AR[4].x) : 0.0), hh = AR[4].w * (tip == 0 || tip == 4 ? .55 + .45 * smoothstep(AR[4].x, AR[4].x + .25, w) : 1.0), d = max(max(AR[4].x - w, w - AR[4].y), abs(y - yc) - hh), a = ic(d + .006, px); // stop
				if (a > 0.0 && s < 2.75) { float q = (y - yc) / hh, u = (w - AR[4].x) / (AR[4].y - AR[4].x); bool dik = AR[4].w > .15 || tip == 1; float b = dik ? q : u * 2.0 - 1.0; bool geri = abs(b + (dik ? .35 : .50)) < .16, snyl = abs(b - (dik ? .10 : .62)) < (dik ? .22 : .16); vec3 kc = geri ? vec3(.60) : snyl ? vec3(.55, .16, .02) : vec3(.34, .006, .010); kc *= .62 + .55 * smoothstep(.2, .5, abs(fract((dik ? w : y) / .013) - .5)) * yakin + .2 * (1.0 - yakin); c = mix(c, kc, a); r = mix(r, .06, a); sp = mix(sp, .75, a); ks = 0.0;
					if (seyir) em += a * (geri ? vec3(0.0) : snyl ? vec3(1.0, .30, .01) * sny * 6.0 : vec3(1.0, .012, .015) * (gece_ * 1.1 + fren * 2.7)); } 
				c = mix(c, vec3(.012), hat(d, .005, px));
			}
			// plaka
			if (alin) { float py = y - (onde ? AR[6].x : AR[6].y); if (x < .275 && abs(py) < .070) { float a = ic(kutu(vec2(x, py), vec2(.262, .058), .008), px); vec2 q = vec2(.5 + (onde ? yp.x : -yp.x) / .524, .5 - py / .116); float n = floor(t3 * 27.99), u = clamp(q.x, .01, .99); bool uc = n > 15.5; // il ve harfler, ilk rakamlar, son rakamlar ayri karelerden: 2e_plaka.py
				n = u > .791 ? floor(h11(oz.y * 269.5 + oz.x * 183.3) * 27.99) : u > (uc ? .690 : .600) ? (uc ? 16.0 + floor(h11(oz.x * 311.7 + oz.y * 74.7) * 11.99) : floor(h11(oz.x * 311.7 + oz.y * 74.7) * 15.99)) : n; vec3 pc = textureGrad(plaka, (vec2(mod(n, 4.0), floor(n / 4.0)) + clamp(q, .01, .99)) / vec2(4.0, 8.0), dFdx(q) / vec2(4.0, 8.0), dFdy(q) / vec2(4.0, 8.0)).rgb; c = mix(c, pc * .72, a); r = mix(r, .35, a); parl *= 1.0 - .7 * a; m *= 1.0 - a; ks = 0.0; if (seyir && !onde) em += pc * a * gece_ * .5; } }
		}
		if (s >= 3.0) { c = vec3(.014); r = .9; parl = 0.0; }
		// --- cam: karanlik ic, koltuk basliklari, direklerin siyahi
		if (sy > 0.0) { c = mix(c, vec3(.012), sy * (1.0 - cam) * (tip == 3 ? .8 : 1.0)); r = mix(r, .30, sy * (1.0 - cam)); }
		if (cam > 0.0) {
			vec3 ici = vec3(.010, .012, .014); vec3 vo = vec3(dot(V, ex), dot(V, ey), dot(V, ez));
			if (yakin > .0) { float de = .42; vec3 q = yp - vo * (de / max(abs(yan ? vo.x : vo.z), .25)); if (yan) { float b1 = kutu(vec2(q.z - AR[2].y - .16, q.y - AR[8].w + .42), vec2(.115, .20), .06), b2 = kutu(vec2(q.z - AR[2].z - .10, q.y - AR[8].w + .46), vec2(.12, .19), .06); ici += vec3(.034, .034, .036) * smoothstep(.02, -.02, min(b1, b2)); ici += vec3(.05) * smoothstep(.0, .3, q.y - AR[8].w + .25) * .3; } else { float b = kutu(vec2(abs(q.x) - .36, q.y - AR[8].w + .42), vec2(.12, .19), .06); ici += vec3(.034) * smoothstep(.02, -.02, b); if (onde) ici += vec3(.045, .043, .040) * smoothstep(.10, .0, y - AR[0].x); } }
			c = mix(c, ici, cam); r = mix(r, .035, cam); sp = mix(sp, .85, cam); m *= 1.0 - cam; parl = mix(parl, 1.0, cam); if (onde && !yan) { float gs = ic(AR[0].y - .075 - y, px); c = mix(c, vec3(.02, .06, .07), gs * cam * .5); }
			if (tip == 6 && seyir && gece_ > .02) { // gece ici isikli
				vec3 ig; if (yan) ig = otobus_ici(yp, -vo / max(abs(vo.x), .25), oz.y, px);
				else { vec3 q = yp - vo * ((onde ? 1.1 : .7) / max(abs(vo.z), .25)); float ba = 1.0; if (onde) { ba = min(length((vec2(q.x - .58, q.y - 1.70)) / vec2(.10, .13)) * .1 - .1, kutu(vec2(q.x - .58, q.y - 1.18), vec2(.23, .36), .14)); } else ba = min(length((vec2(abs(abs(q.x) - .56) - .27, q.y - 1.62)) / vec2(.10, .13)) * .1 - .1, y - 1.30);
					ig = mix(vec3(.40, .40, .39) * (onde ? .14 : .8) + 1.1 * hat(abs(q.x) - .52, .05, px) * smoothstep(2.25, 2.5, q.y), vec3(.035, .032, .03), ic(ba, px)); }
				em += vec3(1.0, .93, .82) * ig * cam * gece_ * .72; }
		}
		c = mix(c, vec3(.006), ks * .92 * (1.0 - cam)); parl *= 1.0 - ks * .8 * (1.0 - cam);
		float bol = 1.0 - cam; if (met > 0.0 && c == bo) { m = met; r = .20; }
		float tz = smoothstep(.95, .15, y + (g.g - .5) * .7) * (.25 + .75 * kir) + kir * .35 * smoothstep(.35, .7, g.r) * bol; tz *= mix(1.0, .25, hava.x); c = mix(c, vec3(.34, .285, .215), tz * .42 * (cam > .5 ? .35 : 1.0)); r = mix(r, .75, tz * .55 * (cam > .5 ? .2 : 1.0)); parl *= 1.0 - tz * .45;
		ao = mix(.45, 1.0, smoothstep(.12, .75, y));
	} else if (p == 1) { // lastik
		float rr = length(UV); c = vec3(.020, .0198, .0195) * (.8 + .5 * g.g); r = .88; sp = .3; parl = 0.0; float a = atan(UV.y, UV.x); if (rr > .985) c *= 1.0 - .7 * step(.55, abs(fract(yp.x / .042) - .5) * 2.0) * yakin; else c *= 1.0 + .5 * hat(rr - .80, .006, px * 3.0) - .3 * hat(rr - .93, .008, px * 3.0); c = mix(c, vec3(.20, .165, .125), .08 + .26 * kir * g.r); ao = .75;
	} else if (p == 2) { // jant
		float rr = length(UV), a = atan(UV.y, UV.x), pr = px / AR[1].z; int st = tip == 3 || tip == 5 || tip == 6 || tip == 7 ? 3 : t2 < .38 ? 0 : t2 < .62 ? 1 : 2; vec3 jc = t1 < .78 ? vec3(.50, .505, .51) : vec3(.05); m = t1 < .78 ? .75 : .2; r = .32; float bos = 0.0;
		if (st == 0) { float b = abs(fract(a / TAU * 5.0) - .5) / 5.0 * TAU * rr; float kol = .115 - .04 * smoothstep(.2, .6, rr); bos = smoothstep(.62 + pr, .60, rr) * smoothstep(.155, .175, rr) * smoothstep(kol - pr, kol + pr, (.5 / 5.0 * TAU * rr) - b); }
		else if (st == 1) { float b = (.5 - abs(fract(a / TAU * 10.0) - .5)) / 10.0 * TAU * rr; bos = smoothstep(.62 + pr, .60, rr) * smoothstep(.21, .23, rr) * smoothstep(.036 - pr, .036 + pr, b); }
		else { float n = st == 2 ? 8.0 : 10.0, u = (fract(a / TAU * n) - .5) / n * TAU * .46; bos = smoothstep(pr, -pr, length(vec2(u, (rr - .47) * (st == 2 ? .55 : .9))) - (st == 2 ? .060 : .052)); jc = st == 2 ? vec3(.42, .425, .43) : vec3(.33, .335, .34); m = .3; r = .45; if (tip == 3 && rr < .16) { jc = vec3(.5); m = .8; r = .2; } }
		c = mix(jc, vec3(.012), bos); m *= 1.0 - bos; float fd = bos * smoothstep(.52, .50, rr) * step(float(st), 1.5); c = mix(c, vec3(.16, .15, .14), fd * .8); c *= 1.0 - .55 * hat(rr - .635, .012, pr); if (rr < .095) c = vec3(.10); if (st > 1 && rr > .14 && rr < .24) { float u = (fract(a / TAU * 5.0) - .5) / 5.0 * TAU * .19; c *= 1.0 - .6 * smoothstep(.022, .012, length(vec2(u, rr - .19))); } c = mix(c, vec3(.27, .22, .165), .16 + .36 * kir); parl = .45 * (1.0 - bos); ao = .8;
	} else if (p == 3) { c = vec3(.020); r = .5; parl = .25; } else if (p == 4) { if (no.z < -.72 && x > AR[8].z + .03 && y > .7) { c = vec3(.5); m = 1.0; r = .04; } }
	else if (p == 5) { c = vec3(.010); r = .95; sp = .1; parl = 0.0; ao = .3; }
	else if (p == 6) { c = vec3(.85, .50, .02); if (abs(yn.z) > .5) { c = mix(c, vec3(.01), textureLod(plaka, (vec2(0.0, 7.0) + clamp(UV, .02, .98)) / vec2(4.0, 8.0), 0.0).r); } em = c * gece * 1.6; r = .3; parl = .5; }
	vec3 N = normalize(ex * no.x + ey * no.y + ez * no.z); NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz); float pay = tunel ? 0.0 : gokyuzu_payi(wp.xz, .8);
	if (hava.y > .01) { float kr = hava.y * smoothstep(.55, .9, N.y); c = mix(c, vec3(.80, .83, .88), kr); r = mix(r, .85, kr); m *= 1.0 - kr; parl *= 1.0 - kr; }
	vec4 cv = cevre(reflect(-V, N), pay); if (parl > .05) RADIANCE = tunel ? vec4(vec3(.05, .04, .03), 1.0) : cv; else RADIANCE = vec4(0.0);
	ALBEDO = c; ROUGHNESS = r; METALLIC = m; SPECULAR = sp * mix(.45, 1.0, parl); AO = tunel ? ao * .06 : ao * mix(.30, 1.0, pay); AO_LIGHT_AFFECT = .1; EMISSION = em + c * (tunel ? vec3(1.0, .80, .55) * (.13 + .10 * N.y) : sekme(pay) + sokak_isigi(wp.xz, y) * (.45 + .55 * max(N.y, 0.0))) * (1.0 - m * .6);
}
