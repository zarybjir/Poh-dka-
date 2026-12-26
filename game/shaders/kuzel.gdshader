shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Sražená pára kolem trupu při přechodu přes rychlost zvuku.
uniform float k = 0.0;
uniform float rozpeti = 1.0;
uniform vec3 svetlo = vec3(1.0);
varying float t;
float h1(float n) { return fract(sin(n * 91.7) * 43758.5); }
float sum(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); float n = i.x + i.y * 57.0; return mix(mix(h1(n), h1(n + 1.0), f.x), mix(h1(n + 57.0), h1(n + 58.0), f.x), f.y); }
void vertex() {
	t = UV.y;
	VERTEX.xy *= rozpeti;
	NORMAL = normalize(vec3(VERTEX.xy, -1.2));
}
#include "mrak.gdshaderinc"
void fragment() {
	float a = UV.x * 6.28318;
	float n = sum(vec2(cos(a), sin(a)) * 4.0 + vec2(TIME * 7.0, t * 6.0 - TIME * 21.0)) * 0.6 + sum(vec2(cos(a), sin(a)) * 11.0 - TIME * 13.0) * 0.4;
	float hrana = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = svetlo;
	ALPHA = clamp(smoothstep(0.0, 0.10, t) * pow(1.0 - t, 1.3) * (0.20 + 0.9 * n) * (0.45 + 0.8 * hrana) * k * 0.55, 0.0, 0.6) * mrak(SCREEN_UV, length(VERTEX));
}
