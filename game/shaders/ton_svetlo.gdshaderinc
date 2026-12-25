// Tónové světlo: tři tóny, teplý přechod do stínu, světlo prosvítající korunami, mraky nebo okny.
global uniform vec4 g_slunce;   // posun stínu na metr výšky (x, z), síla vzoru, druh vzoru: 0 koruny, 1 mraky, 2 jeskyně, 3 okna
#ifndef DOSVIT
#define DOSVIT 0.
#endif
#ifndef NN
#define NN NORMAL
#endif
#ifndef TEPLO
#define TEPLO 0.
#endif
float prosvit(vec3 p) {
	vec2 q = p.xz - g_slunce.xy * p.y; float v = 1.;
	if (g_slunce.w < .5) {
		float a = texture(g_sum, q * .018 + TIME * .0012).g, b = texture(g_sum, q * .085 + vec2(sin(TIME * .5), cos(TIME * .4)) * .006).r, c = texture(g_sum, q * .19 - vec2(cos(TIME * .7), sin(TIME * .6)) * .008).b;
		float kor = smoothstep(.44, .60, a); v = mix(1., smoothstep(.50, .60, b * .65 + c * .35 + .06), kor);
	} else if (g_slunce.w < 1.5) v = smoothstep(.36, .56, texture(g_sum, q * .014 + vec2(TIME * .004, TIME * .002)).g);
	else if (g_slunce.w < 2.5) v = smoothstep(.42, .60, texture(g_sum, q * .03).g) * (.8 + .2 * texture(g_sum, q * .1 + TIME * .01).r);
	else {
		vec2 u = vec2(q.x * .94 + q.y * .34, q.y * .94 - q.x * .34); vec2 b = vec2(9., 13.); u.x += 4.5 * step(.5, fract(u.y / b.y * .5)); vec2 f = (fract(u / b) - .5) * b;
		float r = 2.5; float okno = smoothstep(.10, -.10, abs(f.x) - r) * smoothstep(.10, -.10, abs(f.y) - 3.6); okno *= mix(1., smoothstep(.10, -.10, length(vec2(f.x, f.y + 1.6)) - r), step(f.y, -1.6));
		okno *= smoothstep(.08, .20, abs(f.x)) * smoothstep(.08, .20, abs(abs(f.y) - 1.2)); v = okno;
	}
	return mix(1., v, g_slunce.z);
}
// Barevná vitráž: každá tabulka okna propouští jinou barvu.
vec3 vitraz(vec3 p) {
	if (g_slunce.w < 2.5 || g_slunce.w > 3.5) return vec3(1.);
	vec2 q = p.xz - g_slunce.xy * p.y; vec2 u = vec2(q.x * .94 + q.y * .34, q.y * .94 - q.x * .34); vec2 b = vec2(9., 13.); u.x += 4.5 * step(.5, fract(u.y / b.y * .5)); vec2 c = floor(u / b), f = (fract(u / b) - .5) * b;
	float d = length(f + vec2(0., 1.6)), a = atan(f.x, f.y + 1.6); float k = d < 1.0 ? 9. : floor((a + 3.1416) * 1.2732) + floor(d * .9) * 3.; k = fract(sin(k * 12.9 + c.x * 3.7 + c.y * 7.3) * 437.5);
	vec3 h = .55 + .45 * cos(6.283 * (k + vec3(0., .33, .67))); return mix(vec3(1.), h * h * 2.1, .72 * step(length(vec2(max(abs(f.x) - 2.5, 0.), max(abs(f.y) - 4.2, 0.))), .1));
}
void light() {
	float n = dot(NN, LIGHT); vec3 lc = LIGHT_COLOR; if (LIGHT_IS_DIRECTIONAL) lc *= vitraz(wp);
	if (LIGHT_IS_DIRECTIONAL) {
		float a = smoothstep(.25, .70, ATTENUATION) * prosvit(wp); float s = smoothstep(-.04, .16, n) * a;
		float k = s * (.60 + .40 * smoothstep(.38, .72, n)); float pr = s * (1. - s) * 4.;
		vec3 c = lc * (k + pr * vec3(.16, .02, -.04)); if (TEPLO > 0.) c += lc * vec3(.34, .10, .05) * TEPLO * smoothstep(-.65, .1, n) * (1. - s) * mix(.4, 1., a);
		c = mix(c, max(c, lc * vec3(.40, .37, .40) * (.62 + .38 * smoothstep(-.7, .5, n))), DOSVIT);
		float rim = smoothstep(.52, .80, 1. - max(dot(NN, VIEW), 0.)) * smoothstep(-.25, .35, n) * mix(.35, 1., a); c += lc * rim * mix(.10, .85, DOSVIT);
		DIFFUSE_LIGHT += c / PI;
	} else {
		float a = ATTENUATION; a = mix(a, smoothstep(.03, .16, a) * .16 + smoothstep(.22, .36, a) * .28 + smoothstep(.5, .7, a) * .5, .6);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * a * (.25 + .75 * smoothstep(-.2, .5, n));
	}
}
