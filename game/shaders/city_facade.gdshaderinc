// Fasády: skutečná hloubka oken (paralaxa), místnosti za skly, odrazy a noční světla.
uniform sampler2DArray t_fa : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // barva, A = sklo
uniform sampler2DArray t_fn : filter_linear_mipmap_anisotropic, repeat_enable;               // normála, B = výška
uniform sampler2DArray t_fm : filter_linear_mipmap_anisotropic, repeat_enable;               // drsnost, kovovost, zakrytí, svítící cedule
uniform sampler2D t_room : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2DArray t_ra : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // střechy: barva, drsnost
uniform sampler2DArray t_rn : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_top : filter_linear, repeat_disable;   // výšky střech po 6 m pro odrazy ve skle
uniform vec4 fas[32];      // pole, podlaží, šířka pole, výška podlaží
uniform vec4 fas_w[32];    // průměrná barva zdi, hloubka reliéfu
uniform vec4 fas_g[32];    // průměrný podíl skla, odrazivost skla, odstín pokovení, oken na místnost
uniform float roof_mean[8];
uniform int quality = 2;
uniform float ny = 1.0;
uniform float vecer = 0.0;  // 0 hluboká noc, 1 podvečer (víc rozsvícených oken)

struct Dum { float y0; float H; float floors; int sty; int grd; int seed; vec3 tint; float lit; float parap; int kind; };
struct Vysledek { vec3 alb; float rough; float metal; float spec; vec3 emi; vec3 n; float ao; float sun; };

vec3 lamp_col(float r) { return r < 0.62 ? vec3(1.0, 0.72, 0.42) : (r < 0.88 ? vec3(1.0, 0.86, 0.68) : (r < 0.965 ? vec3(0.82, 0.93, 1.0) : vec3(0.55, 0.75, 1.0))); }

// Pohled do místnosti: vykreslená místnost promítnutá z roviny okna
vec3 room_tex(vec2 uv, vec3 vd, int id, vec2 dx, vec2 dy) {
	vec3 pos = vec3(uv * 2.0 - 1.0, -1.0);
	vd.z = -vd.z;
	vec3 inv = 1.0 / (abs(vd) + 1e-4) * sign(vd + 1e-6);
	vec3 k = abs(inv) - pos * inv;
	float t = min(min(k.x, k.y), k.z);
	pos += t * vd;
	float z = clamp(pos.z * 0.5 + 0.5, 0.0, 1.0) + 1.0;
	float f = (1.0 - 1.0 / z) * 2.0;
	vec2 q = clamp(pos.xy * mix(1.0, 0.5, f) * 0.5 + 0.5, 0.01, 0.99);
	q.y = 1.0 - q.y;
	return textureGrad(t_room, (vec2(float(id & 3), float(id >> 2)) + q) * 0.25, dx * 0.25, dy * 0.25).rgb;
}

// Co se zrcadlí ve skle: okolní domy podle výškové mapy, jinak obloha (alfa 0)
vec4 mirror(vec3 p, vec3 r, float dist) {
	float t = 14.0;
	int n = dist < 500.0 ? 14 : 8;
	for (int i = 0; i < n; i++) {
		vec3 s = p + r * t;
		if (s.y < 0.5) break;
		float h = textureLod(t_top, s.xz / NEAR_SIZE + 0.5, 0.0).r * 1000.0 - 20.0;
		if (h > s.y) {
			float a = 0.45 + 0.55 * hash12(floor(s.xz / 40.0));
			vec3 c = vec3(0.20, 0.19, 0.18) * a * (sky_amb * 0.8 + gi_sun * 1.6);
			if (noc > 0.0) {
				// paprsek mířící dolů dopadá na střechy, ty nesvítí; zblízka se zrcadlí jednotlivá okna, z dálky jejich průměr
				float okno = mix(step(0.74, h13(ivec3(floor(s / vec3(3.4, 3.7, 3.4))))) * 3.8, 1.0, smoothstep(120.0, 500.0, dist));
				c += (vec3(1.0, 0.70, 0.38) * 0.055 * a * okno * clamp(1.0 + r.y * 2.6, 0.0, 1.0) + street_light(s.xz) * 0.10 * exp(-max(s.y - 4.0, 0.0) / 20.0)) * noc * svit; // rozsvícená okna v průměru
			}
			return vec4(c, 1.0 - 0.75 * smoothstep(150.0, 700.0, t)); // vzdálené domy splývají s oblohou, takže hrana odrazu není ostrá
		}
		t += max((s.y - h) * 0.55, 9.0) + t * 0.10;
	}
	if (r.y < 0.0) return vec4(vec3(0.12, 0.12, 0.115) * (sky_amb + gi_sun) + street_light(p.xz + r.xz * 30.0) * 0.12 * noc, 1.0);
	return vec4(0.0);
}

Vysledek fasada(vec3 wp, vec3 n, vec3 V, float dist, float u, vec2 wall, Dum d) {
	Vysledek r;
	float h = wp.y - d.y0;
	vec3 T = normalize(vec3(-n.z, 0.0, n.x));
	int L = d.sty;
	vec4 F = fas[L];
	vec3 wallc = fas_w[L].rgb * d.tint;
	vec2 at = wp.xz + n.xz * 7.0;
	r.sun = city_sun(wp, at, dist);
	r.ao = mix(1.0, canyon(wp, at, d.y0), 0.85);
	r.metal = 0.0; r.spec = 0.4; r.emi = vec3(0.0); r.n = n;
	float bw = wall.x > 0.0 ? wall.y / wall.x : F.z;            // skutečná šířka pole v metrech
	bool ground = d.grd > 0 && h < fas[d.grd].w && d.kind == 0;
	float gh = d.grd > 0 ? fas[d.grd].w : 0.0;
	float body = max(d.H - d.parap - gh, 1.0);
	float nf = max(round(body / F.w), 1.0), fh = body / nf;
	bool blank = d.kind == 1 || d.kind == 4 || d.kind == 0 && (h > d.H - d.parap || h < 0.0 && !ground);
	vec3 glowE = street_light(at) * (0.85 * exp(-max(h, 0.0) / 7.0) + 0.05 * exp(-max(h, 0.0) / 40.0) + 0.003) * noc;
	if (blank) {
		// slepá zeď, atika nebo strojovna
		float px = dist * 0.0012;
		vec2 q = vec2(dot(wp, T), h);
		float s = vnoise(vec2(q.x * 0.9, q.y * 0.13)) * 0.5 + vnoise(q * 0.35) * 0.5;
		vec3 a = wallc * (0.72 + 0.5 * s);
		if (d.kind == 4) { a = mix(vec3(0.30, 0.29, 0.27), wallc, 0.4) * (0.7 + 0.5 * s); float l = fract(q.y / 0.22); a *= mix(1.0, 0.72 + 0.5 * l, (1.0 - smoothstep(0.05, 0.2, px)) * step(0.5, fract(float(d.seed) * 0.37))); r.metal = 0.15; }
		else if (h > d.H - d.parap) {
			// římsa: světlý pás a stín pod ním
			float k = (h - d.H + d.parap) / max(d.parap, 0.1);
			a *= mix(1.12, 0.62, smoothstep(0.16, 0.05, k) * (1.0 - smoothstep(0.2, 0.8, px)));
			r.n = normalize(n + vec3(0.0, (k > 0.82 ? 0.7 : (k < 0.18 ? -0.5 : 0.0)) * (1.0 - smoothstep(0.2, 0.8, px)), 0.0));
		} else if (L == 7 || L == 8 || L == 10 || L == 13 || L == 14 || L == 9) {
			// cihelná vazba
			float k = 1.0 - smoothstep(0.02, 0.07, px);
			if (k > 0.0) { float row = floor(q.y / 0.075); vec2 b = vec2(fract(q.x / 0.215 + 0.5 * mod(row, 2.0)), fract(q.y / 0.075)); float m = step(0.05, b.x) * step(0.14, b.y); a *= mix(1.0, mix(1.5, 0.86 + 0.28 * hash12(vec2(floor(q.x / 0.215 + 0.5 * mod(row, 2.0)), row)), m), k); }
		}
		r.alb = a; r.rough = 0.88;
		r.emi = a * glowE / PI;
		return r;
	}
	vec2 cell; // spojité souřadnice v polích a podlažích
	int layer = L;
	ivec2 shift = ivec2(int(uhash(uint(d.seed)) & 7u), int(uhash(uint(d.seed) + 5u) & 7u));
	if (ground) { layer = d.grd; F = fas[layer]; cell = vec2(u * bw / F.z, h / F.w); if (wall.y < 3.0) cell.x = 0.03; bw = F.z; fh = F.w; shift.y = 0; }
	else cell = vec2(u, (h - gh) / fh);
	vec2 mod_ = vec2(F.x, F.y);
	vec2 uv = (cell + vec2(shift)) / mod_;
	uv.y = -uv.y;
	vec2 dx = dFdx(uv), dy = dFdy(uv);
	float depth = fas_w[layer].a;
	vec2 cm = vec2(bw, fh) * mod_; // rozměr dlaždice textury v metrech
	vec3 vt = vec3(dot(V, T), V.y, max(dot(V, n), 0.03)); // pohled v soustavě stěny
	float near = 1.0 - smoothstep(160.0, 260.0, dist);
	float shade = 1.0, zd = 0.0;
	if (near > 0.0 && depth > 0.04 && quality > 0) {
		// reliéf: okna a výklenky jsou opravdu zapuštěné
		int st = quality > 1 ? 14 : 8;
		vec2 dir = -vec2(vt.x, -vt.y) / vt.z * depth / cm * near;
		dir *= min(1.0, 1.4 * depth * 6.0 / max(length(vt.xy) / vt.z * depth, 0.001));
		float lay = 1.0 / float(st), cur = 0.0, hh = 1.0 - textureGrad(t_fn, vec3(uv, float(layer)), dx, dy).b, ph = 0.0, pc = 0.0;
		vec2 q = uv;
		for (int i = 0; i < st; i++) {
			if (cur >= hh) break;
			pc = cur; ph = hh;
			q += dir * lay; cur += lay;
			hh = 1.0 - textureGrad(t_fn, vec3(q, float(layer)), dx, dy).b;
		}
		float a = cur - hh, b = max(ph - pc, 0.0);
		q -= dir * lay * clamp(a / max(a + b, 1e-4), 0.0, 1.0);
		zd = hh; uv = q;
		// stín ostění
		if (noc < 0.5) {
			vec3 lt = vec3(dot(sun_dir, T), sun_dir.y, dot(sun_dir, n));
			if (lt.z > 0.02 && r.sun > 0.01) {
				vec2 ld = vec2(lt.x, -lt.y) / lt.z * depth / cm;
				float dith = 0.5;
				for (int i = 1; i <= 6; i++) { float k = float(i) / 6.0; float s = 1.0 - textureGrad(t_fn, vec3(uv + ld * zd * k, float(layer)), dx, dy).b; shade = min(shade, 1.0 - smoothstep(0.02, 0.16, zd * (1.0 - k) - s)); }
				shade = mix(1.0, shade, near);
			}
		}
	}
	vec4 A = textureGrad(t_fa, vec3(uv, float(layer)), dx, dy), N = textureGrad(t_fn, vec3(uv, float(layer)), dx, dy), M = textureGrad(t_fm, vec3(uv, float(layer)), dx, dy);
	float glass = smoothstep(0.12, 0.9, A.a);
	vec2 tn = (N.rg * 2.0 - 1.0) * (1.0 - smoothstep(700.0, 2600.0, dist) * 0.7);
	vec3 nn = normalize(n * max(sqrt(max(1.0 - dot(tn, tn), 0.0)), 0.2) + T * tn.x + vec3(0.0, 1.0, 0.0) * tn.y);
	vec3 a = A.rgb * mix(d.tint, vec3(1.0), glass);
	// zašlost: pruhy pod římsami, tmavší pata
	float grime = vnoise(vec2(dot(wp, T) * 0.45, h * 0.05) + float(d.seed & 255)) * 0.6 + vnoise(vec2(dot(wp, T), h) * 0.07 + 3.0) * 0.4;
	a *= mix(1.0, 0.74 + 0.5 * grime, (1.0 - glass) * 0.8);
	r.ao *= mix(1.0, M.b, 0.9);
	// --- okno ---
	vec2 cc = vec2(uv.x, -uv.y) * mod_;
	float per = ground ? 1.0 : max(fas_g[layer].w, 1.0);
	vec2 rc = vec2(cc.x / per, cc.y), ru = fract(rc);
	ivec3 id = ivec3(ivec2(floor(rc)), d.seed);
	vec2 fw = vec2(length(vec2(dFdx(cell.x), dFdy(cell.x))), length(vec2(dFdx(cell.y), dFdy(cell.y)))) / vec2(per, 1.0);
	float blur = smoothstep(0.35, 1.3, max(fw.x, fw.y)); // místnost menší než bod: průměr
	uint hh1 = h3(id);
	float r1 = float(hh1 & 1023u) / 1023.0, r2 = float((hh1 >> 10u) & 1023u) / 1023.0, r3 = float((hh1 >> 20u) & 1023u) / 1023.0;
	float fr = h13(ivec3(id.y, d.seed, 77)); // celá podlaží kanceláří svítí nebo jsou zhasnutá
	bool sklo = L < 7 || L == 12 || L > 18 && L < 21, office = d.H > 45.0 && sklo;
	// Teplota kancelářského osvětlení patří domu, obsazenost jednotlivým patrům.
	float building = h13(ivec3(d.seed, 39, 11));
	float want = clamp(d.lit * mix(0.55, 1.3, vecer) * mix(0.78, 1.24, building), 0.0, 1.0);
	float p = office ? mix(want, fr < want * 0.8 ? 0.93 : 0.10, 0.72) : want;
	if (ground) p = d.grd == 24 || d.grd == 28 ? 0.92 : 0.7;
	float on = r1 < p ? 1.0 : 0.0;
	vec3 office_col = mix(vec3(1.0, 0.70, 0.38), vec3(0.52, 0.80, 1.0), smoothstep(0.20, 0.85, building));
	vec3 lc = office ? mix(office_col, lamp_col(r2), 0.17) : lamp_col(r2);
	float pw = 0.16 + 1.35 * r3 * r3 * r3 + 0.3 * r3;
	vec3 win = vec3(0.0);
	float in_ = on * pw;
	if (blur < 1.0 && glass > 0.05) {
		int kind = office || ground ? int(hh1 % 8u) : 8 + int(hh1 % 8u);
		vec3 vr = vec3(-vt.x, -vt.y, vt.z);
		vr.xy /= vec2(per * bw, fh) / 3.6;
		vec2 dq = vec2(length(dFdx(cell)), length(dFdy(cell))) * 0.6;
		win = room_tex(ru, normalize(vr), kind, vec2(dq.x, 0.0), vec2(0.0, dq.y));
	}
	vec3 mean = vec3(0.30, 0.27, 0.23);
	win = mix(win, mean, blur);
	float cover = mix(0.45, 1.0, A.a); // žaluzie a závěsy světlo tlumí
	vec3 lcm = office ? office_col : vec3(0.98, 0.72, 0.44);
	// V dálce vyhladit blikání jednotlivých pater, zachovat rozdíly mezi věžemi.
	// Při šikmém pohledu splynou jen místnosti vedle sebe, patra se rozliší dál: tmavá a svítící se střídají.
	float far_view = smoothstep(1.3, 4.0, max(fw.y, fw.x * 0.12)), far_x = smoothstep(1.3, 4.0, fw.x);
	float occupancy = mix(p, (office && !ground) ? 0.072 + 0.758 * want : p, far_view);
	float block = h13(ivec3(id.x >> 1, id.y >> 1, d.seed));
	float lit_group = mix(block < p ? 1.0 : 0.0, occupancy, 0.45 + 0.55 * max(far_view, far_x));
	// Mipmap už obsahuje podíl skla. Druhý práh by vzdálená malá okna zhasl.
	float lit_glass = mix(glass * cover, A.a * 0.88, blur);
	r.emi += lit_glass * win * mix(lc * in_, lcm * lit_group * (sklo ? 0.55 : 0.71), blur) * noc * svit * (ground ? 1.8 : (sklo ? 0.60 : 1.45 * mix(1.0, 0.38, blur * smoothstep(0.45, 0.85, A.a))));
	// ve dne je do místností vidět jen slabě
	r.emi += glass * win * (sky_amb * 0.10 + 0.01) * (1.0 - noc) * mix(0.7 + r1 * 0.6, 1.0, blur) * r.ao;
	// sklo zrcadlí oblohu a okolní domy
	float refl = fas_g[layer].y;
	float fres = refl + (1.0 - refl) * pow(1.0 - clamp(dot(nn, V), 0.0, 1.0), 5.0);
	r.rough = mix(M.r, 0.07, glass);
	r.metal = mix(M.g, 0.0, glass);
	if (glass > 0.05) {
		// pokovené sklo: kovový odraz zeslabený na podíl odrazivosti
		vec3 coat = mix(vec3(1.0), a / max(max(a.r, max(a.g, a.b)), 0.01), fas_g[layer].z);
		vec3 g = coat * fres;
		r.metal = glass;
		vec4 mr = vec4(0.0);
		// každá tabule je nakloněná trochu jinak, uvnitř tabule je odraz rovný
		uint th = h3(ivec3(ivec2(floor(cc)), d.seed + 9));
		vec3 tab = normalize(n + T * (float(th & 255u) / 255.0 - 0.5) * 0.022 + vec3(0.0, (float((th >> 8u) & 255u) / 255.0 - 0.5) * 0.014, 0.0));
		if (quality > 1 && dist < 2600.0) { mr = mirror(wp + n * 4.0, reflect(-V, tab), dist); mr.a *= 1.0 - smoothstep(1900.0, 2600.0, dist); }
		r.emi += glass * g * mr.rgb * mr.a;
		a = mix(a, g * (1.0 - mr.a), glass);
	} else r.metal = M.g;
	r.spec = 0.45;
	r.alb = a;
	r.n = nn;
	r.sun *= shade;
	// svítící cedule a výklady
	r.emi += A.rgb * M.a * (noc * svit * 3.2 + 0.25 * (1.0 - noc));
	// světlo ulice a nasvícení koruny věže
	vec3 Eg = glowE;
	if (noc > 0.0 && d.H > 90.0 && d.kind == 0) {
		float q = float(d.seed & 1023) / 1023.0;
		if (q < 0.42 && !office || q < 0.24) {
			float top = smoothstep(d.H * 0.80, d.H, h);
			vec3 fc = q < 0.10 ? vec3(1.0, 0.80, 0.55) : (q < 0.17 ? vec3(0.55, 0.75, 1.0) : (q < 0.20 ? vec3(1.0, 0.42, 0.62) : vec3(1.0, 0.92, 0.80)));
			Eg += fc * top * (0.6 + 1.7 * (1.0 - top)) * noc * svit * (office ? 0.14 : 0.42);
			r.emi += fc * top * top * (0.005 + 0.012 * glass) * noc * svit;
		}
	}
	// světelné linky na hranách a pod korunou
	if (noc > 0.0 && d.H > 85.0 && !ground && d.kind == 0) {
		float q = float((d.seed >> 3) & 1023) / 1023.0, lim = ny > 0.5 ? 0.10 : 0.34;
		if (q < lim) {
			float f = q / lim, pxm = dist * 0.0009 + 0.02;
			vec3 c = f < 0.35 ? vec3(1.0, 0.93, 0.80) : (f < 0.6 ? vec3(0.35, 0.65, 1.0) : (f < 0.8 ? 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + wtime * 0.25 + h * 0.012 + f * 60.0) : vec3(1.0, 0.62, 0.25)));
			float ed = min(abs(u) , abs(wall.x - u)) * bw, w = 0.16, k = 0.0;
			if (wall.y > 9.0) k = clamp((w + pxm - ed) / pxm, 0.0, 1.0) * min(1.0, w / pxm * 1.6);
			float tp = d.H - d.parap - h; k = max(k, clamp((w + pxm - abs(tp - 0.4)) / pxm, 0.0, 1.0) * min(1.0, w / pxm * 1.6));
			if (f > 0.5 && f < 0.75) k = max(k, step(fract(cell.y / 5.0), 0.2) * 0.35 * min(1.0, 0.8 / pxm) * smoothstep(0.35, 0.0, abs(fract(cell.y) - 0.1)));
			r.emi += c * k * 5.0 * noc * svit;
		}
	}
	r.emi += (a * (1.0 - r.metal) + r.metal * 0.03) * Eg / PI * M.b;
	return r;
}

// Vnitřní strana atiky, viditelná přes hranu střechy
Vysledek atika(vec3 wp, vec3 n, Dum d, float dist) {
	Vysledek r;
	r.alb = mix(vec3(0.24), fas_w[d.sty].rgb * d.tint, 0.5) * (0.7 + 0.4 * vnoise(vec2(dot(wp.xz, vec2(0.7, 0.7)), wp.y * 0.4)));
	r.rough = 0.9; r.metal = 0.0; r.spec = 0.3; r.n = n; r.ao = 0.75;
	r.sun = city_sun(wp, wp.xz + n.xz * 7.0, dist);
	r.emi = r.alb * street_light(wp.xz) * 0.012 * noc / PI;
	return r;
}

Vysledek strecha(vec3 wp, vec3 n, vec3 V, float dist, int k, vec3 tint, Dum d, int extra) {
	Vysledek r;
	vec2 q = wp.xz;
	float slope = 1.0;
	if (d.kind == 3 && n.y < 0.97) {
		// šikmá střecha: tašky a šindel po spádu
		vec2 g = normalize(n.xz + 1e-5);
		q = vec2(dot(wp.xz, vec2(-g.y, g.x)), dot(wp.xz, g) / max(n.y, 0.2));
		if (k == 0 || k == 1 || k == 2 || k == 6) k = 3;
	}
	vec4 a = texture(t_ra, vec3(q / 12.0, float(k))), t = texture(t_rn, vec3(q / 12.0, float(k)));
	vec3 base = a.rgb / max(roof_mean[k], 0.02);
	float big = vnoise(wp.xz / 9.0) * 0.5 + vnoise(wp.xz / 2.7) * 0.3 + vnoise(wp.xz / 31.0) * 0.2;
	r.alb = tint * mix(base, vec3(1.0), smoothstep(500.0, 2500.0, dist) * 0.6) * (0.72 + 0.56 * big);
	vec2 tn = (t.rg * 2.0 - 1.0) * (1.0 - smoothstep(250.0, 900.0, dist));
	vec3 T = normalize(cross(vec3(0.0, 0.0, 1.0), n)), Bn = cross(n, T);
	r.n = normalize(n + T * tn.x + Bn * tn.y);
	r.rough = clamp(a.a, 0.25, 1.0); r.metal = 0.0; r.spec = 0.35;
	r.ao = mix(1.0, canyon(wp, wp.xz, d.y0), 0.5);
	r.sun = city_sun(wp + vec3(0.0, 2.0, 0.0), wp.xz, dist);
	r.emi = r.alb * street_light(wp.xz) * (exp(-max(wp.y - d.y0, 0.0) / 14.0) * 0.35 + 0.006) * noc / PI;
	return r;
}
