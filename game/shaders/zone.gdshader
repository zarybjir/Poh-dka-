shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Hranice zabíraného bodu: jemná světelná stěna, nahoře mizí, u země a při pohledu podél je sytější
uniform vec3 c = vec3(1.0);
uniform float amt = 1.0;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
varying vec3 wp;
#include "mrak.gdshaderinc"
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float h = 1.0 - UV.y * 2.0;
	float a = atan(wp.x, wp.z);
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float gap = max(-q.z / q.w + VERTEX.z, 0.0);
	float line = exp(-gap / 14.0);
	float up = clamp(UV.y * 2.0, 0.0, 1.0);
	float sweep = pow(0.5 + 0.5 * sin(wp.y * 0.018 - TIME * 1.6), 18.0);
	float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float near = smoothstep(15.0, 220.0, length(VERTEX));
	ALBEDO = c * amt * near * (line * 1.1 + up * up * (0.035 + 0.05 * sweep + 0.10 * edge * edge));
	ALBEDO *= mrak(SCREEN_UV, length(VERTEX));
}
