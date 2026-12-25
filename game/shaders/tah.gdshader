shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
global uniform sampler2D g_sum : repeat_enable, filter_linear_mipmap;
uniform vec3 barva : source_color; uniform float k = 0.; uniform float duha = 0.;
vec3 hs(float h) { return clamp(abs(fract(h + vec3(0., .667, .333)) * 6. - 3.) - 1., 0., 1.); }
void fragment() {
	float x = 1. - UV.x; float h = smoothstep(0., .45, k) * 1.15; float tl = smoothstep(.30, 1., k) * 1.15; float n = texture(g_sum, vec2(UV.x * .5, UV.y * .9)).b; float n2 = texture(g_sum, vec2(UV.x * .15, UV.y * 1.7)).g;
	float a = step(x, h) * smoothstep(tl - .25, tl + .05, x + (n2 - .5) * .35); float e = smoothstep(0., .12 + n * .12, UV.y) * smoothstep(1., .86 - n * .14, UV.y);
	a *= smoothstep(.25, .45, e * (.55 + .8 * n2)); vec3 c = mix(barva, mix(hs(UV.y * .85), vec3(1.), .18), duha); ALBEDO = mix(c, vec3(1.), smoothstep(.6, .75, n2) * .35); EMISSION = c * .25; ALPHA = a * .95;
}
