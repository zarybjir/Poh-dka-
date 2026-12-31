#[versions]
march = "#define PASS_MARCH";
temporal = "#define PASS_TEMPORAL";
compose = "#define PASS_COMPOSE";
veil = "#define PASS_VEIL";

#[compute]
#version 450
#VERSION_DEFINES
#define PI 3.14159265
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(set = 0, binding = 0, std140) uniform U {
	mat4 cam;       // pohled -> svět
	mat4 prev_vp;   // svět -> minulý klip (nejitterovaný)
	vec4 proj;      // p00, p11, koeficienty hloubky
	vec4 sun;       // směr, pokrytí
	vec4 sun_e;     // irradiance slunce mimo atmosféru, mie
	vec4 amb;       // ambient oblohy, síla blesku
	vec4 layer;     // základna, tloušťka, hustota, čas
	vec4 off;       // posun počasí xz, h_min, h_rng
	vec4 fog;       // hustota údolní mlhy, základna, výška, příspěvek
	vec4 res;       // malé rozlišení, plné rozlišení
	vec4 misc;      // snímek, kroky, historie platná, zataženo
	vec4 bolt;      // místo blesku v mraku, síla
	vec4 expo;      // přizpůsobení oka, základní expozice
	vec4 kind;      // 0 kupa .. 1 souvislá vrstva, prosvětlení mlhy mezi kamerou a letadlem, kam až sahá vlastní letadlo, je kamera v mraku
	vec4 pl[6];     // dvě letadla: poloha a poloviční rozpětí, osa křídel, osa trupu a poloviční délka
	vec4 town;      // noční svit města do mraků: barva, síla
	vec4 pohyb;     // zapisovat vektory pohybu mraků, historie podle nejbližšího okraje, počítat s posunem snímku, podíl historie mimo meze okolí
	vec4 paprsky;   // síla paprsků pod mraky, počet kroků oparu, vlhkost vzduchu
} u;
// Rekonstrukce obrazu (FSR2) posouvá každý snímek o zlomek bodu. Mraky se počítají bez posunu, proto se při skládání čtou z posunutého místa,
// jinak by jejich okraje po každém snímku poskočily. Posun je v matici, se kterou se kreslí celá scéna; jiná část bufferu se nečte.
#if defined(PASS_MARCH) || defined(PASS_COMPOSE)
layout(set = 0, binding = 12, std140) uniform Sc { mat4 projection; } sc;
vec2 posun() { return u.pohyb.z > 0.5 ? sc.projection[2].xy * 0.5 : vec2(0.0); }
#endif
#include "atmo.gdshaderinc"

vec3 ray_dir(vec2 uv) {
	vec2 n = uv * 2.0 - 1.0;
	return vec3(n.x / u.proj.x, -n.y / u.proj.y, -1.0);
}
float lin_depth(float d) { return u.proj.z / (d + u.proj.w); }

#ifdef PASS_MARCH
layout(set = 0, binding = 1) uniform sampler2D depth_tex;
layout(set = 0, binding = 2) uniform sampler3D shape_tex;
layout(set = 0, binding = 3) uniform sampler3D detail_tex;
layout(set = 0, binding = 4) uniform sampler2D weather_tex;
layout(set = 0, binding = 5) uniform sampler2D shadow_tex;
layout(set = 0, binding = 6) uniform sampler2D blue_tex;
layout(set = 0, binding = 7, rgba16f) uniform writeonly image2D out_col;
layout(set = 0, binding = 8, rg32f) uniform writeonly image2D out_dep;
layout(set = 0, binding = 9) uniform sampler2D far_shadow_tex;
layout(set = 0, binding = 10) uniform sampler2D town_tex;

float cov_at(vec2 xz) {
	vec2 uv = (xz + u.off.xy) / 21000.0;
	return textureLod(weather_tex, uv, 0.0).r * 0.72 + textureLod(weather_tex, uv * 3.7 + 0.31, 0.0).g * 0.28;
}
// zrno mraku zblízka: velikost chomáčů klesá s blízkostí kamery
float puffs(vec3 q, float t) {
	float n = textureLod(detail_tex, q / 97.0 + 0.3, 0.0).r;
	if (t < 260.0) n = mix(n, n * 0.55 + textureLod(detail_tex, q / vec3(31.0, 27.0, 31.0) + 0.7, 0.0).g * 0.45, smoothstep(260.0, 90.0, t));
	return n;
}
float density(vec3 p, bool fine, float t) {
	float h = (p.y - u.layer.x) / u.layer.y;
	if (h <= 0.0 || h >= 1.0) return 0.0;
	vec3 q = p + vec3(u.off.x, 0.0, u.off.y);
	float th = 1.0 - u.sun.w;
	float d;
	if (u.kind.x > 0.5) {
		// souvislá vrstva: vlnitý povrch s kupolemi, spodek téměř rovný
		float c = cov_at(p.xz);
		float k = smoothstep(th - 0.10, th + 0.24, c);
		if (k <= 0.001) return 0.0;
		float big = textureLod(shape_tex, vec3(q.x, 700.0, q.z) / 7200.0, 0.0).g;
		float mid = textureLod(shape_tex, q / vec3(1500.0, 1900.0, 1500.0) + vec3(0.2, 0.0, 0.6), 0.0).g;
		float small = textureLod(shape_tex, q / vec3(520.0, 560.0, 520.0) + vec3(0.6, 0.1, 0.2), 0.0).b;
		float top = 0.16 + 0.52 * smoothstep(0.25, 0.75, big) + 0.40 * mid + 0.16 * small;
		float hh = h / max(top * k, 0.02);
		if (hh >= 1.0) return 0.0;
		d = clamp(smoothstep(0.0, 0.10, h) * (1.0 - hh) * 5.0, 0.0, 1.0) * (0.55 + 0.45 * mid);
	} else {
		// kupa: rovná základna, půdorys se s výškou zužuje a vlní, silná místa rostou výš
		float w0 = textureLod(shape_tex, q / vec3(1900.0, 1700.0, 1900.0) + vec3(0.21, 0.0, 0.63), 0.0).g - 0.5;
		float w1 = textureLod(shape_tex, q / vec3(1900.0, 1700.0, 1900.0) + vec3(0.71, 0.4, 0.13), 0.0).g - 0.5;
		float c = cov_at(p.xz + vec2(w0, w1) * 900.0 * sqrt(h));
		float k = smoothstep(th - 0.10, th + 0.24, c - 0.24 * pow(h, 1.3));
		if (k <= 0.001) return 0.0;
		float prof = smoothstep(0.0, 0.07, h) * (1.0 - smoothstep(0.75, 1.0, h));
		vec4 s = textureLod(shape_tex, q / vec3(3600.0, 3000.0, 3600.0), 0.0);
		float s2 = textureLod(shape_tex, q / vec3(1150.0, 1000.0, 1150.0) + 0.37, 0.0).g * 0.62 + textureLod(shape_tex, q / vec3(610.0, 560.0, 610.0) + vec3(0.11, 0.0, 0.7), 0.0).b * 0.38;
		float base = k * 1.35 - (1.0 - s.r) * 0.45 - (1.0 - dot(s.gba, vec3(0.6, 0.28, 0.12))) * 0.28 - (1.0 - s2) * (0.34 + 0.34 * h);
		d = clamp(base * prof * 2.4, 0.0, 1.0);
	}
	if (d <= 0.0) return 0.0;
	if (fine) {
		vec3 dt = textureLod(detail_tex, q / 420.0 + vec3(0.0, -u.layer.w * 0.004, 0.0), 0.0).rgb;
		float e = dt.r * 0.6 + dt.g * 0.27 + dt.b * 0.13;
		if (t < 1400.0) e = mix(e, puffs(q, t), 0.42 * smoothstep(1400.0, 500.0, t));
		e = mix(1.0 - e, e, clamp(h * 4.0, 0.0, 1.0));
		d = clamp((d - e * 0.48) / (1.0 - e * 0.48), 0.0, 1.0);
		// ani uvnitř není mrak stejnoměrný: řidší a hustší chomáče míjejí kameru
		if (t < 500.0) d *= mix(1.0, 0.32 + 1.4 * smoothstep(0.28, 0.72, puffs(q * 0.6, t)), smoothstep(500.0, 200.0, t));
	}
	return d * u.layer.z;
}
// Stín letadla na mraku: svazek proti slunci s polostínem, tvar kříže z křídel a trupu
float plane_shadow(vec3 p) {
	float r = 1.0;
	for (int i = 0; i < 6; i += 3) {
		if (u.pl[i].w <= 0.0) continue;
		vec3 v = p - u.pl[i].xyz;
		float s = -dot(v, u.sun.xyz);
		if (s < 0.0 || s > 2500.0) continue;
		v += u.sun.xyz * s;
		float w = u.pl[i].w, l = u.pl[i + 2].w, pen = 0.6 + s * 0.0065;
		if (dot(v, v) > (w + l + pen) * (w + l + pen)) continue;
		vec2 q = abs(vec2(dot(v, u.pl[i + 1].xyz), dot(v, u.pl[i + 2].xyz)));
		vec2 a = max(q - vec2(w, 0.7), 0.0), b = max(q - vec2(0.6, l), 0.0);
		r *= mix(1.0, smoothstep(0.0, pen, min(length(a), length(b))), clamp(1.6 - pen * 0.08, 0.25, 1.0));
	}
	return r;
}
// Glórie: barevné kruhy kolem protislunečního bodu, vznikají zpětným rozptylem na kapkách
vec3 glory(float c) {
	if (c > -0.985) return vec3(1.0);
	float a = degrees(acos(clamp(-c, -1.0, 1.0)));
	vec3 x = a / vec3(2.75, 2.3, 1.95);
	return 1.0 + (0.5 + 0.5 * cos(6.2831853 * x)) * exp(-x * 0.85) * vec3(1.0, 0.95, 0.95) * 1.1 * smoothstep(9.5, 6.0, a);
}
float sun_vis(vec3 p) {
	vec2 a = abs(p.xz);
	float m = max(a.x, a.y);
	float sh = m < 12200.0 ? textureLod(shadow_tex, p.xz / 24576.0 + 0.5, 0.0).r : textureLod(far_shadow_tex, p.xz / 98304.0 + 0.5, 0.0).r;
	return smoothstep(-60.0, 40.0, p.y - sh);
}
float cloud_sh(vec3 p) {
	float mid = u.layer.x + u.layer.y * 0.35;
	if (p.y > mid) return 1.0;
	float c = cov_at(p.xz + u.sun.xz / max(u.sun.y, 0.12) * (mid - p.y));
	float t = 1.0 - u.sun.w;
	float depth = smoothstep(0.0, max(0.25 * u.layer.y, 1.0), mid - p.y);
	return 1.0 - mix(0.82, 0.97, clamp(u.paprsky.x, 0.0, 1.0)) * (1.0 - u.misc.w) * depth * smoothstep(t - 0.02, t + 0.16, c);
}

void main() {
	ivec2 id = ivec2(gl_GlobalInvocationID.xy);
	if (id.x >= int(u.res.x) || id.y >= int(u.res.y)) return;
	vec2 uv = (vec2(id) + 0.5) / u.res.xy;
	// šachovnicově min/max hloubka
	ivec2 fp = clamp(ivec2((uv - posun()) * u.res.zw), ivec2(0), ivec2(u.res.zw) - 1);
	float d0 = texelFetch(depth_tex, fp, 0).r;
	float d1 = texelFetch(depth_tex, min(fp + ivec2(1, 0), ivec2(u.res.zw) - 1), 0).r;
	float d2 = texelFetch(depth_tex, min(fp + ivec2(0, 1), ivec2(u.res.zw) - 1), 0).r;
	float d3 = texelFetch(depth_tex, min(fp + ivec2(1, 1), ivec2(u.res.zw) - 1), 0).r;
	float dd = ((id.x + id.y) & 1) == 0 ? max(max(d0, d1), max(d2, d3)) : min(min(d0, d1), min(d2, d3));
	vec3 rv = ray_dir(uv);
	float rl = length(rv);
	vec3 rd = mat3(u.cam) * (rv / rl);
	vec3 ro = u.cam[3].xyz;
	bool sky = dd <= 0.0;
	float zl = sky ? 1e6 : lin_depth(dd);
	float tmax = sky ? 1e6 : zl * rl;
	float bn = fract(texelFetch(blue_tex, id & 127, 0).r + u.misc.x * 0.61803399);
	float c = dot(rd, u.sun.xyz);
	vec3 E = u.sun_e.rgb;
	float bm = u.sun_e.w;
	vec3 L = vec3(0.0);
	vec3 T = vec3(1.0);

	// ---- opar a údolní mlha ----
	float hz_end = min(tmax, 60000.0);
	float pr = ph_r(c), pm = ph_m(c, 0.72) * 0.85 + ph_m(c, 0.0) * 0.15, pf = ph_m(c, 0.55) * 0.6 + ph_m(c, -0.1) * 0.4;
	vec3 amb = u.amb.rgb;
	vec3 st0 = sun_trans(max(ro.y, 0.0), u.sun.y, bm);
	int HN = int(u.paprsky.y);
	// Vlhký vzduch pod protrhanými mraky: světlo prošlé mezerami v něm kreslí paprsky, nejvíc proti slunci nebo měsíci.
	float vlh = u.paprsky.x * u.paprsky.z * 1e-5, pv = ph_m(c, 0.66) * 0.7 + ph_m(c, 0.1) * 0.3;
	float tp = 0.0;
	vec3 hz_L = vec3(0.0), hz_T = vec3(1.0);
	float mist_tau = 0.0;
	if (!sky || u.fog.x > 0.0 || vlh > 0.0) {
		float he = sky ? min(30000.0, rd.y > 0.0 ? max((max(u.fog.y + u.fog.z * 5.0, vlh > 0.0 ? u.layer.x + u.layer.y * 0.2 : 0.0) - ro.y) / max(rd.y, 1e-3), 0.0) : 30000.0) : hz_end;
		for (int i = 0; i < HN; i++) {
			float f = (float(i) + 1.0) / float(HN);
			float t = he * f * f;
			float dt = t - tp;
			vec3 p = ro + rd * mix(tp, t, bn);
			tp = t;
			float h = max(p.y, 0.0);
			float dr = sky ? 0.0 : exp(-h / HR), dm = sky ? 0.0 : exp(-h / HM);
			float fg = u.fog.x * exp(-max(p.y - u.fog.y, 0.0) / u.fog.z);
			float fv = vlh * (1.0 - smoothstep(u.layer.x - 100.0, u.layer.x + u.layer.y * 0.2, p.y)) * exp(-t / 22000.0);
			vec3 sr = BR * dr, sm = vec3(bm * dm), sf = vec3(fg);
			vec3 ex = (sr + BO * dr + sm * 1.1 + sf + fv) * dt;
			vec3 att = exp(-ex);
			float v = sun_vis(p) * cloud_sh(p);
			vec3 li = (sr * pr + sm * pm + sf * pf + fv * pv) * E * sun_trans(h, u.sun.y, bm) * v + (sr + sm + sf + fv * 0.15) * amb * 0.9;
			// Rozptyl nad osvětlenými čtvrtěmi. Nad řekou zůstane vzduch tmavší.
			if (u.town.w > 0.0 && h < 900.0) {
				vec2 uvTown = p.xz / 24576.0 + 0.5;
				float edge = max(abs(uvTown.x - 0.5), abs(uvTown.y - 0.5));
				vec3 lamps = textureLod(town_tex, uvTown, 0.0).rgb;
				float falloff = exp(-h / 235.0) * (1.0 - smoothstep(0.45, 0.5, edge));
				lamps = vec3(dot(lamps, vec3(0.3, 0.6, 0.1)));
				li += (sm + sf) * u.town.rgb * lamps * lamps * falloff * u.town.w * 0.55;
			}
			vec3 integ = li * dt * (vec3(1.0) - att) / max(ex, vec3(1e-6));
			hz_L += hz_T * integ;
			hz_T *= att;
		}
	}
	L = hz_L; T = hz_T;

	// ---- mraky ----
	float tc = min(tmax, 60000.0);
	float y0 = u.layer.x, y1 = u.layer.x + u.layer.y;
	float ta = 0.0, tb = tmax;
	if (abs(rd.y) < 1e-4) { if (ro.y < y0 || ro.y > y1) tb = -1.0; }
	else {
		float a = (y0 - ro.y) / rd.y, b = (y1 - ro.y) / rd.y;
		ta = max(min(a, b), 0.0); tb = min(max(a, b), tmax);
	}
	tb = min(tb, 60000.0);
	float ct = 1.0;
	vec3 cL = vec3(0.0);
	if (tb > ta && ta < 45000.0 && u.sun.w > 0.001) {
		int N = int(u.misc.y);
		float grow = 1.0 / float(N);
		float s0 = 1400.0 / float(N);
		float dt = s0 + ta * grow;
		float t = ta + dt * 1.8 * bn;
		float wsum = 0.0, tsum = 0.0;
		float cp1 = ph_m(c, 0.78) * 0.35 + ph_m(c, 0.35) * 0.4 + ph_m(c, -0.25) * 0.25;
		bool inside = u.kind.w > 0.5 && ta <= 0.0;
		vec3 gl = glory(c);
		vec3 bow = 1.0 + vec3(0.9, 1.0, 1.0) * 0.28 * exp(-pow((degrees(acos(clamp(-c, -1.0, 1.0))) - vec3(39.5, 38.5, 37.5)) / 3.2, vec3(2.0)));
		bool in_layer = ta <= 0.0;
		float ovc = clamp(u.misc.w, 0.0, 1.0);
		int empty = 0;
		float hop_l = 0.0;
		if (in_layer) t = 4.0 + 5.0 * bn;
		// Vlastní letadlo má být v mraku vidět: mlha se zředí jen v úzkém svazku od kamery k němu. Kolem, pod ním i za ním zůstane hustá.
		float svazek = 0.0, konec = 0.0, pul = 1.0;
		if (u.kind.y < 0.99) {
			vec3 v = u.pl[0].xyz - ro;
			float s = dot(v, rd);
			pul = max(max(u.pl[0].w, u.pl[2].w), 2.0);
			konec = length(v);
			svazek = s > 0.0 ? smoothstep(pul * 2.0, pul * 0.8, length(v - rd * s)) : 0.0;
		}
		for (int i = 0; i < N * 2 + (in_layer ? 24 : 0); i++) {
			if (t > tb || ct < 0.015) break;
			vec3 p = ro + rd * t;
			// v blízkosti kamery jsou kroky jemné, jinak by se mrak lámal do vrstev
			dt = min(s0 + t * grow, 5.0 + t * 0.10);
			float hop = min((s0 + t * grow) * 1.8, 16.0 + t * 0.30);
			float d = density(p, inside && t < 18000.0, t);
			if (!inside) {
				// hledání mraku dlouhým krokem, po nálezu návrat zpět
				if (d > 0.0) { inside = true; empty = 0; t = max(t - hop_l * 0.9, 2.0); continue; }
				hop_l = hop * (0.75 + 0.5 * fract(bn + float(i) * 0.7548777));
				t += hop_l;
				continue;
			}
			if (svazek > 0.0) d *= mix(1.0, u.kind.y, svazek * smoothstep(konec + pul * 0.6, konec - pul * 0.6, t));
			if (d > 0.0) {
				float hrel = clamp((p.y - y0) / u.layer.y, 0.0, 1.0);
				float od = 0.0; float ls = 45.0; vec3 lp = p;
				for (int k = 0; k < 5; k++) { lp += u.sun.xyz * ls * 0.5; od += density(lp, false, 1e5) * ls; lp += u.sun.xyz * ls * 0.5; ls *= 1.75; }
				vec3 st = sun_trans(p.y, u.sun.y, bm) * E;
				// přiblížení vícenásobného rozptylu třemi oktávami
				float beer = exp(-od) * cp1 + exp(-od * 0.32) * 0.5 * (ph_m(c, 0.4) * 0.6 + 0.0318) + exp(-od * 0.09) * 0.25 * 0.0795775 * 1.8;
				float powder = 1.0 - 0.45 * exp(-d * 90.0) * clamp(0.5 - c * 0.5, 0.0, 1.0);
				vec3 S = st * beer * powder * 1.5 * sun_vis(p) * mix(vec3(1.0), gl * bow, exp(-od * 0.6)) * (t < 3000.0 ? plane_shadow(p) : 1.0) + amb * mix(mix(0.45, 0.20, ovc), 1.05, hrel) * mix(1.0, 0.35 + 1.3 * textureLod(weather_tex, p.xz / 5200.0 + 0.2, 0.0).g, ovc);
				if (t < 400.0) S *= mix(1.0, 1.30 - 0.55 * clamp(d / u.layer.z, 0.0, 1.0), smoothstep(400.0, 120.0, t));
				S += u.amb.w * vec3(0.8, 0.9, 1.0) * 0.05;
				if (u.town.w > 0.0) {
					// světla ulic prosvětlují mrak zespodu, nejvíc nad rušnými třídami
					vec3 q = textureLod(town_tex, p.xz / 24576.0 + 0.5, 0.0).rgb;
					q = mix(vec3(dot(q, vec3(0.3, 0.6, 0.1))), q, 0.25); // záře se v mraku smísí do šeda, jinak nebe zhnědne
					S += u.town.rgb * q * sqrt(q) * exp(-max(p.y - y0, 0.0) / 58.0 - max(y0, 0.0) / 800.0) * u.town.w;
				}
				if (u.bolt.w > 0.0) S += u.bolt.w * vec3(0.72, 0.80, 1.0) * 1.9 * exp(-length((p - u.bolt.xyz) * vec3(1.0, 1.6, 1.0)) / 460.0);
				float a = exp(-d * dt);
				float w = ct * (1.0 - a);
				cL += S * w;
				tsum += t * w; wsum += w;
				ct *= a;
				empty = 0;
			} else if (++empty > 4) inside = false;
			t += dt;
		}
		if (wsum > 0.0) {
			float tm = tsum / wsum;
			tc = tm;
			// vzdušná perspektiva mraku
			vec3 tr; vec3 hz;
			float hm = max((ro.y + rd.y * tm * 0.5), 0.0);
			vec3 ex = (BR * exp(-hm / HR) + vec3(bm * 1.1) * exp(-hm / HM)) * tm;
			tr = exp(-ex);
			hz = sky_radiance(max(ro.y, 0.0), rd, u.sun.xyz, E, bm, tm, 6);
			float fadeo = smoothstep(45000.0, 26000.0, ta);
			ct = mix(1.0, ct, fadeo);
			vec3 cc = (cL * tr + hz * wsum) * fadeo;
			L = (sky || tm < tmax) ? L * mix(1.0, ct, clamp(1.0 - tm / max(min(tmax, 60000.0), 1.0), 0.0, 1.0)) + cc : L;
		}
	}
	T *= ct;
	// výpočet končí na 1,5 %; bez vyrovnání by hustým mrakem prosvítala silná světla
	T *= clamp((ct - 0.02) / 0.98, 0.0, 1.0) / max(ct, 1e-4);
	// monochromatická propustnost, barevný zbytek přičten do rozptylu není třeba
	float tg = dot(T, vec3(0.25, 0.5, 0.25));
	imageStore(out_col, id, vec4(min(L, vec3(500.0)), tg));
	imageStore(out_dep, id, vec4(sky ? 1e6 : zl, min(tc, tmax), 0.0, 0.0));
}
#endif

#ifdef PASS_TEMPORAL
layout(set = 0, binding = 1) uniform sampler2D cur_tex;
layout(set = 0, binding = 2) uniform sampler2D dep_tex;
layout(set = 0, binding = 3) uniform sampler2D hist_tex;
layout(set = 0, binding = 4, rgba16f) uniform writeonly image2D out_col;
void main() {
	ivec2 id = ivec2(gl_GlobalInvocationID.xy);
	ivec2 sz = ivec2(u.res.xy);
	if (id.x >= sz.x || id.y >= sz.y) return;
	vec2 uv = (vec2(id) + 0.5) / u.res.xy;
	vec4 cur = texelFetch(cur_tex, id, 0);
	vec2 dp = texelFetch(dep_tex, id, 0).rg;
	// okolí jen v podobné vzdálenosti, aby se u obrysu letadla nemíchala historie mraku před ním a za ním
	// Tenký cár na okraji mraku výpočet v jednom snímku zachytí a v dalším mine, proto okolí 5 × 5 bodů.
	vec4 m1 = cur, m2 = cur * cur; float mw = 1.0, zc = dp.y;
	for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) {
		if (x == 0 && y == 0) continue;
		ivec2 n = clamp(id + ivec2(x, y), ivec2(0), sz - 1);
		vec2 dn = texelFetch(dep_tex, n, 0).rg;
		float w = 0.002 / (0.002 + max(abs(dn.r - dp.x) / max(min(dp.x, 60000.0), 1.0) - 0.25, 0.0));
		vec4 s = texelFetch(cur_tex, n, 0);
		float g = w * (abs(x) < 2 && abs(y) < 2 ? 1.0 : 0.35);
		m1 += s * g; m2 += s * s * g; mw += g;
		// okraj mraku se posouvá s mrakem, ne s oblohou za ním
		if (w > 0.5 && u.pohyb.y > 0.5) zc = min(zc, dn.g);
	}
	m1 /= mw; m2 /= mw;
	vec4 sg = sqrt(max(m2 - m1 * m1, vec4(0.0)));
	vec3 rv = ray_dir(uv);
	vec3 wp = u.cam[3].xyz + mat3(u.cam) * normalize(rv) * min(zc, 60000.0);
	vec4 pc = u.prev_vp * vec4(wp, 1.0);
	// kde minulý snímek chybí (kraj obrazu v zatáčce), nahradí ho průměr okolí, aby tam nebylo vidět zrnění
	vec4 o = mix(cur, m1, 0.9);
	if (u.misc.z > 0.5 && pc.w > 0.0) {
		vec2 pu = pc.xy / pc.w * vec2(0.5, -0.5) + 0.5;
		if (all(greaterThan(pu, vec2(0.0))) && all(lessThan(pu, vec2(1.0)))) {
			// vlastní letadlo letí s kamerou, mlha před ním má historii na stejném místě obrazu
			bool moje = dp.x < u.kind.z, zakryto = false;
			if (moje) pu = uv;
			else {
				// Mlha, která minule byla za letadlem, by si odtud vzala průhledný obrys letadla a táhla ho za ním.
				ivec2 m = ivec2(floor(pu * u.res.xy - 0.5));
				for (int k = 0; k < 4; k++) zakryto = zakryto || texelFetch(dep_tex, clamp(m + ivec2(k & 1, k >> 1), ivec2(0), sz - 1), 0).r < u.kind.z;
				if (zakryto) pu = uv;
			}
			vec4 h = textureLod(hist_tex, pu, 0.0);
			// Historie se do mezí okolí jen přitahuje: okraj mraku nezmizí, když ho jeden snímek mine, a stopa za letadlem přitom do čtyř snímků vyhasne.
			h = mix(clamp(h, m1 - sg * 1.6 - 0.002, m1 + sg * 1.6 + 0.002), h, u.pohyb.w);
			o = mix(h, cur, 0.12);
		}
	}
	imageStore(out_col, id, o);
}
#endif

#ifdef PASS_COMPOSE
layout(set = 0, binding = 1) uniform sampler2D depth_tex;
layout(set = 0, binding = 2) uniform sampler2D low_tex;
layout(set = 0, binding = 3) uniform sampler2D dep_tex;
layout(set = 0, binding = 4, rgba16f) uniform image2D color;
layout(set = 0, binding = 5, rg16f) uniform writeonly image2D vel_img;
void main() {
	ivec2 id = ivec2(gl_GlobalInvocationID.xy);
	if (id.x >= int(u.res.z) || id.y >= int(u.res.w)) return;
	vec2 uv = (vec2(id) + 0.5) / u.res.zw + posun();
	float d = texelFetch(depth_tex, id, 0).r;
	float z = d <= 0.0 ? 1e6 : lin_depth(d);
	vec2 q = uv * u.res.xy - 0.5;
	ivec2 b = ivec2(floor(q));
	vec2 f = q - vec2(b);
	vec4 s = vec4(0.0); float ws = 0.0, near = 1e9;
	ivec2 sz = ivec2(u.res.xy);
	for (int k = 0; k < 4; k++) {
		ivec2 o = ivec2(k & 1, k >> 1);
		ivec2 c = clamp(b + o, ivec2(0), sz - 1);
		float bw = (o.x == 1 ? f.x : 1.0 - f.x) * (o.y == 1 ? f.y : 1.0 - f.y);
		float zz = texelFetch(dep_tex, c, 0).r;
		float w = (bw + 0.001) / (0.0005 + abs(zz - z) / max(z, 1.0));
		s += texelFetch(low_tex, c, 0) * w; ws += w;
		near = min(near, abs(zz - z) / max(min(z, 60000.0), 1.0));
	}
	s /= ws;
	if (u.pohyb.x > 0.5 && z > 250.0) {
		// Rekonstrukce obrazu by jinak brala mrak za nehybnou oblohu nebo krajinu za ním a při rychlém letu by problikával.
		// Vzdálenost mraku je hladký průměr okolí, jinak by se obrys lámal po čtverečcích a střídavě se hýbal s mrakem a s oblohou.
		float zs = 0.0, zw = 0.0;
		for (int y = -1; y <= 2; y++) for (int x = -1; x <= 2; x++) {
			vec2 dn = texelFetch(dep_tex, clamp(b + ivec2(x, y), ivec2(0), sz - 1), 0).rg;
			if (dn.g > 45000.0 || dn.g > min(z, dn.r) * 0.85) continue;
			vec2 e = abs(vec2(x, y) - f);
			float w = max(2.0 - e.x, 0.0) * max(2.0 - e.y, 0.0) + 0.001;
			zs += w / dn.g; zw += w;
		}
		// před oblohou se obrys hýbe vždy s mrakem, před krajinou podle toho, jak ji mrak zakrývá
		float k = d <= 0.0 ? 1.0 : smoothstep(0.75, 0.40, s.a);
		if (zw > 0.0 && k > 0.0) {
			vec3 dir = mat3(u.cam) * normalize(ray_dir(uv));
			vec4 pc = u.prev_vp * vec4(u.cam[3].xyz + dir * zw / zs, 1.0);
			vec4 pz = u.prev_vp * vec4(u.cam[3].xyz + dir * min(z * length(ray_dir(uv)), 1e6), 1.0);
			if (pc.w > 0.0 && pz.w > 0.0) {
				vec2 mv = mix(pz.xy / pz.w, pc.xy / pc.w, k) * vec2(0.5, -0.5) + 0.5 - uv;
				// na místě vlastního letadla žádná mlha nebyla, její minulý obraz se bere odsud
				ivec2 m = ivec2(round((uv + mv) * u.res.xy - 0.5));
				float zm = 1e9;
				for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) zm = min(zm, texelFetch(dep_tex, clamp(m + ivec2(x, y), ivec2(0), sz - 1), 0).r);
				if (zm < u.kind.z) mv = vec2(0.0);
				imageStore(vel_img, id, vec4(mv, 0.0, 0.0));
			}
		}
	}
	if (near > 0.4) {
		// tenký předmět nebo mezera u obrysu: vzorek ve stejné vzdálenosti se hledá v širším okolí
		vec4 e = vec4(0.0); float we = 0.0, zf = 0.0, tf = 1.0; vec4 sf = s;
		for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) {
			ivec2 c = clamp(ivec2(round(q)) + ivec2(x, y), ivec2(0), sz - 1);
			vec2 zt = texelFetch(dep_tex, c, 0).rg;
			vec4 v = texelFetch(low_tex, c, 0);
			if (zt.x > zf) { zf = zt.x; tf = zt.y; sf = v; }
			if (abs(zt.x - z) / max(min(z, 60000.0), 1.0) > 0.4) continue;
			float w = 1.0 / (1.0 + dot(vec2(x, y), vec2(x, y)));
			e += v * w; we += w;
		}
		if (we > 0.0) s = e / we;
		else if (zf > z) {
			// nic blízkého: úbytek do vzdálenosti předmětu podle hustoty mraku za ním
			float tr = max(exp(-z / max(tf, 1.0)), sf.a);
			s = vec4(sf.rgb * (1.0 - tr) / max(1.0 - sf.a, 0.02), tr);
		}
	}
	vec4 col = imageLoad(color, id);
	col.rgb = min(col.rgb * s.a + s.rgb, vec3(4000.0)); // kotouč slunce nesmí přetéct
	// oko přizpůsobené stínu zesvětlí tmavá místa naplno, obloze a osluněným štítům nechá kresbu
	if (u.expo.x > 1.001) {
		float l = log2(max(dot(col.rgb, vec3(0.25, 0.65, 0.10)) * u.expo.y, 1e-5));
		col.rgb *= mix(1.0, 1.0 / u.expo.x, 0.90 * smoothstep(-3.6, -0.3, l));
	}
	imageStore(color, id, col);
}
#endif

#ifdef PASS_VEIL
// Propustnost mraku a jeho vzdálenost v malém rozlišení: průhledné předměty se podle ní ztrácejí v mraku
layout(set = 0, binding = 1) uniform sampler2D low_tex;
layout(set = 0, binding = 2) uniform sampler2D dep_tex;
layout(set = 0, binding = 3, rg16f) uniform writeonly image2D out_veil;
void main() {
	ivec2 id = ivec2(gl_GlobalInvocationID.xy), sz = imageSize(out_veil);
	if (id.x >= sz.x || id.y >= sz.y) return;
	vec2 uv = (vec2(id) + 0.5) / vec2(sz);
	imageStore(out_veil, id, vec4(textureLod(low_tex, uv, 0.0).a, min(textureLod(dep_tex, uv, 0.0).g, 60000.0), 0.0, 0.0));
}
#endif
