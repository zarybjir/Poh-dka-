shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scr : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D t_rain_drops_normal : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform sampler2D t_ice_frost : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform float black = 0.0;
uniform float red = 0.0;
uniform float hurt = 0.0;
uniform float rush = 0.0;
uniform float rain = 0.0;
uniform float frost = 0.0;
uniform float sat = 1.0;
uniform float warm = 0.0;
uniform float vig = 0.35;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - 0.5;
	float r2 = dot(c, c);
	if (rain > 0.01) {
		vec4 d = texture(t_rain_drops_normal, uv * vec2(1.6, 1.0));
		uv += (d.rg - 0.5) * 0.05 * rain * step(0.02, d.a) * d.a;
	}
	vec3 col;
	if (rush > 0.02) {
		// rozmazání od středu při vysoké rychlosti
		vec3 a = vec3(0.0);
		for (int i = 0; i < 6; i++) a += texture(scr, uv - c * r2 * rush * 0.10 * (float(i) + h(uv + float(i))) / 6.0).rgb;
		col = a / 6.0;
	} else col = texture(scr, uv).rgb;
	float l = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(vec3(l), col, sat * (1.0 - black * 0.9));
	col *= vec3(1.0 + warm * 0.08, 1.0, 1.0 - warm * 0.10);
	col *= 1.0 - r2 * vig;
	if (frost > 0.01) {
		vec4 f = texture(t_ice_frost, SCREEN_UV);
		col = mix(col, vec3(0.82, 0.88, 0.94) * (0.8 + 0.4 * f.b), f.a * smoothstep(0.12, 0.5, r2 * 1.6) * frost * 0.7);
	}
	float d = sqrt(r2) * 1.4;
	col = mix(col, vec3(0.0), smoothstep(1.05 - black * 1.15, 1.25 - black * 0.85, d) * step(0.01, black));
	col = mix(col, vec3(0.45, 0.02, 0.01), red * smoothstep(0.1, 1.0, d + red * 0.3));
	col += vec3(0.5, 0.03, 0.01) * hurt * smoothstep(0.35, 1.0, d);
	col += (h(uv + fract(TIME)) - 0.5) * 0.012;
	COLOR = vec4(col, 1.0);
}
