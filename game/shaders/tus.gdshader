// Tušové obrysy: celoobrazovkový čtverec, čte hloubku a normály neprůhledných věcí.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;
#include "ton.gdshaderinc"
uniform sampler2D hloubka : hint_depth_texture, filter_nearest;
uniform sampler2D normaly : hint_normal_roughness_texture, filter_nearest;
uniform float tloustka = 1.5;
uniform vec3 b_tuse : source_color = vec3(.20, .12, .20);
void vertex() { POSITION = vec4(VERTEX.xy * 2., 1., 1.); }
float z(vec2 uv, mat4 ip) { vec4 v = ip * vec4(uv * 2. - 1., texture(hloubka, uv).r, 1.); return -v.z / v.w; }
// plocha bez normály nesmí dát dělení nulou, z něj by byla černá skvrna
vec3 smer(vec3 n) { n = n * 2. - 1.; return n / max(length(n), .01); }
void fragment() {
	vec2 px = 1. / VIEWPORT_SIZE; float k = VIEWPORT_SIZE.y / 1200.;
	float t = floor(TIME * 6.);
	vec4 v0 = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., texture(hloubka, SCREEN_UV).r, 1.); vec3 wp = (INV_VIEW_MATRIX * vec4(v0.xyz / v0.w, 1.)).xyz;
	vec2 wuv = vec2(wp.x + wp.y * .5, wp.z - wp.y * .5);
	vec3 s = textureLod(g_sum, wuv * .22 + vec2(fract(t * .37), fract(t * .61)) * .04, 0.).rgb;
	vec2 uv = SCREEN_UV + (s.rg - .5) * px * 2.6 * k;
	float w = tloustka * k * (.55 + .9 * s.r);
	vec2 o[4] = {vec2(1., 0.), vec2(0., 1.), vec2(.7, .7), vec2(.7, -.7)};
	float c = z(uv, INV_PROJECTION_MATRIX);
	float dd = 0., dn = 0.;
	for (int i = 0; i < 4; i++) {
		vec2 q = o[i] * px * w; float a = z(uv + q, INV_PROJECTION_MATRIX), b = z(uv - q, INV_PROJECTION_MATRIX);
		dd = max(dd, abs(a + b - 2. * c));
		vec4 na = texture(normaly, uv + q), nb = texture(normaly, uv - q);
		dn = max(dn, 1. - dot(smer(na.xyz), smer(nb.xyz)));
	}
	float e = smoothstep(.10, .30, dd) * .95; e = max(e, smoothstep(.42, .9, dn) * .60);
	float f = mlha(wp); vec4 ik = inkoust(wp); float m = ik.x;
	ALBEDO = mix(vec3(.10, .07, .16), b_tuse, m);
	ALPHA = clamp(e, 0., 1.) * (1. - f) * (c > 200. ? 0. : 1.) * mix(.75, .92, s.g) * ik.y;
}
