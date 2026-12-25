shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform int druh = 0;
void vertex() {
	mat4 mw = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	mw = mw * mat4(vec4(cos(INSTANCE_CUSTOM.x), -sin(INSTANCE_CUSTOM.x), 0., 0.), vec4(sin(INSTANCE_CUSTOM.x), cos(INSTANCE_CUSTOM.x), 0., 0.), vec4(0., 0., 1., 0.), vec4(0., 0., 0., 1.));
	mw = mw * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0., 0., 0.), vec4(0., length(MODEL_MATRIX[1].xyz), 0., 0.), vec4(0., 0., 1., 0.), vec4(0., 0., 0., 1.));
	MODELVIEW_MATRIX = VIEW_MATRIX * mw;
}
void fragment() {
	vec2 u = UV * 2. - 1.; float d = length(u); float r = .8;
	if (druh == 1) { float a = atan(u.x, -u.y); r = .52 + .30 * cos(a * 5.); }
	if (druh == 2) r = .75 + .12 * sin(atan(u.y, u.x) * 5. + 1.);
	if (druh == 5) { d = min(length(u + vec2(.32, -.16)) * 1.75, min(length(u - vec2(.34, .20)) * 1.65, min(length(u + vec2(-.06, .26)) * 1.55, length(u + vec2(.0, -.30)) * 1.8))); r = .86; }
	if (druh == 4) { d = length(vec2(u.x * 1.9, u.y)) + abs(u.x) * .2; }
	float in_ = smoothstep(r, r - .06, d); float line = smoothstep(r - .26, r - .20, d);
	vec3 c = COLOR.rgb; c = mix(c, vec3(1.), smoothstep(.28, .2, length(u + vec2(.25, .3))) * (druh == 0 ? .8 : .0));
	ALBEDO = druh == 2 || druh == 3 ? c : mix(c, c * .35, line); ALPHA = in_ * COLOR.a * (druh == 2 ? .55 : 1.);
	if (druh == 5) { ALBEDO = mix(COLOR.rgb * vec3(.80, .80, .92), COLOR.rgb, smoothstep(.35, -.35, u.y)); ALPHA = smoothstep(r, r - .22, d) * COLOR.a; }
}
