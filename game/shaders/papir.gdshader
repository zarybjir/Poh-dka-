// Papírové zrno a jemné ztmavení okrajů přes celý obraz (násobení).
shader_type canvas_item;
render_mode blend_mul, unshaded;
uniform sampler2D papir : repeat_enable, filter_linear_mipmap;
uniform float sila = 1.;
void fragment() {
	vec3 p = texture(papir, FRAGCOORD.xy / 900.).rgb / .955;
	vec2 q = UV - .5; float v = smoothstep(.45, .85, length(q * vec2(1., .92)));
	COLOR = vec4(mix(vec3(1.), p, sila) * mix(vec3(1.), vec3(.80, .74, .84), v), 1.);
}
