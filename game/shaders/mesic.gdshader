shader_type spatial;
render_mode diffuse_lambert, specular_disabled, shadows_disabled;
// Měsíc-ciferník: ve dne bledý papírový kotouč, v noci svítí a po obvodu mu přibývá světla.
#include "ton.gdshaderinc"
uniform float noc = 0.; uniform vec3 den_barva : source_color = vec3(.96, .74, .62); uniform vec3 noc_barva : source_color = vec3(1., .93, .72);
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float r = length(lp.xy); float n = texture(g_sum, lp.xy * .42).g * .6 + texture(g_sum, lp.xy * 1.3).r * .4; vec3 a = COLOR.rgb * (.82 + .30 * n);
	float srp = smoothstep(-.55, .75, dot(lp.xy, vec2(-.62, .78)) + .25);   // srpek: levý horní okraj je jasnější
	float relief = clamp(dot(normalize(NORMAL), normalize(vec3(-.5, .55, .67))), 0., 1.);
	vec3 d = a * den_barva * (.42 + .58 * relief); vec3 v = a * noc_barva * (.50 + .75 * srp) * (.70 + .42 * relief) + noc_barva * .28 * smoothstep(.70, 1., r) * srp;
	ALBEDO = vec3(0.); EMISSION = mix(d, v * 1.15, noc); ROUGHNESS = 1.;
}
