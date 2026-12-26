shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, diffuse_lambert, specular_schlick_ggx;
// Budovy: stěny a střechy ze záznamů v textuře, sítě mají jen pořadová čísla.
#include "city_common.gdshaderinc"
#include "lit_light.gdshaderinc"
#include "city_facade.gdshaderinc"
uniform sampler2D t_rec : filter_nearest, repeat_disable;
uniform sampler2D t_tab : filter_nearest, repeat_disable;
varying flat uint v_id;
varying flat uint v_kind;
varying flat uvec4 v_a;
varying flat uvec4 v_b;
varying flat uvec4 v_c;
varying vec3 wpos;
varying vec3 wnor;
varying vec2 v_uv;
varying flat vec2 v_wall; // délka stěny v polích, délka v metrech

uvec4 rec(int i) { ivec2 s = textureSize(t_rec, 0); return uvec4(round(texelFetch(t_rec, ivec2(i % s.x, i / s.x), 0) * 65535.0)); }
uvec4 tab(int i) { ivec2 s = textureSize(t_tab, 0); return uvec4(round(texelFetch(t_tab, ivec2(i % s.x, i / s.x), 0) * 65535.0)); }

void vertex() {
	int nr = int(round(MODEL_MATRIX[3].y)) + (VERTEX_ID >> 2), c = VERTEX_ID & 3;
	uvec4 A = rec(nr * 3), B = rec(nr * 3 + 1), C = rec(nr * 3 + 2);
	v_kind = C.w >> 8u;
	v_id = C.z + ((C.w & 255u) << 16u);
	vec2 o = MODEL_MATRIX[3].xz - TPAD;
	float K = TSPAN / 65535.0, Y = 1000.0 / 65535.0;
	vec3 n; vec3 p;
	if (v_kind == 2u || v_kind == 3u) {
		vec3 a = vec3(float(A.x) * K, float(B.z) * Y, float(A.y) * K), b = vec3(float(A.z) * K, float(B.w) * Y, float(A.w) * K), d = vec3(float(B.x) * K, float(C.x) * Y, float(B.y) * K);
		p = c == 0 ? a : (c == 1 ? b : d);
		n = normalize(cross(b - a, d - a));
		if (n.y < 0.0) n = -n;
		v_uv = vec2(0.0); v_wall = vec2(0.0);
	} else {
		vec2 a = vec2(A.xy) * K, b = vec2(A.zw) * K, d = b - a;
		float L = max(length(d), 0.01);
		d /= L;
		bool e = (c & 1) == 1;
		float an = (float(e ? (C.y >> 8u) : (C.y & 255u)) - 128.0) / 127.0 * 0.785398;
		vec2 m = vec2(d.y, -d.x);
		m = vec2(m.x * cos(an) - m.y * sin(an), m.x * sin(an) + m.y * cos(an));
		n = vec3(m.x, 0.0, m.y);
		vec2 q = e ? b : a;
		p = vec3(q.x, float(c < 2 ? B.x : (e ? B.z : B.y)) * Y, q.y);
		v_uv = vec2(float(e ? C.x : B.w) / 32.0, 0.0);
		v_wall = vec2(abs(float(C.x) - float(B.w)) / 32.0, L);
	}
	wpos = vec3(p.x + o.x, p.y - 20.0, p.z + o.y);
	wnor = n;
	int t = int(v_id) * 3;
	v_a = tab(t); v_b = tab(t + 1); v_c = tab(t + 2);
	VERTEX = (VIEW_MATRIX * vec4(wpos, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
}

void fragment() {
	Dum d;
	d.y0 = float(v_a.x) / 65535.0 * 1000.0 - 20.0;
	d.H = float(v_a.y) / 50.0;
	d.floors = float(v_a.z);
	d.sty = int(v_a.w & 31u);
	d.grd = int(v_a.w >> 5u);
	d.seed = int(v_b.x);
	d.tint = vec3(float(v_b.y & 255u), float(v_b.y >> 8u), float(v_b.z & 255u)) / 128.0;
	d.lit = float(v_b.z >> 8u) / 255.0;
	d.parap = float((v_b.w >> 3u) & 63u) / 20.0;
	d.kind = int(v_kind);
	int roof = int(v_b.w & 7u);
	vec3 rcol = vec3(float(v_c.x & 255u), float(v_c.x >> 8u), float(v_c.y & 255u)) / 255.0;
	rcol *= rcol;
	Vysledek r;
	vec3 n = normalize(wnor);
	vec3 V = normalize(CAMERA_POSITION_WORLD - wpos);
	float dist = distance(CAMERA_POSITION_WORLD, wpos);
	if (v_kind == 2u || v_kind == 3u) r = strecha(wpos, n, V, dist, roof, rcol, d, int(v_c.z));
	else {
		if (dot(n, V) < 0.0 && v_kind != 4u) { n = -n; r = atika(wpos, n, d, dist); }
		else r = fasada(wpos, n, V, dist, v_uv.x, v_wall, d);
	}
	ALBEDO = r.alb;
	ROUGHNESS = r.rough;
	METALLIC = r.metal;
	SPECULAR = r.spec;
	EMISSION = r.emi;
	NORMAL = normalize((VIEW_MATRIX * vec4(r.n, 0.0)).xyz);
	AO = r.ao;
	AO_LIGHT_AFFECT = 0.0;
	v_sun = r.sun;
}
