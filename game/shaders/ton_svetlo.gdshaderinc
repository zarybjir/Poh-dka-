void light() {
	float n = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float a = smoothstep(.3, .62, ATTENUATION);
		float s = smoothstep(-.06, .10, n) * a;
		float k = s * (.78 + .22 * smoothstep(.42, .60, n));
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * k;
	} else {
		float a = ATTENUATION; a = mix(a, smoothstep(.03, .16, a) * .16 + smoothstep(.22, .36, a) * .28 + smoothstep(.5, .7, a) * .5, .6);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * a * (.35 + .65 * smoothstep(-.2, .5, n));
	}
}
