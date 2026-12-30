shader_type spatial;
render_mode cull_back, depth_draw_opaque;
#include "terrain_common.gdshaderinc"
#include "lit_light.gdshaderinc"
#include "odlesk.gdshaderinc"
uniform sampler2D t_a : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D t_n : filter_linear_mipmap_anisotropic, hint_normal;
uniform sampler2D t_mr : filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D t_e : source_color, filter_linear_mipmap, hint_default_black;
uniform vec4 col : source_color = vec4(1.0);
uniform bool matny = false;     // letadlo: lak, sklo ani přístroje nezrcadlí okolí
uniform float metallic = 0.0;
uniform float roughness = 0.6;
uniform vec3 emission = vec3(0.0);
uniform float nscale = 1.0;
uniform float ao_strength = 0.0;
uniform vec3 paint : source_color = vec3(1.0);
uniform float paint_mix = 0.0;
uniform float soot = 0.0;
uniform float snowy = 0.0;
uniform float wetness = 0.0;
uniform bool kabina = false; // pohled z kabiny tohoto letadla: vlastní sklo se nekreslí
varying vec3 wpos;
varying vec3 wnor;
varying vec3 lpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize(mat3(MODEL_MATRIX) * NORMAL);
	lpos = VERTEX;
}
void fragment() {
	if (kabina) discard;
	vec4 a = texture(t_a, UV) * col;
	vec4 mr = texture(t_mr, UV);
	float l = dot(a.rgb, vec3(0.3, 0.6, 0.1));
	// přebarvení laku: zachová kresbu a opotřebení
	vec3 painted = paint * (0.25 + 1.5 * l);
	a.rgb = mix(a.rgb, painted, paint_mix);
	float n = vnoise(lpos.xz * 3.1 + lpos.y * 2.0) * 0.6 + vnoise(lpos.zy * 9.0) * 0.4;
	float s = clamp(soot * 1.6 - (1.0 - n), 0.0, 1.0);
	a.rgb = mix(a.rgb, vec3(0.018, 0.016, 0.015), s * 0.9);
	METALLIC = metallic * mr.b * (1.0 - s);
	ROUGHNESS = clamp(mix(roughness * mr.g, 0.9, s), 0.06, 1.0);
	// Horní plochy jsou lesklejší, nad místní vrstvou deště film mizí.
	float drops = rain_film * (1.0 - smoothstep(0.12, 0.72, (wpos.y - cloud_a.x) / max(cloud_a.y, 1.0)));
	float film = max(wetness, drops * (0.32 + 0.68 * max(wnor.y, 0.0)));
	if (matny) {
		METALLIC *= 0.2; ROUGHNESS = max(ROUGHNESS, 0.75);
		RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	} else ROUGHNESS = max(0.045, ROUGHNESS * (1.0 - 0.55 * film));
	if (snowy > 0.0) {
		float k = smoothstep(0.35, 0.7, wnor.y + (vnoise(wpos.xz * 1.3) - 0.5) * 0.25) * snowy;
		a.rgb = mix(a.rgb, vec3(0.80, 0.84, 0.88), k);
		ROUGHNESS = mix(ROUGHNESS, 0.7, k); METALLIC *= 1.0 - k;
	}
	ALBEDO = a.rgb * 0.35; ALPHA = mix(clamp(max(a.a, 0.22), 0.0, 0.92), 0.85, pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0));
	if (matny) ALPHA = clamp(max(a.a, 0.22), 0.0, 0.5);
	NORMAL_MAP = texture(t_n, UV).rgb;
	NORMAL_MAP_DEPTH = nscale;
	AO = mix(1.0, mr.r, ao_strength);
	IRRADIANCE = svit_zeme(wpos, normalize(wnor));
	vec4 ml = mountain_light(wpos, wnor);
	AO *= mix(0.25, 1.0, ml.w);
	EMISSION = emission * texture(t_e, UV).rgb + a.rgb * ml.rgb * (1.0 - METALLIC * 0.6);
	v_sun = sun_vis(wpos) * cloud_shadow(wpos);
}
