shader_type spatial;
render_mode skip_vertex_transform, unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Poziční světla letadel: vrchol nese polohu světla, UV roh plošky, UV2.x druh (0 stálé, 1 záblesk, 2 maják).
uniform float t0 = 0.0;
uniform float size = 0.075;
uniform float jas = 2.0;
varying vec2 q;
varying flat vec3 col;
void vertex() {
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = max(-v.z, 0.1), px = d * 2.0 / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]));
	float R = max(size, px * 1.3), f = fract(TIME * 0.9 + t0), I = 1.0;
	if (UV2.x > 1.5) I = 0.05 + 1.3 * exp(-abs(fract(f + 0.5) - 0.5) * 26.0);
	else if (UV2.x > 0.5) I = step(f, 0.035) + step(abs(f - 0.12), 0.0175);
	I *= UV2.x > 0.5 && UV2.x < 1.5 ? jas * 3.0 : jas;
	I *= clamp(size * size / (R * R) * 14.0, 0.0, 1.0);
	q = UV * 3.2;
	v.xy += q * R;
	v *= 1.0 - min(0.5 / d, 0.1); // světlo sedí na povrchu, plocha se do něj nesmí zaříznout
	col = COLOR.rgb * I;
	VERTEX = v; NORMAL = vec3(0.0, 0.0, 1.0);
}
#include "mrak.gdshaderinc"
void fragment() {
	float r = dot(q, q);
	ALBEDO = col * (exp(-r * 2.4) + 0.03 * max(1.0 - r / 10.0, 0.0));
	ALPHA = 1.0;
	ALPHA *= mrak(SCREEN_UV, length(VERTEX));
}
