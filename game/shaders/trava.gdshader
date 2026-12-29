shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, world_vertex_coords;
// Tráva a byliny kolem chodce. Místa trsů počítá procesor ve vedlejším vlákně, karta dostane jen ty, které na zemi opravdu rostou.
#define TRANSLUCENCY 0.45
#include "terrain_common.gdshaderinc"
#include "lit_light.gdshaderinc"
uniform sampler2D t_albedo : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D t_a : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_n : filter_linear_mipmap, repeat_disable;
uniform int druh = 0; // 0 stébla trávy, 1 bylina ze skutečného modelu
uniform vec3 cam_pos;
uniform vec2 dosah = vec2(0.0, 14.0); // kde kruh začíná a končí
uniform vec4 hust = vec4(1.0); // w = velikost
uniform float winter = 0.0;
uniform float podzim = 0.0;
uniform float wtime = 0.0;
uniform float wind = 1.0;
uniform vec3 amb_col = vec3(0.0);
varying flat vec3 ton;
varying float vys;
varying vec3 wpos;
varying vec4 ml;
varying float les_;
// Kde trs stojí, spočítal procesor (trava.gd). INSTANCE_CUSTOM: náhoda, hustota na louce, hustota v lese, odstín; COLOR: les, ostrůvek, náhoda, náhoda
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 p = o.xz;
	float d = distance(p, cam_pos.xz);
	les_ = COLOR.r;
	vec2 h2 = COLOR.ba;
	ton = vec3(0.0); ml = vec4(0.0); vys = 0.0; wpos = o;
	bool ok = d < dosah.y && d > dosah.x * 0.82 && winter < 0.5;
	if (ok) {
		vec3 al = textureLod(t_albedo, p / NEAR_SIZE + 0.5, 0.0).rgb;
		float lum = dot(al, vec3(0.3, 0.6, 0.1));
		float green = ((al.g - al.r) + (al.g - al.b) * 0.25) / max(lum, 0.01);
		ok = INSTANCE_CUSTOM.x < INSTANCE_CUSTOM.y * max(smoothstep(0.08, 0.30, green), 0.8 * COLOR.g) + INSTANCE_CUSTOM.z;
		if (ok) {
			// na kraji kruhu se trs zmenší do země, hrubší kruh tam plynule převezme
			float s = (1.0 - smoothstep(dosah.y * 0.78, dosah.y * 0.98, d)) * (dosah.x > 0.0 ? smoothstep(dosah.x * 0.84, dosah.x * 1.05, d) : 1.0);
			float t = druh == 0 ? UV.y : clamp((VERTEX.y - o.y) * 2.5, 0.0, 1.0);
			vys = t;
			float ohyb = druh == 0 ? t * t : t * t * 0.6;
			vec3 v = VERTEX - o;
			// tenké stéblo by se v dálce ztratilo pod velikost bodu
			if (druh == 0) v += normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL)) * (UV.x - 0.5) * 0.0095 * hust.w * (1.0 + max(d - 3.0, 0.0) * 0.16) * (1.0 - t * 0.82);
			v *= s;
			float vl = sin(wtime * 1.6 + p.x * 0.35 + p.y * 0.21) * 0.6 + sin(wtime * 3.7 + h2.x * 9.0 + p.x) * 0.4;
			v.xz += vec2(0.8, 0.45) * vl * ohyb * 0.045 * wind * s;
			// stéblo se před nohama rozhrne
			v.xz += (p - cam_pos.xz) / max(d, 0.05) * smoothstep(0.15, 0.75, d) * (1.0 - smoothstep(0.4, 0.95, d)) * ohyb * 0.22;
			v.y *= 1.0 - (1.0 - smoothstep(0.1, 0.7, d)) * 0.45;
			wpos = o + v;
			// světlo hor těsně u země: jediné čtení místo úplného výpočtu
			vec4 g = textureLod(t_gi, p / NEAR_SIZE + 0.5, 0.0);
			float b = g.g * g.g * 0.55;
			ml = vec4(gi_sun * b + gi_amb * (1.0 - g.r), g.r);
			float sv = INSTANCE_CUSTOM.w;
			if (druh == 0) {
				vec3 zel = mix(vec3(0.040, 0.070, 0.014), vec3(0.098, 0.116, 0.034), sv);
				vec3 sn = mix(vec3(lum), al, 0.9) * min(0.085 / max(lum, 0.02), 1.3);
				ton = mix(zel, max(sn, vec3(0.012)), 0.40) * mix(1.0, 0.72, les_);
				ton = mix(ton, vec3(0.19, 0.15, 0.065) * (0.7 + 0.5 * h2.y), step(0.90, h2.x) * 0.75); // suché stéblo
				ton = mix(ton, vec3(0.16, 0.115, 0.045), podzim * 0.6);
			} else ton = vec3(mix(0.75, 1.2, sv)) * mix(vec3(1.0), vec3(1.25, 0.95, 0.55), podzim * 0.7);
		}
	}
	VERTEX = ok ? wpos : o;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), druh == 0 ? 0.72 : 0.35));
}
void fragment() {
	vec3 a = ton;
	float oc;
	if (druh == 0) {
		a *= mix(0.42, 1.25, vys);
		oc = mix(0.35, 1.0, vys);
		ROUGHNESS = 0.72;
	} else {
		vec4 t = texture(t_a, UV);
		if (t.a < 0.42) discard;
		a = t.rgb * ton * mix(0.55, 1.0, vys);
		vec3 tn = texture(t_n, UV).rgb * 2.0 - 1.0;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(tn.x, 0.0, -tn.y, 0.0)).xyz * 0.6);
		oc = mix(0.5, 1.0, vys);
		ROUGHNESS = 0.68;
	}
	ALBEDO = a;
	SPECULAR = 0.22;
	AO = oc * mix(0.55, 1.0, ml.w);
	EMISSION = a * (ml.rgb + amb_col * 0.35 * oc * mix(0.4, 1.0, ml.w));
	v_sun = sun_vis(wpos) * cloud_shadow(wpos) * mix(0.55, 1.0, oc);
}
