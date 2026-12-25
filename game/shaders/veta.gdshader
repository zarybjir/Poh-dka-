shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Věta napsaná na obloze: píše se zleva, ve dne inkoustem, v noci zlatým světlem. prazdne = jen čárkovaný obrys (teček, které chybějí).
uniform float hotovo = 1.; uniform float noc = 0.; uniform float sirka = 30.; uniform float vyska = 0.;   // vyska > 0: odraz pod hladinou v této výšce
uniform vec3 inkoust : source_color = vec3(.10, .07, .30); uniform vec3 zlato : source_color = vec3(1., .74, .30);
varying vec3 m; varying vec3 wp;
void vertex() { m = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	float x = m.x / sirka + .5 + m.y * .012; if (x > hotovo) discard; float c = smoothstep(.05, .0, hotovo - x) * step(hotovo, .999);
	vec3 g = zlato * (1.05 + .25 * sin(TIME * 1.6 - m.x * .5)) + vec3(.30, .20, .08) * smoothstep(-.6, 1.6, m.y); ALBEDO = mix(inkoust * (.8 + .5 * smoothstep(-1., 2., m.y)), g, noc) + c * vec3(1., .8, .4) * .8;
}
