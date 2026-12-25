shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "ton.gdshaderinc"
#include "odlesk.gdshaderinc"
uniform sampler2D t_zaklad : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_cesta : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_dlazba : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_bok : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mapa : filter_linear, repeat_disable;   // R cesta, G stín u stěn, B dlažba, A louka mimo cestu
uniform vec4 mapa_rect;
uniform vec3 odstin_zaklad : source_color = vec3(1.);
uniform vec3 odstin_bok : source_color = vec3(1.);
uniform vec3 odstin_cesta : source_color = vec3(1.);
uniform vec4 lem_cesty : source_color = vec4(0.);   // koberec: barva a síla lemu
uniform float roztrepeni = 1.;
uniform vec3 lesk = vec3(0.);      // zrcadlení: základ, cesta, dlažba
uniform float led = 0.;            // cesta je průhledný led, pod kterým něco plave
uniform vec4 ryba = vec4(0.);      // x, z, úhel, délka
uniform vec3 v0 : source_color = vec3(.55, .75, .30); uniform vec3 v1 : source_color = vec3(.25, .60, .42); uniform vec3 v2 : source_color = vec3(.13, .42, .48); uniform vec3 v3 : source_color = vec3(.10, .26, .46); uniform vec3 v4 : source_color = vec3(.09, .13, .34);   // vrstvy papíru odshora
uniform vec3 odstin_venku : source_color = vec3(.86, .95, .9);
varying vec3 wp; varying vec3 wn;
void vertex() { wp = VERTEX; wn = NORMAL; POSITION = poloha(PROJECTION_MATRIX, VIEW_MATRIX, INV_VIEW_MATRIX, wp); }
// Čirý led: praskliny v několika hloubkách, bubliny a pod nimi veliká velryba.
float velryba(vec2 p) {
	p -= ryba.xy; float c = cos(ryba.z), s = sin(ryba.z); p = vec2(p.x * c + p.y * s, p.y * c - p.x * s) / ryba.w; p.y += sin(p.x * 5. - TIME * 1.4) * .035 * (.6 - p.x);
	float telo = length(vec2(p.x - .08, p.y * (2.5 + 2.2 * smoothstep(.25, -.45, p.x)))) - .36; float x = p.x + .50; float oc = max(abs(abs(p.y) - (-x) * 1.1 - .02) - .055 * smoothstep(-.17, .02, x) - .012, max(-x - .17, x - .02));
	vec2 q = vec2(p.x - .14 + abs(p.y) * .75, abs(p.y) - .17); float pl = length(q * vec2(3.2, 1.)) - .13; return min(telo, min(oc, pl));
}
vec3 hlubina(vec3 w, vec3 v, mat4 iv) {
	vec3 e = normalize((iv * vec4(-v, 0.)).xyz); vec2 sm = e.xz / max(.2, -e.y); vec3 c = mix(vec3(.04, .16, .38), vec3(.10, .40, .62), texture(g_sum, (w.xz + sm * 3.) * .04).g);
	if (ryba.w > .1) { float d = velryba(w.xz + sm * 2.2); vec2 pr = (w.xz + sm * 2.2); c = mix(c, vec3(.012, .035, .12), smoothstep(.035, -.03, d) * .92); c += vec3(.15, .75, .85) * smoothstep(.03, .0, abs(d + .07)) * smoothstep(.55, .75, texture(g_sum, pr * .6).r) * 1.4 * step(d, 0.); c += vec3(.05, .22, .30) * smoothstep(.14, .0, d) * step(0., d); }
	for (int i = 0; i < 3; i++) { float h = float(i) * .45; vec2 p = w.xz + sm * h; float a = texture(g_sum, p * .10 + float(i) * .3).g, b = texture(g_sum, p * .13 - float(i) * .2).r; c = mix(c, vec3(.62, .88, 1.), smoothstep(.022, .004, abs(a - b)) * (.55 - .15 * float(i))); }
	vec2 bp = (w.xz + sm * .7) * 1.6; vec2 bi = floor(bp), bf = fract(bp) - .5; float r = fract(sin(dot(bi, vec2(12.98, 78.2))) * 4375.5); c += vec3(.5, .75, .9) * smoothstep(.12 * r, .12 * r - .05, length(bf - (r - .5) * .5)) * step(.62, r) * .7; return c;
}
void fragment() {
	vec3 a; vec3 n = normalize(wn); float ao = 1.; float zr = 0.; vec3 od = vec3(0.);
	if (COLOR.r > .5) {  // vršek a převis
		vec4 m = texture(mapa, (wp.xz - mapa_rect.xy) * mapa_rect.zw);
		vec3 s = texture(g_sum, wp.xz * .13).rgb; float r = (s.g - .5) * .5 + (s.b - .5) * .25; r *= roztrepeni;
		vec3 big = texture(g_sum, wp.xz * .021).rgb;
		vec3 g = trirovina(t_zaklad, wp, n, .22) * odstin_zaklad * mix(vec3(.88, .95, .92), vec3(1.08, 1.03, .92), big.r) * mix(odstin_venku, vec3(1.), m.a);
		vec3 c = texture(t_cesta, wp.xz * .24).rgb * odstin_cesta; float lm = smoothstep(.55, .59, m.r + r) * (1. - smoothstep(.76, .80, m.r + r)); c = mix(c, lem_cesty.rgb * (.8 + .4 * s.r), lm * lem_cesty.a); vec3 d = texture(t_dlazba, wp.xz * .26).rgb;
		float kc = smoothstep(.46, .54, m.r + r) * step(.5, n.y), kd = smoothstep(.46, .54, m.b + r * .6) * step(.5, n.y);
		float ed = smoothstep(.30, .46, m.r + r) * (1. - kc);  // tmavší lem trávy u cesty
		if (led > .5 && kc > .01) c = mix(c, hlubina(wp, VIEW, INV_VIEW_MATRIX), .86);
		a = mix(g * (1. - ed * .22), c, kc); a = mix(a, d, kd); zr = mix(mix(lesk.x, lesk.y, kc), lesk.z, kd) * step(.9, n.y); ao = mix(.62, 1., smoothstep(0., 1., m.g)) * mix(.80, 1., COLOR.g);
	} else {              // stěna = stoh natržených papírů, každý má svou barvu, světlý roztřepený okraj a stín pod ním
		float vr = floor(COLOR.b * 42.5 + .5), t = COLOR.a, k = vr * .17; vec3 s = texture(g_sum, vec2(wp.x - wp.z, wp.y * .4 + vr * .37) * .22).rgb;
		a = k < 1. ? mix(v0, v1, k) : k < 2. ? mix(v1, v2, k - 1.) : k < 3. ? mix(v2, v3, k - 2.) : mix(v3, v4, clamp(k - 3., 0., 1.));
		a *= (.90 + .22 * fract(vr * .618)) * (.90 + .20 * trirovina(t_bok, wp, n, .9).g); float r = .10 + .14 * s.r;
		a = mix(a, min(a * 1.35 + .30, vec3(1.)), smoothstep(r, r - .05, t) * step(abs(n.y), .6)); if (n.y > .6) a = min(a * 1.18 + .03, vec3(1.));
		ao = mix(.55, 1., COLOR.g) * mix(1., .58, smoothstep(.45, 1., t) * step(abs(n.y), .6));
	}
	a *= mix(g_stin, vec3(1.), ao);
	a = vybarvi(a, wp, n); float f = mlha(wp);
	if (zr > .01) {
		vec2 vl = (textureLod(g_sum, wp.xz * .13, 2.).rg - .5) * .022; float fr = .55 + .45 * pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.); zr *= fr * malba(wp) * (.75 + .5 * smoothstep(.35, .6, texture(g_sum, wp.xz * .19).g));
		if (g_zrc.y > .5 && abs(wp.y - g_zrc.x) < .12) od = zrcadlo(SCREEN_UV, vl); else { vec3 r = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.)).xyz); od = okoli(r, .4) * .7; }
		zr = clamp(zr, 0., 1.);
	}
	ALBEDO = a * (1. - f) * (1. - zr); EMISSION = (g_mlha.rgb * f) + od * zr * (1. - f); ROUGHNESS = 1.; stranka(wp, ALBEDO, EMISSION);
}
#include "ton_svetlo.gdshaderinc"
