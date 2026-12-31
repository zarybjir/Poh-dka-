shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Paprsek reflektoru viditelný ve vlhkém vzduchu. Kužel míří podél -Z, UV.y je podíl délky.
uniform vec3 barva = vec3(1.0, 0.91, 0.76);
uniform float sila = 1.0;
uniform float delka = 90.0;
uniform float cas = 0.0;
uniform sampler2D hloubka : hint_depth_texture, filter_nearest, repeat_disable;
#include "mrak.gdshaderinc"
varying vec3 wp;
varying flat vec3 osa;
void vertex() { osa = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float sum(vec3 x) {
	vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	float t = UV.y;
	// okraj kužele splyne se vzduchem, uprostřed je svazek nejsilnější
	float n = abs(dot(normalize(NORMAL), normalize(VIEW)));
	// podél osy prochází pohled celou délkou svazku
	float podel = pow(abs(dot(osa, normalize(VIEW))), 6.0);
	float a = (pow(n, 2.6) + 0.55 * podel * smoothstep(0.0, 0.25, n)) * exp(-t * 2.6) * (1.0 - smoothstep(0.55, 1.0, t)) / (0.25 + t * 2.2);
	a *= 0.65 + 0.7 * sum(wp * 0.16 + vec3(cas * 0.5, cas * 0.1, cas * 0.3));
	// měkký dotyk s vodou, terénem a trupem
	float d = texture(hloubka, SCREEN_UV).r;
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	a *= clamp((-q.z / q.w + VERTEX.z) / (1.0 + t * 7.0), 0.0, 1.0) * smoothstep(0.3, 4.0, -VERTEX.z);
	ALBEDO = barva * a * sila * mrak(SCREEN_UV, length(VERTEX));
	ALPHA = 1.0;
}
