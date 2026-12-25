shader_type spatial;
// Kanál blesku: pás natočený ke kameře, NORMAL = tečna, UV.x strana, UV.y jas větve, UV2.x šířka v metrech
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, fog_disabled;
uniform float power = 0.0;
varying float vd;
void vertex() {
	vec3 to = CAMERA_POSITION_WORLD - VERTEX;
	vd = length(to);
	vec3 s = normalize(cross(NORMAL, to / vd) + vec3(1e-5));
	// kanál má i zdálky aspoň dva obrazové body, záře kolem něj je širší
	float w = max(UV2.x * 5.0, vd * 0.0085 * (0.4 + 0.6 * UV.y));
	VERTEX += s * (UV.x * 2.0 - 1.0) * w;
}
void fragment() {
	float e = abs(UV.x * 2.0 - 1.0);
	float core = smoothstep(0.20, 0.04, e);
	float halo = pow(max(1.0 - e, 0.0), 3.0) * 0.10;
	ALBEDO = (vec3(1.0, 0.97, 1.0) * core * 26.0 + vec3(0.55, 0.62, 1.0) * halo * 16.0) * UV.y * power * exp(-vd / 9000.0);
	ALPHA = 1.0;
}
