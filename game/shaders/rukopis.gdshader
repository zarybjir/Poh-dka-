shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Tah perem: UV.x = pořadí podél písma 0..1, viditelné až po hotovo. Čerstvý inkoust se u hrotu leskne.
uniform float hotovo = 1.; uniform vec3 barva : source_color = vec3(.07, .04, .20); uniform float svit = .35;
varying float q;
void vertex() { q = UV.x; }
void fragment() { if (q > hotovo) discard; float c = smoothstep(.03, 0., hotovo - q); ALBEDO = mix(barva, vec3(.30, .26, .62), c * smoothstep(.5, .2, abs(UV.y - .35))) * mix(.6, 1.3, svit); }
