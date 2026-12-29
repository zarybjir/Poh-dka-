shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
// Hladina podzemního jezírka: tmavá voda, drobné kruhy od kapek
#include "terrain_common.gdshaderinc"
#include "lit_light.gdshaderinc"
uniform float wtime = 0.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 q = vec2(0.0);
	for (int i = 0; i < 5; i++) {
		float f = float(i), T = wtime * 0.33 + f * 0.37, k = floor(T), u = fract(T);
		vec2 c = (vec2(hash12(vec2(k, f)), hash12(vec2(f + 9.0, k))) - 0.5) * 7.0, d = lp.xz - c; float r = length(d);
		q += d / max(r, 0.01) * sin((r - u * 2.6) * 26.0) * exp(-abs(r - u * 2.6) * 5.0) * (1.0 - u) * 0.22;
	}
	q += (vec2(vnoise(lp.xz * 2.0 + wtime * 0.3), vnoise(lp.zx * 2.0 - wtime * 0.25)) - 0.5) * 0.05;
	vec3 n = normalize(vec3(q.x, 1.0, q.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = vec3(0.020, 0.105, 0.110); ROUGHNESS = 0.09; ALPHA = mix(0.38, 0.92, fr);
	v_sun = 0.0;
}
