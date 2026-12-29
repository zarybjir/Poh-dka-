shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// Vlasec: stuha natočená ke kameře, nikdy užší než zlomek obrazového bodu, slabost se převádí na průhlednost.
uniform vec3 svetlo = vec3(0.6);
uniform vec4 barva : source_color = vec4(0.85, 0.9, 0.88, 1.0);
uniform float sirka = 0.0011;
varying float kryt;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, c = INV_VIEW_MATRIX[3].xyz;
	vec3 d = normalize(mat3(MODEL_MATRIX) * NORMAL), k = c - p;
	float px = length(k) / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y) * 2.0;
	float s = max(sirka, px * 1.35);
	kryt = clamp(sirka / s * 2.2, 0.16, 1.0);
	p += normalize(cross(d, k)) * s * UV.x;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() { ALBEDO = barva.rgb * svetlo; ALPHA = kryt * (1.0 - UV.y); }
