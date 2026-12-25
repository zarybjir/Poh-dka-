shader_type spatial;
render_mode unshaded, fog_disabled;
// Obří dračí oko: duhovka se žhavými vlákny leží hluboko pod rohovkou, štěrbina se stahuje, navrch mokrý odlesk.
global uniform sampler2D g_sum : filter_linear_mipmap, repeat_enable;
#include "odlesk.gdshaderinc"
uniform vec3 smer = vec3(0., 0., 1.);     // kam se dívá (souřadnice modelu)
uniform float otevreno = 1.;              // 0 spí, 1 bdí: jas duhovky a šířka zornice
varying vec3 lp; varying vec3 vd;
void vertex() { lp = normalize(VERTEX); vd = normalize((inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.)).xyz - VERTEX); }
void fragment() {
	vec3 k = normalize(smer), s = normalize(cross(vec3(0., 1., 0.), k)), u = cross(k, s), n = normalize(lp), v = normalize(vd);
	vec2 q = vec2(dot(n, s), dot(n, u)) - vec2(dot(v, s), dot(v, u)) * .16; float r = length(q) + step(dot(n, k), 0.) * 2., a = atan(q.y, q.x);   // posun = hloubka pod rohovkou
	float vl = texture(g_sum, vec2(a * .95, r * .22 + TIME * .004)).r * .6 + texture(g_sum, vec2(a * 2.2, r * .5)).g * .4; float ry = r / .74;
	vec3 c = mix(vec3(1., .86, .30), vec3(1., .34, .05), smoothstep(.25, .85, ry + (vl - .5) * .5)); c = mix(c, vec3(.42, .03, .12), smoothstep(.80, 1.02, ry)); c *= .55 + 1.1 * smoothstep(.30, .72, vl); c += vec3(1., .75, .25) * smoothstep(.36, .30, abs(ry - .38)) * smoothstep(.45, .7, vl) * .5;
	c *= .75 + .55 * smoothstep(.5, -.6, q.y);                               // zdola prosvícená
	float w = mix(.30, .115, otevreno) * sqrt(max(0., 1. - pow(q.y / .60, 2.))); float z = smoothstep(w + .022, w - .005, abs(q.x)) * step(abs(q.y), .60); c = mix(c, vec3(.012, .004, .03), z); c += vec3(1., .5, .1) * smoothstep(.05, .0, abs(abs(q.x) - w)) * (1. - z) * .5 * step(abs(q.y), .58);
	vec3 b = mix(vec3(.30, .06, .16), vec3(.86, .46, .30), smoothstep(.55, 1.0, vl + .25)); c = mix(c * (1. + .25 * sin(TIME * 1.1)) , b * .55, smoothstep(.98, 1.05, ry)); c *= mix(.35, 1.25, otevreno);
	vec3 rr = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.)).xyz); float nv = clamp(dot(NORMAL, VIEW), 0., 1.); c = c * (.35 + .65 * smoothstep(.0, .5, nv)) + okoli(rr, 1.) * (.10 + .9 * pow(1. - nv, 3.)) * .8;
	vec2 g = NORMAL.xy; c = mix(c, vec3(1., .97, .90) * 1.5, smoothstep(.17, .15, length((g - vec2(-.34, .42)) * vec2(1., 1.25)))); c = mix(c, vec3(1., .85, .75), smoothstep(.065, .05, length(g - vec2(.30, -.36))) * .8);   // odraz světla šachty
	ALBEDO = c;
}
