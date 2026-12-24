shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "ton.gdshaderinc"
uniform sampler2D t_zaklad : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_cesta : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_dlazba : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_bok : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mapa : filter_linear, repeat_disable;   // R cesta, G stín u stěn, B dlažba, A louka mimo cestu
uniform vec4 mapa_rect;
uniform vec3 odstin_zaklad : source_color = vec3(1.);
uniform vec3 odstin_bok : source_color = vec3(1.);
uniform vec3 odstin_cesta : source_color = vec3(1.);
uniform vec4 lem_cesty : source_color = vec4(0.);   // koberec: barva a síla lemu
uniform float roztrepeni = 1.;
uniform vec3 odstin_venku : source_color = vec3(.86, .95, .9);
varying vec3 wp; varying vec3 wn;
void vertex() { wp = VERTEX; wn = NORMAL; }
void fragment() {
	vec3 a; vec3 n = normalize(wn); float ao = 1.;
	if (COLOR.r > .5) {  // vršek a převis
		vec4 m = texture(mapa, (wp.xz - mapa_rect.xy) * mapa_rect.zw);
		vec3 s = texture(g_sum, wp.xz * .13).rgb; float r = (s.g - .5) * .5 + (s.b - .5) * .25; r *= roztrepeni;
		vec3 big = texture(g_sum, wp.xz * .021).rgb;
		vec3 g = trirovina(t_zaklad, wp, n, .22) * odstin_zaklad * mix(vec3(.88, .95, .92), vec3(1.08, 1.03, .92), big.r) * mix(odstin_venku, vec3(1.), m.a);
		vec3 c = texture(t_cesta, wp.xz * .24).rgb * odstin_cesta; float lm = smoothstep(.55, .59, m.r + r) * (1. - smoothstep(.76, .80, m.r + r)); c = mix(c, lem_cesty.rgb * (.8 + .4 * s.r), lm * lem_cesty.a); vec3 d = texture(t_dlazba, wp.xz * .26).rgb;
		float kc = smoothstep(.46, .54, m.r + r) * step(.5, n.y), kd = smoothstep(.46, .54, m.b + r * .6) * step(.5, n.y);
		float ed = smoothstep(.30, .46, m.r + r) * (1. - kc);  // tmavší lem trávy u cesty
		a = mix(g * (1. - ed * .22), c, kc); a = mix(a, d, kd); ao = mix(.62, 1., smoothstep(0., 1., m.g)) * mix(.80, 1., COLOR.g);
	} else {
		a = trirovina(t_bok, wp, n, .2) * odstin_bok; ao = mix(.55, 1., COLOR.g);
	}
	a *= mix(g_stin, vec3(1.), ao);
	a = vybarvi(a, wp, n); float f = mlha(wp);
	ALBEDO = a * (1. - f); EMISSION = g_mlha.rgb * f; ROUGHNESS = 1.;
}
#include "ton_svetlo.gdshaderinc"
