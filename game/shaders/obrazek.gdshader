shader_type canvas_item;
uniform sampler2D maska; uniform sampler2D srafa : repeat_enable, filter_linear_mipmap; uniform float barva = 1.; uniform vec2 vyrez = vec2(1.);
void fragment() {
	vec4 c = texture(TEXTURE, UV); float m = texture(maska, (UV - .5) / vyrez + .5).r; float l = dot(c.rgb, vec3(.3, .59, .11)); vec3 s = texture(srafa, UV * vec2(2.4, 1.6)).rgb;
	float g = max(s.r * smoothstep(.62, .40, l) * .4, s.g * smoothstep(.42, .2, l) * .5); vec2 px = TEXTURE_PIXEL_SIZE * 2.; float e = 0.;
	for (int i = 0; i < 2; i++) { vec2 o = i == 0 ? vec2(px.x, 0.) : vec2(0., px.y); e += abs(dot(texture(TEXTURE, UV + o).rgb - texture(TEXTURE, UV - o).rgb, vec3(.33))); }
	vec3 n = vec3(.96, .91, .80) * mix(.72, 1.05, smoothstep(.1, .8, l)) * (1. - g) * (1. - smoothstep(.08, .4, e) * .7);
	float k = smoothstep(0., .25, barva * 1.25 - texture(srafa, UV * .6).b * .25 - length(UV - .5) * .35 + (barva > .99 ? 1. : 0.));
	COLOR = vec4(mix(n, c.rgb, k * step(.001, barva)), m);
}
