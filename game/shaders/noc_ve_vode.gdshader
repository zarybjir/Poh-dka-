shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Noc, kterou vidí jen hladina: tmavá obloha, hvězdy a velký měsíc za hradem. Okraje se ztrácejí do skutečné oblohy.
global uniform sampler2D g_sum : filter_linear_mipmap, repeat_enable;
uniform float sila = 1.;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void fragment() {
	vec2 q = (UV - vec2(.5, 1.)) * vec2(2., -1.); float n = texture(g_sum, UV * vec2(1.1, .8)).g;
	vec3 c = mix(vec3(.32, .10, .34), vec3(.025, .03, .16), smoothstep(.0, .75, q.y + (n - .5) * .25)); vec2 m = (UV - vec2(.665, .45)) * vec2(1.63, 1.) / .20; float r = length(m);
	c += vec3(.95, .50, .30) * exp(-max(r - 1., 0.) * 2.1) * .55; c = mix(c, vec3(1.25, .82, .40) * (.80 + .32 * texture(g_sum, m * .21).r), smoothstep(1.02, .97, r));
	vec2 g = UV * vec2(34., 24.), i = floor(g), f = fract(g) - .5; float s = h21(i); c += vec3(1.1, 1., .8) * smoothstep(.17, .05, length(f - (vec2(s, h21(i + 4.)) - .5) * .6)) * step(.72, s) * step(1.1, r) * (.6 + .4 * sin(TIME * 2. + s * 50.));
	ALBEDO = c; ALPHA = sila * smoothstep(1., .72, abs(q.x) + (n - .5) * .3) * smoothstep(1.02, .82, q.y + (n - .5) * .2);
}
