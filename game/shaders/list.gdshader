shader_type spatial;
uniform float strana = 0.; uniform float sem = 0.;
varying vec3 lp; varying vec3 ln;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float okraj(float d) { float f = fwidth(d) + .002; return smoothstep(f, -f, d); }
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 pa = pow(vec3(.98, .94, .82), vec3(2.2)), b = strana < .5 ? pow(vec3(.90, .20, .26), vec3(2.2)) : pow(vec3(.16, .42, .88), vec3(2.2)); vec3 c = pa;
	if (abs(ln.y) > .5) {
		vec2 p = lp.xz; vec2 e = abs(p); float o = max(e.x, e.y); float y = (p.y + 1.) / .17, r = floor(y), x = p.x + 1.; float w = h21(vec2(floor(x * 5. + h21(vec2(r, sem)) * 4.), r + sem));
		c = mix(c, pow(vec3(.45, .36, .42), vec3(2.2)), okraj(abs(fract(y) - .5) * .17 - .014) * step(.2, w) * step(.24, x) * step(x, 1.76) * .55);
		c = mix(c, b, okraj(.90 - o)); vec2 z = p; float q = length(z), a = atan(z.y, z.x); c = mix(c, pa, okraj(q - .60)); c = mix(c, b, okraj(abs(q - .55) - .035));
		if (strana < .5) { c = mix(c, b, okraj(q - .20)); c = mix(c, b, okraj(abs(fract(a * 8. / 6.2832) - .5) * q * .785 - .045) * step(.27, q) * step(q, .43)); }     // sluníčko
		else c = mix(c, b, okraj(max(q - .38, .33 - length(z - vec2(.17, -.10)))));                                                                                          // měsíc
	} else c = mix(pa * .75, pa * .5, step(.5, fract(lp.y * 40.)));
	ALBEDO = c; ROUGHNESS = .85; SPECULAR = .2;
}
