// Odlesk: malované okolí, které vidí lesklé věci (oči, inkoust, kov, krystaly, voda bez zrcadla).
global uniform vec4 g_nebe;     // barva oblohy nahoře, noc 0..1
global uniform vec4 g_obzor;    // barva u obzoru, síla odlesků
global uniform vec4 g_zem;      // barva země
global uniform vec4 g_slsmer;   // směr ke slunci (svět), síla
vec3 okoli(vec3 r, float ostre) {
	float y = r.y; float m = mix(.35, .02, ostre);
	vec3 a = mix(g_obzor.rgb, g_nebe.rgb, smoothstep(0., .75, y)); a = mix(g_zem.rgb * mix(1., .35, smoothstep(0., -.9, y)), a, smoothstep(-m, m, y));
	float mr = texture(g_sum, r.xz / (abs(y) + .35) * .16 + vec2(TIME * .003, 0.)).g; a += (g_obzor.rgb * .9 + .12) * smoothstep(.50, .50 + mix(.3, .06, ostre), mr) * smoothstep(.05, .4, y) * .8;
	float s = max(dot(r, g_slsmer.xyz), 0.); a += vec3(1., .93, .78) * (smoothstep(.985, .992, s) * 2.6 * ostre + pow(s, 24.) * .55) * g_slsmer.w;
	return a * g_obzor.a;
}
// Vystouplý povrch z výšky h (v metrech), bez textury normál.
vec3 hrbol(vec3 p, vec3 n, float h) {
	vec3 dx = dFdx(p), dy = dFdy(p); vec3 r1 = cross(dy, n), r2 = cross(n, dx); float d = dot(dx, r1);
	return normalize(abs(d) * n - sign(d) * (dFdx(h) * r1 + dFdy(h) * r2));
}
