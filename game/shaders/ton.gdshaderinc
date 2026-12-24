// Společný základ: tónové světlo, vybarvování světa, mlha v hloubce.
global uniform sampler2D g_malba : filter_linear, repeat_disable, hint_default_white;
global uniform vec4 g_malba_rect;   // x0, z0, 1/šířka, 1/hloubka
global uniform float g_malba_vse;   // 1 = vše vybarveno
global uniform sampler2D g_sum : filter_linear_mipmap, repeat_enable;
global uniform sampler2D g_srafa : filter_linear_mipmap, repeat_enable;
global uniform vec3 g_stin;
global uniform vec4 g_mlha;         // barva, výška hladiny mlhy
global uniform vec4 g_hrac;

float malba(vec3 wp) {
	vec2 uv = (wp.xz - g_malba_rect.xy) * g_malba_rect.zw;
	float p = max(texture(g_malba, uv).r, 1.3 - distance(wp.xz, g_hrac.xz) / max(g_hrac.w, .01));
	float n = texture(g_sum, wp.xz * .11 + wp.y * .07).g;
	return max(g_malba_vse, smoothstep(.40, .47, p + (n - .5) * .35));
}
float malba_okraj(vec3 wp) {
	vec2 uv = (wp.xz - g_malba_rect.xy) * g_malba_rect.zw;
	float p = max(texture(g_malba, uv).r, 1.3 - distance(wp.xz, g_hrac.xz) / max(g_hrac.w, .01)) + (texture(g_sum, wp.xz * .11 + wp.y * .07).g - .5) * .35;
	return (1. - g_malba_vse) * smoothstep(.40, .47, p) * (1. - smoothstep(.47, .64, p));
}
vec2 rovina(vec3 p, vec3 n) { vec3 a = abs(n); return a.y > .6 ? p.xz : (a.x > a.z ? p.zy : p.xy); }
vec3 nacrt(vec3 alb, vec3 wp, vec3 wn) {
	float l = pow(dot(alb, vec3(.3, .59, .11)), .45);
	vec3 s = texture(g_srafa, rovina(wp, wn) * .33).rgb;
	float h = max(s.r * smoothstep(.80, .55, l) * .30, s.g * smoothstep(.62, .35, l) * .34);
	vec3 pap = vec3(.90, .85, .75) * mix(.70, 1.06, smoothstep(.2, .95, l)) * (.94 + .10 * s.b);
	return pow(pap, vec3(1.9)) * (1. - h);
}
vec3 vybarvi(vec3 alb, vec3 wp, vec3 wn) {
	float m = malba(wp);
	if (m > .999 && g_malba_vse > .5) return alb;
	alb = mix(nacrt(alb, wp, wn), alb, m);
	return mix(alb, alb * 1.5 + .06, malba_okraj(wp) * .7);
}
vec3 trirovina(sampler2D t, vec3 p, vec3 n, float s) {
	vec3 w = pow(abs(n), vec3(6.)); w /= (w.x + w.y + w.z); p *= s; vec3 c = vec3(0.);
	if (w.y > .02) c += texture(t, p.xz).rgb * w.y;
	if (w.x > .02) c += texture(t, vec2(p.z, -p.y)).rgb * w.x;
	if (w.z > .02) c += texture(t, vec2(p.x, -p.y)).rgb * w.z;
	return c / max(.01, (w.y > .02 ? w.y : 0.) + (w.x > .02 ? w.x : 0.) + (w.z > .02 ? w.z : 0.));
}
float mlha(vec3 wp) { return smoothstep(g_mlha.w + 4.0, g_mlha.w, wp.y + (texture(g_sum, wp.xz * .03 + TIME * .006).r - .5) * 1.6); }
