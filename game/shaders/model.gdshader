shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "ton.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform float meritko = .5;
uniform float vitr = 0.;
uniform float svit = 0.;
uniform float ciste = 0.;
uniform float vzdy = 0.;                         // 1 = vždy vybarvené (postavy)
instance uniform vec4 odstin : source_color = vec4(1.);
instance uniform vec4 zablesk = vec4(1., 1., 1., 0.);
instance uniform float sytost = 1.;
instance uniform float zar = 0.;               // vlastní záře (sběratelské věci ve tmě)
varying vec3 lp; varying vec3 ln; varying vec3 wp; varying vec3 wn;
void vertex() {
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = VERTEX * sc; ln = NORMAL;
	vec3 o = MODEL_MATRIX[3].xyz; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	if (vitr > 0.) {
		float h = max(0., w.y - o.y); float t = TIME * 1.5 + o.x * .35 + o.z * .27;
		vec3 d = vec3(sin(t) + .4 * sin(t * 2.7 + w.y), 0., cos(t * .8) + .3 * sin(t * 3.1 + w.x)) * .012 * vitr * h * min(h, 3.);
		vec2 q = w.xz - g_hrac.xz; float r = length(q); if (h < 1.2 && abs(w.y - g_hrac.y) < 1.5) d.xz += normalize(q + .001) * smoothstep(.75, .1, r) * h * .8 * step(vitr, 2.) * step(1.5, vitr);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(w + d, 1.)).xyz; w += d;
	}
	wp = w; wn = normalize((MODEL_MATRIX * vec4(NORMAL / (sc * sc), 0.)).xyz);
}
void fragment() {
	vec3 t = ciste > .5 ? vec3(1.) : trirovina(tex, lp, normalize(ln), meritko);
	vec3 a = COLOR.rgb * t * odstin.rgb;
	float l = dot(a, vec3(.3, .59, .11)); a = mix(vec3(l), a, sytost);
	if (vzdy < .5) a = vybarvi(a, wp, wn);
	a = mix(a, zablesk.rgb, zablesk.a);
	float f = vzdy > .5 ? 0. : mlha(wp);
	ALBEDO = a * (1. - f);
	float rim = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.) * clamp(NORMAL.y * .6 + .5, 0., 1.);
	EMISSION = a * zar + a * svit * (.85 + .15 * sin(TIME * 2.4 + wp.x)) + a * rim * .22 + g_mlha.rgb * f + zablesk.rgb * zablesk.a * .3;
	ROUGHNESS = ciste > .5 ? .5 : 1.;
}
#define DOSVIT vzdy
#include "ton_svetlo.gdshaderinc"
