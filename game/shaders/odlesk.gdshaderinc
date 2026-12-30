// Světlo odražené od krajiny a měst pod letadlem, barva z ortofota. Nic nezrcadlí, jen osvětluje. Vyžaduje terrain_common.
uniform sampler2D ok_barva : source_color, filter_linear_mipmap, repeat_disable; // krajina u letadla
uniform sampler2D ok_dal : source_color, filter_linear_mipmap, repeat_disable;   // vzdálené okolí
uniform bool ok_blizko = true;  // město blízké ortofoto nemá
uniform bool ok_zeme = false;   // zapnuto od střední kvality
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
// Světlo odražené od země pod letadlem pro plochy odvrácené od oblohy: rgb = ozáření, a = podíl polokoule pod obzorem
vec4 svit_zeme(vec3 wp, vec3 n) {
	if (!ok_zeme) return vec4(0.0);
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
