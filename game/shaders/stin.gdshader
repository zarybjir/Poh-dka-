// Stín hledající ruky na zemi. k = jak moc si už hráče všimla.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
uniform float k = 0.; uniform float sila = 1.;
void fragment() {
	vec2 u = UV * 2. - 1.; float a = atan(u.y, u.x), d = length(u); float w = .88 + .025 * sin(a * 5. + TIME * 2.) + .02 * sin(a * 9. - TIME * 3.);
	float f = smoothstep(w, w - .10, d); float o = smoothstep(w - .02, w - .06, d) * smoothstep(w - .15, w - .10, d);
	float vl = smoothstep(.06, .0, abs(d - fract(1. - TIME * .8) * w)) * k; vec3 c = mix(vec3(.10, .06, .22), vec3(.75, .10, .16), k * .7);
	ALBEDO = mix(c, vec3(1., .80, .35), max(o * (.25 + k * .75), vl)); ALPHA = clamp(f * (.52 + k * .15) + o * .3, 0., .9) * sila;
}
