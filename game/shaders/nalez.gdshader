shader_type spatial;
render_mode cull_disabled;
// Modely s barvou ve vrcholech: pavouk, runový kámen, ruda, krumpáč, padák. Alfa barvy je drsnost.
#include "terrain_common.gdshaderinc"
#include "lit_light.gdshaderinc"
uniform vec3 barva = vec3(1.0);
uniform vec3 zar = vec3(0.0);      // vlastní svit
uniform float kov = 0.0;
uniform float runy = 0.0;          // svit vyrytých znaků
uniform float drsnost = 1.0;
uniform float mavani = 0.0;        // netopýr
uniform float wtime = 0.0;
varying vec4 c;
varying vec3 wpos;
varying vec3 lpos;
void vertex() {
	c = COLOR;
	if (mavani > 0.0) VERTEX.y += abs(VERTEX.x) * sin(wtime * 26.0 + INSTANCE_CUSTOM.x * 40.0) * 0.85;
	lpos = VERTEX;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float s = vnoise(lpos.xz * 60.0 + lpos.y * 41.0) * 0.6 + vnoise(lpos.xy * 150.0) * 0.4;
	vec3 a = c.rgb * barva * (0.72 + 0.56 * s);
	METALLIC = kov; ROUGHNESS = clamp(c.a * drsnost * (0.8 + 0.4 * s), 0.12, 1.0);
	ALBEDO = a;
	vec4 ml = mountain_light(wpos, n);
	AO = mix(0.42, 1.0, ml.w);
	EMISSION = a * ml.rgb * (1.0 - kov * 0.6) + zar * (0.6 + 0.8 * s) + runy * (1.0 - smoothstep(0.05, 0.55, c.a)) * vec3(0.10, 0.75, 1.0);
	v_sun = sun_vis(wpos) * cloud_shadow(wpos);
}
