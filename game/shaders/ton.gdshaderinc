// Společný základ: tónové světlo, vybarvování světa, mlha v hloubce.
global uniform sampler2D g_malba : filter_linear, repeat_disable, hint_default_white;
global uniform vec4 g_malba_rect;   // x0, z0, 1/šířka, 1/hloubka
global uniform float g_malba_vse;   // 1 = vše vybarveno
global uniform sampler2D g_sum : filter_linear_mipmap, repeat_enable;
global uniform sampler2D g_srafa : filter_linear_mipmap, repeat_enable;
global uniform vec3 g_stin;
global uniform vec4 g_mlha;         // barva, výška hladiny mlhy
global uniform vec4 g_hrac;
global uniform vec4 g_hrac2;
global uniform vec4 g_hrac3;
float od_hrace(vec2 p) { return min(distance(p, g_hrac.xz) / max(g_hrac.w, .01), min(distance(p, g_hrac2.xz) / max(g_hrac2.w, .0001), distance(p, g_hrac3.xz) / max(g_hrac3.w, .0001))); }

global uniform vec4 g_zrc;          // výška zrcadlené hladiny, 1 = zapnuto

// Živý inkoust: x = barva, y = obtažená linka (0 = prázdná stránka), z = mokrý okraj linky, w = mokrý okraj barvy
// Výhled na hrdinu: co stojí mezi kamerou a hráčem, má kolem něj průhled s rozpitým okrajem. 1 = tenhle bod vynechat.
// Rozhoduje poloha na zemi: bod musí být blíž ke kameře než hrdina. Vysoká věc za jeho zády má sice vršek na obraze také „před“ ním, ale nic nezakrývá.
// bliz = o kolik blíž, dno = od jaké výšky nad jeho nohama. Stěny, terén a kulisy se rozpíjejí i těsně před ním, nesené a sebrané věci ne.
float pruhled1(vec3 wp, vec3 cam, vec4 h, float bliz, float dno) {
	if (h.w < .01 || wp.y < h.y + dno) return 0.;
	vec2 k = cam.xz - h.xz; float pred = dot(wp.xz - h.xz, k / max(length(k), .01)); if (pred < bliz) return 0.;
	vec3 v = h.xyz + vec3(0., .55, 0.) - cam; float l = length(v); v /= l; vec3 q = wp - cam; float a = dot(q, v); if (a > l || a < .1) return 0.;
	return smoothstep(1.75, 1.0, length(q - v * a) * l / a) * smoothstep(bliz, bliz + .12, pred);
}
bool pruhled_od(vec3 wp, vec3 cam, vec2 fc, float bliz, float dno) {
	float k = max(pruhled1(wp, cam, g_hrac, bliz, dno), max(pruhled1(wp, cam, g_hrac2, bliz, dno), pruhled1(wp, cam, g_hrac3, bliz, dno))); if (k <= 0.) return false;
	vec2 b = mod(floor(fc), 4.); float d = mod(b.x * 2. + b.y * 3. + floor(b.x * .5) + floor(b.y * .5) * 2., 4.) * 4. + mod(b.x + b.y * 2., 4.); return k * .94 > (d + .5) / 16.;
}
bool pruhled(vec3 wp, vec3 cam, vec2 fc) { return pruhled_od(wp, cam, fc, .7, .8); }
bool pruhled_stena(vec3 wp, vec3 cam, vec2 fc) { return pruhled_od(wp, cam, fc, .3, .35); }
vec4 inkoust(vec3 wp) {
	if (g_malba_vse > .5) return vec4(1., 1., 0., 0.);
	vec2 uv = (wp.xz - g_malba_rect.xy) * g_malba_rect.zw; vec2 q = texture(g_malba, uv).rg; float d = od_hrace(wp.xz); q = max(q, vec2(1.3 - d, 1.3 - d * .45));
	vec3 s = texture(g_sum, wp.xz * .11 + wp.y * .07).rgb; 
	float a = q.x + (s.g - .5) * .35, b = q.y + (s.r - .5) * .50;
	return vec4(smoothstep(.40, .47, a), smoothstep(.45, .465, b), smoothstep(.445, .46, b) * smoothstep(.56, .475, b), smoothstep(.40, .47, a) * smoothstep(.64, .47, a));
}
float malba(vec3 wp) { return inkoust(wp).x; }
const vec3 PAPIR = vec3(.86, .80, .68); const vec3 TUS = vec3(.022, .012, .055);
// Linkovaný papír: linky se ohýbají přes to, co na stránce teprve bude.
vec3 list(vec3 wp) { vec3 s = texture(g_srafa, wp.xz * .17).rgb; float u = (wp.x - wp.z) * .7071 - wp.y * .55; float l = abs(fract(u / .95) - .5) * .95; float w = fwidth(u) * .8 + .008; return mix(PAPIR * (.93 + .09 * s.b), vec3(.42, .56, .78), smoothstep(w, w * .4, l) * .55); }
global uniform sampler2D g_zrc_obraz : filter_linear, repeat_disable;
vec3 zrcadlo(vec2 uv, vec2 vlna) { return pow(texture(g_zrc_obraz, clamp(vec2(uv.x, 1. - uv.y) + vlna, vec2(.002), vec2(.998))).rgb, vec3(2.2)); }
// Zrcadlová kamera vidí jen to, co je nad hladinou: blízká rovina se položí do hladiny.
vec4 poloha(mat4 proj, mat4 view, mat4 iview, vec3 w) { vec4 p = proj * (view * vec4(w, 1.)); if (g_zrc.y > .5 && iview[3].y < g_zrc.x - .5) p.z = p.w - (w.y - g_zrc.x) * 1.5; return p; }
// Rozkládací kniha: věc se zvedne ze stránky, až k ní doběhne linka.
float zdvih(vec3 o) {
	if (g_malba_vse > .5) return 1.;
	vec2 uv = (o.xz - g_malba_rect.xy) * g_malba_rect.zw; float g = max(textureLod(g_malba, uv, 0.).g, 1.3 - od_hrace(o.xz) * .45); float k = clamp((g - .42) / .42, 0., 1.);
	return max(.02, 1. + pow(2., -9. * k) * sin((k * 9. - .75) * 2.0944) * step(.001, k) - step(k, .001));
}
vec2 rovina(vec3 p, vec3 n) { vec3 a = abs(n); return a.y > .6 ? p.xz : (a.x > a.z ? p.zy : p.xy); }
vec3 nacrt(vec3 alb, vec3 wp, vec3 wn) {
	float l = pow(dot(alb, vec3(.3, .59, .11)), .45);
	vec3 s = texture(g_srafa, rovina(wp, wn) * .33).rgb;
	float h = max(s.r * smoothstep(.80, .55, l) * .30, s.g * smoothstep(.62, .35, l) * .34);
	vec3 pap = vec3(.90, .85, .75) * mix(.70, 1.06, smoothstep(.2, .95, l)) * (.94 + .10 * s.b);
	return pow(pap, vec3(1.9)) * (1. - h);
}
vec3 vybarvi(vec3 alb, vec3 wp, vec3 wn, vec4 m) {
	if (m.x > .999 && m.w < .001) return alb;
	alb = mix(nacrt(alb, wp, wn), alb, m.x); return mix(alb, alb * 1.7 + .05, m.w * .8);
}
// Prázdná stránka: kam linka nedoběhla, tam je jen papír; na jejím konci stojí mokrý tuš.
void stranka(vec3 wp, inout vec3 alb, inout vec3 emi, vec4 m) {
	if (m.y > .999 && m.z < .001) return;
	alb *= m.y; emi = mix(list(wp), emi, m.y); float t = m.z * (1. - m.x); alb *= 1. - t * .9; emi = mix(emi, TUS, t * .92);
}
vec3 trirovina(sampler2D t, vec3 p, vec3 n, float s) {
	vec3 w = pow(abs(n), vec3(6.)); w /= (w.x + w.y + w.z); p *= s; vec3 c = vec3(0.);
	if (w.y > .02) c += texture(t, p.xz).rgb * w.y;
	if (w.x > .02) c += texture(t, vec2(p.z, -p.y)).rgb * w.x;
	if (w.z > .02) c += texture(t, vec2(p.x, -p.y)).rgb * w.z;
	return c / max(.01, (w.y > .02 ? w.y : 0.) + (w.x > .02 ? w.x : 0.) + (w.z > .02 ? w.z : 0.));
}
float mlha(vec3 wp) { return smoothstep(g_mlha.w + 4.0, g_mlha.w, wp.y + (texture(g_sum, wp.xz * .03 + TIME * .006).r - .5) * 1.6); }
