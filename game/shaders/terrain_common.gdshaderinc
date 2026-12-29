// Společné funkce pro terén, les, budovy a letadla.
uniform sampler2D t_height : filter_linear, repeat_disable;
uniform sampler2D t_far_height : filter_linear, repeat_disable;
uniform sampler2D t_shadow : filter_linear, repeat_disable;      // výška hranice stínu [m]
uniform sampler2D t_far_shadow : filter_linear, repeat_disable;
uniform sampler2D t_masks : filter_linear_mipmap, repeat_disable;
uniform sampler2D t_weather : filter_linear_mipmap, repeat_enable;
uniform vec2 h_range = vec2(0.0, 3000.0); // min, rozsah
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0); // ke slunci
uniform float rain_film = 0.0;
uniform vec4 cloud_a = vec4(2600.0, 900.0, 0.4, 1.0); // základna, tloušťka, pokrytí, síla stínu
uniform vec2 cloud_off = vec2(0.0);
uniform sampler2D t_gi : filter_linear, repeat_disable; // otevřenost oblohy, odražené světlo, jeho směr
uniform vec3 gi_sun = vec3(0.0); // záře osluněných svahů
uniform vec3 gi_amb = vec3(0.0); // světlo oblohy odražené od okolních svahů
const float NEAR_SIZE = 24576.0;
const float FAR_SIZE = 98304.0;

float near_w(vec2 p) {
	vec2 a = abs(p);
	return 1.0 - smoothstep(11600.0, 12200.0, max(a.x, a.y));
}
float height_lin(vec2 p) {
	float w = near_w(p);
	float h = 0.0;
	if (w > 0.0) h += w * textureLod(t_height, p / NEAR_SIZE + 0.5, 0.0).r;
	if (w < 1.0) h += (1.0 - w) * textureLod(t_far_height, p / FAR_SIZE + 0.5, 0.0).r;
	return h_range.x + h * h_range.y;
}
// Bikubické B-spline vzorkování čtyřmi čteními
float tex_cubic(sampler2D t, vec2 uv, float n) {
	vec2 c = uv * n - 0.5;
	vec2 f = fract(c);
	c -= f;
	vec2 f2 = f * f, f3 = f2 * f;
	vec2 w0 = (1.0 - 3.0 * f + 3.0 * f2 - f3) / 6.0;
	vec2 w1 = (4.0 - 6.0 * f2 + 3.0 * f3) / 6.0;
	vec2 w3 = f3 / 6.0;
	vec2 w2 = 1.0 - w0 - w1 - w3;
	vec2 s0 = w0 + w1, s1 = w2 + w3;
	vec2 o0 = (c - 0.5 + w1 / s0) / n + vec2(0.0);
	vec2 o1 = (c + 1.5 + w3 / s1) / n;
	return s0.y * (s0.x * textureLod(t, vec2(o0.x, o0.y), 0.0).r + s1.x * textureLod(t, vec2(o1.x, o0.y), 0.0).r)
		+ s1.y * (s0.x * textureLod(t, vec2(o0.x, o1.y), 0.0).r + s1.x * textureLod(t, vec2(o1.x, o1.y), 0.0).r);
}
float height_smooth(vec2 p) {
	float w = near_w(p);
	float h = 0.0;
	if (w > 0.0) h += w * tex_cubic(t_height, p / NEAR_SIZE + 0.5, 4096.0);
	if (w < 1.0) h += (1.0 - w) * tex_cubic(t_far_height, p / FAR_SIZE + 0.5, 2048.0);
	return h_range.x + h * h_range.y;
}
// Přímé slunce v bodě světa: 0 stín hor, 1 osvětleno
float sun_vis(vec3 wp) {
	vec2 a = abs(wp.xz);
	float sh, soft;
	if (max(a.x, a.y) < 12200.0) { sh = textureLod(t_shadow, wp.xz / NEAR_SIZE + 0.5, 0.0).r; soft = 9.0; }
	else { sh = textureLod(t_far_shadow, wp.xz / FAR_SIZE + 0.5, 0.0).r; soft = 60.0; }
	return smoothstep(-soft, soft * 0.4, wp.y - sh);
}
// Nepřímé světlo hor: xyz = odraz od osluněných svahů, w = viditelný podíl oblohy (s výškou nad zemí roste)
vec4 mountain_light(vec3 wp, vec3 n) {
	float w = near_w(wp.xz);
	if (w <= 0.0) return vec4(0.0, 0.0, 0.0, 1.0);
	vec4 g = textureLod(t_gi, wp.xz / NEAR_SIZE + 0.5, 0.0);
	float up = clamp((wp.y - height_lin(wp.xz)) / 900.0, 0.0, 1.0);
	vec2 d = g.ba * 2.0 - 1.0;
	float b = g.g * g.g * (0.55 + 0.75 * dot(n.xz, d)) * (1.0 - 0.7 * up);
	return vec4((gi_sun * max(b, 0.0) + gi_amb * (1.0 - g.r) * (1.0 - up)) * w, mix(1.0, mix(g.r, 1.0, up), w));
}
float weather_cov(vec2 xz) {
	vec2 uv = (xz + cloud_off) / 21000.0;
	float a = textureLod(t_weather, uv, 0.0).r;
	float b = textureLod(t_weather, uv * 3.7 + 0.31, 0.0).g;
	return a * 0.72 + b * 0.28;
}
float cloud_shadow(vec3 wp) {
	float mid = cloud_a.x + cloud_a.y * 0.35;
	if (wp.y > mid || cloud_a.w <= 0.0) return 1.0;
	vec2 p = wp.xz + sun_dir.xz / max(sun_dir.y, 0.12) * (mid - wp.y);
	float c = weather_cov(p);
	float t = 1.0 - cloud_a.z;
	// Při průletu mrakem se světlo vrací postupně.
	float depth = smoothstep(0.0, max(0.25 * cloud_a.y, 1.0), mid - wp.y);
	return 1.0 - depth * cloud_a.w * smoothstep(t - 0.02, t + 0.16, c);
}
float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}
// Hladký šum: náhodné hodnoty jsou v textuře a prolíná je její filtr, čtyřnásobný výpočet hash12 by byl mnohem dražší.
uniform sampler2D t_noise : filter_linear, repeat_enable;
float vnoise(vec2 p) {
	vec2 i = floor(p), f = p - i;
	return textureLod(t_noise, (i + f * f * (3.0 - 2.0 * f) + 0.5) / 256.0, 0.0).r;
}
