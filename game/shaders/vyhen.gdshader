shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Ústí tavicí pece: tma, nebo žhavé uhlí
#include "terrain_common.gdshaderinc"
#include "lit_light.gdshaderinc"
uniform float zar = 0.0;
uniform float jas = 1.0;
uniform float wtime = 0.0;
void fragment() {
	vec2 u = UV * 2.0 - 1.0;
	float o = length(vec2(u.x, max(-u.y, 0.0) * 0.9)) + (vnoise(UV * 9.0) - 0.5) * 0.12;
	if (o > 0.95) discard;
	float k = vnoise(UV * 11.0 + 3.0) * 0.6 + vnoise(UV * 23.0) * 0.4, d = 0.75 + 0.25 * sin(wtime * 3.0 + k * 9.0);
	vec3 z = mix(vec3(0.35, 0.02, 0.0), vec3(1.0, 0.42, 0.06), smoothstep(0.3, 0.75, k + (UV.y - 0.6) * 0.5)) * d;
	ALBEDO = vec3(0.012); ROUGHNESS = 1.0; SPECULAR = 0.0;
	EMISSION = z * zar * jas * smoothstep(1.0, 0.4, o);
	v_sun = 0.0;
}
