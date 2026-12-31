// Tramvay araci: oynayan parcalar ve kaplama yeri (agi araclar/20c_tram_ag.py, kaplamayi 20b_tram_arac.py uretir)
#include "ortak.gdshaderinc"
instance uniform vec4 oz = vec4(0.0, 12.0, 32.0, 0.0);  // kaplama satiri (0 TFS, 1-6 Duwag), arac no, yon tabelasi (<0 sonuk), bayrak: 1 far, 2 kuyruk, 4 fren, 8 arkadaki uc, 16 iki aracli dizinin ortasi
instance uniform vec4 kp = vec4(0.0, 0.0, 1.0, 0.0);    // sol ve sag kapilarin acikligi, ic isik, teker acisi
instance uniform vec4 ek = vec4(0.0);                    // komsu parcalara gore donus (on, arka) ve egim (on, arka)
uniform sampler2DArray kap : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
void don(inout vec3 v, inout vec3 n, float a, float eg, float z0) { float c = cos(a), s = sin(a); vec3 q = v - vec3(0.0, 0.0, z0); v = vec3(q.x * c + q.z * s, q.y + eg * abs(q.z), q.z * c - q.x * s + z0); n = vec3(n.x * c + n.z * s, n.y, n.z * c - n.x * s); }
void oynat(vec4 h, inout vec3 v, inout vec3 n) {
	int t = int(h.x + .5); if (t == 0) return;
	if (t < 3) { float a = h.y > 0.0 ? kp.y : kp.x; if (a < .001) return;
		if (t == 1) { v.x += h.y * smoothstep(0.0, .28, a) * .072; v.z += h.z * smoothstep(.14, 1.0, a) * (h.w - .02); } // disari cikar, yana kayar
		else { float d = (v.z - h.w) * h.z, q = a * 1.50, p = .40, c = cos(q), s = sin(q), ic = d <= p + .001 ? d : 2.0 * p - d; v.z = h.w + h.z * d * c; v.x -= h.y * (s * ic + .02 * a); float g = d <= p + .001 ? 1.0 : -1.0; n = normalize(vec3(n.x * c, n.y, n.z) + vec3(0.0, 0.0, h.z * g * s * abs(n.x))); } }
	else if (t == 3) { bool on = h.y < .5; don(v, n, (on ? ek.x : ek.y) * h.z, (on ? ek.z : ek.w) * h.z, h.w); }
	else { float c = cos(kp.w), s = sin(kp.w); vec2 q = v.zy - h.yz; v.zy = h.yz + vec2(q.x * c + q.y * s, q.y * c - q.x * s); n.zy = vec2(n.z * c + n.y * s, n.y * c - n.z * s); if (t == 5) { bool on = h.w < 0.0; don(v, n, (on ? ek.x : ek.y) * .5, (on ? ek.z : ek.w) * .5, h.w); } }
}
// kaplama rengi: p 0 uc parcanin yani, 1 orta parcanin yani, 2 on yuz; m: metre (burundan geriye, raydan yukari)
vec4 kaplama(int p, vec2 m, vec2 dx, vec2 dy) {
	bool tfs = oz.x < .5; float x0 = p == 0 ? 0.0 : p == 1 ? (tfs ? 2008.0 : 1632.0) : (tfs ? 2552.0 : 2800.0), boy = p == 0 ? (tfs ? 12.55 : 10.2) : p == 1 ? (tfs ? 3.4 : 7.3) : 2.4; const vec2 K = 160.0 / vec2(4096.0, 512.0);
	return textureGrad(kap, vec3(vec2(x0 + clamp(m.x, .008, boy - .008) * 160.0, clamp(3.32 - m.y, .008, 3.19) * 160.0) / vec2(4096.0, 512.0), oz.x), dx * K, dy * K);
}
vec4 yazi(vec4 r, vec2 u, vec2 b, vec2 dx, vec2 dy) { // r: dokudaki yer (piksel), u 0..1, b: metre olarak boyu
	if (u.x <= 0.0 || u.y <= 0.0 || u.x >= 1.0 || u.y >= 1.0) return vec4(0.0); float ka = floor(r.y / 512.0); const vec2 B = vec2(4096.0, 512.0); return textureGrad(kap, vec3((vec2(r.x, r.y - ka * 512.0) + clamp(u, .006, .994) * r.zw) / B, ka), dx / b * r.zw / B, dy / b * r.zw / B);
}
// boyada ve camda yansiyan sokak: ufkun altinda zemin, ustunde binalar; gerisi gokyuzu (araba.gdshader ile ayni)
vec4 cevre(vec3 R, float pay, vec3 wp) {
	float el = R.y / max(length(R.xz), .001), az = atan(R.x, R.z) * 2.6 + dot(floor(wp.xz / 9.0), vec2(1.7, 3.1)), s = sqrt(max(1.0 - pay * pay, 0.0)) / max(pay, .12), hb = h11(floor(az) + 3.0), t = s * (.55 + .60 * hb) + .06;
	if (el < -.02) return vec4(vec3(.105, .10, .095) * (gunes_isik.rgb * (.25 + .55 * pay) + .10), 1.0);
	vec3 c = mix(vec3(.56, .50, .41), vec3(.54, .53, .51), hb); vec2 w = abs(fract(vec2(az * 3.0, el * 5.0 / max(t, .2))) - .5); c = mix(c, vec3(.12, .13, .14), smoothstep(.34, .24, w.x) * smoothstep(.34, .22, w.y) * .6);
	c *= gunes_isik.rgb * (max(dot(gunes_yon.xz, -normalize(R.xz + 1e-5)), 0.0) * .70 + .20) + vec3(.02) * (1.0 - gece); return vec4(c, smoothstep(t + .07, t - .05, el) * smoothstep(1.02, .90, pay));
}
const vec3 IC_ISIK = vec3(1.0, .90, .74);
