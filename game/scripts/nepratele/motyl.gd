class_name Motyl
extends Node3D
## Zahnaná kaňka se změní v motýla a odletí.
var _t := 0.0
var _v := Vector3.ZERO
var rig: Rig
func go(c: Color) -> void: rig = Rig.new("motyl"); rig.wings(26, .9); add_child(rig); Mats.tint(rig, c); var a := randf() * TAU; _v = Vector3(cos(a), 0, sin(a))
func _process(dt: float) -> void:
	_t += dt; global_position += (_v.rotated(Vector3.UP, sin(_t * 2.0)) * 1.1 + Vector3.UP * (.8 + sin(_t * 6.0) * .7)) * dt; rig.rotation.y = atan2(_v.x, _v.z) + sin(_t * 2.0); if _t > 6.0: queue_free()
