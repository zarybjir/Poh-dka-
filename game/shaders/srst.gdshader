shader_type spatial;
render_mode cull_back;
// Srst zvěře: na tělo je navlečeno několik průsvitných vrstev a každá nechá jen průřez chlupů.
// COLOR.rgb barva, COLOR.a délka chlupu / 0,1 m (0 = oko a čenich); CUSTOM0.xyz klidová poloha, CUSTOM0.w výška vrstvy; TANGENT směr česání
#define TRANSLUCENCY 0.3
#include "terrain_common.gdshaderinc"
#include "lit_light.gdshaderinc"
uniform vec3 amb_col = vec3(0.0);
uniform float hustota = 210.0;
uniform float wtime = 0.0;
uniform vec4 plast = vec4(1.0, 1.0, 1.0, 0.0); // barva jiné srsti a jak moc přebije původní
instance uniform float mokro = 0.0;
varying vec3 wpos;
varying vec4 ml;
varying vec3 kl;
varying float vr;
varying float dl;
void vertex() {
	vr = CUSTOM0.w;
	kl = CUSTOM0.xyz;
	dl = COLOR.a * 0.1;
	vec3 ces = TANGENT.xyz + vec3(0.0, -0.35, 0.0);
	float chum = sin(kl.x * 31.0 + kl.y * 17.0) * sin(kl.z * 23.0 - kl.y * 29.0);
	VERTEX += NORMAL * dl * vr * (0.62 + 0.14 * chum) + ces * dl * vr * vr * (0.75 + 0.25 * chum + 0.05 * sin(wtime * 2.3 + kl.z * 5.0));
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ml = IN_SHADOW_PASS ? vec4(0.0) : mountain_light(wpos, vec3(0.0, 1.0, 0.0));
}
float ha(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
void fragment() {
	// s dálkou se chlupy spojují do silnějších pramenů, aby na obrazovce nikdy nebyly tenčí než dva body
	float stopa = max(length(dFdx(kl)), length(dFdy(kl))) * hustota;
	float hrub = exp2(clamp(ceil(log2(max(stopa, 0.001) / 0.42)), 0.0, 3.0));
	vec3 q = kl * hustota / hrub;
	// dlouhá srst má silnější prameny
	q *= mix(1.25, 0.62, smoothstep(0.012, 0.06, dl));
	vec3 c = floor(q);
	float h = ha(c);
	float h2 = ha(c + 71.3);
	// z dálky jsou chlupy menší než bod obrazu: místo nich zbude hladká srst průměrné barvy
	float dal = smoothstep(0.45, 1.1, stopa / hrub);
	h = mix(h, 0.5, dal);
	h2 = mix(h2, 0.5, dal);
	if (vr > 0.0) {
		if (dl < 0.0012) discard;
		float v = 0.45 + 0.55 * h;
		float k = vr / v;
		vec3 o = fract(q) - 0.5 - (vec3(h2, fract(h2 * 7.3), fract(h2 * 13.7)) - 0.5) * 0.45;
		if (k > 1.0 || length(o) > mix(mix(0.74, 0.16, k * k), 9.0, dal)) discard;
	}
	float kor = mix(0.42, 1.12, sqrt(vr));
	kor = mix(kor, 0.86, dal);
	if (dl < 0.0012) kor = 1.0;
	vec3 a = COLOR.rgb * kor * mix(0.78, 1.24, h2);
	// podsada je světlejší a tmavý konec chlupu tlumí jednobarevnost
	a = mix(a, a * vec3(1.18, 1.08, 0.94), vr * h);
	// prameny a chomáče delší srsti drží kresbu i z dálky, kde jednotlivé chlupy splynou
	float pra = vnoise(vec2(kl.y * 11.0 + kl.x * 7.0, kl.z * 34.0 + kl.x * 23.0)) * 0.6 + vnoise(vec2(kl.y * 26.0 - kl.x * 15.0, kl.z * 71.0)) * 0.4;
	if (dl > 0.0012) a *= mix(1.0, 0.45 + 1.1 * pra, smoothstep(0.010, 0.045, dl) * mix(0.45, 0.85, dal));
	if (dl > 0.0012) a = mix(a, plast.rgb * (0.35 + 1.3 * dot(a, vec3(0.3, 0.6, 0.1)) + 0.25 * h), plast.a);
	ALBEDO = a * mix(1.0, 0.6, mokro);
	ROUGHNESS = COLOR.a < 0.002 ? 0.12 : (dl < 0.0012 ? 0.55 : mix(0.72, 0.42, mokro));
	SPECULAR = COLOR.a < 0.002 ? 0.6 : 0.25;
	float oc = mix(0.6, 1.0, vr) * mix(0.72, 1.0, clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0));
	if (dl < 0.0012) oc = 1.0;
	AO = oc * mix(0.55, 1.0, ml.w);
	EMISSION = ALBEDO * (ml.rgb + amb_col * 0.35 * oc * mix(0.4, 1.0, ml.w));
	v_sun = sun_vis(wpos) * cloud_shadow(wpos);
}
