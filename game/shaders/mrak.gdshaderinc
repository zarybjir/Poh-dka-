// Průhledné věci se kreslí až po mracích; podle závoje se v mraku i za ním ztrácejí
global uniform sampler2D t_mrak : filter_linear, repeat_disable;
float mrak(vec2 suv, float dist) {
	vec2 m = texture(t_mrak, suv).rg;
	return m.g < 1.5 ? 1.0 : mix(1.0, m.r, smoothstep(0.25, 1.5, dist / m.g));
}
