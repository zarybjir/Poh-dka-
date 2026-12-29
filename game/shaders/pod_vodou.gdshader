shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled;
// Ryba nebo nástraha pod hladinou. Voda ve hře není průhledná, proto se obrys promítne na hladinu tam, kde ho oko přes lom světla vidí.
uniform sampler2D t_a : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform vec4 col : source_color = vec4(1.0);
uniform float hlad = 0.0;
uniform vec3 svetlo = vec3(0.5);
uniform float plav = 0.0;
uniform float rozkmit = 0.0;
uniform bool placata = false;
uniform float dohled = 2.6; // hloubka, ve které obrys slábne na třetinu
varying float hl;
varying float pohl;
varying vec2 xz;
void vertex() {
	vec3 v = VERTEX;
	if (rozkmit > 0.0) { float t = v.z + 0.5, o = rozkmit * (0.08 + t * t) * sin(plav - t * 5.2); if (placata) v.y += o; else v.x += o; }
	vec3 w = (MODEL_MATRIX * vec4(v, 1.0)).xyz, c = INV_VIEW_MATRIX[3].xyz;
	hl = max(hlad - w.y, 0.0);
	w.y = hlad - hl * 0.75; // lom zdvihne dno
	vec3 r = w - c;
	float k = (hlad + 0.012 + 0.004 * exp(-hl) - c.y) / min(r.y, -0.02);
	vec3 q = c + r * min(k, 1.0);
	pohl = clamp(-normalize(r).y, 0.0, 1.0);
	xz = q.xz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(q, 1.0);
}
void fragment() {
	vec2 u = UV + 0.012 * vec2(sin(xz.x * 9.0 + TIME * 2.1), cos(xz.y * 8.0 + TIME * 1.7));
	vec4 a = texture(t_a, u) * col;
	vec3 e = exp(-hl * vec3(0.75, 0.32, 0.36));
	ALBEDO = a.rgb * svetlo * e * 0.75;
	ALPHA = exp(-hl / dohled) * smoothstep(0.03, 0.38, pohl) * 0.92;
}
