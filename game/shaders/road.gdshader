shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, diffuse_lambert, specular_schlick_ggx;
// Silnice, chodníky, tratě a mosty. Provoz, který už nemá vlastní modely, se kreslí přímo do vozovky, v noci jako světla.
#include "city_common.gdshaderinc"
#include "lit_light.gdshaderinc"
#include "rain.gdshaderinc"
uniform sampler2D t_rec : filter_nearest, repeat_disable;
uniform sampler2DArray t_det_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray t_det_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float cars_from = 260.0; // odkud se auta kreslí jen do vozovky
uniform float wet = 0.0;
uniform float ny = 1.0;
varying flat uvec4 v_a;
varying flat uvec4 v_b;
varying flat uint v_kind;
varying flat uint v_flag;
varying flat vec2 road_axis;
varying vec2 road_side;
varying vec3 wpos;
varying vec3 wnor;
varying vec2 st;      // podél, napříč [m]
varying flat float hw;
varying flat float len;
varying float edge_y;

uvec4 rec(int i) { ivec2 s = textureSize(t_rec, 0); return uvec4(round(texelFetch(t_rec, ivec2(i % s.x, i / s.x), 0) * 65535.0)); }
#include "traffic.gdshaderinc"

void vertex() {
	int nr = int(round(MODEL_MATRIX[3].y)) + (VERTEX_ID >> 2), c = VERTEX_ID & 3;
	uvec4 A = rec(nr * 4), B = rec(nr * 4 + 1), C = rec(nr * 4 + 2), D = rec(nr * 4 + 3);
	v_kind = B.w & 255u; v_flag = B.w >> 8u;
	vec2 o = MODEL_MATRIX[3].xz - TPAD;
	float K = TSPAN / 65535.0, Y = 1000.0 / 65535.0;
	vec2 a = vec2(A.xy) * K + o, b = vec2(A.zw) * K + o;
	road_axis = normalize(b - a + vec2(1e-5, 0.0));
	road_side = vec2(-road_axis.y, road_axis.x);
	bool e = (c & 1) == 1, up = c > 1;
	hw = float(B.z) / 100.0; len = float(C.z) / 10.0;
	v_a = C; v_b = D;
	vec3 p = vec3(0.0), n = vec3(0.0, 1.0, 0.0);
	float lift = 0.0;
	edge_y = 0.0;
	if (v_kind == 1u) {
		// bok mostu nebo opěrná zeď
		vec2 q = e ? b : a;
		float yt = float(e ? B.y : B.x) * Y - 20.0, yb = float(e ? C.y : C.x) * Y - 20.0;
		p = vec3(q.x, up ? yt : yb, q.y);
		vec2 d = normalize(b - a + 1e-5);
		n = vec3(-d.y, 0.0, d.x);
		st = vec2(dot(q, d), p.y); edge_y = yt;
	} else if (v_kind == 5u) {
		// pilíř: dvě zkřížené desky
		float an = float(C.x) / 65535.0 * TAU, w = clamp(hw * 0.75, 1.2, 9.0);
		vec2 t = vec2(cos(an), sin(an));
		p = vec3(a.x, (up ? float(B.x) : float(B.y)) * Y - 20.0, a.y);
		p.xz += t * (e ? w : -w) * (up ? 1.0 : 0.62);
		n = vec3(-t.y, 0.0, t.x);
		st = vec2(e ? w : -w, p.y);
	} else {
		vec2 q; float y; vec2 lat;
		if (v_kind == 2u) {
			float r = hw * 1.42;
			q = a + vec2(e ? r : -r, up ? r : -r); y = float(B.x) * Y - 20.0; st = vec2(e ? r : -r, up ? r : -r); lift = 0.03;
		} else {
			float an = float(e ? D.y : D.x) / 65535.0 * TAU;
			lat = vec2(cos(an), sin(an));
			road_side = lat;
			q = e ? b : a; float sg = up ? 1.0 : -1.0;
			q += lat * hw * sg; y = float(e ? B.y : B.x) * Y - 20.0;
			st = vec2(float(e ? C.y : C.x) / 10.0, hw * sg);
			lift = v_kind == 3u ? -0.10 : (v_kind == 4u ? 0.06 : (hw > 6.0 ? 0.02 : 0.0));
		}
		if ((v_flag & 4u) == 0u) y = height_lin(q);
		p = vec3(q.x, y + 0.16 + lift, q.y);
	}
	wpos = p; wnor = n;
	vec3 v = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	// vozovka leží na zemi: s odstupem se přitáhne ke kameře, aby se neprala s hrubší sítí terénu
	if (!IN_SHADOW_PASS && v_kind != 1u && v_kind != 5u && (v_flag & 4u) == 0u) { float d = length(v); v *= 1.0 - min((0.05 + d * 0.0032 + d * d * 1.2e-6) / d, 0.05) * (v_kind == 3u ? 0.8 : 1.0); }
	VERTEX = v;
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
}

float line(float d, float w, float px) { return clamp((w * 0.5 + px * 0.5 - abs(d)) / px, 0.0, 1.0) * min(1.0, w / px + 0.15); }

void fragment() {
	vec3 V = normalize(CAMERA_POSITION_WORLD - wpos);
	float dist = distance(CAMERA_POSITION_WORLD, wpos);
	vec3 n = normalize(wnor);
	if (dot(n, V) < 0.0) n = -n;
	float px = max(length(vec2(dFdx(st.y), dFdy(st.y))), 0.002), ps = max(length(vec2(dFdx(st.x), dFdy(st.x))), 0.002);
	vec3 a = vec3(0.1); float rough = 0.85, ao = 1.0;
	vec3 emi = vec3(0.0);
	vec3 Eg = street_light(wpos.xz) * noc;
	bool under = v_kind != 1u && v_kind != 5u && CAMERA_POSITION_WORLD.y < wpos.y - 0.3 && (v_flag & 4u) != 0u;
	float ns = vnoise(wpos.xz * 0.6) * 0.5 + vnoise(wpos.xz * 0.11) * 0.5;
	if (v_kind == 1u || v_kind == 5u || under) {
		// beton mostů
		float s = vnoise(vec2(st.x * 0.8, st.y * 0.12)) * 0.6 + vnoise(st * 0.3) * 0.4;
		a = mix(vec3(0.34, 0.33, 0.31), vec3(0.42, 0.38, 0.32), 1.0 - ny) * (0.62 + 0.6 * s);
		if (v_kind == 1u) { float k = edge_y - wpos.y; a *= mix(1.15, 0.8, smoothstep(0.85, 0.95, k)); a *= 1.0 - 0.45 * smoothstep(0.03, 0.0, abs(k - 0.95) - 0.02); }
		if (under) { ao = 0.45; Eg *= 0.5; }
	} else if (v_kind == 3u) {
		// chodník: dlaždice, obrubník, prošlapání
		float d = hw - abs(st.y);
		vec2 q = vec2(st.x, st.y) / 1.5;
		float g = max(line(fract(q.x) - 0.5, 0.02, ps / 1.5), line(fract(q.y) - 0.5, 0.02, px / 1.5));
		a = mix(vec3(0.33, 0.32, 0.30), vec3(0.46, 0.41, 0.33), 1.0 - ny) * (0.7 + 0.55 * ns) * (1.0 - 0.35 * g);
		a *= 0.85 + 0.3 * hash12(floor(q + 0.5));
	} else if (v_kind == 4u) {
		// kolej: štěrk, pražce, lesklé kolejnice
		float tr = hw > 3.5 ? abs(abs(st.y) - 2.0) : abs(st.y);
		a = vec3(0.19, 0.165, 0.145) * (0.6 + 0.8 * ns);
		float sl = step(tr, 1.3) * line(fract(st.x / 0.62) * 0.62 - 0.31, 0.26, ps);
		a = mix(a, vec3(0.13, 0.10, 0.08), sl * (1.0 - smoothstep(0.3, 1.0, ps)));
		float rl = line(tr - 0.72, 0.075, px);
		a = mix(a, vec3(0.42, 0.40, 0.38), rl); rough = mix(0.95, 0.35, rl);
		Eg *= 0.6;
	} else {
		// asfalt
		vec4 t = texture(t_det_a, vec3(wpos.xz / 5.0, 6.0));
		float tone = 0.75 + 0.5 * vnoise(vec2(st.x * 0.05, st.y * 0.6) + float(v_a.w & 1023u)) ;
		a = mix(vec3(0.075, 0.075, 0.078), vec3(0.115, 0.112, 0.108), 1.0 - ny) * tone * mix(1.0, 0.6 + 0.8 * t.g / 0.5, 0.35);
		rough = 0.82;
		if (v_kind == 0u) {
			float sa = float(v_b.z & 255u) / 10.0 + 1.5, sb = len - float(v_b.z >> 8u) / 10.0 - 1.5; // kraje křižovatek
			float inn = smoothstep(sa, sa + 0.4, st.x) * smoothstep(sb, sb - 0.4, st.x);
			float lanes = float(v_b.w & 15u);
			bool one = (v_flag & 1u) != 0u, mot = (v_flag & 2u) != 0u, park = (v_flag & 32u) != 0u;
			float drive = hw - (park ? 2.2 : (mot ? 1.2 : 0.5));
			float y = st.y;
			float mk = 0.0, yel = 0.0;
			float worn = 0.55 + 0.45 * vnoise(wpos.xz * 1.3);
			if (lanes >= 1.0 && hw > 3.0) {
				float tot = one ? lanes : lanes * 2.0, lw = 2.0 * drive / tot;
				float k = (y + drive) / lw, f = (fract(k + 0.5) - 0.5) * lw, id = floor(k + 0.5);
				bool mid = !one && abs(id - lanes) < 0.5, side = id < 0.5 || id > tot - 0.5;
				float per = mot ? 12.0 : 9.0, on = smoothstep(0.0, 0.1, fract(st.x / per) - 0.68);
				on = mix(on, 0.3, smoothstep(0.25, 0.7, ps / per * 3.0));
				if (mid) { float l = line(abs(y) - 0.16, 0.13, px); if (ny > 0.5) yel = l; else mk = l; }
				else if (side) mk = (mot || !park) ? line(f, 0.13, px) * (mot ? 1.0 : 0.35) : 0.0;
				else mk = line(f, 0.13, px) * on;
			}
			mk *= inn; yel *= inn;
			// přechody a stopčáry
			if (!mot && hw > 3.6 && (ny > 0.5 || uf(v_a.w + 11u) < 0.45)) {
				float da = st.x - sa, db = sb - st.x, d = float(v_b.z & 255u) > 0.0 && da > -4.2 ? da : 99.0, d2 = float(v_b.z >> 8u) > 0.0 ? db : 99.0;
				float m = min(d < -4.2 ? 99.0 : d, d2 < -4.2 ? 99.0 : d2);
				float zb = smoothstep(-3.7, -3.6, m) * smoothstep(-0.6, -0.7, m) * smoothstep(hw - 0.4, hw - 0.5, abs(y));
				float bars = mix(step(0.5, fract(y / 1.2)), 0.5, smoothstep(0.2, 0.9, px));
				mk = max(mk, zb * bars);
				if (m > 0.4 && m < 1.0 && abs(y) < hw - 0.6) mk = max(mk, 1.0);
			}
			// místa u obrubníku a olejové stopy v jízdních pruzích
			a *= 1.0 - 0.18 * smoothstep(0.5, 0.0, abs(fract((y + drive) / 3.3) - 0.5)) * float(hw > 3.0);
			a = mix(a, vec3(0.62, 0.61, 0.58), mk * worn * 0.85);
			a = mix(a, vec3(0.60, 0.40, 0.05), yel * worn * 0.85);
			// provoz
			float cf = smoothstep(cars_from * 0.86, cars_from, dist);
			Provoz pr = provoz(st.x, y, hw, len, v_a.w, lanes, float(v_b.w >> 4u), one, mot, park, px, ps, V);
			if (cf > 0.0) {
				a = mix(a, pr.col, pr.cov * cf); rough = mix(rough, 0.35, pr.cov * cf);
				emi += pr.light * cf * noc * svit;
			}
			emi += pr.beam * noc * svit * a;
		}
		// louže a mokro
	}
	float film = 0.0;
	if (wet > 0.0 && !under && (v_kind == 0u || v_kind == 2u || v_kind == 3u)) {
		film = wet * mix(0.42, 1.0, smoothstep(0.25, 0.70, ns));
		a *= 1.0 - 0.42 * wet;
		rough = mix(rough, mix(0.32, 0.09, film), wet);
		vec2 ripple = rain_rings(wpos.xz, wtime, dist) * film;
		n = normalize(n + vec3(ripple.x, 0.0, ripple.y));
	}
	// jednotlivé kužely lamp na zemi
	if (noc > 0.0 && (v_kind == 0u || v_kind == 3u)) {
		float sp = (v_flag & 2u) != 0u ? 45.0 : (ny > 0.5 ? 34.0 : 38.0), i = floor(st.x / sp), sg = mod(i, 2.0) > 0.5 ? 1.0 : -1.0;
		float rh = v_kind == 0u ? hw : hw - (ny > 0.5 ? 4.2 : 2.8);
		vec2 d = vec2((fract(st.x / sp) - 0.5) * sp, st.y - sg * (rh - 1.0));
		float pool = 1.0 / pow(1.0 + dot(d, d) / 60.0, 2.0);
		float highway = (v_flag & 2u) != 0u ? 1.0 : 0.0;
		vec3 tint = mix(vec3(1.18, 0.97, 0.74), vec3(1.38, 0.90, 0.55), highway);
		Eg *= tint * mix(0.53 + 3.1 * pool, 1.12, smoothstep(6.0, 16.0, ps));
		// Průsečík odraženého paprsku s rovinou svítidel osm metrů nad vozovkou.
		if (film > 0.0 && dist < 550.0) {
			vec3 ray = reflect(-V, n);
			vec2 delta = ray.xz * (8.0 / max(ray.y, 0.12));
			vec2 hit = st + vec2(dot(delta, road_axis), dot(delta, road_side));
			float side = mod(floor(hit.x / sp), 2.0) > 0.5 ? 1.0 : -1.0;
			vec2 miss = vec2((fract(hit.x / sp) - 0.5) * sp, hit.y - side * (rh - 1.0));
			vec2 axis = normalize(hit - st + vec2(0.0001));
			float along = dot(miss, axis);
			float across = dot(miss, vec2(-axis.y, axis.x));
			float width = 0.48 + 0.055 * length(delta) + min(px, 1.0);
			float glint = exp(-(across * across + 0.075 * along * along) / (width * width));
			float fade = (1.0 - smoothstep(220.0, 550.0, dist)) * smoothstep(0.02, 0.15, ray.y);
			emi += Eg * glint * film * fade * (0.25 + 0.68 * (1.0 - ray.y));
		}
		// Z výšky se jednotlivé lampy spojí do pásu podél hlavních tahů.
		if (!under && v_kind == 0u) {
			float far_lamps = smoothstep(500.0, 2600.0, dist);
			emi += Eg * far_lamps * (0.034 + 0.036 * highway);
		}
	}
	emi += a * Eg / PI;
	ALBEDO = a; ROUGHNESS = rough; METALLIC = 0.0; SPECULAR = 0.4;
	EMISSION = emi;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec2 at = wpos.xz;
	AO = ao * mix(1.0, canyon(wpos, at, wpos.y - 1.0), 0.85);
	v_sun = city_sun(wpos + vec3(0.0, 1.0, 0.0), at, dist) * (under ? 0.0 : 1.0);
}
