shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Obloha na vyhlídce: plocha daleko za scénou.
#include "obloha.gdshaderinc"
uniform float vidno = 0.; uniform float noc = 0.; uniform vec3 mlhy : source_color = vec3(.5);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() { vec3 d = normalize(wp - CAMERA_POSITION_WORLD); vec3 c = nebe(d, CAMERA_POSITION_WORLD); c = mix(c, mix(dole, mlhy, .35), smoothstep(.05, -.10, d.y)); c = mix(mlhy, c, vidno);
	if (noc > 0.) {      // hvězdná noc nad oslavou
		vec2 g = vec2(atan(d.x, d.z) * 34., d.y * 38.), b = floor(g); float h = fract(sin(dot(b, vec2(127.1, 311.7))) * 43758.5), h2 = fract(h * 57.3); vec2 s = g - b - vec2(.2 + .6 * h, .2 + .6 * h2);
		vec3 n = mix(vec3(.20, .17, .42), vec3(.03, .05, .17), smoothstep(-.05, .45, d.y)) + vec3(1., .95, .8) * step(.62, h2) * smoothstep(.16, .02, length(s)) * (.7 + .3 * sin(TIME * 2. + h * 40.)); c = mix(c, n, noc); }
	ALBEDO = c; }
