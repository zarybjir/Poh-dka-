shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Ohebná končetina: válec (y 0..1) podél křivky a-b-c. Rukáv a nohavice jsou volnější a pletené, kůže plstěná; inkoustové postavy se lesknou.
#include "ton.gdshaderinc"
#include "odlesk.gdshaderinc"
#include "vlna.gdshaderinc"
uniform float druh = 0.;     // 0 vlna, 1 inkoust, 2 plst bez pleteniny
uniform float vrstva = 0.;
instance uniform vec3 ka = vec3(0.); instance uniform vec3 kb = vec3(0., -.1, 0.); instance uniform vec3 kc = vec3(0., -.2, 0.);
instance uniform vec4 b0 : source_color = vec4(1.); instance uniform vec4 b1 : source_color = vec4(1.);
instance uniform float pruhledne = 0.;          // rozpíjí se před hrdinou (obří ruka, boss)
instance uniform vec3 pol = vec3(.03, .03, .5);   // poloměr na začátku, na konci, kde končí rukáv
varying float vt; varying vec3 wp; varying vec3 wn; varying vec3 lp; varying float va; varying vec3 nn;
void vertex() {
	float t = VERTEX.y; vec3 p = mix(mix(ka, kb, t), mix(kb, kc, t), t); vec3 d = normalize(mix(kb - ka, kc - kb, t) + vec3(0., -.0001, 0.));
	vec3 r = normalize(cross(d, vec3(.13, .05, 1.))); vec3 u = cross(r, d); float R = mix(pol.x, pol.y, t); bool sat = distance(b0.rgb, b1.rgb) > .02 && pol.z < .95;
	if (sat) R = t < pol.z ? pol.x * mix(1.08, 1.42, t / pol.z) : mix(pol.x * .86, pol.y, (t - pol.z) / (1. - pol.z));
	float ohyb = length(kc - ka) / max(.001, length(kb - ka) + length(kc - kb)); R *= mix(1.12, .97, ohyb); R *= sqrt(clamp(t / .07, 0., 1.));
	vec3 n = r * VERTEX.x + u * VERTEX.z; VERTEX = p + n * (R + vrstva * .009) - vec3(0., vrstva * .003, 0.); NORMAL = n; vt = t; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * n);
	va = atan(UV.x, UV.y); lp = vec3(UV.x, 0., UV.y) * R + vec3(0., t * (length(kb - ka) + length(kc - kb)) * .5 + pol.x, 0.); POSITION = poloha(PROJECTION_MATRIX, VIEW_MATRIX, INV_VIEW_MATRIX, wp);
}
void fragment() {
	if (pruhledne > .5 && !IN_SHADOW_PASS && pruhled_stena(wp, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) discard;
	bool kuze = vt > pol.z; vec3 a = kuze ? b1.rgb : b0.rgb; float ao = 1., dal = length(fwidth(lp)); nn = NORMAL; vec3 e = vec3(0.); float nv = clamp(dot(NORMAL, VIEW), 0., 1.);
	if (druh > .5 && druh < 1.5) { vec3 r = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.)).xyz); e = okoli(r, 1.) * (.16 + .84 * pow(1. - nv, 4.)) * .85; a *= .75; }
	else {
		float c = chlup(lp, 95.);
		if (!kuze && druh < .5) { vec2 o = ocko(vec2(atan(lp.x, lp.z) * 1.90986, lp.y * 62.)); float k = smoothstep(.016, .005, dal); nn = hrbol(VERTEX, NORMAL, o.x * .0065 * k); ao = mix(.86, mix(.42, 1.06, o.y), k); c = o.x * .7 + c * .7; }
		else ao = vrstva > 0. ? mix(.80, 1.14, vrstva) : .90 + .10 * c;
		if (vrstva > 0. && c < vrstva) discard; if (kuze && pol.z < .95) ao *= mix(.62, 1., smoothstep(0., .12, vt - pol.z));
		e = (a * .55 + g_obzor.rgb * .22) * pow(1. - nv, 2.6) * (.45 + .55 * clamp(wn.y + .35, 0., 1.)) * mix(1., 1.5, vrstva);
	}
	ALBEDO = a * ao; EMISSION = e; ROUGHNESS = 1.;
}
#define DOSVIT 1.
#define NN nn
#define TEPLO .55
#include "ton_svetlo.gdshaderinc"
