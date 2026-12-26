// Provoz: poloha aut je dána jen časem a číslem úseku, takže modely zblízka i kresba z dálky sedí na sebe.
struct Provoz { vec3 col; float cov; vec3 light; vec3 beam; };
vec3 car_col(float r) {
	if (ny > 0.5 && r < 0.16) return vec3(0.78, 0.42, 0.02);   // taxi
	if (r < 0.42) return vec3(0.62, 0.62, 0.61);
	if (r < 0.62) return vec3(0.03, 0.03, 0.033);
	if (r < 0.78) return vec3(0.25, 0.26, 0.28);
	if (r < 0.86) return vec3(0.24, 0.025, 0.025);
	if (r < 0.94) return vec3(0.035, 0.065, 0.15);
	return vec3(0.40, 0.35, 0.26);
}
// střední rozestup aut v pruhu
float gap(bool mot, float lanes, uint seed) { return (mot ? 34.0 : (lanes > 1.5 ? 26.0 : 48.0)) * (0.75 + 0.7 * uf(seed + 3u)); }
Provoz provoz(float s, float y, float w, float L, uint seed, float lanes, float speed, bool one, bool mot, bool park, float px, float ps, vec3 V) {
	Provoz r; r.col = vec3(0.1); r.cov = 0.0; r.light = vec3(0.0); r.beam = vec3(0.0);
	if (w < 3.0) return r;
	float drive = w - (park ? 2.2 : (mot ? 1.2 : 0.5)), tot = one ? lanes : lanes * 2.0, lw = 2.0 * drive / tot;
	if (park && abs(y) > drive) {
		// zaparkovaná auta
		float k = floor(s / 6.1), h = uf(uint(int(k) + 4096) * 31u + seed * 7u + (y > 0.0 ? 991u : 0u));
		vec2 q = vec2((fract(s / 6.1) - 0.5) * 6.1, abs(y) - w + 1.15);
		float c = smoothstep(2.35 + ps, 2.35 - ps, abs(q.x)) * smoothstep(0.95 + px, 0.95 - px, abs(q.y)) * step(h, 0.72);
		vec3 cc = car_col(fract(h * 7.31));
		r.col = mix(cc, vec3(0.03, 0.035, 0.04), smoothstep(1.1, 0.9, abs(q.x + 0.1)) * step(0.62, abs(q.x + 0.1)) + step(0.62, abs(q.y)) * step(abs(q.x), 0.9));
		r.cov = c;
		return r;
	}
	float li = clamp(floor((y + drive) / lw), 0.0, tot - 1.0), dir = one || li >= lanes ? 1.0 : -1.0;
	if (ny < 0.5 || !one) dir = one ? 1.0 : (li >= lanes ? 1.0 : -1.0);
	float g = gap(mot, lanes, seed), v = speed * (0.85 + 0.3 * uf(seed + uint(li) * 17u));
	float ph = (s * dir - v * wtime) / g, k = floor(ph);
	uint h = uhash(uint(int(k) + 70000) * 131u + seed * 13u + uint(li) * 977u);
	float r0 = float(h & 1023u) / 1023.0, r1 = float((h >> 10u) & 1023u) / 1023.0;
	float pres = step(r0, mix(0.72, 0.55, noc)), off = 0.25 + 0.5 * r1;
	vec2 q = vec2((ph - k - off) * g, y - (-drive + (li + 0.5) * lw)); // x: podél jízdy, auto je 4,6 m
	float hl = 2.35;
	float c = smoothstep(hl + ps, hl - ps, abs(q.x)) * smoothstep(0.95 + px, 0.95 - px, abs(q.y)) * pres;
	c *= min(1.0, 4.6 / ps) * min(1.0, 1.9 / px);
	vec3 cc = car_col(float((h >> 20u) & 1023u) / 1023.0);
	r.col = mix(cc, vec3(0.03, 0.035, 0.04), smoothstep(1.15, 1.0, abs(q.x + 0.15)) * step(0.65, abs(q.x + 0.15)) * step(px, 0.8));
	r.cov = c;
	// světla: vpředu bílá, vzadu červená; z dálky se slijí do proudů
	float ds = max(ps, 0.5), dy = max(px, 0.35);
	vec2 a = vec2(q.x - hl, abs(q.y) - 0.65), b = vec2(q.x + hl, abs(q.y) - 0.68);
	float toward = clamp(0.35 + 0.65 * dot(vec2(dir, 0.0), vec2(1.0, 0.0)), 0.0, 1.0);
	float I = 0.22 / (ds * dy);
	r.light = pres * (vec3(1.0, 0.94, 0.82) * 9.0 * exp(-(a.x * a.x) / (ds * ds) - (a.y * a.y) / (dy * dy)) + vec3(1.0, 0.05, 0.02) * 3.2 * exp(-(b.x * b.x) / (ds * ds) - (b.y * b.y) / (dy * dy))) * min(I * 1.4, 1.0);
	// osvícená vozovka před autem
	float f = q.x - hl;
	r.beam = pres * vec3(1.0, 0.94, 0.82) * 2.6 * smoothstep(0.0, 1.5, f) * exp(-f / 9.0) * exp(-q.y * q.y / (1.2 + 0.25 * max(f, 0.0)));
	return r;
}
