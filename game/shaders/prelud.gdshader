shader_type spatial;
render_mode unshaded, blend_mix, cull_back, shadows_disabled, depth_draw_always, fog_disabled;
// Obraz stavby ve vodě: vlní se, k zenitu bledne, okna svítí.
global uniform sampler2D g_sum : filter_linear_mipmap, repeat_enable;
uniform float svit = 0.; uniform vec3 voda : source_color = vec3(.9, .5, .5); uniform float hladina = 0.; uniform float vyska = 12.;
varying vec3 wp;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; float h = max(0., hladina - w.y); float o = (sin(w.y * 2.3 + TIME * 1.3) * .6 + sin(w.y * 5.1 - TIME * 1.9) * .4) * (.05 + h * .014);
	wp = w; POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(w + vec3(.7071, 0., .7071) * o, 1.));
}
void fragment() {
	if (wp.y > hladina - .05) discard; float h = (hladina - wp.y) / vyska; float l = .62 + .38 * clamp(dot(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz), normalize(vec3(-.9, -.35, -.1))), 0., 1.);
	float pr = smoothstep(.55, .75, texture(g_sum, vec2((wp.x + wp.z) * .02, wp.y * .55 - TIME * .05)).g + .10);
	vec3 a = COLOR.rgb; vec3 st = mix(a * a * l * vec3(.80, .62, .95), voda, .06 + pr * .16 + h * .10); ALBEDO = mix(st, a * 1.9, svit); ALPHA = 1.;
}
