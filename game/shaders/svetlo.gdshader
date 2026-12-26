shader_type spatial;
render_mode cull_disabled, unshaded;
// Svítící části staveb: nasvícené hrany, obrazovky, výstražná světla.
#include "city_common.gdshaderinc"
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float k = UV2.y, s = UV2.x, a = 1.0;
	vec3 c = COLOR.rgb;
	if (k > 0.12 && k < 0.37) { float f = fract(wtime / 1.7 + floor(wpos.y * 0.1) * 0.13); a = 0.12 + smoothstep(0.0, 0.12, f) * smoothstep(0.62, 0.45, f) * 1.6; }
	else if (k > 0.37 && k < 0.62) c *= 0.55 + 0.45 * cos(vec3(0.0, 2.1, 4.2) + wtime * 0.35 + wpos.y * 0.014) + 0.25;
	else if (k > 0.62) { vec2 q = floor(UV * 0.7); a = 0.25 + 2.6 * step(0.93, hash12(q + floor(wtime * 7.0) * 1.7)); }
	ALBEDO = c * (0.18 * (1.0 - noc) * (sky_amb + 0.2) + s * a * 5.0 * noc * svit);
}
