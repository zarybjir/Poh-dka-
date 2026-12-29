// Po dopadu se kruh rozbíhá po povrchu. Souřadnice zůstávají pevné ve světě.
// Okraj kruhu se vejde do buňky a při vzdálení zmizí před vznikem třpytu.
vec2 rain_rings(vec2 p, float time_s, float dist) {
	if (dist >= 85.0) return vec2(0.0);
	vec2 grid = p * 1.65;
	vec2 seed = hash22(floor(grid));
	vec2 delta = fract(grid) - 0.35 - seed * 0.30;
	float age = fract(time_s * 1.75 + seed.x * 17.0);
	float r = length(delta);
	float x = (r - age * 0.31) * 28.0;
	float envelope = smoothstep(0.0, 0.09, age) * (1.0 - age) * (1.0 - smoothstep(30.0, 85.0, dist));
	return delta / max(r, 0.01) * (x * exp(-x * x) * envelope * 0.18);
}
