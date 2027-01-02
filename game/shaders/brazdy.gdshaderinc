// Brázdy lodí v provozu: šípová vlna, zpěněný pruh za zádí a pěna podél trupu. Vyžaduje t_foam a wtime.
uniform vec4 lode_a[6]; // x, z, směr přídě
uniform vec4 lode_b[6]; // rychlost, poloviční délka a šířka trupu, zesílení do dálky
uniform int lodi = 0;
vec3 brazdy(vec2 p) { // sklon vlnek a pěna
	vec3 o = vec3(0.0);
	for (int i = 0; i < lodi; i++) {
		vec2 d = p - lode_a[i].xy, dir = lode_a[i].zw, side = vec2(-dir.y, dir.x);
		float sp = lode_b[i].x, hl = lode_b[i].y, hw = lode_b[i].z, v = dot(d, side), av = abs(v), un = hl - dot(d, dir);
		float delka = 10.0 * hl + 34.0 * sp;
		if (un < -hw || un > delka || av > hw * 2.0 + un * 0.5 + 3.0) continue;
		float k = smoothstep(0.3, 6.0, sp) * lode_b[i].w, pos = max(un, 0.0), doba = 1.0 - smoothstep(0.55, 1.0, un / delka);
		// šípová vlna od přídě, za lodí se rozevírá pod úhlem 19 stupňů
		float hr = hw * 0.55 + pos * 0.34, sir = hw * 0.30 + 0.4 + pos * 0.035, x = (av - hr) / sir;
		float rameno = exp(-x * x) * doba * exp(-pos / (delka * 0.45));
		o.xy += side * sign(v) * cos(x * 2.3) * rameno * 0.34 * k;
		// příčné vlny mezi rameny
		float lam = max(0.64 * sp * sp, 2.0);
		if (av < hr) o.xy += dir * cos(pos * 6.2832 / lam) * 0.085 * k * doba * exp(-pos / (delka * 0.35)) * smoothstep(1.6 * hl, 2.3 * hl, un);
		float n = texture(t_foam, p / 7.0 + vec2(wtime * 0.02, 0.0)).r * 0.6 + texture(t_foam, p.yx / 2.9).r * 0.4;
		// zpěněný pruh za zádí: nejdřív souvislý, pak krajka a nakonec jen uhlazená voda
		float uz = un - 2.0 * hl, pruh = 0.0;
		if (uz > -2.0) {
			float j = v / (hw * 0.8 + uz * 0.030);
			pruh = exp(-j * j * 1.4) * smoothstep(-2.0, 2.5, uz) * doba * exp(-max(uz, 0.0) / (delka * 0.30)) * k;
			o.xy += (vec2(n, texture(t_foam, p / 5.3 + 0.4).r) - 0.3) * 0.16 * pruh;
		}
		// pěna podél trupu a na hřebeni příďové vlny
		float trup = exp(-max(av - hw, 0.0) / (0.5 + hw * 0.16)) * smoothstep(-hw * 0.5, hw * 0.4, un) * smoothstep(2.1 * hl, 1.6 * hl, un) * k;
		float pena = max(max(pruh, trup * 0.75), rameno * k * exp(-pos / (2.4 * hl)) * 0.9);
		o.z = max(o.z, pena * smoothstep(0.62 - 0.55 * pena, 1.0 - 0.45 * pena, n + 0.35 * pena));
	}
	return vec3(o.xy, min(o.z, 0.92));
}
