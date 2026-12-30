shader_type spatial;
render_mode cull_back, unshaded;
// Korálek světla: střed svítí doběla, okraj drží barvu.
uniform vec3 barva : source_color = vec3(1.);
void fragment() { float f = clamp(dot(NORMAL, VIEW), 0., 1.); float n = .5 + .5 * (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y; ALBEDO = mix(barva * (.62 + .5 * n), vec3(1.25, 1.2, 1.1), pow(f, 4.) * .55); }
