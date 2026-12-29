shader_type spatial;
render_mode cull_back, depth_draw_opaque;
#include "terrain_common.gdshaderinc"
#include "lit_light.gdshaderinc"
uniform sampler2D t_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 dim = vec2(850.0, 24.0);
uniform float snowy = 0.0;
#include "rain.gdshaderinc"
uniform float wtime = 0.0;
uniform float edge_light = 0.0;
uniform float wetness = 0.0;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float box(vec2 p, vec2 c, vec2 h, vec2 aa) { vec2 d = abs(p - c) - h; vec2 k = clamp(0.5 - d / aa, 0.0, 1.0); return k.x * k.y; }
void fragment() {
	vec2 m = UV * dim; // metry od začátku dráhy
	vec2 aa = max(fwidth(m), vec2(0.02));
	float x = min(m.x, dim.x - m.x), y = m.y - dim.y * 0.5;
	vec3 a = texture(t_a, m / 12.0).rgb * mix(0.75, 1.15, vnoise(m / vec2(60.0, 5.0)));
	// stopy pneumatik u prahů
	a *= 1.0 - 0.45 * smoothstep(230.0, 60.0, x) * smoothstep(4.5, 1.0, abs(abs(y) - 2.2)) * (0.6 + 0.4 * vnoise(m / vec2(25.0, 0.4)));
	float w = 0.0;
	if (x > 8.0 && x < 32.0) { float k = abs(y); w = step(k, dim.y * 0.5 - 1.6) * step(0.9, k) * clamp(0.5 - (abs(fract(k / 1.8) - 0.5) * 1.8 - 0.45) / aa.y, 0.0, 1.0); }
	if (x > 50.0) w = max(w, clamp(0.5 - (abs(y) - 0.25) / aa.y, 0.0, 1.0) * step(fract((m.x - 50.0) / 40.0), 0.55));
	w = max(w, clamp(0.5 - (abs(abs(y) - dim.y * 0.5 + 0.9) - 0.2) / aa.y, 0.0, 1.0));
	w = max(w, box(vec2(x, abs(y)), vec2(130.0, 4.2), vec2(12.0, 1.3), aa));
	w *= 0.55 + 0.45 * smoothstep(0.25, 0.6, vnoise(m * 1.7) * 0.5 + vnoise(m * 0.31) * 0.5);
	a = mix(a, vec3(0.62), w);
	float s = snowy * smoothstep(0.35, 0.75, vnoise(m / vec2(30.0, 3.0)) * 0.6 + smoothstep(dim.y * 0.25, dim.y * 0.5, abs(y)) * 0.7);
	ALBEDO = mix(a, vec3(0.78, 0.81, 0.85), s);
	ROUGHNESS = mix(mix(0.85, 0.25, wetness), 0.7, s);
	SPECULAR = 0.3;
	float dist = distance(wpos, CAMERA_POSITION_WORLD);
	float film = wetness * (1.0 - s);
	if (film > 0.0) {
		float pool = smoothstep(0.33, 0.72, vnoise(m / vec2(6.0, 1.8)));
		ALBEDO *= 1.0 - film * 0.32;
		ROUGHNESS = mix(ROUGHNESS, 0.095, pool * film);
		vec2 ripple = rain_rings(wpos.xz, wtime, dist) * film;
		NORMAL = normalize((VIEW_MATRIX * vec4(ripple.x, 1.0, ripple.y, 0.0)).xyz);
	}
	// Rozteč odpovídá světlům v Props._airfield. Na mokru se světlo táhne k ose.
	if (edge_light > 0.0) {
		float spacing = dim.x / max(floor(dim.x / 50.0), 1.0);
		float dx = abs(fract(m.x / spacing + 0.5) - 0.5) * spacing;
		float dy = dim.y * 0.5 - abs(y);
		float pool = exp(-dx * 0.38 - dy * 0.60);
		float grazing = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float streak = exp(-dx * 0.10 - dy * 1.35) * film * grazing;
		EMISSION = vec3(1.0, 0.82, 0.56) * edge_light * (0.21 * pool + 0.44 * streak) * (1.0 - smoothstep(700.0, 2100.0, dist));
	}
	v_sun = sun_vis(wpos) * cloud_shadow(wpos);
}
