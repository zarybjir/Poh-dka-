shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Šachta světla: měkký kužel, ve kterém plave prach.
global uniform sampler2D g_sum : filter_linear_mipmap, repeat_enable;
uniform vec3 barva : source_color = vec3(1., .95, .8); uniform float sila = .5;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	float o = pow(abs(dot(normalize(NORMAL), normalize(vec3(VIEW.x, 0., VIEW.z) + .0001))), 2.6); float a = atan(wp.x, wp.z); float p = .65 + .7 * texture(g_sum, vec2(UV.x * 3., UV.y * .25 + TIME * .004)).g;
	ALBEDO = barva * sila * o * p * smoothstep(1., .55, UV.y) * smoothstep(0., .06, UV.y);
}
