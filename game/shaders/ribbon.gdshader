shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
#include "terrain_common.gdshaderinc"
uniform vec4 col = vec4(1.0);
uniform vec3 sun_col = vec3(1.0);
uniform vec3 sky_amb = vec3(0.3);
uniform float glow = 0.0;
varying vec3 wp;
void vertex() {
	// VERTEX střed, NORMAL tečna, UV.x strana, UV.y průběh, UV2.x šířka, UV2.y krytí
	vec3 v = normalize(CAMERA_POSITION_WORLD - VERTEX);
	vec3 s = normalize(cross(NORMAL, v) + vec3(1e-5));
	wp = VERTEX + s * (UV.x * 2.0 - 1.0) * UV2.x;
	VERTEX = wp;
}
#include "mrak.gdshaderinc"
void fragment() {
	float e = 1.0 - abs(UV.x * 2.0 - 1.0);
	float n = vnoise(vec2(UV.y * 0.35, UV.x * 2.0)) * 0.55 + vnoise(vec2(UV.y * 1.1, UV.x * 5.0)) * 0.45;
	float a = smoothstep(0.0, 0.75, e) * mix(1.0, 0.45 + n, clamp(UV2.x * 0.8, 0.0, 1.0));
	vec3 lit = sky_amb + sun_col * sun_vis(wp) * 0.16;
	ALBEDO = col.rgb * mix(lit, vec3(glow), step(0.001, glow));
	ALPHA = clamp(a * UV2.y * col.a, 0.0, 1.0) * smoothstep(2.0, 28.0, distance(CAMERA_POSITION_WORLD, wp));
	ALPHA *= mrak(SCREEN_UV, length(VERTEX));
}
