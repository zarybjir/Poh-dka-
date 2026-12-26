// Tušové obrysy pro mobil: jen z hloubky, mobilní vykreslovač normály nemá.
// Celoobrazovkový čtverec, jinak stejný jako tus.gdshader.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;
#include "ton.gdshaderinc"
uniform sampler2D hloubka : hint_depth_texture, filter_nearest;
uniform float tloustka = 1.5;
uniform vec3 b_tuse : source_color = vec3(.20, .12, .20);
void vertex() { POSITION = vec4(VERTEX.xy * 2., 1., 1.); }
float z(vec2 uv, vec3 ip) { return -ip.x / (ip.y * texture(hloubka, uv).r + ip.z); }
void fragment() {
	vec2 px = 1. / VIEWPORT_SIZE; float k = VIEWPORT_SIZE.y / 1200.;
	float t = floor(TIME * 6.);
	vec4 v0 = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., texture(hloubka, SCREEN_UV).r, 1.); vec3 wp = (INV_VIEW_MATRIX * vec4(v0.xyz / v0.w, 1.)).xyz;
	vec2 wuv = vec2(wp.x + wp.y * .5, wp.z - wp.y * .5);
	vec3 s = textureLod(g_sum, wuv * .22 + vec2(fract(t * .37), fract(t * .61)) * .04, 0.).rgb;
	vec2 uv = SCREEN_UV + (s.rg - .5) * px * 2.6 * k;
	float w = tloustka * k * (.55 + .9 * s.r);
	vec2 o[4] = {vec2(1., 0.), vec2(0., 1.), vec2(.7, .7), vec2(.7, -.7)};
	vec3 ip = vec3(INV_PROJECTION_MATRIX[3].z, INV_PROJECTION_MATRIX[2].w, INV_PROJECTION_MATRIX[3].w); float c = z(uv, ip); if (c > 200.) discard;
	float dd = 0.;
	for (int i = 0; i < 4; i++) {
		vec2 q = o[i] * px * w; float a = z(uv + q, ip), b = z(uv - q, ip);
		dd = max(dd, abs(a + b - 2. * c));
	}
	if (dd < .105) discard;
	float e = smoothstep(.10, .30, dd) * .95;
	float f = mlha(wp); vec4 ik = inkoust(wp); float m = ik.x;
	ALBEDO = mix(vec3(.10, .07, .16), b_tuse, m);
	ALPHA = clamp(e, 0., 1.) * (1. - f) * mix(.75, .92, s.g) * ik.y;
}
