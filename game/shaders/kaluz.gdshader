shader_type spatial;
render_mode blend_mix, depth_draw_never, specular_disabled;
global uniform sampler2D g_sum : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 u = UV * 2. - 1.; float a = atan(u.y, u.x); float o = MODEL_MATRIX[3].x * 1.7 + MODEL_MATRIX[3].z;
	float r = .72 + .10 * sin(a * 3. + o) + .07 * sin(a * 7. + o * 2. + TIME) + .03 * sin(TIME * 2. + a * 2.); float d = length(u);
	vec3 c = mix(vec3(.16, .12, .32), vec3(.32, .25, .55), smoothstep(.55, .6, texture(g_sum, u * .4 + TIME * .03).g)); c = mix(c, vec3(.75, .70, .95), smoothstep(.12, .08, length((u - vec2(-.25, -.3)) * vec2(1., 1.8))));
	c = mix(c, vec3(.07, .05, .14), smoothstep(r - .09, r - .05, d));
	ALBEDO = pow(c, vec3(1.8)); ALPHA = smoothstep(r, r - .02, d);
}
