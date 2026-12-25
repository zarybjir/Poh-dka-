shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Záře kolem světla. druh 0 = kruhová (halo), 1 = kužel nebo šikmý paprsek (UV.y od zdroje k zemi) s vířícím prachem.
global uniform sampler2D g_sum : repeat_enable, filter_linear_mipmap;
uniform vec3 barva : source_color = vec3(1., .85, .5); instance uniform float sila = 1.; uniform float druh = 0.; uniform float uzke = .25;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	vec2 u = UV * 2. - 1.; float a;
	if (druh < .5) { float r = length(u); a = (exp(-r * 3.2) - exp(-3.2)) * 1.1 + smoothstep(1., .0, r) * .12; a *= .94 + .06 * sin(TIME * 1.7) * sin(TIME * .63); }
	else { float w = mix(uzke, 1., UV.y); float x = abs(u.x) / w; a = smoothstep(1., .45, x) * smoothstep(1., .25, UV.y) * smoothstep(0., .04, UV.y) * .42; a *= .75 + .5 * texture(g_sum, vec2(u.x / w * .35 + TIME * .006, UV.y * .05)).g; float p = texture(g_sum, wp.xy * .55 + vec2(TIME * .012, -TIME * .02)).r * texture(g_sum, wp.xy * .9 - TIME * .01).b; a += smoothstep(.40, .5, p) * smoothstep(1., .5, x) * smoothstep(1., .5, UV.y) * .4; }
	ALBEDO = barva * max(a, 0.) * sila; ALPHA = 1.;
}
