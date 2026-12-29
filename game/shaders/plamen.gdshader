shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Plamen ohniště: natočený ke kameře, tvar dělá stoupající šum
#include "terrain_common.gdshaderinc"
uniform float wtime = 0.0;
uniform float sila = 1.0;   // 0 dohořívá, 1 plný oheň
uniform float jas = 3.0;
uniform float cislo = 0.0;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 d = CAMERA_POSITION_WORLD - o; d.y = 0.0;
	d = normalize(d + vec3(1e-4, 0.0, 0.0));
	vec3 r = vec3(d.z, 0.0, -d.x);
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 w = o + (r * VERTEX.x + vec3(0.0, VERTEX.y, 0.0) * mix(0.35, 1.0, sila)) * s;
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() {
	vec2 u = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float t = wtime * 1.9 + cislo * 17.0;
	float n = vnoise(vec2(u.x * 2.6 + cislo * 5.0, u.y * 2.4 - t)) * 0.6 + vnoise(vec2(u.x * 6.0, u.y * 5.0 - t * 2.1)) * 0.4;
	float x = u.x + (vnoise(vec2(u.y * 2.2 - t * 0.8, cislo * 9.0)) - 0.5) * 0.75 * u.y;
	// jazyky se nahoru zužují a trhají
	float w = 0.78 * sqrt(max(1.0 - u.y, 0.0)) * smoothstep(-0.05, 0.16, u.y);
	float f = smoothstep(0.0, 0.55, (1.0 - abs(x) / max(w, 0.001)) * 0.85 + (n - 0.62) * 1.7 - u.y * 0.35);
	vec3 c = mix(vec3(1.0, 0.16, 0.015), vec3(1.0, 0.50, 0.09), smoothstep(0.15, 0.7, f));
	c = mix(c, vec3(1.0, 0.80, 0.38), smoothstep(0.65, 1.0, f) * smoothstep(0.7, 0.1, u.y));
	ALBEDO = c * f * f * jas * mix(0.5, 1.0, sila);
}
