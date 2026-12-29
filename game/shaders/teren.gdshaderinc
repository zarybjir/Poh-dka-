// Povrch světa: vršky, stěny a převisy. Používá ho teren.gdshader a pro mobil teren_mobil.gdshader.
#include "ton.gdshaderinc"
#include "odlesk.gdshaderinc"
#include "hlubina.gdshaderinc"
#include "hmoty.gdshaderinc"
#ifdef OSLAVA
#include "oslava.gdshaderinc"
#define ZEM(p, s, z) ob_zem(int(ob.x + .5), p, ob.zw, s, wp.y)
#define CESTA(p, s, z) ob_cesta(int(ob.x + .5), p, ob.zw, s, vrsek_cesta(1, p, s, z))
#else
#define ZEM(p, s, z) vrsek_zaklad(hmota, p, s, z)
#define CESTA(p, s, z) vrsek_cesta(hmota, p, s, z)
#endif
uniform int hmota = 0;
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
uniform vec3 v0 : source_color = vec3(.55, .75, .30); uniform vec3 v1 : source_color = vec3(.25, .60, .42); uniform vec3 v2 : source_color = vec3(.13, .42, .48); uniform vec3 v3 : source_color = vec3(.10, .26, .46); uniform vec3 v4 : source_color = vec3(.09, .13, .34);   // vrstvy papíru odshora
uniform vec3 odstin_venku : source_color = vec3(.86, .95, .9);
varying vec3 wp; varying vec3 wn;
void vertex() { wp = VERTEX; wn = NORMAL; POSITION = poloha(PROJECTION_MATRIX, VIEW_MATRIX, INV_VIEW_MATRIX, wp); }
void fragment() {
	if (!IN_SHADOW_PASS && pruhled_stena(wp, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) discard;
#ifdef OSLAVA
	vec4 ob = oblast(wp.xz);
#endif
	vec3 a; vec3 n = normalize(wn); float ao = 1.; float zr = 0.; vec3 od = vec3(0.);
	if (COLOR.r > .5) {  // vršek a převis
		vec4 m = texture(mapa, (wp.xz - mapa_rect.xy) * mapa_rect.zw);
		vec3 s = texture(g_sum, wp.xz * .13).rgb; float r = (s.g - .5) * .5 + (s.b - .5) * .25; r *= roztrepeni;
		vec3 big = texture(g_sum, wp.xz * .021).rgb;
#ifdef MOBIL
		// Na mobilu se počítá jen ten povrch, který je v bodě opravdu vidět; výsledek je stejný.
		float pc = m.r + r, pd = m.b + r * .6; bool ctu = pc > .45, dtu = pd > .45, gtu = (pc < .55 && pd < .55) || n.y < .76; vec3 od2 = mix(odstin_venku, vec3(1.), m.a) * mix(.92, 1.06, big.r); vec3 g = vec3(0.), c = vec3(0.), d = vec3(0.);
		if (gtu) {
			if (hmota == 0) g = trirovina(t_zaklad, wp, n, .22) * odstin_zaklad * mix(vec3(.88, .95, .92), vec3(1.08, 1.03, .92), big.r) * mix(odstin_venku, vec3(1.), m.a);
			else if (n.y > .75) g = ZEM(wp.xz, s, vec3(1.)) * od2;
			else g = (hmota == 1 ? S(1., .97, .95) : hmota == 2 ? S(.90, .72, .34) : hmota == 3 ? duha(wp.x * .035 - wp.z * .028 + s.b * .3) : hmota == 4 ? S(.95, .95, 1.) : S(.62, .20, .26)) * od2;
		}
		if (ctu) { c = texture(t_cesta, wp.xz * .24).rgb * odstin_cesta; float lm = smoothstep(.55, .59, pc) * (1. - smoothstep(.76, .80, pc)); c = mix(c, lem_cesty.rgb * (.8 + .4 * s.r), lm * lem_cesty.a); if (hmota > 0 && n.y > .75) c = CESTA(wp.xz, s, c); }
		if (dtu) { d = texture(t_dlazba, wp.xz * .26).rgb; if (hmota > 0 && n.y > .75) d = vrsek_dlazba(hmota, wp.xz, s, d); }
#else
		vec3 g = trirovina(t_zaklad, wp, n, .22) * odstin_zaklad * mix(vec3(.88, .95, .92), vec3(1.08, 1.03, .92), big.r) * mix(odstin_venku, vec3(1.), m.a);
		vec3 c = texture(t_cesta, wp.xz * .24).rgb * odstin_cesta; float lm = smoothstep(.55, .59, m.r + r) * (1. - smoothstep(.76, .80, m.r + r)); c = mix(c, lem_cesty.rgb * (.8 + .4 * s.r), lm * lem_cesty.a); vec3 d = texture(t_dlazba, wp.xz * .26).rgb;
		if (hmota > 0) { vec3 od2 = mix(odstin_venku, vec3(1.), m.a) * mix(.92, 1.06, big.r); if (n.y > .75) { g = ZEM(wp.xz, s, g) * od2; c = CESTA(wp.xz, s, c); d = vrsek_dlazba(hmota, wp.xz, s, d); } else g = (hmota == 1 ? S(1., .97, .95) : hmota == 2 ? S(.90, .72, .34) : hmota == 3 ? duha(wp.x * .035 - wp.z * .028 + s.b * .3) : hmota == 4 ? S(.95, .95, 1.) : S(.62, .20, .26)) * od2; }
#endif
		float kc = smoothstep(.46, .54, m.r + r) * step(.5, n.y), kd = smoothstep(.46, .54, m.b + r * .6) * step(.5, n.y);
		float ed = smoothstep(.30, .46, m.r + r) * (1. - kc);  // tmavší lem trávy u cesty
		if (led > .5 && kc > .01) c = mix(c, hlubina(wp, VIEW, INV_VIEW_MATRIX), .86);
		a = mix(g * (1. - ed * .22), c, kc); a = mix(a, d, kd);
#ifdef OSLAVA
		{ float sv = .5 + .5 * sin((wp.x + wp.z) * 5.) * sin((wp.x - wp.z) * 5.); a = mix(a * mix(1., .72, okraj(ob.y * .5 - .30)), S(1., .97, .94) * (.84 + .18 * sv), okraj(ob.y * .5 - .15 - .05 * sv) * step(.5, n.y)); }      // šňůra krému na hranici dvou míst
#endif
		 zr = mix(mix(lesk.x, lesk.y, kc), lesk.z, kd) * step(.9, n.y); ao = mix(.62, 1., smoothstep(0., 1., m.g)) * mix(.80, 1., COLOR.g);
	} else if (hmota > 0) {
		vec3 s = texture(g_sum, vec2(wp.x + wp.z, wp.y) * .13).rgb; 
#ifdef OSLAVA
		a = ob_stena(int(ob.x + .5), wp.x + wp.z, wp.y - .003, COLOR.b * 2., COLOR.a * 2., n, s);
#else
		a = stena(hmota, wp.x + wp.z, wp.y - .003, COLOR.b * 2., COLOR.a * 2., n, s);
#endif
		 ao = COLOR.g;
	} else {              // stěna = stoh natržených papírů, každý má svou barvu, světlý roztřepený okraj a stín pod ním
		float vr = floor(COLOR.b * 42.5 + .5), t = COLOR.a, k = vr * .17; vec3 s = texture(g_sum, vec2(wp.x - wp.z, wp.y * .4 + vr * .37) * .22).rgb;
		a = k < 1. ? mix(v0, v1, k) : k < 2. ? mix(v1, v2, k - 1.) : k < 3. ? mix(v2, v3, k - 2.) : mix(v3, v4, clamp(k - 3., 0., 1.));
		a *= (.90 + .22 * fract(vr * .618)) * (.90 + .20 * trirovina(t_bok, wp, n, .9).g); float r = .10 + .14 * s.r;
		a = mix(a, min(a * 1.35 + .30, vec3(1.)), smoothstep(r, r - .05, t) * step(abs(n.y), .6)); if (n.y > .6) a = min(a * 1.18 + .03, vec3(1.));
		ao = mix(.55, 1., COLOR.g) * mix(1., .58, smoothstep(.45, 1., t) * step(abs(n.y), .6));
	}
	a *= mix(g_stin, vec3(1.), ao);
	vec4 ik = inkoust(wp); a = vybarvi(a, wp, n, ik); float f = mlha(wp);
	if (zr > .01) {
		vec2 vl = (textureLod(g_sum, wp.xz * .13, 2.).rg - .5) * .022; float fr = .55 + .45 * pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.); zr *= fr * ik.x * (.75 + .5 * smoothstep(.35, .6, texture(g_sum, wp.xz * .19).g));
		if (g_zrc.y > .5 && abs(wp.y - g_zrc.x) < .12) od = zrcadlo(SCREEN_UV, vl); else { vec3 r = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.)).xyz); od = okoli(r, .4) * .7; }
		zr = clamp(zr, 0., 1.);
	}
	ALBEDO = a * (1. - f) * (1. - zr); EMISSION = (g_mlha.rgb * f) + od * zr * (1. - f); ROUGHNESS = 1.; stranka(wp, ALBEDO, EMISSION, ik);
}
#include "ton_svetlo.gdshaderinc"
