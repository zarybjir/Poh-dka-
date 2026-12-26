#[compute]
#version 450
// Která místa lesní mřížky mají strom. Stejné rozhodnutí dělá tree_imp.gdshader; tady se spočítá jednou při načítání,
// aby se prázdná místa vůbec neposílala ke kreslení. Mez je o chlup volnější, konečné slovo má vždy tree_imp.
layout(local_size_x = 64) in;
layout(set = 0, binding = 0) uniform sampler2D t_mask;
layout(set = 0, binding = 1, std430) restrict writeonly buffer B { uint bits[]; };
layout(push_constant, std430) uniform P { uint nc; uint words; uint y; float cell; };
const float NEAR_SIZE = 24576.0;
uint th(uint x, uint z) {
	uint u = x * 1664525u + z * 1013904223u + 77u;
	u ^= u >> 16u; u *= 0x7feb352du; u ^= u >> 15u; u *= 0x846ca68bu; u ^= u >> 16u;
	return u;
}
float tf(uint h, uint s) { return float((h >> s) & 255u) / 255.0; }
float mask(vec2 p) {
	ivec2 n = textureSize(t_mask, 0);
	return texelFetch(t_mask, clamp(ivec2((p / NEAR_SIZE + 0.5) * vec2(n)), ivec2(0), n - 1), 0).r;
}
void main() {
	uint chunk = gl_WorkGroupID.y + y, w = gl_GlobalInvocationID.x;
	if (w >= words) return;
	uvec2 c0 = uvec2(chunk & 63u, chunk >> 6u) * nc;
	uint o = 0u;
	for (uint b = 0u; b < 32u; b++) {
		uint k = w * 32u + b;
		if (k >= nc * nc) break;
		uvec2 cell_ = c0 + uvec2(k % nc, k / nc);
		uint h = th(cell_.x, cell_.y);
		vec2 p = (vec2(cell_) + 0.5 + (vec2(tf(h, 0u), tf(h, 8u)) - 0.5) * 0.9) * cell - NEAR_SIZE * 0.5;
		float d = max(max(mask(p + vec2(0.02)), mask(p - vec2(0.02))), max(mask(p + vec2(0.02, -0.02)), mask(p + vec2(-0.02, 0.02)))) + 0.002;
		d = min(d, 1.0);
		if (tf(h, 16u) < d * (2.0 - d) * 1.22 - 0.029) o |= 1u << b;
	}
	bits[chunk * words + w] = o;
}
