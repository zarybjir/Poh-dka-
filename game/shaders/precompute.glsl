#[versions]
f32 = "#define FMT rgba32f";
r32 = "#define FMT r32f";
u8 = "#define FMT rgba8";

#[compute]
#version 450
#VERSION_DEFINES
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(set = 0, binding = 0) uniform sampler2D near_h;
layout(set = 0, binding = 1) uniform sampler2D far_h;
layout(set = 0, binding = 2, FMT) uniform writeonly restrict image2D out_img;
layout(push_constant, std430) uniform P {
	vec4 sun;     // směr ke slunci
	vec2 range;   // min, rozsah
	float size;   // rozměr čtverce [m]
	float n;      // rozlišení výstupu
	int mode;     // 0 stín, 1 normála+AO, 2 min/max, 3 nepřímé světlo
	float row0;
	float city; float pad2;
} p;
float H(vec2 q) {
	vec2 a = abs(q);
	float m = max(a.x, a.y);
	float w = 1.0 - smoothstep(11600.0, 12200.0, m);
	float h = 0.0;
	if (w > 0.0) h += w * textureLod(near_h, q / 24576.0 + 0.5, 0.0).r;
	if (w < 1.0) h += (1.0 - w) * textureLod(far_h, q / 98304.0 + 0.5, 0.0).r;
	return p.range.x + h * p.range.y;
}
float G(vec2 q) { return p.range.x + textureLod(far_h, q / 98304.0 + 0.5, 0.0).r * p.range.y; }
vec3 nor(vec2 q, float e) { return normalize(vec3(H(q - vec2(e, 0)) - H(q + vec2(e, 0)), 2.0 * e, H(q - vec2(0, e)) - H(q + vec2(0, e)))); }
bool lit(vec2 q, float h) {
	vec2 d = normalize(p.sun.xz);
	float slope = p.sun.y / length(p.sun.xz), t = 60.0;
	for (int i = 0; i < 14; i++) { if (H(q + d * t) > h + 6.0 + slope * t) return false; t *= 1.42; }
	return true;
}
void main() {
	ivec2 id = ivec2(gl_GlobalInvocationID.xy) + ivec2(0, int(p.row0));
	if (id.x >= int(p.n) || id.y >= int(p.n)) return;
	float px = p.size / p.n;
	vec2 q = (vec2(id) + 0.5) * px - p.size * 0.5;
	vec4 o = vec4(0.0);
	if (p.mode == 0) {
		// Výška, od které je bod osvětlený
		vec2 d = normalize(p.sun.xz);
		float slope = p.sun.y / length(p.sun.xz);
		float t = px * 0.75;
		float best = -1e5;
		for (int i = 0; i < 150; i++) {
			vec2 s = q + d * t;
			if (max(abs(s.x), abs(s.y)) > 49000.0) break;
			best = max(best, H(s) - slope * t);
			if (p.range.x + p.range.y - slope * t < best) break;
			t += max(px * 0.75, t * 0.035);
		}
		o = vec4(best);
	} else if (p.mode == 1) {
		float e = px;
		float c = H(q);
		float hx = (H(q + vec2(e, 0)) - H(q - vec2(e, 0))) * 0.5 + (H(q + vec2(e, e)) - H(q + vec2(-e, e)) + H(q + vec2(e, -e)) - H(q + vec2(-e, -e))) * 0.125;
		float hz = (H(q + vec2(0, e)) - H(q - vec2(0, e))) * 0.5 + (H(q + vec2(e, e)) - H(q + vec2(e, -e)) + H(q + vec2(-e, e)) - H(q + vec2(-e, -e))) * 0.125;
		vec3 n = normalize(vec3(-hx / (1.5 * e), 1.0, -hz / (1.5 * e)));
		float ao = 0.0;
		const int DIRS = 8;
		for (int k = 0; k < DIRS; k++) {
			float a = (float(k) + fract(sin(dot(vec2(id), vec2(12.98, 78.23))) * 43758.5) ) / float(DIRS) * 6.28318;
			vec2 d = vec2(cos(a), sin(a));
			float mt = 0.0;
			float t = px * 2.0;
			for (int i = 0; i < 9; i++) { mt = max(mt, (H(q + d * t) - c) / t); t *= 1.9; }
			float sinh_ = mt / sqrt(1.0 + mt * mt);
			ao += 1.0 - sinh_ * sinh_;
		}
		ao /= float(DIRS);
		// křivost (hřbety světlejší, žlaby tmavší)
		float cv = 0.0;
		float r = px * 4.0;
		cv = (H(q + vec2(r, 0)) + H(q - vec2(r, 0)) + H(q + vec2(0, r)) + H(q - vec2(0, r))) * 0.25 - c;
		o = vec4(n.x * 0.5 + 0.5, n.z * 0.5 + 0.5, ao, clamp(0.5 - cv / (r * 0.8), 0.0, 1.0));
	} else if (p.mode == 3) {
		// otevřenost oblohy a světlo odražené od osluněných svahů, které jsou z bodu vidět
		if (p.city > 0.5) {
			// ulice: dům pod bodem se nepočítá, hodnota se vezme z nejbližší volné země
			for (int k = 0; k < 24 && H(q) > G(q) + 7.0; k++) { float a = float(k) * 0.785398 + float(k / 8) * 0.39; vec2 x = (vec2(id) + 0.5) * px - p.size * 0.5 + vec2(cos(a), sin(a)) * (9.0 + 11.0 * float(k / 8)); if (H(x) <= G(x) + 7.0) { q = x; break; } }
		}
		float c = (p.city > 0.5 ? G(q) : H(q)) + 4.0, op = 0.0, bo = 0.0;
		vec2 bd = vec2(0.0);
		const int DIRS = 12;
		for (int k = 0; k < DIRS; k++) {
			float a = float(k) / float(DIRS) * 6.28318;
			vec2 d = vec2(cos(a), sin(a));
			float mt = 0.0, mh = 0.0, t = px;
			for (int i = 0; i < 16; i++) { float s = (H(q + d * t) - c) / t; if (s > mt) { mt = s; mh = t; } t *= 1.42; }
			float s2 = mt * mt / (1.0 + mt * mt); // podíl polokoule zakrytý horou
			op += 1.0 - s2;
			if (s2 > 0.01) {
				// svah mezi patou a horizontem: dva vzorky
				for (int j = 0; j < 2; j++) {
					vec2 x = q + d * mh * (j == 0 ? 0.92 : 0.6);
					vec3 n = nor(x, px);
					float e = max(dot(n, p.sun.xyz), 0.0) * clamp(0.35 - dot(n.xz, d), 0.0, 1.0);
					if (e > 0.02 && lit(x, H(x))) { bo += s2 * e * 0.5; bd += d * s2 * e * 0.5; }
				}
			}
		}
		op /= float(DIRS); bo /= float(DIRS);
		bd = length(bd) > 1e-4 ? normalize(bd) * min(length(bd) / float(DIRS) / max(bo, 1e-4), 1.0) : vec2(0.0);
		o = vec4(op, sqrt(clamp(bo, 0.0, 1.0)), bd * 0.5 + 0.5);
	} else {
		float lo = 1e9, hi = -1e9;
		for (int y = 0; y <= 16; y++) for (int x = 0; x <= 16; x++) {
			float h = H(q + (vec2(x, y) / 16.0 - 0.5) * px * 1.05);
			lo = min(lo, h); hi = max(hi, h);
		}
		o = vec4(lo, hi, 0, 0);
	}
	imageStore(out_img, id, o);
}
