shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Výtok prstencového motoru: dvě soustředné slupky se svitem podél proudu a rázovými uzly.
uniform float sila = 0.0;  // tah 0..1
uniform float hori = 0.0;  // posílení 0..1
uniform vec3 b1 = vec3(0.05, 0.55, 1.0); // barva u trysky, na konci a v jádru
uniform vec3 b2 = vec3(0.30, 0.28, 1.0);
uniform vec3 b3 = vec3(0.62, 0.95, 1.0);
uniform float jas = 1.0;   // podle expozice scény
varying float t;
varying float jadro;
float h1(float n) { return fract(sin(n * 91.7) * 43758.5); }
float sum(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); float n = i.x + i.y * 57.0; return mix(mix(h1(n), h1(n + 1.0), f.x), mix(h1(n + 57.0), h1(n + 58.0), f.x), f.y); }
void vertex() {
	t = UV.y;
	jadro = COLOR.r; // 1 vnitřní slupka
	float len = mix(1.6, 6.5, sila) * mix(1.0, 2.3, hori) * mix(1.0, 0.62, jadro);
	float r = mix(1.0, mix(0.30, 0.55, hori), pow(t, 0.8)) * (1.0 + 0.10 * hori * sin(t * 3.14159));
	VERTEX = vec3(VERTEX.xy * r, t * len);
	NORMAL = normalize(vec3(VERTEX.xy, 0.25));
}
#include "mrak.gdshaderinc"
void fragment() {
	float f = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.7);
	float a = UV.x * 6.28318;
	float proud = 0.55 + 0.75 * sum(vec2(cos(a) * 5.0 + sin(a) * 3.0 + 20.0, t * 5.0 - TIME * 17.0)) * sum(vec2(a * 6.0, t * 2.0 - TIME * 9.0));
	float uzly = 1.0 + hori * 1.1 * pow(0.5 + 0.5 * cos(t * 34.0 - 0.6), 5.0) * exp(-t * 2.2);
	float l = pow(1.0 - t, 1.7) * smoothstep(0.0, 0.05, t) * proud * uzly * f;
	vec3 c = mix(b1, b2, smoothstep(0.15, 0.9, t));
	c = mix(c, b3, jadro * (1.0 - t) * 0.7);
	ALBEDO = c * l * mix(0.8, 6.5, sila) * mix(1.0, 1.7, hori) * jas;
	ALPHA = mrak(SCREEN_UV, length(VERTEX));
}
