shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled, blend_mix;
#include "terrain_common.gdshaderinc"
// Kouřový obláček z atlasu 8x8, osvětlený směrem slunce.
uniform sampler2D t_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D t_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 sun_col = vec3(1.0);
uniform vec3 sky_amb = vec3(0.3);
uniform vec3 tint = vec3(1.0);
uniform float emissive = 0.0;
varying float fr;
varying vec4 vc;
varying vec3 wp;
varying vec3 sv;
void vertex() {
	float a = INSTANCE_CUSTOM.x;
	vec3 o = MODEL_MATRIX[3].xyz;
	float sc = length(MODEL_MATRIX[0].xyz);
	vec3 r = INV_VIEW_MATRIX[0].xyz, u = INV_VIEW_MATRIX[1].xyz;
	vec2 p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy;
	wp = o + (r * p.x + u * p.y) * sc;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0);
	fr = INSTANCE_CUSTOM.z * 63.0;
	vc = COLOR;
	vec3 s = (VIEW_MATRIX * vec4(sun_dir, 0.0)).xyz;
	sv = vec3(mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * s.xy, s.z);
}
vec4 at(float f, vec2 uv) { f = clamp(f, 0.0, 63.0); return texture(t_atlas, (vec2(mod(f, 8.0), floor(f / 8.0)) + clamp(uv, 0.01, 0.99)) / 8.0); }
#include "mrak.gdshaderinc"
void fragment() {
	float f0 = floor(fr);
	vec4 t = mix(at(f0, UV), at(f0 + 1.0, UV), fr - f0);
	float d = texture(t_depth, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float soft = clamp((-(v.z / v.w) + VERTEX.z) / 2.0, 0.0, 1.0);
	vec2 q = UV * 2.0 - 1.0; q.y = -q.y;
	vec3 n = normalize(vec3(q * 0.9, sqrt(max(0.05, 1.0 - dot(q, q) * 0.8))));
	if (emissive > 0.0) {
		// žhavost: jádro žlutobílé, okraje rudé a pak začouzené
		float i = clamp(max((t.r - t.b) * 1.5, smoothstep(0.55, 1.0, t.b)), 0.0, 1.0);
		vec3 hot = mix(vec3(1.0, 0.13, 0.012), vec3(1.0, 0.42, 0.07), smoothstep(0.25, 0.65, i));
		hot = mix(hot, vec3(1.0, 0.80, 0.45), smoothstep(0.65, 1.0, i));
		ALBEDO = hot * pow(i, 1.8) * emissive + t.rgb * (sky_amb * 0.7 + sun_col * 0.08);
	} else {
		float l = clamp(dot(n, sv) * 0.5 + 0.55, 0.1, 1.0);
		// atlas nese osvětlení shora (G) a zdola (R)
		float dens = dot(t.rgb, vec3(0.333));
		dens = clamp(mix(dens, sv.y > 0.0 ? t.g : t.r, abs(sv.y) * 0.85), 0.0, 1.0);
		dens = mix(0.12, 1.25, smoothstep(0.08, 0.75, dens));
		vec3 lit = sky_amb * (0.6 + 0.4 * n.y) + sun_col * sun_vis(wp) * l * 0.17;
		ALBEDO = tint * vc.rgb * lit * (0.55 + 0.75 * dens);
	}
	ALPHA = t.a * vc.a * soft;
	ALPHA *= mrak(SCREEN_UV, length(VERTEX));
}
