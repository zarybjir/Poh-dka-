shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Obří popsaná stránka na obzoru: linky, natržený okraj, dole do ní vzlíná inkoust, svítí na ni lampa.
#include "ton.gdshaderinc"
uniform vec2 roz = vec2(26., 12.); uniform vec2 lampa = vec2(-9., 9.); uniform float svit = 1.; uniform float usvit = 0.;
void fragment() {
	vec2 p = vec2((UV.x - .5) * roz.x, (1. - UV.y) * roz.y); float n = texture(g_sum, p * .09).g, n2 = texture(g_sum, p * .37).r; vec2 o = vec2(roz.x * .5 - abs(p.x), roz.y - p.y); float okr = min(o.x, o.y) - (n - .3) * .7 - (n2 - .5) * .18; if (okr < 0.) discard;
	float sv = .34 + 1.05 * exp(-length((p - lampa) * vec2(.8, 1.)) * .105) * svit; vec3 c = mix(vec3(.93, .83, .64), vec3(1., .95, .82), n) * (.94 + .1 * n2);
	float l = abs(fract((p.y - .55) / 1.75) - .5) * 1.75; c = mix(c, vec3(.42, .52, .78), smoothstep(.05, .02, .875 - l) * .55); c = mix(c, vec3(.86, .30, .34), smoothstep(.06, .03, abs(p.x + roz.x * .5 - 2.2)) * .6);
	c = mix(vec3(1., .97, .90), c, smoothstep(.0, .22, okr)); vec3 st = mix(vec3(.30, .20, .42), vec3(1., .80, .56), clamp(sv, 0., 1.)); c *= mix(st * sv, vec3(1.02, .92, .84), usvit);
	float vz = p.y - 1.5 - (texture(g_sum, vec2(p.x * .035, .3 + p.y * .012)).g - .35) * 5. - (n2 - .5) * .35; c = mix(vec3(.020, .012, .05), c, smoothstep(-.12, .10, vz)); c = mix(c, vec3(.30, .16, .46), smoothstep(.75, .0, vz) * smoothstep(-.1, .1, vz) * .55); ALBEDO = c;
}
