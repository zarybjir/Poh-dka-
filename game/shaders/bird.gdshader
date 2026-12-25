shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Pták: UV.x = místo na rozpětí (-1..1), UV.y = 0 tělo, 1 křídlo; INSTANCE_CUSTOM = fáze, frekvence, síla mávání, světlost
#include "terrain_common.gdshaderinc"
#include "lit_light.gdshaderinc"
uniform vec3 col_top = vec3(0.02);
uniform vec3 col_low = vec3(0.03);
uniform vec3 col_tip = vec3(0.01);
varying vec3 wpos;
varying vec3 onor;
varying float tipk;
varying float tone;
void vertex() {
	float s = UV.x, a = abs(s);
	float ph = INSTANCE_CUSTOM.x * 6.2832 + TIME * INSTANCE_CUSTOM.y * 6.2832;
	float f = INSTANCE_CUSTOM.z;
	// loket a zápěstí: vnější část křídla se opožďuje
	float a1 = sin(ph) * 0.62 * f + 0.10, a2 = sin(ph - 1.05) * 0.85 * f - 0.05;
	if (UV.y > 0.5) {
		float x = abs(VERTEX.x), hinge = 0.22;
		float i = min(x, hinge), o = max(x - hinge, 0.0);
		float y = sin(a1) * i + sin(a1 + a2) * o;
		float nx = cos(a1) * i + cos(a1 + a2) * o;
		VERTEX = vec3(sign(VERTEX.x) * nx, VERTEX.y + y, VERTEX.z + max(-cos(ph), 0.0) * o * 0.25 * f);
		float an = mix(a1, a1 + a2, step(hinge, x));
		NORMAL = vec3(-sin(an) * sign(VERTEX.x), cos(an), 0.0);
	} else VERTEX.y -= sin(ph) * 0.025 * f;
	tipk = smoothstep(0.72, 0.95, a) * step(0.5, UV.y);
	tone = INSTANCE_CUSTOM.w;
	onor = NORMAL;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	bool low = UV.y > 0.5 ? !FRONT_FACING : onor.y < 0.0;
	vec3 c = mix(low ? col_low : col_top, col_tip, tipk) * tone;
	ALBEDO = c;
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	vec4 ml = mountain_light(wpos, vec3(0.0, low ? -1.0 : 1.0, 0.0));
	AO = ml.w;
	EMISSION = c * ml.rgb;
	v_sun = sun_vis(wpos) * cloud_shadow(wpos);
}
