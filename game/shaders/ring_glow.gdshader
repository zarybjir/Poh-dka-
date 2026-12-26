shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 c = vec3(1.0);
uniform float amt = 1.0;
#include "mrak.gdshaderinc"
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * 1.3;
	float r = length(p);
	float rim = exp(-abs(r - 1.02) * 14.0);
	float sweep = pow(0.5 + 0.5 * sin(atan(p.y, p.x) * 3.0 - TIME * 3.0), 6.0);
	float disc = smoothstep(1.0, 0.75, r) * 0.018;
	ALBEDO = c * amt * (rim * (0.55 + sweep * 0.6) + disc);
	ALBEDO *= mrak(SCREEN_UV, length(VERTEX));
}
