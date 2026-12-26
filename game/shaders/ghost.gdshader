shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform float sila = 1.0;
#include "mrak.gdshaderinc"
void fragment() { ALBEDO = vec3(0.25, 0.55, 0.9) * (0.10 + pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0) * 0.9) * sila * smoothstep(6.0, 25.0, -VERTEX.z);
	ALBEDO *= mrak(SCREEN_UV, length(VERTEX));
}
