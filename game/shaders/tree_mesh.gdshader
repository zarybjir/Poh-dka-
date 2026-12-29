shader_type spatial;
render_mode cull_disabled;
#define TRANSLUCENCY 0.35
#include "terrain_common.gdshaderinc"
#include "rany.gdshaderinc"
varying flat vec2 zlom;
varying float vm;
varying float osa; // vzdálenost od kmene v metrech
varying flat float osx;
uniform sampler2D t_glow : source_color, hint_default_black, filter_linear, repeat_disable; // světlo ulic
uniform float noc = 0.0;
vec3 lamp_light(vec3 wp, float h) { vec3 g = sqrt(texture(t_glow, wp.xz / NEAR_SIZE + 0.5).rgb); return g * 7.0 * noc * exp(-h / 9.0); }

#include "lit_light.gdshaderinc"
uniform sampler2D t_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_n : filter_linear_mipmap_anisotropic, hint_normal;
uniform sampler2D t_s : source_color, filter_linear_mipmap_anisotropic; // zasněžená podoba
uniform float snowy = 0.0;
#include "podzim.gdshaderinc"
varying flat vec4 lis;
uniform vec3 cam_pos;
uniform vec3 cam_pos2;
uniform float thr = 200.0;
uniform float pesky = 0.0; // 1 = hráč jde lesem: spodní větve vzrostlých stromů poblíž chybí
varying flat float holy; // výška kmene bez větví
uniform float wtime = 0.0;
uniform float wind = 1.0;
uniform float bright = 1.0;
uniform vec3 amb_col = vec3(0.0);
varying vec3 wpos;
varying flat float tint;
varying float hgt;
varying float occ;
varying vec4 ml;
varying vec3 crown; // směr od kmene ven: koruna je nasvícená jako celek, ne po jednotlivých větvích
varying float cdist;
varying flat float seam; // vzdálenost, kde se strom prolne do ploché podoby
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	tint = INSTANCE_CUSTOM.y;
	lis = jesen(int(INSTANCE_CUSTOM.z + 0.5), INSTANCE_CUSTOM.w, tint);
	cdist = min(distance(o, cam_pos), distance(o, cam_pos2));
	seam = thr * (0.9 + 0.2 * INSTANCE_CUSTOM.x);
	crown = vec3(0.0, 1.0, 0.0);
	zlom = rany_on ? rany_strom(o.xz, INSTANCE_CUSTOM.x) : vec2(99.0, 0.0);
	vm = 0.0; osa = 0.0; osx = 0.0;
	holy = pesky * smoothstep(0.45, 0.7, length(MODEL_MATRIX[1].xyz)) * (2.7 + 1.9 * INSTANCE_CUSTOM.x) * (1.0 - smoothstep(26.0, 38.0, cdist));
	if (cdist > seam * 1.08 || zlom.x <= 0.0 || pokacu > 0 && porazen(o.xz)) {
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
	vec2 cr = w0.xz - o.xz;
	crown = normalize(vec3(cr.x, length(cr) * 0.40 + 0.15, cr.y));
	vm = w.y - o.y;
	osa = distance(w.xz, o.xz);
	osx = o.x;
	hgt = clamp((w.y - o.y) / 22.0, 0.0, 1.0);
	ml = mountain_light(w, vec3(0.0, 1.0, 0.0));
	// posun větrem v souřadnicích stromu; stromy jsou jen otočené a stejnoměrně zvětšené
	if (rany_on) { float rh = rany_h(o.xz); w.y += rh; wpos.y += rh; }
	VERTEX += (w - w0) * mat3(MODEL_MATRIX) / dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz);
	}
}
void fragment() {
	// prolnutí s plochou podobou: každá kreslí opačnou část bodů
	float ign = fract(52.9829189 * fract(dot(FRAGCOORD.xy + 17.0, vec2(0.06711056, 0.00583715))));
	if (ign < smoothstep(0.92, 1.08, cdist / seam)) discard;
	vec2 gx = dFdx(UV) * 0.7, gy = dFdy(UV) * 0.7;
	vec2 g = max(abs(gx), abs(gy)) * 2048.0 * 1.41;
	// hrubší úrovně textury už míchají sousední obrázky, hlavně bílou březovou kůru do smrkové
	float cap = min(1.0, (UV.x > 0.75 && UV.y > 0.75 ? 5.0 : 14.0) / max(max(g.x, g.y), 1e-4));
	gx *= cap; gy *= cap;
	vec4 a = textureGrad(t_a, UV, gx, gy);
	if (a.a * (1.0 + max(log2(max(g.x, g.y) + 1e-5), 0.0) * 0.25) < 0.5) discard;
	if (vm < holy + (vnoise(wpos.xz * 3.0) - 0.5) * 0.9 && osa > 0.42) discard;
	if (zlom.x < 90.0 || zlom.y > 0.02) {
		// jehličí a listí shořelo, kmen zůstal
		if (vm > zlom.x + (vnoise(wpos.xz * 9.0) - 0.5) * 1.4) discard;
		if (osa > 0.35 && !rany_torzo(vec2(osa * (wpos.x > osx ? 1.0 : -1.0), vm), zlom, cdist * 0.0011)) discard;
	}
	if (lis.a > 0.0) a.rgb = obarvi(a.rgb, lis);
	a.rgb = mix(a.rgb, vec3(0.012, 0.010, 0.009), zlom.y * 0.92);
	if (snowy > 0.0) {
		// sníh leží na větvích obrácených vzhůru, spodní strany a kmen zůstávají tmavé
		float up = abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
		a.rgb = mix(a.rgb, textureGrad(t_s, UV, gx, gy).rgb, mix(0.10, 0.62, smoothstep(0.10, 0.75, up)) * (1.0 - zlom.y));
	}
	ALBEDO = a.rgb * bright * mix(vec3(0.80, 0.86, 0.85), vec3(1.16, 1.08, 0.92), tint);
	vec4 n = textureGrad(t_n, UV, gx, gy);
	float far_k = smoothstep(30.0, 170.0, cdist);
	NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * vec4(crown, 0.0)).xyz), mix(0.45, 0.85, far_k)));
	ALBEDO *= mix(0.5, 1.15, occ * n.a);
	NORMAL_MAP = n.rgb;
	NORMAL_MAP_DEPTH = mix(1.2, 0.5, far_k);
	ROUGHNESS = 0.9;
	SPECULAR = 0.12;
	float self_ = mix(0.45, 1.0, smoothstep(0.05, 0.75, hgt));
	AO = mix(0.4, 1.0, n.a * occ) * mix(0.85, 1.0, self_) * mix(0.50, 1.0, ml.w) * 1.15 * 0.77; // vnitřek koruny je hustší, než ukazuje síť
	EMISSION = 0.77 * ALBEDO * (ml.rgb * mix(0.5, 1.0, occ) + amb_col * 0.75 * n.a * occ * mix(0.5, 1.0, ml.w));
	if (noc > 0.0) EMISSION += ALBEDO * lamp_light(wpos, hgt * 9.0) * 0.32;
	v_sun = sun_vis(wpos) * cloud_shadow(wpos) * mix(0.5, 1.0, occ) * self_;
}
