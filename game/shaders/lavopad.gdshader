shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Lávopád: husté prameny tečou dolů, okraje tuhnou do tmavé kůry. UV.y = 0 nahoře.
global uniform sampler2D g_sum : filter_linear_mipmap, repeat_enable;
uniform float sirka = 4.; uniform float vyska = 12.; uniform vec3 mlhy : source_color = vec3(.5, .2, .4); uniform float dal = 0.;
void fragment() {
	vec2 p = vec2(UV.x * sirka, UV.y * vyska); float w = texture(g_sum, vec2(p.x * .03, p.y * .008 - TIME * .02)).g - .5; float a = texture(g_sum, vec2((p.x + w * 1.6) * .060, p.y * .009 - TIME * .035)).r, b = texture(g_sum, vec2(p.x * .13 + w * .3, p.y * .014 - TIME * .06)).b;
	float h = a * .62 + b * .38; vec3 c = mix(vec3(.62, .05, .03), vec3(1., .36, .04), smoothstep(.34, .52, h)); c = mix(c, vec3(1., .90, .46), smoothstep(.54, .68, h)); c += vec3(1., .55, .15) * smoothstep(.80, 1., UV.y) * .5;
	float o = min(UV.x, 1. - UV.x) * sirka + (texture(g_sum, vec2(floor(UV.x * 2.) * .37, p.y * .022 - TIME * .006)).g - .5) * 1.3; c = mix(vec3(.12, .02, .07), c, smoothstep(.10, .40, o)); ALPHA_SCISSOR_THRESHOLD = .5; ALPHA = step(-.05, o); ALBEDO = mix(c, mlhy, dal) * 1.05;
}
