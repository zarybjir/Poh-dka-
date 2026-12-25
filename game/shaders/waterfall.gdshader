shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
#include "terrain_common.gdshaderinc"
#include "lit_light.gdshaderinc"
uniform sampler2D t_f : filter_linear_mipmap, repeat_enable;
uniform float len = 300.0;
uniform float wtime = 0.0;
uniform float ice = 0.0;
varying vec3 wpos;
varying float steep_k;
void vertex() {
	steep_k = COLOR.r;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// posun ke kameře: zdálky by vodu zakryl zjednodušený terén
	vec3 v = CAMERA_POSITION_WORLD - wpos;
	float d = length(v);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wpos + v / d * clamp(d * 0.012, 0.0, 45.0), 1.0)).xyz;
}
void fragment() {
	float s = UV.y * len, x = UV.x * 2.0 - 1.0;
	float t = wtime * (1.0 - ice);
	// proud se cestou dolů klikatí a tříští
	x += (vnoise(vec2(s / 38.0, len)) - 0.5) * 0.7 + (vnoise(vec2(s / 11.0, len + 5.0)) - 0.5) * 0.25;
	float a = texture(t_f, vec2(x * 0.16 + 0.1, s / 120.0 - t * 0.17)).r;
	float b = texture(t_f, vec2(x * 0.42 + 0.3, s / 64.0 - t * 0.36)).r;
	float c = texture(t_f, vec2(x * 0.95 + 0.7, s / 27.0 - t * 0.80)).r;
	float e = texture(t_f, vec2(x * 2.1 + 0.2, s / 90.0 - t * 0.30)).r;
	float d = a * 0.30 + b * 0.30 + c * 0.20 + e * 0.30;
	// nahoře sevřený proud, níž se rozevírá do závoje a trhá se na jednotlivé padající vlny
	float w = mix(0.26, 0.95, smoothstep(0.0, 0.9, UV.y)) * (0.8 + 0.4 * vnoise(vec2(s / 55.0, len + 9.0)));
	float core = exp(-x * x / (w * w) * 2.6);
	float wave = vnoise(vec2(x * 2.0, s / 30.0 - t * 0.85)) * 0.6 + vnoise(vec2(x * 5.0, s / 13.0 - t * 1.7)) * 0.4;
	float veil = mix(1.0, 0.25 + 0.75 * smoothstep(0.18, 0.62, d * 0.6 + wave * 0.5), smoothstep(0.02, 0.45, UV.y));
	float al = min(core * 1.5, 1.0) * veil * mix(1.0, 0.80, UV.y);
	al *= mix(0.35, 1.0, steep_k);
	al *= smoothstep(0.0, 0.02, UV.y) * smoothstep(1.0, 0.90, UV.y) * (1.0 - smoothstep(0.80, 1.0, abs(UV.x * 2.0 - 1.0)));
	ALBEDO = mix(vec3(0.40, 0.46, 0.49), vec3(0.82, 0.86, 0.88), clamp(d * 1.2, 0.0, 1.0));
	al *= smoothstep(0.03, 0.25, abs(dot(normalize(NORMAL), VIEW)));
	ALPHA = clamp(al, 0.0, 0.88);
	ROUGHNESS = 0.8;
	SPECULAR = 0.1;
	NORMAL = normalize(NORMAL * (FRONT_FACING ? 1.0 : -1.0));
	v_sun = sun_vis(wpos) * cloud_shadow(wpos);
}
