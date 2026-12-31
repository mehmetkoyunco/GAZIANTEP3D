shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;
#include "ortak.gdshaderinc"
// Yagmur damlalari ve kar taneleri (hava.gd). Hepsi bakanin cevresindeki bir kutuda; kutudan cikan obur yandan girer, islemciye is dusmez.
uniform vec3 kutu = vec3(26.0, 15.0, 26.0);
uniform vec3 kay; // damlalarin biriken yolu (m), kutunun 16 katinda sarar
uniform vec3 hiz; // damlanin hizi
uniform vec3 goz_hiz; // bakanin hizi: hizli giderken yagmur yuze gelir
uniform bool kar = false;
uniform float kalin = .0011; // yari kalinlik (m)
uniform float gor = 1.0;
uniform float zemin_y = 0.0;
uniform vec3 renk = vec3(.7);
varying float al;
varying vec3 rk;
void vertex() {
	float i = float(INSTANCE_ID), s2 = h11(i * 3.31 + 7.7); vec3 s = vec3(h11(i + .17), h11(i * 1.37 + 71.3), h11(i * 2.11 + 191.7)), cam = CAMERA_POSITION_WORLD;
	float k = floor(12.0 + s2 * 8.99) / 16.0; vec3 p = s * kutu + kay * k;
	if (kar) p += vec3(sin(TIME * (.7 + s2) + i), 0.0, cos(TIME * (.9 + s2 * .6) + i * 1.7)) * (.10 + .16 * s2);
	p = mod(p - cam + kutu * .5, kutu) - kutu * .5;
	float uz = max(length(p), .01), px = uz * 2.0 / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1])), w0 = kalin * (kar ? .6 + .9 * h11(i * 5.7) : 1.0), w = max(w0, px * (kar ? .8 : .62));
	vec3 d = (hiz * vec3(1.0, k, 1.0) - goz_hiz) * (kar ? .004 : .024), yn = normalize(d + vec3(0.0, -1e-4, 0.0)), yan = normalize(cross(yn, p / uz) + 1e-5), q = cam + p + yn * VERTEX.y * (length(d) * .5 + (kar ? w : 0.0)) + yan * VERTEX.x * w;
	al = min(1.0, w0 / w * (kar ? 1.5 : 2.8)) * smoothstep(.45, 1.7, uz) * (1.0 - smoothstep(kutu.x * .36, kutu.x * .5, uz)) * gor;
	rk = renk * (kar ? 1.0 : .8 + .5 * s2) + sokak_isigi(q.xz, q.y - zemin_y) * (kar ? .9 : .7);
	VERTEX = (VIEW_MATRIX * vec4(q, 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 u = UV * 2.0 - 1.0; ALBEDO = rk; ALPHA = al * (kar ? smoothstep(1.0, .35, length(u)) * .92 : (1.0 - u.x * u.x) * (1.0 - u.y * u.y) * .42);
}
