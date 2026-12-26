shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, unshaded, shadows_disabled;
uniform float k = 0.; uniform float mizi = 0.; uniform float tajna = 0.;
varying vec3 wp; varying vec3 lp; varying vec3 ln;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n2(vec2 p) { vec2 i = floor(p), f = p - i; f = f * f * (3. - 2. * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
vec3 duha(float h) { return pow(.56 + .44 * cos(6.2832 * (h + vec3(0., .33, .67))), vec3(1.7)); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 d = duha(wp.x * .055 - wp.z * .04); vec2 e = abs(lp.xz); float okr = max(e.x, e.y);
	if (ln.y > .5) {
		// tahy štětcem: šikmé škrábance, které černou voskovku postupně odkryjí
		vec2 q = vec2(wp.x * .5 + wp.z * .86, wp.x * .86 - wp.z * .5); float s = n2(vec2(q.x * 5.5, q.y * .8)) * .7 + n2(q * 9.) * .3; float od = k * 1.25 - mizi * .55; float m = smoothstep(s - .06, s + .06, od) * step(.02, k);
		float carky = smoothstep(.045, .02, abs(okr - .93)) * step(.45, fract((e.x > e.y ? lp.z : lp.x) * 2.2 + TIME * .15)); vec3 cer = vec3(.012, .009, .03);
		vec3 c = mix(cer, d * (1.05 - .25 * mizi * step(.5, fract(TIME * 5.))), m); float a = max(m, k * .9); float ob = carky * (1. - m) * (1. - tajna);
		ALBEDO = mix(c, vec3(.75, .72, .95), ob * .8); ALPHA = max(a, ob * .75);
	} else { ALBEDO = mix(d * .35, vec3(.01), .4); ALPHA = k; }
	if (ALPHA < .02) discard;
}
