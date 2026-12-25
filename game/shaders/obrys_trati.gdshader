shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Tužkový obrys trati: vidět jen mezi gumou a tužkou.
global uniform sampler2D g_sum : filter_linear_mipmap, repeat_enable;
uniform float od = -99.; uniform float do_ = 0.; varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() { if (wp.x > do_ || wp.x < od) discard; float n = texture(g_sum, wp.xz * .9).r; ALBEDO = vec3(.17, .14, .34); ALPHA = smoothstep(.5, .3, abs(UV.y - .5)) * (.55 + .45 * smoothstep(.3, .6, n)) * .85; }
