shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Obrázek krajiny na čtverečkovaném papíře. Guma z něj zleva stírá barvu až na tužkovou skicu, tužka ho zase kreslí.
global uniform sampler2D g_sum : filter_linear_mipmap, repeat_enable;
uniform vec2 roz = vec2(80., 56.); uniform vec2 stred = vec2(0., 2.); uniform float hrana = 0.; uniform float smer = 1.;   // hrana v metrech obrázku; smer 1: smazáno vlevo, -1: ještě nenakresleno vpravo
float box(vec2 p, vec2 b) { vec2 d = abs(p) - b; return length(max(d, 0.)) + min(max(d.x, d.y), 0.); }
float troj(vec2 p, float w, float h) { p.x = abs(p.x); return max(dot(p - vec2(w, 0.), normalize(vec2(h, w))), -p.y); }
float vez(vec2 p, float w, float h) { return min(box(p - vec2(0., h * .5), vec2(w, h * .5)), troj(p - vec2(0., h), w * 1.5, w * 3.4)); }
// Vystřižený papír: stín, bílý okraj, barva. V tužce obrys, který zakryje, co je za ním.
void kus(inout vec3 c, inout float t, float d, vec3 b, float zr, float px) {
	c *= mix(1., .62 + .38 * smoothstep(-.1, .9, d), step(0., d)); float a = smoothstep(px, -px, d); c = mix(c, mix(vec3(1., .97, .90), b * (.90 + .22 * zr), smoothstep(-.07, -.17, d)), a);
	t = max(t * (1. - a), smoothstep(.10 + px, .05, abs(d + .03)) * (.65 + .6 * zr)); t = max(t, smoothstep(.06 + px, .02, abs(d + .16 + (zr - .5) * .5)) * .45);
}
void fragment() {
	vec2 p = (UV - .5) * vec2(roz.x, -roz.y) + stred; float zr = texture(g_sum, p * .045).g, z2 = texture(g_sum, p * .16).g; vec2 o = p; p += (vec2(z2, zr) - .5) * .22; float px = max(fwidth(p.y), .01);
	vec3 c = mix(vec3(1., .80, .50), vec3(.36, .68, .90), smoothstep(-2., 17., p.y)) * (.94 + .12 * zr); float t = 0.;
	vec2 s = p - vec2(11.5, 10.5); float u = atan(s.y, s.x); kus(c, t, length(s) - 4.4 - .7 * abs(fract(u * 2.228 + TIME * .04) - .5) * 2., vec3(1., .72, .22), z2, px); kus(c, t, length(s) - 3.3, vec3(1., .88, .42), z2, px);
	for (int i = 0; i < 4; i++) { vec2 q = p - vec2(-19. + float(i) * 12.5 + sin(TIME * .06 + float(i)) * 1.2, 12.6 + sin(float(i) * 2.3) * 2.4); float d = min(min(length(q) - 1.9, length(q - vec2(2.1, -.5)) - 1.5), min(length(q + vec2(2.2, .6)) - 1.4, box(q + vec2(0., 1.2), vec2(3.2, .55)) - .3)); kus(c, t, d, vec3(1., .95, .93), z2, px); }
	kus(c, t, (p.y - 4.6 - sin(p.x * .19 + 1.) * 2.4 - sin(p.x * .43) * .8) * .85, vec3(.60, .56, .88), zr, px);
	kus(c, t, (p.y - 2.2 - sin(p.x * .24 + 3.4) * 2.0) * .85, vec3(.34, .68, .76), zr, px);
	vec2 k = p - vec2(-5.5, 2.6); kus(c, t, vez(k - vec2(-3.1, 0.), .85, 5.6), vec3(.95, .62, .72), z2, px); kus(c, t, vez(k - vec2(3.2, 0.), .95, 4.8), vec3(.95, .62, .72), z2, px); kus(c, t, vez(k - vec2(.5, 0.), 1.15, 7.4), vec3(.98, .72, .62), z2, px); kus(c, t, box(k - vec2(0., 1.6), vec2(3.4, 1.9)), vec3(1., .82, .70), z2, px); kus(c, t, min(length(k - vec2(0., 1.5)) - .85, box(k - vec2(0., .6), vec2(.85, .95))), vec3(.46, .26, .44), z2, px);
	for (int i = 0; i < 3; i++) kus(c, t, length((k - vec2[3](vec2(-3.1, 4.4), vec2(.5, 5.8), vec2(3.2, 3.7))[i]) * vec2(1.3, .8)) - .34, vec3(1., .90, .45), z2, px);
	kus(c, t, (p.y - .2 - sin(p.x * .21 + .7) * 1.6) * .9, vec3(.42, .76, .42), zr, px);
	for (int i = 0; i < 6; i++) { float x = -21. + float(i) * 8.3 + sin(float(i) * 5.1) * 2.; float y = .0 + sin(x * .21 + .7) * 1.6; vec2 q = p - vec2(x, y); kus(c, t, box(q - vec2(0., .5), vec2(.16, .8)), vec3(.60, .40, .28), z2, px); if (i % 2 == 0) { kus(c, t, troj(q - vec2(0., .9), 1.3, 2.4), vec3(.20, .58, .42), z2, px); kus(c, t, troj(q - vec2(0., 2.2), 1., 2.), vec3(.26, .66, .46), z2, px); } else kus(c, t, length(q - vec2(0., 2.3)) - 1.35 - .12 * sin(atan(q.y - 2.3, q.x) * 7.), vec3(.95, .50, .36), z2, px); }
	kus(c, t, (p.y + 2.2 - sin(p.x * .17 + 4.) * 1.5) * .9, vec3(.58, .84, .36), zr, px);
	c = pow(c, vec3(1.7)); c = max(mix(vec3(dot(c, vec3(.3, .6, .1))), c, 1.25), 0.);
	// papír a tužka
	vec2 m = abs(fract(o * .55) - .5); float cv = smoothstep(.5 - px * 1.1, .5, max(m.x, m.y)); vec3 pap = mix(vec3(.97, .95, .89), vec3(.56, .72, .92), cv * .5) * (.95 + .08 * zr);
	float e = (hrana - o.x) * smer + (texture(g_sum, vec2(o.x + o.y * .35, (o.y - o.x * .4) * .3) * .06).r - .5) * 3.2 + sin(o.y * 2.1) * .5; float sm = smoothstep(-.12, .12, e); pap = mix(pap, c, (1. - smoothstep(.0, 5.5, e)) * .30);   // barva se rozmaže, než zmizí
	ALBEDO = mix(c, mix(pap, vec3(.25, .24, .36), clamp(t, 0., 1.) * .8), sm);
}
