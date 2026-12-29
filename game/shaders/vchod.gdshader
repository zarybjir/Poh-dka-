shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Pohled do chodby ze vchodu: plocha v ústí dopočítá stěny tunelu za sebou, takže do svahu není potřeba díra.
#include "terrain_common.gdshaderinc"
#include "lit_light.gdshaderinc"
uniform sampler2DArray t_sk_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sk_mean[2];
uniform vec3 amb_col = vec3(0.0);
uniform int druh = 0;
varying vec3 p0;
varying vec3 oko;
void vertex() { p0 = VERTEX; oko = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; }
void fragment() {
	vec3 d = normalize(p0 - oko); // dovnitř je -Z
	if (d.z > -0.02) discard;
	float a = druh == 1 ? 0.92 : 1.18 + 0.12 * sin(p0.y * 3.0), h = druh == 1 ? 2.02 : 2.35;
	// okraj ústí
	vec2 e = vec2(p0.x, p0.y - 0.9);
	float kraj = druh == 1 ? max(abs(p0.x) - a, p0.y - h) : (length(e / vec2(a, h - 0.9)) - 1.0) * 0.9 + (vnoise(p0.xy * 3.0) - 0.5) * 0.18;
	if (p0.y > 0.9 && kraj > 0.0 || abs(p0.x) > a) discard;
	float t = 1e3; vec3 n = vec3(0.0, 0.0, 1.0);
	if (d.y < 0.0) { t = -p0.y / d.y; n = vec3(0.0, 1.0, 0.0); }
	if (druh == 1) {
		float tx = ((d.x > 0.0 ? a : -a) - p0.x) / (abs(d.x) < 1e-4 ? 1e-4 : d.x), ty = d.y > 0.0 ? (h - p0.y) / d.y : 1e3;
		if (tx < t) { t = tx; n = vec3(-sign(d.x), 0.0, 0.0); }
		if (ty < t) { t = ty; n = vec3(0.0, -1.0, 0.0); }
	} else {
		vec2 r = vec2(a, h - 0.9), q = e / r, k = d.xy / r;
		float A = dot(k, k), B = dot(q, k), C = dot(q, q) - 1.0, D = max(B * B - A * C, 0.0), tt = (-B + sqrt(D)) / max(A, 1e-5);
		if (tt < t) { t = tt; vec2 z = e + d.xy * tt; n = normalize(vec3(-z / (r * r), 0.0)); }
	}
	vec3 p = p0 + d * max(t, 0.0);
	float hl = -p.z;
	vec3 o = p / 3.0; vec3 w = pow(abs(n), vec3(4.0)); w /= w.x + w.y + w.z;
	vec3 c = (w.x * textureGrad(t_sk_a, vec3(o.zy, 1.0), dFdx(p0.xy) / 3.0, dFdy(p0.xy) / 3.0) + w.y * textureGrad(t_sk_a, vec3(o.xz, 1.0), dFdx(p0.xy) / 3.0, dFdy(p0.xy) / 3.0) + w.z * textureGrad(t_sk_a, vec3(o.xy, 1.0), dFdx(p0.xy) / 3.0, dFdy(p0.xy) / 3.0)).rgb;
	c = c / dot(sk_mean[1], vec3(0.3, 0.6, 0.1)) * (druh == 2 ? vec3(0.22, 0.42, 0.52) : (druh == 1 ? vec3(0.13, 0.12, 0.11) : vec3(0.24, 0.20, 0.155)));
	float s = exp(-hl * 0.62) * (0.35 + 0.65 * max(n.y, 0.0) + 0.25 * abs(n.x));
	ALBEDO = vec3(0.0); ROUGHNESS = 1.0; SPECULAR = 0.0; AO = 0.0; RADIANCE = vec4(0.0, 0.0, 0.0, 1.0); IRRADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	EMISSION = c * amb_col * s * 0.75;
	v_sun = 0.0;
}
