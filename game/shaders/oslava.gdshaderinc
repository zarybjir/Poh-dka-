// Zrušená oslava (1. svět): každé místo má vlastní zem, cestu a stěny. Oblast = nejbližší kruh ze zony[].
// 1 hostina 2 kolotoč 3 gramofon 4 limonáda 5 městečko 6 balónky 7 dárky 8 pec 9 pozvánka 10 dort
uniform int zon = 0;
uniform vec4 zony[12];      // střed x, z, poloměr, druh
// x druh, y vzdálenost od hranice (0 na hranici), zw střed
vec4 oblast(vec2 p) {
	float a = 1e6, b = 1e6; vec3 k = vec3(1., 0., 0.); vec2 q = p + (texture(g_sum, p * .045).rg - .5) * 2.6;
	for (int i = 0; i < zon; i++) { float d = length(q - zony[i].xy) - zony[i].z; if (d < a) { b = a; a = d; k = vec3(zony[i].w, zony[i].xy); } else if (d < b) b = d; }
	return vec4(k.x, b - a, k.yz);
}
vec3 bonb(float h) { return h < .2 ? S(.96, .28, .40) : h < .4 ? S(1., .78, .22) : h < .6 ? S(.30, .62, .95) : h < .8 ? S(.42, .78, .46) : S(.72, .46, .90); }
float hvezd(vec2 q, float R, float r) { float w = abs(fract(atan(q.y, q.x) * 5. / 6.2832) - .5) * 2.; return length(q) - mix(R, r, w); }
// Poleva dortu podle patra: dole jahodová, uprostřed pistáciová, nahoře citronová.
vec3 patro(float y, vec3 a, vec3 b, vec3 c) { return mix(mix(a, b, smoothstep(2.55, 2.75, y)), c, smoothstep(5.05, 5.25, y)); }
vec3 ob_zem(int o, vec2 p, vec2 st, vec3 s, float y) {
	vec2 v = p - st; float r = length(v), a = atan(v.y, v.x);
	if (o == 1) {  // kostkovaný ubrus s výšivkou
		vec2 q = step(.5, fract(p * .38)); vec3 c = mix(S(.99, .95, .92), S(.93, .30, .34), (q.x + q.y) * .5); c *= .93 + .10 * step(.5, fract((p.x + p.y) * 9.)); vec2 g = floor(p * .38 * 2.), f = fract(p * .38 * 2.) - .5;
		if (q.x + q.y < .5) { float rr = length(f), al = atan(f.y, f.x); c = mix(c, S(.36, .62, .90), okraj(rr - .17 - .06 * cos(al * 5.)) * step(.5, h21(g))); c = mix(c, S(1., .80, .30), okraj(rr - .06) * step(.5, h21(g))); }
		return c;
	}
	if (o == 2) {  // zem cirkusového stanu: paprsky od kolotoče
		float k = fract(a * 14. / 6.2832), w = step(.5, k); vec3 c = mix(S(1., .93, .84), S(.98, .60, .72), w); float e = min(abs(k - .5), min(k, 1. - k)) * 6.2832 / 14. * r; c = mix(c, S(1., .82, .36), cara(e, .035));
		float R = fract(r / 3.4); c = mix(c, S(.90, .30, .46), cara(abs(R - .5) * 3.4, .05)); vec2 g = floor(p * 1.7), f = fract(p * 1.7) - .5; float h = h21(g); if (h > .80) c = mix(c, bonb(fract(h * 31.)), okraj(hvezd(toc(h * 9.) * f, .20, .09)));
		return c * (.94 + .1 * s.r);
	}
	if (o == 3) {  // gramofonová deska
		float dr = sin(r * 34.), pas = smoothstep(.46, .5, abs(fract(r / 2.6) - .5)); float od = pow(abs(cos(a + 1.1)), 14.) + .6 * pow(abs(cos(a - .6)), 22.); vec3 c = S(.36, .27, .58) * (.92 + .12 * dr); c = mix(c, S(.24, .17, .42), pas); c += duha(a * .32 + r * .03) * od * .16 * (.6 + .4 * dr);
		vec2 g = floor(p / 1.9), f = p / 1.9 - g - .5; float h = h21(g); if (h > .62) { f = toc((h - .8) * 1.4) * f * 1.9; float n = min(length((f - vec2(-.10, .16)) * vec2(1., 1.35)) - .12, obdelnik(f - vec2(.0, -.10), vec2(.022, .28), .0)); n = min(n, obdelnik(f - vec2(.09, -.33), vec2(.10, .05), .02)); c = mix(c, bonb(fract(h * 17.)), okraj(n) * .85); }
		return c;
	}
	if (o == 4) {  // cukrový písek a kolečka citrusů
		vec3 c = mix(S(1., .90, .56), S(1., .96, .78), s.r) * (.93 + .12 * h21(floor(p * 26.))); vec2 g = floor(p / 2.2), f = (p / 2.2 - g - .5) * 2.2; float h = h21(g); f -= (vec2(h21(g + 5.), h21(g + 9.)) - .5) * .8;
		if (h > .45) { float R = length(f), al = atan(f.y, f.x) + h * 7.; vec3 k = h > .80 ? S(.62, .84, .30) : h > .62 ? S(1., .62, .16) : S(1., .84, .20); vec3 z = mix(k * .92, S(1., .98, .88), smoothstep(.43, .45, R)); z = mix(z, S(1., .98, .88), cara(abs(fract(al * 8. / 6.2832) - .5) * R * .785, .016) * step(R, .44)); z = mix(z, k * .85, smoothstep(.485, .50, R)); c = mix(c * mix(1., .76, okraj(R - .60)), z, okraj(R - .54)); }
		return c;
	}
	if (o == 5) {  // perník zdobený polevou
		vec3 c = mix(S(.66, .38, .20), S(.80, .50, .27), s.r) * (.92 + .14 * s.g); vec3 bi = S(.99, .96, .93); vec2 g = floor(p / 1.7), f = (p / 1.7 - g - .5) * 1.7; float h = h21(g); f = toc(h * 6.28) * f; float R = length(f), al = atan(f.y, f.x);
		if (h < .30) { vec2 q = f * 1.6; q.y += .10; float d = length(q - vec2(0., sqrt(abs(q.x)) * .52)) - .42; c = mix(c, S(.93, .26, .34), okraj(d + .10)); c = mix(c, bi, cara(abs(d), .045)); }
		else if (h < .62) { c = mix(c, bi, cara(abs(R - .42 - .05 * cos(al * 10.)), .035)); c = mix(c, bi, okraj(length(vec2(R - .22, (fract(al * 6. / 6.2832) - .5) * .23)) - .05)); }
		else c = mix(c, bi, cara(abs(fract(R * 2.6 - al / 6.2832) - .5) / 2.6, .034) * step(R, .52));
		return c;
	}
	if (o == 6) {  // nebe s obláčky
		vec3 c = mix(S(.46, .76, .98), S(.62, .86, 1.), s.g); float n = texture(g_sum, p * .055).r * .7 + texture(g_sum, p * .16).g * .3; float d = .50 - n; c = mix(c, S(.80, .92, 1.), smoothstep(.03, .0, d)); c = mix(c, S(1., .99, .97), smoothstep(.012, -.012, d + .035));
		vec2 g = floor(p / 2.4), f = (p / 2.4 - g - .5) * 2.4; float h = h21(g); if (h > .72 && n < .48) c = mix(c, S(1., .88, .42), okraj(hvezd(toc(h * 9.) * f, .22, .10))); return c;
	}
	if (o == 7) {  // balicí papír
		vec2 q = toc(.5) * p; vec2 g = floor(q / 1.15 + vec2(0., .5 * floor(q.x / 1.15))), f = fract(q / 1.15 + vec2(0., .5 * floor(q.x / 1.15))) - .5; float h = h21(g); vec3 c = S(.18, .66, .66) * (.94 + .10 * s.r); vec3 z = mod(g.x + g.y, 3.) < 1. ? S(1., .96, .86) : S(1., .82, .34); c = mix(c, z, okraj(mod(g.x, 2.) < 1. ? length(f) - .17 : hvezd(toc(h * 5.) * f, .27, .12))); return c * (1. - .10 * cara(abs(fract(q.y / 3.3) - .5) * 3.3, .02));
	}
	if (o == 8) {  // kuchyňské dlaždice s moukou
		vec2 g = floor(p / 1.1), f = abs(p / 1.1 - g - .5); vec3 c = mod(g.x + g.y, 2.) < 1. ? S(.98, .93, .84) : S(.96, .66, .46); c *= .95 + .08 * h21(g); c = mix(c, S(.86, .76, .66), smoothstep(.46, .49, max(f.x, f.y))); float mu = texture(g_sum, p * .09).b * .6 + texture(g_sum, p * .4).r * .4; return mix(c, S(1., .99, .96), smoothstep(.54, .66, mu) * .9);
	}
	if (o == 9) {  // dopisní papír a konfety
		vec3 c = S(1., .95, .84) * (.95 + .07 * s.r); float y = p.y / .62, rd = floor(y); c = mix(c, S(.62, .74, .92), cara(abs(fract(y) - .5) * .62, .012) * .8); float w = h21(vec2(floor(p.x * 1.6 + h21(vec2(rd, 3.)) * 4.), rd)); float vl = (fract(y) - .36) * .62 - .07 * sin(p.x * 17. + w * 20.) * (.5 + w); c = mix(c, S(.30, .28, .62), cara(abs(vl), .020) * step(.45, w) * .75);
		vec2 g = floor(p / .8), f = (p / .8 - g - .5) * .8; float h = h21(g + 3.); if (h > .62) c = mix(c, bonb(fract(h * 23.)), okraj(h > .8 ? length(f) - .085 : obdelnik(toc(h * 30.) * f, vec2(.10, .045), .01))); return c;
	}
	if (o == 10) {  // růžová poleva s krajkou a cukrovým posypem
		vec3 c = mix(patro(y, S(.98, .62, .74), S(.62, .86, .66), S(1., .82, .42)), patro(y, S(1., .74, .82), S(.74, .93, .76), S(1., .90, .60)), s.r); vec2 q = toc(.785) * p / 2.; vec2 f = fract(q) - .5; float d = abs(abs(f.x) + abs(f.y) - .5) * 1.41; c = mix(c, S(1., .97, .95), cara(abs(d - .02 * sin((f.x - f.y) * 40.)), .026)); c = mix(c, S(1., .84, .42), okraj(length(abs(f) - vec2(.5, .0)) - .07) + okraj(length(abs(f) - vec2(.0, .5)) - .07));
		vec2 g = floor(p / .55), e = (p / .55 - g - .5) * .55; float h = h21(g); e = toc(h * 40.) * e; if (h > .55) c = mix(c, bonb(fract(h * 29.)), okraj(length(vec2(max(abs(e.x) - .055, 0.), e.y)) - .026)); return c;
	}
	return vrsek_zaklad(1, p, s, vec3(1.));
}
vec3 ob_cesta(int o, vec2 p, vec2 st, vec3 s, vec3 sus) {
	if (o == 2) { vec3 c = S(.84, .16, .30) * (.92 + .14 * s.r); vec2 f = fract(p / .9) - .5; return mix(c, S(1., .82, .36), okraj(hvezd(f, .19, .085))); }
	if (o == 3) {  // klaviatura
		float u = p.y > 1.4 && p.y < 14. ? p.y : p.x, v = p.y > 1.4 && p.y < 14. ? p.x : -p.y; float k = u / .62, i = floor(k), f = abs(fract(k) - .5); vec3 c = S(1., .98, .94) * (.90 + .10 * smoothstep(.5, .40, f)); c = mix(c, S(.30, .24, .40), smoothstep(.46, .485, f)); float b = mod(i, 7.); float w = fract(v / 2.6 + .5); vec2 q = vec2((fract(k + .5) - .5) * .62, (w - .25) * 2.6); float jm = mod(floor(k + .5), 7.);
		if (jm != 0. && jm != 3.) c = mix(c, S(.17, .13, .27) * (1. + .8 * smoothstep(.06, .02, abs(q.x - .05))), okraj(obdelnik(q, vec2(.17, .62), .05))); return c; }
	if (o == 6) { float k = p.y / .5; return mix(vec3(1.), duha(floor(k) * .13) * 1.15, .62) * (.95 + .08 * s.r) * (1. - .25 * cara(abs(fract(k) - .5) * .5 - .23, .012)); }
	if (o == 7) { float k = fract((p.x + p.y) * .7); vec3 c = mix(S(.92, .20, .40), S(.99, .42, .56), smoothstep(.2, .5, k) * smoothstep(1., .7, k)); return c; }
	if (o == 9) { vec2 g = floor(p / vec2(1.2, .9)), f = (p / vec2(1.2, .9) - g - .5) * vec2(1.2, .9); float h = h21(g); vec3 c = mix(S(.99, .98, .95), sus, .35); float d = obdelnik(f, vec2(.54, .39), .02) + .02 * cos(f.x * 60.) * cos(f.y * 60.); vec3 z = mix(S(.99, .97, .92), bonb(h), okraj(obdelnik(f, vec2(.42, .27), .02)) * .8); return mix(S(.90, .82, .70), z, okraj(d)); }
	return sus;
}
// u podél stěny, dz od horní hrany; stejné vstupy jako stena()
vec3 ob_stena(int o, float u, float y, float dz, float mx, vec3 n, vec3 s) {
	float hl = clamp(-y * .12 + .25, 0., 1.); vec3 c; vec3 bi = S(.99, .96, .93);
	if (o == 2) { float k = floor(u / .62); c = mod(k, 2.) < 1. ? bi : S(.90, .24, .38); c *= .84 + .2 * sin(fract(u / .62) * 3.1416); float v = .34 - .16 * abs(sin(u / .62 * 3.1416)); float d = dz - v - .10; c = mix(c, mix(S(.96, .30, .44), S(1., .80, .34), step(.5, fract(u / 1.24))), okraj(d)); c = mix(c, S(1., .86, .44), cara(abs(d), .03)); }
	else if (o == 3) { float t = fract(-y * 4.), i = floor(-y * 4.), h = h21(vec2(i, 3.)); c = mix(S(.20, .15, .33), S(.34, .26, .52), smoothstep(.0, .5, t)); c = mix(c, bonb(h), step(abs(t - .5), .20) * .8); if (dz < .72) { float k = u / .34, f = abs(fract(k) - .5); c = bi * (1. - .5 * smoothstep(.44, .48, f)); float jm = mod(floor(k + .5), 7.); if (jm != 0. && jm != 3. && dz < .44) c = mix(c, S(.14, .11, .22), okraj(abs((fract(k + .5) - .5) * .34) - .10)); c *= 1. - .5 * smoothstep(.62, .72, dz); } }
	else if (o == 4) { float t = fract(-y * .8 + .06 * sin(u * 1.7)); c = mix(S(1., .60, .16), S(1., .88, .34), t); vec2 g = floor(vec2(u, y) * 2.4), f = fract(vec2(u, y) * 2.4) - .5; float h = h21(g); c = mix(c, S(1., .97, .80), cara(abs(length(f - (h - .5) * .4) - .10 - .10 * h), .03) * step(.45, h)); c = mix(c, bi, okraj(dz - .20 - .07 * sin(u * 5.) - .05 * sin(u * 11.))); }
	else if (o == 5) {  // perníkové domky s okny
		float w = 2.3, k = floor(u / w), f = (fract(u / w) - .5) * w, h = h21(vec2(k, 2.)); c = mix(S(.58, .32, .17), S(.72, .43, .22), h) * (.92 + .16 * s.r); c = mix(c, bi, cara(abs(abs(f) - w * .5), .05)); float yy = mod(dz, 1.45); vec2 q = vec2(f, yy - .85); if (mx > 1.2) { float ok = obdelnik(q, vec2(.30, .34), .12); c = mix(c, S(1., .80, .34) * 1.25, okraj(ok)); c = mix(c, bi, max(cara(abs(ok), .045), max(cara(abs(q.x), .022), cara(abs(q.y), .022)) * step(ok, 0.))); }
		float zz = abs(fract(u * 1.9) - .5) * .28; c = mix(c, bi, cara(abs(dz - .14 - zz), .035)); }
	else if (o == 6) { float w = .95, k = floor(u / w), f = fract(u / w); c = mix(vec3(1.), duha(k * .137), .80) * 1.1; c *= .62 + .5 * sin(f * 3.1416); c = mix(c, bi, cara(abs(fract(-y * .5) - .5) * 2., .10)); }
	else if (o == 7) {  // naskládané dárky
		float w = 2.6, k = floor(u / w), f = (fract(u / w) - .5) * w, h = h21(vec2(k, 7.)); vec3 z = bonb(h), z2 = bonb(fract(h + .43)); vec2 g = fract(vec2(f, y) * 2.) - .5; c = mix(z, bi, okraj(h > .5 ? length(g) - .17 : abs(g.x) - .12) * .75); c = mix(c, z2, okraj(abs(f) - .19)); c *= 1. - .25 * cara(abs(abs(f) - .19), .02); c = mix(c, z * .72, smoothstep(.0, .02, .36 - dz) * step(.19, abs(f)) * .0 + cara(abs(dz - .36), .025)); c *= 1. - .55 * cara(abs(abs(f) - w * .5), .03); }
	else if (o == 8) { vec2 q = vec2(u / .72, y / .36); float rd = floor(q.y); q.x += rd * .5; vec2 g = floor(q), f = (q - g - .5) * vec2(.72, .36); float h = h21(g); c = mix(bi * .96, mix(S(.80, .34, .22), S(.94, .52, .32), h), okraj(obdelnik(f, vec2(.33, .15), .05))); }
	else if (o == 9) { float t = fract(-y * 5.), i = floor(-y * 5.); c = mix(S(.99, .94, .84), S(.90, .84, .76), h21(vec2(i, 5.))) * (.80 + .22 * smoothstep(0., .4, t)); if (dz < .40) { float k = fract((u + dz * 1.2) / 1.5); c = k < .25 ? S(.90, .22, .30) : k < .5 ? bi : k < .75 ? S(.24, .42, .86) : bi; } }
	else if (o == 10) { c = mix(patro(y, S(.95, .46, .62), S(.46, .76, .54), S(.98, .72, .28)), patro(y, S(1., .62, .74), S(.60, .86, .66), S(1., .82, .42)), s.r); float w = 1.7, f = fract(u / w) - .5; float g = .30 + .42 * (1. - 4. * f * f); c = mix(c, bi, cara(abs(dz - g), .085)); c = mix(c, S(.90, .22, .36), okraj(length(vec2(abs(f) - .5, 0.) * w + vec2(0., dz - .28)) - .13)); float t = fract(-y * .5); c = mix(c, bi, cara(abs(t - .92) * 2., .10)); vec2 pe = vec2(fract(u * 3.) - .5, (t - .92) * 6.); c = mix(c, S(1., .84, .44), okraj(length(pe) - .26)); }
	else return stena(1, u, y, dz, mx, n, s);
	return mix(c, c * S(.60, .48, .80), hl);
}
