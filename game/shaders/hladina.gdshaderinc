// Společné pro vodu v krajině i ve městě; vyžaduje t_foam a wtime
// Letadlová loď v odrazu: xz a kurz (cos, sin)
uniform vec4 lod_a = vec4(0.0);
uniform float lod_on = 0.0;
// Paprsek od hladiny proti trupu a nástavbě: x = vzdálenost (záporná mimo), yzw = normála
vec4 lod_odraz(vec2 p, vec3 r) {
	vec2 d = p - lod_a.xy;
	mat2 m = mat2(vec2(lod_a.z, -lod_a.w), vec2(lod_a.w, lod_a.z)); // svět -> loď
	vec3 o = vec3(m * d, 0.0).xzy, q = vec3(m * r.xz, r.y).xzy;
	vec4 best = vec4(-1.0);
	for (int i = 0; i < 3; i++) {
		vec3 c = i == 0 ? vec3(0.0, 6.0, 5.0) : (i == 1 ? vec3(-2.0, 13.0, -5.0) : vec3(24.6, 27.0, -5.0));
		vec3 e = i == 0 ? vec3(17.0, 7.0, 125.0) : (i == 1 ? vec3(31.0, 4.2, 130.0) : vec3(5.5, 11.0, 21.0));
		vec3 iq = 1.0 / (q + vec3(1e-5)), n = iq * (o - c), k = abs(iq) * e, t1 = -n - k, t2 = -n + k;
		float a = max(max(t1.x, t1.y), t1.z), b = min(min(t2.x, t2.y), t2.z);
		if (a > b || a < 0.0 || (best.x > 0.0 && a > best.x)) continue;
		vec3 nn = -sign(q) * step(t1.yzx, t1.xyz) * step(t1.zxy, t1.xyz);
		best = vec4(a, vec3(nn.xz * m, nn.y).xzy);
	}
	return best;
}
// Stopa nízko letícího letadla na hladině: x, z, směr; síla
uniform vec4 stopa_a = vec4(0.0);
uniform vec4 stopa_b = vec4(0.0);
uniform vec2 stopa_k = vec2(0.0);
vec3 stopa(vec2 p, vec4 s, float k) { // sklon vlnek a pěna
	if (k <= 0.0) return vec3(0.0);
	vec2 d = p - s.xy, dir = s.zw, side = vec2(-dir.y, dir.x);
	float u = -dot(d, dir), v = dot(d, side);
	if (u < -14.0 || u > 420.0) return vec3(0.0);
	float w0 = 5.0 + max(u, 0.0) * 0.16, x = abs(v) / w0;
	if (x > 2.2) return vec3(0.0);
	float life = exp(-max(u, 0.0) / 130.0) * smoothstep(-14.0, 4.0, u) * k;
	float ring = exp(-pow((x - 1.0) * 3.2, 2.0)), core = exp(-x * x * 2.5);
	float ph = (abs(v) - u * 0.05) * 1.9 - wtime * 9.0;
	vec2 g = side * sign(v) * cos(ph) * (ring + 0.5 * core) * 0.34 * life;
	float n = texture(t_foam, p / 9.0 + vec2(0.0, wtime * 0.05)).r;
	return vec3(g, clamp((core * 0.85 * exp(-max(u, 0.0) / 60.0) + ring * 0.75) * smoothstep(0.34, 0.72, n + 0.18 * life) * life * 1.5, 0.0, 0.9));
}

// Letoun na plovácích: x, z a směr přídě; stín a drobné vlnky u boků
uniform vec4 plov_a = vec4(0.0, 0.0, 0.0, -1.0);
uniform float plov_on = 0.0;
vec3 plovaky(vec2 p) {
	vec2 d = p - plov_a.xy, dir = plov_a.zw;
	float u = dot(d, dir), v = abs(dot(d, vec2(-dir.y, dir.x)));
	if (abs(u) > 9.0 || v > 9.0) return vec3(0.0);
	float bok = length(vec2(max(abs(v - 1.51) - 0.30, 0.0), max(abs(u + 0.25) - 3.2, 0.0)));
	float t = 0.80 * exp(-bok * 5.0) + 0.30 * smoothstep(1.9, 0.6, v) * smoothstep(4.6, 2.6, abs(u + 0.4));
	vec2 g = normalize(d + 1e-4) * sin(bok * 8.0 - wtime * 3.4) * 0.05 * exp(-bok * 1.1);
	return vec3(g, min(t, 0.85)) * plov_on;
}
// Kruhy na hladině: x, z, doba vzniku (wtime), síla
uniform vec4 kruhy[10];
uniform int kruhu = 0;
vec2 krouzky(vec2 p) {
	vec2 g = vec2(0.0);
	for (int i = 0; i < kruhu; i++) {
		vec2 d = p - kruhy[i].xy;
		float t = wtime - kruhy[i].z, s = kruhy[i].w, r = length(d), w = 0.16 + 0.10 * s + t * 0.05;
		if (t < 0.0 || t > 7.0 || r > 9.0) continue;
		float c = 0.15 + t * (0.55 + 0.12 * s), x = (r - c) / w;
		if (x > 3.0) continue;
		g += d / max(r, 0.02) * cos(x * 2.4) * exp(-x * x * (x > 0.0 ? 1.1 : 0.16)) * s * 0.42 / (1.0 + t * 1.3) * smoothstep(7.0, 4.0, t);
	}
	return g;
}
// Člun: x, z a směr přídě; rychlost, skluz, plyn
uniform vec4 clun_a = vec4(0.0, 0.0, 0.0, -1.0);
uniform vec4 clun_v = vec4(0.0);
uniform bool clun_on = false;
// Uvnitř člunu hladina ustoupí, aby vlna nezalila podlahu
float clun_dno(vec2 p) {
	vec2 d = p - clun_a.xy;
	return smoothstep(0.35, -0.25, max(abs(dot(d, vec2(-clun_a.w, clun_a.z))) - 0.80, abs(dot(d, clun_a.zw)) - 1.75));
}
vec3 clun(vec2 p, out float tma) { // sklon vlnek a pěna, tma = stín u boku
	vec2 d = p - clun_a.xy, dir = clun_a.zw, side = vec2(-dir.y, dir.x);
	float u = -dot(d, dir), v = dot(d, side), av = abs(v), sp = clun_v.x;
	tma = 0.0;
	if (u < -9.0 || u > 240.0 || av > 75.0) return vec3(0.0);
	float bok = max(av - 0.80, abs(u) - 1.75);
	tma = 0.55 * smoothstep(0.55, 0.0, bok);
	vec2 g = vec2(0.0);
	float f = 0.0;
	if (sp > 0.25) {
		// šípová vlna: hřebeny pod úhlem 19 stupňů a příčné vlny mezi nimi
		float k = clamp(sp / 5.0, 0.0, 1.0), un = max(u + 1.6, 0.0), hr = 0.45 + un * mix(0.42, 0.26, clun_v.y);
		float x = (av - hr) / (0.22 + un * 0.045), life = exp(-un / (7.0 + 46.0 * k));
		g += side * sign(v) * cos(x * 2.6) * exp(-x * x * 0.55) * 0.62 * k * life;
		float lam = max(0.64 * sp * sp, 0.5);
		if (av < hr) g += dir * cos(un * 6.283 / lam) * 0.16 * k * life * smoothstep(0.0, 1.5, un);
		float n = texture(t_foam, p / 3.1 + vec2(wtime * 0.03)).r;
		float jadro = exp(-pow(v / (0.35 + un * 0.05), 2.0)) * smoothstep(1.2, 2.2, u) * exp(-max(u - 1.6, 0.0) / (3.0 + 42.0 * k));
		f = jadro * clun_v.z * smoothstep(0.30, 0.70, n + 0.25 * jadro) + exp(-x * x * 2.0) * k * life * smoothstep(0.45, 0.8, n) * 0.7 * clun_v.y;
	}
	// drobné vlnky od pohupujícího se boku
	if (bok > 0.0 && bok < 3.0) g += normalize(d + 1e-4) * sin(bok * 9.0 - wtime * 4.0) * 0.045 * exp(-bok * 1.3);
	return vec3(g, clamp(f, 0.0, 0.95));
}
