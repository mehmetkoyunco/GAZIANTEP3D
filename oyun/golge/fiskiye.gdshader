shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_disabled, diffuse_lambert_wrap, ambient_light_disabled;
// Fiskiye: ortada yukari cikan kopuklu sutun, tepede dagilip cevresine dusen damlalar. UV.x -1..1, UV.y 0 dip 1 tepe. INSTANCE_CUSTOM.x tohum
global uniform float trafik_saat;
global uniform float gece;
global uniform vec3 gunes_isik;
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
varying flat float th;

void vertex() { th = INSTANCE_CUSTOM.x; }

void fragment() {
	float y = UV.y, x = UV.x, t = trafik_saat, a = abs(x), k = .055 + .16 * y * y + .10 * smoothstep(.62, .96, y);
	float n1 = texture(gurultu, vec2(x * .9 + th, y * .55 - t * .85 + th * 3.0)).r, n2 = texture(gurultu, vec2(x * 2.3 + th * 5.0, y * 1.9 - t * 1.5)).g;
	float ust = 1.0 - smoothstep(.86 + .12 * n1, .93 + .12 * n2, y), govde = smoothstep(k * (1.25 + .5 * n1), k * .35, a) * ust * (.62 + .55 * n2);
	float e = sqrt(max(1.0 - y, 0.0)) * .86 + .06, d1 = texture(gurultu, vec2(x * 3.1 + th, y * .42 + t * .62)).r, d2 = texture(gurultu, vec2(x * 5.7 - th, y * .9 + t * .95)).b; // dusen damla perdesi
	float perde = smoothstep(e, e * .55, a) * smoothstep(.0, .30, a + .12) * (.55 * smoothstep(.50, .78, d1) + .60 * smoothstep(.56, .80, d2)) * smoothstep(.99, .80, y);
	float al = clamp(govde + perde * .75, 0.0, .94) * smoothstep(-.01, .03, y);
	ALBEDO = mix(vec3(.62, .74, .80), vec3(.93, .96, .97), clamp(govde * 1.3 + d2 * .3, 0.0, 1.0));
	EMISSION = ALBEDO * (gunes_isik * .10 + vec3(.05, .065, .08) * (1.0 - gece)) + vec3(.16, .30, .42) * gece * (1.0 - .5 * y);
	ALPHA = al; ROUGHNESS = .3;
}
