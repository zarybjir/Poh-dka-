// Povrch krajiny: terén (terrain.gdshader) a skutečné skalní stěny (stena.gdshader, STENA). Obě sítě mají touž barvu i světlo, takže na sebe navazují.
#include "terrain_common.gdshaderinc"

uniform sampler2D t_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_far_albedo : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D t_normal : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_far_normal : filter_linear_mipmap, repeat_disable;
uniform sampler2D t_water : filter_linear, repeat_disable;
uniform sampler2DArray t_det_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // rgb lineární albedo/2 (sRGB), a výška
uniform sampler2DArray t_det_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_wn_a : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_wn_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_foam : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray t_sk_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // skalní stěny ve 4K: 0 kvádry, 1 lomy
uniform sampler2DArray t_sk_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sk_mean[2];
uniform float sk_size[2];
uniform float svisle = 0.0; // 1 = skála puká svisle (Zion, norské fjordy), 0 = leží v lavicích (vápenec, břidlice); podle fotografií
uniform float kresba = 1.0; // síla kresby a stínů ve spárách
uniform float rez = 0.0; // rezavé zvětralé plochy
uniform int tvar = 0; // 1 = stěny zblízka skutečně vystupují
uniform float jas_k = 0.6; // síla kresby z odrazu laseru
uniform vec3 det_mean[9];
uniform float det_size[9];
uniform vec3 cam_pos;
uniform vec3 cam_pos2; // druhý hráč, jinak totéž místo
uniform float lod_k = 2.6;
uniform float winter = 0.0;      // 0 léto, 1 zima
uniform float podzim = 0.0;      // zbarvené lesy, traviny a keře
uniform vec4 podzim_dole = vec4(0.0);
uniform vec4 podzim_nahore = vec4(0.0);
uniform float podzim_y = 1000.0;
uniform float udoli_y = -9000.0; // výška, pod kterou je rovné dno údolí loukou, i když je na snímku šedé
uniform float snow_line = 2700.0;
uniform float wet = 0.0;
uniform float wind = 1.0;
uniform float wtime = 0.0;
uniform float mesic = 0.0; // noc: měsíční lesk na vodě
uniform float sea_level = -1000.0;
uniform sampler2D t_far_water : filter_nearest, repeat_disable;
uniform float far_water = 0.0;
uniform float view_k = 1.0;
uniform float pesky = 0.0; // hráč chodí po zemi: zblízka je v lese vidět hrabanka a mech, ne jen stín korun
uniform sampler2D t_hmax : filter_nearest_mipmap, repeat_disable; // nejvyšší místo dlaždice 192 m, výš v mipmapách větších
uniform float dbg = 0.0;
uniform vec3 water_deep : source_color = vec3(0.012, 0.045, 0.05);
uniform vec3 sky_amb = vec3(0.3, 0.4, 0.55);
uniform vec3 sun_col = vec3(1.0);
uniform int quality = 2;
uniform float vscale = 1.0;      // převýšení terénu; pokryv se řídí skutečným sklonem
uniform float strata = 0.6;      // vrstvení skály
uniform float stain = 0.6;       // svislé stékance
uniform vec3 rock_tint = vec3(1.03, 1.0, 0.95);
uniform float rock_own = 0.0;    // 1 = skála si drží teplý odstín ze snímku (pískovec)

uniform sampler2D t_steny : filter_linear, repeat_disable; // 1 = stojí tu stěna z laserového měření, terén za ni ustoupí
uniform bool steny_on = false;
uniform vec2 vchod = vec2(1e7); // nejbližší vchod do jeskyně
#ifdef STENA
varying vec3 v_n;
varying vec4 v_st; // jas skály z odrazu laseru, dutiny, podíl stěny (na okraji sítě přechází do terénu)
#endif

varying vec3 wtv; // skutečné místo po vytvarování stěny; mapy a kresba se čtou podle wp na původní ploše, jinak by se na stěně natáhly
varying vec3 wp;
varying float v_sun;

const int L_ROCK = 0;
const int L_SCREE = 1;
const int L_GRASS = 2;
const int L_FOREST = 3;
const int L_SNOW = 4;
const int L_ICE = 5;
const int L_ROAD = 6;

#include "rain.gdshaderinc"
#include "hladina.gdshaderinc"
#include "vlny.gdshaderinc"
#include "lampy.gdshaderinc"
#include "brazdy.gdshaderinc"
float water_h(vec2 p) { return h_range.x + textureLod(t_water, p / NEAR_SIZE + 0.5, 0.0).r * h_range.y; }

// Hladina ve vzdálené oblasti, -9999 = souš
float far_wl(vec2 p) {
	if (far_water < 0.5) return -9999.0;
	float v = textureLod(t_far_water, p / FAR_SIZE + 0.5, 0.0).r;
	return v < 0.00002 ? -9999.0 : h_range.x + v * h_range.y;
}
#include "rany.gdshaderinc"
float surf_h(vec2 p) {
	float h = height_smooth(p) + rany_h(p);
	vec2 a = abs(p);
	if (max(a.x, a.y) < 12000.0) {
		float s = textureLod(t_masks, p / NEAR_SIZE + 0.5, 0.0).b;
		if (s > 0.5) h = max(h, water_h(p));
	}
	else h = max(h, far_wl(p));
	return max(h, sea_level);
}

// Reliéf skutečných stěn (letecké laserové měření, 0,5 m): normála, dutiny, výška
uniform sampler2DArray t_relief : filter_linear_mipmap_anisotropic, repeat_enable;

// Podíl tří směrů promítání. Ostrý přechod: dvě fotografie přes sebe by se slily do šmouh.
vec3 strany(vec3 n) {
	vec3 w = n * n;
	w = w * w * w; w *= w; // n^12
	w /= w.x + w.y + w.z;
	w = max(w - 0.06, 0.0);
	return w / (w.x + w.y + w.z);
}
const float LOM = 96.0; // velké lavice a kvádry: táž stěna ve větším měřítku
// Snímek na stěně velikosti m; u svisle pukající skály otočený a protažený do výšky
vec2 na_stenu(vec2 t, float m) { return svisle > 0.5 ? vec2(t.y / (m * 1.7), t.x / (m * 0.85)) : t / m; }
vec2 otoc(vec2 q) { return svisle > 0.5 ? vec2(-q.y, -q.x * 0.6) : q; } // normála ze snímku do směrů stěny
vec2 ohyb_lomu(vec3 p) { return vec2(vnoise(p.xz / 57.0 + p.y / 61.0), vnoise(p.zx / 53.0 - p.y / 49.0)) * 6.0; }

// O kolik metrů skála vystupuje kolmo ke stěně; d = vzdálenost kamery. Závisí jen na místě a vzdálenosti, sousední dlaždice proto navazují.
float vystup(vec3 p, vec3 n, float d) {
	// tady naopak pozvolný přechod, jinak by se stěna na nárožích roztrhala do schodů
	vec3 w = n * n * abs(n);
	w /= w.x + w.y + w.z;
	w = max(w - 0.07, 0.0);
	w /= w.x + w.y + w.z;
	float ka = 1.0 - smoothstep(550.0, 1150.0, d), kc = 1.0 - smoothstep(110.0, 230.0, d);
	float px = log2(max(0.75, d / 110.0)); // velikost trojúhelníku v tomto místě
	vec2 oh = ohyb_lomu(p);
	float o = 0.0;
	for (int i = 0; i < 3; i++) {
		if (w[i] <= 0.0) continue;
		vec2 t = i == 0 ? vec2(p.z, -p.y) : (i == 1 ? p.xz : vec2(p.x, -p.y));
		float r = (textureLod(t_sk_a, vec3(i == 1 ? (t + oh) / LOM : na_stenu(t + oh, LOM), 0.0), px + 5.6).a - 0.62) * 6.4;
		r += (textureLod(t_relief, vec3((t + 31.0) / 83.0, float(((i == 1 ? 2 : i / 2) + 1) % 3)), max(px + 3.8, 0.0)).a - 0.5) * 7.0;
		if (kc > 0.0) r += kc * (textureLod(t_sk_a, vec3(i == 1 ? t / sk_size[0] : na_stenu(t, sk_size[0]), 0.0), px + 7.0).a - 0.6) * 1.5;
		o += w[i] * r;
	}
	return clamp(o, -5.0, 3.0) * ka * (1.0 - 0.45 * rock_own); // pískovec je hladší
}

#ifdef STENA
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wtv = wp;
	v_n = normalize(vec3(CUSTOM0.x, CUSTOM0.y / vscale, CUSTOM0.z));
	v_st = vec4(COLOR.rg * 2.0 - 1.0, COLOR.ba);
	NORMAL = vec3(0.0, 1.0, 0.0);
}
#else
void vertex() {
	float cell = MODEL_MATRIX[0].x;
	vec2 g = VERTEX.xz; // 0..64
	vec2 base = MODEL_MATRIX[3].xz;
	// Bod se přesouvá na hrubší mřížku podle vzdálenosti. Na strmé stěně je dlaždice vysoká i přes sto metrů, takže hrubší soused
	// už může být sám v přechodu; bod proto projde všemi stupni stejně jako soused a mezi dlaždicemi nevznikne škvíra.
	vec2 p = base + g * cell;
	float c = cell, k = 0.0;
	for (int i = 0; i < 4; i++) {
		float h0 = height_lin(p);
		float d = min(distance(cam_pos, vec3(p.x, h0, p.y)), distance(cam_pos2, vec3(p.x, h0, p.y)));
		float r = c * 64.0 * lod_k;
		k = clamp((d - r * 0.66) / (r * 0.28), 0.0, 1.0);
		if (k <= 0.0) break;
		p = base + (g - fract(g * 0.5) * 2.0 * k) * c;
		if (k < 1.0) break;
		g = floor(g * 0.5);
		c *= 2.0;
	}
	float h = surf_h(p);
	h += vl_zdvih(p, min(distance(cam_pos, vec3(p.x, h, p.y)), distance(cam_pos2, vec3(p.x, h, p.y))), lod_k);
	if (clun_on) h -= clun_dno(p) * min(vl_vyska * 0.5, 0.4);
	wp = vec3(p.x, h, p.y);
	wtv = wp;
	float dk = min(distance(cam_pos, wp), distance(cam_pos2, wp));
	if (tvar > 0 && dk < 1150.0 && max(abs(p.x), abs(p.y)) < 11500.0) {
		vec2 uv = p / NEAR_SIZE + 0.5;
		vec2 nn = textureLod(t_normal, uv, 1.0).rg * 2.0 - 1.0;
		vec3 n = normalize(vec3(nn.x, sqrt(max(0.02, 1.0 - dot(nn, nn))), nn.y));
		float st = 1.0 - smoothstep(0.58, 0.74, normalize(vec3(n.x, n.y * vscale, n.z)).y);
		if (st > 0.0) {
			vec4 m = textureLod(t_masks, uv, 1.0);
			st *= (1.0 - smoothstep(0.02, 0.25, m.b)) * (1.0 - smoothstep(0.02, 0.25, m.a)) * (1.0 - m.g);
			st *= smoothstep(8.0, 20.0, distance(p, vchod)); // u vchodu do jeskyně drží terén přesně výškovou mapu
			if (st > 0.0) wtv += n * vystup(wp, n, dk) * st;
		}
	}
	if (steny_on && max(abs(p.x), abs(p.y)) < 12000.0) {
		vec2 uv = p / NEAR_SIZE + 0.5;
		// čím hrubší dlaždice, tím dál musí ustoupit, aby její hrany před stěnu nevyčnívaly; závisí jen na místě a vzdálenosti
		float kr = clamp(dk / 166.0, 3.0, 60.0);
		float z = textureLod(t_steny, uv, 0.0).r;
		// Svislý sráz má v mřížce jen bod nahoře a bod dole a šikmé hrany mezi nimi by stěnou prorážely.
		// Body u jeho hrany proto klesnou až k patě a svah mezi nimi se schová za stěnu.
		float zo = z, dno = h, ro = kr * 2.0 + 4.0;
		for (int i = 0; i < 8; i++) {
			vec2 o = p + vec2(cos(float(i) * 0.7854), sin(float(i) * 0.7854)) * ro;
			zo = max(zo, textureLod(t_steny, o / NEAR_SIZE + 0.5, 0.0).r);
			dno = min(dno, height_lin(o));
		}
		if (z > 0.0) {
			vec2 nn = textureLod(t_normal, uv, clamp(log2(kr / 6.0) + 1.0, 1.0, 5.0)).rg * 2.0 - 1.0;
			vec3 n = normalize(vec3(nn.x, sqrt(max(0.02, 1.0 - dot(nn, nn))), nn.y));
			wtv = mix(wtv, wp, z) - z * (n * (7.0 + 1.3 * kr) + vec3(0.0, 4.0 + 0.5 * kr, 0.0));
		}
		wtv.y -= zo * (h - dno) * smoothstep(1.7, 3.0, (h - dno) / ro);
	}
	VERTEX = vec3((wtv.x - base.x) / cell, wtv.y, (wtv.z - base.y) / cell);
	NORMAL = vec3(0.0, 1.0, 0.0);
}
#endif

// dw = odklon normály ve světě, jen u skály
void layer(int l, vec3 p, vec3 n, float fade, out vec3 c, out vec3 nr, out float h, out vec3 dw) {
	// cliffy promítá svisle, ostatní shora
	vec2 uv = p.xz / det_size[l];
	vec2 uv2 = uv * 0.093 + 0.13;
	dw = vec3(0.0);
	if (l == L_ROCK) {
		float cb = 0.82 + 0.36 * vnoise(p.xz / 19.0 + p.y / 23.0);
		float vel = vnoise(p.xz / 31.0 + p.y / 27.0);
		if (fade <= 0.01) {
			// daleko se kresba textury už neuplatní, takže se ani nečte
			c = vec3(1.0 + (max(cb, 0.45) - 1.0) * (rock_own > 0.5 ? 0.42 : 0.68) * (0.55 + 0.9 * vel));
			h = 0.5;
			nr = vec3(0.0, 0.0, 0.85);
			return;
		}
		// Rozlámané kvádry a hustě popraskaná stěna se střídají po plochách desítek metrů
		vec3 w = strany(n);
		float k1 = smoothstep(0.36, 0.64, vnoise(p.xz / 61.0 + p.y / 47.0) * 0.65 + vnoise(p.zx / 17.0 - p.y / 21.0) * 0.35);
		vec4 a0 = vec4(0.0), n0 = vec4(0.0), a1 = vec4(0.0), n1 = vec4(0.0);
		vec3 d0 = vec3(0.0), d1 = vec3(0.0);
		for (int i = 0; i < 3; i++) {
			if (w[i] <= 0.0) continue;
			vec2 t = i == 0 ? vec2(p.z, -p.y) : (i == 1 ? p.xz : vec2(p.x, -p.y));
			vec3 U = i == 0 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0), V = i == 1 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
			vec2 gx = dFdx(t), gy = dFdy(t);
			if (k1 < 0.98) {
				vec3 u = vec3(i == 1 ? t / sk_size[0] : na_stenu(t, sk_size[0]), 0.0);
				vec2 g1 = i == 1 ? gx / sk_size[0] : na_stenu(gx, sk_size[0]), g2 = i == 1 ? gy / sk_size[0] : na_stenu(gy, sk_size[0]);
				a0 += w[i] * textureGrad(t_sk_a, u, g1, g2);
				vec4 q = textureGrad(t_sk_n, u, g1, g2);
				vec2 qn = q.xy * 2.0 - 1.0;
				if (i != 1) qn = otoc(qn);
				n0 += w[i] * q; d0 += w[i] * (U * qn.x + V * qn.y);
			}
			if (k1 > 0.02) {
				vec3 u = vec3((i == 1 ? t / sk_size[1] : na_stenu(t, sk_size[1])) + 0.31, 1.0);
				vec2 g1 = i == 1 ? gx / sk_size[1] : na_stenu(gx, sk_size[1]), g2 = i == 1 ? gy / sk_size[1] : na_stenu(gy, sk_size[1]);
				a1 += w[i] * textureGrad(t_sk_a, u, g1, g2);
				vec4 q = textureGrad(t_sk_n, u, g1, g2);
				vec2 qn = q.xy * 2.0 - 1.0;
				if (i != 1) qn = otoc(qn);
				n1 += w[i] * q; d1 += w[i] * (U * qn.x + V * qn.y);
			}
		}
		// přechod sleduje výšku kamene, ne rovnou čáru
		float km = k1 <= 0.02 ? 0.0 : (k1 >= 0.98 ? 1.0 : smoothstep(-0.12, 0.12, (a1.a + k1) - (a0.a + 1.0 - k1)));
		vec4 cn = mix(n0, n1, km);
		vec3 ca = mix(a0.rgb / sk_mean[0], a1.rgb / sk_mean[1], km);
		h = mix(0.5, mix(a0.a, a1.a, km), fade);
		dw = mix(d0, d1, km) * fade * (1.0 - 0.35 * rock_own);
		c = mix(vec3(cb), ca * sqrt(cb), fade);
		c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.45);
		c = 1.0 + (clamp(c, 0.18, 1.9) - 1.0) * 0.95 * kresba * (0.75 + 0.5 * vel);
		c *= mix(1.0, 0.45 + 0.62 * cn.a, fade * kresba); // spáry a převisy ve stínu
		nr = vec3(0.0, 0.0, mix(0.85, cn.b, fade));
		return;
	}
	vec3 m = det_mean[l];
	vec4 cb = l == L_SCREE ? vec4(m * (0.82 + 0.36 * vnoise(p.xz / 14.0)), 0.5) : texture(t_det_a, vec3(uv2, float(l)));
	if (fade > 0.01) {
		vec4 ca = texture(t_det_a, vec3(uv, float(l)));
		vec4 cn = texture(t_det_n, vec3(uv, float(l)));
		c = mix(cb.rgb / m, ca.rgb / m * sqrt(cb.rgb / m), fade);
		h = mix(cb.a, ca.a, fade);
		nr = vec3((cn.rg * 2.0 - 1.0) * fade, mix(0.85, cn.b, fade));
	} else { c = cb.rgb / m; h = cb.a; nr = vec3(0.0, 0.0, 0.88); }
}

// Struktura skály a suti v měřítku desítek až stovek metrů: x = jas, yz = sklon v rovině terénu
// Římsy, komíny a odlomené hrany z naměřeného reliéfu.
// dw = odklon normály ve světě, x = dutiny, y = výška, z = drobný vlastní stín
vec3 rock_relief(vec3 p, vec3 n, float tile, int sh, float shade, out vec3 dw) {
	vec3 w = pow(abs(vec3(n.x, n.y * 0.72, n.z)), vec3(4.0));
	w /= w.x + w.y + w.z;
	w = max(w - 0.12, 0.0);
	w /= w.x + w.y + w.z;
	dw = vec3(0.0);
	vec2 o = vec2(0.0);
	float vis = 0.0;
	for (int i = 0; i < 3; i++) {
		if (w[i] <= 0.0) continue;
		vec3 U = i == 0 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
		vec3 V = i == 1 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, -1.0, 0.0);
		float l = float(((i == 1 ? 2 : i / 2) + sh) % 3);
		vec2 uv = vec2(dot(p, U), dot(p, V)) / tile;
		vec4 s = texture(t_relief, vec3(uv, l));
		vec2 g = s.rg * 2.0 - 1.0;
		dw += w[i] * (U * g.x + V * g.y);
		o += w[i] * s.ba;
		float v = 1.0;
		if (shade > 0.01 && w[i] > 0.3) {
			vec2 ld = vec2(dot(sun_dir, U), dot(sun_dir, V));
			float ll = max(length(ld), 0.05), tn = max(dot(sun_dir, n), 0.02) / ll;
			ld /= ll;
			float H = tile * 0.047; // výškový rozsah reliéfu v metrech
			for (int k = 0; k < 3; k++) {
				float d = tile * (k == 0 ? 0.008 : (k == 1 ? 0.022 : 0.05));
				float h = textureLod(t_relief, vec3(uv + ld * d / tile, l), k == 2 ? 2.0 : 1.0).a;
				v = min(v, 1.0 - smoothstep(0.01 * H, 0.13 * H, (h - s.a) * H - d * tn));
			}
			v = mix(1.0, v, shade);
		}
		vis += w[i] * v;
	}
	return vec3(o, vis);
}

// Lavice (vodorovné vrstvy) a svislé tmavé stékance na stěnách: x = jas vrstev, y = stékance, z = sklon římsy
vec3 cliff(vec3 p, vec3 n, float vd) {
	float wa = vnoise(p.xz / 74.0) * 16.0 + vnoise(p.xz / 21.0) * 4.5;
	float al = dot(p.xz, vec2(0.62, 0.78));
	float y = p.y + wa + al * 0.06;
	float fd = (1.0 - smoothstep(700.0, 2600.0, vd)) * (1.0 - smoothstep(2500.0, 4000.0, vd * view_k));
	float b0 = vnoise(vec2(y / 11.0, al / 170.0));
	float b1 = vnoise(vec2((y + 2.2) / 11.0, al / 170.0));
	float c0 = 0.5, c1 = 0.5;
	if (fd > 0.01) { c0 = vnoise(vec2(y / 2.9 + 9.0, al / 38.0)); c1 = vnoise(vec2((y + 0.7) / 2.9 + 9.0, al / 38.0)); }
	vec2 aw = abs(n.xz) / max(abs(n.x) + abs(n.z), 1e-3);
	float u = mix(p.x, p.z, smoothstep(0.35, 0.65, aw.x)) + wa * 0.35;
	float s = vnoise(vec2(u / 13.0, p.y / 210.0)) * 0.6 + mix(0.5, vnoise(vec2(u / 3.4, p.y / 85.0)), fd) * 0.4;
	return vec3(b0 * 0.62 + mix(0.5, c0, fd) * 0.38, smoothstep(0.50, 0.78, s), (b0 - b1) * 1.6 + (c0 - c1) * fd);
}

// Barva skály bez zelené: šedá podle jasu, u pískovce teplý odstín ze snímku
uniform float ziva = 1.0; // pestrost a členitost skály, 0 = jednolitá
vec3 rock_col(vec3 a) {
	float l = dot(a, vec3(0.3, 0.6, 0.1));
	vec3 g = l * rock_tint;
	if (rock_own < 0.5) return g;
	return mix(g, vec3(a.r, min(a.g, a.r * 0.86), min(a.b, a.r * 0.76)), smoothstep(-0.02, 0.10, (a.r - a.g) / max(l, 0.01)));
}

// Keře a kleč: x = zakrytí, yz = klenutí koruny, w = vržený stín
float bush_cell(vec2 p, float dens, out vec2 d) {
	vec2 q = p / 10.5, i = floor(q);
	vec2 h = hash22(i + 31.7);
	float r = mix(0.12, 0.38, min(h.x * h.x + 0.15 * h.y, 1.0));
	d = (fract(q) - 0.5 - (hash22(i + 7.1) - 0.5) * (0.98 - 2.0 * r)) / r;
	return hash12(i + 3.3) < dens ? 1.0 : 0.0;
}
vec4 bushes(vec2 p, float dens, float px) {
	vec2 e = vec2(vnoise(p * 1.7), vnoise(p * 1.7 + 9.0)) - 0.5;
	vec2 d, s;
	float k = bush_cell(p + e * 1.1, dens, d), ks = bush_cell(p + e * 1.1 + normalize(sun_dir.xz + 1e-4) * min(1.5 / max(sun_dir.y, 0.2), 4.5), dens, s);
	float aa = clamp(px * 0.5, 0.12, 1.0);
	float c = k * smoothstep(1.0 + aa * 0.5, 1.0 - aa, length(d));
	return vec4(c, d * c, ks * smoothstep(1.0 + aa, 1.0 - aa, length(s)) * (1.0 - c));
}

// Výška korun nad zemí pro odraz v hladině: les není hladký povrch, má špičaté vrcholky
float koruny(vec2 p) {
	if (max(abs(p.x), abs(p.y)) > NEAR_SIZE * 0.5 - 40.0) return 0.0;
	float m = textureLod(t_masks, p / NEAR_SIZE + 0.5, 0.0).r;
	return m < 0.2 ? 0.0 : smoothstep(0.2, 0.6, m) * (5.0 + 21.0 * vnoise(p / 5.5));
}


vec3 macro_albedo(vec2 p) {
	float w = near_w(p);
	vec3 c = vec3(0.0);
	if (w > 0.0) {
		vec2 u = p / NEAR_SIZE + 0.5;
		vec3 a = textureLod(t_albedo, u, 1.0).rgb;
		float f = textureLod(t_masks, u, 1.0).r;
		vec2 sn = textureLod(t_normal, u, 1.0).rg * 2.0 - 1.0;
		float ny = sqrt(max(0.02, 1.0 - dot(sn, sn)));
		float ny_v = ny;
		ny = ny * vscale / sqrt(dot(sn, sn) + ny * ny * vscale * vscale);
		f *= smoothstep(0.68, 0.79, ny_v);
		a = mix(a, rock_col(a), smoothstep(0.80, 0.62, ny));
		vec3 fr = vec3(0.026, 0.037, 0.016) * (0.7 + 0.6 * vnoise(p / 9.0));
		if (podzim > 0.0) {
			vec4 pc = mix(podzim_dole, podzim_nahore, smoothstep(-110.0, 110.0, height_lin(p) - podzim_y));
			fr = mix(fr, 0.034 * pc.rgb, podzim * smoothstep(0.62 - pc.a * 0.62, 0.86 - pc.a * 0.62, vnoise(p / 13.0) * 0.45 + vnoise(p / 58.0 + 11.0) * 0.55));
		}
		c += w * mix(a, fr, smoothstep(0.1, 0.6, f) * 0.85);
	}
	if (w < 1.0) c += (1.0 - w) * textureLod(t_far_albedo, p / FAR_SIZE + 0.5, 0.0).rgb;
	return c;
}

float snow_cover(vec3 p, vec3 n, float glacier) {
	// hluboko pod sněžnou čarou a mimo ledovec vyjde vždy nula
	if (winter <= 0.0 && glacier <= 0.0 && p.y < snow_line - 371.0) return 0.0;
	float ns = vnoise(p.xz / 90.0) * 0.6 + vnoise(p.xz / 23.0) * 0.3 + vnoise(p.xz / 6.0) * 0.1;
	float byh = smoothstep(-160.0, 160.0, p.y - snow_line + (ns - 0.5) * 420.0 - (1.0 - n.y) * 300.0);
	float hold = smoothstep(0.52, 0.76, n.y + (ns - 0.5) * 0.34);
	float s = max(byh * hold, glacier * smoothstep(0.35, 0.6, n.y));
	return clamp(max(s, winter * hold), 0.0, 1.0);
}

void fragment() {
	vec2 p = wp.xz;
	float w = near_w(p);
	vec3 alb = vec3(0.0);
	vec2 nn = vec2(0.0);
	float ao = 0.0, curv = 0.0, sun_k = 1.0;
	vec4 mk = vec4(0.0);
	vec2 uvn = p / NEAR_SIZE + 0.5;
	vec2 uvf = p / FAR_SIZE + 0.5;
	if (w > 0.0) {
		alb += w * texture(t_albedo, uvn).rgb;
		vec4 t = texture(t_normal, uvn);
		nn += w * (t.rg * 2.0 - 1.0); ao += w * t.b; curv += w * t.a;
		mk = texture(t_masks, uvn) * vec4(w, w, 1.0, w);
	}
	if (w < 1.0) {
		alb += (1.0 - w) * texture(t_far_albedo, uvf).rgb;
		vec4 t = texture(t_far_normal, uvf);
		nn += (1.0 - w) * (t.rg * 2.0 - 1.0); ao += (1.0 - w) * t.b; curv += (1.0 - w) * t.a;
	}
	vec3 n = normalize(vec3(nn.x, sqrt(max(0.02, 1.0 - dot(nn, nn))), nn.y));
	float wl = -9999.0;
	bool water = false;
	float sd = 0.0;
#ifdef STENA
	float podil = v_st.z;
	float mereno = podil * v_st.w * 0.42; // stěna z hustého mračna má i drobný tvar a jas, vypůjčená kresba ji jen doplní
	n = normalize(mix(n, normalize(v_n), podil));
	alb = mix(alb, textureLod(t_albedo, uvn, 4.5).rgb, podil * smoothstep(0.80, 0.55, n.y)); // snímek shora je na stěně roztažený do pruhů
	curv = mix(curv, clamp(0.5 + v_st.y * 0.55, 0.0, 1.0), podil);
	ao = mix(ao, clamp(ao + v_st.y * 0.5, 0.05, 1.0), podil);
#else
	const float podil = 0.0, mereno = 0.0;
#endif
#ifndef STENA
	if (w > 0.5 && mk.b > 0.02) { wl = water_h(p); sd = (textureLod(t_masks, uvn, 0.0).b - 0.5) * 96.0; water = sd > 0.0; }
	else if (w <= 0.5 && far_wl(p) > -9000.0 && wp.y <= far_wl(p) + 2.0) { wl = far_wl(p); water = true; sd = 48.0; }
	else if (sea_level > -900.0 && wp.y <= sea_level + 2.0 && w <= 0.5) { wl = sea_level; water = true; sd = 48.0; }
#endif

	vec3 view_w = normalize(wtv - CAMERA_POSITION_WORLD);
	float vdist = distance(wtv, CAMERA_POSITION_WORLD);
	float vd = vdist / view_k; // podle ní slábnou podrobnosti, view_k je nastavená vzdálenost podrobností
	// Kresba menší než bod obrazu se nepočítá, ani když ji nastavená vzdálenost dovoluje: 1 km = asi 1 m na bod.
	#define VIDET(a, b) (1.0 - smoothstep(a, b, vdist))

	// odsazení po normále: na svislé stěně by hrubá mřížka stínů dělala zuby
	// Hrubší síť v dálce seřízne horní hranu srázu a leží pod skutečnou zemí. Stín se tam bere na skutečném povrchu a sklon ze sítě.
	float zap = 0.0;
#ifndef STENA
	vec3 gn = cross(dFdy(wp), dFdx(wp));
	if (vdist > 600.0) {
		zap = max(height_lin(p) - wp.y, 0.0);
		float gl = length(gn);
		if (zap > 5.0 && gl > 1e-9) n = normalize(mix(n, gn * sign(gn.y + 1e-12) / gl, smoothstep(5.0, 22.0, zap)));
	}
#endif
#ifdef STENA
	// Mapa stínů má krok 6 m a hrana srázu na ní dělá schody; svislá stěna se proto ptá dál před sebou a průměruje podél sebe.
	vec3 ven = n * mix(11.0, 24.0, podil * smoothstep(0.5, 0.25, n.y)), pod = normalize(vec3(-n.z, 0.0, n.x) + 1e-4) * 7.0 * podil;
	float lit_k = (sun_vis(wp + ven) + sun_vis(wp + ven + pod) + sun_vis(wp + ven - pod)) / 3.0 * cloud_shadow(wp);
#else
	float lit_k = sun_vis(wp + vec3(0.0, zap, 0.0) + n * 11.0 * smoothstep(0.85, 0.5, n.y)) * cloud_shadow(wp);
#endif

	if (water) {
		// ---- Voda ----
		float bed = height_lin(p);
		float depth = max(wl - bed, 0.0) + clamp(sd * 0.25, 0.0, 6.0);
		float f1 = 1.0 - smoothstep(150.0, 1800.0, vd);
		vec2 q = p + vec2(wtime * 1.3, wtime * 0.7);
		vec2 nA = texture(t_wn_a, q / 37.0).rg * 2.0 - 1.0;
		vec2 nB = texture(t_wn_b, (p.yx - vec2(wtime * 1.1, -wtime * 0.6)) / 11.0).rg * 2.0 - 1.0;
		vec2 nC = texture(t_wn_a, (p + vec2(-wtime * 2.6, wtime * 1.9)) / 211.0).rg * 2.0 - 1.0;
		vec2 nD = texture(t_wn_b, (p * 0.83 + vec2(wtime * 3.0, wtime)) / 1130.0).rg * 2.0 - 1.0;
		float gust = 0.35 + 1.1 * smoothstep(0.25, 0.8, vnoise(p / 520.0 + wtime * 0.012) * 0.6 + vnoise(p / 170.0 - wtime * 0.02) * 0.4);
		vec2 wv = (nA * 0.45 * f1 + nB * 0.35 * f1 * f1 + nC * 0.45 + nD * 0.3) * 0.16 * wind * gust;
		// zblízka drobné vlnky, podle kterých je při nízkém letu poznat rychlost
		float nearw = 1.0 - smoothstep(40.0, 420.0, vd);
		wv += ((texture(t_wn_b, (p + vec2(wtime * 0.9, -wtime * 0.5)) / 6.3).rg * 2.0 - 1.0) * 0.6 + nB) * 0.075 * nearw;
		wv += vl_ceren(p, clamp(0.30 + 0.45 * wind * gust, 0.0, 1.3), vd);
		vec3 st = stopa(p, stopa_a, stopa_k.x) + stopa(p, stopa_b, stopa_k.y);
		if (lodi > 0) st += brazdy(p);
		wv += st.xy;
		float tma = 0.0;
		if (vd < 130.0) {
			// z člunu je hladina na dosah: jemné vlnění, kruhy a brázda
			float bl = 1.0 - smoothstep(12.0, 130.0, vd), bl2 = 1.0 - smoothstep(4.0, 26.0, vd);
			wv += ((texture(t_wn_a, (p.yx + vec2(wtime * 0.42, -wtime * 0.31)) / 2.3).rg * 2.0 - 1.0) * 0.080 * bl + (texture(t_wn_b, (p - vec2(wtime * 0.17, wtime * 0.23)) / 0.71).rg * 2.0 - 1.0) * 0.045 * bl2) * (0.45 + 0.55 * wind);
			if (kruhu > 0) wv += krouzky(p);
			if (clun_on) { vec3 cl = clun(p, tma); wv += cl.xy; st.z = max(st.z, cl.z); }
			if (plov_on > 0.0) { vec3 pl = plovaky(p); wv += pl.xy; tma = max(tma, pl.z); }
		}
		vec2 pv = wv * mix(1.0, 0.12, vl_bourka); // posun pěny; prudký sklon a kruhy od deště by její kresbu roztrhaly
		if (wet > 0.0) wv += wet * rain_rings(p, wtime, vdist);
		// skutečné vlny: sklon, zdvih a pěna na hřebenech
		float vm = w > 0.5 ? vl_misto(p, sd) : 0.85, bod = vdist * 0.0013 / clamp(-view_w.y, 0.08, 1.0);
		vec4 vg = vl_vyska > 0.0 ? vl_plocha(p, vm, bod) : vec4(0.0);
		float vh = vg.z / max(vl_vyska, 0.05);
		vec3 wn = normalize(vec3(wv.x + vg.x, 1.0, wv.y + vg.y));
		float rough = mix(0.05, 0.16, 1.0 - f1) * (0.7 + 0.5 * gust);
		vec3 trans = exp(-depth * vec3(0.42, 0.13, 0.11));
		vec3 bedc = alb * vec3(0.9, 0.95, 0.85);
		vec3 hlub = mix(water_deep, vec3(0.022, 0.042, 0.044), vl_bourka * 0.7) + vec3(0.004, 0.044, 0.036) * smoothstep(0.05, 0.6, vh) * vl_bourka;
		vec3 col = mix(hlub, bedc * 0.55, trans);
		// odraz hor paprskem nad výškovou mapou
		vec3 r = reflect(view_w, normalize(vec3(wv.x * 0.78 + vg.x * 0.85, 1.0, wv.y * 0.78 + vg.y * 0.85)));
		r.y = max(r.y, 0.015);
		vec4 refl = vec4(0.0);
		if (quality > 0) {
			// krok podle výšky nad terénem, aby paprsek nepřeskočil hřebeny
			float dith = hash12(FRAGCOORD.xy + fract(TIME * 13.7) * 97.0);
			float t = 6.0 + 14.0 * dith;
			int steps = quality > 1 ? 52 : 26;
			float kst = quality > 1 ? 0.045 : 0.10;
			float pt = 0.0;
			int lv = 2;
			vec2 rs = step(0.0, r.xz), ri = 1.0 / (abs(r.xz) + 1e-5);
			float th = -1.0, volno = 1e6, tv = 0.0, kryje = 1.0; // jak těsně paprsek mine hřeben a kde
			bool sky = false;
			for (int i = 0; i < steps; i++) {
				vec3 s = vec3(p.x, wl, p.y) + r * t;
				if (s.y > h_range.x + h_range.y + 26.0) { sky = true; break; }
				// nad nejvyšším místem dlaždice paprsek přeskočí na její konec
				float cs = 192.0 * float(1 << lv);
				vec2 cq = (s.xz + FAR_SIZE * 0.5) / cs;
				float nej = texelFetch(t_hmax, clamp(ivec2(floor(cq)), ivec2(0), ivec2((512 >> lv) - 1)), lv).r;
				if (s.y > nej + 1.0) {
					if (lv < 2 && (s.y - nej) / t < volno) { volno = (s.y - nej) / t; tv = t; }
					vec2 ex = abs(floor(cq) + rs - cq) * cs * ri;
					t += min(ex.x, ex.y) + 1.0;
					pt = t;
					if (t > FAR_SIZE) { sky = true; break; }
					lv = min(lv + 1, 5);
					continue;
				}
				if (lv > 0) { lv--; continue; }
				float h = height_lin(s.xz);
				if (s.y - h < 26.0) h += koruny(s.xz);
				if (h > s.y) {
					float a = pt, b = t;
					for (int j = 0; j < 4; j++) { float m = (a + b) * 0.5; vec3 x = vec3(p.x, wl, p.y) + r * m; if (height_lin(x.xz) + koruny(x.xz) > x.y) b = m; else a = m; }
					th = b;
					break;
				}
				if ((s.y - h) / t < volno) { volno = (s.y - h) / t; tv = t; }
				pt = t; t += max((s.y - h) * 0.7, 9.0 + t * kst) * (0.85 + 0.3 * dith);
			}
			// když paprsku dojdou kroky těsně nad břehem, zrcadlí se břeh, ne obloha
			if (th < 0.0 && !sky) th = t;
			// obrys hor v odrazu je měkký: vlnky menší než bod obrazu ho rozmažou
			if (th < 0.0 && volno < 0.16) { th = tv; kryje = 1.0 - smoothstep(0.0, 0.16, volno); }
			if (th > 0.0) {
				vec3 x = vec3(p.x, wl, p.y) + r * th;
				vec3 c = macro_albedo(x.xz);
				vec2 rn = textureLod(t_normal, x.xz / NEAR_SIZE + 0.5, 1.0).rg * 2.0 - 1.0;
				vec3 hn = normalize(vec3(rn.x, 0.7, rn.y));
				c = mix(c, vec3(0.8, 0.84, 0.9), snow_cover(x, hn, 0.0));
				float vis = sun_vis(x) * cloud_shadow(x);
				vec3 lit = c * (sky_amb * 1.15 + sun_col * vis * max(dot(hn, sun_dir), 0.0) / PI);
				float haze = 1.0 - exp(-th / 26000.0);
				refl = vec4(mix(lit, sky_amb * 0.8, haze), kryje);
			}
			if (lod_on > 0.0 && distance(p, lod_a.xy) < 900.0) {
				vec4 lo = lod_odraz(p, r);
				if (lo.x > 0.0 && (th < 0.0 || lo.x < th)) refl = vec4(vec3(0.24, 0.26, 0.27) * (sky_amb * 0.8 + sun_col * max(dot(lo.yzw, sun_dir), 0.0) * sun_vis(vec3(p.x, wl, p.y)) / PI), 1.0);
			}
		}
		if (vl_bourka > 0.0) refl.rgb = mix(refl.rgb, vec3(0.92, 1.0, 1.06) * dot(refl.rgb, vec3(0.3, 0.6, 0.1)), 0.6 * vl_bourka); // rozbitá hladina barvy břehu nezrcadlí
		RADIANCE = refl;
		// pěna u břehu a na hřebenech
		float foam = texture(t_foam, p / 13.0 + pv).r;
		float shore = (1.0 - smoothstep(0.0, 2.6 + foam * 3.0, sd)) * 0.7;
		float caps = smoothstep(1.35, 1.9, wind * gust) * smoothstep(0.55, 0.8, foam) * 0.5 * f1;
		// řídké chomáče pěny unášené větrem v pruzích
		float fl = texture(t_foam, vec2(p.x + p.y * 0.35, p.y * 0.42) / 23.0 + pv * 0.6).r * smoothstep(0.42, 0.75, vnoise(p / vec2(46.0, 17.0)));
		caps += smoothstep(0.50, 0.85, fl) * mix(0.07, 0.26, smoothstep(0.9, 1.6, wind)) * (1.0 - smoothstep(180.0, 900.0, vd));
		float fm = clamp(shore * smoothstep(0.35, 0.7, foam) + caps + st.z, 0.0, 1.0) * (1.0 - winter * 0.5);
		fm = max(fm, vl_pena(p, vh, vm, bod));
		ALBEDO = mix(col, vec3(0.75), fm);
		ROUGHNESS = mix(rough + min(vg.w * 0.5, 0.25), 0.7, fm);
		// světlo oblohy rozptýlené v hloubce: voda ve stínu hor není černá
		EMISSION += hlub * sky_amb * 0.55 * (1.0 - fm);
		if (mesic > 0.0) {
			// i za noci je na hladině znát světlejší obloha a kresba vln
			float gz = 1.0 - clamp(dot(-view_w, wn), 0.0, 1.0);
			vec2 vs = wv + vg.xy;
			EMISSION += 0.22 * mesic * sky_amb * vec3(0.8, 0.95, 1.15) * (0.10 + 2.2 * max(vs.y * 0.7 + vs.x * 0.5, 0.0) + 0.55 * gz * gz) * (1.0 - tma);
		}
		if (lamp_n > 0) EMISSION += lampy_odraz(wp, view_w, wv + vg.xy, sqrt(0.0030 + 0.0035 * (1.0 - f1) + pow(min(vg.w * 0.4, 0.2), 2.0))) * (1.0 - fm) * (1.0 - tma);
		SPECULAR = 0.35;
		METALLIC = 0.0;
		NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
		AO = mix(1.0, ao, 0.4);
		if (tma > 0.0) { ALBEDO *= 1.0 - tma; RADIANCE = mix(RADIANCE, vec4(vec3(0.03), 1.0), tma); }

	} else {
		// ---- Souš ----
		vec4 rn = vec4(0.0); vec2 rg = vec2(0.0), dpx = dFdx(p), dpy = dFdy(p); float rq = 9.0;
		if (rany_on) {
			rn = rany_zem(p, rq, rg);
			mk.r *= smoothstep(1.0, 2.8, rq); // les kolem zásahu chybí i v dálce, kde nejsou jednotlivé stromy
			mk.a *= 1.0 - rn.x;
		}
		vec3 nc = normalize(vec3(n.x, n.y * vscale, n.z));
		// drobné vlastní stíny skály mění jen přímé slunce, ve stínu hor a na odvrácených svazích se nepočítají
		bool lit = lit_k > 0.002 && dot(n, sun_dir) > -0.35;
		float fade = (1.0 - smoothstep(300.0, 1500.0, vd)) * VIDET(1800.0, 3000.0);
		float mid = (1.0 - smoothstep(2500.0, 7000.0, vd)) * VIDET(9000.0, 14000.0);
		float lum = dot(alb, vec3(0.3, 0.6, 0.1));
		float green = ((alb.g - alb.r) + (alb.g - alb.b) * 0.25) / max(lum, 0.01);
		float veg = smoothstep(0.08, 0.30, green) * smoothstep(0.62, 0.78, nc.y);
		float steep = 1.0 - smoothstep(0.62, 0.80, nc.y);
		vec3 ng = cross(dFdx(wp), dFdy(wp)); // skutečný sklon plochy
		float ngy = abs(ng.y) / max(length(ng), 1e-6);
#ifdef STENA
		float roz = 0.0;
#else
		float roz = smoothstep(0.34, 0.16, ngy) * smoothstep(150.0, 400.0, vdist);
#endif
		if (roz > 0.01) {
			// na svislé ploše se snímek protáhne do pruhů, barvu tam dá jeho okolí a kresbu hornina
			alb = mix(alb, textureLod(t_albedo, p / NEAR_SIZE + 0.5, 4.0).rgb, roz * w);
			lum = dot(alb, vec3(0.3, 0.6, 0.1)); veg *= 1.0 - roz; steep = max(steep, roz);
		}
		float forest = mk.r * smoothstep(0.68, 0.79, n.y); // stejná mez jako u stromů
		float snow = snow_cover(wp, nc, mk.g);
		float winterg = winter;
		float wr = max(steep, (1.0 - veg) * smoothstep(0.93, 0.72, nc.y));
		// satelitní snímek je na stěnách roztažený a zelený: barvu tam určuje hornina
		alb = mix(alb, mix(vec3(lum), alb, 0.62), smoothstep(0.22, 0.60, green));
		if (rock_own > 0.5) wr = max(steep, (1.0 - veg) * smoothstep(0.82, 0.66, nc.y));
		float ws = (1.0 - veg) * (1.0 - wr);
		float wg = veg * (1.0 - forest) * (1.0 - steep);
		float wf = forest * (1.0 - steep * 0.7);
		float sum = wr + ws + wg + wf + 1e-4;
		wr /= sum; ws /= sum; wg /= sum; wf /= sum;
		float dno = smoothstep(0.955, 0.99, nc.y) * (1.0 - smoothstep(udoli_y - 350.0, udoli_y, wp.y)) * (sd == 0.0 ? 1.0 : smoothstep(8.0, 26.0, -sd)) * (wr + ws);
		if (dno > 0.01) {
			// štěrkové plochy a zástavba ze snímku se na dně údolí mění v louku s prošlapanou hlínou
			float hl = smoothstep(0.52, 0.72, vnoise(p / 34.0) * 0.6 + vnoise(p / 9.0) * 0.4);
			alb = mix(alb, clamp(lum, 0.035, 0.12) * mix(vec3(0.98, 1.12, 0.46), vec3(1.25, 1.0, 0.62), hl * 0.8), dno * 0.92);
			float mv = (wr + ws) * min(dno * 1.4, 1.0);
			float q0 = 1.0 - mv / max(wr + ws, 1e-4);
			wr *= q0; ws *= q0; wg += mv * (1.0 - hl * 0.7); wf += mv * hl * 0.7;
		}
		alb = mix(alb, rock_col(alb), clamp((wr + ws) * 1.15, 0.0, 1.0)); // skála a suť bez zelené
		vec3 c = vec3(1.0); vec3 nr = vec3(0.0, 0.0, 0.9); vec3 skn = vec3(0.0);
		// pod souvislým sněhem není z povrchu nic vidět
		bool buried = snow > 0.999 && forest <= 0.0 && mk.a <= 0.05 && (winter > 0.99 || mk.g <= 0.0);
		if (mid > 0.01 && !buried) {
			vec3 cc[4]; vec3 cn[4]; vec3 cw[4]; float hh[4]; float ww[4] = {wr, ws, wg, wf};
			float mx = 0.0;
			for (int i = 0; i < 4; i++) {
				if (ww[i] > 0.04) { layer(i == 1 && rock_own > 0.5 ? 7 : i, wp, n, fade, cc[i], cn[i], hh[i], cw[i]); hh[i] = hh[i] * 0.5 + ww[i]; mx = max(mx, hh[i]); }
				else { hh[i] = -1.0; }
			}
			float t = 0.0; c = vec3(0.0); nr = vec3(0.0);
			for (int i = 0; i < 4; i++) {
				if (hh[i] < 0.0) continue;
				float b = max(hh[i] - mx + 0.22, 0.0);
				c += b * cc[i]; nr += b * cn[i]; skn += b * cw[i]; t += b;
			}
			c /= t; nr /= t; skn /= t;
			c = mix(vec3(1.0), clamp(c, 0.38, 2.2), mix(0.55, 1.0, fade) * mid);
			nr.xy *= mid;
		}
		// hrubší modulace, aby satelit nebyl rozmazaný
		float mn = vnoise(p / 17.0) * 0.5 + vnoise(p / 41.0) * 0.5;
		alb *= mix(1.0, 0.8 + 0.4 * mn, 0.6 * (1.0 - w * 0.0));
		alb *= mix(0.86, 1.10, curv);
		// hrubá struktura skal, suti a strží viditelná i z dálky
		float rk = clamp(wr + ws + wg * 0.22, 0.0, 1.0) * (1.0 - smoothstep(9000.0, 16000.0, vd)) * (1.0 - forest * 0.6);
		vec2 mnr = vec2(0.0);
		float rl = 0.85, ledge = 0.0, relv = 1.0;
		vec3 reld = vec3(0.0);
		if (rk > 0.03) {
			vec3 wq = wp + vec3(vnoise(p / 210.0), vnoise(p / 190.0 + 7.0), vnoise(p / 230.0 + 3.0)) * 30.0;
			vec3 d1, d2 = vec3(0.0);
			vec3 m1 = rock_relief(wq, n, 390.0, 0, lit && quality > 0 ? VIDET(5000.0, 7500.0) : 0.0, d1);
			vec3 m2 = vec3(0.5, 0.5, 1.0);
			float f2 = (1.0 - smoothstep(1400.0, 4200.0, vd)) * VIDET(4000.0, 7000.0);
			if (f2 > 0.01) m2 = mix(m2, rock_relief(wp + 31.0, n, 83.0, 1, lit && quality > 1 ? (1.0 - smoothstep(1100.0, 1500.0, vd)) * VIDET(1500.0, 2400.0) : 0.0, d2), f2);
			rl = 0.42 + 0.68 * m1.x + 0.42 * m2.x;
			// z dálky přebírá kresbu stěny totéž měření ve větším měřítku
			float f0 = quality > 0 ? smoothstep(500.0, 2200.0, vdist) : 0.0;
			vec3 d0 = vec3(0.0);
			if (f0 > 0.01) {
				vec3 m0 = rock_relief(wq * 1.0 + 170.0, n, 1310.0, 2, 0.0, d0);
				rl *= mix(1.0, 0.15 + 1.70 * m0.x, f0 * (1.0 - 0.85 * mereno));
				d0 *= f0;
			}
			float blizko = smoothstep(200.0, 1300.0, vdist); // bod měření má 0,4 m, zblízka by dělal rozmazané černé pruhy
			relv = mix(1.0, mix(1.0, m1.z, mix(0.30, 1.0, blizko)) * mix(1.0, m2.z, mix(0.55, 1.0, blizko)), rk * 0.8 * (0.4 + 0.6 * kresba));
			rl = mix(0.72 + (rl - 0.72) * 0.55, rl, blizko);
			// skutečná stěna má vlastní tvar, vypůjčený reliéf jí dodá jen drobnou kresbu
			relv = mix(relv, 1.0, mereno * 0.75);
			rl = mix(rl, 0.95 + (rl - 0.95) * 0.35, mereno);
			reld = (d1 * 1.15 * (1.0 - 0.85 * mereno) + d2 * 0.70 * f2 * (1.0 - 0.6 * mereno) + d0 * 1.5 * (1.0 - mereno)) * rk * (0.4 + 0.6 * kresba);
			float rgh = rk * smoothstep(0.93, 0.70, nc.y);
			vec3 cl = rgh > 0.02 ? cliff(wp, n, vd) : vec3(0.5, 0.0, 0.0);
			float rgs = rk * smoothstep(0.90, 0.72, nc.y) * (1.0 - smoothstep(900.0, 3200.0, vdist)) * (1.0 - 0.65 * podil);
			if (rgs > 0.02) {
				// lomy a plotny velikosti domu: tatáž stěna ve větším měřítku, podle ní skála i vystupuje
				vec3 an = abs(n);
				float sikmo = smoothstep(0.42, 0.58, an.x / max(an.x + an.z, 1e-3));
				vec2 ohyb = ohyb_lomu(wp);
				vec2 ux = na_stenu(vec2(wp.z, -wp.y) + ohyb, LOM), uz = na_stenu(vec2(wp.x, -wp.y) + ohyb, LOM);
				vec2 nx = vec2(0.0), nz = vec2(0.0);
				vec4 qx = sikmo > 0.01 ? texture(t_sk_a, vec3(ux, 0.0)) : vec4(0.0), qz = sikmo < 0.99 ? texture(t_sk_a, vec3(uz, 0.0)) : vec4(0.0);
				if (sikmo > 0.01) nx = otoc(texture(t_sk_n, vec3(ux, 0.0)).rg * 2.0 - 1.0);
				if (sikmo < 0.99) nz = otoc(texture(t_sk_n, vec3(uz, 0.0)).rg * 2.0 - 1.0);
				float lv = dot(mix(qz.rgb, qx.rgb, sikmo), vec3(0.3, 0.6, 0.1)) / dot(sk_mean[0], vec3(0.3, 0.6, 0.1));
				alb *= mix(1.0, clamp(lv, 0.55, 1.5), rgs * 0.55 * kresba);
				reld += (vec3(0.0, nx.y, nx.x) * sikmo + vec3(nz.x, nz.y, 0.0) * (1.0 - sikmo)) * rgs * 1.25;
				rl = max(rl + (lv - 1.0) * 0.20 * rgs, 0.46);
			}
			// Podle fotografií je světlo na stěně klidnější, než jak ho dává samotné měření
			alb *= mix(1.0, mix(1.0, clamp(rl, 0.36, 1.8) * 1.12, 0.35 + 0.65 * kresba), rk);
			if (rez > 0.0) {
				// v Zionu jsou to červené plochy protažené do výšky, v Alpách drobnější rezavé skvrny
				float sk = vnoise(p / 71.0 + wp.y / mix(43.0, 190.0, svisle)) * 0.65 + vnoise(p.yx / 19.0 - wp.y / mix(13.0, 70.0, svisle)) * 0.35;
				alb *= mix(vec3(1.0), rock_own > 0.5 ? vec3(1.10, 0.76, 0.60) : vec3(1.24, 0.95, 0.76), rez * rk * smoothstep(0.50, 0.74, sk));
			}
			alb *= mix(vec3(1.0), mix(vec3(1.07, 1.0, 0.90), vec3(0.95, 1.0, 1.05), vnoise(p / 240.0 + wp.y / 170.0)), rk * 0.8);
			cl = mix(cl, vec3(0.5, cl.y * 0.25, 0.0), mereno);
			alb *= mix(1.0, mix(0.76, 1.24, cl.x), rgh * strata);
			alb *= mix(vec3(1.0), mix(vec3(0.60, 0.59, 0.59), vec3(0.50, 0.42, 0.40), rock_own), cl.y * rgh * steep * stain);
			ledge = cl.z * rgh * strata;
			rl += (cl.x - 0.5) * 0.9 * rgh * strata;
			ledge += max(reld.y, 0.0) * 0.7;
			if (ziva > 0.0) {
				// Stěna není jednobarevná: pod převisy a na vlhkých místech tmavá patina, na čerstvých odlomech světlá
				// a teplejší skála, mezi nimi okrové a chladně šedé plochy. Hranice se drží reliéfu, ne šumu.
				float hs = wp.y / mix(58.0, 210.0, svisle);
				float v1 = vnoise(p / 128.0 + hs) * 0.62 + vnoise(p.yx / 37.0 - hs * 2.1) * 0.38 + (rl - 0.85) * 0.22;
				float v2 = vnoise(p / 83.0 - hs * 1.3 + 17.0) * 0.6 + vnoise(p.yx / 24.0 + hs * 1.7 + 5.0) * 0.4;
				float pat = 1.0 - smoothstep(0.30, 0.47, v1), cer = smoothstep(0.55, 0.72, v1);
				vec3 vb = mix(vec3(1.0), vec3(0.62, 0.64, 0.67), pat * 0.80) * mix(vec3(1.0), vec3(1.26, 1.22, 1.13), cer);
				vb *= mix(vec3(1.0), mix(vec3(1.05, 0.995, 0.93), vec3(1.09, 0.99, 0.87), rock_own), smoothstep(0.55, 0.74, v2) * (1.0 - pat));
				vb *= mix(vec3(1.0), vec3(0.95, 1.0, 1.04), smoothstep(0.46, 0.30, v2));
				alb *= mix(vec3(1.0), vb, rk * ziva * mix(0.55, 1.0, rgh) * (1.0 - 0.45 * mereno));
				// ostrá kresba ve střední dálce a na mírnějších plochách, kde by zůstal jen rozmazaný snímek
				float ks = rk * ziva * (1.0 - smoothstep(5000.0, 9000.0, vdist)) * smoothstep(60.0, 260.0, vdist) * (1.0 - 0.6 * mereno);
				if (quality > 0 && ks > 0.02) {
					vec3 an = abs(n);
					// u hrany prostorové stěny normála z mapy nesedí se skutečným sklonem, textura shora by se tam protáhla
					float shora = min(smoothstep(0.62, 0.80, n.y), smoothstep(0.40, 0.62, ngy)), bok = smoothstep(0.42, 0.58, an.x / max(an.x + an.z, 1e-3));
					vec2 uh = p / 88.0, us = mix(vec2(wp.x, -wp.y), vec2(wp.z, -wp.y), step(0.5, bok)) / 137.0;
					vec2 gx = dpx / 88.0, gy = dpy / 88.0;
					vec4 qa = vec4(sk_mean[1], 0.5), qn = vec4(0.5);
					vec3 dk = vec3(0.0);
					if (shora > 0.02) {
						vec4 h1 = textureGrad(t_sk_a, vec3(uh, 1.0), gx, gy);
						vec2 h2 = textureGrad(t_sk_n, vec3(uh, 1.0), gx, gy).rg * 2.0 - 1.0;
						qa = h1; dk += vec3(h2.x, 0.0, h2.y) * shora;
					}
					if (shora < 0.98) {
						vec4 h1 = texture(t_sk_a, vec3(us, 0.0));
						vec2 h2 = texture(t_sk_n, vec3(us, 0.0)).rg * 2.0 - 1.0;
						qa.rgb = mix(h1.rgb * sk_mean[1] / sk_mean[0], qa.rgb, shora);
						dk += (bok > 0.5 ? vec3(0.0, h2.y, h2.x) : vec3(h2.x, h2.y, 0.0)) * (1.0 - shora);
					}
					float lk = dot(qa.rgb, vec3(0.3, 0.6, 0.1)) / dot(sk_mean[1], vec3(0.3, 0.6, 0.1));
					alb *= mix(1.0, clamp(pow(lk, 1.3), 0.42, 1.7), ks * 0.75);
					reld += dk * ks * 0.9;
				}
				// drobná kresba: spáry tmavší, hrany světlejší
				alb *= mix(1.0, pow(clamp(rl * 1.17, 0.45, 1.6), 0.45), rk * ziva);
				reld *= 1.0 + 0.30 * ziva;
			}
		}
#ifdef STENA
		{
			// tmavé stékance, lišejník a žíly tak, jak je změřil laser
			float jk = exp(clamp(v_st.x * 1.5, -1.3, 0.8) * jas_k);
			alb *= mix(vec3(1.0), pow(vec3(jk), vec3(1.0, 1.03, 1.06)), podil * rk);
			alb *= mix(1.0, clamp(1.0 + v_st.y * 0.38, 0.5, 1.3), podil * rk);
		}
#endif
		// sníh drží ve spárách, žlabech a na římsách, z hran je sfoukaný
		snow = clamp(snow + 4.0 * snow * (1.0 - snow) * ((0.80 - rl) * 0.75 * rk + (0.5 - curv) * 0.7 - ledge * 0.5), 0.0, 1.0);
		// horská louka: trsy, kameny a prošlapaná místa
		float gk = wg * smoothstep(0.985, 0.90, nc.y) * (1.0 - smoothstep(5000.0, 9000.0, vd)) * VIDET(12000.0, 18000.0);
		if (gk > 0.05) {
			vec4 g1 = texture(t_det_a, vec3(p / 43.0, 7.0)), g2 = texture(t_det_a, vec3(p.yx / 171.0, 7.0));
			vec3 gm = det_mean[7];
			alb *= mix(vec3(1.0), clamp(pow(g1.rgb / gm, vec3(0.8)) * pow(g2.rgb / gm, vec3(0.75)), 0.3, 1.9), gk * 0.85);
			mnr += (texture(t_det_n, vec3(p / 43.0, 7.0)).rg * 2.0 - 1.0) * gk * 0.5;
		}
		// louka v údolí: trsy, pruhy po seči a omezení přepalů satelitního snímku
		if (wg > 0.05 && !buried) {
			float gf = wg * (1.0 - smoothstep(2500.0, 5500.0, vd)) * VIDET(6500.0, 10000.0);
			if (gf > 0.01) {
				vec3 gm = det_mean[2];
				float g1 = dot(texture(t_det_a, vec3(p / 19.0, 2.0)).rgb, vec3(0.3, 0.6, 0.1)) / dot(gm, vec3(0.3, 0.6, 0.1));
				float g2 = dot(texture(t_det_a, vec3(p.yx / 83.0, 2.0)).rgb, vec3(0.3, 0.6, 0.1)) / dot(gm, vec3(0.3, 0.6, 0.1));
				alb *= mix(1.0, clamp(pow(g1, 0.7) * pow(g2, 0.8), 0.35, 1.8), gf * 0.8);
			}
			float gl = dot(alb, vec3(0.3, 0.6, 0.1));
			vec3 gc = mix(vec3(gl), alb, 0.96) * mix(1.0, pow(min(0.085 / max(gl, 0.01), 1.0), 0.6), 0.9);
			alb = mix(alb, max(gc, vec3(0.004)) * vec3(1.08, 1.0, 0.88), wg);
			if (podzim > 0.0) alb = mix(alb, dot(alb, vec3(0.3, 0.6, 0.1)) * vec3(1.42, 1.06, 0.50), wg * podzim * (0.22 + 0.38 * vnoise(p / 90.0)) * smoothstep(podzim_y - 700.0, podzim_y + 500.0, wp.y + 260.0));
		}
		vec3 a = alb * c;
		// zem pod lesem je tmavá
		vec3 pod_les = vec3(0.022, 0.026, 0.013) + a * 0.22;
		if (pesky > 0.0 && vdist < 130.0) {
			float me = smoothstep(0.46, 0.64, vnoise(p / 3.3) * 0.6 + vnoise(p / 0.83) * 0.4);
			vec3 hr = mix(mix(vec3(0.084, 0.066, 0.045), vec3(0.062, 0.050, 0.036), vnoise(p / 7.0)), vec3(0.056, 0.066, 0.031), me * 0.75);
			// z podrobné textury jen kresba, její vlastní barvy by zem přebarvily do červena a zelena
			vec3 cc = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.35);
			pod_les = mix(pod_les, hr * mix(vec3(1.0), cc, 0.8), 1.0 - smoothstep(40.0, 130.0, vdist));
		}
		a = mix(a, pod_les, smoothstep(0.08, 0.6, forest) * (1.0 - smoothstep(3500.0, 6500.0, vdist) * 0.5));
		// koruny stromů tam, kde už nejsou jednotlivé stromy
		float fc = forest * smoothstep(900.0, 3200.0, vdist) * (1.0 - smoothstep(9000.0, 15000.0, vdist));
		if (fc > 0.02) {
			vec2 q0 = p + vec2(vnoise(p / 31.0), vnoise(p / 27.0 + 5.0)) * 9.0;
			float k0 = vnoise(q0 / 8.5) * 0.6 + vnoise(q0 / 21.0) * 0.4;
			float k1 = vnoise((q0 + vec2(3.0, 0.0)) / 8.5) * 0.6 + vnoise((q0 + vec2(3.0, 0.0)) / 21.0) * 0.4;
			float k2 = vnoise((q0 + vec2(0.0, 3.0)) / 8.5) * 0.6 + vnoise((q0 + vec2(0.0, 3.0)) / 21.0) * 0.4;
			a *= mix(1.0, 0.35 + 1.3 * smoothstep(0.2, 0.8, k0), fc);
			mnr += vec2(k0 - k1, k0 - k2) * 2.6 * fc;
		}
		if (podzim > 0.0 && forest > 0.02) {
			// les z dálky: skupiny listnáčů a modřínů
			vec4 pc = mix(podzim_dole, podzim_nahore, smoothstep(-110.0, 110.0, wp.y - podzim_y + (vnoise(p / 160.0) - 0.5) * 240.0));
			float pn = vnoise(p / 13.0) * 0.45 + vnoise(p / 58.0 + 11.0) * 0.55;
			float pk = smoothstep(0.62 - pc.a * 0.62, 0.86 - pc.a * 0.62, pn) * forest * podzim;
			a = mix(a, (dot(a, vec3(0.3, 0.6, 0.1)) + 0.004) * pc.rgb, pk);
		}
		// keře: v poušti skoro všude na mírných svazích, v horách ostrůvky kleče na loukách
		float bd = (1.0 - forest) * (1.0 - snow) * (1.0 - smoothstep(1800.0, 3600.0, vd)) * VIDET(4500.0, 7000.0) * step(sd, -3.0);
		bd *= smoothstep(0.70, 0.80, n.y);
		if (bd > 0.02) bd *= rock_own > 0.5 ? smoothstep(0.66, 0.80, nc.y) * (0.25 + 0.6 * vnoise(p / 95.0)) : wg * smoothstep(0.50, 0.72, vnoise(p / 120.0) * 0.7 + vnoise(p / 37.0) * 0.3) * 0.6;
		if (bd > 0.02) {
			vec4 bu = bushes(p, bd, vdist * 0.0013);
			vec3 bc = (rock_own > 0.5 ? vec3(0.074, 0.070, 0.030) : vec3(0.026, 0.040, 0.017)) * (0.65 + 0.8 * vnoise(p * 0.9));
			if (podzim > 0.0 && rock_own < 0.5) bc = mix(bc, vec3(0.115, 0.030, 0.014) * (0.6 + 0.9 * vnoise(p * 0.7)), podzim * 0.75); // borůvčí
			float bf = 1.0 - smoothstep(1300.0, 3400.0, vd);
			a = mix(a, bc, bu.x * bf);
			a *= 1.0 - 0.6 * bu.w * bf * smoothstep(0.0, 0.25, dot(n, sun_dir));
			mnr = mix(mnr, vec2(bu.y, bu.z) * 0.6, bu.x * bf);
		}
		float rough = nr.z;
		// cesty
		float rd = (mk.a - 0.5) * 48.0 - 1.1 * (1.0 - smoothstep(250.0, 900.0, vdist)); // zblízka skutečná šířka, zdálky širší kvůli viditelnosti
		if (mk.a > 0.05) {
			float rm = smoothstep(-0.9, 0.5, rd) * (1.0 - smoothstep(4000.0, 9000.0, vdist) * 0.5);
			vec3 rc = vec3(0.15, 0.147, 0.14) * (0.85 + 0.3 * vnoise(p * 1.7));
			float edge = smoothstep(-3.0, -0.6, rd) * (1.0 - rm);
			a = mix(a, a * 0.8 + vec3(0.03, 0.028, 0.02), edge * 0.6);
			a = mix(a, rc, rm);
			nr.xy *= 1.0 - rm;
			rough = mix(rough, 0.75, rm);
			snow *= 1.0 - rm * 0.85;
		}
		if (rq < 3.2) {
			// čerstvá hlína nebo drcená skála, kolem spálená vrstva; sníh v okolí roztál
			float kam = clamp((wr + ws) * 1.1, 0.0, 1.0); // na skále drť, na loukách a v lese hlína
			vec3 zt = vec3(0.0); float zh = 0.5, zao = 1.0; vec2 zn = vec2(0.0);
			if (vd < 9000.0) {
				// hroudy a kameny ve dvou měřítkách, aby byl povrch členitý zblízka i z výšky
				vec2 q1 = p / 6.0, q2 = (mat2(vec2(0.79, 0.61), vec2(-0.61, 0.79)) * p) / 23.0;
				vec4 t1 = textureGrad(t_det_a, vec3(q1, 8.0), dpx / 6.0, dpy / 6.0), t2 = textureGrad(t_det_a, vec3(q2, 8.0), dpx / 23.0, dpy / 23.0);
				vec4 n1 = textureGrad(t_det_n, vec3(q1, 8.0), dpx / 6.0, dpy / 6.0), n2 = textureGrad(t_det_n, vec3(q2, 8.0), dpx / 23.0, dpy / 23.0);
				zt = (t1.rgb / det_mean[8]) * pow(t2.rgb / det_mean[8], vec3(0.75));
				zt = mix(vec3(dot(zt, vec3(0.3, 0.6, 0.1))), zt, 0.28); // barvu určuje vrstva hlíny, textura jen kresbu
				zh = t1.a * 0.45 + t2.a * 0.55; zao = n1.a * n2.a;
				zn = (n1.rg * 2.0 - 1.0) * 0.8 + ((n2.rg * 2.0 - 1.0) * mat2(vec2(0.79, 0.61), vec2(-0.61, 0.79)));
			} else zt = vec3(0.6 + 0.8 * vnoise(p * 1.4));
			// stěna kráteru: tmavá humusová vrstva pod okrajem, pod ní světlejší jíl, na dně jemná vlhká hlína
			float vr = rq + (zh - 0.5) * 0.10 + (vnoise(p * 0.9) - 0.5) * 0.12;
			vec3 zem = mix(vec3(0.056, 0.049, 0.041), vec3(0.135, 0.112, 0.084), smoothstep(0.34, 0.55, vr) * (1.0 - smoothstep(0.76, 0.86, vr)));
			zem = mix(zem, vec3(0.040, 0.033, 0.026), smoothstep(0.80, 0.90, vr) * (1.0 - smoothstep(0.98, 1.10, vr)));
			zem = mix(zem, vec3(0.085, 0.069, 0.052), smoothstep(1.0, 1.15, vr));
			vec3 hl = mix(zem, rock_col(alb) * mix(0.62, 0.95, zh), kam) * zt * (1.0 - 0.35 * wet);
			// vyhozená hlína řídne do jednotlivých hrud a kamenů, ne do hladkého přechodu
			float kh = max(rn.x, smoothstep(0.42, 0.60, rn.z * 0.95 + (zh - 0.5) * 0.85));
			// spálená vrstva: černé hroudy, v dolících šedý popel, vně ožehnutá tráva
			float sp = clamp(rn.y * 1.15 + (zh - 0.5) * 0.55 * smoothstep(0.02, 0.3, rn.y), 0.0, 1.0);
			vec3 saze = mix(vec3(0.0125, 0.0115, 0.0105), vec3(0.075, 0.072, 0.069), smoothstep(0.55, 0.80, vnoise(p * 0.55) * 0.6 + (1.0 - zh) * 0.55)) * mix(vec3(1.0), zt, 0.7);
			a = mix(a, a * vec3(0.92, 0.76, 0.55), smoothstep(0.02, 0.25, rn.y) * (1.0 - snow));
			a = mix(a, saze, sp * mix(1.0, 0.30 + 0.30 * rn.w, kh));
			a = mix(a, hl * (1.0 - 0.45 * rn.y * vnoise(p * 0.7 + 9.0)), kh * mix(0.92, 0.80, rn.y));
			// jednotlivé hroudy a kameny s vlastním stínem, nejhustší za okrajem
			float hk = (1.0 - smoothstep(110.0, 420.0, vd)) * step(vd, 420.0);
			if (hk > 0.0 && max(rn.x, rn.z) > 0.02) {
				float hus = (0.25 + 0.55 * smoothstep(0.75, 1.05, rq)) * (1.0 - smoothstep(1.5, 3.0, rq));
				vec2 sm = sun_dir.xz / max(sun_dir.y, 0.35);
				for (int i = 0; i < 2; i++) {
					float ce = i == 0 ? 2.1 : 0.9;
					float st;
					vec4 hr = rany_hroudy(p / ce + float(i) * 17.3, hus, sm * 0.7, st);
					float ho = smoothstep(0.0, 0.18, hr.z) * hk;
					a *= 1.0 - 0.55 * smoothstep(0.0, 0.4, st) * (1.0 - ho) * hk;
					vec3 hc = mix(hl * mix(0.75, 1.25, hr.w), rock_col(alb) * mix(0.45, 0.8, hr.w) * zt, step(0.62, hr.w) * 0.8 + kam * 0.2);
					a = mix(a, hc * (0.62 + 0.45 * hr.z), ho * 0.92);
					mnr += hr.xy * 0.9 * ho;
					kh = max(kh, ho);
				}
			}
			a *= (1.0 - 0.30 * rn.w) * mix(1.0, zao, 0.5 * max(kh, sp));
			// žlábky po sesuté hlíně dolů po stěně
			float zl = smoothstep(0.35, 0.6, rq) * (1.0 - smoothstep(0.92, 1.08, rq));
			vec2 rs = length(rg) > 1e-4 ? normalize(rg) : vec2(1.0, 0.0);
			float ua = atan(rs.y, rs.x) * 11.0;
			float zv = vnoise(vec2(ua, rq * 1.6)) - vnoise(vec2(ua + 0.35, rq * 1.6));
			a *= 1.0 + 0.5 * zv * zl;
			mnr += (zn * 1.15 + vec2(-rs.y, rs.x) * zv * 1.6 * zl) * max(kh, sp * 0.8);
			nr.xy *= 1.0 - max(kh, sp);
			snow *= 1.0 - smoothstep(0.30, 0.62, max(max(rn.x, rn.y), rn.z) + (zh - 0.5) * 0.35);
			rough = mix(rough, 0.95, max(kh, sp));
		}
		// sníh
		float snowk = 0.0;
		if (snow > 0.01) {
			vec3 sc, sn, sw; float sh;
			layer(mk.g > 0.5 && winter < 0.5 && vnoise(p / 60.0) > 0.62 ? L_ICE : L_SNOW, wp, n, fade, sc, sn, sh, sw);
			float sm = smoothstep(0.35, 0.65, snow + (sh - 0.5) * 0.25);
			vec3 snowc = vec3(0.735, 0.80, 0.90) * mix(vec3(1.0), sc, 0.35);
			// zimní les zůstává prosvítat tmavý
			sm *= 1.0 - forest * 0.35 * winter;
			// glaciální satelitní barva
			snowc = mix(snowc, clamp(alb * 1.15, 0.0, 0.9), (1.0 - winter) * mk.g * 0.55);
			a = mix(a, snowc, sm);
			nr = mix(nr, vec3(sn.xy * 0.8, 0.55), sm);
			rough = nr.z;
			snowk = sm;
			if (rq < 3.2) a *= 1.0 - 0.75 * smoothstep(0.0, 0.45, rn.y + rn.z * 0.6); // saze a hlína na sněhu
		}
		// mokro u vody a v dešti
		float shorew = (1.0 - smoothstep(0.0, 5.0, -sd)) * (wl > -900.0 ? 1.0 : 0.0) * smoothstep(3.0, 0.0, wp.y - wl);
		float wt = max(shorew, wet * (0.6 + 0.4 * nc.y));
		a *= mix(1.0, 0.55, wt * (1.0 - snow));
		rough = mix(rough, 0.35, wt * 0.7);
		ALBEDO = dbg < 0.5 ? clamp(a, 0.0, 0.95) : vec3(0.0); if (dbg > 0.5) { EMISSION = (dbg < 1.5 ? a : (dbg < 2.5 ? vec3(rk, snowk, veg) * 0.5 : n * 0.5 + 0.5)); }
		// detailní normála v rovině terénu
		vec3 tx = normalize(vec3(n.y, -n.x, 0.0));
		vec3 tz = normalize(vec3(0.0, -n.z, n.y));
		mnr *= 1.0 - 0.75 * snowk;
		vec3 dn = normalize(n + (tx * nr.x + tz * nr.y) * 0.9 + tx * mnr.x + tz * mnr.y + (reld + skn * mid) * (1.0 - 0.7 * snowk) + vec3(0.0, ledge * 0.8, 0.0) * (1.0 - snowk));
		dn = normalize(dn - vec3(rg.x, 0.0, rg.y) * n.y);
		// Na kameni ulpí film, na rovinách se voda slévá. Les a sníh zůstanou matné.
		float film = wet * (1.0 - snowk) * (1.0 - clamp(max(wf, wg), 0.0, 1.0));
		rough = clamp(rough, 0.3, 1.0);
		if (film > 0.0) {
			float pool = smoothstep(0.965, 0.999, n.y) * smoothstep(0.50, 0.74, vnoise(p * 0.31));
			rough = mix(rough, mix(0.31, 0.115, pool), film);
			vec2 ripple = rain_rings(p, wtime, vdist);
			dn = normalize(mix(dn, vec3(ripple.x, 1.0, ripple.y), pool * film * 0.89));
		}
		NORMAL = normalize((VIEW_MATRIX * vec4(dn, 0.0)).xyz);
		ROUGHNESS = rough;
		SPECULAR = mix(0.25, 0.07, max(wg, wf) * (1.0 - snowk)) + 0.15 * film;
		vec4 ml = mountain_light(wp, dn);
		// ve stínu kreslí povrch jen světlo oblohy: plošky odkloněné vzhůru zesvětlí, převisy ztmavnou
		float tilt = mix(1.0, clamp(1.0 + 1.25 * dot(dn - n, vec3(0.25 * sun_dir.x, 0.95, 0.25 * sun_dir.z)), 0.45, 1.55), rk);
		if (dbg < 0.5) EMISSION += ALBEDO * ml.rgb * mix(1.0, curv + 0.5, 0.25) * tilt * mix(1.0, 0.6, forest);
		AO = mix(0.36, 1.0, ao) * mix(0.80, 1.12, curv) * tilt * mix(1.0, 0.88, forest * mid) * mix(1.0, clamp(rl * rl * 1.25, 0.38, 1.15), rk * (1.0 - 0.5 * snowk));
		sun_k = mix(relv, 1.0, 0.75 * snowk);
#ifdef STENA
		sun_k *= mix(1.0, smoothstep(-0.95, -0.15, v_st.y) * 0.65 + 0.35, podil);
#endif
		AO *= 1.0 - 0.45 * rn.w;
	}
	AO_LIGHT_AFFECT = 0.0;
	v_sun = lit_k * sun_k;
}

void light() {
	float att = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) att *= v_sun;
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += ndl * att * LIGHT_COLOR / PI;
	vec3 hv = normalize(LIGHT + VIEW);
	float ndh = clamp(dot(NORMAL, hv), 0.0, 1.0);
	float ndv = max(dot(NORMAL, VIEW), 0.02);
	float a = ROUGHNESS * ROUGHNESS;
	float a2 = a * a;
	float dd = ndh * ndh * (a2 - 1.0) + 1.0;
	float D = a2 / (PI * dd * dd);
	float V = 0.5 / max(mix(2.0 * ndl * ndv, ndl + ndv, a), 0.05);
	float F = 0.025 + 0.975 * (1.0 - ROUGHNESS) * pow(1.0 - clamp(dot(LIGHT, hv), 0.0, 1.0), 5.0);
	F *= ROUGHNESS < 0.3 ? 1.0 : SPECULAR_AMOUNT;
	SPECULAR_LIGHT += min(D * V * F, 60.0) * ndl * att * LIGHT_COLOR;
}
