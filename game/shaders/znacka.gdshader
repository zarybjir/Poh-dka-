shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform vec3 barva : source_color; uniform float k = 0.;
void fragment() { vec2 u = UV * 2. - 1.; float d = length(u); float a = atan(u.y, u.x); float w = .9 + .04 * sin(a * 7. + TIME * 4.); float ring = smoothstep(w, w - .04, d) * smoothstep(w - .16, w - .10, d); float f = smoothstep(w * k, w * k - .05, d) * .55; ALBEDO = barva; ALPHA = clamp(ring * .95 + f + .12 * step(d, w), 0., 1.); }
