shader_type spatial;
render_mode cull_back, unshaded;
// Začerněná skála: pod černou voskovkou je duha. k = kolik je seškrábnuto.
uniform float k = 0.; uniform float faze = 0.;
varying vec3 lp; varying vec3 wn;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n2(vec2 p) { vec2 i = floor(p), f = p - i; f = f * f * (3. - 2. * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void vertex() { lp = (MODEL_MATRIX * vec4(VERTEX, 0.)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.)).xyz); }
void fragment() {
	vec2 u = vec2(lp.x + lp.z, lp.y); vec3 d = pow(.56 + .44 * cos(6.2832 * (u.y * .30 + u.x * .12 + faze + TIME * .04 + vec3(0., .33, .67))), vec3(1.5)); vec2 q = vec2(u.x * .6 + u.y * .8, u.x * .8 - u.y * .6);
	float s = n2(vec2(q.x * 5.5, q.y * .9)) * .7 + n2(q * 9.) * .3; float m = smoothstep(s - .06, s + .06, k * 1.2) * step(.02, k); float sv = .62 + .38 * dot(wn, normalize(vec3(-.5, .75, .45)));
	float hr = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.5); float ry = smoothstep(.80, .95, n2(vec2(q.x * 7., q.y * 1.2) + 9.));      // pár tenkých rýh prozradí, co je pod černou
	vec3 cer = vec3(.016, .012, .04) * (1. + sv) + vec3(.55, .5, .9) * hr * (.35 + .15 * sin(TIME * 3.)) + d * ry * .7; ALBEDO = mix(cer, d * (.55 + .65 * sv) + hr * .25, m);
}
