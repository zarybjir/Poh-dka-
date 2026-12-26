shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 cam_pos;
uniform vec3 rel; // rychlost srážek vůči kameře
uniform vec3 fall_off; // integrovaný posun srážek ve světě
uniform float box = 34.0;
uniform float snow = 0.0;
uniform float k = 1.0;
uniform float fast = 0.0; // proudnice při velké rychlosti: delší, dál od letadla
uniform vec3 light = vec3(0.5);
varying vec2 q;
varying float al;
void vertex() {
	vec3 b = VERTEX; // náhodný bod 0..1
	vec3 w = (fract(b + (fall_off - cam_pos) / box) - 0.5) * box;
	float d = length(w);
	vec3 v = normalize(rel);
	vec3 side = normalize(cross(v, normalize(w + vec3(0.001))));
	float len = snow > 0.5 ? clamp(length(rel) * 0.0085, 0.03, 0.8) : clamp(length(rel) * 0.012, 0.25, mix(1.3, 7.0, fast));
	float wd = (snow > 0.5 ? 0.026 : 0.0065) * (1.0 + d * 0.06) * (1.0 + 1.6 * fast);
	vec3 p = cam_pos + w + v * (UV.y - 0.5) * len + side * (UV.x - 0.5) * wd * 2.0;
	q = UV * 2.0 - 1.0;
	al = smoothstep(box * 0.5, box * 0.3, d) * smoothstep(1.6, 6.0, d);
	al *= mix(1.0, smoothstep(2.5, 6.0, length(w - v * dot(w, v))), fast); // ne přes samotné letadlo
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
}
void fragment() {
	ALBEDO = light;
	float a = snow > 0.5 ? smoothstep(1.0, 0.2, length(vec2(q.x, q.y * 0.9))) * 0.8 : (1.0 - q.x * q.x) * (1.0 - q.y * q.y) * 0.20;
	ALPHA = a * al * k;
}
