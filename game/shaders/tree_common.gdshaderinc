// Rozmístění stromů: stejné výpočty provádí i Forest.gd na CPU.
uniform float CELL = 8.0;
uint th(uint x, uint z) {
	uint u = x * 1664525u + z * 1013904223u + 77u;
	u ^= u >> 16u; u *= 0x7feb352du; u ^= u >> 15u; u *= 0x846ca68bu; u ^= u >> 16u;
	return u;
}
/// Nejstrmější viditelný sklon kolem kmene; po stranách se měří zvlášť, aby strom nestál ani na hraně srázu.
float svah(vec2 p, float y) {
	float a = height_lin(p + vec2(8.0, 0.0)) - y, b = y - height_lin(p - vec2(8.0, 0.0));
	float c = height_lin(p + vec2(0.0, 8.0)) - y, d = y - height_lin(p - vec2(0.0, 8.0));
	return max(length(vec2(a + b, c + d)) * 0.5, max(max(abs(a), abs(b)), max(abs(c), abs(d))) * 0.92) / 8.0;
}
float tf(uint h, uint s) { return float((h >> s) & 255u) / 255.0; }
