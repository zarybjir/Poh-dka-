shader_type sky;
// Malovaná obloha, kterou je vidět jen v odrazech. Mraky mají výšku, takže se v hladině posouvají s kamerou.
global uniform sampler2D g_sum : filter_linear_mipmap, repeat_enable;
uniform vec3 nahore : source_color = vec3(.2, .4, .8);
uniform vec3 dole : source_color = vec3(.9, .8, .7);
uniform vec3 mrak : source_color = vec3(1.);
uniform float druh = 0.;     // 0 den s mraky, 1 večer nad rybníkem, 2 jeskyně, 3 polární záře, 4 noc nad zámkem
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void sky() {
	vec3 d = EYEDIR; float y = max(d.y, .02); vec2 p = (POSITION.xz + d.xz / y * 46.) ; vec3 c = mix(dole, nahore, smoothstep(.45, .78, d.y + (texture(g_sum, p * .004).r - .5) * .25));
	float n = texture(g_sum, p * .011 + TIME * .0009).g * .62 + texture(g_sum, p * .033 - TIME * .0012).r * .28 + texture(g_sum, p * .09).b * .10;
	float n2 = texture(g_sum, (p + vec2(3.5, -5.)) * .011 + TIME * .0009).g * .62 + texture(g_sum, (p + vec2(3.5, -5.)) * .033 - TIME * .0012).r * .28 + texture(g_sum, p * .09).b * .10;
	if (druh < 1.5) { float m = smoothstep(.47, .53, n); vec3 mb = mix(mix(nahore, mrak, .45), mrak, smoothstep(-.03, .06, n - n2 + .015)); c = mix(c, mb, m * .85); c += mrak * .12 * smoothstep(.43, .48, n) * (1. - m); }
	else {
		vec2 g = p * .55; vec2 i = floor(g), f = fract(g) - .5; float r = h21(i); vec2 o = (vec2(h21(i + 3.1), h21(i + 7.7)) - .5) * .7; float s = smoothstep(.10 * r + .02, .0, length(f - o)) * step(.55, r) * (.6 + .4 * sin(TIME * 2. + r * 40.));
		c += s * vec3(1., .95, .8) * 1.6; float ms = smoothstep(.42, .62, n); 
		if (druh < 2.5) { c = mix(c, mrak, ms * .5); }
		else if (druh < 3.5) { for (int k = 0; k < 3; k++) { float kf = float(k); float x = p.x * .6 + p.y * .8 + kf * 23., z = p.x * .8 - p.y * .6; float v = sin(z * .06 + kf * 2. + TIME * .12) * 9. + sin(z * .15 - TIME * .2 + kf) * 3.; float e = fract((x + v) / 70.) * 70. - 35.; float zav = smoothstep(-1.5, 0., e) * exp(-max(e, 0.) * .16) * (.65 + .35 * sin(z * 1.3 + TIME * .7 + kf)); c += zav * mix(vec3(.10, 1., .55), vec3(.55, .25, 1.), clamp(e * .09, 0., 1.)) * 1.1; } }
		else { c = mix(c, mrak, ms * .55); }
	}
	COLOR = c;
}
