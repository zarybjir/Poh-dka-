shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix, fog_disabled;
// Kondenzační stopa dopravního letadla. UV.x strana, UV.y stáří 0..1; UV.y < 0 je samotné letadlo.
uniform sampler2D t_noise : filter_linear_mipmap, repeat_enable;
uniform vec3 svit = vec3(1.0);
uniform float delka = 26000.0;
uniform float sila = 1.0;
uniform float posun = 0.0;
varying vec3 wp;
varying float letoun;
#include "mrak.gdshaderinc"
void vertex() {
	letoun = step(UV.y, -0.5);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (letoun < 0.5) {
		vec3 osa = normalize(MODEL_MATRIX[2].xyz);
		vec3 s = normalize(cross(osa, normalize(CAMERA_POSITION_WORLD - wp)) + vec3(1e-5));
		wp += s * (UV.x * 2.0 - 1.0) * mix(16.0, 210.0, sqrt(UV.y));
		VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	}
}
void fragment() {
	vec3 v = wp - CAMERA_POSITION_WORLD;
	float a;
	if (letoun > 0.5) a = 0.85;
	else {
		float x = UV.x * 2.0 - 1.0, u = UV.y, s = u * delka;
		// dva pruhy od motorů se postupně slijí a rozpadnou do chomáčků
		float dva = exp(-pow((abs(x) - 0.42) * 4.2, 2.0)), jeden = exp(-x * x * 3.2);
		float n = texture(t_noise, vec2(s / 14000.0 + posun, x * 0.03 + posun)).r, n2 = texture(t_noise, vec2(s / 4200.0, x * 0.07 + posun)).r;
		float roz = smoothstep(0.05, 0.75, u);
		a = mix(dva, jeden, smoothstep(0.01, 0.10, u)) * mix(1.0, smoothstep(0.25, 0.75, n * 0.65 + n2 * 0.35), roz);
		a *= smoothstep(0.0, 0.004, u) * pow(1.0 - u, 1.4) * 0.8 * sila;
	}
	// u obzoru se ztrácí v oparu, zblízka se nekreslí
	a *= smoothstep(0.06, 0.30, normalize(v).y) * smoothstep(600.0, 2500.0, length(v));
	ALBEDO = svit;
	ALPHA = a * mrak(SCREEN_UV, length(VERTEX));
}
