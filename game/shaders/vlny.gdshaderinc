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

// Rozladění: fáze každé vlny se po hladině pomalu posouvá jinak a vlny chodí ve skupinách. Bez toho se součet deseti vln
// na velké ploše opakuje jako tapeta. xy = posuny fáze, z = síla skupiny; táž čísla má scripts/vlny.gd.
vec3 vl_rozlad(vec2 p) {
	vec3 a = sin(vec3(dot(p, vec2(0.0121, 0.0163)) + 0.3, dot(p, vec2(-0.0274, 0.0187)) + 1.9, dot(p, vec2(0.0098, -0.0391)) + 4.1));
	vec3 b = sin(vec3(dot(p, vec2(-0.0148, 0.0129)) + 2.2, dot(p, vec2(0.0311, 0.0226)) + 0.7, dot(p, vec2(0.0367, -0.0143)) + 5.3));
	vec3 c = sin(vec3(dot(p, vec2(0.0207, 0.0119)) + 0.9 - wtime * 0.099484, dot(p, vec2(-0.0093, 0.0231)) + 3.4 - wtime * 0.050615, dot(p, vec2(0.0053, -0.0081)) + 1.1 + wtime * 0.020944));
	return vec3(a.x + a.y + a.z, b.x + b.y + b.z, c.x + c.y + c.z) / 3.0;
}
float vl_faze(int i, vec3 r) { float f = float(i); return (3.3 + 0.4 * f) * (cos(f * 2.4) * r.x + sin(f * 2.4) * r.y); }
// síla jednotlivé vlny kolísá, takže v každém místě převládá jiná
float vl_sila(int i, vec3 r) { float f = float(i) * 2.4 + 1.9; return max(1.0 + cos(f) * r.x + sin(f) * r.y, 0.15); }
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
	vec3 r = vl_rozlad(p);
	for (int i = 0; i < 10; i++) {
		vec4 q = vl_k[i];
		float f = smoothstep(2.5 * c, 5.0 * c, TAU / length(q.xy));
		if (f <= 0.0) break; // seřazené od nejdelší
		h += q.w * f * vl_sila(i, r) * (exp(VL_S * (sin(dot(q.xy, p) - q.z * wtime + vl_faze(i, r)) - 1.0)) - VL_POSUN);
	}
	return h * m * VL_ROZSAH * (1.0 + 0.45 * r.z);
}
// Jemné čeření po větru na hřbetech velkých vln: tři velikosti, každá natočená jinak, aby se kresba neopakovala. o = síla 0 až 1
vec2 vl_ceren(vec2 p, float o, float d) {
	vec2 a = mat2(vec2(0.825, 0.565), vec2(-0.565, 0.825)) * p, b = mat2(vec2(0.363, -0.932), vec2(0.932, 0.363)) * p, c = mat2(vec2(-0.682, 0.731), vec2(-0.731, -0.682)) * p;
	vec2 n = (texture(t_wn_a, (a - vec2(wtime * 0.95, 0.0)) / vec2(8.7, 11.3)).rg * 2.0 - 1.0) * mat2(vec2(0.825, 0.565), vec2(-0.565, 0.825)) * 0.085 * (1.0 - smoothstep(350.0, 1400.0, d));
	if (d < 420.0) n += (texture(t_wn_b, (b + vec2(0.0, wtime * 0.62)) / vec2(3.9, 3.1)).rg * 2.0 - 1.0) * mat2(vec2(0.363, -0.932), vec2(0.932, 0.363)) * 0.075 * (1.0 - smoothstep(120.0, 420.0, d));
	if (d < 110.0) n += (texture(t_wn_a, (c + vec2(wtime * 0.38, 0.0)) / vec2(1.3, 1.7)).rg * 2.0 - 1.0) * mat2(vec2(-0.682, 0.731), vec2(-0.731, -0.682)) * 0.060 * (1.0 - smoothstep(30.0, 110.0, d));
	return n * o * mix(1.0, 1.7, 1.0 - smoothstep(25.0, 160.0, d));
}
// Sklon hladiny xy, zdvih z; w = podíl sklonu, který je menší než bod obrazu a projeví se jen matnějším leskem
vec4 vl_plocha(vec2 p, float m, float bod) {
	vec4 o = vec4(0.0);
	vec3 r = vl_rozlad(p);
	for (int i = 0; i < 10; i++) {
		vec4 q = vl_k[i];
		float kk = length(q.xy), f = smoothstep(1.2 * bod, 4.0 * bod, TAU / kk);
		if (f <= 0.0) { o.w += q.w * kk; continue; } // menší než bod obrazu
		float th = dot(q.xy, p) - q.z * wtime + vl_faze(i, r);
		q.w *= vl_sila(i, r);
		float e = exp(VL_S * (sin(th) - 1.0)) * q.w;
		o.xy += q.xy * (e * VL_S * cos(th) * f);
		o.z += (e - VL_POSUN * q.w) * f;
		o.w += q.w * kk * (1.0 - f);
	}
	return o * m * VL_ROZSAH * (1.0 + 0.45 * r.z);
}
// Pěna na lámajících se hřebenech a pruhy pěny po větru; h = zdvih proti plné výšce vln, z = podíl plné výšky v místě
float vl_pena(vec2 p, float h, float m, float bod) {
	float b = vl_bourka * smoothstep(0.25, 0.75, m);
	if (b <= 0.0) return 0.0;
	vec2 r = vec2(dot(p, vl_smer), dot(p, vec2(-vl_smer.y, vl_smer.x)));
	float hr = texture(t_foam, (r + vec2(-wtime * 0.9, 0.0)) / vec2(9.0, 6.0)).r, jm = texture(t_foam, (r.yx + vec2(wtime * 0.2, 0.0)) / 2.7).r;
	float kus = smoothstep(0.30, 0.62, vnoise(r / vec2(31.0, 19.0) - vec2(wtime * 0.22, 0.0))); // láme se jen část hřebene
	// pěna se drží ve shlucích, kam zrovna dolehl poryv
	float poryv = smoothstep(0.34, 0.66, vnoise(p / 210.0 - vl_smer * wtime * 0.018) * 0.65 + vnoise(p / 83.0 - vl_smer * wtime * 0.03) * 0.35);
	float hreben = smoothstep(0.07, 0.38, h) * (0.35 + 0.65 * kus) * mix(0.30, 1.0, poryv);
	float n = mix(hr * 0.62 + jm * 0.38, 0.5, smoothstep(0.3, 2.5, bod));
	// na lomu souvislá bílá, níž po hřbetu vlny krajka
	float o = smoothstep(0.0, 0.35, hreben) * smoothstep(0.62 - 0.52 * hreben, 1.12 - 0.36 * hreben, n + 0.25 * hreben);
	// pruhy: tenké čáry pěny, které vítr táhne po hladině
	float pr = texture(t_foam, (r - vec2(wtime * 1.6, 0.0)) / vec2(58.0, 6.5)).r * smoothstep(0.35, 0.75, vnoise(r / vec2(150.0, 13.0)));
	o = max(o, 0.55 * smoothstep(0.34, 0.72, pr + (jm - 0.5) * 0.25 * (1.0 - smoothstep(0.2, 1.0, bod))));
	return clamp(o, 0.0, 1.0) * b * mix(1.0, 0.62, smoothstep(0.15, 1.2, bod));
}
