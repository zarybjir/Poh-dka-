// Rovná čára s barvou z vrcholů, na kterou nepůsobí světlo (svítí přes EMISSION, důvod je u Fx.plna).
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled;
void vertex() { NORMAL = vec3(0., 1., 0.); COLOR.rgb = pow(COLOR.rgb, vec3(2.2)); }
void fragment() { ALBEDO = vec3(0.); EMISSION = COLOR.rgb; }
