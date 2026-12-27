shader_type spatial;
render_mode diffuse_lambert;
// Lesklé věci: mokrý inkoust, skleněné oko, kov, krystal.
#include "ton.gdshaderinc"
#include "odlesk.gdshaderinc"
uniform float druh = 0.;        // 0 inkoust, 1 oko, 2 kov, 3 krystal, 4 glazura, 5 rozlitý inkoust (vodorovná hladina)
uniform float vzdy = 1.;
uniform float sila = 1.;
instance uniform vec4 odstin : source_color, instance_index(0) = vec4(1.);
instance uniform vec4 zablesk : instance_index(1) = vec4(1., 1., 1., 0.);
instance uniform float sytost : instance_index(2) = 1.;
instance uniform float vznik : instance_index(3) = 1.;
instance uniform float zar : instance_index(4) = 0.;
instance uniform float pruhledne : instance_index(5) = 0.;
varying vec3 lp; varying vec3 wp; varying vec3 wn; varying vec3 nn;
void vertex() { lp = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); POSITION = poloha(PROJECTION_MATRIX, VIEW_MATRIX, INV_VIEW_MATRIX, wp); }
void fragment() {
	if (!IN_SHADOW_PASS && (pruhledne > .5 ? pruhled_stena(wp, CAMERA_POSITION_WORLD, FRAGCOORD.xy) : vzdy < .5 && pruhled(wp, CAMERA_POSITION_WORLD, FRAGCOORD.xy))) discard;
	if (vznik < .999 && texture(g_sum, lp.xy * .31 + lp.z * .23).g * .8 > vznik * 1.9 - .2) discard;
	vec3 a = COLOR.rgb * odstin.rgb; float l0 = dot(a, vec3(.3, .59, .11)); a = mix(vec3(l0), a, sytost); vec3 n = normalize(NORMAL); float h = 0.;
	if (druh < .5) h = (sin(lp.x * 21. + sin(lp.y * 9. + TIME * .8) * 1.7) * sin(lp.y * 13. + lp.z * 17. + TIME * 1.5) + .5 * sin(lp.y * 31. + TIME * 2.6 + lp.x * 13.) * sin(lp.z * 27.)) * .0042;   // stékající inkoust
	else if (druh > 1.5 && druh < 2.5) h = sin(lp.x * 60.) * sin(lp.y * 47.) * sin(lp.z * 53.) * .0009;
	if (h != 0.) n = hrbol(VERTEX, n, h);
	if (druh > 4.5 && wn.y > .7) { vec2 q = wp.xz; vec2 g = vec2(cos(q.x * 2.3 + q.y * 1.1 + TIME * .9), cos(q.y * 2.7 - q.x * 1.3 + TIME * .7)) * .045 + vec2(cos(q.x * 5.1 - TIME * 1.3 + q.y * 2.), cos(q.y * 4.7 + TIME * 1.1)) * .02; n = normalize((VIEW_MATRIX * vec4(normalize(vec3(g.x, 1., g.y)), 0.)).xyz); }
	nn = n;
	vec3 r = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.)).xyz); float nv = clamp(dot(n, VIEW), 0., 1.), fr = pow(1. - nv, 4.); vec3 e = vec3(0.);
	if (druh < .5) { e = okoli(r, 1.) * (.16 + .84 * fr) * .85; vec3 d = .5 + .5 * cos(6.283 * (vec3(0., .33, .67) + nv * 1.3 + r.y * .35 + .15)); e += d * d * smoothstep(.0, .55, 1. - nv) * smoothstep(1., .55, 1. - nv) * .16 * (g_obzor.rgb + .3); a *= .75; }
	else if (druh < 1.5) e = okoli(r, 1.) * (.10 + .75 * fr) * .8;
	else if (druh < 2.5) { e = okoli(r, .55) * a * (1.15 + fr); a *= .42; }
	else if (druh < 3.5) { vec3 t = normalize((INV_VIEW_MATRIX * vec4(refract(-VIEW, n, .72), 0.)).xyz); e = okoli(r, 1.) * (.12 + .8 * fr) + a * okoli(-t, .3) * 1.1 + a * a * pow(nv, 3.) * .35; a *= .55; }
	else if (druh < 4.5) e = okoli(r, .8) * (.05 + .6 * fr);
	else { e = okoli(r, 1.) * (.34 + .66 * fr); vec3 d = .5 + .5 * cos(6.283 * (vec3(0., .33, .67) + wp.x * .06 + wp.z * .09 + n.x * 2.)); e += d * .035; a *= .5; }
	vec4 ik = vzdy < .5 ? inkoust(wp) : vec4(1., 1., 0., 0.); if (vzdy < .5) { float m = ik.x; e *= m; a = vybarvi(a, wp, wn, ik); } a = mix(a, zablesk.rgb, zablesk.a); e *= 1. - zablesk.a * (1. - max(zablesk.r, max(zablesk.g, zablesk.b))); float f = vzdy > .5 ? 0. : mlha(wp);
	ALBEDO = a * (1. - f); EMISSION = e * sila * (1. - f) + a * zar + g_mlha.rgb * f + zablesk.rgb * zablesk.a * .3; if (vzdy < .5) stranka(wp, ALBEDO, EMISSION, ik); ROUGHNESS = .15; SPECULAR = 0.;
}
#define DOSVIT vzdy
#define NN nn
#include "ton_svetlo.gdshaderinc"
