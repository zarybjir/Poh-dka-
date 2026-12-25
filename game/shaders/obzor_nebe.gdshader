shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Obloha na vyhlídce: plocha daleko za scénou.
#include "obloha.gdshaderinc"
uniform float vidno = 0.; uniform vec3 mlhy : source_color = vec3(.5);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() { vec3 d = normalize(wp - CAMERA_POSITION_WORLD); vec3 c = nebe(vec3(d.x, max(d.y, 0.), d.z), CAMERA_POSITION_WORLD); c = mix(c, mix(dole, mlhy, .35), smoothstep(.05, -.10, d.y)); ALBEDO = mix(mlhy, c, vidno); }
