shader_type spatial;
render_mode cull_back;
// Budík v kabině: ciferník z atlasu, ručičky a umělý horizont kreslí shader podle letových dat.
#include "terrain_common.gdshaderinc"
#include "lit_light.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, hint_default_black;
uniform vec2 cell = vec2(0.0);
uniform vec2 grid = vec2(4.0, 3.0);
uniform int kind = 0; // 0 ručička, 1 dvě ručičky, 2 otočná růžice, 3 umělý horizont
uniform vec4 val = vec4(0.0);
uniform float glow = 0.05;
varying vec3 wpos;
varying vec3 wnor;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
vec2 rot(vec2 p, float a) { float c = cos(a), s = sin(a); return vec2(c * p.x - s * p.y, s * p.x + c * p.y); }
// ručička míří pro úhel 0 nahoru a kladný úhel jde po směru hodin; y je v UV dolů
float hand(vec2 p, float a, float len, float w, float tail, float px) {
	vec2 q = rot(p, -a);
	float y = -q.y;
	float ww = w * mix(1.0, 0.35, clamp(y / len, 0.0, 1.0));
	float d = max(abs(q.x) - ww, max(y - len, -y - tail));
	return 1.0 - smoothstep(-px, px, d);
}
vec3 face(vec2 p, vec2 dx, vec2 dy) {
	vec2 k = 0.5 / grid;
	return textureGrad(atlas, (cell + 0.5 + clamp(p, -0.99, 0.99) * 0.5) / grid, dx * k, dy * k).rgb;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	vec2 dx = dFdx(p), dy = dFdy(p);
	float px = max(length(dx), length(dy)) * 0.75;
	vec3 c = vec3(0.0);
	vec3 ink = vec3(0.86, 0.85, 0.78);
	if (kind == 3) {
		vec2 q = rot(p, val.x); // náklon
		float y = -q.y + val.y; // sklon, 1 = 40 stupňů
		vec3 sky = mix(vec3(0.10, 0.27, 0.50), vec3(0.20, 0.42, 0.66), smoothstep(0.6, 0.0, y));
		vec3 gnd = mix(vec3(0.19, 0.10, 0.045), vec3(0.30, 0.17, 0.08), smoothstep(-0.6, 0.0, y));
		c = mix(gnd, sky, smoothstep(-px, px, y));
		c = mix(c, ink, 1.0 - smoothstep(0.012, 0.012 + px * 1.5, abs(y)));
		for (int i = 1; i < 5; i++) {
			float h = float(i) * 0.25;
			float w = (i & 1) == 1 ? 0.11 : 0.22;
			float l = 1.0 - smoothstep(0.010, 0.010 + px * 1.5, min(abs(y - h), abs(y + h)));
			c = mix(c, ink, l * (1.0 - smoothstep(w, w + px, abs(q.x))));
		}
		// stupnice náklonu na okraji koule
		float an = atan(q.x, -q.y);
		float rim = smoothstep(0.74, 0.74 + px, r);
		c = mix(c, vec3(0.02), rim * 0.75);
		for (int i = -6; i <= 6; i++) {
			if (i == -5 || i == 5 || i == -4 || i == 4) continue;
			float a = float(i) * 0.2618 * (abs(float(i)) == 6.0 ? 1.0 : 0.6667);
			float l = 1.0 - smoothstep(0.014, 0.014 + px * 1.5, abs(an - a) * r);
			c = mix(c, ink, l * rim * (1.0 - smoothstep(0.92, 0.92 + px, r)));
		}
		// pevná značka letounu a ukazatel náklonu
		float wing = max(abs(abs(p.x) - 0.36) - 0.20, abs(p.y) - 0.026);
		float dotc = r - 0.05;
		float tri = max(abs(p.x) * 1.6 + (-p.y - 0.70), -(-p.y - 0.60));
		float m = 1.0 - smoothstep(-px, px, min(min(wing, dotc), tri));
		c = mix(c, vec3(0.95, 0.42, 0.04), m);
	} else {
		vec2 fp = kind == 2 ? rot(p, val.x) : p;
		c = kind == 2 ? face(fp, rot(dx, val.x), rot(dy, val.x)) : face(fp, dx, dy);
		vec2 sh = p - vec2(0.03, 0.045);
		if (kind == 2) {
			float body = max(abs(p.x) - 0.045, max(p.y - 0.34, -p.y - 0.42));
			float wg = max(abs(p.y - 0.02 - abs(p.x) * 0.12) - 0.05, abs(p.x) - 0.32);
			float tl = max(abs(p.y - 0.28) - 0.035, abs(p.x) - 0.14);
			float ix = max(abs(p.x) - 0.022 , abs(-p.y - 0.88) - 0.10);
			c = mix(c, vec3(0.95, 0.42, 0.04), 1.0 - smoothstep(-px, px, min(min(body, wg), min(tl, ix))));
		} else {
			if (kind == 1) {
				c *= 1.0 - 0.5 * hand(sh, val.y, 0.46, 0.085, 0.16, px * 3.0);
				c = mix(c, ink, hand(p, val.y, 0.46, 0.085, 0.16, px));
				c = mix(c, vec3(0.03), hand(p, val.y, 0.36, 0.03, -0.12, px));
			}
			c *= 1.0 - 0.5 * hand(sh, val.x, 0.76, 0.048, 0.22, px * 3.0);
			c = mix(c, ink, hand(p, val.x, 0.76, 0.048, 0.22, px));
			if (val.w > 0.5) c = mix(c, vec3(0.85, 0.05, 0.02), hand(p, val.z, 0.70, 0.022, 0.18, px));
			c = mix(c, vec3(0.05), 1.0 - smoothstep(0.10 - px, 0.10 + px, r));
		}
	}
	// obruba a stín hrany zapuštěného přístroje
	c *= 1.0 - 0.55 * smoothstep(0.80, 0.99, r) * clamp(0.6 - p.y * 0.7, 0.0, 1.0);
	c = mix(c, vec3(0.055), smoothstep(0.93 - px, 0.93 + px, r));
	ALBEDO = c;
	METALLIC = 0.0;
	ROUGHNESS = 0.8; // sklíčko nezrcadlí, ciferník zůstává čitelný
	SPECULAR = 0.1;
	RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	vec4 ml = mountain_light(wpos, wnor);
	EMISSION = c * ml.rgb * 0.8 + c * glow;
	v_sun = sun_vis(wpos) * cloud_shadow(wpos);
}
