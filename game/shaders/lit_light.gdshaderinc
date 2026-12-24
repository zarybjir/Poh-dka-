// Vlastní osvětlení s viditelností slunce za horami.
varying float v_sun;
#ifndef TRANSLUCENCY
#define TRANSLUCENCY 0.0
#endif
void light() {
	float att = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) att *= v_sun;
	float raw = dot(NORMAL, LIGHT);
	float ndl = clamp(raw, 0.0, 1.0);
	float dl = mix(ndl, clamp(raw * 0.6 + 0.4, 0.0, 1.0) * 0.8, TRANSLUCENCY);
	DIFFUSE_LIGHT += dl * att * LIGHT_COLOR / PI * (1.0 - METALLIC);
	vec3 hv = normalize(LIGHT + VIEW);
	float ndh = clamp(dot(NORMAL, hv), 0.0, 1.0);
	float ndv = max(dot(NORMAL, VIEW), 0.02);
	float a = max(ROUGHNESS * ROUGHNESS, 0.004);
	float a2 = a * a;
	float dd = ndh * ndh * (a2 - 1.0) + 1.0;
	float D = a2 / (PI * dd * dd);
	float V = 0.5 / max(mix(2.0 * ndl * ndv, ndl + ndv, a), 0.02);
	vec3 f0 = mix(vec3(0.04), ALBEDO, METALLIC);
	vec3 F = f0 + (1.0 - f0) * (1.0 - ROUGHNESS) * pow(1.0 - clamp(dot(LIGHT, hv), 0.0, 1.0), 5.0);
	F *= mix(clamp(SPECULAR_AMOUNT * 1.2, 0.0, 1.0), 1.0, METALLIC);
	SPECULAR_LIGHT += min(D * V, 80.0) * F * ndl * att * LIGHT_COLOR;
}
