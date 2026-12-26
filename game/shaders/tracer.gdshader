shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
varying vec4 c;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 d = MODEL_MATRIX[1].xyz;
	float dist = distance(CAMERA_POSITION_WORLD, o);
	vec3 s = normalize(cross(d, CAMERA_POSITION_WORLD - o) + vec3(1e-4));
	float w = max(0.09, dist * 0.0011);
	vec3 p = o + d * VERTEX.y + s * VERTEX.x * w * 2.0;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	c = COLOR;
}
#include "mrak.gdshaderinc"
void fragment() {
	float e = 1.0 - abs(UV.x * 2.0 - 1.0);
	float l = smoothstep(1.0, 0.0, UV.y) * smoothstep(0.0, 0.08, UV.y);
	ALBEDO = (c.rgb * 7.0 + pow(e, 4.0) * 10.0) * pow(e, 1.5) * l;
	ALPHA = 1.0;
	ALPHA *= mrak(SCREEN_UV, length(VERTEX));
}
