// Tělo shaderu pro lit.gdshader a lit_cut.gdshader.
#include "terrain_common.gdshaderinc"
#include "lit_light.gdshaderinc"
#ifdef SKODA
#include "odlesk.gdshaderinc"
#endif
uniform sampler2D t_a : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D t_n : filter_linear_mipmap_anisotropic, hint_normal;
uniform sampler2D t_mr : filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D t_e : source_color, filter_linear_mipmap, hint_default_black;
uniform vec4 col : source_color = vec4(1.0);
uniform bool matny = false;     // letadlo: lak, sklo ani přístroje nezrcadlí okolí
uniform float metallic = 0.0;
uniform float roughness = 0.6;
uniform vec3 emission = vec3(0.0);
uniform float nscale = 1.0;
uniform float ao_strength = 0.0;
uniform vec3 paint : source_color = vec3(1.0);
uniform float paint_mix = 0.0;
uniform float soot = 0.0;
uniform float snowy = 0.0;
uniform float wetness = 0.0;
uniform float vc = 0.0;
uniform float okna = 0.0; // noční svit oken vesnických domů
varying vec3 wpos;
varying vec3 wnor;
varying vec3 lpos;
#ifdef PRUT
// Prut: délka leží na ose -Z, ohyb přibývá ke špičce. Stejný výpočet má Udice.bod() ve skriptu.
uniform vec3 ohyb = vec3(0.0); // směr ohybu v osách prutu, délka = úhel na špičce
uniform float delka = 2.4;
void ohni(inout vec3 v, inout vec3 n) {
	float A = length(ohyb), t = clamp(-v.z / delka, 0.0, 1.0);
	if (A < 1e-4) return;
	vec3 q = ohyb / A, c = vec3(0.0);
	float ds = t / 10.0, a = 0.0;
	for (int i = 0; i < 10; i++) { float u = (float(i) + 0.5) * ds; a = A * u * u * (0.35 + 0.65 * u); c += (vec3(0.0, 0.0, -1.0) * cos(a) + q * sin(a)) * ds * delka; }
	a = A * t * t * (0.35 + 0.65 * t);
	vec3 ax = normalize(cross(vec3(0.0, 0.0, -1.0), q));
	vec3 r = vec3(v.xy, 0.0);
	float ca = cos(a), sa = sin(a);
	r = r * ca + cross(ax, r) * sa + ax * dot(ax, r) * (1.0 - ca);
	n = n * ca + cross(ax, n) * sa + ax * dot(ax, n) * (1.0 - ca);
	v = c + r;
}
#endif
#ifdef RYBA
// Plavání: vlna běží od hlavy k ocasu; hlava je na -Z
uniform float plav = 0.0;    // fáze
uniform float rozkmit = 0.0; // výchylka ocasu vůči délce
uniform float prohnuti = 0.0; // stálé prohnutí do strany
void ohni(inout vec3 v, inout vec3 n) {
	float t = v.z + 0.5, a = rozkmit * (0.08 + t * t);
	float o = a * sin(plav - t * 5.2) + prohnuti * (t - 0.4) * (t - 0.4);
	float k = a * -5.2 * cos(plav - t * 5.2) + rozkmit * 2.0 * t * sin(plav - t * 5.2) + 2.0 * prohnuti * (t - 0.4);
	v.x += o; n = normalize(n - vec3(0.0, 0.0, k * n.x));
}
#endif
void vertex() {
#if defined(PRUT) || defined(RYBA)
	ohni(VERTEX, NORMAL);
#endif
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize(mat3(MODEL_MATRIX) * NORMAL);
	lpos = VERTEX;
}
#ifdef CUT
uniform vec4 cut = vec4(0.0); // střed a poloměr skryté oblasti v souřadnicích dílu
#endif
#ifdef SKODA
uniform vec4 dira[12];  // průstřely: místo na trupu a poloměr
uniform int dir_n = 0;
uniform bool kabina = false; // pohled z kabiny tohoto letadla
uniform vec4 rez = vec4(1e6, 1e6, 1e6, 0.0); // kde končí levé a pravé křídlo, výška směrovky a odkud dozadu platí
uniform int kus = 0;    // 0 letadlo bez odtržených částí, 1 až 3 jen odtržená část
#endif
void fragment() {
#ifdef SKODA
	float okraj = 1e6; // vzdálenost od místa odtržení, záporná je pryč
	{
		float z = (vnoise(lpos.zy * vec2(3.1, 5.0) + 3.0) - 0.5) * 0.55 + (vnoise(lpos.zy * 11.0) - 0.5) * 0.16;
		float zf = (vnoise(lpos.zx * vec2(3.1, 5.0)) - 0.5) * 0.45;
		vec3 e = vec3(rez.x + lpos.x + z, rez.y - lpos.x + z, lpos.z > rez.w ? rez.z - lpos.y + zf : 1e6);
		if (kus == 0) okraj = min(e.x, min(e.y, e.z));
		else okraj = -(kus == 1 ? e.x : (kus == 2 ? e.y : e.z));
		if (okraj < 0.0) discard;
		// z kabiny se nesmí ukázat vnitřek vlastního trupu, rub je vidět jen v utrženém konci
		if (kabina && !FRONT_FACING && okraj > 1.2) discard;
	}
#endif
#ifdef CUT
	// válec napříč kabinou, užší než rám, aby z něj nic neubíral
	vec3 cd = lpos - cut.xyz;
	if (length(cd.yz) < cut.w && abs(cd.x) < (cd.y > 0.06 ? 0.17 : 0.28)) discard;
#endif
	vec4 a = texture(t_a, UV) * col;
	a.rgb *= mix(vec3(1.0), pow(COLOR.rgb, vec3(2.2)), vc);
	vec4 mr = texture(t_mr, UV);
	float l = dot(a.rgb, vec3(0.3, 0.6, 0.1));
	// přebarvení laku: zachová kresbu a opotřebení
	vec3 painted = paint * (0.25 + 1.5 * l);
	a.rgb = mix(a.rgb, painted, paint_mix);
	float n = vnoise(lpos.xz * 3.1 + lpos.y * 2.0) * 0.6 + vnoise(lpos.zy * 9.0) * 0.4;
	float s = clamp(soot * 1.6 - (1.0 - n), 0.0, 1.0);
	a.rgb = mix(a.rgb, vec3(0.018, 0.016, 0.015), s * 0.9);
	METALLIC = metallic * mr.b * (1.0 - s);
	ROUGHNESS = clamp(mix(roughness * mr.g, 0.9, s), 0.06, 1.0);
#ifdef SKODA
	// průstřel: tmavý otvor, ohnutý holý plech kolem a sražený kouř dozadu
	for (int i = 0; i < dir_n; i++) {
		vec3 d = lpos - dira[i].xyz;
		float R = dira[i].w;
		if (abs(d.x) > R * 3.5 || abs(d.y) > R * 3.5 || abs(d.z) > R * 7.0) continue;
		float zub = (vnoise((lpos.xz + lpos.y) * 2.2 / R) - 0.5) * 0.7 + (vnoise((lpos.zy - lpos.x) * 5.0 / R) - 0.5) * 0.35;
		float q = length(d) / R;
		float hal = length(vec3(d.xy, d.z * (d.z > 0.0 ? 0.42 : 1.0))) / R + zub;
		float saze = smoothstep(2.9, 0.9, hal) * 0.75;
		a.rgb = mix(a.rgb, vec3(0.02, 0.018, 0.016), saze);
		METALLIC *= 1.0 - saze; ROUGHNESS = mix(ROUGHNESS, 0.9, saze);
		float plech = smoothstep(1.32, 1.12, q + zub) * smoothstep(0.62, 0.78, q + zub * 0.8);
		a.rgb = mix(a.rgb, vec3(0.34, 0.34, 0.33) * (0.45 + 0.9 * vnoise(lpos.xz * 9.0 / R + lpos.y * 5.0)), plech * 0.9);
		METALLIC = mix(METALLIC, 0.85, plech); ROUGHNESS = mix(ROUGHNESS, 0.42, plech);
		float dno = smoothstep(0.80, 0.62, q + zub * 0.8);
		a.rgb *= 1.0 - dno * 0.985; METALLIC *= 1.0 - dno; ROUGHNESS = mix(ROUGHNESS, 1.0, dno);
	}
	if (okraj < 2.0) {
		float o = smoothstep(1.3, 0.1, okraj + (n - 0.5) * 0.7) * 0.85;
		a.rgb = mix(a.rgb, vec3(0.022, 0.02, 0.018), o);
		METALLIC *= 1.0 - o; ROUGHNESS = mix(ROUGHNESS, 0.9, o);
		float hrana = smoothstep(0.11, 0.03, okraj);
		a.rgb = mix(a.rgb, vec3(0.42), hrana); METALLIC = mix(METALLIC, 0.9, hrana); ROUGHNESS = mix(ROUGHNESS, 0.4, hrana);
	}
	if (!FRONT_FACING) {
		// vnitřek: podkladová barva, žebra a stíny mezi nimi
		float z = smoothstep(0.42, 0.5, abs(fract(lpos.x * 2.6) - 0.5)) + smoothstep(0.44, 0.5, abs(fract(lpos.z * 1.9) - 0.5));
		a.rgb = mix(vec3(0.050, 0.055, 0.032), vec3(0.012), clamp(z, 0.0, 1.0)); METALLIC = 0.0; ROUGHNESS = 0.8;
	}
#endif
	// Horní plochy jsou lesklejší, nad místní vrstvou deště film mizí.
	float drops = rain_film * (1.0 - smoothstep(0.12, 0.72, (wpos.y - cloud_a.x) / max(cloud_a.y, 1.0)));
	float film = max(wetness, drops * (0.32 + 0.68 * max(wnor.y, 0.0)));
	if (matny) {
		METALLIC *= 0.2; ROUGHNESS = max(ROUGHNESS, 0.75);
		RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	} else ROUGHNESS = max(0.045, ROUGHNESS * (1.0 - 0.55 * film));
	if (snowy > 0.0) {
		float k = smoothstep(0.35, 0.7, wnor.y + (vnoise(wpos.xz * 1.3) - 0.5) * 0.25) * snowy;
		a.rgb = mix(a.rgb, vec3(0.80, 0.84, 0.88), k);
		ROUGHNESS = mix(ROUGHNESS, 0.7, k); METALLIC *= 1.0 - k;
	}
#ifdef RYBA
	if (a.a < 0.45) discard; // okraj ploutví
	// slepá strana platýse je bílá, oko se leskne, ploutve jsou průsvitné
	a.rgb = mix(a.rgb, vec3(0.62, 0.59, 0.54) * (0.75 + 0.5 * l), COLOR.b * 0.92);
	ROUGHNESS = mix(ROUGHNESS, 0.08, COLOR.r);
	BACKLIGHT = a.rgb * COLOR.g * 0.6;
#endif
	ALBEDO = a.rgb;
	NORMAL_MAP = texture(t_n, UV).rgb;
	NORMAL_MAP_DEPTH = nscale;
	AO = mix(1.0, mr.r, ao_strength);
#ifdef SKODA
	IRRADIANCE = svit_zeme(wpos, normalize(wnor));
#endif
	vec4 ml = mountain_light(wpos, wnor);
	AO *= mix(0.42, 1.0, ml.w);
	EMISSION = emission * texture(t_e, UV).rgb + a.rgb * ml.rgb * (1.0 - METALLIC * 0.6);
	if (okna < 0.0 && dot(a.rgb, vec3(0.3, 0.6, 0.1)) < 0.03 && abs(wnor.y) < 0.35 && lpos.y > 3.0 && lpos.y < 14.0 && abs(dot(wnor, normalize(MODEL_MATRIX[0].xyz))) < 0.5) {
		// kajuty lodi: tmavá skla na bocích, většina se svítí
		float h = hash12(floor(vec2(lpos.x / 2.4, lpos.y / 2.6)) + 3.0);
		EMISSION += step(0.22, h) * mix(vec3(1.0, 0.62, 0.30), vec3(1.0, 0.84, 0.60), fract(h * 37.0)) * -okna * (0.5 + 0.7 * fract(h * 91.0));
	}
	if (okna > 0.0 && mr.g < 0.35 && UV.x < 0.93) {
		// okna se rozsvěcejí po místnostech, část domů spí
		vec2 dum = floor(wpos.xz / 24.0), mist = floor(vec2(dot(wpos.xz, vec2(0.7, 0.71)) / 3.1, wpos.y / 2.8));
		float h = hash12(mist + dum * 7.3);
		EMISSION += step(0.52, h) * mix(vec3(1.0, 0.55, 0.22), vec3(1.0, 0.78, 0.50), fract(h * 37.0)) * okna * (0.6 + 0.7 * fract(h * 91.0));
	}
	v_sun = sun_vis(wpos) * cloud_shadow(wpos);
}
