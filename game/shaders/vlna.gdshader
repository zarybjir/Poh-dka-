shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "ton.gdshaderinc"
#include "odlesk.gdshaderinc"
#include "vlna.gdshaderinc"
uniform float druh = 0.;        // 0 plst, 1 pletenina kolem svislé osy, 2 příze (podle UV), 3 pletenina plochá
uniform float vrstva = 0.;      // 0 povrch, dál vrstvy chlupu do 1
uniform float delka = .012;
uniform float hustota = 95.;
uniform float vzdy = 1.;
instance uniform vec4 odstin : source_color, instance_index(0) = vec4(1.);
instance uniform vec4 zablesk : instance_index(1) = vec4(1., 1., 1., 0.);
instance uniform float sytost : instance_index(2) = 1.;
instance uniform float zar : instance_index(4) = 0.;
instance uniform float pruhledne : instance_index(5) = 0.;
varying float dl; varying vec3 lp; varying vec3 ln; varying vec3 wp; varying vec3 wn; varying vec3 nn;
void vertex() {
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)); lp = VERTEX * sc; ln = NORMAL;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL / (sc * sc), 0.)).xyz);
	dl = COLOR.a; if (vrstva > 0.) { w += (wn + vec3(.10 * sin(TIME * 2.1 + w.x * 3.), -.28, .08 * cos(TIME * 1.7 + w.z * 3.)) * vrstva) * delka * vrstva * dl; VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz; }
	if (vrstva > 0. && (CAMERA_VISIBLE_LAYERS & 1024u) == 0u) w = vec3(0.);      // v zrcadle bez chlupu
	wp = w; POSITION = poloha(PROJECTION_MATRIX, VIEW_MATRIX, INV_VIEW_MATRIX, w);
}
void fragment() {
	if (pruhledne > .5 && !IN_SHADOW_PASS && pruhled_stena(wp, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) discard;
	if (vrstva > 0. && dl < .12) discard;
	vec3 a = COLOR.rgb * odstin.rgb; float ao = 1.; nn = NORMAL; float dal = length(fwidth(lp));   // metrů na bod obrazovky
	if (druh > .5 && druh < 1.5 || druh > 2.5) {
		vec2 u = druh > 2.5 ? lp.xy * 52. : vec2(atan(lp.x, lp.z) * 5.092958 , lp.y * 62.); vec2 o = ocko(u); float k = smoothstep(.016, .005, dal);
		nn = hrbol(VERTEX, NORMAL, o.x * .0065 * k); ao = mix(.86, mix(.42, 1.06, o.y), k); if (vrstva > 0. && o.x * .7 + chlup(lp, hustota) * .7 < vrstva) discard;
	} else if (druh > 1.5) {
		vec2 o = prize(UV, 9.); float k = smoothstep(.016, .005, dal); nn = hrbol(VERTEX, NORMAL, o.x * .0055 * k); ao = mix(.88, mix(.50, 1.08, o.y), k);
		a *= .92 + .16 * h33(vec3(floor((UV.x + UV.y * 9.) * 3.), floor(COLOR.r * 90.), 3.)).x; if (vrstva > 0. && chlup(lp, hustota) < vrstva) discard;
	} else {
		float c = chlup(lp, hustota); if (vrstva > 0. && c < vrstva) discard; ao = vrstva > 0. ? mix(.80, 1.14, vrstva) : .90 + .10 * c; a *= .94 + .12 * texture(g_sum, lp.xy * 2.1 + lp.z).g;
	}
	float l = dot(a, vec3(.3, .59, .11)); a = mix(vec3(l), a, sytost) * ao; vec4 ik = vzdy < .5 ? inkoust(wp) : vec4(1., 1., 0., 0.); if (vzdy < .5) a = vybarvi(a, wp, wn, ik); a = mix(a, zablesk.rgb, zablesk.a);
	float nv = 1. - clamp(dot(NORMAL, VIEW), 0., 1.); float f = vzdy > .5 ? 0. : mlha(wp);
	ALBEDO = a * (1. - f); EMISSION = a * zar + (a * .55 + g_obzor.rgb * .22) * pow(nv, 2.6) * (.45 + .55 * clamp(wn.y + .35, 0., 1.)) * mix(1., 1.5, vrstva) + g_mlha.rgb * f + zablesk.rgb * zablesk.a * .3; if (vzdy < .5) stranka(wp, ALBEDO, EMISSION, ik); ROUGHNESS = 1.;
}
#define DOSVIT vzdy
#define NN nn
#define TEPLO .55
#include "ton_svetlo.gdshaderinc"
