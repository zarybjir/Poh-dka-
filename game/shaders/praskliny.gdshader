shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float k = 0.; uniform float sem = 0.;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void fragment() {
	vec2 p = UV * 2. - 1.; float r = length(p); if (r > .96 || k < .1) discard;
	float a = atan(p.y, p.x), m = 0., w = .012 + .02 * k;
	for (int i = 0; i < 7; i++) { float f = float(i), u = (f + h21(vec2(f, sem)) * .7) * .8976; float z = u + (h21(vec2(floor(r * 7.), f + sem)) - .5) * .5; float d = abs(sin(a - z)) * r; float del = clamp(k * 1.5 - h21(vec2(f, 3.)) * .4, 0., 1.); m = max(m, smoothstep(w, w * .3, d) * step(r, del) * step(0., cos(a - z))); }
	float pr = abs(r - .45 - .06 * sin(a * 9. + sem)); m = max(m, smoothstep(w, w * .3, pr) * step(.62, k) * step(.0, sin(a * 3. + sem)));
	ALBEDO = vec3(.03, .05, .22); ALPHA = m * .95;
}
