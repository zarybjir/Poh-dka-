shader_type spatial;
render_mode unshaded, blend_mix, cull_back;
varying vec3 q;
void vertex() { q = VERTEX; float a = atan(VERTEX.x, VERTEX.z); VERTEX.xz *= 1. + .05 * sin(a * 6. + TIME * 6. - VERTEX.y * 8.); }
void fragment() {
	float a = atan(q.x, q.z); float s = sin(a * 9. + sin(q.y * 5. - TIME * 9.) * .8) * .5 + .5; float b = smoothstep(.55, .62, s); float c = smoothstep(.86, .92, sin(a * 5. + q.y * 7. - TIME * 14.) * .5 + .5);
	float r = 1. - abs(dot(NORMAL, VIEW)); vec3 k = mix(vec3(.20, .58, .86), vec3(.45, .82, .96), b); k = mix(k, vec3(1.), c * .8); k = mix(k, vec3(.10, .25, .45), smoothstep(.8, .95, r));
	ALBEDO = pow(k, vec3(1.6)); ALPHA = .9;
}
