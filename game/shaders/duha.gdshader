shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Duhová skvrna pod krystalem: lomené světlo rozložené na barvy, každá barva dopadne o kousek jinam.
global uniform sampler2D g_sum : filter_linear_mipmap, repeat_enable;
uniform float sila = 1.; uniform vec4 pole = vec4(-1000., -1000., 1000., 1000.);   // pole = kde je podlaha (x0, z0, x1, z1)
uniform vec2 faze = vec2(0.);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
float zar(vec2 p) { vec2 w = (texture(g_sum, p * .045 + faze).rg - .5) * .9; float a = texture(g_sum, (p + w) * .075 + faze * .6 + TIME * .003).g, b = texture(g_sum, (p - w) * .07 - faze * .5 - TIME * .003).r; return pow(smoothstep(.10, .0, abs(a - b)), 1.6); }
void fragment() {
	vec2 q = UV * 2. - 1.; float m = smoothstep(1., .25, length(q)); vec3 c = vec3(0.);
	for (int i = 0; i < 7; i++) { float h = float(i) / 6.; vec3 b = clamp(abs(fract(h * .83 + vec3(0., .667, .333)) * 6. - 3.) - 1., 0., 1.); c += b * zar(q * 1.5 + vec2(h - .5, 0.) * .55); }
	c *= .62; vec2 k = min(wp.xz - pole.xy, pole.zw - wp.xz); m *= smoothstep(0., .5, min(k.x, k.y)); ALBEDO = c * m * sila;
}
