shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Barevný balónek v MultiMesh: barva instance, odlesk a jemné prosvícení.
void fragment() { float r = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.); vec3 c = COLOR.rgb; ALBEDO = c * .85; EMISSION = c * (.16 + .30 * r) + vec3(1.) * smoothstep(.93, .97, dot(NORMAL, normalize(VIEW + vec3(-.5, .7, .2)))) * .5; ROUGHNESS = 1.; }
