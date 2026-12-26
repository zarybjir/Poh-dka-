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
