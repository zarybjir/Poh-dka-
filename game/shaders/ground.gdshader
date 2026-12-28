shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Balvany a keře na zemi kolem kamery. Poloha se počítá na GPU a keře sedí na skvrnách, které kreslí terén.
#include "terrain_common.gdshaderinc"
#include "rany.gdshaderinc"
#include "lit_light.gdshaderinc"
uniform bool shrub = false;
uniform sampler2D t_a : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D t_n : filter_linear_mipmap, repeat_disable;
uniform sampler2D t_albedo : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D t_normal : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray t_sk_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // tytéž snímky skály jako na stěnách
uniform sampler2DArray t_sk_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sk_mean[2];
uniform vec3 cam_pos;
uniform float cell = 9.0;
uniform float range_ = 280.0;
uniform float vscale = 1.0;
uniform float winter = 0.0;
uniform float podzim = 0.0;
uniform vec4 draha = vec4(0.0); // letiště: střed a směr dráhy
uniform vec2 draha_r = vec2(0.0); // polovina délky a šířky bez kamení a keřů
uniform float snow_line = 2700.0;
uniform float rock_own = 0.0;
uniform vec3 rock_tint = vec3(1.0);
uniform vec3 amb_col = vec3(0.0);
uniform vec4 view_xy[3]; // výřezy koruny ve třech úhlech pohledu
varying flat vec4 uvr;
varying flat vec3 tone;
varying flat vec2 rot;
varying flat float snowy;
varying vec2 q;
varying vec3 wpos;
varying float hgt;
varying vec3 obl; // oblá normála balvanu
varying vec4 ml;

vec3 rock_col(vec3 a) {
	float l = dot(a, vec3(0.3, 0.6, 0.1));
	vec3 g = l * rock_tint;
	if (rock_own < 0.5) return g;
	return mix(g, vec3(a.r, min(a.g, a.r * 0.86), min(a.b, a.r * 0.76)), smoothstep(-0.02, 0.10, (a.r - a.g) / max(l, 0.01)));
}
void vertex() {
	vec2 i = floor(cam_pos.xz / cell) + round(VERTEX.xz);
	vec3 shape = NORMAL;
	vec2 h = hash22(i + 31.7), h2 = hash22(i + 7.1);
	float hd = hash12(i + 3.3);
	float r = shrub ? mix(0.12, 0.38, min(h.x * h.x + 0.15 * h.y, 1.0)) : 0.25;
	vec2 p = (i + 0.5 + (h2 - 0.5) * (0.98 - 2.0 * r)) * cell;
	bool ok = max(abs(p.x), abs(p.y)) < 11500.0;
	vec2 uv = p / NEAR_SIZE + 0.5;
	vec4 mk = ok ? textureLod(t_masks, uv, 0.0) : vec4(0.0);
	ok = ok && mk.b < 0.40 && mk.a < 0.42;
	vec2 dq = p - draha.xy;
	ok = ok && !(abs(dot(dq, draha.zw)) < draha_r.x && abs(dot(dq, vec2(-draha.w, draha.z))) < draha_r.y);
	float d = distance(p, cam_pos.xz);
	float s = 1.0 - smoothstep(range_ * 0.72, range_ * 0.97, d);
	ok = ok && s > 0.02 && (shrub || hd < 0.56); // hustší balvany nikde nejsou, prázdná buňka se dál nepočítá
	vec3 wp = vec3(0.0);
	q = UV;
	if (ok) {
		vec3 al = textureLod(t_albedo, uv, 0.0).rgb;
		vec2 nn = textureLod(t_normal, uv, 0.0).rg * 2.0 - 1.0;
		float ny = sqrt(max(0.02, 1.0 - dot(nn, nn)));
		float ny_v = ny; // sklon, jaký je ve hře vidět
		ny = ny * vscale / sqrt(dot(nn, nn) + ny * ny * vscale * vscale);
		float lum = dot(al, vec3(0.3, 0.6, 0.1));
		float green = ((al.g - al.r) + (al.g - al.b) * 0.25) / max(lum, 0.01);
		float veg = smoothstep(0.08, 0.30, green) * smoothstep(0.62, 0.78, ny);
		float forest = mk.r * smoothstep(0.68, 0.79, ny_v);
		float y = height_lin(p) + rany_h(p);
		float rq = rany_blizko(p);
		snowy = max(winter, smoothstep(-60.0, 120.0, y - snow_line));
		vec3 base = vec3(p.x, y, p.y);
		if (shrub) {
			float bd = (1.0 - forest) * (1.0 - snowy) * smoothstep(0.70, 0.80, ny_v);
			bd *= rock_own > 0.5 ? smoothstep(0.66, 0.80, ny) * (0.25 + 0.6 * vnoise(p / 95.0)) : veg * (1.0 - forest) * smoothstep(0.50, 0.72, vnoise(p / 120.0) * 0.7 + vnoise(p / 37.0) * 0.3) * 0.6;
			ok = hd < bd && rq > 2.3;
			vec3 v = IN_SHADOW_PASS ? sun_dir : normalize(cam_pos - base);
			float el = asin(clamp(v.y, -1.0, 1.0)), az = atan(v.x, v.z);
			int e = el < 0.43 ? 0 : (el < 1.05 ? 1 : 2);
			float ee = e == 0 ? 0.1745 : (e == 1 ? 0.698 : 1.396);
			vec3 n = vec3(sin(az) * cos(ee), sin(ee), cos(az) * cos(ee));
			vec3 rt = vec3(cos(az), 0.0, -sin(az)), up = cross(n, rt);
			float W = r * cell * 2.3 * s, H = W * (e == 2 ? 1.0 : mix(0.62, 0.85, h2.x));
			vec4 a = view_xy[e];
			float k = floor(h.y * 7.99);
			// z výřezu stromu se bere jen koruna, kmen zůstává pod zemí
			uvr = vec4(a.x + a.z * k, a.y + a.w * (e == 2 ? 0.0 : 0.04), a.z, a.w * (e == 2 ? 1.0 : 0.62));
			wp = base + rt * (UV.x - 0.5) * W + up * ((1.0 - UV.y) - (e == 2 ? 0.5 : 0.12)) * H;
			if (e == 2) wp.y += W * 0.25;
			hgt = e == 2 ? 0.8 : 1.0 - UV.y;
			float yaw = az - k * TAU / 8.0;
			rot = vec2(cos(yaw), sin(yaw));
			tone = (rock_own > 0.5 ? vec3(1.12, 1.0, 0.66) : vec3(0.95, 1.0, 0.85)) * (0.75 + 0.5 * h2.y);
		} else {
			// suť a skalní plotny jich mají víc, louka jen občas; drží se v shlucích
			float bare = 1.0 - veg;
			float cl = smoothstep(0.42, 0.78, vnoise(p / 64.0) * 0.65 + vnoise(p / 23.0 + 4.0) * 0.35);
			float dn = mix(0.05, 0.26, bare) * (0.25 + 1.9 * cl) * smoothstep(0.74, 0.88, ny_v) * (1.0 - forest); // na prudším svahu by se kámen neudržel
			ok = hd < dn && rq > 1.05;
			float sz = (0.45 + 2.9 * pow(h.x, 4.0) + 0.55 * h.y) * mix(0.8, 1.1, bare) * s;
			vec3 v = shape;
			vec3 sd = vec3(h, h2.x) * 40.0;
			float b = sin(dot(v, vec3(2.7, 1.9, 3.1)) + sd.x) * 0.20 + sin(dot(v, vec3(-3.9, 4.4, 2.3)) + sd.y) * 0.13 + sin(dot(v, vec3(6.3, -5.2, 7.7)) + sd.z) * 0.06;
			v *= 0.9 + b;
			// ploché lomové plochy
			vec3 cn = normalize(vec3(h.y - 0.5, 0.55, h2.x - 0.5));
			v -= cn * max(dot(v, cn) - 0.52, 0.0);
			vec3 cm = normalize(vec3(h2.y - 0.5, 0.15, h.x - 0.4));
			v -= cm * max(dot(v, cm) - 0.60, 0.0);
			vec3 co = normalize(vec3(0.5 - h2.y, 0.25 + 0.5 * h.x, h2.x - 0.3));
			v -= co * max(dot(v, co) - 0.66, 0.0);
			// hrubé hrany a pukliny podle výšky ze snímku skály; na dálku je síť příliš hrubá a tvar zůstane hladký
			float jm = 1.0 - smoothstep(130.0, 220.0, d);
			if (jm > 0.0) {
				vec3 sw = abs(shape) * shape * shape;
				sw = abs(sw) / (abs(sw.x) + abs(sw.y) + abs(sw.z));
				vec3 so = shape * 0.17 + sd * 0.37;
				float vy = sw.x * textureLod(t_sk_a, vec3(so.zy, 1.0), 6.0).a + sw.y * textureLod(t_sk_a, vec3(so.xz, 1.0), 6.0).a + sw.z * textureLod(t_sk_a, vec3(so.xy, 1.0), 6.0).a;
				v *= 1.0 + (vy - 0.5) * 0.55 * jm;
			}
			v *= vec3(1.0 + 0.5 * h2.x, 0.62 + 0.45 * h2.y, 1.0);
			float a = h.y * TAU;
			v.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * v.xz;
			obl = normalize(v / vec3(1.2, 0.7, 1.0) + vec3(0.0, 0.15, 0.0));
			wp = base + v * sz + vec3(0.0, sz * 0.18, 0.0);
			hgt = clamp(v.y * 0.7 + 0.5, 0.0, 1.0);
			vec3 rc = rock_col(al);
			float rl = dot(rc, vec3(0.3, 0.6, 0.1));
			tone = rc * clamp(0.17 / max(rl, 0.02), 0.8, 2.2) * (0.72 + 0.5 * h2.y);
			uvr = vec4(sd, sz);
			rot = vec2(0.0);
		}
	}
	wpos = wp;
	if (shrub || !ok) obl = vec3(0.0, 1.0, 0.0);
	ml = ok && !IN_SHADOW_PASS ? mountain_light(wp, vec3(0.0, 1.0, 0.0)) : vec4(0.0);
	VERTEX = ok ? wp : vec3(0.0);
	NORMAL = shape;
}
void fragment() {
	vec3 n;
	vec3 a;
	float occ = mix(0.45, 1.0, hgt);
	if (shrub) {
		vec2 uv = uvr.xy + clamp(q, 0.004, 0.996) * uvr.zw;
		vec2 gx = dFdx(q) * uvr.zw * 0.7, gy = dFdy(q) * uvr.zw * 0.7;
		vec4 t = textureGrad(t_a, uv, gx, gy);
		float mip = max(0.5 * log2(max(dot(gx, gx), dot(gy, gy)) * 4096.0 * 4096.0 + 1e-6), 0.0);
		if (t.a * (1.0 + mip * 0.22) < 0.5) discard;
		vec4 tn = textureGrad(t_n, uv, gx, gy);
		n = normalize(tn.rgb * 2.0 - 1.0);
		n = normalize(vec3(n.x * rot.x + n.z * rot.y, n.y + 0.25, -n.x * rot.y + n.z * rot.x));
		a = mix(vec3(dot(t.rgb, vec3(0.3, 0.6, 0.1))), t.rgb, rock_own > 0.5 ? 0.45 : 0.85) * tone * mix(0.5, 1.1, tn.a);
		if (podzim > 0.0 && rock_own < 0.5) a = mix(a, dot(a, vec3(0.3, 0.6, 0.1)) * mix(vec3(2.3, 0.72, 0.30), vec3(2.2, 1.35, 0.25), fract(uvr.x * 3.7 + uvr.z)), podzim * 0.8);
		occ *= mix(0.5, 1.0, tn.a);
		EMISSION = a * (ml.rgb + amb_col * 0.5 * tn.a * mix(0.4, 1.0, ml.w));
		ROUGHNESS = 0.95;
	} else {
		// lomové hrany z tvaru, drobná kresba z textury skály
		n = normalize(cross(dFdy(wpos), dFdx(wpos)));
		if (dot(n, normalize(CAMERA_POSITION_WORLD - wpos)) < 0.0) n = -n;
		vec3 on = normalize(obl);
		vec3 w = pow(abs(normalize(on + n * 1.5)), vec3(5.0)); // podle skutečného lomu, jinak se kresba na rovných plochách natáhne
		w /= w.x + w.y + w.z;
		vec3 o = wpos / 4.6 + uvr.xyz;
		vec4 t = w.x * texture(t_sk_a, vec3(o.zy, 1.0)) + w.y * texture(t_sk_a, vec3(o.xz, 1.0)) + w.z * texture(t_sk_a, vec3(o.xy, 1.0));
		vec2 bx = texture(t_sk_n, vec3(o.zy, 1.0)).rg * 2.0 - 1.0, by = texture(t_sk_n, vec3(o.xz, 1.0)).rg * 2.0 - 1.0, bz = texture(t_sk_n, vec3(o.xy, 1.0)).rg * 2.0 - 1.0;
		vec3 rel = w.x * vec3(0.0, bx.y, bx.x) + w.y * vec3(by.x, 0.0, by.y) + w.z * vec3(bz.x, bz.y, 0.0);
		// lom je vidět jen zčásti, hrany sítě se ztratí v oblém tvaru a reliéfu
		vec3 kn = normalize(mix(on, n, 0.45) + rel * 0.9);
		a = tone * clamp(mix(1.0, dot(t.rgb, vec3(0.3, 0.6, 0.1)) / dot(sk_mean[1], vec3(0.3, 0.6, 0.1)), 1.15), 0.3, 1.9);
		// sníh leží na vodorovných místech a okraj sleduje nerovnosti kamene
		float sn = snowy * smoothstep(0.42, 0.56, on.y + (t.a - 0.5) * 0.35 + rel.y * 0.25 + (vnoise(o.xz * 2.3) - 0.5) * 0.35);
		n = normalize(mix(kn, on + rel * 0.12, sn));
		a = mix(a, vec3(0.78, 0.82, 0.88), sn);
		EMISSION = a * ml.rgb;
		ROUGHNESS = 0.9;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = a;
	SPECULAR = 0.2;
	AO = occ * mix(0.50, 1.0, ml.w);
	v_sun = sun_vis(wpos) * cloud_shadow(wpos);
}
