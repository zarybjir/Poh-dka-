shader_type spatial;
render_mode cull_back;
// Stěny jeskyně: snímky skály ze tří směrů, mokré plochy, náteky a led. Leží mimo krajinu, slunce ani obloha sem nedosáhnou.
#include "terrain_common.gdshaderinc"
uniform float prusvit = 0.0;
#define TRANSLUCENCY prusvit
#include "lit_light.gdshaderinc"
uniform sampler2DArray t_sk_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray t_sk_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray t_det_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray t_det_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sk_mean[2];
uniform int druh = 0;        // 0 krápníková, 1 štola, 2 led
uniform vec3 denni = vec3(0.0); // světlo dne u východu
uniform float wtime = 0.0;
varying vec3 lpos;
varying vec3 nor;
const vec3 LU = vec3(0.3, 0.6, 0.1);
void vertex() { lpos = VERTEX; nor = NORMAL; }
float sum3(vec3 p) { return vnoise(p.xz + p.y * 0.71) * 0.5 + vnoise(p.xy * 1.03 - p.z * 0.63 + 7.0) * 0.5; }
uniform float led_svit = 1.0;
// Vyduté prohlubně: xyz směr ke středu nejbližší, w poměrná vzdálenost (1 = hrana mezi dvěma)
vec4 prohlubne(vec3 p) {
	vec3 b = floor(p - 0.5); float d1 = 9.0, d2 = 9.0; vec3 k = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		vec3 c = b + vec3(float(i & 1), float((i >> 1) & 1), float(i >> 2));
		vec3 h = vec3(hash12(c.xy + c.z * 17.3), hash12(c.yz + c.x * 31.7 + 5.0), hash12(c.zx + c.y * 11.9 + 9.0));
		vec3 q = c + 0.5 + (h - 0.5) * 0.7 - p; float d = dot(q, q);
		if (d < d1) { d2 = d1; d1 = d; k = q; } else if (d < d2) d2 = d;
	}
	d1 = sqrt(d1); d2 = sqrt(d2);
	return vec4(-k, clamp(d1 / max(d2, 0.001), 0.0, 1.0));
}
void fragment() {
	vec3 n = normalize(nor);
	vec3 w = pow(abs(n), vec3(5.0)); w /= w.x + w.y + w.z;
	float vr = druh == 1 ? 0.0 : 1.0;
	float m = druh == 1 ? 3.4 : 4.6;
	vec3 o = lpos / m;
	vec4 t = w.x * texture(t_sk_a, vec3(o.zy, vr)) + w.y * texture(t_sk_a, vec3(o.xz, vr)) + w.z * texture(t_sk_a, vec3(o.xy, vr));
	vec4 bx = texture(t_sk_n, vec3(o.zy, vr)), by = texture(t_sk_n, vec3(o.xz, vr)), bz = texture(t_sk_n, vec3(o.xy, vr));
	vec2 qx = bx.rg * 2.0 - 1.0, qy = by.rg * 2.0 - 1.0, qz = bz.rg * 2.0 - 1.0;
	vec3 rel = w.x * vec3(0.0, qx.y, qx.x) + w.y * vec3(qy.x, 0.0, qy.y) + w.z * vec3(qz.x, qz.y, 0.0);
	float dut = w.x * bx.a + w.y * by.a + w.z * bz.a;
	float kr = clamp(dot(t.rgb, LU) / dot(sk_mean[int(vr)], LU), 0.25, 2.0);
	float v1 = sum3(lpos * 0.55), v2 = sum3(lpos * 1.9 + 3.0), v3 = sum3(lpos * 6.5 + 9.0);
	float ao = UV.x;
	float zem = smoothstep(0.45, 0.8, n.y);
	vec3 a; float dr = 0.72, sila = 0.9;
	vec3 led_n = vec3(0.0); float led_e = 0.0;
	if (druh == 2) {
		// starý led: hladké prohlubně vymleté proudícím vzduchem, hrany mezi nimi světlejší, v hloubce modrý
		vec3 lp = lpos + (vec3(v2, v1, v3) - 0.5) * vec3(0.5, 0.35, 0.5);
		vec4 s1 = prohlubne(lp * vec3(1.25, 1.55, 1.25)), s2 = prohlubne(lp * 3.1 + 7.0);
		float hrana = smoothstep(0.30, 0.95, s1.w) * 0.75 + smoothstep(0.35, 0.95, s2.w) * 0.25;
		float zak = smoothstep(0.35, 0.72, v1 * 0.75 + v3 * 0.25);
		a = mix(vec3(0.030, 0.135, 0.225), vec3(0.20, 0.42, 0.53), clamp(zak * 0.60 + hrana * 0.20, 0.0, 1.0));
		a = mix(a, vec3(0.62, 0.72, 0.77), smoothstep(0.80, 1.0, hrana) * 0.14);
		// vrstvy s popelem a hlínou a drobné bubliny
		float vrs = smoothstep(0.60, 0.80, vnoise(vec2(lpos.y * 3.2 + v1 * 5.0, v1 * 3.0))) * smoothstep(0.45, 0.65, v2);
		a *= mix(1.0, 0.42, vrs);
		a = mix(a, vec3(0.70, 0.78, 0.82), smoothstep(0.80, 0.95, v3) * 0.25);
		dr = mix(0.10, 0.34, zak); sila = 0.10;
		led_n = -(s1.xyz * 0.55 + s2.xyz * 0.22);
		led_e = (1.0 - hrana * 0.5) * (1.0 - vrs * 0.7);
		// na podlaze přimrzlý sníh a jinovatka
		float sn = zem * smoothstep(0.30, 0.62, v2 * 0.55 + v3 * 0.45 + 0.08);
		a = mix(a, vec3(0.52, 0.60, 0.68) * (0.82 + 0.30 * v3), sn); dr = mix(dr, 0.82, sn);
		led_n *= 1.0 - sn * 0.75; led_e *= 1.0 - sn;
		kr = mix(1.0, kr, 0.10 + 0.15 * sn); dut = mix(1.0, dut, 0.15);
	} else {
		if (druh == 0) {
			// vápenec se světlými a okrovými náteky, stékají svisle
			float nat = vnoise(vec2((lpos.x + lpos.z) * 2.3, lpos.y * 0.35 + v1 * 2.0)) * (1.0 - abs(n.y) * 0.6);
			a = mix(vec3(0.27, 0.245, 0.21), vec3(0.47, 0.42, 0.345), smoothstep(0.3, 0.75, v1));
			a = mix(a, vec3(0.40, 0.25, 0.135), smoothstep(0.58, 0.88, nat) * 0.6);
			a = mix(a, vec3(0.66, 0.62, 0.54), smoothstep(0.62, 0.82, v2) * 0.55);
			kr = mix(kr, 1.0, 0.30); sila = 0.62;
		} else {
			// ražba v šedé skále, rezavé průsaky a prach
			a = mix(vec3(0.105, 0.10, 0.097), vec3(0.20, 0.185, 0.165), smoothstep(0.25, 0.8, v1));
			a = mix(a, vec3(0.24, 0.115, 0.045), smoothstep(0.64, 0.86, v2) * 0.6);
			sila = 1.1;
		}
		float mok = smoothstep(0.50, 0.68, v1 * 0.55 + sum3(lpos * 0.23 + 11.0) * 0.45) * (druh == 1 ? 0.6 : 1.0);
		a *= mix(1.0, 0.62, mok); dr = mix(0.80, 0.20, mok * (0.6 + 0.4 * v3));
	}
	a *= kr * mix(0.35, 1.0, dut);
	if (druh != 2) {
		// na podlaze hlína a drobná suť
		vec3 z1 = texture(t_det_a, vec3(lpos.xz / 2.6, 8.0)).rgb, z2 = texture(t_det_a, vec3(lpos.xz / 3.1, 1.0)).rgb;
		vec4 zn = texture(t_det_n, vec3(lpos.xz / 2.6, 8.0)), sn = texture(t_det_n, vec3(lpos.xz / 3.1, 1.0));
		float su = smoothstep(0.42, 0.60, v2 * 0.6 + v1 * 0.4 + (dot(z2, LU) - 0.25) * 0.5);
		vec3 zc = mix(z1 * vec3(0.95, 0.80, 0.66), z2 * vec3(0.62, 0.57, 0.50), su) * (druh == 1 ? 0.75 : 1.0);
		float k = zem * smoothstep(0.25, 0.55, v2 * 0.5 + 0.35);
		a = mix(a, zc, k);
		vec2 zq = mix(zn.rg, sn.rg, su) * 2.0 - 1.0;
		rel = mix(rel, vec3(zq.x, 0.0, zq.y), k); dr = mix(dr, mix(0.88, 0.45, smoothstep(0.55, 0.7, v1)), k);
	}
	a *= mix(0.30, 1.0, smoothstep(0.0, 0.85, ao));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + rel * sila + led_n), 0.0)).xyz);
	ALBEDO = a;
	ROUGHNESS = clamp(dr, 0.08, 1.0);
	AO = ao;
	float den = smoothstep(17.0, -1.0, lpos.z) * smoothstep(19.0, 0.0, length(lpos));
	EMISSION = a * denni * den * den * (0.35 + 0.65 * clamp(-n.z * 0.7 + 0.5, 0.0, 1.0)) * ao;
	// led světlo propouští dál, stíny v něm proto nejsou černé
	EMISSION += vec3(0.010, 0.055, 0.085) * led_e * led_svit * exp(-length(VERTEX) / 9.0) * mix(0.35, 1.0, ao);
	v_sun = 0.0;
}
