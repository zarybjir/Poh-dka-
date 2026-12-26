shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
// Rekvizity a pevné části staveb.
#include "city_common.gdshaderinc"
#include "lit_light.gdshaderinc"
#include "city_mat.gdshaderinc"
uniform float leaf = 0.0;      // listy prosvítají a ohýbají se
uniform float flood = 0.0;     // nasvícení stavby
uniform vec3 flood_c : source_color = vec3(1.0, 0.85, 0.65);
uniform float flood_h = 100.0;
uniform vec2 cut = vec2(-1.0, 1e9); // od, do: mimo tuto vzdálenost se kus nekreslí
uniform vec3 cam;
uniform vec3 cam2;
varying vec3 wpos;
varying vec3 wnor;
varying flat float base_y;
void vertex() {
	vec4 w = MODEL_MATRIX * vec4(VERTEX, 1.0);
	base_y = MODEL_MATRIX[3].y;
	float dc = min(distance(cam, MODEL_MATRIX[3].xyz), distance(cam2, MODEL_MATRIX[3].xyz));
	bool off = cut.y < 1e8 && (dc < cut.x || dc >= cut.y);
	if (leaf > 0.0) { float k = max(VERTEX.y - 3.0, 0.0) * 0.02 + length(VERTEX.xz) * 0.035; vec2 q = vec2(sin(wtime * 1.7 + w.x * 0.21 + VERTEX.x), cos(wtime * 1.3 + w.z * 0.17 + VERTEX.z)) * k; w.xz += q; VERTEX.xz += q; }
	wpos = w.xyz;
	wnor = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (off) VERTEX = vec3(0.0);
}
void fragment() {
	vec3 V = normalize(CAMERA_POSITION_WORLD - wpos), n = normalize(wnor);
	if (dot(n, V) < 0.0) n = -n;
	float dist = distance(CAMERA_POSITION_WORLD, wpos), li = UV2.x;
	vec3 a = COLOR.rgb;
	float g = vnoise(vec2(UV.x, UV.y * 0.3) * 0.9) * 0.6 + vnoise(UV * 0.13 + 7.0) * 0.4;
	a *= mix(1.0, 0.74 + 0.5 * g, 1.0 - leaf);
	ROUGHNESS = li > 1.5 ? 0.3 : clamp(li, 0.05, 1.0); METALLIC = li > 1.5 ? 0.0 : abs(UV2.y) * 0.85; SPECULAR = 0.45;
	if (leaf > 0.0) { ROUGHNESS = 0.9; SPECULAR = 0.12; }
	ALBEDO = a;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 L = street_light(wpos.xz) * (exp(-max(wpos.y - base_y, 0.0) / 9.0) + 0.05) * noc;
	if (flood > 0.0) L += flood_c * flood * noc * svit * (0.35 + 0.9 * exp(-max(wpos.y - base_y, 0.0) / flood_h)) * mix(1.0, 0.45, clamp(n.y, 0.0, 1.0));
	EMISSION = a * L / PI * (1.0 - METALLIC * 0.7);
	if (li > 1.5) { float bl = li > 4.5 && li < 5.5 ? smoothstep(0.0, 0.1, fract(wtime / 1.6)) * smoothstep(0.6, 0.4, fract(wtime / 1.6)) + 0.1 : 1.0; EMISSION += lamp_kind(li) * bl * (noc * svit + 0.06 * (1.0 - noc)); }
	AO = canyon(wpos, wpos.xz, base_y) * mix(1.0, 0.75 + 0.25 * smoothstep(0.0, 3.0, wpos.y - base_y), leaf);
	v_sun = city_sun(wpos, wpos.xz, dist) * (UV2.y < -0.005 && leaf < 0.5 ? 0.0 : 1.0); // příčníky pod mostovkou
}
