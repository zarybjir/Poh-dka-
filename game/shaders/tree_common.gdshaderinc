// Rozmístění stromů: stejné výpočty provádí i Forest.gd na CPU.
uniform float CELL = 8.0;
uint th(uint x, uint z) {
	uint u = x * 1664525u + z * 1013904223u + 77u;
	u ^= u >> 16u; u *= 0x7feb352du; u ^= u >> 15u; u *= 0x846ca68bu; u ^= u >> 16u;
	return u;
}
float tf(uint h, uint s) { return float((h >> s) & 255u) / 255.0; }
