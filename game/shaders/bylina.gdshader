shader_type spatial;
render_mode cull_disabled;
// Rostliny, které se dají sebrat, a chvojí na střeše a lůžku
#define TRANSLUCENCY 0.45
#include "terrain_common.gdshaderinc"
#include "lit_light.gdshaderinc"
uniform sampler2D t_a : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_n : filter_linear_mipmap, repeat_disable;
uniform vec3 barva = vec3(1.0);
uniform float vyska = 0.5;
uniform float wtime = 0.0;
uniform float wind = 1.0;
uniform vec3 amb_col = vec3(0.0);
varying vec3 wpos;
varying vec4 ml;
varying float vys;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vys = clamp(VERTEX.y / vyska, 0.0, 1.0);
	vec3 p = vec3(0.8, 0.0, 0.45) * sin(wtime * 1.8 + o.x * 0.7 + o.z) * vys * vys * 0.03 * wind;
	VERTEX += p * mat3(MODEL_MATRIX) / dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz);
	wpos = w + p;
	ml = IN_SHADOW_PASS ? vec4(0.0) : mountain_light(wpos, vec3(0.0, 1.0, 0.0));
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.35));
}
void fragment() {
	vec4 t = texture(t_a, UV);
	if (t.a < 0.42) discard;
	float oc = mix(0.45, 1.0, vys);
	ALBEDO = t.rgb * barva;
	vec3 tn = texture(t_n, UV).rgb * 2.0 - 1.0;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(tn.x, 0.0, -tn.y, 0.0)).xyz * 0.6);
	ROUGHNESS = 0.68;
	SPECULAR = 0.22;
	AO = oc * mix(0.55, 1.0, ml.w);
	EMISSION = ALBEDO * (ml.rgb + amb_col * 0.35 * oc * mix(0.4, 1.0, ml.w));
	v_sun = sun_vis(wpos) * cloud_shadow(wpos) * mix(0.55, 1.0, oc);
}
