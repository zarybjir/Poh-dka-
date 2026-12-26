shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
// Fasády význačných staveb: stejná okna jako u ostatních domů, tvar je z modelu.
#include "city_common.gdshaderinc"
#include "lit_light.gdshaderinc"
#include "city_facade.gdshaderinc"
uniform float vyska = 300.0;
uniform float flood = 0.0;
uniform vec3 flood_c : source_color = vec3(1.0, 0.85, 0.65);
uniform float flood_h = 100.0;
uniform float lit = 0.5;
varying vec3 wpos;
varying vec3 wnor;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wnor = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 V = normalize(CAMERA_POSITION_WORLD - wpos), n = normalize(wnor);
	if (dot(n, V) < 0.0) n = -n;
	Dum d;
	d.y0 = wpos.y - UV.y; d.H = vyska; d.floors = 1.0; d.sty = int(UV2.x + 0.5); d.grd = 0; d.seed = int(UV2.y * 65535.0); d.tint = COLOR.rgb; d.lit = lit; d.parap = 0.0; d.kind = 5;
	Vysledek r;
	if (abs(n.y) > 0.75) { r.alb = fas_w[d.sty].rgb * d.tint * 0.8; r.rough = 0.8; r.metal = 0.0; r.spec = 0.3; r.n = n; r.ao = 1.0; r.sun = city_sun(wpos, wpos.xz, distance(CAMERA_POSITION_WORLD, wpos)); r.emi = vec3(0.0); }
	else { vec3 nh = normalize(vec3(n.x, 0.0, n.z)); r = fasada(wpos, nh, V, distance(CAMERA_POSITION_WORLD, wpos), UV.x / fas[d.sty].z, vec2(1000.0, 1000.0 * fas[d.sty].z), d); r.n = normalize(r.n + vec3(0.0, n.y, 0.0)); }
	ALBEDO = r.alb; ROUGHNESS = r.rough; METALLIC = r.metal; SPECULAR = r.spec;
	EMISSION = r.emi + r.alb * (1.0 - r.metal) * flood_c * flood * noc * svit * (0.35 + 0.9 * exp(-max(UV.y, 0.0) / flood_h)) / PI;
	NORMAL = normalize((VIEW_MATRIX * vec4(r.n, 0.0)).xyz);
	AO = r.ao; v_sun = r.sun;
}
