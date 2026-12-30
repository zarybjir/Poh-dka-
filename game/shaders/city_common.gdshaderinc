// Společné pro budovy, silnice a světla měst.
#include "terrain_common.gdshaderinc"
uniform sampler2D t_glow : source_color, filter_linear, repeat_disable; // odmocnina ozáření ulic
uniform float noc = 0.0;           // 0 den, 1 noc
uniform float svit = 1.0;          // síla umělého světla v jednotkách hry
uniform float wtime = 0.0;
uniform float sh_max = 600.0;      // dosah podrobných stínů
uniform vec3 sky_amb = vec3(0.3, 0.4, 0.55);
uniform float view_k = 1.0;
const float TSPAN = 1536.0;
const float TPAD = 384.0;

uint uhash(uint x) { x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u; return x; }
float uf(uint x) { return float(uhash(x) >> 8u) / 16777216.0; }
uint h3(ivec3 c) { return uhash(uint(c.x) * 73856093u ^ uint(c.y) * 19349663u ^ uint(c.z) * 83492791u); }
float h13(ivec3 c) { return float(h3(c) >> 8u) / 16777216.0; }

// Světlo ulic dopadající do místa, s výškou nad zemí slábne
vec3 street_light(vec2 p) {
	vec3 g = texture(t_glow, p / NEAR_SIZE + 0.5).rgb; // textura je uložená jako odmocnina v sRGB
	g = mix(1.055 * pow(g, vec3(0.41667)) - 0.055, g * 12.92, lessThan(g, vec3(0.0031308)));
	g *= g * 15.0 * smoothstep(0.05, 0.27, max(g.r, g.g)); // mezi ulicemi je tma
	return g / (1.0 + 0.42 * max(g.r, g.g)) * svit;
}
// Otevřenost oblohy nad ulicí, s výškou roste
float canyon(vec3 wp, vec2 at, float y0) {
	float o = textureLod(t_gi, at / NEAR_SIZE + 0.5, 0.0).r;
	return mix(o, 1.0, clamp((wp.y - y0) / 70.0, 0.0, 1.0));
}
// Slunce: v dosahu podrobných stínů rozhodují ony, dál mapa stínů celého města
float city_sun(vec3 wp, vec2 at, float d) {
	float k = smoothstep(sh_max * 0.62, sh_max * 0.80, d);
	float v = cloud_shadow(wp);
	if (k <= 0.0) return v;
	float sh = textureLod(t_shadow, at / NEAR_SIZE + 0.5, 0.0).r;
	return v * mix(1.0, smoothstep(-5.0, 3.0, wp.y - sh), k);
}
