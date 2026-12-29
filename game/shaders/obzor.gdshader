shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Vystřižené papírové hory na obzoru: světlý natržený okraj, dole se ztrácejí v mlze.
global uniform sampler2D g_sum : filter_linear_mipmap, repeat_enable;
uniform float noc = 0.; uniform vec3 barva : source_color = vec3(.3); uniform vec3 mlhy : source_color = vec3(.7); uniform vec3 svit : source_color = vec3(1., .9, .7);
varying vec2 q; varying vec3 wp;
void vertex() { q = UV; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	float n = texture(g_sum, wp.xy * .05 + wp.z * .03).g, n2 = texture(g_sum, vec2(wp.x - wp.z, wp.y) * .23).r; float o = q.y;   // o = metrů pod okrajem
	vec3 c = barva * (.88 + .24 * n); c = mix(c, c * 1.4 + svit * .16, smoothstep(.55 + n2 * .3, .0, o)); c = mix(c, svit, smoothstep(.10 + .10 * n2, .06, o) * .75); c = mix(c, mlhy, smoothstep(2., 15., o) * .85); ALBEDO = mix(c, c * vec3(.16, .19, .40), noc);
}
