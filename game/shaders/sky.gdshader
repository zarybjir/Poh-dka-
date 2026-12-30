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
		COLOR = min(c, vec3(24.0));
	} else if (AT_QUARTER_RES_PASS) {
		COLOR = base(EYEDIR, 24) + lit_air(EYEDIR);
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
