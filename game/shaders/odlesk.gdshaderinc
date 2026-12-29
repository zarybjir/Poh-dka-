// Odlesk skutečné krajiny na laku a skle letadel: paprsek nad výškovou mapou, barva z ortofota. Vyžaduje terrain_common.
uniform sampler2D ok_barva : source_color, filter_linear_mipmap, repeat_disable; // krajina u letadla
uniform sampler2D ok_dal : source_color, filter_linear_mipmap, repeat_disable;   // vzdálené okolí
uniform bool ok_blizko = true;  // město blízké ortofoto nemá
uniform int ok_kroku = 0;       // 0 = vypnuto
uniform vec3 ok_slunce = vec3(0.0);
uniform vec3 ok_obloha = vec3(0.0);
uniform bool ok_mesto = false;
uniform sampler2D ok_ulice : filter_linear, repeat_disable, hint_default_black;
// Odražené světlo čtvrtí na spodku křídel a v kabině slábne s výškou.
vec3 town_bounce(vec2 p, float altitude) {
	vec3 lamps = textureLod(ok_ulice, p / NEAR_SIZE + 0.5, 0.0).rgb;
	return vec3(1.0, 0.86, 0.70) * lamps * lamps * exp(-max(altitude, 0.0) / 650.0) * near_w(p);
}
uniform float ok_zima = 0.0;
// rgb = jas krajiny ve směru r, a = nakolik zakrývá oblohu; hrubý povrch má měkkou hranu a rozmazanou krajinu
vec4 odlesk(vec3 wp, vec3 r, float hrub) {
	if (ok_kroku == 0 || r.y > 0.75) return vec4(0.0);
	float t = 5.0, volno = 1e6, tv = 5.0, pt = 0.0;
	bool zem = false;
	for (int i = 0; i < ok_kroku; i++) {
		vec3 s = wp + r * t;
		if (r.y > 0.0 && s.y > h_range.x + h_range.y) break;
		float d = s.y - height_lin(s.xz);
		if (d / t < volno) { volno = d / t; tv = t; }
		if (d < 0.0) { zem = true; break; }
		pt = t;
		// dolů míří paprsek rovnou k zemi, vodorovně postupuje podle výšky
		t += r.y < -0.05 ? max(d / (0.35 - r.y), 4.0) : max(d * 0.8, 10.0 + t * 0.22);
		if (t > 40000.0) break;
	}
	if (zem) for (int j = 0; j < 4; j++) { float m = (pt + t) * 0.5; vec3 x = wp + r * m; if (height_lin(x.xz) > x.y) t = m; else pt = m; }
	else t = tv;
	float kryti = zem ? 1.0 : (r.y < -0.05 ? 1.0 : 1.0 - smoothstep(0.0, 0.02 + hrub * 0.45, volno));
	if (kryti <= 0.0) return vec4(0.0);
	vec2 p = (wp + r * t).xz;
	float lod = clamp(log2(1.0 + t * (0.02 + hrub * 0.9) / 6.0), 0.0, 9.0);
	vec3 c = textureLod(ok_dal, p / FAR_SIZE + 0.5, max(lod - 2.0, 0.0)).rgb;
	float w = near_w(p);
	if (ok_blizko && w > 0.0) {
		vec2 u = p / NEAR_SIZE + 0.5;
		vec3 a = textureLod(ok_barva, u, lod).rgb;
		a = mix(a, vec3(0.026, 0.037, 0.016), smoothstep(0.1, 0.6, textureLod(t_masks, u, lod).r) * 0.85);
		c = mix(c, a, w);
	}
	float e = 24.0 + t * 0.02, y = height_lin(p);
	vec3 n = normalize(vec3(y - height_lin(p + vec2(e, 0.0)), e, y - height_lin(p + vec2(0.0, e))));
	c = mix(c, vec3(0.78, 0.82, 0.88), ok_zima * smoothstep(0.55, 0.8, n.y) * 0.85);
	vec3 x = vec3(p.x, y + 4.0, p.y);
	vec3 l = c * (ok_obloha * 1.1 + ok_slunce * max(dot(n, sun_dir), 0.0) * sun_vis(x) * cloud_shadow(x) / PI);
	if (ok_mesto) l += town_bounce(p, wp.y - y) * 0.68;
	return vec4(mix(l, ok_obloha * 0.8, 1.0 - exp(-t / 26000.0)), kryti);
}
// Světlo odražené od země pod letadlem pro plochy odvrácené od oblohy: rgb = ozáření, a = podíl polokoule pod obzorem
vec4 svit_zeme(vec3 wp, vec3 n) {
	if (ok_kroku == 0) return vec4(0.0);
	float k = 0.5 - 0.5 * n.y;
	vec2 p = wp.xz + n.xz * 60.0;
	float y = height_lin(p), v = max(wp.y - y, 10.0), lod = clamp(log2(v / 6.0) + 1.0, 2.0, 8.0), w = near_w(p);
	vec3 c = textureLod(ok_dal, p / FAR_SIZE + 0.5, max(lod - 2.0, 0.0)).rgb;
	if (ok_blizko && w > 0.0) {
		vec2 u = p / NEAR_SIZE + 0.5;
		c = mix(c, mix(textureLod(ok_barva, u, lod).rgb, vec3(0.026, 0.037, 0.016), textureLod(t_masks, u, lod).r * 0.85), w);
	}
	c = mix(c, vec3(0.72, 0.76, 0.82), ok_zima * 0.7);
	vec3 x = vec3(p.x, y + 4.0, p.y);
	// z výšky je vidět větší kus krajiny, jednotlivý stín pod letadlem pak rozhoduje méně
	float sl = mix(sun_vis(x), 0.7, smoothstep(100.0, 1500.0, v)) * cloud_shadow(x);
	vec3 bounce = c * (ok_obloha + ok_slunce * max(sun_dir.y, 0.0) * sl / PI);
	if (ok_mesto) bounce += town_bounce(p, v) * 0.38;
	return vec4(bounce, k * k * (3.0 - 2.0 * k));
}
