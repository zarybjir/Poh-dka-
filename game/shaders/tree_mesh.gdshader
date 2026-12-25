shader_type spatial;
render_mode cull_disabled;
#define TRANSLUCENCY 0.35
#include "terrain_common.gdshaderinc"
#include "lit_light.gdshaderinc"
uniform sampler2D t_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_n : filter_linear_mipmap_anisotropic, hint_normal;
uniform vec3 cam_pos;
uniform float thr = 200.0;
uniform float wtime = 0.0;
uniform float wind = 1.0;
uniform float bright = 1.0;
uniform vec3 amb_col = vec3(0.0);
varying vec3 wpos;
varying flat float tint;
varying float hgt;
varying float occ;
varying vec4 ml;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	tint = INSTANCE_CUSTOM.y;
	if (distance(o, cam_pos) > thr * (0.9 + 0.2 * INSTANCE_CUSTOM.x)) {
		// dál stojí plochá podoba stromu, zbytek výpočtu se přeskočí
		VERTEX = vec3(0.0);
		wpos = o; occ = 0.0; hgt = 0.0; ml = vec4(0.0);
	} else {
	vec3 w0 = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 w = w0;
	float ph = COLOR.g * TAU;
	float sw = COLOR.r * wind * 0.28;
	w.x += sin(wtime * 1.7 + ph + o.x * 0.05) * sw;
	w.z += cos(wtime * 1.3 + ph * 1.7 + o.z * 0.05) * sw * 0.7;
	w.y += sin(wtime * 2.9 + ph * 3.0) * sw * 0.35;
	wpos = w;
	occ = COLOR.b;
	hgt = clamp((w.y - o.y) / 22.0, 0.0, 1.0);
	ml = mountain_light(w, vec3(0.0, 1.0, 0.0));
	// posun větrem v souřadnicích stromu; stromy jsou jen otočené a stejnoměrně zvětšené
	VERTEX += (w - w0) * mat3(MODEL_MATRIX) / dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz);
	}
}
void fragment() {
	vec4 a = texture(t_a, UV, -0.5);
	vec2 g = max(abs(dFdx(UV)), abs(dFdy(UV))) * 2048.0;
	if (a.a * (1.0 + max(log2(max(g.x, g.y) + 1e-5), 0.0) * 0.25) < 0.5) discard;
	ALBEDO = a.rgb * bright * mix(vec3(0.80, 0.86, 0.85), vec3(1.16, 1.08, 0.92), tint);
	vec4 n = texture(t_n, UV);
	ALBEDO *= mix(0.5, 1.15, occ * n.a);
	NORMAL_MAP = n.rgb;
	NORMAL_MAP_DEPTH = 1.2;
	ROUGHNESS = 0.9;
	SPECULAR = 0.12;
	float self_ = mix(0.45, 1.0, smoothstep(0.05, 0.75, hgt));
	AO = mix(0.4, 1.0, n.a * occ) * mix(0.85, 1.0, self_) * mix(0.50, 1.0, ml.w) * 1.15;
	EMISSION = ALBEDO * (ml.rgb * mix(0.5, 1.0, occ) + amb_col * 0.75 * n.a * occ * mix(0.5, 1.0, ml.w));
	v_sun = sun_vis(wpos) * cloud_shadow(wpos) * mix(0.5, 1.0, occ) * self_;
}
