class_name Ikona
extends Node3D
## Vznášející se tvar nad věcí, natočený ke kameře.
var _t := randf() * 6.0
var _y := 0.0
func setup(model: String, s: float) -> void: var q := Mats.model(model, true); q.scale = Vector3.ONE * s; add_child(q); Mats.glow(q, .45); _y = position.y
func _process(dt: float) -> void: _t += dt; position.y = _y + sin(_t * 2.2) * .07; rotation.y = -.785 + sin(_t * 1.3) * .35 - get_parent().global_rotation.y
