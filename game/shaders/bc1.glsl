#[compute]
#version 450
// Komprese dílu podkladu do BC1 přímo na grafice: krajní barvy leží na hlavní ose barev bloku.
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(set = 0, binding = 0) uniform sampler2D src;
layout(set = 0, binding = 1, std430) writeonly buffer B { uint d[]; };
layout(push_constant, std430) uniform P { int lod; int bw; int bh; int row0; } p;
uint pack565(vec3 c) { uvec3 u = uvec3(round(clamp(c, 0.0, 1.0) * vec3(31.0, 63.0, 31.0))); return u.x << 11 | u.y << 5 | u.z; }
vec3 unpack565(uint v) { return vec3(float(v >> 11 & 31u) / 31.0, float(v >> 5 & 63u) / 63.0, float(v & 31u) / 31.0); }
void main() {
	ivec2 id = ivec2(gl_GlobalInvocationID.xy) + ivec2(0, p.row0);
	if (id.x >= p.bw || id.y >= p.bh) return;
	vec3 c[16]; vec3 m = vec3(0.0);
	for (int i = 0; i < 16; i++) { c[i] = texelFetch(src, id * 4 + ivec2(i & 3, i >> 2), p.lod).rgb; m += c[i]; }
	m /= 16.0;
	vec3 a = vec3(0.0), b = vec3(0.0); // kovarianční matice
	for (int i = 0; i < 16; i++) { vec3 q = c[i] - m; a += q * q; b += q.xxy * q.yzz; }
	vec3 ax = vec3(0.5, 0.7, 0.4);
	for (int k = 0; k < 4; k++) { ax = vec3(a.x * ax.x + b.x * ax.y + b.y * ax.z, b.x * ax.x + a.y * ax.y + b.z * ax.z, b.y * ax.x + b.z * ax.y + a.z * ax.z); float l = length(ax); ax = l > 1e-7 ? ax / l : vec3(0.577); }
	float lo = 1e9, hi = -1e9;
	for (int i = 0; i < 16; i++) { float t = dot(c[i] - m, ax); lo = min(lo, t); hi = max(hi, t); }
	float ins = (hi - lo) / 24.0;
	uint c0 = pack565(m + ax * (hi - ins)), c1 = pack565(m + ax * (lo + ins));
	if (c0 < c1) { uint t = c0; c0 = c1; c1 = t; }
	uint ix = 0u;
	if (c0 != c1) {
		vec3 e0 = unpack565(c0), e1 = unpack565(c1), dd = e0 - e1; float q = 1.0 / dot(dd, dd);
		for (int i = 0; i < 16; i++) { int s = int(round(clamp(dot(c[i] - e1, dd) * q, 0.0, 1.0) * 3.0)); ix |= uint[4](1u, 3u, 2u, 0u)[s] << uint(i * 2); }
	}
	int o = (id.y * p.bw + id.x) * 2;
	d[o] = c0 | c1 << 16; d[o + 1] = ix;
}
