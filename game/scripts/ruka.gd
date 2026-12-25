class_name Ruka
extends Node3D
## Obří bílá rukavice loutkáře. s = 1 levá, -1 pravá. sevreni 0..1 zavírá prsty.
var m: Node3D
var s := 1.0
var sevreni := 0.0
var _sv := 0.0
var _p := {}
func _init(strana := 1.0) -> void:
	s = strana; m = Mats.model("ruka_loutkare", true); add_child(m); m.scale.x = strana
	for k in ["prst_1", "prst_2", "prst_3", "palec"]: var q: Node3D = m.find_child(k, true, false); if q: _p[k] = [q, q.transform]
func _process(dt: float) -> void:
	_sv = lerpf(_sv, sevreni, 1.0 - exp(-dt * 9.0)); var i := 0
	for k in _p: var o: Transform3D = _p[k][1]; var w := sin(Time.get_ticks_msec() * .003 + i * .8) * .07; _p[k][0].transform = Transform3D(o.basis * Basis.from_euler(Vector3(_sv * 1.15 + w, 0, 0)) if k != "palec" else o.basis * Basis.from_euler(Vector3(_sv * .5, 0, -_sv * .6 + w)), o.origin); i += 1
