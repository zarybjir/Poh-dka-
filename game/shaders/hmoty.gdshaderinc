// Pět hmot: 1 dort, 2 porcelán, 3 škrabací obrázek, 4 peřiny, 5 knihy. Vše počítané z polohy ve světě, bez textur.
#define S(r, g, b) pow(vec3(r, g, b), vec3(2.2))
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec3 duha(float h) { return pow(.56 + .44 * cos(6.2832 * (h + vec3(0., .33, .67))), vec3(1.7)); }
float cara(float d, float w) { float f = fwidth(d) + .002; return smoothstep(w + f, w - f, d); }          // čára o půlšířce w
float okraj(float d) { float f = fwidth(d) + .002; return smoothstep(f, -f, d); }                          // vnitřek, d < 0
float obdelnik(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.)) + min(max(q.x, q.y), 0.) - r; }
mat2 toc(float a) { float c = cos(a), s = sin(a); return mat2(vec2(c, s), vec2(-s, c)); }

// ---- látky pro peřiny ----
vec3 latka(vec2 p, float k) {
	vec3 b = S(.97, .95, .96);
	if (k < .22) { vec2 q = step(.5, fract(p * 2.6)); return mix(b, S(.86, .16, .22), (q.x + q.y) * .5); }              // kanafas
	if (k < .42) return mix(b, S(.26, .46, .86), step(.55, fract(p.x * 3.4)) * .9);                                    // proužek
	if (k < .60) { vec2 q = fract(p * 3. + vec2(0., floor(p.x * 3.) * .5)) - .5; return mix(S(.98, .78, .30), b, okraj(length(q) - .19)); }  // puntík
	if (k < .78) { vec2 q = fract(p * 1.9 + vec2(floor(p.y * 1.9) * .5, 0.)) - .5; float a = atan(q.y, q.x), r = length(q); vec3 c = mix(S(.52, .80, .74), S(.98, .96, .96), okraj(r - .21 - .08 * cos(a * 5.))); return mix(c, S(.98, .74, .24), okraj(r - .08)); }  // kytičky
	{ vec2 q = abs(fract(p * 1.7) - .5); return mix(S(.82, .52, .78), S(.98, .88, .96), max(step(q.x, .09), step(q.y, .09))); }     // mřížka
}
// ---- vršky ----
vec3 vrsek_zaklad(int hm, vec2 p, vec3 s, vec3 stary) {
	if (hm == 1) {  // pistáciový krém uhlazený stěrkou, barevné zdobení
		float t = sin((p.x * .55 + p.y * .85 + s.r * 2.6) * 4.2 + s.b * 5.); vec3 c = mix(S(.42, .72, .46), S(.70, .90, .54), .5 + .5 * t); c = mix(c, S(.86, .97, .72), smoothstep(.82, .98, t) * .6);
		vec2 g = floor(p / .52), q = p / .52 - g - .5; float h = h21(g); q -= (vec2(h21(g + 7.1), h21(g + 3.7)) - .5) * .5; q = toc(h * 40.) * q * .52; float d = length(vec2(max(abs(q.x) - .055, 0.), q.y)) - .026;
		if (h > .42) { vec3 z = h < .56 ? S(.96, .30, .42) : h < .70 ? S(1., .80, .24) : h < .85 ? S(.36, .62, .95) : S(.98, .97, .95); c = mix(c * mix(1., .72, okraj(d - .022)), z, okraj(d)); }
		return c;
	}
	if (hm == 2) {  // bílý porcelán, modrý cibulák
		vec3 bi = S(.80, .86, .95) * (.96 + .06 * s.r), mo = S(.12, .25, .66); vec2 g = floor(p / 2.3); vec2 q = (p / 2.3 - g - .5) * 2.3; float h = h21(g); q -= (vec2(h21(g + 5.), h21(g + 9.)) - .5) * .7; q = toc(h * 6.28) * q;
		float r = length(q), a = atan(q.y, q.x), m = 0.; float k = h > .5 ? 5. : 6.; float pl = .34 + .17 * abs(cos(a * k * .5));
		m = max(m, cara(abs(r - pl), .020)); m = max(m, okraj(r - pl + .07) * .42 * step(.13, r)); m = max(m, okraj(r - .085)); m = max(m, okraj(length(vec2(r - .63, (fract(a * k * 2. / 6.2832) - .5) * r * 6.2832 / (k * 2.))) - .032));
		vec2 g2 = floor(p / 2.3 + .5), w = (p / 2.3 + .5 - g2 - .5) * 2.3; float h3 = h21(g2 + 31.); w = toc(h3 * 6.28) * w; float sv = w.y - .16 * sin(w.x * 4.6); m = max(m, cara(abs(sv), .016) * step(abs(w.x), .62));   // úponek s lístky
		vec2 ls = vec2(fract(w.x * 3.2) - .5, 0.); ls.y = (abs(sv) - .085) * 3.2; m = max(m, okraj(length(ls * vec2(1., 1.5)) - .24) * step(abs(w.x), .60) * .85);
		return mix(bi, mo, m * .92);
	}
	if (hm == 3) {  // černá plocha, ve které dítě vyškrábalo klikyháky
		vec3 c = S(.215, .175, .330) * (.8 + .5 * s.r); vec3 d = duha(p.x * .035 - p.y * .028 + s.b * .3); vec2 g = floor(p / 2.1); vec2 q = (p / 2.1 - g - .5) * 2.1; float h = h21(g); q -= (vec2(h21(g + 5.), h21(g + 9.)) - .5) * .8; q = toc(h * 6.28) * q;
		float r = length(q), a = atan(q.y, q.x), m = 0.;
		if (h < .30) m = cara(abs(fract(r * 5. - a / 6.2832) - .5) / 5., .017) * step(r, .52);                                      // šnek
		else if (h < .55) m = max(cara(abs(r - .20), .017), cara(abs(fract(a * 10. / 6.2832) - .5) * r * .628, .017) * step(.28, r) * step(r, .46));   // sluníčko
		else if (h < .78) { float x = q.x * 1.0; m = cara(abs(q.y - .13 * sin(x * 13.)), .018) * step(abs(x), .62); m = max(m, cara(abs(q.y - .24 - .13 * sin(x * 13.)), .018) * step(abs(x), .5)); }
		else { float w = abs(fract(a * 5. / 6.2832) - .5) * 2.; m = cara(abs(r - mix(.44, .19, w)), .018); }                        // hvězda
		m *= smoothstep(.30, .42, texture(g_sum, p * 1.7).g); return mix(c, d * 1.05, m);
	}
	if (hm == 4) {  // prošívaná peřina s knoflíky
		vec2 q = vec2(p.x + p.y, p.x - p.y) * .62; vec2 g = floor(q), f = q - g; float n = pow(max(sin(f.x * 3.1416) * sin(f.y * 3.1416), 0.), .38); float h = h21(g);
		vec3 c = mix(S(.62, .66, .90), S(.97, .97, 1.), n); if (h > .80) c *= mix(vec3(1.), latka(q * .9, fract(h * 37.)) * 1.05, .85);
		vec2 e = abs(f - .5); float d = .5 - max(e.x, e.y), al = e.x > e.y ? f.y : f.x; c = mix(c, S(.46, .56, .92), cara(d, .014) * step(.4, fract(al * 9.)));
		vec2 kn = fract(q + .5) - .5; float r = length(kn), hk = h21(floor(q + .5) + 3.); if (hk > .45) { vec3 z = hk < .65 ? S(.92, .32, .38) : hk < .85 ? S(.30, .52, .88) : S(.98, .76, .30); z *= mix(.75, 1.15, smoothstep(.05, .10, r)); z = mix(z, z * .3, okraj(length(abs(kn) - .026) - .014)); c = mix(c * mix(1., .72, okraj(r - .125)), z, okraj(r - .10)); }
		return c;
	}
	if (hm == 5) {  // rozházené popsané stránky
		vec3 c = S(.30, .17, .30) * (.7 + .5 * s.g);
		for (int i = 0; i < 2; i++) {
			vec2 o = vec2(float(i) * 1.13, float(i) * .87), cl = vec2(2.05, 2.35); vec2 g = floor((p + o) / cl), q = (p + o) - (g + .5) * cl; float h = h21(g + float(i) * 17.); q = toc((h - .5) * .8) * q; vec2 b = vec2(.78, .98); float d = obdelnik(q, b, .05);
			c *= mix(1., .62, okraj(d - .07)); if (d < .03) {
				vec3 pa = mix(S(.95, .89, .74), S(.99, .95, .84), h) * (.93 + .10 * s.r); float y = (q.y + b.y) / .135, rd = floor(y), x = q.x + b.x; float kn = step(.9, rd) * step(rd, 12.) * step(.12, x) * step(x, b.x * 2. - .12 - .5 * h21(vec2(rd, h * 91.)) * step(10., rd));
				float w = h21(vec2(floor(x * 5.5 + h21(vec2(rd, 3.)) * 4.), rd + h * 77.)); float vl = (fract(y) - .5) - .16 * sin(x * 58. + w * 20.) * (.5 + w); float t = cara(abs(vl) * .135, .010) * kn * step(.16, w); pa = mix(pa, h > .82 ? S(.72, .16, .22) : S(.26, .20, .50), t * .78);
				if (h > .55 && h < .72) { float r2 = length(q - vec2(.22, .30)) + .09 * (texture(g_sum, q * .8 + h).r - .5); pa = mix(pa, S(.14, .09, .26), okraj(r2 - .20) * .92); }   // kaňka
				c = mix(c, pa, okraj(d)); } }
		return c;
	}
	return stary;
}
vec3 vrsek_cesta(int hm, vec2 p, vec3 s, vec3 stary) {
	if (hm == 1) {  // máslové sušenky v cukrové polevě
		vec2 cl = vec2(1.02, .80); float rd = floor(p.y / cl.y); vec2 q = vec2(p.x + rd * .51, p.y) / cl; vec2 g = floor(q); q = (q - g - .5) * cl; float h = h21(g); q = toc((h - .5) * .10) * q;
		float zu = .016 * cos(atan(q.y, q.x) * 26.); float d = obdelnik(q, vec2(.465, .355), .09) + zu; vec3 c = stary * mix(vec3(.92, .84, .74), vec3(1.16, 1.05, .92), h); c *= mix(.70, 1.06, smoothstep(0., .09, -d)); vec2 k = abs(q) - vec2(.14 + .28 * floor(abs(q.x) / .28), .15); c *= 1. - .45 * okraj(length(k) - .026) * step(abs(q.x), .34);
		return mix(S(.98, .95, .93) * (.90 + .12 * s.r), c, okraj(d));
	}
	if (hm == 2) {  // krajka na modrém ubrusu
		vec3 mo = S(.24, .46, .84) * (.93 + .12 * s.r); vec2 q = fract(p * 1.25) - .5; float r = length(q), a = atan(q.y, q.x); float m = max(cara(abs(r - .30), .028), okraj(length(vec2(r - .41, (fract(a * 8. / 6.2832) - .5) * .30)) - .045)); m = max(m, okraj(r - .10 - .05 * cos(a * 6.))); vec2 k = abs(q) - .5; m = max(m, cara(abs(length(k) - .13), .022)); return mix(mo, S(.93, .96, 1.), m * .72);
	}
	if (hm == 3) {  // vyškrábaná cesta: duha, ve které zbyly černé tahy
		vec3 d = mix(duha(p.x * .055 - p.y * .040 + s.b * .3), vec3(.74, .66, .54), .30); float l = sin((p.x * .9 + p.y * 1.1) * 15. + s.r * 9.), m = smoothstep(.86, .98, l) * smoothstep(.40, .60, texture(g_sum, p * .4).r); return mix(d, S(.12, .10, .17), m * .8);
	}
	return stary;
}
vec3 vrsek_dlazba(int hm, vec2 p, vec3 s, vec3 stary) {
	if (hm == 1) { vec2 q = fract(p * 2.) - .5; float d = obdelnik(q, vec2(.46), .08); vec3 c = mix(S(.36, .20, .15), S(.52, .31, .22), s.r); c *= 1. + .55 * (smoothstep(-.13, -.04, d)) * (q.y * -1. - q.x * .8) * 1.4; return mix(S(.22, .12, .10), c, okraj(d)); }   // čokoláda
	if (hm == 2) { vec2 g = floor(p), q = p - g - .5; float r = length(q), a = atan(q.y, q.x); vec3 c = S(.93, .95, .99); float m = max(okraj(r - .17 - .09 * cos(a * 4.)), cara(abs(length(abs(q) - .5) - .22), .022)); m = max(m, okraj(.475 - max(abs(q.x), abs(q.y))) * .6); return mix(c, S(.15, .30, .70), m * .9); }
	if (hm == 3) { vec2 q = abs(fract(p) - .5); return mix(S(.12, .10, .17), duha(p.x * .035 - p.y * .028 + s.b * .3), max(cara(abs(max(q.x, q.y) - .43), .02), cara(abs(max(q.x, q.y) - .28), .016))); }
	if (hm == 4) { vec2 g = floor(p / 1.1), q = p / 1.1 - g - .5; float d = .5 - max(abs(q.x), abs(q.y)); vec3 c = latka(p * .9, h21(g)) * mix(.74, 1.02, smoothstep(0., .16, d)); return mix(c, S(.98, .97, .95), cara(abs(d - .06), .010) * step(.45, fract((abs(q.x) > abs(q.y) ? q.y : q.x) * 9.))); }   // záplaty
	if (hm == 5) return vrsek_zaklad(5, p, s, stary);
	return stary;
}
// ---- stěny: u podél stěny, y výška, dz = vzdálenost od horní hrany, mx = výška pásu ----
vec3 stena(int hm, float u, float y, float dz, float mx, vec3 n, vec3 s) {
	float hl = clamp(-y * .12 + .25, 0., 1.);   // hloubka: dole tmavší a barevnější
	if (hm == 1) {
		float t = fract(-y), ix = floor(-y); vec3 po = texture(g_sum, vec2(u, y) * .9).rgb; bool cok = h21(vec2(ix, 4.)) > .45; vec3 c;
		if (t < .34) c = S(.93, .74, .42) * (.80 + .35 * po.r); else if (t < .46) c = S(.99, .95, .90); else if (t < .84) c = (cok ? S(.45, .26, .19) : S(.96, .62, .60)) * (.80 + .35 * po.g); else if (t < .96) c = cok ? S(.99, .90, .80) : S(.86, .16, .26); else c = S(.93, .74, .42) * .8;
		if (t < .34 || t > .46 && t < .84) c *= 1. - .35 * smoothstep(.66, .74, texture(g_sum, vec2(u, y) * 2.1).b);
		c = mix(c, c * S(.62, .46, .74), hl);
		float nu = u * 1.55, k = floor(nu), f = fract(nu) - .5, hh = h21(vec2(k, floor(y + dz + .5))); float dl = min(mix(.16, .62, hh), mx - .05); float w = .42; float dd = dz - dl + (abs(f) > w ? 9. * (abs(f) - w) * (dl - .05) : (f * f / (w * w)) * .10); dd = max(dd, dz - max(dl, .06)); dd = min(dd, dz - .07);
		vec3 pl = S(1., .97, .95) * mix(.80, 1.06, smoothstep(.0, -.07, dd)); c *= mix(1., .68, okraj(dd - .05)); return mix(c, pl, okraj(dd));   // poleva stéká
	}
	if (hm == 2) {
		float t = fract(-y * 2.), ix = floor(-y * 2.); vec3 bi = S(.82, .88, .98), mo = S(.12, .26, .70); float m = 0.;
		float dr = h21(vec2(ix, 2.)); if (t < .13) m = 1.; else if (t < .50) { float q = fract(u * 1.45 + ix * .37) - .5; vec2 w = vec2(q * .69, (t - .31) * .5); float r = length(w), a = atan(w.y, w.x); m = dr > .6 ? okraj(r - .055 - .022 * cos(a * 5.)) : dr > .3 ? cara(abs(t - .31 - .09 * sin(u * 9.1)), .035) : max(okraj(abs(w.x) + abs(w.y) - .075), okraj(length(vec2(abs(w.x) - .19, w.y)) - .022)); } else m = cara(abs(t - .58), .03) * .8;
		vec3 c = mix(bi, mo, clamp(m, 0., 1.) * .92); c *= mix(1.05, .70, smoothstep(.3, 1., t)); return mix(c, c * S(.50, .48, .86), hl * .9);
	}
	if (hm == 3) {
		vec3 c = S(.125, .10, .19) * (.8 + .4 * s.r); vec3 d = duha(u * .025 + y * .10 + s.b * .25); float v = y + (texture(g_sum, vec2(u, y * .3) * .08).r - .5) * .9; float l = abs(fract(v * 4.6) - .5) / 4.6; float hu = texture(g_sum, vec2(u * .35, floor(v * 4.6) * .37)).g;
		float m = cara(l, .012 + .020 * hu) * smoothstep(.34, .42, hu); float sr = abs(fract((u * .8 + y * 1.6) * 7.) - .5) / 7.; m = max(m, cara(sr, .010) * smoothstep(.56, .62, texture(g_sum, vec2(u, y) * .16).b)); m = max(m, cara(abs(dz - .05), .022)); return mix(c, d * 1.05, m * mix(1., .75, hl));
	}
	if (hm == 4) {
		float t = fract(-y * 2.), ix = floor(-y * 2.); float sl = floor(u / 7. + h21(vec2(ix, 8.)) * 3.), f = fract(u / 7. + h21(vec2(ix, 8.)) * 3.); float h = h21(vec2(ix, sl)); vec3 c = h > .74 ? S(.97, .96, 1.) : latka(vec2(u, y * 1.3), h / .74); float zh = sin(u * 5. + s.r * 9. + ix) * .5 + .5;
		c *= mix(.60, 1.05, pow(sin(t * 3.1416), .55)) * (.90 + .12 * zh); c = mix(c, S(.99, .97, .94), cara(abs(t - .5), .035) * .85); c *= 1. - .45 * cara(min(f, 1. - f) * 7., .05); return mix(c, c * S(.60, .62, .98), hl * .9);
	}
	{   // hřbety a ořízky: každých pár metrů jiná kniha
		float t = fract(-y), ix = floor(-y), k = t < .36 ? 0. : t < .64 ? 1. : 2., a = t < .36 ? t / .36 : t < .64 ? (t - .36) / .28 : (t - .64) / .36; float id = ix * 3. + k, uu = u / 3.6 + h21(vec2(id, 1.)) * 5., sl = floor(uu), f = (uu - sl) * 3.6; float h = h21(vec2(id, sl)), h2 = h21(vec2(sl, id + 50.));
		vec3 ob = h < .18 ? S(.66, .16, .22) : h < .36 ? S(.18, .32, .56) : h < .52 ? S(.20, .46, .40) : h < .68 ? S(.80, .52, .20) : h < .84 ? S(.44, .22, .50) : S(.86, .78, .62); vec3 c; float kr = min(f, 3.6 - f);
		if (h2 > .52 && kr > .02) { c = ob * mix(.62, 1.12, sin(a * 3.1416)); float zl = cara(abs(abs(f - 1.8) - 1.25), .035) + cara(abs(abs(f - 1.8) - 1.12), .012); float tx = step(abs(f - 1.8), .85) * step(abs(a - .5), .17) * step(.34, h21(vec2(floor(f * 6.), id))); c = mix(c, S(.96, .76, .36), clamp(zl + tx * .75, 0., 1.)); }   // hřbet
		else if (a < .13 || a > .87) c = ob * (a < .5 ? 1.12 : .72); else { float ln = texture(g_sum, vec2(u * .05 + h, y * 5.)).r; c = S(.95, .88, .72) * (.72 + .36 * ln) * mix(.72, 1., smoothstep(.13, .3, a)); }
		c *= 1. - .6 * cara(kr, .02); return mix(c, c * S(.62, .46, .78), hl * .9);
	}
}
