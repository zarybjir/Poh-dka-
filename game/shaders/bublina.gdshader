shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_back;
instance uniform vec4 odstin : source_color, instance_index(0) = vec4(.7, .9, 1., 1.);
instance uniform float plna : instance_index(5) = 0.;   // 1 = sytá jednobarevná bublina (ukazuje potřebnou barvu)
void vertex() { VERTEX += NORMAL * sin(TIME * 5. + VERTEX.y * 4. + VERTEX.x * 3.) * .02; }
void fragment() {
	float r = 1. - abs(dot(NORMAL, VIEW)); vec3 h = .6 + .4 * cos(6.28 * (r * 1.5 + UV.y + vec3(0., .33, .67)));
	float s = smoothstep(.93, .97, dot(NORMAL, normalize(vec3(-.4, .6, .75))));
	ALBEDO = mix(odstin.rgb, h, .4 * (1. - plna * .85)) + s; ALPHA = clamp(smoothstep(.5, 1., r) * .85 + .10 + plna * .20 + s * .8, 0., 1.);
}
