shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled;
// Voda přepadávající z vrcholu vodotrysku. UV.x = kolem dokola, UV.y = od středu ke kraji.
void fragment() {
	float a = UV.x * 6.2831853; float v = UV.y;
	float s = sin(a * 16. + sin(v * 5. - TIME * 5.) * .9) * .5 + .5; float p = smoothstep(.80, .92, sin(a * 8. + v * 9. - TIME * 11.) * .5 + .5);
	vec3 k = mix(vec3(.24, .62, .90), vec3(.55, .88, .98), smoothstep(.45, .6, s)); k = mix(k, vec3(1.), max(p * .85, (1. - smoothstep(.05, .34, v)) * .75)); k = mix(k, vec3(1.), smoothstep(.80, .95, v) * .7);
	ALBEDO = pow(k, vec3(1.6)); ALPHA = .93;
}
