class_name Rozkladacka
extends Vec
## Vystřihovací chaloupka: leží složená na stránkách knihy, a když k ní hráč dojde, zvedne se po deskách, dosedne střecha a vyskočí komín.
const D := {"rada_3": Vector3(PI * .5, 0, 0), "rada_2": Vector3(PI * .5, 0, 0), "zada": Vector3(PI * .5, 0, 0), "bok_l": Vector3(0, 0, -PI * .5), "bok_p": Vector3(0, 0, PI * .5), "celo": Vector3(-PI * .5, 0, 0), "rada_1": Vector3(-PI * .5, 0, 0)}
const KDY := {"rada_3": 0.0, "rada_2": .22, "zada": .5, "bok_l": .75, "bok_p": .85, "celo": 1.15, "rada_1": 2.35}
var _y := {}
var _otev := false
var _kour: GPUParticles3D
func setup() -> void:
	m = model("chaloupka_kniha", true); m.rotation.y = deg_to_rad(p.get("rot", 0.0)); m.position.y = .22; var i := 0
	for k in D: var n := part(k); _y[k] = n.position; n.rotation = D[k]; n.position.y += .02 * i; i += 1
	for k in ["strecha_l", "strecha_p", "komin", "strom_l", "strom_p"]: var n := part(k); _y[k] = n.position; n.visible = false
	Mats.glow(m, .04)
func tick(_dt: float) -> void:
	if not _otev and L.time > .3 and pl().global_position.z < global_position.z + p.get("dosah", 11.5) and near(16.0, 3.0): _otev = true; _otevri()
	if _otev and _kour and _kour.visible: for k in ["rada_1", "rada_2", "rada_3"]: part(k).rotation.x = sin(t * .9 + _y[k].z) * .018
func _otevri() -> void:
	var sc: bool = not L.rychle(); if sc: L.scena(global_position + Vector3(0, 1.5, 1.6)); L.zoom = 27.0; Zvuk.play("vytrzena_stranka", .8)
	var c := .7 if sc else 0.0
	L.malba.linka(global_position, 11.0, 24.0); L.malba.splash(global_position, 9.5, 12.0)
	for k in KDY: _zvedni(k, c + KDY[k])
	for s in [["strecha_l", -.78], ["strecha_p", .78]]:
		var n := part(s[0]); var w := create_tween(); w.tween_interval(L.dl(c + 1.75)); w.tween_callback(func(): n.visible = true; n.position = _y[s[0]] + Vector3(0, 2.6, 0); n.rotation.z = s[1]); w.tween_property(n, "position", _y[s[0]] + Vector3(0, .25, 0), L.dl(.38)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); w.tween_property(n, "rotation:z", 0.0, L.dl(.5)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); w.parallel().tween_property(n, "position", _y[s[0]], L.dl(.5)).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		if s[1] < 0: w.tween_callback(func(): Zvuk.play("bedna_dopad", 1.3, -6); L.cam.shake = .25; L.burst(global_position + Vector3(0, 4.2, 0), Color(1, .96, 1), 26, "prach"))
	_vyskoc("komin", c + 2.75, "skok_houba"); _vyskoc("strom_l", c + 2.6, "oblacek"); _vyskoc("strom_p", c + 2.8, "")
	await L.cekej(c + 3.35); L.burst(global_position + Vector3(0, 4.8, 1), Color(1, .85, .4), 24, "hvezda"); Zvuk.play("vyreseno", 1.1, -6); Mats.glow(part("celo"), .16)
	_kour = Snuska.prach(Vector3(.12, .05, .12), 1.0, 14, Color(1.0, .82, .92), .55); (_kour.process_material as ParticleProcessMaterial).direction = Vector3.UP; add_child(_kour); _kour.position = Vector3(.95, 5.6, -.55)
	if sc: await L.cekej(1.1); L.konec_sceny()
func _zvedni(k: String, c: float) -> void:
	var n := part(k); var w := create_tween(); w.tween_interval(L.dl(c)); w.tween_callback(Zvuk.play.bind("stranka", randf_range(.85, 1.25), -2)); w.tween_property(n, "rotation", Vector3.ZERO, L.dl(.6)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); w.parallel().tween_property(n, "position", _y[k], L.dl(.3))
func _vyskoc(k: String, c: float, zv: String) -> void:
	var n := part(k); var w := create_tween(); w.tween_interval(L.dl(c)); w.tween_callback(func(): n.visible = true; n.scale = Vector3(1, .02, 1); if zv != "": Zvuk.play(zv, 1.2, -4)); w.tween_property(n, "scale", Vector3.ONE, L.dl(.8)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
