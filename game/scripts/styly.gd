class_name Styly
## Vzhled světů: textury terénu, světlo, mlha, voda, co roste v okolí.
const S := {
	"les": {"zaklad": "trava", "odstin_zaklad": Color(1.0, .95, .93), "bok": "skala", "cesta": "cesta", "slunce": Color(1.0, .95, .82), "slunce_e": 1.25, "ambient": Color(.66, .70, .92), "ambient_e": .75, "stin": Color(.62, .56, .80),
		"mlha": Color(.80, .88, .93), "mlha_y": -4.5, "voda": [Color(.42, .84, .80), Color(.12, .45, .62)],
		"daleko": [["strom_kulaty", 5], ["strom_smrk", 4], ["strom_jablon", 1], ["houba_velka", 1], ["ker", 4], ["skala_1", 1], ["parez", 1]],
		"blizko": [["ker_maly", 3], ["trs_kytky", 5], ["kapradi", 3], ["houby_male", 1]], "trava": [["trs_travy", 9], ["trs_kytky", 2], ["trs_jetel", 2], ["kaminky", 1]]},
	"mlyn": {"zaklad": "bahno", "bok": "skala", "cesta": "cesta", "odstin_bok": Color(.86, .92, .84), "slunce": Color(1.0, .90, .70), "slunce_e": 1.2, "ambient": Color(.58, .74, .86), "ambient_e": .8, "stin": Color(.50, .62, .78),
		"mlha": Color(.72, .88, .84), "mlha_y": -5.0, "okoli_nahoru": .55, "voda": [Color(.46, .80, .62), Color(.10, .40, .46)],
		"daleko": [["vrba", 5], ["strom_kulaty", 2], ["rakosi", 6], ["ker", 3], ["skala_1", 1]], "blizko": [["rakosi", 5], ["ker_maly", 2], ["trs_kytky", 3]], "trava": [["trs_travy", 8], ["trs_kytky", 2], ["trs_jetel", 2], ["kaminky", 1]]},
	"jeskyne": {"zaklad": "jeskyne", "bok": "skala", "cesta": "pisek", "odstin_bok": Color(.62, .58, .82), "slunce": Color(.62, .66, 1.0), "slunce_e": .55, "ambient": Color(.46, .44, .78), "ambient_e": .75, "stin": Color(.42, .38, .70),
		"mlha": Color(.20, .16, .36), "mlha_y": -4.5, "okoli_nahoru": 1.6, "previs": .5, "tma": true, "hustota": .30, "hustota_venku": .4, "voda": [Color(1.0, .80, .28), Color(1.0, .42, .10)],
		"daleko": [["krapnik", 6], ["krystal_velky", 3], ["skala_1", 3], ["houba_svitici", 2]], "blizko": [["krystal_maly", 2], ["houby_svitici_male", 3], ["kaminky", 3]], "trava": [["kaminky", 3], ["houby_svitici_male", 1], ["krystal_maly", 1]]},
	"led": {"zaklad": "snih", "bok": "led", "cesta": "led", "slunce": Color(1.0, .93, .88), "slunce_e": 1.05, "ambient": Color(.62, .72, 1.0), "ambient_e": .85, "stin": Color(.56, .64, .94),
		"mlha": Color(.52, .70, .96), "mlha_y": -4.5, "previs": 1.25, "voda": [Color(.62, .90, .98), Color(.20, .50, .80)],
		"daleko": [["smrk_snih", 7], ["rampouch_velky", 2], ["skala_snih", 2], ["strom_holy", 1]], "blizko": [["ker_snih", 3], ["rampouch_maly", 1]], "trava": [["zaveje", 3], ["ker_snih", 1], ["kaminky", 1]]},
	"zamek": {"zaklad": "kamen", "bok": "cihla", "cesta": "latka", "dlazba": "kamen", "odstin_cesta": Color(.80, .30, .38), "lem_cesty": Color(.98, .76, .30, 1.0), "roztrepeni": .16, "hustota": .10, "hustota_venku": .22, "odstin_zaklad": Color(.90, .84, .98), "odstin_bok": Color(.80, .74, .95), "slunce": Color(1.0, .86, .76), "slunce_e": 1.0, "ambient": Color(.62, .54, .88), "ambient_e": .85, "stin": Color(.52, .44, .76),
		"mlha": Color(.52, .42, .68), "mlha_y": -4.5, "previs": 0.0, "okoli_nahoru": .8, "voda": [Color(.32, .24, .46), Color(.10, .06, .20)],
		"daleko": [["vezicka", 2], ["sloup", 4], ["regal_knih", 2], ["socha", 1], ["inkoustovy_ker", 3]], "blizko": [["kniha_hromada", 1], ["inkoustovy_ker_maly", 3]], "trava": [["kniha_hromada", 1], ["papirky", 4]]},
}
static func environment(s: Dictionary) -> Environment:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = s.mlha
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = s.ambient; e.ambient_light_energy = s.ambient_e
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.ssao_enabled = true; e.ssao_radius = .9; e.ssao_intensity = 2.2; e.ssao_power = 1.4; e.ssao_light_affect = .25
	e.glow_enabled = true; e.glow_intensity = .55; e.glow_bloom = .03; e.glow_hdr_threshold = 1.0; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.adjustment_enabled = true; e.adjustment_saturation = 1.06; e.adjustment_contrast = 1.03
	var m: Color = s.mlha.srgb_to_linear(); RenderingServer.global_shader_parameter_set("g_mlha", Vector4(m.r, m.g, m.b, s.mlha_y))
	var t: Color = s.stin.srgb_to_linear(); RenderingServer.global_shader_parameter_set("g_stin", Vector3(t.r, t.g, t.b))
	return e
static func sun(s: Dictionary) -> DirectionalLight3D:
	var d := DirectionalLight3D.new(); d.light_color = s.slunce; d.light_energy = s.slunce_e; d.rotation_degrees = Vector3(-52, -75, 0)
	d.shadow_enabled = true; d.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; d.directional_shadow_max_distance = 60.0; d.shadow_blur = .8; d.shadow_bias = .05; d.shadow_normal_bias = 1.2; d.light_angular_distance = 0.0
	return d
