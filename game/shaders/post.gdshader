shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scr : hint_screen_texture, filter_linear, repeat_disable;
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
uniform vec4 sun_g = vec4(0.5, 0.5, 0.0, 0.0); // poloha slunce v obraze, síla oslnění
uniform vec3 sun_c = vec3(1.0, 0.95, 0.85);
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
vec2 h2(vec2 p) { return vec2(h(p), h(p + 17.31)); }
// Řídké kapky na objektivu: xy = lom, z = krytí. Každá kapka vznikne, sjede dolů a zmizí.
vec3 drops(vec2 uv, float asp, float n, float amount) {
	vec2 q = vec2(uv.x * asp, uv.y) * n;
	float col = floor(q.x);
	q.y -= TIME * 0.05 * (0.4 + h(vec2(col, n)));
	vec2 id = floor(q), r = h2(id + n);
	float life = fract(TIME * (0.10 + 0.10 * r.x) + r.y);
	vec2 d = fract(q) - 0.5 - (r - 0.5) * 0.55;
	d.y *= 0.8;
	float rad = mix(0.04, 0.12, r.y * r.y) * smoothstep(0.0, 0.06, life);
	float k = step(h(id + 5.7), amount) * smoothstep(1.0, 0.7, life);
	float m = smoothstep(rad, rad * 0.75, length(d)) * k;
	return vec3(d / max(rad, 0.01), 1.0) * m;
}
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - 0.5;
	float r2 = dot(c, c), drop = 0.0;
	if (rain > 0.01) {
		float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
		// střed obrazu zůstává čistý
		float am = rain * mix(0.02, 0.20, smoothstep(0.03, 0.30, r2));
		vec3 d = drops(uv, asp, 9.0, am) + drops(uv + 0.37, asp, 17.0, am);
		uv -= d.xy * 0.034;
		drop = clamp(d.z, 0.0, 1.0) * (0.03 - 0.06 * d.y);
	}
	vec3 col;
	if (rush > 0.02) {
		// rozmazání od středu při vysoké rychlosti
		vec3 a = vec3(0.0);
		for (int i = 0; i < 8; i++) a += texture(scr, uv - c * smoothstep(0.035, 0.42, r2) * rush * 0.055 * (float(i) + h(uv + float(i))) / 8.0).rgb;
		col = a / 8.0;
	} else col = texture(scr, uv).rgb;
	col *= 1.0 + drop;
	if (sun_g.z > 0.004) {
		// závoj a jemné paprsky kolem slunce, střed obrazu zůstává čitelný
		vec2 sd = (uv - sun_g.xy) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
		float sr = length(sd) + 0.0005, an = atan(sd.y, sd.x + 0.00001);
		float ray = pow(abs(cos(an * 3.0 + 0.4)), 60.0) + 0.5 * pow(abs(cos(an * 7.0 + 1.3)), 90.0);
		vec3 g = sun_c * (0.11 * exp(-sr * 3.2) + 0.30 * exp(-sr * 16.0) + 0.16 * ray * exp(-sr * 8.5)) * sun_g.z;
		col = col + g * (1.0 - col * 0.75);
	}
	float l = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(vec3(l), col, sat * (1.0 - black * 0.9));
	col *= vec3(1.0 + warm * 0.08, 1.0, 1.0 - warm * 0.10);
	col *= 1.0 - r2 * vig;
	if (frost > 0.01) {
		vec4 f = texture(t_ice_frost, SCREEN_UV);
		col = mix(col, vec3(0.82, 0.88, 0.94) * (0.8 + 0.4 * f.b), f.a * smoothstep(0.42, 0.85, r2 * 1.6) * frost * 0.6);
	}
	float d = sqrt(r2) * 1.4;
	col = mix(col, vec3(0.0), smoothstep(1.05 - black * 1.15, 1.25 - black * 0.85, d) * step(0.01, black));
	col = mix(col, vec3(0.45, 0.02, 0.01), red * smoothstep(0.1, 1.0, d + red * 0.3));
	col += vec3(0.5, 0.03, 0.01) * hurt * smoothstep(0.35, 1.0, d);
	col += (h(uv + fract(TIME)) - 0.5) * 0.012;
	COLOR = vec4(col, 1.0);
}
