shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 c = vec3(1.0);
void fragment() { ALBEDO = c * (0.82 + 0.18 * sin(TIME * 5.0)); }
