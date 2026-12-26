// Tělo shaderu pro lit.gdshader a lit_cut.gdshader.
#include "terrain_common.gdshaderinc"
#include "lit_light.gdshaderinc"
uniform sampler2D t_a : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D t_n : filter_linear_mipmap_anisotropic, hint_normal;
uniform sampler2D t_mr : filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D t_e : source_color, filter_linear_mipmap, hint_default_black;
uniform vec4 col : source_color = vec4(1.0);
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
uniform float vc = 0.0;
uniform float okna = 0.0; // noční svit oken vesnických domů
varying vec3 wpos;
varying vec3 wnor;
varying vec3 lpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize(mat3(MODEL_MATRIX) * NORMAL);
	lpos = VERTEX;
}
#ifdef CUT
uniform vec4 cut = vec4(0.0); // střed a poloměr skryté oblasti v souřadnicích dílu
#endif
void fragment() {
#ifdef CUT
	// válec napříč kabinou, užší než rám, aby z něj nic neubíral
	vec3 cd = lpos - cut.xyz;
	if (length(cd.yz) < cut.w && abs(cd.x) < (cd.y > 0.06 ? 0.17 : 0.28)) discard;
#endif
	vec4 a = texture(t_a, UV) * col;
	a.rgb *= mix(vec3(1.0), pow(COLOR.rgb, vec3(2.2)), vc);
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
	ROUGHNESS = mix(ROUGHNESS, ROUGHNESS * 0.45, wetness);
	if (snowy > 0.0) {
		float k = smoothstep(0.35, 0.7, wnor.y + (vnoise(wpos.xz * 1.3) - 0.5) * 0.25) * snowy;
		a.rgb = mix(a.rgb, vec3(0.80, 0.84, 0.88), k);
		ROUGHNESS = mix(ROUGHNESS, 0.7, k); METALLIC *= 1.0 - k;
	}
	ALBEDO = a.rgb;
	NORMAL_MAP = texture(t_n, UV).rgb;
	NORMAL_MAP_DEPTH = nscale;
	AO = mix(1.0, mr.r, ao_strength);
	vec4 ml = mountain_light(wpos, wnor);
	AO *= mix(0.42, 1.0, ml.w);
	EMISSION = emission * texture(t_e, UV).rgb + a.rgb * ml.rgb * (1.0 - METALLIC * 0.6);
	if (okna > 0.0 && mr.g < 0.35 && UV.x < 0.93) {
		// okna se rozsvěcejí po místnostech, část domů spí
		vec2 dum = floor(wpos.xz / 24.0), mist = floor(vec2(dot(wpos.xz, vec2(0.7, 0.71)) / 3.1, wpos.y / 2.8));
		float h = hash12(mist + dum * 7.3);
		EMISSION += step(0.52, h) * mix(vec3(1.0, 0.55, 0.22), vec3(1.0, 0.78, 0.50), fract(h * 37.0)) * okna * (0.6 + 0.7 * fract(h * 91.0));
	}
	v_sun = sun_vis(wpos) * cloud_shadow(wpos);
}
