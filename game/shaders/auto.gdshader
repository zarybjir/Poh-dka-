shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, diffuse_lambert, specular_schlick_ggx;
// Auta zblízka. Vrcholy všech typů leží v textuře, instance nese typ, barvu a rychlost.
#include "city_common.gdshaderinc"
#include "lit_light.gdshaderinc"
#include "city_mat.gdshaderinc"
uniform sampler2D t_auta : filter_nearest, repeat_disable;
uniform float ny = 1.0;
uniform float t_ref = 0.0;   // čas, pro který platí uložené polohy
#include "traffic.gdshaderinc"
varying vec3 wpos;
varying vec3 wnor;
varying vec3 vc;
varying vec2 vm;
varying float paint;
varying vec3 loc;
void vertex() {
	int id = VERTEX_ID, ty = int(INSTANCE_CUSTOM.x + 0.5);
	vec4 A = texelFetch(t_auta, ivec2(id * 3 % 4095, ty * 2 + id * 3 / 4095), 0), B = texelFetch(t_auta, ivec2(id * 3 % 4095 + 1, ty * 2 + id * 3 / 4095), 0), C = texelFetch(t_auta, ivec2(id * 3 % 4095 + 2, ty * 2 + id * 3 / 4095), 0);
	vec3 p = A.xyz; loc = p;
	wpos = (MODEL_MATRIX * vec4(p, 1.0)).xyz - normalize(MODEL_MATRIX[2].xyz) * INSTANCE_CUSTOM.z * (wtime - t_ref);
	wnor = mat3(MODEL_MATRIX) * B.xyz;
	paint = C.w; vc = C.w < 0.5 ? car_col(INSTANCE_CUSTOM.y) * min(C.rgb / 0.78, vec3(1.3)) : C.rgb; vm = vec2(A.w, B.w);
	VERTEX = (VIEW_MATRIX * vec4(wpos, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(wnor, 0.0)).xyz;
}
void fragment() {
	vec3 V = normalize(CAMERA_POSITION_WORLD - wpos), n = normalize(wnor);
	if (dot(n, V) < 0.0) n = -n;
	ALBEDO = vc; ROUGHNESS = vm.x > 1.5 ? 0.2 : max(vm.x, 0.05); METALLIC = vm.x > 1.5 ? 0.0 : vm.y; SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION = vc * street_light(wpos.xz) * noc / PI * (0.4 + 0.6 * max(n.y, 0.0));
	if (vm.x > 1.5) EMISSION += lamp_kind(vm.x) * (noc * svit + 0.05 * (1.0 - noc)) * (vm.x < 2.5 ? 1.5 : 1.0);
	AO = canyon(wpos, wpos.xz, wpos.y - 1.0) * (0.5 + 0.5 * smoothstep(0.0, 0.7, loc.y));
	v_sun = city_sun(wpos + vec3(0.0, 1.0, 0.0), wpos.xz, distance(CAMERA_POSITION_WORLD, wpos));
}
