// Vlna: plst s chlupem ve vrstvách, pletenina s očky, stočená příze.
vec3 h33(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
// Chlup: 0..1, jak vysoko v tomto bodě vlákno sahá.
float chlup(vec3 p, float s) {
	p *= s; vec3 c = floor(p), f = p - c - .5; vec3 h = h33(c); float d = length(f - (h - .5) * .45);
	return (.35 + .65 * h.x) * smoothstep(.62, .12, d);
}
// Očko pleteniny: x výška vlákna 0..1, y stín mezi očky. u = [sloupce, řady]
vec2 ocko(vec2 u) {
	float x = fract(u.x) - .5, s = abs(x) * 2.; float v = u.y - s * .62; float r = fract(v) - .5;
	float a = 1. - smoothstep(.0, .52, abs(r) * 1.02), b = 1. - pow(abs(s - .52) / .52, 2.4); float h = sqrt(clamp(a * b, 0., 1.));
	h *= .92 + .08 * sin((v * 3. + s * 2.) * 6.283); return vec2(h, smoothstep(0., .45, h));
}
// Příze: tři prameny stočené kolem sebe. u = [obvod 0..1, délka v metrech], k = otáček na metr
vec2 prize(vec2 u, float k) { float a = fract((u.x + u.y * k) * 3.) - .5; float h = sqrt(max(0., 1. - 4. * a * a)); return vec2(h, smoothstep(0., .55, h)); }
