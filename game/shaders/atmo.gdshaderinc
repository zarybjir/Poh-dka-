// Jednonásobný rozptyl v atmosféře s analytickou optickou hloubkou (metry).
const vec3 BR = vec3(5.8e-6, 13.6e-6, 33.1e-6);
const vec3 BO = vec3(0.65e-6, 1.88e-6, 0.085e-6);
const float HR = 8000.0;
const float HM = 1400.0;
const float RE = 6371000.0;

float chapman(float x, float mu) {
	// přibližná relativní vzdušná hmota pro sklon mu
	float c = sqrt(1.5707963 * x);
	if (mu >= 0.0) return c / ((c - 1.0) * mu + 1.0);
	float s = sqrt(max(0.0, 1.0 - mu * mu));
	return min(2.0 * c * exp(min(x - x * s, 30.0)) * sqrt(max(s, 0.001)) - c / ((c - 1.0) * (-mu) + 1.0), 1e4);
}
vec3 sun_trans(float h, float mu, float bm) {
	h = max(h, 0.0);
	float r = HR * exp(-h / HR) * chapman((RE + h) / HR, mu);
	float m = HM * exp(-h / HM) * chapman((RE + h) / HM, mu);
	return exp(-(BR + BO) * r - vec3(bm * 1.1) * m);
}
float ph_r(float c) { return 0.0596831 * (1.0 + c * c); }
float ph_m(float c, float g) { float g2 = g * g; return 0.0795775 * (1.0 - g2) / pow(max(1.0 + g2 - 2.0 * g * c, 1e-4), 1.5); }

// radiance oblohy; e = irradiance slunce, bm = Mie u země
vec3 sky_radiance(float h0, vec3 d, vec3 s, vec3 e, float bm, float maxd, int steps) {
	float mu = d.y;
	// délka paprsku do 60 km výšky
	float r0 = RE + h0, rt = RE + 70000.0;
	float b = r0 * mu;
	float t1 = -b + sqrt(max(b * b - r0 * r0 + rt * rt, 0.0));
	float disc = b * b - r0 * r0 + RE * RE;
	if (mu < 0.0 && disc > 0.0) t1 = -b - sqrt(disc);
	t1 = min(t1, maxd);
	float c = dot(d, s);
	float pr = ph_r(c), pm = ph_m(c, 0.76) * 0.9 + ph_m(c, 0.2) * 0.1;
	vec3 od = vec3(0.0), L = vec3(0.0);
	float tp = 0.0;
	for (int i = 0; i < steps; i++) {
		float f = (float(i) + 1.0) / float(steps);
		float t = t1 * f * f;
		float dt = t - tp;
		float tm = (t + tp) * 0.5;
		tp = t;
		float h = max(sqrt(r0 * r0 + tm * tm + 2.0 * r0 * tm * mu) - RE, 0.0);
		vec3 up = normalize(vec3(0.0, r0, 0.0) + d * tm);
		float dr = exp(-h / HR), dm = exp(-h / HM);
		vec3 ex = (BR * dr + BO * dr + vec3(bm * 1.1) * dm) * dt;
		vec3 T = exp(-(od + ex * 0.5));
		od += ex;
		vec3 st = sun_trans(h, dot(up, s), bm);
		// vícenásobný rozptyl přibližně
		vec3 ms = (BR * dr + vec3(bm) * dm) * 0.0795775 * 0.55 * sun_trans(h, max(dot(up, s), 0.0) * 0.8 + 0.2, bm) * smoothstep(-0.12, 0.25, dot(up, s));
		L += T * ((BR * dr * pr + vec3(bm) * dm * pm) * st + ms) * dt;
	}
	return L * e;
}
