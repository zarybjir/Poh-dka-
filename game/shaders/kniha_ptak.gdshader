shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;
// Hejno knih (MultiMesh): desky mávají jako křídla. INSTANCE_CUSTOM = barva desek, fáze mávání.
#include "ton.gdshaderinc"
uniform vec4 opar : source_color = vec4(0.);     // vzdušný opar: barva a síla
uniform float tempo = 7.5;
varying vec3 wp; varying vec3 kb;
void vertex() {
	float f = INSTANCE_CUSTOM.a * 6.283, s = sign(VERTEX.x), x = abs(VERTEX.x); float t = TIME * tempo * (.85 + .3 * fract(INSTANCE_CUSTOM.a * 7.)) + f;
	float klouze = smoothstep(.1, .7, sin(TIME * .9 + f * 3.)); float a = mix(sin(t - x * 1.6) * .85 + .22, .30 + .06 * sin(t * .3), klouze);
	float z = VERTEX.y; VERTEX.x = s * (x * cos(a) - z * sin(a)); VERTEX.y = x * sin(a) + z * cos(a) - cos(t) * .10 * (1. - klouze); NORMAL = normalize(vec3(NORMAL.x * cos(a) - s * NORMAL.y * sin(a), s * NORMAL.x * sin(a) + NORMAL.y * cos(a), NORMAL.z));
	kb = mix(COLOR.rgb, INSTANCE_CUSTOM.rgb * COLOR.r, step(COLOR.g * 3., COLOR.b) * step(COLOR.g * 3., COLOR.r));
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; POSITION = poloha(PROJECTION_MATRIX, VIEW_MATRIX, INV_VIEW_MATRIX, wp);
}
void fragment() { float r = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.); ALBEDO = mix(kb, opar.rgb, opar.a); EMISSION = kb * (.10 + r * .3) * (1. - opar.a) + opar.rgb * opar.a * .35; ROUGHNESS = 1.; }
#define DOSVIT 1.
#include "ton_svetlo.gdshaderinc"
