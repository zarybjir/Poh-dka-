shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
// Zem a voda ve městě: letecký snímek nebo mapa, blízko doplněné o povrch dlažby, trávy a písku. Voda zrcadlí město i s okny.
#include "city_common.gdshaderinc"
#include "lit_light.gdshaderinc"
uniform sampler2D t_zem : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_far_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_normal : filter_linear_mipmap, repeat_disable;
uniform sampler2D t_far_normal : filter_linear_mipmap, repeat_disable;
uniform sampler2D t_water : filter_linear, repeat_disable;
uniform sampler2D t_far_water : filter_nearest, repeat_disable;
uniform sampler2D t_top : filter_linear, repeat_disable;
uniform sampler2D t_hmax : filter_nearest_mipmap, repeat_disable;
uniform sampler2DArray t_det_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray t_det_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_wn_a : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_wn_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_foam : filter_linear_mipmap, repeat_enable;
uniform vec3 det_mean[9];
uniform vec3 cam_pos;
uniform vec3 cam_pos2;
uniform float lod_k = 2.6;
uniform float wind = 1.0;
uniform float wet = 0.0;
uniform float ny = 1.0;
uniform int quality = 2;
uniform float vecer = 0.0;
uniform vec3 sun_col = vec3(1.0);
uniform vec3 water_deep : source_color = vec3(0.012, 0.045, 0.05);
#include "rain.gdshaderinc"
#include "hladina.gdshaderinc"
#include "vlny.gdshaderinc"
#include "lampy.gdshaderinc"
#include "brazdy.gdshaderinc"
varying vec3 wp;

float water_h(vec2 p) { return h_range.x + textureLod(t_water, p / NEAR_SIZE + 0.5, 0.0).r * h_range.y; }
float far_wl(vec2 p) { float v = textureLod(t_far_water, p / FAR_SIZE + 0.5, 0.0).r; return v < 0.00002 ? -9999.0 : h_range.x + v * h_range.y; }
float surf_h(vec2 p) {
	float h = height_smooth(p);
	vec2 a = abs(p);
	if (max(a.x, a.y) < 12000.0) { if (textureLod(t_masks, p / NEAR_SIZE + 0.5, 0.0).b > 0.5) h = max(h, water_h(p)); }
	else h = max(h, far_wl(p));
	return h;
}
void vertex() {
	float cell = MODEL_MATRIX[0].x;
	vec2 g = VERTEX.xz, base = MODEL_MATRIX[3].xz, p = base + g * cell;
	float size = cell * 64.0, h0 = height_lin(p), d = min(distance(cam_pos, vec3(p.x, h0, p.y)), distance(cam_pos2, vec3(p.x, h0, p.y))), r = size * lod_k;
	float k = clamp((d - r * 0.66) / (r * 0.28), 0.0, 1.0);
	vec2 odd = fract(g * 0.5) * 2.0;
	p = base + (g - odd * k) * cell;
	float h = surf_h(p);
	h += vl_zdvih(p, min(distance(cam_pos, vec3(p.x, h, p.y)), distance(cam_pos2, vec3(p.x, h, p.y))), lod_k);
	wp = vec3(p.x, h, p.y);
	VERTEX = vec3(g.x - odd.x * k, h, g.y - odd.y * k);
	NORMAL = vec3(0.0, 1.0, 0.0);
}

// Barva domu nebo břehu, který se zrcadlí ve vodě, v noci i s rozsvícenými okny
vec3 seen(vec3 x, float t) {
	float top = textureLod(t_top, x.xz / NEAR_SIZE + 0.5, 0.0).r * 1000.0 - 20.0, gr = height_lin(x.xz), H = top - gr;
	if (H < 3.0) return textureLod(t_zem, x.xz / NEAR_SIZE + 0.5, 3.0).rgb * (sky_amb + sun_col * 0.12) + street_light(x.xz) * 0.10 * noc;
	vec2 b = floor(x.xz / 48.0);
	float q = hash12(b), q2 = hash12(b + 71.0);
	vec3 c = mix(vec3(0.34, 0.31, 0.27), mix(vec3(0.22, 0.25, 0.29), vec3(0.24, 0.15, 0.11), step(0.7, q)), q2);
	vec3 l = c * (sky_amb * 0.8 + sun_col * 0.10);
	if (noc > 0.0) {
		vec2 w = vec2((x.x + x.z) / 3.4, (x.y - gr) / 3.7);
		float f = smoothstep(0.4, 1.6, t * 0.0016), on = mix(step(0.62, hash12(floor(w) + b * 3.7)), 0.38, f);
		// Různě zbarvené pásy světla podle výšky a polohy odráženého domu.
		vec3 windows = mix(vec3(1.0, 0.59, 0.24), vec3(0.53, 0.79, 1.0), smoothstep(0.34, 0.83, q));
		float tower = smoothstep(45.0, 170.0, H);
		float crown = smoothstep(0.80, 1.0, (x.y - gr) / H) * tower;
		l += windows * (0.22 * crown + 0.035 * tower) * noc * svit;
		l += on * windows * 0.56 * noc * svit * mix(step(0.25, fract(w.x)) * step(0.3, fract(w.y)) * 1.9, 1.0, f);
		l += (c + vec3(0.15, 0.09, 0.04)) * street_light(x.xz) * 0.66 * exp(-max(x.y - gr, 0.0) / 12.0) * noc;
	}
	return l;
}

// Odrazy nočního města. Od břehu se po směru pohledu posbírají okna, ulice a lampy a rozloží se podle toho,
// jak často sklon vlnky světlo odrazí do oka. Všechny body jednoho sloupce míří na totéž místo břehu, proto odraz nezrní.
float podil(float s, float sig) { return 0.5 + 0.5 * tanh(1.25 * s / sig); }
vec3 sloupce(vec2 p, float wl, vec3 v, vec2 sl, float sig, out float kryti) {
	kryti = 0.0;
	float th = asin(clamp(-v.y, 0.0, 1.0));
	vec2 d = normalize(v.xz + vec2(1e-5, 0.0)), b = vec2(-d.y, d.x);
	float sp = dot(sl, d);
	d = normalize(d + b * clamp(2.0 * dot(sl, b) * sin(th), -0.12, 0.12));
	b = vec2(-d.y, d.x);
	// břeh
	float t = 3.0; int lv = 2; bool breh = false;
	vec2 rs = step(0.0, d), ri = 1.0 / (abs(d) + 1e-5);
	for (int i = 0; i < 44; i++) {
		vec2 s = p + d * t;
		if (max(abs(s.x), abs(s.y)) > NEAR_SIZE * 0.5) break;
		float cs = 192.0 * float(1 << lv); vec2 cq = (s + FAR_SIZE * 0.5) / cs;
		if (wl + 2.0 > texelFetch(t_hmax, clamp(ivec2(floor(cq)), ivec2(0), ivec2((512 >> lv) - 1)), lv).r + 0.5) { vec2 ex = abs(floor(cq) + rs - cq) * cs * ri; t += min(ex.x, ex.y) + 0.5; lv = min(lv + 1, 5); continue; }
		if (lv > 0) { lv--; continue; }
		float sd = (textureLod(t_masks, s / NEAR_SIZE + 0.5, 0.0).b - 0.5) * 96.0;
		if (sd <= 0.0) { t += max(sd, -6.0); breh = true; break; }
		t += max(sd * 0.92, 4.0);
	}
	if (!breh) return vec3(0.0);
	vec3 o = vec3(0.0);
	float c0 = podil(sp - th * 0.5, sig), cm = c0, em = 0.0, krok = 9.0;
	t += 4.0;
	int kroku = quality > 1 ? 13 : 9;
	for (int i = 0; i < kroku; i++) {
		vec2 x = p + d * t;
		if (max(abs(x.x), abs(x.y)) > NEAR_SIZE * 0.5) break;
		float H = textureLod(t_top, x / NEAR_SIZE + 0.5, 0.0).r * 1000.0 - 20.0 - wl;
		vec3 ul = street_light(x), L = vec3(0.0);
		// šířku odrazu určuje i příčný sklon vlnek; kde přesáhne políčko s lampou nebo dům, platí průměr
		float sir = 1.3 + t * (0.0022 + 1.1 * sig * sin(th)), prum = smoothstep(10.0, 30.0, sir);
		// ulice a nábřeží: světlý pruh u země
		float e = atan(max(min(H, 11.0), 5.0), t);
		if (e > em) { float c = podil((e - th) * 0.5 + sp, sig); L += ul * 0.75 * (c - cm); cm = c; em = e; }
		// okna domu nad ním
		if (H > 12.0) {
			e = atan(H, t);
			if (e > em) {
				vec2 bl = floor(x / 42.0);
				float q = hash12(bl), q2 = hash12(bl + 71.0);
				vec3 barva = mix(vec3(1.0, 0.60, 0.27), vec3(0.55, 0.80, 1.0), mix(smoothstep(0.50, 0.80, q), 0.12, prum));
				float c = podil((e - th) * 0.5 + sp, sig);
				L += barva * svit * mix(0.05 + 0.55 * q2 * q2 * q2, 0.19, prum) * mix(0.6, 1.5, smoothstep(40.0, 170.0, H)) * (c - cm);
				cm = c; em = e;
			}
		}
		// jednotlivé lampy na břehu: úzké sloupce
		if (i < 5) {
			vec2 bu = floor(x / 26.0), h = hash22(bu + 13.0);
			float r = hash12(bu + 5.0);
			float bok = dot((bu + 0.2 + 0.6 * h) * 26.0 - p, b) / sir, s = ((8.0 / t - th) * 0.5 + sp) / sig;
			vec3 lamp = r > 0.965 ? vec3(0.35, 1.0, 0.62) : (r > 0.72 ? vec3(0.75, 0.88, 1.0) : vec3(1.0, 0.62, 0.28));
			L += mix(lamp * step(0.42, r) * exp(-bok * bok) * 26.0 / sir, vec3(1.0, 0.64, 0.32), prum) * svit * exp(-0.5 * s * s) / (sig * t) * smoothstep(0.02, 0.4, ul.g);
		}
		o += L * exp(-t / 14000.0);
		t += krok; krok *= quality > 1 ? 1.45 : 1.75;
	}
	kryti = clamp((cm - c0) / max(1.0 - c0, 0.02), 0.0, 1.0);
	o *= 3.6 * (0.02 + 0.98 * pow(1.0 - sin(th * 0.5 + 0.02), 5.0));
	return o / (1.0 + 1.6 * max(o.r, max(o.g, o.b))); // blízký břeh nesmí přezářit město nad ním
}

void fragment() {
	vec2 p = wp.xz;
	float w = near_w(p);
	vec2 uvn = p / NEAR_SIZE + 0.5, uvf = p / FAR_SIZE + 0.5;
	vec3 alb = vec3(0.0); vec4 mk = vec4(0.0); vec2 nn = vec2(0.0);
	if (w > 0.0) { alb += w * texture(t_zem, uvn).rgb; nn += w * (texture(t_normal, uvn).rg * 2.0 - 1.0); mk = texture(t_masks, uvn) * vec4(w, w, 1.0, w); }
	if (w < 1.0) { alb += (1.0 - w) * texture(t_far_albedo, uvf).rgb; nn += (1.0 - w) * (texture(t_far_normal, uvf).rg * 2.0 - 1.0); }
	vec3 n = normalize(vec3(nn.x, sqrt(max(0.02, 1.0 - dot(nn, nn))), nn.y));
	float wl = 0.0, sd = -48.0; bool water = false;
	if (w > 0.5) { if (mk.b > 0.02) { wl = water_h(p); sd = (textureLod(t_masks, uvn, 0.0).b - 0.5) * 96.0; water = sd > 0.0; } }
	else { float f = far_wl(p); if (f > -9000.0 && wp.y <= f + 2.0) { wl = f; water = true; sd = 48.0; } }
	vec3 view_w = normalize(wp - CAMERA_POSITION_WORLD);
	float dist = distance(wp, CAMERA_POSITION_WORLD), vd = dist / view_k;
	vec3 Eg = street_light(p) * noc * w;
	v_sun = city_sun(wp + vec3(0.0, 1.0, 0.0), p, dist);
	if (water) {
		float f1 = 1.0 - smoothstep(150.0, 1800.0, vd);
		vec2 q = p + vec2(wtime * 1.3, wtime * 0.7);
		vec2 nA = texture(t_wn_a, q / 37.0).rg * 2.0 - 1.0, nB = texture(t_wn_b, (p.yx - vec2(wtime * 1.1, -wtime * 0.6)) / 11.0).rg * 2.0 - 1.0;
		vec2 nC = texture(t_wn_a, (p + vec2(-wtime * 2.6, wtime * 1.9)) / 211.0).rg * 2.0 - 1.0, nD = texture(t_wn_b, (p * 0.83 + vec2(wtime * 3.0, wtime)) / 1130.0).rg * 2.0 - 1.0;
		float gust = 0.35 + 1.1 * smoothstep(0.25, 0.8, vnoise(p / 520.0 + wtime * 0.012) * 0.6 + vnoise(p / 170.0 - wtime * 0.02) * 0.4);
		float calm = smoothstep(6.0, 60.0, sd); // v docích a kanálech je klid
		vec2 wv = (nA * 0.45 * f1 + nB * 0.35 * f1 * f1 + nC * 0.45 + nD * 0.3) * 0.15 * wind * gust * mix(0.55, 1.0, calm);
		float nearw = 1.0 - smoothstep(40.0, 420.0, vd);
		wv += ((texture(t_wn_b, (p + vec2(wtime * 0.9, -wtime * 0.5)) / 6.3).rg * 2.0 - 1.0) * 0.6 + nB) * 0.075 * nearw;
		wv += vl_ceren(p, clamp(0.30 + 0.45 * wind * gust, 0.0, 1.3), vd);
		vec3 st = stopa(p, stopa_a, stopa_k.x) + stopa(p, stopa_b, stopa_k.y);
		if (lodi > 0) st += brazdy(p);
		wv += st.xy;
		float tma = 0.0;
		if (vd < 130.0) {
			float bl = 1.0 - smoothstep(12.0, 130.0, vd), bl2 = 1.0 - smoothstep(4.0, 26.0, vd);
			wv += ((texture(t_wn_a, (p.yx + vec2(wtime * 0.42, -wtime * 0.31)) / 2.3).rg * 2.0 - 1.0) * 0.080 * bl + (texture(t_wn_b, (p - vec2(wtime * 0.17, wtime * 0.23)) / 0.71).rg * 2.0 - 1.0) * 0.045 * bl2) * (0.45 + 0.55 * wind);
			if (kruhu > 0) wv += krouzky(p);
			if (clun_on) { vec3 cl = clun(p, tma); wv += cl.xy; st.z = max(st.z, cl.z); }
			if (plov_on > 0.0) { vec3 pl = plovaky(p); wv += pl.xy; tma = max(tma, pl.z); }
		}
		vec2 pv = wv * mix(1.0, 0.12, vl_bourka); // posun pěny; prudký sklon a kruhy od deště by její kresbu roztrhaly
		if (wet > 0.0) wv += wet * rain_rings(p, wtime, dist);
		// skutečné vlny: sklon, zdvih a pěna na hřebenech
		float vm = w > 0.5 ? vl_misto(p, sd) : 0.85, bod = dist * 0.0013 / clamp(-view_w.y, 0.08, 1.0);
		vec4 vg = vl_vyska > 0.0 ? vl_plocha(p, vm, bod) : vec4(0.0);
		float vh = vg.z / max(vl_vyska, 0.05);
		vec3 wn = normalize(vec3(wv.x + vg.x, 1.0, wv.y + vg.y));
		float depth = clamp(sd * 0.22, 0.0, 14.0) * (ny > 0.5 ? 1.0 : 0.55) + 0.2;
		vec3 sea = ny > 0.5 ? vec3(0.018, 0.034, 0.030) : vec3(0.006, 0.048, 0.066);
		vec3 bed = ny > 0.5 ? vec3(0.07, 0.065, 0.045) : vec3(0.20, 0.235, 0.185);
		sea = mix(sea, vec3(0.022, 0.040, 0.040), vl_bourka * 0.7) + vec3(0.004, 0.040, 0.034) * smoothstep(0.05, 0.6, vh) * vl_bourka;
		vec3 col = mix(sea, bed, exp(-depth * vec3(0.55, 0.22, 0.20) * (ny > 0.5 ? 2.2 : 1.0)));
		if (w < 1.0 && ny < 0.5) col = mix(vec3(0.006, 0.040, 0.062), col, w);
		// odraz města: víc paprsků se liší sklonem vlnek, takže se světla protáhnou ke kameře
		vec4 refl = vec4(0.0);
		vec3 lesk = vec3(0.0);
		bool tma_noc = noc > 0.5 && vecer < 0.5;
		if (tma_noc && w > 0.0) {
			float kr;
			float sig = sqrt(0.0022 + 0.0042 * (1.0 - f1) * wind + 0.0010 * wind * gust + 0.010 * vl_bourka + pow(min(vg.w * 0.4, 0.2), 2.0));
			lesk = sloupce(p, wl, view_w, wv * 0.7 + vg.xy * mix(1.0, 0.55, vl_bourka), sig * mix(0.6, 1.0, calm), kr) * w;
			refl = vec4(sky_amb * 0.2, kr);
		} else if (quality > 0 && w > 0.0) {
			// rovnoměrný rozptyl: sousední body i po sobě jdoucí snímky se doplňují, takže odraz nezrní
			vec2 fc = FRAGCOORD.xy + 5.588238 * mod(floor(TIME * 60.0), 64.0);
			float dith = fract(52.9829189 * fract(dot(fc, vec2(0.06711056, 0.00583715)))), dt2 = fract(52.9829189 * fract(dot(fc.yx + 17.3, vec2(0.06711056, 0.00583715))));
			float spread = 0.035 + 0.05 * gust * wind * mix(0.5, 1.0, calm);
			vec3 r = reflect(view_w, normalize(vec3(vg.x * 0.85 + wv.x * 0.8 + (dith - 0.5) * spread * 0.4, 1.0, vg.y * 0.85 + wv.y * 0.8 + (dt2 - 0.5) * spread)));
			r.y = max(r.y, 0.01);
			float t = 4.0 + 10.0 * dith; int steps = quality > 1 ? 46 : 24; float pt = 0.0; int lv = 2;
			vec2 rs = step(0.0, r.xz), ri = 1.0 / (abs(r.xz) + 1e-5);
			vec3 o = vec3(p.x, wl, p.y);
			for (int i = 0; i < steps; i++) {
				vec3 s = o + r * t;
				float cs = 192.0 * float(1 << lv); vec2 cq = (s.xz + FAR_SIZE * 0.5) / cs;
				if (s.y > texelFetch(t_hmax, clamp(ivec2(floor(cq)), ivec2(0), ivec2((512 >> lv) - 1)), lv).r + 1.0) { vec2 ex = abs(floor(cq) + rs - cq) * cs * ri; t += min(ex.x, ex.y) + 1.0; pt = t; lv = min(lv + 1, 5); if (t > 16000.0) break; continue; }
				if (lv > 0) { lv--; continue; }
				float h = textureLod(t_top, s.xz / NEAR_SIZE + 0.5, 0.0).r * 1000.0 - 20.0;
				if (h > s.y) {
					float a = pt, b = t;
					for (int j = 0; j < 3; j++) { float m = (a + b) * 0.5; vec3 x = o + r * m; if (textureLod(t_top, x.xz / NEAR_SIZE + 0.5, 0.0).r * 1000.0 - 20.0 > x.y) b = m; else a = m; }
					refl = vec4(mix(seen(o + r * b, b + dist), sky_amb * 0.8, 1.0 - exp(-b / 24000.0)), 1.0);
					break;
				}
				pt = t; t += max((s.y - h) * 0.7, 5.0 + t * 0.03) * (0.85 + 0.3 * dith);
			}
			if (lod_on > 0.0 && distance(p, lod_a.xy) < 900.0) {
				vec4 lo = lod_odraz(p, r);
				if (lo.x > 0.0) refl = vec4(vec3(0.24, 0.26, 0.27) * (sky_amb * 0.8 + sun_col * max(dot(lo.yzw, sun_dir), 0.0) / PI) * mix(1.0, 0.5, noc), 1.0);
			}
		}
		float foam = texture(t_foam, p / 13.0 + pv).r;
		float shore = (1.0 - smoothstep(0.0, 1.6 + foam * 2.0, sd)) * 0.55;
		float fl = texture(t_foam, vec2(p.x + p.y * 0.35, p.y * 0.42) / 23.0 + pv * 0.6).r * smoothstep(0.42, 0.75, vnoise(p / vec2(46.0, 17.0)));
		float fm = clamp(shore * smoothstep(0.35, 0.7, foam) + smoothstep(0.50, 0.85, fl) * mix(0.05, 0.22, smoothstep(0.9, 1.6, wind)) * (1.0 - smoothstep(180.0, 900.0, vd)) + st.z, 0.0, 1.0);
		fm = max(fm, vl_pena(p, vh, vm, bod));
		ALBEDO = mix(col, vec3(0.7), fm);
		ROUGHNESS = mix(mix(0.05, 0.15, 1.0 - f1) * (0.7 + 0.5 * gust) + min(vg.w * 0.5, 0.25), 0.7, fm);
		SPECULAR = 0.35; METALLIC = 0.0;
		NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
		RADIANCE = refl;
		EMISSION = ALBEDO * Eg * 0.4 / PI;
		// vlnky nastavují oku i strmější plošky, takže světla města září na vodě víc než na hladkém zrcadle
		float gz = 1.0 - clamp(dot(-view_w, wn), 0.0, 1.0);
		float ripple = clamp(0.5 + 6.0 * dot(wv.xy, view_w.xz), 0.0, 1.0);
		EMISSION += lesk * (1.0 - fm);
		if (lamp_n > 0) EMISSION += lampy_odraz(wp, view_w, wv + vg.xy, sqrt(0.0030 + 0.0035 * (1.0 - f1) + pow(min(vg.w * 0.4, 0.2), 2.0))) * (1.0 - fm);
		if (!tma_noc) EMISSION += refl.rgb * refl.a * noc * (0.065 + 0.48 * gz * gz * gz) * mix(0.52, 1.82, ripple) * (1.0 - fm);
		EMISSION += noc * sky_amb * vec3(0.8, 0.95, 1.15) * (0.05 + 2.6 * max(wv.y * 0.7 + wv.x * 0.5, 0.0) + 0.5 * gz * gz) * 0.6;
		AO = 1.0;
		if (tma > 0.0) { ALBEDO *= 1.0 - tma; EMISSION *= 1.0 - tma; RADIANCE = mix(RADIANCE, vec4(vec3(0.03), 1.0), tma); }
	} else {
		float lum = dot(alb, vec3(0.3, 0.6, 0.1));
		float green = smoothstep(0.06, 0.28, ((alb.g - alb.r) + (alb.g - alb.b) * 0.4) / max(lum, 0.01));
		float fade = 1.0 - smoothstep(180.0, 900.0, vd), mid = 1.0 - smoothstep(1500.0, 4000.0, vd);
		float hard = mk.a * (1.0 - green), sand = clamp(mk.g, 0.0, 1.0) * (1.0 - green);
		vec2 dn = vec2(0.0); float rough = 0.9;
		if (fade > 0.0) {
			// povrch zblízka: tráva, dlažba, písek
			int l = green > 0.5 ? 2 : (sand > 0.5 ? 3 : 6);
			float ts = l == 2 ? 3.2 : (l == 3 ? 5.0 : 6.0);
			vec4 t = texture(t_det_a, vec3(p / ts, float(l))), t2 = texture(t_det_a, vec3(p.yx / (ts * 5.3), float(l)));
			float m = dot(det_mean[l], vec3(0.3, 0.6, 0.1));
			float k = pow(dot(t.rgb, vec3(0.3, 0.6, 0.1)) / m, 0.7) * pow(dot(t2.rgb, vec3(0.3, 0.6, 0.1)) / m, 0.5);
			alb *= mix(1.0, clamp(k, 0.4, 1.7), fade * (l == 2 ? 0.75 : 0.45));
			dn = (texture(t_det_n, vec3(p / ts, float(l))).rg * 2.0 - 1.0) * fade * 0.7;
		}
		if (sand > 0.02 && mid > 0.0) {
			// čeřiny a závěje
			float a1 = vnoise(p / vec2(37.0, 9.0) + vnoise(p / 23.0) * 1.6), a2 = vnoise((p + vec2(0.7, 0.4)) / vec2(37.0, 9.0) + vnoise(p / 23.0) * 1.6);
			alb *= mix(1.0, 0.86 + 0.28 * a1, sand * mid); dn += vec2(0.5, 1.0) * (a1 - a2) * 1.6 * sand * mid;
		}
		alb *= mix(1.0, 0.84 + 0.32 * (vnoise(p / 6.0) * 0.5 + vnoise(p / 19.0) * 0.5), mid * 0.7);
		alb = mix(alb, vec3(0.022, 0.030, 0.012) + alb * 0.25, smoothstep(0.15, 0.7, mk.r) * 0.8 * (1.0 - smoothstep(2500.0, 5000.0, dist)));
		float wt = max(wet * 0.8, (1.0 - smoothstep(0.0, 4.0, -sd)) * smoothstep(2.0, 0.0, wp.y - wl));
		alb *= 1.0 - 0.45 * wt; rough = mix(rough, 0.35, wt);
		if (wet > 0.0) {
			float pool = wet * (1.0 - green) * (1.0 - sand) * smoothstep(0.96, 1.0, n.y);
			pool *= smoothstep(0.36, 0.72, vnoise(p / 3.8));
			dn = mix(dn, rain_rings(p, wtime, dist), pool);
			rough = mix(rough, 0.105, pool);
		}
		ALBEDO = alb; ROUGHNESS = rough; METALLIC = 0.0; SPECULAR = 0.3;
		vec3 nw = normalize(n + vec3(dn.x, 0.0, dn.y));
		NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
		EMISSION = alb * Eg / PI * mix(0.75, 1.25, vnoise(p / 15.0));
		// daleká města a obce v noci
		if (w < 1.0 && noc > 0.0) { float s = smoothstep(0.05, 0.12, lum) * smoothstep(0.62, 0.85, hash12(floor(p / 90.0))) * smoothstep(0.35, 0.65, vnoise(p / 2600.0)); EMISSION += vec3(1.0, 0.66, 0.34) * s * 0.10 * noc * svit * (1.0 - w); }
		AO = mix(1.0, canyon(wp, p, wp.y - 1.0), 0.9 * w);
	}
}
