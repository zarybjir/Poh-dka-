shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;
#include "ton.gdshaderinc"
uniform sampler2D hloubka : hint_depth_texture, filter_nearest;
uniform vec3 melka : source_color = vec3(.42, .82, .82);
uniform vec3 hluboka : source_color = vec3(.13, .42, .62);
uniform vec3 pena : source_color = vec3(.95, 1., .98);
uniform vec2 proud = vec2(.02, .01);
uniform float kryti = .88;
uniform float klid = 1.;   // 1 = zrcadlová hladina
uniform float vlneni = 1.;  // jak moc se láme odraz
uniform float zhne = 0.;   // láva
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; VERTEX.y += sin(wp.x * .7 + TIME * 1.3) * .025 + cos(wp.z * .9 + TIME) * .025; }
void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., texture(hloubka, SCREEN_UV).r, 1.); vec3 gp = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.)).xyz;
	float d = max(0., wp.y - gp.y); vec2 u = wp.xz;
	vec2 w = texture(g_sum, u * .05 + TIME * proud).rg - .5; float n1 = texture(g_sum, u * .09 + w * .25 + TIME * proud).g, n2 = texture(g_sum, u * .11 - w * .2 - TIME * proud * .7).g;
	float c = abs(n1 - n2); float car = smoothstep(.045, .02, c) * smoothstep(.3, .7, texture(g_sum, u * .03 + TIME * .01).r);
	float vlna = sin(d * 9. - TIME * 1.6 + n1 * 5.); float p = smoothstep(.24 + n1 * .12, .10, d) + smoothstep(.55, .9, vlna) * smoothstep(1.0, .25, d) * .55;
	vec3 a = mix(melka, hluboka, smoothstep(.1, 1.9, d + (n2 - .5) * .7)); a = mix(a, a * 1.35 + .05, smoothstep(.5, .56, n1) * .35); a = mix(a, pena, clamp(car * .55 + p, 0., 1.));
	vec4 ik = inkoust(vec3(wp.x, 0., wp.z)); float m = ik.x; float l = dot(a, vec3(.33)); a = mix(vec3(.72, .67, .56) * (.72 + .5 * l), a, m);
	vec3 od = vec3(0.); float kr = 0.;
	if (zhne < .5 && g_zrc.y > .5 && abs(wp.y - g_zrc.x) < .30) {
		float r = distance(wp.xz, g_hrac.xz); vec2 kd = (wp.xz - g_hrac.xz) / max(r, .1); float kruhy = sin(r * 9. - TIME * 6.) * exp(-r * .55) * step(abs(g_hrac.y - wp.y), 1.6);
		vec2 vl = (textureLod(g_sum, u * .09 + TIME * .012, 2.).rg - .5) * .034 * vlneni + vec2(sin(u.x * 3.1 + u.y * 2.3 + TIME * 1.4), sin(u.y * 3.7 - u.x * 1.9 + TIME * 1.1)) * .0016 + vec2(kd.x + kd.y, kd.y - kd.x) * kruhy * .008; od = zrcadlo(SCREEN_UV, vl); kr = klid * mix(.62, .90, smoothstep(.1, 1.4, d)) * (1. - clamp(p, 0., 1.)) * m;
		od = mix(od, od * mix(melka, hluboka, .5) * 2.2, .22) + pena * smoothstep(.60, .74, texture(g_sum, u * .4 + vl * 9. + TIME * .02).g * texture(g_sum, u * .17 - TIME * .01).r * 2.) * .30 * dot(od, vec3(.4)); a *= 1. - kr;
	}
	ALBEDO = a; if (zhne > 0.) { vec2 lu = u * .42 + (texture(g_sum, u * .05).rg - .5) * 1.4 + TIME * vec2(.018, .010); vec2 li = floor(lu), lf = fract(lu); float d1 = 9., d2 = 9., id = 0.;
	for (int j = -1; j < 2; j++) for (int i = -1; i < 2; i++) { vec2 g = vec2(float(i), float(j)); vec2 h = fract(sin(vec2(dot(li + g, vec2(127.1, 311.7)), dot(li + g, vec2(269.5, 183.3)))) * 43758.5453); float e = length(g + .5 + .36 * sin(TIME * .25 + 6.28 * h) - lf); if (e < d1) { d2 = d1; d1 = e; id = h.x; } else d2 = min(d2, e); }
	float sp = d2 - d1 + (texture(g_sum, u * .31).g - .5) * .20; float zar = smoothstep(.34, .02, sp), kra = smoothstep(.10, .30, sp); float puls = .75 + .25 * sin(TIME * 1.3 + id * 20. + u.x * .3);
	a = mix(vec3(1., .34, .03), vec3(1., .86, .35), smoothstep(.16, -.02, sp)); a = mix(a, mix(vec3(.10, .025, .06), vec3(.55, .07, .03), zar * .8 + .25 * id * puls), kra); a *= .8 + .5 * puls * zar; a += vec3(1., .5, .1) * smoothstep(.35, .0, d) * .5; a = mix(vec3(.72, .67, .56) * (.5 + .6 * dot(a, vec3(.33))), a, m); ALBEDO = a * .5; } EMISSION = a * mix(.12, .75, zhne); ALPHA = mix(kryti, 1., clamp(p + car, 0., 1.)); ALPHA = max(ALPHA, kr); EMISSION += od * kr; vec3 al = ALBEDO, em = EMISSION; stranka(vec3(wp.x, 0., wp.z), al, em, ik); ALBEDO = al; EMISSION = em; ALPHA = mix(1., ALPHA, m); ROUGHNESS = 1.;
}
#include "ton_svetlo.gdshaderinc"
