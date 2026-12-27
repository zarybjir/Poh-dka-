shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled;
uniform sampler2D obraz : source_color, hint_default_white; uniform float cislo = 0.; uniform float mam = 0.;
void vertex() { VERTEX.z += sin(VERTEX.y * 5. + TIME * 3.) * .035 + VERTEX.x * VERTEX.x * .35; }
void fragment() {
	vec2 u = UV; float tr = .035 + .02 * sin(u.y * 41. + cislo) + .015 * sin(u.y * 97.); vec3 c = vec3(.98, .93, .80); vec2 o = (u - vec2(.12, .10)) / vec2(.76, .52);
	if (all(greaterThan(o, vec2(0.))) && all(lessThan(o, vec2(1.)))) c = mix(texture(obraz, o).rgb, vec3(.98, .93, .80), .12);
	float r = fract((u.y - .68) * 14.); if (u.y > .68 && u.y < .92 && u.x > .14 && u.x < .84 - .2 * step(.85, u.y)) c = mix(c, vec3(.35, .25, .35), smoothstep(.3, .36, r) * smoothstep(.6, .54, r) * .7);
	ALBEDO = vec3(0.); EMISSION = pow(mix(c, vec3(dot(c, vec3(.33))), mam * .7), vec3(1.6)); ALPHA = step(tr, u.x); ALPHA_SCISSOR_THRESHOLD = .5; 
}
