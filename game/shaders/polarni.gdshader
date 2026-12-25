shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Polární záře: tři zvlněné závěsy, dole ostrý jasný lem, nahoru se rozplývají ve svislých paprscích.
global uniform sampler2D g_sum : filter_linear_mipmap, repeat_enable;
uniform vec3 c0 : source_color = vec3(.1, 1., .55); uniform vec3 c1 : source_color = vec3(.62, .25, 1.); uniform float sila = 1.;
void fragment() {
	vec2 q = vec2(UV.x * 2. - 1., 1. - UV.y); vec3 c = vec3(0.);
	for (int i = 0; i < 3; i++) {
		float k = float(i), x = q.x * (2.1 + k * .5) + k * 1.7; float vl = sin(x * 1.7 + TIME * .13 + k) * .13 + sin(x * 3.9 - TIME * .19 + k * 2.) * .05 + .22 + .13 * k;
		float h = q.y - vl; float ohyb = cos(x * 1.7 + TIME * .13 + k); float pr = texture(g_sum, vec2(x * .16 + ohyb * .05, .1 + k * .3 + TIME * .004)).g * .6 + texture(g_sum, vec2(x * .55, .7 + TIME * .009)).r * .4;
		float del = .07 + .30 * smoothstep(.40, .66, pr); float z = smoothstep(-.018, .015, h) * exp(-max(h, 0.) / del); z *= .18 + 1.1 * smoothstep(.40, .62, pr); c += z * mix(c0, c1, clamp(h / del * .55, 0., 1.)) * (1. - .22 * k);
		c += c0 * exp(-abs(h) * 55.) * .5 * smoothstep(.4, .6, pr);
	}
	ALBEDO = c * sila * smoothstep(1., .72, abs(q.x)) * smoothstep(1., .8, q.y) * smoothstep(0., .06, q.y);
}
