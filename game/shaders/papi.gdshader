shader_type spatial;
render_mode skip_vertex_transform, unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Sestupová světla: vrchol nese polohu světla, UV roh plošky, UV2.x mezní úhel ve stupních (nad ním bílá, pod ním červená),
// UV2.y druh: 0 PAPI, 1 zelená příčka, 2 oranžová koule optického systému lodi, 3 postranní a prahová světla (barva vrcholu).
uniform vec3 smer = vec3(0.0, 0.0, -1.0); // směr přistání
uniform float jas = 1.0;
uniform float dal = 0.0; // nejmenší jas na dálku, v noci
varying vec2 q;
varying flat vec3 col;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 to = CAMERA_POSITION_WORLD - w;
	float l = length(to), up = degrees(asin(clamp(to.y / max(l, 0.1), -1.0, 1.0)));
	float I = smoothstep(0.05, 0.35, dot(to / max(l, 0.1), -smer));
	vec3 c = COLOR.rgb;
	if (UV2.y < 0.5) c = mix(vec3(1.0, 0.03, 0.01), vec3(1.0, 0.93, 0.80), smoothstep(-0.03, 0.03, up - UV2.x));
	else if (UV2.y > 2.5) I = max(I, 0.35);
	else if (UV2.y > 1.5) {
		w.y += clamp((up - 3.5) * 0.9, -1.6, 1.6); // koule stoupá a klesá podle výšky letadla
		c = up < 2.4 ? vec3(1.0, 0.05, 0.02) : vec3(1.0, 0.62, 0.12);
	}
	vec3 v = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	float d = max(-v.z, 0.1), px = d * 2.0 / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]));
	float size = UV2.y > 2.5 ? 0.05 : 0.16, R = max(size, px * (UV2.y < 0.5 ? 2.2 : 1.6));
	I *= clamp(size * size / (R * R) * (UV2.y > 2.5 ? 120.0 : 30.0), UV2.y < 0.5 ? max(dal, 0.4) : max(dal, 0.12), 1.0);
	q = UV * 3.0;
	v.xy += q * R;
	v *= 1.0 - min(0.6 / d, 0.1);
	col = c * I * jas * 5.0;
	VERTEX = v; NORMAL = vec3(0.0, 0.0, 1.0);
}
#include "mrak.gdshaderinc"
void fragment() {
	float r = dot(q, q);
	ALBEDO = col * (exp(-r * 2.4) + 0.03 * max(1.0 - r / 9.0, 0.0));
	ALPHA = 1.0;
	ALPHA *= mrak(SCREEN_UV, length(VERTEX));
}
