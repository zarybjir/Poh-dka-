shader_type spatial;
render_mode skip_vertex_transform, unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Lampy, semafory a výstražná světla: svítící body, které ani z dálky neblikají, jen slábnou.
#include "city_common.gdshaderinc"
uniform sampler2D t_rec : filter_nearest, repeat_disable;
uniform float ny = 1.0;
varying flat vec3 col;
varying vec2 q;
void vertex() {
	int nr = int(round(MODEL_MATRIX[3].y)) + (VERTEX_ID >> 2), c = VERTEX_ID & 3;
	ivec2 s = textureSize(t_rec, 0);
	uvec4 A = uvec4(round(texelFetch(t_rec, ivec2(nr % s.x, nr / s.x), 0) * 65535.0));
	vec2 o = MODEL_MATRIX[3].xz - TPAD;
	vec3 p = vec3(float(A.x) / 65535.0 * TSPAN + o.x, float(A.y) / 65535.0 * 1000.0 - 20.0, float(A.z) / 65535.0 * TSPAN + o.y);
	uint k = A.w & 15u, h = uhash(uint(nr) * 7u + 3u);
	float r = float(h & 1023u) / 1023.0;
	float I = 1.0, size = 0.42;
	if (k == 0u) col = ny > 0.5 ? (r < 0.45 ? vec3(1.0, 0.56, 0.20) : vec3(1.0, 0.86, 0.66)) : (r < 0.7 ? vec3(1.0, 0.70, 0.38) : vec3(1.0, 0.9, 0.75));
	else if (k == 1u) { col = r < 0.3 ? vec3(1.0, 0.62, 0.28) : vec3(1.0, 0.92, 0.80); I = 1.7; }
	else if (k == 2u) { float f = fract(wtime / 46.0 + float(h & 1u) * 0.5); col = f < 0.46 ? vec3(0.10, 1.0, 0.55) : (f < 0.5 ? vec3(1.0, 0.62, 0.05) : vec3(1.0, 0.07, 0.04)); I = 0.55; size = 0.35; }
	else { float f = fract(wtime / 1.7 + r); col = vec3(1.0, 0.05, 0.03); I = 1.8 * mix(smoothstep(0.0, 0.12, f) * smoothstep(0.62, 0.45, f), 1.0, 0.12); size = 0.6; }
	vec3 v = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	float d = max(-v.z, 0.1), px = d * 2.0 / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]));
	float R = max(size, px * 1.6); // nejméně pár bodů, jas se přitom rozloží
	float e = size / R;
	// ve velké dálce ubývá lamp, zbylé jsou jasnější
	float keep = smoothstep(9000.0, 14000.0, d);
	I *= max(e * e * 40.0, 0.0) * noc * svit * (1.0 - keep * step(0.5, fract(r * 7.7)));
	I = min(I, 16.0 * svit);
	q = vec2((c & 1) == 1 ? 1.0 : -1.0, c > 1 ? 1.0 : -1.0);
	float halo = mix(3.0, 1.8, smoothstep(850.0, 2200.0, d));
	v += vec3(q * R * halo, 0.0);
	v *= 1.0 - min(1.2 / d, 0.3);
	q *= halo;
	col *= I;
	VERTEX = v; NORMAL = vec3(0.0, 0.0, 1.0);
}
#include "mrak.gdshaderinc"
void fragment() {
	float r = dot(q, q);
	// Jasné jádro, barevná koróna a hladký doběh až k okraji čtyřúhelníku.
	float core = 1.55 * exp(-r * 4.5);
	float corona = 0.135 * exp(-r * 0.85) + 0.012 * exp(-r * 0.36);
	ALBEDO = col * (core + corona * (1.0 - smoothstep(1.7, 3.24, r)));
	ALPHA = 1.0;
	float m = mrak(SCREEN_UV, length(VERTEX));
	ALPHA *= m * m; // i tenký mrak ostrý bod rozptýlí
}
