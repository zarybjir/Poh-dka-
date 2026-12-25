shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;
instance uniform vec4 odstin : source_color, instance_index(0) = vec4(1.);
instance uniform vec4 zablesk : instance_index(1) = vec4(1., 1., 1., 0.);
instance uniform float sytost : instance_index(2) = 1.;
void fragment() {
	float r = 1. - abs(dot(NORMAL, VIEW)); vec3 c = COLOR.rgb * odstin.rgb;
	ALBEDO = mix(c, vec3(1.), smoothstep(.55, .95, r) * .6 + zablesk.a * .5); ALPHA = clamp(.22 + smoothstep(.35, .9, r) * .6, 0., 1.) * odstin.a;
	EMISSION = c * .25;
}
