shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Měkká záře za obří věcí: čtverec čelem ke kameře, papírové paprsky se pomalu otáčejí.
global uniform sampler2D g_sum : filter_linear_mipmap, repeat_enable;
uniform vec3 barva : source_color = vec3(.5, .8, 1.); uniform float sila = .5; uniform float paprsky = .4;
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment() { vec2 q = UV * 2. - 1.; float r = length(q), a = atan(q.y, q.x) / 6.2832; float p = smoothstep(.40, .62, texture(g_sum, vec2(a * 2., .3 + TIME * .004)).g); ALBEDO = barva * sila * pow(max(0., 1. - r), 1.8) * (1. - paprsky + paprsky * 2. * p); }
