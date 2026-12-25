shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, fog_disabled, shadows_disabled;
// Moře inkoustu: hladká černá hladina, na které se pomalu točí mramorování. Odráží oblohu a lampu; usvit = moře se rozpije do barev.
#include "ton.gdshaderinc"
uniform vec3 lampa = vec3(0., 20., -60.); uniform vec3 b_lampy : source_color = vec3(1., .78, .45); uniform float svit = 1.;
uniform vec3 nahore : source_color = vec3(.05, .03, .16); uniform vec3 dole : source_color = vec3(.34, .18, .44); uniform float usvit = 0.; uniform float kryti = .74; uniform float sloup = 1.;   // sloup = šířka zlaté cesty pod světlem
varying vec3 w;
// hladký šum: osmibitová textura by čáry mramorování roztrhala na schody
float hs(vec2 p) { p = fract(p * vec2(.1031, .1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float SR(vec2 q) { q *= 9.; vec2 i = floor(q), f = fract(q); f = f * f * f * (f * (f * 6. - 15.) + 10.); return mix(mix(hs(i), hs(i + vec2(1, 0)), f.x), mix(hs(i + vec2(0, 1)), hs(i + 1.), f.x), f.y); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	vec3 e = normalize(w - CAMERA_POSITION_WORLD); float dal = length(w - CAMERA_POSITION_WORLD);
	vec2 v1 = vec2(SR(w.xz * .035 + TIME * vec2(.006, .003)), SR(w.zx * .035 + .5 - TIME * .004)) - .5, v2 = vec2(SR(w.xz * .11 - TIME * vec2(.008, .011)), SR(w.zx * .11 + .3 + TIME * .007)) - .5; v2 *= smoothstep(80., 30., dal); vec3 n = normalize(vec3((v1.x * .7 + v2.x * .5) * .14, 1., (v1.y * .7 + v2.y * .5) * .14));
	vec3 r = reflect(e, n); r.y = abs(r.y); float fr = .05 + .95 * pow(1. - clamp(dot(-e, n), 0., 1.), 4.);
	// mramorování: barvy plavou po hladině a stáčejí se do prstenců
	vec2 u = w.xz * .022; u += (vec2(SR(u * .55 + TIME * .0016), SR(u.yx * .55 + .4 - TIME * .001)) - .5) * .9; float d = SR(u * .5 - TIME * .0012) * .75 + SR(u * 1.1 + TIME * .002) * .25; float k = d * 9., l = abs(fract(k) - .5) * 2., fw = fwidth(k) * 1.5, cis = floor(k);
	float cara = smoothstep(.10 + fw, .03, l) * smoothstep(1.2, .2, fw); vec3 hb = .5 + .5 * cos(6.283 * (vec3(.02, .36, .62) + cis * .19)); vec3 ink = vec3(.010, .007, .024) * (1. + 1.2 * fract(cis * .37)); ink += cara * mix(vec3(.16, .08, .36), hb * .34, .5) * step(.35, fract(cis * .618));
	vec3 pestre = pow(mix(hb, vec3(1., .66, .60), .46), vec3(1.8)) * 1.0; pestre = mix(pestre, vec3(1., .96, .86), cara * .7); ink = mix(ink, pestre, usvit * (.75 + .25 * smoothstep(.3, .7, d)));
	vec3 obl = mix(dole, nahore, smoothstep(.0, .45, r.y)); vec3 c = ink + obl * fr * mix(.75, .35, usvit);
	vec3 kl = normalize(lampa - w); float s = max(dot(r, kl), 0.); float tr = smoothstep(.9925, .9985, s) * 1.5 + smoothstep(.955, .995, s) * .30 + pow(s, 22.) * .10; c += b_lampy * tr * svit;
	vec2 kv = normalize(lampa.xz - CAMERA_POSITION_WORLD.xz), ev = normalize(e.xz); float uh = abs(ev.x * kv.y - ev.y * kv.x) + step(dot(ev, kv), 0.); vec2 t1 = vec2(dot(w.xz, vec2(-kv.y, kv.x)), dot(w.xz, kv)); float jis = SR(t1 * vec2(.05, .30) + TIME * vec2(.004, .03)) * .6 + SR(t1 * vec2(.12, .62) - TIME * vec2(.01, .02)) * .4;
	float sl = exp(-pow(uh / (.052 * sloup), 2.)); c += b_lampy * (smoothstep(.62 - sl * .22, .70 - sl * .22, jis) * sl * 1.25 + exp(-pow(uh / (.11 * sloup), 2.)) * .10) * svit * smoothstep(4., 30., dal);   // zlatý sloupec pod lampou
	vec3 r2 = reflect(e, normalize(vec3((v1.x + v2.y * .6) * 1.1, 1., (v1.y - v2.x * .6) * 1.1))); float ob = smoothstep(.02, .06, abs(fract(r2.x * 1.3 + r2.z * .9) - .5) - .40) * smoothstep(.45, .75, r2.y); c += mix(vec3(.30, .24, .62), vec3(.95, .75, .62), smoothstep(-.2, .5, r2.x)) * ob * .16 * smoothstep(60., 34., dal);   // rozmazané odlesky oken
	float m = malba(vec3(w.x, 0., w.z)); ALBEDO = c; ALPHA = clamp(mix(kryti, .93, usvit) + tr * .3 + cara * .1, 0., 1.);
}
