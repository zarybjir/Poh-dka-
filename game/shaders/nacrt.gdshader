// Nevybarvený náčrt: papír, tužkové šrafy, tepající nádech požadované barvy.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "ton.gdshaderinc"
uniform vec3 barva : source_color = vec3(1.);
instance uniform vec4 odstin : source_color, instance_index(0) = vec4(1.);
instance uniform vec4 zablesk : instance_index(1) = vec4(1., 1., 1., 0.);
instance uniform float sytost : instance_index(2) = 1.;
varying vec3 lp; varying vec3 ln; varying vec3 wp;
void vertex() { lp = VERTEX; ln = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	vec3 s = texture(g_srafa, rovina(lp, normalize(ln)) * .45).rgb; float v = pow(dot(COLOR.rgb, vec3(.3, .59, .11)), .45); float l = clamp(normalize(ln).y * .35 + .3 + v * .4, 0., 1.);
	float h = max(s.r * smoothstep(.75, .4, l) * .35, s.b * .12); float r = 1. - abs(dot(NORMAL, VIEW)); float p = .5 + .5 * sin(TIME * 3.);
	vec3 c = pow(vec3(.95, .92, .85), vec3(2.)) * (1. - h) * mix(.55, 1.05, smoothstep(.15, .9, v)); c = mix(c, barva, (.10 + .16 * p) + smoothstep(.45, .9, r) * .55);
	ALBEDO = mix(c, zablesk.rgb, zablesk.a); EMISSION = barva * (.05 + .10 * p + smoothstep(.5, 1., r) * .3); ROUGHNESS = 1.;
}
#include "ton_svetlo.gdshaderinc"
