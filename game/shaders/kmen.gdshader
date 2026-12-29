shader_type spatial;
render_mode cull_back;
// Kmeny zblízka: skutečná kůra na válci, který překryje hrubý kmen stromu
#include "terrain_common.gdshaderinc"
#include "lit_light.gdshaderinc"
uniform sampler2D t_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_n : filter_linear_mipmap_anisotropic, repeat_enable, hint_normal;
uniform vec3 cam_pos;
uniform float konec = 34.0;
uniform bool briza = false;
uniform vec3 barva = vec3(1.0);
uniform float seda = 0.0;
uniform vec3 amb_col = vec3(0.0);
uniform float snowy = 0.0;
varying vec3 wpos;
varying vec4 ml;
varying float vm;
varying flat float jas;
varying float dl;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vm = wpos.y - o.y;
	dl = distance(o, cam_pos);
	jas = 0.8 + 0.4 * fract(o.x * 1.37 + o.z * 0.71);
	ml = mountain_light(wpos, vec3(0.0, 1.0, 0.0));
	UV = vec2(UV.x * 2.0, wpos.y / 1.15 + fract(o.x) * 3.0);
}
void fragment() {
	float ign = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (ign < smoothstep(0.8, 1.0, dl / konec) || ign < smoothstep(6.5, 9.0, vm)) discard;
	vec4 t = texture(t_a, UV);
	vec3 a = t.rgb;
	if (briza) {
		// bílá papírová kůra s vodorovnými tmavými proužky, u paty rozpukaná
		float p1 = vnoise(vec2(UV.x * 5.0, wpos.y * 26.0)), p2 = vnoise(vec2(UV.x * 2.0 + 7.0, wpos.y * 5.0));
		vec3 b = mix(vec3(0.62, 0.60, 0.55), vec3(0.45, 0.41, 0.35), p2 * 0.6);
		b = mix(b, vec3(0.045, 0.040, 0.036), smoothstep(0.70, 0.80, p1 * 0.75 + p2 * 0.35));
		a = mix(b * (0.8 + 0.4 * t.g), a * 0.5, smoothstep(1.3, 0.1, vm + p2));
	}
	a = mix(a, vec3(dot(a, vec3(0.3, 0.6, 0.1))), seda) * barva * jas;
	// mech u paty, hlavně na stinné straně
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float me = smoothstep(1.5, 0.0, vm + (vnoise(vec2(UV.x * 6.0, wpos.y * 3.0)) - 0.5) * 1.6) * smoothstep(0.35, -0.5, dot(nw, sun_dir)) * (1.0 - snowy);
	a = mix(a, vec3(0.050, 0.070, 0.018) * (0.6 + t.a), me * 0.8);
	ALBEDO = a * mix(0.45, 1.0, t.a);
	NORMAL_MAP = texture(t_n, UV).rgb;
	NORMAL_MAP_DEPTH = briza ? 0.5 : 1.4;
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
	float u = mix(0.45, 1.0, smoothstep(0.0, 0.8, vm));
	AO = t.a * u * mix(0.5, 1.0, ml.w);
	EMISSION = ALBEDO * (ml.rgb + amb_col * 0.45 * u * mix(0.4, 1.0, ml.w)) ;
	v_sun = sun_vis(wpos) * cloud_shadow(wpos);
}
