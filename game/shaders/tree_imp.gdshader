shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#define TRANSLUCENCY 0.35
#include "terrain_common.gdshaderinc"
uniform sampler2D t_glow : source_color, hint_default_black, filter_linear, repeat_disable; // světlo ulic
uniform float noc = 0.0;
vec3 lamp_light(vec3 wp, float h) { vec3 g = sqrt(texture(t_glow, wp.xz / NEAR_SIZE + 0.5).rgb); return g * 7.0 * noc * exp(-h / 9.0); }

#include "tree_common.gdshaderinc"
#include "rany.gdshaderinc"
varying flat vec2 zlom; // výška lomu v metrech, ohoření
varying float vm; // výška nad zemí v metrech
varying flat float sir; // šířka obrázku stromu v metrech
#include "podzim.gdshaderinc"
varying flat vec4 lis;
#include "lit_light.gdshaderinc"
uniform sampler2D t_a : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D t_n : filter_linear_mipmap, repeat_disable;
uniform float snowy = 0.0;
uniform vec3 cam_pos;
uniform vec3 cam_pos2;
uniform float sh_dist = 420.0;
uniform vec4 dal[2];            // konec prvního dílu stínů: rovina napříč záběrem
uniform vec4 zaber[10];         // roviny záběru obou hráčů, normály ven
uniform float bez_blizko = 0.0; // 1 = v dosahu nejjemnějšího dílu stínů není země ani koruna
/// Může stín stromu dopadnout do záběru? Strom se posouvá po směru světla; když je za rovinou a ještě se vzdaluje, nemůže.
bool stin_vidi(vec3 c, float r, bool blizko) {
	bool a = true, b = true;
	if (blizko) {
		a = !(dot(dal[0].xyz, c) - dal[0].w > r && dot(dal[0].xyz, sun_dir) <= 0.0);
		b = !(dot(dal[1].xyz, c) - dal[1].w > r && dot(dal[1].xyz, sun_dir) <= 0.0);
	}
	for (int i = 0; i < 5; i++) {
		if (dot(zaber[i].xyz, c) - zaber[i].w > r && dot(zaber[i].xyz, sun_dir) <= 0.0) a = false;
		if (dot(zaber[i + 5].xyz, c) - zaber[i + 5].w > r && dot(zaber[i + 5].xyz, sun_dir) <= 0.0) b = false;
	}
	return a || b;
}
uniform vec4 dist = vec4(200.0, 1200.0, 3200.0, 0.0); // síť, plná hustota, konec
uniform int stride = 1;
uniform int side = 64; // míst na stranu dlaždice
uniform vec4 view_xy[18];   // x0, y0, šířka, výška výřezu v uv
uniform vec4 view_sz[18];   // šířka m, výška m, pivot v
uniform vec4 species[6];    // relativní zastoupení po výšce: podíl, výška m, min. nadm. výška, max. nadm. výška
uniform float tree_line = 1750.0;
uniform float bright = 1.0;
uniform vec3 amb_col = vec3(0.0); // prosvítání oblohy korunou
uniform float vscale = 1.0; // převýšení terénu
varying flat vec4 uv_a;
varying flat vec4 uv_b;
varying vec2 q;
varying flat float mixk;
varying flat vec2 rot;
varying flat float tint;
varying float hgt;
varying flat float vdist;
varying vec3 wpos;
varying vec4 ml;
varying flat float seam;
varying float csh; // stín mraků je proti stromu obrovský, stačí ve vrcholech
void vertex() {
	lis = vec4(0.0);
	zlom = vec2(99.0, 0.0);
	vm = 0.0;
	sir = 8.0;
	// dlaždice nemá žádné vrcholy, jen pořadová čísla: místo v mřížce a roh čtverce
	int nr = VERTEX_ID >> 2, corner = VERTEX_ID & 3;
	vec2 uv0 = vec2(corner == 1 || corner == 2 ? 1.0 : 0.0, corner > 1 ? 1.0 : 0.0);
	ivec2 cell = ivec2(nr % side, nr / side) * stride + ivec2(round((MODEL_MATRIX[3].xz + NEAR_SIZE * 0.5) / CELL));
	uint h = th(uint(cell.x), uint(cell.y));
	uint h2 = th(uint(cell.y) + 9176u, uint(cell.x) + 311u);
	vec2 p = (vec2(cell) + 0.5 + (vec2(tf(h, 0u), tf(h, 8u)) - 0.5) * 0.9) * CELL - NEAR_SIZE * 0.5;
	float d = texelFetch(t_masks, ivec2((p / NEAR_SIZE + 0.5) * vec2(textureSize(t_masks, 0))), 0).r;
	bool ok = tf(h, 16u) < d * (2.0 - d) * 1.22 - 0.03;
	if (ok && pokacu > 0 && porazen(p)) ok = false;
	vec3 base = vec3(p.x, 0.0, p.y);
	vec3 wp = vec3(0.0);
	if (ok) {
		base.y = height_lin(p);
		if (rany_on) {
			zlom = rany_strom(p, tf(h2, 0u));
			if (zlom.x <= 0.0) ok = false;
			base.y += rany_h(p);
		}
		// od 38° les řídne, nad 46° neroste
		if (ok && svah(p, height_lin(p)) > 0.78 + 0.26 * tf(h2, 16u)) ok = false;
	}
	if (ok) {
		// strom celý mimo záběr (nebo mimo tuto vrstvu stínů) se dál nepočítá
		vec4 c = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(base + vec3(0.0, 20.0, 0.0), 1.0));
		vec2 m = 34.0 * (abs(vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1])) + abs(PROJECTION_MATRIX[2][3]));
		if (abs(c.x) > c.w + m.x || abs(c.y) > c.w + m.y) ok = false;
	}
	if (ok && IN_SHADOW_PASS && bez_blizko > -0.5) {
		// stromy, jejichž stín nikde není vidět: nemají na co ho vrhat, míří mimo záběr, nebo stojí celé ve stínu hor
		bool blizko = abs(PROJECTION_MATRIX[0][0]) > 0.01;
		if (bez_blizko > 0.5 && blizko) ok = false;
		else if (!stin_vidi(base + vec3(0.0, 16.0, 0.0), 26.0, blizko)) ok = false;
		else if (sun_vis(base + vec3(0.0, 42.0, 0.0)) <= 0.0) ok = false;
	}
	if (ok) {
		vdist = min(distance(base, cam_pos), distance(base, cam_pos2));
		float hs = tf(h2, 0u);
		bool keep = ((cell.x | cell.y) & 1) == 0;
		float thr = dist.x * (0.9 + 0.2 * hs);
		float s = 1.0;
		if (stride == 1) {
			// řídnutí s odstupem: zbylé stromy se zvětší
			float k = smoothstep(dist.y * 0.72, dist.y * 0.97, vdist + (hs - 0.5) * dist.y * 0.12);
			s = keep ? mix(1.0, 1.55, k) : 1.0 - k;
		} else s = 1.55;
		s *= 1.0 - smoothstep(dist.z * 0.80, dist.z * 0.98, vdist + (hs - 0.5) * dist.z * 0.15);
		seam = IN_SHADOW_PASS ? 0.0 : thr;
		if (vdist < thr * 0.92 && !IN_SHADOW_PASS) s = 0.0;
		// stíny se kreslí do sh_dist; vzdálenější strom do nich dosáhne jen délkou svého stínu
		if (IN_SHADOW_PASS && vdist > sh_dist + 20.0 + 32.0 * length(sun_dir.xz) / max(sun_dir.y, 0.08)) s = 0.0;
		if (s > 0.05) {
			// druh podle nadmořské výšky
			float r = tf(h2, 8u), acc = 0.0; int sp = 0;
			float al = base.y + (tf(h2, 16u) - 0.5) * 160.0;
			float tot = 0.0;
			for (int i = 0; i < 6; i++) tot += (al > species[i].z && al < species[i].w) ? species[i].x : 0.0;
			for (int i = 0; i < 6; i++) {
				float w = (al > species[i].z && al < species[i].w) ? species[i].x : 0.0;
				acc += w; sp = w > 0.0 ? i : sp;
				if (r * tot <= acc && w > 0.0) break;
			}
			float grow = (0.50 + 0.62 * tf(h, 24u)) * mix(1.0, 0.5, smoothstep(tree_line - 350.0, tree_line + 50.0, base.y)) * mix(0.75, 1.0, d);
			vec3 v = IN_SHADOW_PASS ? sun_dir : normalize(CAMERA_POSITION_WORLD - (base + vec3(0.0, 10.0, 0.0)));
			float el = asin(clamp(v.y, -1.0, 1.0)) + (hs - 0.5) * 0.14;
			int e = el < 0.43 ? 0 : (el < 1.05 ? 1 : 2);
			float ee = e == 0 ? 0.1745 : (e == 1 ? 0.698 : 1.396);
			float az = atan(v.x, v.z);
			float yaw = tf(h2, 24u) * TAU;
			float f = fract((az - yaw) / TAU) * 8.0;
			int k0 = int(floor(f)); float fr = f - float(k0);
			mixk = smoothstep(0.4, 0.6, fr);
			int id = sp * 3 + e;
			vec4 a = view_xy[id];
			int kb = (k0 + 1) % 8;
			uv_a = vec4(a.x + a.z * float(k0), a.y, a.zw);
			uv_b = vec4(a.x + a.z * float(kb), a.y, a.zw);
			vec3 n = vec3(sin(az) * cos(ee), sin(ee), cos(az) * cos(ee));
			vec3 rt = vec3(cos(az), 0.0, -sin(az));
			vec3 up = cross(n, rt);
			q = uv0;
			vec4 z = view_sz[id];
			float S = grow * s;
			if (e == 2 && zlom.x < 90.0) S *= 0.45; // shora zbyl z koruny jen střed
			float wide = stride == 1 ? 1.0 : 1.0;
			wp = base + (rt * (uv0.x - 0.5) * z.x * wide + up * ((1.0 - uv0.y) - z.z) * z.y) * S;
			wp.y -= 0.35 + vdist * 0.0006;
			vm = e == 2 ? 0.0 : wp.y - base.y;
			sir = e == 2 ? 0.0 : z.x * S;
			hgt = clamp((wp.y - base.y) / (z.y * S * 0.9), 0.0, 1.0);
			rot = vec2(cos(yaw), sin(yaw));
			tint = tf(h2, 4u);
			lis = jesen(sp, tf(h2, 12u), tint);
		} else ok = false;
	}
	wpos = wp;
	ml = ok && !IN_SHADOW_PASS ? mountain_light(wp, vec3(0.0, 1.0, 0.0)) : vec4(0.0);
	VERTEX = ok ? wp - MODEL_MATRIX[3].xyz : vec3(0.0); // dílce jsou jen posunuté
	csh = ok && !IN_SHADOW_PASS ? cloud_shadow(wp) : 1.0;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	float ign = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (vdist < seam * 1.08 && fract(52.9829189 * fract(dot(FRAGCOORD.xy + 17.0, vec2(0.06711056, 0.00583715)))) >= smoothstep(0.92, 1.08, vdist / seam)) discard;
	vec4 r = ign < mixk ? uv_b : uv_a;
	vec2 uv = r.xy + clamp(q, 0.004, 0.996) * r.zw;
	vec2 gx = dFdx(q) * r.zw * 0.7, gy = dFdy(q) * r.zw * 0.7;
	vec4 a = textureGrad(t_a, uv, gx, gy);
	float mip = max(0.5 * log2(max(dot(gx, gx), dot(gy, gy)) * 4096.0 * 4096.0 + 1e-6), 0.0);
	float al = a.a * (1.0 + mip * 0.22);
	if (al < 0.5) discard;
	if (zlom.x < 90.0 || zlom.y > 0.02) {
		if (!rany_torzo(vec2((q.x - 0.5) * sir, vm), zlom, vdist * 0.0011)) discard;
	}
	vec4 n = textureGrad(t_n, uv, gx, gy);
	vec3 t = normalize(n.rgb * 2.0 - 1.0);
	t = vec3(t.x * rot.x + t.z * rot.y, t.y, -t.x * rot.y + t.z * rot.x);
	if (!FRONT_FACING) {}
	if (lis.a > 0.0) a.rgb = obarvi(a.rgb, lis);
	a.rgb = mix(a.rgb, vec3(0.012, 0.010, 0.009), zlom.y * 0.92);
	a.rgb = mix(a.rgb, vec3(0.60, 0.65, 0.71), snowy * (1.0 - zlom.y) * 0.38 * smoothstep(0.10, 0.65, t.y) * n.a);
	NORMAL = normalize((VIEW_MATRIX * vec4(t, 0.0)).xyz);
	float self_ = mix(0.42, 1.0, smoothstep(0.05, 0.75, hgt));
	ALBEDO = a.rgb * bright * mix(0.5, 1.15, n.a) * mix(vec3(0.80, 0.86, 0.85), vec3(1.16, 1.08, 0.92), tint);
	ROUGHNESS = 0.92;
	SPECULAR = 0.1;
	AO = mix(0.45, 1.0, n.a) * mix(0.85, 1.0, self_) * mix(0.50, 1.0, ml.w) * 1.15;
	EMISSION = ALBEDO * (ml.rgb * mix(0.5, 1.0, n.a) + amb_col * 0.75 * n.a * mix(0.5, 1.0, ml.w));
	if (noc > 0.0) EMISSION += ALBEDO * lamp_light(wpos, hgt * 9.0) * 0.32;
	v_sun = sun_vis(wpos) * csh * mix(0.55, 1.0, n.a) * self_;
}
