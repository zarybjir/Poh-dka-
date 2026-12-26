// Podzimní barvy korun: pro každý druh barva listí a podíl stromů, které se zbarví (modříny mezi smrky, buky, břízy).
uniform float podzim = 0.0;
uniform vec4 podzim_c[6];
vec4 jesen(int sp, float r, float t) {
	vec4 c = podzim_c[sp];
	if (podzim <= 0.0 || r >= c.a * podzim) return vec4(0.0);
	return vec4(c.rgb * mix(vec3(1.06, 0.84, 0.75), vec3(0.95, 1.16, 1.05), t), 1.0);
}
// kůra a větve zůstávají, barví se jen zeleň
vec3 obarvi(vec3 a, vec4 j) {
	float l = dot(a, vec3(0.3, 0.6, 0.1)), m = smoothstep(-0.06, 0.12, (a.g - a.r) / max(a.g, 0.004));
	return mix(a, l * j.rgb, m * j.a);
}
