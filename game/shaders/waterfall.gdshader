shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
#include "terrain_common.gdshaderinc"
#include "lit_light.gdshaderinc"
uniform sampler2D t_f : filter_linear_mipmap, repeat_enable;
uniform float len = 300.0;
uniform float wtime = 0.0;
uniform float ice = 0.0;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float s = UV.y * len, x = UV.x * 2.0 - 1.0;
	float t = wtime * (1.0 - ice);
	float a = texture(t_f, vec2(UV.x * 0.45, s / 46.0 - t * 0.42)).r;
	float b = texture(t_f, vec2(UV.x * 1.1 + 0.3, s / 17.0 - t * 0.95)).r;
	float c = texture(t_f, vec2(UV.x * 0.2 + 0.7, s / 140.0 - t * 0.12)).r;
	float d = a * 0.45 + b * 0.35 + c * 0.35;
	float edge = 1.0 - pow(abs(x), 2.2) ;
	float al = smoothstep(0.28, 0.72, d + edge * 0.42 - 0.18) * edge;
	al *= smoothstep(0.0, 0.03, UV.y) * smoothstep(1.0, 0.94, UV.y);
	ALBEDO = mix(vec3(0.72, 0.78, 0.82), vec3(0.93), d);
	ALPHA = clamp(al * 0.95, 0.0, 1.0);
	ROUGHNESS = 0.7;
	SPECULAR = 0.2;
	NORMAL = normalize(NORMAL * (FRONT_FACING ? 1.0 : -1.0));
	v_sun = sun_vis(wpos) * cloud_shadow(wpos);
}
