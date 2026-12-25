// Čirý led: praskliny v několika hloubkách, bubliny a pod nimi veliká velryba se svítícími skvrnami. Vyžaduje g_sum.
uniform vec4 ryba = vec4(0.);      // x, z, úhel, délka
// Do souřadnic velryby: x podél těla (hlava +), y napříč, délka 1.
vec2 k_rybe(vec2 p) { p -= ryba.xy; float c = cos(ryba.z), s = sin(ryba.z); p = vec2(p.x * c + p.y * s, p.y * c - p.x * s) / ryba.w; p.y += sin(p.x * 5. - TIME * 1.4) * .035 * (.6 - p.x); return p; }
float velryba(vec2 p) {
	float telo = length(vec2(p.x - .08, p.y * (2.5 + 2.2 * smoothstep(.25, -.45, p.x)))) - .36; float x = p.x + .50; float oc = max(abs(abs(p.y) - (-x) * 1.1 - .02) - .055 * smoothstep(-.17, .02, x) - .012, max(-x - .17, x - .02));
	float mach = sin(TIME * .9) * .05; vec2 q = vec2(p.x - .14 + abs(p.y) * (.75 + mach * 3.), abs(p.y) - .17); float pl = length(q * vec2(3.2, 1.)) - .13; float d = min(telo, min(oc, pl)); float kr = p.x + .44; return min(d, max(abs(p.y) - .035, max(-kr - .06, kr - .10)));   // tělo, ocas, ploutve, kořen ocasu
}
vec3 hlubina(vec3 w, vec3 v, mat4 iv) {
	vec3 e = normalize((iv * vec4(-v, 0.)).xyz); vec2 sm = e.xz / max(.2, -e.y); vec2 hl = w.xz + sm * 3.; vec3 c = mix(vec3(.015, .07, .24), vec3(.05, .30, .56), smoothstep(.25, .75, texture(g_sum, hl * .02).g)); float ka = abs(texture(g_sum, hl * .035 + TIME * .004).g - texture(g_sum, hl * .031 - TIME * .003).r); c += vec3(.05, .30, .38) * smoothstep(.07, .0, ka) * .55;
	if (ryba.w > .1) {
		vec2 p = k_rybe(w.xz + sm * 2.2); float d = velryba(p); float uv = smoothstep(.012, -.010, d); float hrb = smoothstep(.0, -.13, d);
		c += vec3(.06, .42, .52) * exp(-max(d, 0.) * 11.) * (1. - uv) * .8;                                 // záře kolem těla
		vec3 b = mix(vec3(.010, .035, .15), vec3(.05, .17, .44), hrb); b += vec3(.03, .10, .18) * smoothstep(.02, .0, abs(p.y)) * smoothstep(-.4, .1, p.x) * smoothstep(.42, .3, p.x); b += vec3(.10, .55, .70) * smoothstep(-.030, -.004, d) * .55;   // hřbet a prosvícený lem
		vec2 gp = p * vec2(15., 17.), gi = floor(gp), gf = fract(gp) - .5; float r = fract(sin(dot(gi, vec2(41.3, 289.1))) * 4758.5); vec2 o = (vec2(r, fract(r * 57.)) - .5) * .5; float sk = length(gf - o); float vel = .12 + .20 * fract(r * 13.); float zije = .65 + .35 * sin(TIME * 1.6 + r * 30. - p.x * 9.);
		b += vec3(.25, 1., .95) * (smoothstep(vel, vel - .07, sk) * 1.25 + exp(-sk * 6.) * .22) * step(.36, r) * zije * smoothstep(-.012, -.03, d);
		float ok = length(vec2(p.x - .31, abs(p.y) - .085)); b = mix(b, vec3(.95, 1., .92), smoothstep(.016, .012, ok)); b = mix(b, vec3(.01), smoothstep(.009, .007, ok)); c = mix(c, b, uv);
		vec2 bu = vec2(p.x + .62 + sin(p.y * 40.) * .01, p.y) * 13.; vec2 bi = floor(bu + vec2(TIME * .5, 0.)), bf = fract(bu + vec2(TIME * .5, 0.)) - .5; float br = fract(sin(dot(bi, vec2(12.98, 78.2))) * 4375.5); c += vec3(.4, .8, .9) * smoothstep(.05, .0, abs(length(bf) - .10 - .2 * br)) * step(.5, br) * smoothstep(1.4, .2, abs(bu.y)) * smoothstep(0., -1., bu.x) * smoothstep(-7., -2., bu.x) * .7;
	}
	for (int i = 0; i < 3; i++) { float h = float(i) * .45; vec2 p = w.xz + sm * h; float a = texture(g_sum, p * .10 + float(i) * .3).g, b = texture(g_sum, p * .13 - float(i) * .2).r; c = mix(c, vec3(.62, .88, 1.), smoothstep(.022, .004, abs(a - b)) * (.42 - .12 * float(i))); }
	vec2 bp = (w.xz + sm * .7) * 1.6; vec2 bi = floor(bp), bf = fract(bp) - .5; float r = fract(sin(dot(bi, vec2(12.98, 78.2))) * 4375.5); c += vec3(.5, .75, .9) * smoothstep(.12 * r, .12 * r - .05, length(bf - (r - .5) * .5)) * step(.62, r) * .7; return c;
}
