shader_type spatial;
// Tečkovaná stopa od věci k bráně, kterou otevírá. Po stopě běží světlo směrem k bráně, po vyřešení stopa zezlátne a zeslábne.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float hotovo : hint_range(0.0, 1.0) = 0.0;
uniform float delka = 10.0;
varying float kde;
void vertex() {
	kde = INSTANCE_CUSTOM.x;
	float f = fract(kde - TIME * 3.2 / max(delka, 6.0));
	VERTEX.xz *= 1.0 + .38 * smoothstep(.86, 1.0, 1.0 - f) * (1.0 - hotovo);
}
void fragment() {
	float r = length(UV - .5) * 2.0;
	float f = fract(kde - TIME * 3.2 / max(delka, 6.0));
	float s = smoothstep(.80, 1.0, 1.0 - f) * (1.0 - hotovo);
	vec3 bila = mix(vec3(1.0, .96, .84), vec3(1.0, .80, .22), max(s, hotovo));
	vec3 lem = vec3(.36, .22, .34);
	float jadro = 1.0 - smoothstep(.60, .68, r);
	ALBEDO = mix(lem, bila, jadro);
	ALPHA = (1.0 - smoothstep(.90, 1.0, r)) * mix(.82, 1.0, jadro) * mix(1.0, .5, hotovo);
}
