// Odrazy blízkých světel na vodě: lodě, letadla. Lesk se rozloží podle sklonu vln, takže se světlo na hladině samo protáhne a rozbije.
uniform vec4 lampy[12];   // místo ve světě, svítivost
uniform vec4 lampy_b[12]; // barva, dosah
uniform int lamp_n = 0;
vec3 lampy_odraz(vec3 p, vec3 v, vec2 sl, float sig) {
	vec3 o = vec3(0.0);
	float s2 = 2.0 * sig * sig, vy = max(-v.y, 0.05);
	for (int i = 0; i < lamp_n; i++) {
		vec3 d = lampy[i].xyz - p;
		float r2 = dot(d, d);
		if (d.y <= 0.0 || r2 > lampy_b[i].w * lampy_b[i].w) continue;
		vec3 l = d / sqrt(r2), h = normalize(l - v);
		if (h.y < 0.1) continue;
		vec2 e = h.xz / h.y - sl;
		float k = dot(e, e) / s2;
		if (k > 12.0) continue;
		float f = 0.02 + 0.98 * pow(1.0 - clamp(dot(l, h), 0.0, 1.0), 5.0), h2 = h.y * h.y;
		float okraj = 1.0 - smoothstep(0.6, 1.0, sqrt(r2) / lampy_b[i].w);
		o += lampy_b[i].rgb * (lampy[i].w * exp(-k) * f * okraj / (PI * s2 * h2 * h2 * 4.0 * vy * (r2 + 4.0)));
	}
	return o / (1.0 + 0.8 * max(o.r, max(o.g, o.b)));
}
