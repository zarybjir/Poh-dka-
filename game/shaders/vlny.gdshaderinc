// Vlny na hladině, táž funkce jako ve scripts/vlny.gd; vyžaduje t_masks, NEAR_SIZE a wtime
uniform vec4 vl_k[10]; // vlnový vektor x, z, úhlová rychlost, výška
uniform float vl_vyska = 0.0;
uniform float vl_bourka = 0.0;
uniform vec2 vl_smer = vec2(1.0, 0.0);
uniform float vl_sit = 3.0;
uniform sampler2D t_vlny : filter_linear, repeat_disable;
const float VL_S = 1.2;
const float VL_POSUN = 0.4196;
const float VL_ROZSAH = 2.2;

// Podíl plné výšky vln v místě; sd = vzdálenost od břehu
float vl_misto(vec2 p, float sd) {
	float s = clamp(sd / 42.0, 0.0, 1.0);
	return s * (2.0 - s) * textureLod(t_vlny, p / NEAR_SIZE + 0.5, 0.0).r;
}
// Zdvih vrcholu sítě. Vlna, kterou síť v této vzdálenosti nestačí zobrazit, se vynechá a zůstane jen ve sklonu hladiny.
float vl_zdvih(vec2 p, float d, float lod) {
	float o = max(abs(p.x), abs(p.y));
	if (vl_vyska <= 0.0 || o >= 11700.0) return 0.0;
	float m = vl_misto(p, (textureLod(t_masks, p / NEAR_SIZE + 0.5, 0.0).b - 0.5) * 96.0) * (1.0 - smoothstep(11200.0, 11700.0, o));
	float c = max(vl_sit, d / (32.0 * lod)), h = 0.0;
	if (m <= 0.0) return 0.0;
	for (int i = 0; i < 10; i++) {
		vec4 q = vl_k[i];
		float f = smoothstep(2.5 * c, 5.0 * c, TAU / length(q.xy));
		if (f <= 0.0) break; // seřazené od nejdelší
		h += q.w * f * (exp(VL_S * (sin(dot(q.xy, p) - q.z * wtime) - 1.0)) - VL_POSUN);
	}
	return h * m * VL_ROZSAH;
}
// Sklon hladiny xy, zdvih z; w = podíl sklonu, který je menší než bod obrazu a projeví se jen matnějším leskem
vec4 vl_plocha(vec2 p, float m, float bod) {
	vec4 o = vec4(0.0);
	float vse = 0.0;
	for (int i = 0; i < 10; i++) {
		vec4 q = vl_k[i];
		float kk = length(q.xy), f = smoothstep(1.2 * bod, 4.0 * bod, TAU / kk);
		if (f <= 0.0) { o.w += q.w * kk; continue; } // menší než bod obrazu
		float th = dot(q.xy, p) - q.z * wtime;
		float e = exp(VL_S * (sin(th) - 1.0)) * q.w;
		o.xy += q.xy * (e * VL_S * cos(th) * f);
		o.z += (e - VL_POSUN * q.w) * f;
		o.w += q.w * kk * (1.0 - f);
	}
	return o * m * VL_ROZSAH;
}
// Pěna na lámajících se hřebenech a pruhy pěny po větru; h = zdvih proti plné výšce vln, z = podíl plné výšky v místě
float vl_pena(vec2 p, float h, float m, float bod) {
	float b = vl_bourka * smoothstep(0.25, 0.75, m);
	if (b <= 0.0) return 0.0;
	vec2 r = vec2(dot(p, vl_smer), dot(p, vec2(-vl_smer.y, vl_smer.x)));
	float hr = texture(t_foam, (r + vec2(-wtime * 0.9, 0.0)) / vec2(9.0, 6.0)).r, jm = texture(t_foam, (r.yx + vec2(wtime * 0.2, 0.0)) / 2.7).r;
	float kus = smoothstep(0.30, 0.62, vnoise(r / vec2(31.0, 19.0) - vec2(wtime * 0.22, 0.0))); // láme se jen část hřebene
	float hreben = smoothstep(0.07, 0.38, h) * (0.35 + 0.65 * kus);
	float n = mix(hr * 0.62 + jm * 0.38, 0.5, smoothstep(0.3, 2.5, bod));
	// na lomu souvislá bílá, níž po hřbetu vlny krajka
	float o = smoothstep(0.0, 0.35, hreben) * smoothstep(0.62 - 0.52 * hreben, 1.12 - 0.36 * hreben, n + 0.25 * hreben);
	// pruhy: tenké čáry pěny, které vítr táhne po hladině
	float pr = texture(t_foam, (r - vec2(wtime * 1.6, 0.0)) / vec2(58.0, 6.5)).r * smoothstep(0.35, 0.75, vnoise(r / vec2(150.0, 13.0)));
	o = max(o, 0.55 * smoothstep(0.34, 0.72, pr + (jm - 0.5) * 0.25 * (1.0 - smoothstep(0.2, 1.0, bod))));
	return clamp(o, 0.0, 1.0) * b * mix(1.0, 0.62, smoothstep(0.15, 1.2, bod));
}
