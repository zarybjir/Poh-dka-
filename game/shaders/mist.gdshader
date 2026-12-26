shader_type spatial;
// Vodní tříšť u paty vodopádu: měkké závoje natočené ke kameře
render_mode cull_disabled, blend_mix, depth_draw_never, unshaded, shadows_disabled;
#include "terrain_common.gdshaderinc"
uniform sampler2D t_f : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 sky_amb = vec3(0.3);
uniform vec3 sun_col = vec3(8.0);
uniform float wtime = 0.0;
varying vec3 wpos;
varying float seed;
varying float light_k;
void vertex() {
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	seed = fract(c.x * 0.137 + c.z * 0.071);
	vec2 s = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)) * (0.92 + 0.10 * sin(wtime * 0.35 + seed * 40.0));
	vec3 r = INV_VIEW_MATRIX[0].xyz, u = normalize(mix(INV_VIEW_MATRIX[1].xyz, vec3(0.0, 1.0, 0.0), 0.7));
	wpos = c + r * VERTEX.x * s.x + u * VERTEX.y * s.y;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wpos, 1.0)).xyz;
	light_k = sun_vis(c + vec3(0.0, s.y * 0.3, 0.0)) * cloud_shadow(c);
}
#include "mrak.gdshaderinc"
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float n = texture(t_f, UV * 0.33 + vec2(seed * 7.0 + wtime * 0.006, wtime * 0.012)).r * 0.6 + texture(t_f, UV * 0.75 + vec2(-wtime * 0.013, seed * 3.0 + wtime * 0.02)).r * 0.4;
	float a = smoothstep(1.0, 0.1, length(q) + (n - 0.5) * 0.7);
	float z = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float dz = -v.z / v.w + VERTEX.z;
	a *= clamp(dz / 25.0, 0.0, 1.0) * smoothstep(8.0, 60.0, -VERTEX.z);
	ALBEDO = sky_amb * 0.95 + sun_col * light_k * 0.13;
	ALPHA = a * a * 0.17;
	ALPHA *= mrak(SCREEN_UV, length(VERTEX));
}
