shader_type canvas_item;
// Mapa tažení: území obou stran, fronta mezi nimi a šrafování protivníkova území.
uniform vec3 mista[11]; // poloha na mapě 0..1, z = 0 vlastní, 1 protivník
uniform vec3 modra : source_color = vec3(0.40, 0.70, 1.0);
uniform vec3 oranz : source_color = vec3(1.0, 0.50, 0.14);
uniform float jas = 1.0;
float hs(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hs(i), hs(i + vec2(1, 0)), f.x), mix(hs(i + vec2(0, 1)), hs(i + vec2(1, 1)), f.x), f.y); }
float pole(vec2 p) {
	p += (vec2(vn(p * 9.0), vn(p * 9.0 + 7.0)) - 0.5) * 0.05 + (vec2(vn(p * 31.0), vn(p * 31.0 + 3.0)) - 0.5) * 0.012;
	float a = 0.0, b = 0.0;
	for (int i = 0; i < 11; i++) {
		vec2 d = p - mista[i].xy;
		float w = 1.0 / pow(dot(d, d) + 0.0004, 1.6);
		if (mista[i].z < 0.5) a += w; else b += w;
	}
	return (b - a) / (a + b);
}
void fragment() {
	vec3 m = texture(TEXTURE, UV).rgb * jas;
	float f = pole(UV);
	float g = max(length(vec2(dFdx(f), dFdy(f))), 1e-5);
	float px = f / g; // vzdálenost od fronty v bodech obrazu
	vec3 c = f < 0.0 ? modra : oranz;
	m = mix(m, c * (0.25 + dot(m, vec3(0.4, 0.5, 0.1)) * 1.1), 0.26);
	// u fronty barva sílí
	m = mix(m, c, 0.34 * exp(-abs(px) / 26.0));
	if (f > 0.0) m *= 1.0 - 0.22 * step(0.72, fract((FRAGCOORD.x + FRAGCOORD.y) / 13.0));
	m = mix(m, vec3(0.96, 0.95, 0.90), smoothstep(2.6, 1.4, abs(px)));
	COLOR = vec4(m, 1.0);
}
