shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Gumová končetina: válec (y 0..1) ohnutý podél křivky a-b-c.
#include "ton.gdshaderinc"
instance uniform vec3 ka = vec3(0.); instance uniform vec3 kb = vec3(0., -.1, 0.); instance uniform vec3 kc = vec3(0., -.2, 0.);
instance uniform vec4 b0 : source_color = vec4(1.); instance uniform vec4 b1 : source_color = vec4(1.);
instance uniform vec3 pol = vec3(.03, .03, .5);   // poloměr na začátku, na konci, kde se mění barva
varying float vt; varying vec3 wp;
void vertex() {
	float t = VERTEX.y; vec3 p = mix(mix(ka, kb, t), mix(kb, kc, t), t); vec3 d = normalize(mix(kb - ka, kc - kb, t) + vec3(0., -.0001, 0.));
	vec3 r = normalize(cross(d, vec3(.13, .05, 1.))); vec3 u = cross(r, d); float R = mix(pol.x, pol.y, t);
	float ohyb = length(kc - ka) / max(.001, length(kb - ka) + length(kc - kb)); R *= mix(1.12, .97, ohyb); R *= sqrt(clamp(t / .09, 0., 1.));
	vec3 n = r * VERTEX.x + u * VERTEX.z; VERTEX = p + n * R; NORMAL = n; vt = t; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}
void fragment() {
	vec3 a = mix(b0.rgb, b1.rgb, step(pol.z, vt)) * (.86 + .14 * vt);
	float rim = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.) * clamp(NORMAL.y * .6 + .5, 0., 1.);
	ALBEDO = a; EMISSION = a * rim * .22; ROUGHNESS = 1.;
}
#define DOSVIT 1.
#include "ton_svetlo.gdshaderinc"
