shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Jezero na vyhlídce: zrcadlí malovanou oblohu i se sluncem, u břehu hory s topoly. breh = poloha dalekého břehu ve směru výhledu.
#include "obloha.gdshaderinc"
uniform float breh = 0.; uniform vec3 hory : source_color = vec3(.4, .2, .4);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	vec3 d = normalize(wp - CAMERA_POSITION_WORLD); float x = (wp.x + wp.z) * .7071, z = (wp.x - wp.z) * .7071;
	float v = texture(g_sum, vec2(x * .035, z * .16 + TIME * .012)).r - .5, v2 = texture(g_sum, vec2(x * .11 - TIME * .01, z * .5)).g - .5; float y = -d.y * .62 + (v * .5 + v2 * .5) * .035;
	vec3 c = nebe(vec3(d.x + (v2 * .006) * .7071, max(y, .004), d.z + (v2 * .006) * .7071), CAMERA_POSITION_WORLD);
	float cz = (CAMERA_POSITION_WORLD.x - CAMERA_POSITION_WORLD.z) * .7071, k = (CAMERA_POSITION_WORLD.y - wp.y) * (1. / max(z - cz, 1.) - 1. / max(breh - cz, 1.)); float ax = (d.x + d.z) * .7071 + v2 * .01;
	float sp = abs(fract(ax * 17. + sin(ax * 23.) * .7) - .5) * 2.; float kr = .052 + .022 * sin(ax * 19. + 1.) + .035 * smoothstep(.62, .95, sp) + v * .012; float hr = smoothstep(kr + .004, kr - .004, k); c = mix(c, mix(hory, hory * .55, smoothstep(.06, .0, k)), hr * .86);
	float sl = abs((d.x + d.z) * .7071 - luna.x) / luna.z; c += vec3(1., .72, .40) * smoothstep(.60, .74, v + v2 + .62) * exp(-sl * sl * .9) * 1.1 * (1. - hr * .6) + vec3(1., .85, .7) * smoothstep(.72, .80, v2 + v * .6 + .55) * .22 * (1. - hr * .7);
	ALBEDO = c * .94; ALPHA = 1.;
}
