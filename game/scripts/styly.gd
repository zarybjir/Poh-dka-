class_name Styly
## Vzhled světů: textury terénu, světlo, mlha, voda, co roste v okolí.
const S := {
	"les": {"hmota": 1, "vrstvy": [Color(.62, .80, .30), Color(.24, .66, .42), Color(.08, .46, .50), Color(.08, .27, .52), Color(.10, .12, .36)], "zaklad": "trava", "odstin_zaklad": Color(1.0, .95, .93), "bok": "skala", "cesta": "pernik", "slunce": Color(1.0, .95, .82), "slunce_e": 1.25, "ambient": Color(.66, .70, .92), "ambient_e": .75, "stin": Color(.62, .56, .80),
		"mlha": Color(.44, .62, .72), "mlha_y": -4.5, "voda": [Color(.42, .84, .80), Color(.12, .45, .62)],
		"daleko": [["vata", 3], ["vata_2", 3], ["lizatko", 2], ["lizatko_2", 2], ["hulky", 2], ["vidlicka_strom", 1], ["lzice_strom", 1], ["stromek_pernik", 2], ["brcko", 1]],
		"blizko": [["dortik", 3], ["zele", 2], ["trs_kytky", 3], ["hulky", 1], ["jahoda", 1], ["krem", 1]], "trava": [["trs_travy", 5], ["trs_kytky", 1], ["pusinky", 2], ["zele", 1]], "hustota": .26},
	"mlyn": {"hmota": 2, "vrstvy": [Color(.98, .66, .42), Color(.86, .38, .42), Color(.54, .22, .48), Color(.28, .16, .44), Color(.12, .10, .30)], "odstin_zaklad": Color(.80, .98, 1.02), "odstin_venku": Color(.70, .84, 1.0), "zaklad": "bahno", "bok": "skala", "cesta": "cesta", "odstin_bok": Color(.86, .92, .84), "slunce": Color(1.0, .80, .58), "slunce_e": 1.2, "ambient": Color(.58, .74, .86), "ambient_e": .8, "stin": Color(.50, .62, .78),
		"mlha": Color(.40, .32, .58), "mlha_y": -5.0, "okoli_nahoru": .55, "voda": [Color(.46, .80, .62), Color(.10, .40, .46)],
		"daleko": [["salky", 4], ["cajnik", 2], ["lzicky", 4], ["vrba", 2]], "blizko": [["lzicky", 3], ["kvet_porcelan", 3], ["cukr", 2]], "trava": [["trs_travy", 3], ["kvet_porcelan", 4], ["cukr", 2]], "hustota": .26},
	"jeskyne": {"hmota": 3, "vrstvy": [Color(.50, .34, .78), Color(.32, .17, .58), Color(.42, .10, .42), Color(.80, .18, .20), Color(1.0, .52, .14)], "zaklad": "jeskyne", "bok": "skala", "cesta": "pisek", "odstin_bok": Color(.62, .58, .82), "slunce": Color(.62, .66, 1.0), "slunce_e": .55, "ambient": Color(.46, .44, .78), "ambient_e": .75, "stin": Color(.42, .38, .70),
		"mlha": Color(.20, .16, .36), "mlha_y": -4.5, "okoli_nahoru": 1.6, "previs": .5, "tma": true, "hustota": .30, "hustota_venku": .4, "voda": [Color(1.0, .80, .28), Color(1.0, .42, .10)],
		"daleko": [["pastelky_obri", 5], ["pastelky_obri_2", 4], ["krystal_velky", 2]], "blizko": [["voskovky", 2], ["hobliny", 4], ["houby_svitici_male", 2]], "trava": [["hobliny", 4], ["voskovky", 1], ["houby_svitici_male", 1]]},
	"led": {"hmota": 4, "lesk": Vector3(0.0, .62, .12), "led": 1.0, "vrstvy": [Color(.96, .99, 1.0), Color(.66, .90, .98), Color(.30, .66, .92), Color(.16, .36, .78), Color(.14, .14, .50)], "zaklad": "snih", "bok": "led", "cesta": "led", "slunce": Color(1.0, .78, .80), "slunce_e": 1.05, "ambient": Color(.62, .72, 1.0), "ambient_e": .85, "stin": Color(.56, .64, .94),
		"mlha": Color(.42, .58, .88), "mlha_y": -4.5, "previs": 1.25, "voda": [Color(.62, .90, .98), Color(.20, .50, .80)],
		"daleko": [["smrk_pleteny", 5], ["smrk_pleteny_2", 4], ["polstare", 3], ["rampouch_velky", 1]], "blizko": [["klubka", 3], ["polstare", 1], ["rampouch_maly", 1]], "trava": [["knofliky", 3], ["klubka", 1], ["zaveje", 2]], "hustota": .22},
	"zamek": {"hmota": 5, "lesk": Vector3(.42, .0, .42), "vrstvy": [Color(.96, .88, .70), Color(.88, .74, .50), Color(.66, .18, .24), Color(.34, .11, .28), Color(.13, .06, .20)], "zaklad": "kamen", "bok": "cihla", "cesta": "latka", "dlazba": "kamen", "odstin_cesta": Color(.80, .30, .38), "lem_cesty": Color(.98, .76, .30, 1.0), "roztrepeni": .16, "hustota": .10, "hustota_venku": .22, "odstin_zaklad": Color(.90, .84, .98), "odstin_bok": Color(.80, .74, .95), "slunce": Color(1.0, .86, .76), "slunce_e": 1.0, "ambient": Color(.62, .54, .88), "ambient_e": .85, "stin": Color(.52, .44, .76),
		"mlha": Color(.34, .24, .50), "mlha_y": -4.5, "previs": 0.0, "okoli_nahoru": .8, "voda": [Color(.32, .24, .46), Color(.10, .06, .20)],
		"daleko": [["vezicka", 2], ["sloup", 4], ["regal_knih", 2], ["socha", 1], ["inkoustovy_ker", 3]], "blizko": [["kniha_hromada", 1], ["inkoustovy_ker_maly", 3]], "trava": [["kniha_hromada", 1], ["papirky", 4]]},
}
## Světlo světa: obloha shora, odraz od země zdola, poloha slunce. smer = odkud svítí (x, z), vyska = úhel nad obzorem, vzor viz ton_svetlo.gdshaderinc.
const SV := {
	"les": {"nebe": Color(.36, .50, .86), "obzor": Color(.62, .60, .74), "zem": Color(.46, .52, .30), "obloha": {"nahore": Color(.20, .50, .92), "dole": Color(1.0, .90, .66), "mrak": Color(1.0, .97, .92), "opar": Color(.66, .86, .94), "druh": 0}, "vzor": 0, "sila": .72, "e": 1.95, "okoli": .62},
	"mlyn": {"nebe": Color(.36, .40, .86), "obzor": Color(.92, .56, .62), "zem": Color(.36, .40, .50), "obloha": {"nahore": Color(.22, .20, .62), "dole": Color(1.0, .52, .40), "mrak": Color(1.0, .66, .52), "druh": 1}, "vzor": 0, "sila": .62, "e": 1.9, "okoli": .62},
	"jeskyne": {"nebe": Color(.30, .28, .66), "obzor": Color(.34, .24, .52), "zem": Color(.86, .36, .16), "vzor": 2, "sila": .75, "e": 1.0, "okoli": .62},
	"led": {"nebe": Color(.20, .34, .86), "obzor": Color(.56, .50, .92), "zem": Color(.36, .50, .80), "obloha": {"nahore": Color(.03, .06, .22), "dole": Color(.16, .28, .58), "mrak": Color(.3, .4, .8), "druh": 3}, "vzor": 1, "sila": .60, "e": 1.55, "okoli": .62},
	"zamek": {"nebe": Color(.34, .28, .64), "obzor": Color(.50, .36, .60), "zem": Color(.52, .32, .36), "obloha": {"nahore": Color(.05, .03, .16), "dole": Color(.34, .18, .44), "mrak": Color(.50, .30, .52), "druh": 4}, "vzor": 3, "sila": .80, "e": 2.5, "okoli": .60},
}
## Denní doba podle pořadí úrovně ve světě: ráno, odpoledne, podvečer.
const DOBA := [{"vyska": 46.0, "smer": Vector2(-.50, -.86), "barva": Color(1.0, .95, .84)}, {"vyska": 40.0, "smer": Vector2(-.36, -.93), "barva": Color(1.0, .90, .70)}, {"vyska": 32.0, "smer": Vector2(-.62, -.78), "barva": Color(1.0, .77, .52)}]
static func environment(s: Dictionary) -> Environment:
	var v: Dictionary = SV[s.get("svet", "les")]; var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = s.mlha
	var sk := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = v.nebe; pm.sky_horizon_color = v.obzor; pm.ground_horizon_color = v.obzor; pm.ground_bottom_color = v.zem; pm.sky_curve = .35; pm.ground_curve = .35; pm.sun_angle_max = 0.0; pm.sky_energy_multiplier = 1.0; sk.sky_material = pm; sk.radiance_size = Sky.RADIANCE_SIZE_64; e.sky = sk
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_sky_contribution = 1.0; e.ambient_light_energy = v.okoli; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 3.2; e.tonemap_exposure = 1.0
	e.ssao_enabled = not Game.mobil; e.ssao_radius = 1.6; e.ssao_intensity = 3.2; e.ssao_power = 1.5; e.ssao_light_affect = .22
	e.glow_enabled = true; e.glow_intensity = .7; e.glow_bloom = .04; e.glow_hdr_threshold = .95; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.adjustment_enabled = true; e.adjustment_saturation = 1.05; e.adjustment_contrast = 1.06
	var m: Color = s.mlha.srgb_to_linear(); RenderingServer.global_shader_parameter_set("g_mlha", Vector4(m.r, m.g, m.b, s.mlha_y))
	for q in [["g_nebe", v.nebe, 0.0], ["g_obzor", v.obzor, v.get("odlesk", 1.0)], ["g_zem", v.zem, 0.0]]: var c: Color = q[1].srgb_to_linear(); RenderingServer.global_shader_parameter_set(q[0], Vector4(c.r, c.g, c.b, q[2]))
	var t: Color = s.stin.srgb_to_linear(); RenderingServer.global_shader_parameter_set("g_stin", Vector3(t.r, t.g, t.b))
	return e
static func sun(s: Dictionary) -> DirectionalLight3D:
	var v: Dictionary = SV[s.get("svet", "les")]; var o: Dictionary = DOBA[s.get("doba", 0)]; var h := tan(deg_to_rad(o.vyska)); var od := Vector3(o.smer.x, h, o.smer.y)
	var d := DirectionalLight3D.new(); d.light_color = s.slunce * o.barva if not s.get("tma", false) else s.slunce; d.light_energy = v.e; d.look_at_from_position(Vector3.ZERO, -od)
	d.shadow_enabled = true; d.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; d.directional_shadow_max_distance = 60.0; d.directional_shadow_fade_start = .95 if Game.mobil else .8; d.shadow_blur = 1.1; d.shadow_bias = .05; d.shadow_normal_bias = 1.2; d.light_angular_distance = 0.0
	var sm := od.normalized(); RenderingServer.global_shader_parameter_set("g_slsmer", Vector4(sm.x, sm.y, sm.z, 1.0)); RenderingServer.global_shader_parameter_set("g_slunce", Vector4(o.smer.x / h, o.smer.y / h, v.sila, v.vzor))
	return d
