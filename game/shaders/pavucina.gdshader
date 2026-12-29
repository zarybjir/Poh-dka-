shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Pavučina: paprsky a prověšené spirály, na okraji potrhaná
#include "terrain_common.gdshaderinc"
#include "lit_light.gdshaderinc"
varying vec3 o;
void vertex() { o = MODEL_MATRIX[3].xyz; }
void fragment() {
	vec2 u = UV * 2.0 - 1.0; float r = length(u), a = atan(u.y, u.x);
	float n = 15.0, k = (a / TAU + 0.5) * n, f = abs(fract(k) - 0.5) * 2.0; // 1 u paprsku
	float pp = (1.0 - f) * r * PI / n;
	float s = r * (1.0 - 0.13 * (1.0 - f * f)) * 13.0 + hash12(vec2(floor(k), floor(o.x * 7.0))) * 0.25;
	float w = max(fwidth(r), 0.0012);
	float sp = abs(fract(s) - 0.5) / 13.0;
	float c = max(smoothstep(w * 1.5 + 0.002, 0.0, pp), smoothstep(w * 1.3 + 0.0016, 0.0, sp) * step(0.08, r));
	float dira = smoothstep(0.30, 0.46, vnoise(u * 2.3 + o.xz)), kraj = smoothstep(1.0, 0.80, r + (vnoise(vec2(k, 3.0)) - 0.5) * 0.35);
	ALBEDO = vec3(0.62, 0.62, 0.60); ROUGHNESS = 0.45;
	ALPHA = c * dira * kraj * clamp(0.0035 / w, 0.10, 0.75);
	v_sun = 0.0;
}
