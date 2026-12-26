shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform float ang = 0.0;
uniform float amt = 1.0;
uniform float blades = 3.0;
#include "mrak.gdshaderinc"
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) + ang * 0.35;
	float body = smoothstep(0.10, 0.2, r) * (1.0 - smoothstep(0.93, 1.0, r));
	float tip = smoothstep(0.88, 0.92, r) * (1.0 - smoothstep(0.96, 0.99, r));
	float w = 0.5 + 0.5 * cos(a * blades);
	float streak = pow(w, 6.0) * 0.30 + pow(w, 40.0) * 0.12;
	ALBEDO = mix(vec3(0.03), vec3(0.75, 0.6, 0.08), tip * 0.7);
	ALPHA = body * (0.05 + streak * (1.15 - r * 0.6) + tip * 0.10) * amt;
	ROUGHNESS = 0.35;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALPHA *= mrak(SCREEN_UV, length(VERTEX));
}
