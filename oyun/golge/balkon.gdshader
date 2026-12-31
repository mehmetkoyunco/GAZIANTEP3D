shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "ortak.gdshaderinc"
// COLOR.r: 0 doseme, .5 parapetin ic yuzu, .8 tirabzan borusu, 1 dis yuz; g yan yuz; b 10 cm iceri. INSTANCE_CUSTOM: rgb renk, a tur
// tur: < .26 demir korkuluk, < .62 sivali parapet + boru, < .76 cam, < .92 camla kapatilmis, otesi yalniz doseme (sundurma)
uniform vec2 menzil = vec2(-1.0, 1e9);
uniform sampler2D siva : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
varying flat vec4 oz; varying flat float tohum; varying flat vec3 olc; varying vec3 wp; varying flat float ny; // yuzun yukari bakisi
void vertex() {
	oz = INSTANCE_CUSTOM; ny = NORMAL.y; tohum = h31(floor(MODEL_MATRIX[3].xyz * 3.0)); olc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	float uz = distance(MODEL_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz); bool yok = (uz < menzil.x && !IN_SHADOW_PASS) || uz >= menzil.y, parapet = oz.a >= .26 && oz.a < .62, kapali = oz.a >= .76 && oz.a < .92;
	if (COLOR.r < .1) { VERTEX.y /= olc.y; if (oz.a >= .92) VERTEX.y *= .8; }
	else {
		if (oz.a >= .92) yok = true;
		if (COLOR.r > .4 && COLOR.r < .6) { if (!parapet) yok = true; VERTEX.y *= .80; if (COLOR.b > .5) { VERTEX.x -= sign(VERTEX.x) * .10 / olc.x; if (VERTEX.z > .5) VERTEX.z -= .10 / olc.z; } }
		if (COLOR.r > .75 && COLOR.r < .85) { if (kapali) yok = true; float kl = oz.a < .26 ? .024 : .020; VERTEX += NORMAL * kl / olc; if (parapet) VERTEX.z -= .05 / olc.z * step(.5, VERTEX.z); }
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; if (yok) VERTEX = vec3(0.0);
}
bool seyrek(vec2 f, float k) { return fract(dot(floor(f), vec2(.5, .25))) > k; }
void fragment() {
	vec3 d = pow(oz.rgb, vec3(2.2)); float r = .88, m = 0.0, sp = .3; vec4 g = texture(gurultu, vec2(wp.x + wp.z, wp.y * .4) / 5.3); vec3 em = vec3(0.0);
	float yan = COLOR.g > .5 ? olc.z : olc.x, x = UV.x * yan, y = UV.y * olc.y, px = max(fwidth(x), .002), ky = min(x, yan - x); // korkuluk boyunca metre
	bool dis = COLOR.r > .9;
	if (COLOR.r < .1) { // doseme: on yuzunde akinti, altinda tavan boyasi
		d = mix(d, vec3(.70, .685, .65), .5) * texture(siva, vec2(wp.x + wp.z, wp.y) / 2.4).rgb * 1.2; if (ny < -.5) d *= .80 + .2 * g.r; else d *= 1.0 - .30 * smoothstep(.45, .75, g.g);
	} else if (COLOR.r > .75 && COLOR.r < .85) { d = oz.a < .10 ? vec3(.03) : vec3(.60, .60, .58); if (oz.a >= .18 && oz.a < .26) d = vec3(.05, .06, .075); r = .36; m = .35; sp = .5; }
	else if (oz.a < .26) { // demir korkuluk
		float s = abs(fract(x / .115) - .5) * .115, k = smoothstep(.02, .06, px); bool cub = s > .0575 - .0085 || y > .955 || (y > .09 && y < .13) || (y > .80 && y < .83) || ky < .02;
		if (oz.a >= .18) { vec2 q = vec2(fract(x / .46) - .5, 0.0) * .46; float h = length(vec2(q.x, y - .46)); cub = cub || abs(h - .15) < .011 || abs(h - .07) < .010; } // ferforje halka
		if (!cub && (k < .5 || seyrek(FRAGCOORD.xy, .3))) discard;
		d = oz.a < .10 ? vec3(.032) : (oz.a < .18 ? vec3(.60, .60, .585) : vec3(.05, .06, .075)); r = .42; m = .4;
	} else if (oz.a < .62) { // sivali parapet, ustunde boru tirabzan
		float h = .80; if (dis && y > h) { bool cub = abs(y - .90) < .012 || (abs(fract(x / 1.1 + .5) - .5) * 1.1 < .014); if (!cub && (px < .03 || seyrek(FRAGCOORD.xy, .2))) discard; d = vec3(.60, .60, .58); r = .4; m = .4; }
		else { d *= texture(siva, vec2(x, -y) / 2.4 + oz.a * 7.0).rgb * 1.22; float ak = smoothstep(.48, .78, texture(gurultu, vec2((wp.x + wp.z) * .33, wp.y * .03)).g); d *= 1.0 - .30 * ak * smoothstep(.0, .8, y); d *= 1.0 - .25 * clamp((.05 - abs(y - h + .03)) / px, 0.0, 1.0); if (oz.a > .50 && dis) d *= 1.0 - .22 * (1.0 - smoothstep(.0, .02 + px, abs(abs(y - .40) - .26) - .008)); if (!dis) d *= .80; }
	} else if (oz.a < .76) { // cam korkuluk
		bool cer = y > .95 || abs(fract(x / 1.2 + .5) - .5) * 1.2 < .02 || ky < .02; if (cer) { d = vec3(.58); m = .7; r = .32; } else { d = oz.a < .70 ? vec3(.10, .15, .17) : vec3(.16, .10, .06); r = .06; sp = .7; if (seyrek(FRAGCOORD.xy, .55)) discard; }
	} else { // PVC ile kapatilmis balkon
		float n = max(1.0, round(yan / .78)), sw = yan / n, si = floor(x / sw), sx = abs(x - (si + .5) * sw), e = min(sw * .5 - sx, min(y - .98, 2.72 - y)); vec3 pv = oz.a < .87 ? vec3(.73, .73, .71) : vec3(.13, .065, .03);
		if (y < .95) { d = oz.a < .82 ? d * texture(siva, vec2(x, -y) / 2.4).rgb * 1.2 : pv * (.92 - .25 * smoothstep(.02, .0, abs(fract(x / .2) - .5) * .2 - .085)); r = .6; } else if (e < .055) { d = pv * (1.0 - .4 * smoothstep(.012, .0, abs(e - .028)) * smoothstep(.03, .008, px)); r = .35; sp = .5; }
		else { float h = h31(vec3(si, tohum * 97.0, 3.0)), pr = step(tohum < .4 ? .25 : .62, h) * (h < .85 ? 1.0 : step(1.55 + tohum * .8, y)); d = mix(vec3(.03, .034, .038), vec3(.66, .64, .59) * (.40 + .06 * sin(x * 52.0) * smoothstep(.04, .01, px)), pr * .85); r = .05; sp = .8; em = vec3(1.0, .72, .40) * step(1.0 - gece * .4, h) * gece * .6; }
	}
	float pay = gokyuzu_payi(wp.xz, 8.0);
	hava_yuz(vec3(0.0, COLOR.r < .1 ? ny * .75 : (COLOR.r < .85 && COLOR.r > .75 ? ny : 0.0), 0.0), .5, g.r, d, r, m); // dosemenin ustu yarim ortulu
	ALBEDO = d; ROUGHNESS = r; METALLIC = m; SPECULAR = sp; AO = mix(.3, 1.0, pay) * (COLOR.r < .1 && ny < -.5 ? .55 : 1.0); EMISSION = em + d * (sekme(pay) * 1.15 + sokak_isigi(wp.xz, 5.0) * .5);
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
