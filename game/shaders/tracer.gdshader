shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
varying vec4 c;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 d = MODEL_MATRIX[1].xyz;
	float dist = distance(CAMERA_POSITION_WORLD, o);
	vec3 s = normalize(cross(d, CAMERA_POSITION_WORLD - o) + vec3(1e-4));
	bool laser = COLOR.a < 0.5;
	float w = laser ? max(0.30, dist * 0.0030) : max(0.09, dist * 0.0011);
	vec3 p = o + d * VERTEX.y + s * VERTEX.x * w * 2.0;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	c = COLOR;
}
#include "mrak.gdshaderinc"
void fragment() {
	if (c.a < 0.5) {
		// laser: bílé jádro, barevná záře a měkké konce
		float x = abs(UV.x * 2.0 - 1.0);
		float k = smoothstep(0.0, 0.03, UV.y) * smoothstep(1.0, 0.55, UV.y);
		ALBEDO = (vec3(0.85, 1.0, 1.0) * smoothstep(0.34, 0.12, x) * 26.0 + c.rgb * (pow(1.0 - x, 2.2) * 11.0)) * k;
	} else {
	float e = 1.0 - abs(UV.x * 2.0 - 1.0);
	float l = smoothstep(1.0, 0.0, UV.y) * smoothstep(0.0, 0.08, UV.y);
	ALBEDO = (c.rgb * 7.0 + pow(e, 4.0) * 10.0) * pow(e, 1.5) * l;
	}
	ALPHA = 1.0;
	ALPHA *= mrak(SCREEN_UV, length(VERTEX));
}
