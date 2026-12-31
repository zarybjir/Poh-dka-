shader_type sky;
render_mode use_quarter_res_pass;
#include "atmo.gdshaderinc"
uniform vec3 sun_d = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_e = vec3(12.0);
uniform float mie = 4e-6;
uniform float alt = 1000.0;
uniform float cover = 0.4;
uniform vec3 ground = vec3(0.12, 0.13, 0.1);
uniform float overcast = 0.0;
uniform float stars = 0.0;
uniform vec3 glow = vec3(0.0);  // záře města nad obzorem
uniform float moon = 0.0;
uniform float zare = 0.0; // polární záře
global uniform float cas_oblohy; // TIME by při každém snímku nechal znovu počítat odlesky oblohy
vec3 lit_air(vec3 d) {
	float y = max(d.y, 0.0);
	vec3 horizon = glow * vec3(1.18, 1.0, 0.98) * 2.4 * exp(-y * 9.0);
	return horizon + glow * 0.10 + vec3(0.0020, 0.0040, 0.0095) * moon * (dot(glow, vec3(1.0)) > 0.0 ? 0.35 : 1.0);
}

vec3 base(vec3 d, int n) {
	vec3 h = d;
	h.y = max(h.y, -0.012);
	h = normalize(h);
	return sky_radiance(alt, h, sun_d, sun_e, mie, 1e7, n);
}
float h31(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }

float zn(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + 1.0, vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}
// Závěsy polární záře: tenké zvlněné pásy ve výšce, spodní okraj zelený, nahoru přecházejí do modré a fialové
vec3 polarni(vec3 d, float t, int n) {
	if (d.y < 0.015) return vec3(0.0);
	vec3 o = vec3(0.0);
	float hladce = 0.0;
	for (int i = 0; i < n; i++) {
		float v = (float(i) + 0.5) / float(n), h = 1.0 + v * 0.42;
		vec2 p = d.xz / (d.y + 0.16) * h;
		vec2 w = vec2(zn(p * 0.55 + t * 0.012), zn(p * 0.55 + 9.7 - t * 0.010)) - 0.5;
		vec2 q = p + w * 2.4 + vec2(0.0, t * 0.006);
		// pásy běží od východu k západu, několik za sebou
		float s = abs(fract(q.y * 0.42 + 0.35 * sin(q.x * 0.55)) - 0.5) * 2.0;
		float pas = exp(-s * s * 90.0) + 0.10 * exp(-s * s * 9.0);
		float jem = zn(vec2(q.x * 21.0 + t * 0.22, q.y * 2.0)), hrub = zn(vec2(q.x * 6.0 - t * 0.09, q.y));
		float zahyb = 0.22 + 1.9 * jem * jem * hrub + 0.5 * hrub * hrub;
		float kde = smoothstep(0.30, 0.68, zn(p * 0.32 + vec2(t * 0.004, 21.0)));
		hladce = mix(hladce, pas * zahyb * kde, 0.75);
		vec3 b = mix(vec3(0.10, 1.0, 0.48), mix(vec3(0.08, 0.55, 0.72), vec3(0.45, 0.18, 0.75), smoothstep(0.45, 1.0, v)), smoothstep(0.10, 0.55, v));
		o += b * hladce * exp(-v * 2.6);
	}
	return o / float(n) * smoothstep(0.015, 0.14, d.y);
}

void sky() {
	if (AT_CUBEMAP_PASS) {
		vec3 c = base(EYEDIR, 16);
		vec3 st = sun_trans(alt, sun_d.y, mie) * sun_e;
		vec3 amb = base(vec3(0.0, 1.0, 0.0), 10);
		// mraky zjednodušeně
		vec3 cl = (st * max(sun_d.y, 0.05) * 0.16 + amb * 1.2);
		float k = cover * smoothstep(0.02, 0.35, EYEDIR.y) * 0.75;
		c = mix(c, cl * mix(1.0, 0.32, overcast), max(k, overcast * smoothstep(-0.05, 0.1, EYEDIR.y)));
		vec3 g = ground * (st * max(sun_d.y, 0.0) / PI * (1.0 - overcast * 0.8) + amb);
		c = mix(c, g, smoothstep(0.0, -0.12, EYEDIR.y));
		c += lit_air(EYEDIR) * mix(1.0, 1.4, cover);
		if (zare > 0.0) c += polarni(EYEDIR, 40.0, 10) * zare * 0.9 * (1.0 - 0.6 * cover);
		COLOR = min(c, vec3(24.0));
	} else if (AT_QUARTER_RES_PASS) {
		COLOR = base(EYEDIR, 24) + lit_air(EYEDIR);
		if (zare > 0.0) COLOR += polarni(EYEDIR, cas_oblohy + 40.0, 30) * zare * 0.9;
	} else {
		vec3 c = QUARTER_RES_COLOR.rgb;
		float mu = dot(EYEDIR, sun_d);
		vec3 st = sun_trans(alt, sun_d.y, mie) * sun_e;
		float disc = smoothstep(0.99996, 0.999985, mu);
		if (moon > 0.5) {
			// Úhlová vzdálenost je přesnější než skalární součin uprostřed disku.
			float a = length(EYEDIR - sun_d);
			float limb = 1.0 - smoothstep(0.007, 0.009, a);
			float aureole = 0.45 * exp(-a * 53.0) + 0.065 * exp(-a * 10.0);
			c += st * vec3(0.84, 0.94, 1.12) * (limb * 48.0 + aureole) * (1.0 - overcast);
		} else c += st * (disc * 260.0 + pow(max(mu, 0.0), 3500.0) * 3.0) * step(-0.01, EYEDIR.y) * (1.0 - overcast);
		if (stars > 0.0 && EYEDIR.y > 0.0) {
			vec3 q = EYEDIR * 260.0; vec3 f = floor(q);
			float s = h31(f);
			float fade = mix(1.0, smoothstep(0.04, 0.38, EYEDIR.y) * (1.0 - overcast), moon);
			c += fade * stars * step(0.9965, s) * (1.0 - smoothstep(0.1, 0.5, length(fract(q) - 0.5))) * 0.35 * fract(s * 7919.0);
		}
		// pod souvislou oblačností není modrá obloha, takže ani kolem hřebenů nesvítí
		if (overcast > 0.0) {
			vec3 oc = (st * max(sun_d.y, 0.05) * 0.05 + base(vec3(0.0, 1.0, 0.0), 8) * 0.42) * vec3(0.93, 0.98, 1.05);
			c = mix(c, oc, smoothstep(0.3, 0.8, overcast) * 0.92);
		}
		// pod obzorem barva země: skryje jemné spáry mezi díly terénu
		c = mix(c, ground * 0.35 * (st * max(sun_d.y, 0.0) / PI + 0.4 * (1.0 - moon) + glow), smoothstep(-0.10, -0.17, EYEDIR.y));
		COLOR = c;
	}
}
