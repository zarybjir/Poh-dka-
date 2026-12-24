shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;
#include "ton.gdshaderinc"
uniform sampler2D hloubka : hint_depth_texture, filter_nearest;
uniform vec3 melka : source_color = vec3(.42, .82, .82);
uniform vec3 hluboka : source_color = vec3(.13, .42, .62);
uniform vec3 pena : source_color = vec3(.95, 1., .98);
uniform vec2 proud = vec2(.02, .01);
uniform float kryti = .88;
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
	float m = malba(vec3(wp.x, 0., wp.z)); float l = dot(a, vec3(.33)); a = mix(vec3(.72, .67, .56) * (.72 + .5 * l), a, m);
	ALBEDO = a; if (zhne > 0.) { float q = texture(g_sum, u * .07 + w * .3 + TIME * proud * .5).r; a = mix(vec3(1., .16, .02), vec3(1., .78, .16), smoothstep(.44, .80, q)); a = mix(a, vec3(1., .93, .5), smoothstep(.05, .015, c)); a = mix(vec3(.72, .67, .56) * (.5 + .6 * dot(a, vec3(.33))), a, m); ALBEDO = a * .5; } EMISSION = a * mix(.12, .75, zhne); ALPHA = mix(kryti, 1., clamp(p + car, 0., 1.)); ROUGHNESS = 1.;
}
#include "ton_svetlo.gdshaderinc"
