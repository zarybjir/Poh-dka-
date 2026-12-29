// Krátery, spáleniště a polámané stromy. Tvar je stejný jako v scripts/rany.gd.
uniform sampler2D t_rany : filter_nearest, repeat_disable, hint_default_transparent;   // čísla zásahů v buňkách 64 m
uniform sampler2D t_rany_s : filter_nearest, repeat_disable, hint_default_transparent; // poloha, poloměr, hloubka; natočení
uniform bool rany_on = false;
const float RANY_VAL = 1.9;

bool rany_bunka(vec2 p, out ivec4 a, out ivec4 b) {
	a = ivec4(0); b = ivec4(0);
	ivec2 c = ivec2(floor(p / 64.0 + 192.0));
	if (any(lessThan(c, ivec2(0))) || any(greaterThan(c, ivec2(383)))) return false;
	a = ivec4(round(texelFetch(t_rany, ivec2(c.x * 2, c.y), 0) * 255.0));
	if (a.x == 0) return false;
	if (a.w != 0) b = ivec4(round(texelFetch(t_rany, ivec2(c.x * 2 + 1, c.y), 0) * 255.0));
	return true;
}
float rany_okraj(float a, float s) { return 1.0 + 0.11 * sin(a * 3.0 + s) + 0.06 * sin(a * 7.0 + s * 2.3); }

/// Změna výšky země v metrech
float rany_h(vec2 p) {
	if (!rany_on) return 0.0;
	ivec4 a, b;
	if (!rany_bunka(p, a, b)) return 0.0;
	float h = 0.0;
	for (int k = 0; k < 8; k++) {
		int i = k < 4 ? a[k] : b[k - 4];
		if (i == 0) break;
		vec4 s = texelFetch(t_rany_s, ivec2(i, 0), 0);
		vec2 d = p - s.xy;
		float q = length(d) / s.z;
		if (s.w <= 0.0 || q > RANY_VAL * 1.2) continue;
		q /= rany_okraj(atan(d.y, d.x), texelFetch(t_rany_s, ivec2(i, 1), 0).x);
		float m = s.z * s.w;
		if (q < 1.0) h += m * (-0.30 + 0.37 * q * q);
		else if (q < RANY_VAL) { float u = 1.0 - (q - 1.0) / (RANY_VAL - 1.0); h += m * 0.07 * u * u; }
	}
	return max(h, -7.0);
}
/// Jak daleko od nejbližšího zásahu místo leží, v jeho poloměrech; 9 = nic
float rany_blizko(vec2 p) {
	if (!rany_on) return 9.0;
	ivec4 a, b;
	if (!rany_bunka(p, a, b)) return 9.0;
	float o = 9.0;
	for (int k = 0; k < 8; k++) {
		int i = k < 4 ? a[k] : b[k - 4];
		if (i == 0) break;
		vec4 s = texelFetch(t_rany_s, ivec2(i, 0), 0);
		o = min(o, distance(p, s.xy) / s.z);
	}
	return o;
}
/// Zlomený strom: x = výška lomu v metrech (0 zmizel, 99 celý), y = ohoření
vec2 rany_strom(vec2 p, float nahoda) {
	float q = rany_blizko(p);
	if (q > 3.2) return vec2(99.0, 0.0);
	if (q < 1.45) return vec2(0.0);
	float k = (q - 1.45) / 1.75;
	float cut = 1.4 + 15.0 * k * k + 5.0 * nahoda;
	return vec2(nahoda > 1.25 - k * 0.7 ? 99.0 : cut, 1.0 - smoothstep(0.35, 1.0, k + (nahoda - 0.5) * 0.3));
}
/// Povrch zasažené země: x = rozrytá hlína, y = spálená vrstva, z = vyhozená hlína, w = zákryt v prohlubni; q = odstup v poloměrech, g = sklon
vec4 rany_zem(vec2 p, out float q0, out vec2 g) {
	q0 = 9.0; g = vec2(0.0);
	vec4 o = vec4(0.0);
	ivec4 a, b;
	if (!rany_bunka(p, a, b)) return o;
	for (int k = 0; k < 8; k++) {
		int i = k < 4 ? a[k] : b[k - 4];
		if (i == 0) break;
		vec4 s = texelFetch(t_rany_s, ivec2(i, 0), 0);
		vec2 d = p - s.xy;
		float l = length(d), q = l / s.z;
		if (q > 3.2) continue;
		q0 = min(q0, q);
		float sd = texelFetch(t_rany_s, ivec2(i, 1), 0).x;
		vec2 u = d / max(l, 0.01);
		q /= rany_okraj(atan(d.y, d.x), sd);
		float m = s.w;
		if (q < 1.0) g += u * m * 0.74 * q;
		else if (q < RANY_VAL) g -= u * m * 0.156 * (1.0 - (q - 1.0) / (RANY_VAL - 1.0));
		// paprsky vyhozené hlíny a nerovný okraj spáleniště
		float pr = vnoise(u * 5.5 + sd * 3.1) * 0.6 + vnoise(u * 13.0 + sd * 1.7) * 0.4;
		float zr = vnoise(p * 1.1 + sd) - 0.5;
		o.x = max(o.x, (1.0 - smoothstep(0.92, 1.22, q + zr * 0.30)) * smoothstep(0.0, 0.25, m));
		o.z = max(o.z, (1.0 - smoothstep(1.0, 1.35 + 1.5 * pr, q + zr * 0.35)) * smoothstep(0.0, 0.3, m));
		o.y = max(o.y, (1.0 - smoothstep(1.25 + 0.6 * pr, 2.2 + 0.95 * pr, q + zr * 0.7)) * 0.94);
		o.w = max(o.w, m * (1.0 - smoothstep(0.1, 1.05, q)));
	}
	return o;
}
/// Vyhozené hroudy a kameny, hranaté: xy = sklon, z = výška 0–1, w = náhodné číslo kusu; st = vlastní stín. hus = jaká část buněk není prázdná
vec4 rany_hroudy(vec2 g, float hus, vec2 slunce, out float st) {
	vec2 c = floor(g), f = floor(g - c + 0.5) - 1.0;
	vec4 o = vec4(0.0);
	st = 0.0;
	for (int j = 0; j < 4; j++) {
		vec2 k = c + f + vec2(float(j & 1), float(j >> 1));
		vec3 r = fract(sin(vec3(dot(k, vec2(127.1, 311.7)), dot(k, vec2(269.5, 183.3)), dot(k, vec2(419.2, 371.9)))) * 43758.5453);
		if (r.z > hus) continue;
		vec2 d = (g - k - 0.25 - r.xy * 0.5) / (0.17 + 0.28 * r.x * r.x);
		vec2 u = normalize(r.yx - 0.5 + 0.01), v = vec2(-u.y, u.x), w = normalize(u + v * (0.3 + r.y));
		vec3 e = vec3(dot(d, u), dot(d, v) * (1.0 + r.y), dot(d, w));
		vec3 ea = abs(e);
		float q = max(ea.x, max(ea.y, ea.z));
		vec2 n = q == ea.x ? u * sign(e.x) : (q == ea.y ? v * sign(e.y) : w * sign(e.z));
		float h = clamp((1.0 - q) * 2.2, 0.0, 1.0);
		if (h > o.z) o = vec4(n * step(h, 0.97), h, fract(r.x * 7.0 + r.y * 3.0));
		d += slunce;
		st = max(st, 1.0 - max(abs(dot(d, u)), max(abs(dot(d, v)), abs(dot(d, w)))));
	}
	return o;
}
/// Torzo stromu: zbyl kmen a holé větve. x = vodorovně od kmene, y = výška, obojí v metrech; px = velikost bodu v metrech
bool rany_torzo(vec2 v, vec2 zl, float px) {
	float s = zl.x * 5.7;
	if (v.y > zl.x + 0.5 * sin(v.x * 9.0 + s)) return false;
	float ax = abs(v.x);
	if (ax < 0.24 + px * 0.5) return true;
	if (zl.y < 0.12) return true;
	float str = v.x > 0.0 ? 0.0 : 0.43;
	float y = v.y * 1.25 + ax * 0.45 + str + s;
	float c = floor(y);
	float dl = hash12(vec2(c, str * 9.0 + 3.0));
	float w = 0.10 + px * 0.6 + 0.9 * (1.0 - smoothstep(0.12, 0.55, zl.y));
	return dl > 0.22 && ax < 0.7 + 2.3 * dl && abs(y - c - 0.5) < w * (1.0 - 0.6 * ax / 3.2);
}

// Poražené stromy: místa kmenů, které už nestojí
uniform vec4 pokac[32];
uniform int pokacu = 0;
bool porazen(vec2 p) {
	for (int i = 0; i < pokacu; i++) if (abs(pokac[i].x - p.x) + abs(pokac[i].y - p.y) < 0.6) return true;
	return false;
}
