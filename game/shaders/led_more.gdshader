shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Zamrzlé moře kolem ostrůvků: stejná hloubka a velryba jako pod ledem na cestě, navrch jazyky navátého sněhu a odlesk oblohy.
#include "ton.gdshaderinc"
#include "odlesk.gdshaderinc"
#include "hlubina.gdshaderinc"
uniform vec3 snih : source_color = vec3(.80, .88, 1.); uniform vec3 obloha : source_color = vec3(.2, .8, .75);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	vec3 c = hlubina(wp, VIEW, INV_VIEW_MATRIX); float nv = clamp(dot(NORMAL, VIEW), 0., 1.); vec3 r = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.)).xyz);
	float s = texture(g_sum, wp.xz * .030).g * .65 + texture(g_sum, wp.xz * .11).r * .35; float na = smoothstep(.575, .615, s); vec3 od = mix(okoli(r, .4), obloha * (.4 + .9 * smoothstep(.4, .65, texture(g_sum, vec2(wp.x + wp.z, 0.) * .012 + TIME * .003).g)), .55);
	c = mix(c, od, (.10 + .75 * pow(1. - nv, 4.)) * (1. - na)); c = mix(c, snih * (.72 + .3 * smoothstep(.575, .72, s)), na * .92); c += vec3(.5, .7, .9) * smoothstep(.02, .0, abs(s - .578)) * .25; float f = mlha(wp); ALBEDO = mix(c, g_mlha.rgb, f);
}
