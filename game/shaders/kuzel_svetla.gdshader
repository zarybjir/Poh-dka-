shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Falešný kužel světla ve vzduchu: nahoře silný, k zemi se ztrácí, okraje měkké. UV.y 0 = zdroj.
global uniform sampler2D g_sum : filter_linear_mipmap, repeat_enable;
uniform vec3 barva : source_color = vec3(1., .75, .35); instance uniform float sila = .2;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	float o = pow(abs(dot(normalize(NORMAL), VIEW)), 3.6); float p = .55 + .9 * texture(g_sum, vec2(UV.x * 3. + TIME * .01, UV.y * .12 - TIME * .008)).g;
	ALBEDO = barva * sila * o * pow(1. - UV.y, 1.5) * smoothstep(0., .06, UV.y) * p;
}
