class_name SpiciMedved
extends Node3D
## Zasněžený kopec, který dýchá: medvěd spí, na zádech mu rostou stromky a stojí chaloupka.
var L: Level
var m: Node3D
var _t := 0.0
var _p: CPUParticles3D
var _k: CPUParticles3D
var _dech := false
func _init(l: Level, mo: Node3D) -> void:
	L = l; m = mo; l.ter.add_child(self); var te: Node3D = m.find_child("telo", true, false)
	for q in [["smrk_snih", 3.4, 6.55, -1.2, .62, 0], ["smrk_snih", 4.4, 6.35, -2.6, .78, 40], ["smrk_snih", -1.0, 5.75, -2.0, .56, 80], ["smrk_snih", -2.3, 5.0, -1.6, .44, 10], ["smrk_snih", 6.6, 5.4, -2.0, .60, 120], ["smrk_snih", 7.6, 4.7, -1.4, .42, 190], ["chalupa", 1.2, 6.45, -1.0, .36, 8]]:
		var n := Mats.model(q[0], true); te.add_child(n); n.position = Vector3(q[1], q[2], q[3]) - te.position; n.scale = Vector3.ONE * q[4]; n.rotation.y = deg_to_rad(q[5])
	_p = SpiciDrak.pary(Vector3(-.35, .75, .8), m.scale.x * .8, Color(.92, .97, 1, .8)); m.find_child("nos", true, false).add_child(_p)
	_k = SpiciDrak.pary(Vector3(.3, 1, 0), .55, Color(.80, .84, .95, .7)); _k.emitting = true; _k.amount = 7; te.add_child(_k); _k.position = Vector3(1.55, 8.1, -1.0) - te.position
func _process(dt: float) -> void:
	if not m.visible: return
	_t += dt; var n := sin(_t * 1.15); var nad := smoothstep(-1.0, 1.0, n); (m.find_child("telo", true, false) as Node3D).scale = Vector3(1.0 + .012 * nad, 1.0 + .062 * nad, 1.0 + .012 * nad); (m.find_child("hlava", true, false) as Node3D).position.y = 1.2 + .10 * nad
	_p.emitting = cos(_t * 1.15) < -.15; var d := cos(_t * 1.15) < 0.0; if d and not _dech: Zvuk.play("rev", .42, -20)
	_dech = d
	for s in ["l", "p"]: (m.find_child("ucho_" + s, true, false) as Node3D).rotation.z = smoothstep(.90, 1.0, sin(_t * .8 + (0.0 if s == "l" else 1.9))) * sin(_t * 22.0) * .16
